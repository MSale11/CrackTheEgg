local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local GameConfig = require(Shared.GameConfig)
local EggTiers = require(Shared.EggTiers)
local TraitConfig = require(Shared.TraitConfig)
local UIStyleClient = require(script.Parent.UIStyleClient)

local PetTooltipClient = {}
local player = Players.LocalPlayer
local panel = nil
local content = nil
local lastUpdate = 0
local enabled = true

local function findAncestorWithAttribute(instance, attribute)
  local current = instance
  while current and current ~= workspace do
    if current:GetAttribute(attribute) ~= nil then
      return current
    end
    current = current.Parent
  end
  return nil
end

local function findPetVisual(instance, slot)
  local visual = findAncestorWithAttribute(instance, "PetUid")
  if visual then
    return visual
  end
  if not slot then
    return nil
  end
  local slotIndex = slot:GetAttribute("SlotIndex")
  for _, descendant in ipairs(slot:GetDescendants()) do
    if descendant:GetAttribute("PetUid") ~= nil and descendant:GetAttribute("SlotIndex") == slotIndex then
      return descendant
    end
  end
  return nil
end

local function hideTooltip()
  if panel then
    panel.Visible = false
  end
end

local function renderTooltip(target, slot)
  local petId = target and target:GetAttribute("PetId") or nil
  local definition = petId and EggTiers.Pets[petId] or nil
  local slotSource = slot or target
  local slotIndex = slotSource and tonumber(slotSource:GetAttribute("SlotIndex")) or 0
  local ownerUserId = slotSource and tonumber(slotSource:GetAttribute("OwnerUserId")) or 0
  local ownSlot = slot ~= nil and ownerUserId == player.UserId
  if not definition and not ownSlot then
    hideTooltip()
    return
  end

  local lines = {}
  local extraHeight = 0
  local unlocked = ownSlot and slot:GetAttribute("Unlocked") == true
  if ownSlot then
    local status = if unlocked then "Freigeschaltet" else "Gesperrt"
    local unlockText = slot:GetAttribute("UnlockText") or "Fortschritt erforderlich"
    table.insert(lines, string.format("Slot %d  |  %s", slotIndex, status))
    table.insert(lines, "Freischaltung: " .. unlockText)
  end
  if definition then
    local rarity = target:GetAttribute("PetRarity") or "Common"
    local tier = tonumber(target:GetAttribute("PetTier")) or 1
    local variant = target:GetAttribute("PetVariant") or "Base"
    local modelVariant = target:GetAttribute("PetModelVariant") or "Procedural"
    local dps = tonumber(target:GetAttribute("PetDPS")) or definition.BaseDPS
    table.insert(lines, definition.DisplayName)
    local variantLine = string.format("%s  |  Tier %d  |  %s", rarity, tier, variant)
    if modelVariant ~= "Procedural" then
      variantLine = variantLine .. "  |  " .. modelVariant
    end
    table.insert(lines, variantLine)
    local trait = target:GetAttribute("PetTrait")
    if trait then
      local traitDefinition = TraitConfig.Traits[trait]
      table.insert(lines, "Trait: " .. (traitDefinition and traitDefinition.DisplayName or trait))
      if traitDefinition then
        table.insert(lines, traitDefinition.Description)
        extraHeight += 24
      end
    end
    local combatLine = string.format("%s  |  DPS %.1f", definition.Element, dps)
    if not ownSlot then
      combatLine = combatLine .. string.format("  |  Slot %d", slotIndex)
    end
    table.insert(lines, combatLine)
  elseif ownSlot then
    if unlocked then
      table.insert(lines, "Leer – Pet im Inventar einsetzen")
    else
      table.insert(lines, "Noch nicht freigeschaltet")
    end
  end

  content.Text = table.concat(lines, "\n")
  panel.Size = UDim2.new(0, 420, 0, math.max(92, 26 + #lines * 24 + extraHeight))
  panel.Visible = true
end

local function updateTooltip()
  if not enabled then
    hideTooltip()
    return
  end
  local camera = workspace.CurrentCamera
  if not camera then
    hideTooltip()
    return
  end
  local params = RaycastParams.new()
  params.FilterType = Enum.RaycastFilterType.Exclude
  params.FilterDescendantsInstances = {}
  if player.Character then
    table.insert(params.FilterDescendantsInstances, player.Character)
  end
  local hit =
    workspace:Raycast(camera.CFrame.Position, camera.CFrame.LookVector * GameConfig.Slots.TooltipDistance, params)
  local slot = hit and findAncestorWithAttribute(hit.Instance, "SlotModel") or nil
  local target = hit and findPetVisual(hit.Instance, slot) or nil
  if not slot and not target then
    hideTooltip()
    return
  end
  renderTooltip(target, slot)
end

local function createInterface()
  local gui = Instance.new("ScreenGui")
  gui.Name = "PetTooltip"
  gui.ResetOnSpawn = false
  gui.IgnoreGuiInset = true
  gui.DisplayOrder = 20
  gui.Parent = player:WaitForChild("PlayerGui")

  panel = Instance.new("Frame")
  panel.Name = "Panel"
  panel.AnchorPoint = Vector2.new(0.5, 0.5)
  panel.Position = UDim2.new(0.5, 0, 0.82, 0)
  panel.Size = UDim2.new(0, 420, 0, 92)
  panel.BackgroundColor3 = Color3.fromRGB(15, 23, 42)
  panel.BackgroundTransparency = 0.12
  panel.BorderSizePixel = 0
  panel.Visible = false
  panel.Parent = gui

  local corner = Instance.new("UICorner")
  corner.CornerRadius = UDim.new(0, 8)
  corner.Parent = panel

  local stroke = Instance.new("UIStroke")
  stroke.Color = Color3.fromRGB(39, 229, 242)
  stroke.Transparency = 0.25
  stroke.Thickness = 2
  stroke.Parent = panel
  local gradient = Instance.new("UIGradient")
  gradient.Color = ColorSequence.new({
    ColorSequenceKeypoint.new(0, Color3.fromRGB(30, 41, 59)),
    ColorSequenceKeypoint.new(1, Color3.fromRGB(5, 10, 24)),
  })
  gradient.Rotation = 90
  gradient.Parent = panel

  content = Instance.new("TextLabel")
  content.Name = "Content"
  content.BackgroundTransparency = 1
  content.Position = UDim2.new(0, 14, 0, 10)
  content.Size = UDim2.new(1, -28, 1, -20)
  content.Font = Enum.Font.Gotham
  content.TextSize = 16
  content.TextColor3 = Color3.fromRGB(255, 255, 255)
  content.TextXAlignment = Enum.TextXAlignment.Left
  content.TextYAlignment = Enum.TextYAlignment.Top
  content.TextWrapped = true
  content.Parent = panel
  UIStyleClient.styleScreen(gui, panel, UIStyleClient.Colors.Cyan)
end

function PetTooltipClient.setEnabled(value)
  enabled = value == true
  if not enabled then
    hideTooltip()
  end
end

function PetTooltipClient.init()
  if panel then
    return
  end
  createInterface()
  RunService.RenderStepped:Connect(function()
    local now = os.clock()
    if now - lastUpdate < 0.05 then
      return
    end
    lastUpdate = now
    updateTooltip()
  end)
end

return PetTooltipClient
