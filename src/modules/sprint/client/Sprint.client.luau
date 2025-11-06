local ReplicatedStorage = game:GetService("ReplicatedStorage")
local modules = ReplicatedStorage:WaitForChild("modules")

local UserInputService = game:GetService("UserInputService")
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")
local player = game.Players.LocalPlayer

local StaminaUI = require(modules.sprint.shared.StaminaUI)
local Easing = require(ReplicatedStorage.utils.Easing)
local Debug = require(ReplicatedStorage.utils.Debug)

-- ========================================
-- KEYBOARD/GAMEPAD SPRINT SYSTEM (ORIGINAL - DO NOT MODIFY)
-- ========================================
local maxStamina = 10
local stamina = maxStamina
local runningCost = 2    -- Stamina drained per second while running
local regenRate = 1      -- Stamina regenerated per second while walking
local isRunning = false  -- Tracks if the player is trying to run (keyboard/gamepad)

local runSpeed = 28
local walkSpeed = 16

-- Fade control
local isVisible = false
local isRecovering = false

-- UI references
local uiRefs = nil
local staminaBackground = nil
local staminaFill = nil

-- ========================================
-- MOBILE AUTO-SPRINT SYSTEM (ISOLATED)
-- ========================================
local mobileMaxStamina = 10
local mobileStamina = mobileMaxStamina
local mobileRunningCost = 2
local mobileRegenRate = 1
local mobileIsRunning = false

local mobileIsVisible = false
local mobileIsRecovering = false

-- Function to initialize or re-initialize UI references
local function initUIReferences()
	uiRefs = StaminaUI.getReferences(player)
	staminaBackground = uiRefs.background
	staminaFill = uiRefs.fill
	
	-- Make sure the UI is hidden on start
	-- Set high transparency (invisible)
	staminaBackground.BackgroundTransparency = 1
	staminaFill.BackgroundTransparency = 1
	
	Debug.print("[Running] StaminaUI references initialized")
end

-- Initialize UI references on script start
initUIReferences()

-- Tween for fading in/out
local function tweenFade(uiElements, targetTransparency, duration)
	local tweenInfo = TweenInfo.new(duration, Enum.EasingStyle.Quad, Enum.EasingDirection.Out)
	for _, element in ipairs(uiElements) do
		local tween = TweenService:Create(element, tweenInfo, {BackgroundTransparency = targetTransparency})
		tween:Play()
	end
end

-- Function to calculate interpolated speed
local function calculateInterpolatedSpeed()
	local staminaPercent = stamina / maxStamina  -- Percentage of stamina remaining
	local easedPercent = Easing.InOutQuart(staminaPercent)  -- Apply easing to the percentage
	return walkSpeed + (runSpeed - walkSpeed) * easedPercent  -- Interpolate between walk and run speeds
end

local function updateStaminaBar(staminaFill, staminaBackground)
	local staminaPercent = stamina / maxStamina
	staminaFill.Size = UDim2.new(staminaPercent, 0, 1, 0)  -- Update the fill size based on stamina

	-- Fade in when starting to run, fade out only when fully recovered
	if isRunning and not isVisible then
		isVisible = true
		tweenFade({staminaBackground, staminaFill}, 0, 0.5)  -- Fade in both elements
	
	elseif not isRunning and stamina == maxStamina and isVisible then
		isVisible = false
		tweenFade({staminaBackground, staminaFill}, 1, 0.5)  -- Fade out both elements
	elseif isVisible then
		if isRecovering then
			-- Use a sine wave to adjust the transparency
			local time = tick()
			local transparency = 0.25 + 0.25 * math.sin(time * 5)  -- Pulse between 0.5 and 1.0
			staminaFill.BackgroundTransparency = transparency
		else
			staminaBackground.BackgroundTransparency = 0
			staminaFill.BackgroundTransparency = 0
		end
	end
end

