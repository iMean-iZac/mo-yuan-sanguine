-- luacheck settings. UE4SS runs Lua 5.4.
std = "lua54"
max_line_length = 120

-- Globals that UE4SS gives every Lua mod (read-only for us).
read_globals = {
    "RegisterHook", "UnregisterHook", "RegisterKeyBind", "IsKeyBindRegistered",
    "NotifyOnNewObject", "RegisterCustomEvent", "RegisterInitGameStatePostHook",
    "RegisterBeginPlayPostHook", "RegisterLoadMapPostHook", "RegisterConsoleCommandHandler",
    "RegisterConsoleCommandGlobalHandler", "RegisterProcessConsoleExecPreHook",
    "ExecuteInGameThread", "ExecuteAsync", "ExecuteWithDelay", "LoopAsync", "LoopInGameThreadWithDelay",
    "FindFirstOf", "FindAllOf", "FindObject", "FindObjects", "StaticFindObject", "StaticConstructObject",
    "LoadAsset", "CreateInvalidObject", "FName", "FText", "UEHelpers",
    "Key", "ModifierKey", "PropertyTypes", "EObjectFlags", "EInternalObjectFlags",
    "ModRef", "IterateGameDirectories", "print", "UE4SS",
}

-- busted test files (spec/): busted's globals (describe, it, assert ...).
files["spec/"] = { std = "+busted" }
