local module = {}

function module.getChar(player)
	local table = {}
	table.char = player.Character or player.CharacterAdded:Wait()
	table.humanoid = table.char:FindFirstChildOfClass("Humanoid")
	table.rootPart = table.char:FindFirstChild("HumanoidRootPart")
	table.pos = table.rootPart and table.rootPart.Position or Vector3.zero
	return table
end

return module
