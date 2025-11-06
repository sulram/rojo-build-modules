--!strict
-- Client Bootstrap
-- Minimal bootstrap for modular architecture compatibility

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Players = game:GetService("Players")

print("[Bootstrap] Client starting...")

-- For now, just ensure the modules folder exists
local modules = ReplicatedStorage:WaitForChild("modules")

print("[Bootstrap] Client bootstrap complete - maintaining original functionality")