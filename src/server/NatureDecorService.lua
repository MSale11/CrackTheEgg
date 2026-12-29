local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local NatureDecorConfig = require(Shared.NatureDecorConfig)
local TeamService = require(script.Parent.TeamService)

local NatureDecorService = {}

local function annotateModel(model, placement, staticWorld)
  model.Name = placement.Id
  model:SetAttribute("DecorId", placement.Id)
  model:SetAttribute("SourceTemplate", placement.Template)
  model:SetAttribute("SourcePackAssetId", NatureDecorConfig.SourceAssetId)
  model:SetAttribute("StaticWorld", staticWorld)
end

local function applySafety(model, placement, fallback)
  local firstBasePart = nil
  for _, descendant in ipairs(model:GetDescendants()) do
    if descendant:IsA("BasePart") then
      firstBasePart = firstBasePart or descendant
      descendant.Anchored = true
      descendant.CanQuery = false
      descendant.CanTouch = false
      if fallback then
        descendant.CanCollide = placement.Category == "Trees" and descendant.Name == "Collider"
      end
    end
  end
  if fallback and firstBasePart then
    model.PrimaryPart = model:FindFirstChild("Collider", true) or firstBasePart
  end
end

local function placeModel(model, placement)
  model:ScaleTo(placement.Scale)
  local scaledCFrame, scaledSize = model:GetBoundingBox()
  local scaledBase = Vector3.new(scaledCFrame.X, scaledCFrame.Y - scaledSize.Y / 2, scaledCFrame.Z)
  local target = Vector3.new(placement.X, NatureDecorConfig.PlatformTopY, placement.Z)
  local rotation = CFrame.Angles(0, math.rad(placement.RotationY), 0)
  local transform = CFrame.new(target) * rotation * CFrame.new(-scaledBase)
  model:PivotTo(transform * model:GetPivot())
  local expectedBase = transform * scaledBase
  local difference = expectedBase - target
  if difference.Magnitude > 0.001 then
    error(string.format("Nature base mismatch for %s: %.4f", placement.Id, difference.Magnitude))
  end
end

local function annotateExisting(root)
  root:SetAttribute("SourcePackAssetId", NatureDecorConfig.SourceAssetId)
  root:SetAttribute("StaticWorld", true)
  for _, placement in ipairs(NatureDecorConfig.Placements) do
    local model = root:FindFirstChild(placement.Id)
    if model then
      annotateModel(model, placement, true)
      applySafety(model, placement, false)
    end
  end
end

local function createFallback(world)
  local assetPacks = ReplicatedStorage:FindFirstChild("AssetPacks")
  local templates = assetPacks and assetPacks:FindFirstChild(NatureDecorConfig.TemplateRoot)
  if not templates then
    warn("[NatureDecor] Template root missing; decorative fallback skipped")
    return
  end
  local root = Instance.new("Folder")
  root.Name = NatureDecorConfig.StaticModelName
  root:SetAttribute("SourcePackAssetId", NatureDecorConfig.SourceAssetId)
  root:SetAttribute("StaticWorld", false)
  for _, placement in ipairs(NatureDecorConfig.Placements) do
    local template = templates:FindFirstChild(placement.Template, true)
    if template then
      local model = template:Clone()
      local ok, err = pcall(placeModel, model, placement)
      if ok then
        annotateModel(model, placement, false)
        applySafety(model, placement, true)
        model.Parent = root
      else
        model:Destroy()
        warn("[NatureDecor] Failed to place " .. placement.Id .. ": " .. tostring(err))
      end
    else
      warn("[NatureDecor] Missing template " .. placement.Template)
    end
  end
  root.Parent = world
end

function NatureDecorService.init()
  local world = TeamService.getWorld()
  local existing = world:FindFirstChild(NatureDecorConfig.StaticModelName)
  if existing then
    annotateExisting(existing)
    return
  end
  createFallback(world)
end

return NatureDecorService
