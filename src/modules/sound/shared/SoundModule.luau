--!strict
local SoundService = game:GetService("SoundService")
local TweenService = game:GetService("TweenService")
local RunService = game:GetService("RunService")

local SoundModule = {}
SoundModule.__index = SoundModule

export type SoundConfig = {
    id: string,
    volume: number?,
    pitch: number?,
    looped: boolean?,
    parent: Instance?
}

export type Sound3DConfig = SoundConfig & {
    position: Vector3 | Instance,
    maxDistance: number?,
    emitterSize: number?,
    rollOffMode: Enum.RolloffMode?
}

type SoundCache = {[string]: Sound}
type ServiceLocator = {
    get: (string) -> any,
    has: (string) -> boolean
}

function SoundModule.new()
    local self = setmetatable({}, SoundModule)
    
    -- Private state
    self._cache = {} :: SoundCache
    self._activeSounds = {} :: {Sound}
    self._masterVolume = 1
    self._categoryVolumes = {
        Music = 1,
        SFX = 1,
        UI = 1,
        Voice = 1
    }
    
    return self
end

function SoundModule:Init(locator: ServiceLocator)
    self.locator = locator
    
    -- Get EventBus for sound events
    if locator.has("EventBus") then
        self.eventBus = locator.get("EventBus")
        
        -- Listen for volume change events
        self.eventBus.on("SetMasterVolume", function(volume: number)
            self:SetMasterVolume(volume)
        end)
        
        self.eventBus.on("SetCategoryVolume", function(category: string, volume: number)
            self:SetCategoryVolume(category, volume)
        end)
    end
end

-- Preload sounds for better performance
function SoundModule:Preload(sounds: {[string]: string})
    for name, assetId in pairs(sounds) do
        if not self._cache[name] then
            local sound = Instance.new("Sound")
            sound.SoundId = assetId
            sound.Parent = SoundService
            sound.Volume = 0
            sound:Play()
            sound:Stop()
            
            self._cache[name] = sound
        end
    end
end

-- Play a 2D sound
function SoundModule:Play(nameOrId: string, config: SoundConfig?): Sound
    config = config or {}
    
    -- Check cache first
    local sound: Sound
    if self._cache[nameOrId] then
        sound = self._cache[nameOrId]:Clone()
    else
        sound = Instance.new("Sound")
        sound.SoundId = nameOrId:match("rbxassetid://") and nameOrId or "rbxassetid://" .. nameOrId
    end
    
    -- Apply config
    sound.Volume = (config.volume or 1) * self:_getEffectiveVolume("SFX")
    sound.Pitch = config.pitch or 1
    sound.Looped = config.looped or false
    sound.Parent = config.parent or SoundService
    
    -- Track active sound
    table.insert(self._activeSounds, sound)
    
    -- Auto-cleanup on end
    sound.Ended:Connect(function()
        local idx = table.find(self._activeSounds, sound)
        if idx then
            table.remove(self._activeSounds, idx)
        end
        sound:Destroy()
    end)
    
    sound:Play()
    
    -- Emit event if available
    if self.eventBus then
        self.eventBus.emit("SoundPlayed", nameOrId, config)
    end
    
    return sound
end

-- Play a 3D positioned sound
function SoundModule:Play3D(nameOrId: string, config: Sound3DConfig): Sound
    local sound = self:Play(nameOrId, config)
    
    -- Configure 3D properties
    sound.RollOffMode = config.rollOffMode or Enum.RolloffMode.Linear
    sound.RollOffMaxDistance = config.maxDistance or 50
    sound.EmitterSize = config.emitterSize or 10
    
    -- Handle position
    if typeof(config.position) == "Instance" then
        -- Attach to part
        local attachment = Instance.new("Attachment")
        attachment.Parent = config.position
        sound.Parent = attachment
        
        -- Clean up attachment when sound ends
        sound.Ended:Connect(function()
            attachment:Destroy()
        end)
    else
        -- Static position
        local part = Instance.new("Part")
        part.Anchored = true
        part.CanCollide = false
        part.CanQuery = false
        part.CanTouch = false
        part.Transparency = 1
        part.Position = config.position
        part.Parent = workspace
        
        sound.Parent = part
        
        -- Clean up part when sound ends
        sound.Ended:Connect(function()
            part:Destroy()
        end)
    end
    
    return sound
end

-- Play UI sound (always 2D, ignores 3D listener)
function SoundModule:PlayUI(nameOrId: string, config: SoundConfig?): Sound
    config = config or {}
    config.parent = config.parent or SoundService
    
    local sound = self:Play(nameOrId, config)
    sound.Volume = (config.volume or 1) * self:_getEffectiveVolume("UI")
    
    return sound
end

-- Fade sound in/out
function SoundModule:Fade(sound: Sound, targetVolume: number, duration: number): Tween
    local tween = TweenService:Create(
        sound,
        TweenInfo.new(duration, Enum.EasingStyle.Linear),
        {Volume = targetVolume * self:_getEffectiveVolume("SFX")}
    )
    
    tween:Play()
    
    if targetVolume == 0 then
        tween.Completed:Connect(function()
            sound:Stop()
            sound:Destroy()
        end)
    end
    
    return tween
end

-- Stop all sounds
function SoundModule:StopAll(fadeOut: number?)
    for _, sound in ipairs(self._activeSounds) do
        if fadeOut and fadeOut > 0 then
            self:Fade(sound, 0, fadeOut)
        else
            sound:Stop()
            sound:Destroy()
        end
    end
    
    table.clear(self._activeSounds)
end

-- Volume controls
function SoundModule:SetMasterVolume(volume: number)
    self._masterVolume = math.clamp(volume, 0, 1)
    self:_updateAllVolumes()
end

function SoundModule:SetCategoryVolume(category: string, volume: number)
    if self._categoryVolumes[category] then
        self._categoryVolumes[category] = math.clamp(volume, 0, 1)
        self:_updateAllVolumes()
    end
end

-- Private methods
function SoundModule:_getEffectiveVolume(category: string): number
    local categoryVolume = self._categoryVolumes[category] or 1
    return self._masterVolume * categoryVolume
end

function SoundModule:_updateAllVolumes()
    -- Update all active sounds based on their categories
    -- This is simplified - in production you'd track sound categories
    for _, sound in ipairs(self._activeSounds) do
        sound.Volume = sound.Volume -- Maintain relative volume
    end
end

-- Cleanup
function SoundModule:Destroy()
    self:StopAll()
    
    for _, sound in pairs(self._cache) do
        sound:Destroy()
    end
    
    table.clear(self._cache)
    table.clear(self._activeSounds)
end

return SoundModule