local function setupRunningBehavior(character, staminaBackground, staminaFill)
	local humanoid = character:WaitForChild("Humanoid")

	-- Function to handle stamina-based running logic
	local function updateSpeed()
		if isRunning then
			humanoid.WalkSpeed = calculateInterpolatedSpeed()
		else
			humanoid.WalkSpeed = walkSpeed  -- Default walk speed
		end
	end

	-- Function to check if any tool is equipped
	local function isToolEquipped()
		local bowEquipped = player:GetAttribute("BowEquipped")
		local meleeEquipped = player:GetAttribute("MeleeEquipped")
		return bowEquipped or meleeEquipped
	end

	-- Function to toggle running
	local function onShiftOrControlInput(input, gameProcessed)
		if gameProcessed then return end

		-- Handle keyboard sprint (LeftShift/LeftControl)
		if input.KeyCode == Enum.KeyCode.LeftShift or input.KeyCode == Enum.KeyCode.LeftControl then
			if input.UserInputState == Enum.UserInputState.Begin then
				if stamina > 0 then
					isRunning = true
				end
			elseif input.UserInputState == Enum.UserInputState.End then
				isRunning = false
			end
		end

		-- Handle gamepad sprint (ButtonL2/Left Trigger) - only when no tool is equipped
		if input.KeyCode == Enum.KeyCode.ButtonL2 then
			if not isToolEquipped() then
				if input.UserInputState == Enum.UserInputState.Begin then
					if stamina > 0 then
						isRunning = true
						Debug.print("[Running] Gamepad sprint activated (LT)")
					end
				elseif input.UserInputState == Enum.UserInputState.End then
					isRunning = false
					Debug.print("[Running] Gamepad sprint deactivated (LT)")
				end
			end
		end

		updateSpeed()
	end

	-- Connect input events
	UserInputService.InputBegan:Connect(onShiftOrControlInput)
	UserInputService.InputEnded:Connect(onShiftOrControlInput)

	-- ========================================
	-- UNIFIED HEARTBEAT LOOP (DECIDES WHICH SYSTEM TO USE)
	-- ========================================
	RunService.Heartbeat:Connect(function(deltaTime)
		-- Check if mobile toggle exists (means we're on mobile device)
		local isMobileDevice = _G.MobileAutoSprintEnabled ~= nil
		local mobileToggleEnabled = _G.MobileAutoSprintEnabled == true

		if isMobileDevice then
			-- ========================================
			-- MOBILE SYSTEM (ALWAYS USED ON MOBILE DEVICES)
			-- ========================================
			local isMoving = humanoid.MoveDirection.Magnitude > 0.1

			-- Auto-sprint state machine:
			-- 1. Sprint activates when toggle ON + moving + stamina > 0
			-- 2. Sprint continues until stamina depletes to 0
			-- 3. When stamina hits 0, toggle is disabled automatically and player must re-enable it
			if mobileToggleEnabled and isMoving then
				-- If currently running, keep running until stamina depletes
				if mobileIsRunning then
					if mobileStamina > 0 then
						-- Continue sprinting
						mobileIsRunning = true
					else
						-- Stamina depleted, disable toggle and stop running
						mobileIsRunning = false
						mobileIsRecovering = true
						_G.MobileAutoSprintEnabled = false
						Debug.print("[Running] Mobile sprint auto-disabled: stamina depleted")

						-- Update sprint button visual state and internal state
						local manager = _G.MobileUIManager
						if manager then
							-- Update internal sprint state
							manager.sprintActive = false

							-- Update button visual
							if manager.buttons and manager.buttons.defaultSprint then
								local sprintButton = manager.buttons.defaultSprint
								sprintButton.BackgroundColor3 = Color3.fromRGB(66, 66, 66) -- Gray (inactive)
								sprintButton.ImageTransparency = 0.45 -- Semi-transparent
							end
						end
					end
				else
					-- Not running, and toggle is still enabled but stamina not full
					-- Player needs to wait or will start running when stamina available
					if mobileStamina > 0 then
						-- Can start sprinting again
						mobileIsRunning = true
						mobileIsRecovering = false
					end
					-- Otherwise stay in trot mode and continue recovering
				end
			else
				-- Toggle off or not moving, stop running
				mobileIsRunning = false
			end

			-- Mobile stamina consumption and regeneration
			if mobileIsRunning then
				-- Consume stamina while sprinting
				mobileStamina = mobileStamina - (mobileRunningCost * deltaTime)
				if mobileStamina <= 0 then
					mobileStamina = 0
				end
			elseif isMoving and mobileToggleEnabled and mobileStamina < mobileMaxStamina then
				-- Regenerate stamina while trotting (moving but not sprinting)
				mobileIsRecovering = true
				mobileStamina = mobileStamina + (mobileRegenRate * deltaTime)
				if mobileStamina >= mobileMaxStamina then
					mobileStamina = mobileMaxStamina
					mobileIsRecovering = false
				end
			elseif mobileStamina < mobileMaxStamina then
				-- Regenerate stamina when stopped
				mobileIsRecovering = true
				mobileStamina = mobileStamina + (mobileRegenRate * deltaTime)
				if mobileStamina >= mobileMaxStamina then
					mobileStamina = mobileMaxStamina
					mobileIsRecovering = false
				end
			end

			-- Mobile speed and UI update
			if mobileIsRunning then
				local mobileStaminaPercent = mobileStamina / mobileMaxStamina
				local easedPercent = Easing.InOutQuart(mobileStaminaPercent)
				humanoid.WalkSpeed = walkSpeed + (runSpeed - walkSpeed) * easedPercent
			else
				humanoid.WalkSpeed = walkSpeed
			end

			-- Mobile stamina bar
			local mobileStaminaPercent = mobileStamina / mobileMaxStamina
			staminaFill.Size = UDim2.new(mobileStaminaPercent, 0, 1, 0)

			if mobileIsRunning and not mobileIsVisible then
				mobileIsVisible = true
				tweenFade({staminaBackground, staminaFill}, 0, 0.5)
			elseif not mobileIsRunning and mobileStamina == mobileMaxStamina and mobileIsVisible then
				mobileIsVisible = false
				tweenFade({staminaBackground, staminaFill}, 1, 0.5)
			elseif mobileIsVisible then
				if mobileIsRecovering then
					local time = tick()
					local transparency = 0.25 + 0.25 * math.sin(time * 5)
					staminaFill.BackgroundTransparency = transparency
				else
					staminaBackground.BackgroundTransparency = 0
					staminaFill.BackgroundTransparency = 0
				end
			end

		else
			-- ========================================
			-- KEYBOARD/GAMEPAD SYSTEM (ORIGINAL)
			-- ========================================
			if isRunning then
				stamina = stamina - (runningCost * deltaTime)
				isRecovering = false
				if stamina <= 0 then
					stamina = 0
					isRunning = false
					isRecovering = true
				end
			elseif stamina < maxStamina then
				isRecovering = true
				stamina = stamina + (regenRate * deltaTime)
				if stamina > maxStamina then
					stamina = maxStamina
					isRecovering = false
				end
			end

			-- Update the stamina bar
			updateStaminaBar(staminaFill, staminaBackground)
			updateSpeed()
		end
	end)
end

-- Initial setup when the character is loaded
player.CharacterAdded:Connect(function(character)
	-- Reset keyboard/gamepad stamina state
	stamina = maxStamina
	isRunning = false
	isVisible = false
	isRecovering = false

	-- Reset mobile stamina state
	mobileStamina = mobileMaxStamina
	mobileIsRunning = false
	mobileIsVisible = false
	mobileIsRecovering = false

	-- Get fresh UI references after respawn
	initUIReferences()

	-- Set up running behavior with new references
	setupRunningBehavior(character, staminaBackground, staminaFill)

	Debug.print("[Running] StaminaUI reset after respawn")
end)

-- Setup for the current character, in case the script runs after the character has already spawned
if player.Character then
	setupRunningBehavior(player.Character, staminaBackground, staminaFill)
end