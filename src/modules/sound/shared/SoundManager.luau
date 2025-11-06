local SoundManager = {}
SoundManager.__index = SoundManager

local ContentProvider = game:GetService("ContentProvider")
local SoundService = game:GetService("SoundService")
local CombatConfig = require(script.Parent.CombatConfig)

function SoundManager.new()
	local self = setmetatable({}, SoundManager)
	
	self.soundCache = {}
	self.preloadedAssets = {}
	
	-- Preload sounds if enabled
	if CombatConfig.settings.preloadSounds then
		self:PreloadAllSounds()
	end
	
	return self
end

function SoundManager:PreloadAllSounds()
	local assetsToPreload = {}
	
	-- Collect all unique sound asset IDs
	for attackName, attack in pairs(CombatConfig.attacks) do
		if attack.sounds then
			for soundType, assetId in pairs(attack.sounds) do
				if assetId and not self.preloadedAssets[assetId] then
					table.insert(assetsToPreload, assetId)
					self.preloadedAssets[assetId] = true
				end
			end
		end
	end
	
	-- Preload all assets
	if #assetsToPreload > 0 then
		spawn(function()
			local success, err = pcall(function()
				ContentProvider:PreloadAsync(assetsToPreload)
			end)
			if success then
				print("[SoundManager] Preloaded", #assetsToPreload, "combat sounds")
			else
				warn("[SoundManager] Failed to preload sounds:", err)
			end
		end)
	end
end

function SoundManager:GetOrCreateSound(assetId, parent)
	if not assetId then return nil end
	
	-- Check cache first
	local cacheKey = assetId .. "_" .. tostring(parent)
	if self.soundCache[cacheKey] then
		return self.soundCache[cacheKey]
	end
	
	-- Create new sound
	local sound = Instance.new("Sound")
	sound.SoundId = assetId
	sound.Volume = CombatConfig.settings.soundVolume
	sound.Parent = parent
	
	-- Cache it
	self.soundCache[cacheKey] = sound
	
	return sound
end

function SoundManager:PlayAttackSound(attackName, soundType, character)
	local attackConfig = CombatConfig.attacks[attackName]
	if not attackConfig or not attackConfig.sounds then
		return
	end
	
	local assetId = attackConfig.sounds[soundType]
	if not assetId then
		return
	end
	
	-- Play sound from character's HumanoidRootPart for 3D audio
	local rootPart = character:FindFirstChild("HumanoidRootPart")
	local parent = rootPart or character
	
	local sound = self:GetOrCreateSound(assetId, parent)
	if sound then
		sound:Play()
	end
end

function SoundManager:CleanupSounds(character)
	-- Remove sounds when character is removed/respawned
	local soundsToRemove = {}
	
	for cacheKey, sound in pairs(self.soundCache) do
		if sound.Parent and (sound.Parent == character or sound.Parent:IsDescendantOf(character)) then
			sound:Destroy()
			table.insert(soundsToRemove, cacheKey)
		end
	end
	
	-- Remove from cache after iteration to avoid modifying during iteration
	for _, cacheKey in pairs(soundsToRemove) do
		self.soundCache[cacheKey] = nil
	end
	
	print("[SoundManager] Cleaned up", #soundsToRemove, "sounds from old character")
end

return SoundManager