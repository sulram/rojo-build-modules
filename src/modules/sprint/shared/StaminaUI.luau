--[[
    StaminaUI.luau
    Creates and manages Stamina UI elements programmatically
]]

local StaminaUI = {}

-- Function to create the stamina UI programmatically
local function createStaminaUI(player)
	local playerGui = player:WaitForChild("PlayerGui")

	-- Check if UI already exists and destroy it
	local existingGui = playerGui:FindFirstChild("StaminaGUI")
	if existingGui then
		existingGui:Destroy()
	end

	-- Create ScreenGui
	local gui = Instance.new("ScreenGui")
	gui.Name = "StaminaGUI"
	gui.ResetOnSpawn = false
	gui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
	gui.Parent = playerGui

	-- Create Background Frame
	local background = Instance.new("Frame")
	background.Name = "StaminaBackground"
	background.AnchorPoint = Vector2.new(0.5, 1)
	background.Position = UDim2.new(0.5, 0, 0.95, 0)
	background.Size = UDim2.new(0.3, 0, 0.02, 0)
	background.BackgroundColor3 = Color3.fromRGB(40, 40, 40)
	background.BackgroundTransparency = 1
	background.BorderSizePixel = 0
	background.Parent = gui

	-- Add UICorner to background
	local bgCorner = Instance.new("UICorner")
	bgCorner.CornerRadius = UDim.new(0, 4)
	bgCorner.Parent = background

	-- Create Fill Frame
	local fill = Instance.new("Frame")
	fill.Name = "StaminaFill"
	fill.Size = UDim2.new(1, 0, 1, 0)
	fill.BackgroundColor3 = Color3.fromRGB(85, 170, 255)
	fill.BackgroundTransparency = 1
	fill.BorderSizePixel = 0
	fill.Parent = background

	-- Add UICorner to fill
	local fillCorner = Instance.new("UICorner")
	fillCorner.CornerRadius = UDim.new(0, 4)
	fillCorner.Parent = fill

	return gui, background, fill
end

-- Function to get UI references (creates UI if it doesn't exist)
function StaminaUI.getReferences(player)
	local playerGui = player:WaitForChild("PlayerGui")
	local gui = playerGui:FindFirstChild("StaminaGUI")

	-- If UI doesn't exist, create it
	if not gui then
		gui, background, fill = createStaminaUI(player)
		return {
			gui = gui,
			background = background,
			fill = fill
		}
	end

	-- Get existing references
	local background = gui:WaitForChild("StaminaBackground")
	local fill = background:WaitForChild("StaminaFill")

	return {
		gui = gui,
		background = background,
		fill = fill
	}
end

-- Function to hide UI immediately
function StaminaUI.hideUI(player)
	local playerGui = player:FindFirstChild("PlayerGui")
	if not playerGui then return end

	local gui = playerGui:FindFirstChild("StaminaGUI")
	if gui then
		gui.Enabled = false
	end
end

return StaminaUI
