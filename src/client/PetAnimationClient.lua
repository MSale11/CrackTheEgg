local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local GameConfig = require(Shared.GameConfig)
local PetAnimationMath = require(Shared.PetAnimationMath)

local PetAnimationClient = {}
local visuals = {}
local initialized = false

local function register(descendant)
  if
    descendant:IsA("Model")
    and string.sub(descendant.Name, 1, 10) == "PetVisual_"
    and descendant:GetAttribute("PetUid") ~= nil
  then
    visuals[descendant] = PetAnimationMath.phaseForUid(descendant:GetAttribute("PetUid"))
  end
end

function PetAnimationClient.init()
  if initialized then
    return
  end
  initialized = true
  for _, descendant in ipairs(workspace:GetDescendants()) do
    register(descendant)
  end
  workspace.DescendantAdded:Connect(register)
  workspace.DescendantRemoving:Connect(function(descendant)
    visuals[descendant] = nil
  end)
  RunService.RenderStepped:Connect(function()
    local now = os.clock()
    for model, phase in pairs(visuals) do
      if not model.Parent then
        visuals[model] = nil
      else
        local base = model:GetAttribute("PetAnimationBase")
        if model.PrimaryPart and typeof(base) == "CFrame" then
          local bob, sway = PetAnimationMath.getIdleOffset(now, phase, GameConfig.PetAnimation)
          model:PivotTo(base * CFrame.new(0, bob, 0) * CFrame.Angles(0, sway, 0))
        end
      end
    end
  end)
end

return PetAnimationClient
