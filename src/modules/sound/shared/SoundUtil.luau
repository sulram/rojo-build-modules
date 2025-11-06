local module = {}

function module.PlaySoundAtPosition(Position, Sound, Pitch)
	-- Create a part to hold the attachment (attachments must be parented to BasePart)
	local soundPart = Instance.new("Part")
	soundPart.Name = "SoundPart"
	soundPart.Size = Vector3.new(0.1, 0.1, 0.1)
	soundPart.Transparency = 1
	soundPart.CanCollide = false
	soundPart.Anchored = true
	soundPart.Parent = workspace
	soundPart.Position = Position
	
	local SoundContainer = Instance.new("Attachment")
	SoundContainer.Parent = soundPart
	local Sound = Sound:Clone()
	Sound.Parent = SoundContainer

	Sound.Ended:Connect(function()
		soundPart:Destroy()
	end)

	--local pitch = Sound:FindFirstChild("PitchShiftSoundEffect")
	--if pitch then
	--	pitch.Octave = math.random(0.9,1.1)
	--end

	Sound:Play()
end

return module
