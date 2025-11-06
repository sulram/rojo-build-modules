--[[
	DoubleJump System - Hybrid PC/Mobile/Gamepad Implementation

	PC/Keyboard:
	- Detects Space key press via InputBegan
	- Blocks if gameProcessedEvent=true (prevents jumping in chat/UI)

	Mobile:
	- Detects Touch input via InputBegan
	- ONLY processes if gameProcessedEvent=true (filters out random screen touches)
	- Additional validation: Checks if Humanoid state is Jumping/Freefall
	- This filters out UI button presses (which also have gameProcessedEvent=true)
	- Only the native Roblox jump button changes Humanoid state to Jumping

	Gamepad:
	- Detects ButtonA press via InputBegan
	- ONLY processes if gameProcessedEvent=true (same logic as mobile)
	- gameProcessedEvent=true indicates Roblox processed it as a jump action

	All platforms share the same jump execution logic for consistency.
--]]

-- Services
local Players = game:GetService("Players")
local UserInputService = game:GetService("UserInputService")

-- Variables
local player = Players.LocalPlayer
local character = player.Character or player.CharacterAdded:Wait()
local humanoid = character:WaitForChild("Humanoid")

-- Shorten the HumanoidStateType enums for convenience
local jumping = Enum.HumanoidStateType.Jumping
local landed = Enum.HumanoidStateType.Landed

-- Animation for somersault
local somersaultAnimation = Instance.new("Animation")
somersaultAnimation.AnimationId = "rbxassetid://92164294140822"  -- Replace with your animation ID
-- somersaultAnimation.AnimationId = "rbxassetid://83329849379581"  -- Replace with your animation ID
local animationTrack = humanoid:LoadAnimation(somersaultAnimation)

animationTrack.Priority = Enum.AnimationPriority.Action4

-- Jump variables
local jumpCount = 0        -- Current number of jumps performed
local maxJumps = 2         -- Total allowed jumps (1 for normal jump, 2 for double jump, etc.)

-- Check if device is mobile
local function isMobile()
	return UserInputService.TouchEnabled and not UserInputService.KeyboardEnabled
end

-- Function to execute the jump (shared logic)
local function executeJump()
	if jumpCount >= maxJumps then
		return
	end

	jumpCount = jumpCount + 1
	humanoid:ChangeState(jumping)

	-- Play somersault animation on double jump (second jump and beyond)
	if jumpCount > 1 then
		humanoid.JumpPower = 80  -- Increase jump power for double jump
		animationTrack:Play()
	else
		humanoid.JumpPower = 50  -- Default jump power
	end
end

-- Function to reset jump count when the character lands
local function onStateChanged(oldState, newState)
	if newState == landed then
		jumpCount = 0
	end
end

-- Connect the state changed event
humanoid.StateChanged:Connect(onStateChanged)

-- Function to handle input for jumping (Hybrid PC/Mobile/Gamepad)
local function onInputBegan(input, gameProcessedEvent)
	-- PC: Detect Space key
	if input.KeyCode == Enum.KeyCode.Space then
		-- PC: Ignore if game already processed (chat, UI, etc)
		if gameProcessedEvent then
			return
		end

		-- Ensure character and humanoid are valid
		if not character or not humanoid or humanoid:GetState() == Enum.HumanoidStateType.Dead then
			return
		end

		executeJump()
		return
	end

	-- Mobile: Detect native jump button
	if isMobile() and input.UserInputType == Enum.UserInputType.Touch then
		-- Only process if gameProcessedEvent is true (meaning Roblox processed it)
		if gameProcessedEvent then
			-- Ensure character and humanoid are valid
			if not character or not humanoid or humanoid:GetState() == Enum.HumanoidStateType.Dead then
				return
			end

			-- CRITICAL: Check if humanoid is actually jumping or about to jump
			-- This filters out UI button presses that also have gameProcessedEvent=true
			local currentState = humanoid:GetState()
			if currentState == jumping or currentState == Enum.HumanoidStateType.Freefall then
				-- Player is already jumping/in air, allow double jump
				executeJump()
			else
				-- Wait a tiny moment to see if Roblox triggers a jump
				task.wait(0.05)
				local newState = humanoid:GetState()
				if newState == jumping or newState == Enum.HumanoidStateType.Freefall then
					-- Jump was triggered by Roblox, execute our jump
					executeJump()
				end
				-- else: It was a UI button, ignore
			end
		end
		return
	end

	-- Gamepad: Detect ButtonA press (only if gameProcessedEvent is true, meaning Roblox processed it as a jump)
	if input.KeyCode == Enum.KeyCode.ButtonA then
		-- The native Roblox gamepad jump button sets gameProcessedEvent to true
		-- Only process if gameProcessedEvent is true (same logic as mobile)
		if gameProcessedEvent then
			-- Ensure character and humanoid are valid
			if not character or not humanoid or humanoid:GetState() == Enum.HumanoidStateType.Dead then
				return
			end

			executeJump()
		end
		return
	end
end

-- Connect the input began event (Hybrid PC/Mobile/Gamepad)
UserInputService.InputBegan:Connect(onInputBegan)

-- Handle character respawn
player.CharacterAdded:Connect(function(newCharacter)
	character = newCharacter
	humanoid = character:WaitForChild("Humanoid")
	animationTrack = humanoid:LoadAnimation(somersaultAnimation)
	animationTrack.Priority = Enum.AnimationPriority.Action4

	-- Reconnect events for the new character
	humanoid.StateChanged:Connect(onStateChanged)
end)