--!strict
-- Module configuration for the project
-- Easy to comment out modules during development
--
-- FLAGS EXPLANATION:
-- Each module has flags that determine where its code will be built:
--   h = sHared  - Code goes to ReplicatedStorage/modules/[name]/shared (client & server access)
--   c = Client  - Code goes to StarterPlayer/StarterPlayerScripts/modules/[name]/client
--   s = Server  - Code goes to ServerScriptService/modules/[name]/server
--   * = Special - Code goes directly to ReplicatedStorage/modules/[name] (no subfolders)
--
-- EXAMPLES:
--   "hc"  = shared + client (ReplicatedStorage shared folder + StarterPlayerScripts client folder)
--   "hcs" = shared + client + server (all three locations)
--   "hs"  = shared + server (ReplicatedStorage shared folder + ServerScriptService server folder)
--   "c"   = client only (StarterPlayerScripts client folder)
--   "*"   = special module with no subfolders (e.g., libraries, packages)
--
-- This allows flexible module architecture - use shared code where both client/server need it,
-- and separate client/server code for environment-specific logic.

return {
   
    sound = "hcs",
    sprint = "hc",
    doublejump = "c"
    
}