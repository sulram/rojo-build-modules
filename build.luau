--!strict
-- Lune build script with external module config

local fs = require("@lune/fs")
local serde = require("@lune/serde")
local process = require("@lune/process")
local task = require("@lune/task")
local datetime = require("@lune/datetime")

-- Load module configuration
local modules = require("./build-modules")

-- Helper to get timestamp
local function getTimestamp(): string
    local now = datetime.now()
    return now:formatLocalTime("%H:%M:%S")
end

-- Helper to check flags
local function hasFlag(flags: string, flag: string): boolean
    return string.find(flags, flag) ~= nil
end

-- Build project structure
local function buildProject()
    local project = {
        name = "my-modular-game",
        tree = {
            ["$className"] = "DataModel",
            
            ReplicatedStorage = {
                ["$className"] = "ReplicatedStorage",
                modules = { ["$className"] = "Folder" },
                utils = { ["$path"] = "src/shared/utils" }
            },
            
            ServerScriptService = {
                ["$className"] = "ServerScriptService",
                Bootstrap = { ["$path"] = "src/server/Bootstrap.server.lua" },
                modules = { ["$className"] = "Folder" }
            },
            
            StarterPlayer = {
                ["$className"] = "StarterPlayer",
                ["$properties"] = { EnableMouseLockOption = false },
                StarterPlayerScripts = {
                    ["$className"] = "StarterPlayerScripts",
                    Bootstrap = { ["$path"] = "src/client/Bootstrap.client.lua" },
                    modules = { ["$className"] = "Folder" }
                }
            },
            
            Workspace = {
                ["$properties"] = { FilteringEnabled = true }
            },
            
            SoundService = {
                ["$properties"] = { RespectFilteringEnabled = true }
            }
        }
    }

    -- Add modules to project
    for name, flags in pairs(modules) do
        if hasFlag(flags, "*") then
            -- Special modules (no subfolders)
            project.tree.ReplicatedStorage.modules[name] = {
                ["$path"] = `src/modules/{name}`
            }
        else
            -- Regular modules with subfolders
            if hasFlag(flags, "h") then
                project.tree.ReplicatedStorage.modules[name] = {
                    ["$className"] = "Folder",
                    shared = { ["$path"] = `src/modules/{name}/shared` }
                }
            end
            
            if hasFlag(flags, "s") then
                project.tree.ServerScriptService.modules[name] = {
                    ["$className"] = "Folder",
                    server = { ["$path"] = `src/modules/{name}/server` }
                }
            end
            
            if hasFlag(flags, "c") then
                project.tree.StarterPlayer.StarterPlayerScripts.modules[name] = {
                    ["$className"] = "Folder",
                    client = { ["$path"] = `src/modules/{name}/client` }
                }
            end
        end
    end
    
    return project
end

-- Main build function
local function build()
    local project = buildProject()
    local json = serde.encode("json", project, true)
    fs.writeFile("playground.project.json", json)
    print(`[{getTimestamp()}] ✓ Generated playground.project.json`)

    -- Show active modules
    local count = 0
    for _ in pairs(modules) do count += 1 end
    print(`[{getTimestamp()}] 📦 Active modules: {count}`)
end

-- Run build
build()

-- Handle command line arguments
local command = process.args[1]

if command == "--watch" then
    print(`[{getTimestamp()}] 👀 Watching build-modules.luau for changes...`)
    
    local function watchAndRebuild()
        local lastContent = ""
        if fs.isFile("build-modules.luau") then
            lastContent = fs.readFile("build-modules.luau")
        end
        
        while true do
            task.wait(1)
            local currentContent = ""
            if fs.isFile("build-modules.luau") then
                currentContent = fs.readFile("build-modules.luau")
            end
            
            if currentContent ~= lastContent then
                print(`\n[{getTimestamp()}] 🔄 Module config changed, rebuilding...`)
                
                -- Parse the build-modules file directly to bypass require cache
                local success, newModules = pcall(function()
                    -- Execute the file content as Lua code
                    local moduleCode = fs.readFile("build-modules.luau")
                    local func = loadstring(moduleCode)
                    if func then
                        return func()
                    else
                        error("Could not parse build-modules.luau")
                    end
                end)
                
                if success then
                    modules = newModules
                    build()
                    print(`[{getTimestamp()}] ✅ Rebuild complete, watching for changes...`)
                else
                    print(`[{getTimestamp()}] ❌ Could not reload modules - please restart the watch process`)
                    print("   Error:", newModules)
                end
                
                lastContent = currentContent
            end
        end
    end
    
    watchAndRebuild()
end