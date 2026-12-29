local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local UIAssetConfig = require(Shared.UIAssetConfig)

local UIAssetClient = {
  Icons = UIAssetConfig.Icons,
}

function UIAssetClient.createIcon(parent, name, iconId, position, size)
  local icon = parent:FindFirstChild(name)
  if icon and not icon:IsA("ImageLabel") then
    icon:Destroy()
    icon = nil
  end
  if not icon then
    icon = Instance.new("ImageLabel")
    icon.Name = name
    icon.Parent = parent
  end
  icon.BackgroundTransparency = 1
  icon.BorderSizePixel = 0
  icon.Position = position or UDim2.new()
  icon.Size = size or UDim2.new(1, 0, 1, 0)
  icon.Image = tostring(iconId or "")
  icon.ImageColor3 = Color3.new(1, 1, 1)
  icon.ImageTransparency = 0
  icon.ScaleType = Enum.ScaleType.Fit
  icon.Active = false
  icon.Selectable = false
  icon.Visible = iconId ~= nil and iconId ~= ""
  return icon
end

function UIAssetClient.styleCloseButton(button)
  if button.Name ~= "Close" then
    return
  end
  local iconId = UIAssetClient.Icons.Close
  if not iconId or iconId == "" then
    button.Text = "X"
    return
  end
  button.Text = ""
  local icon =
    UIAssetClient.createIcon(button, "PackIcon", iconId, UDim2.new(0.18, 0, 0.12, 0), UDim2.new(0.64, 0, 0.76, 0))
  icon.ZIndex = button.ZIndex + 1
end

return UIAssetClient
