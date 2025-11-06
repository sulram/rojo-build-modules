local ReplicatedStorage = game:GetService("ReplicatedStorage")
local modules = ReplicatedStorage:WaitForChild("modules")
local Players = game:GetService("Players")

-- Get reference to remote event instance
local EventSoundPlay = modules.sound.shared.EventSoundPlay
local SoundUtil = require(ReplicatedStorage.modules.sound.shared.SoundUtil)
local CharUtil = require(ReplicatedStorage.utils.CharUtil)
local Debug = require(ReplicatedStorage.utils.Debug)

local player = Players.LocalPlayer

local function onEventSoundPlay(soundName, notFromPosition)
	Debug.print('sound event', player, soundName)
	local sound = game.SoundService:WaitForChild(soundName) :: Sound
	local tableChar = CharUtil.getChar(player)
	if notFromPosition  then
		sound:Play()
		Debug.print("sound::"..soundName.."::play")
	else
		SoundUtil.PlaySoundAtPosition(tableChar.pos, sound)
		Debug.print("sound::"..soundName.."::onPosition")
	end
	
end

-- Connect function to event
EventSoundPlay.OnClientEvent:Connect(onEventSoundPlay)