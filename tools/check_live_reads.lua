-- Run at the MAIN MENU after changing UE4SS or its layout files. Reads object properties from live widgets, which is
-- the operation that crashed the game on 2026-12-28 (wrong vtable offsets). Each step is flushed to disk first, so
-- the last line of .dev/check.txt shows how far it got if the game crashes.
local f = assert(io.open("Z:/home/movermeyer/src/github.com/movermeyer/abiotic_ui_mod/.dev/check.txt", "w"))
local function log(...) f:write(string.format(...), "\n"); f:flush() end
print("[CraftableFilter] live read check loaded\n")
ExecuteInGameThread(function()
    local ok, err = pcall(function()
        local all = FindAllOf("UserWidget") or {}
        log("live widgets: %d", #all)
        for i = 1, math.min(#all, 60) do
            local w = all[i]
            log("%d %s", i, w:GetClass():GetFName():ToString())
            local tree = w.WidgetTree
            log("   tree valid=%s", tostring(tree:IsValid()))
            if tree:IsValid() then log("   root valid=%s", tostring(tree.RootWidget:IsValid())) end
        end
    end)
    log("DONE ok=%s %s", tostring(ok), tostring(err)); f:close()
    print("[CraftableFilter] live read check finished\n")
end)
