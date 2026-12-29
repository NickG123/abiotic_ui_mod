-- Development probe: writes the live widget trees of the journal recipe pages to .dev/journal.txt. Read-only.
-- Item and recipe names are never written, only whether they are unlocked/hidden.
local OUT = "Z:/home/movermeyer/src/github.com/movermeyer/abiotic_ui_mod/.dev/journal.txt"
local function try(f, ...)
    local r = table.pack(pcall(f, ...))
    if r[1] then return table.unpack(r, 2, r.n) end
    return "<err " .. tostring(r[2]):sub(1, 90) .. ">"
end
local function name(o) return o:GetFName():ToString() end
local function class(o) return o:GetClass():GetFName():ToString() end
local f

local function slotInfo(w)
    return try(function()
        local s = w.Slot
        if not s:IsValid() then return "" end
        local c = class(s)
        if c == "CanvasPanelSlot" then
            local o, a = s.LayoutData.Offsets, s.LayoutData.Anchors
            return string.format("%s off=(%.0f,%.0f,%.0f,%.0f) anch=(%.2f,%.2f)-(%.2f,%.2f) align=(%.2f,%.2f) z=%d auto=%s", c,
                o.Left, o.Top, o.Right, o.Bottom, a.Minimum.X, a.Minimum.Y, a.Maximum.X, a.Maximum.Y,
                s.LayoutData.Alignment.X, s.LayoutData.Alignment.Y, s.ZOrder, tostring(s.bAutoSize))
        end
        return c
    end)
end

local function walk(w, depth, maxDepth)
    if depth > maxDepth or not w or not w:IsValid() then return end
    f:write(string.rep("  ", depth), class(w), " ", name(w), " vis=", tostring(try(function() return w:GetVisibility() end)), " ", slotInfo(w), "\n")
    if try(function() return w:IsA("/Script/UMG.PanelWidget") end) == true then
        local n = w:GetChildrenCount()
        f:write(string.rep("  ", depth), "  children=", tostring(n), "\n")
        for i = 0, math.min(n, 40) - 1 do walk(w:GetChildAt(i), depth + 1, maxDepth) end
    end
end

local function tree(label, w, maxDepth)
    f:write("\n#### ", label, " ")
    if not w or not w:IsValid() then f:write("INVALID\n"); return end
    f:write(try(function() return w:GetFullName() end), "\n")
    local r = try(walk, w.WidgetTree.RootWidget, 1, maxDepth or 8)
    if type(r) == "string" then f:write(r, "\n") end
    f:flush()
end

print("[CraftableFilter] journal probe loaded\n")
ExecuteInGameThread(function()
    f = assert(io.open(OUT, "w")); f:setvbuf("no")
    local ok, err = pcall(function()
        for _, cn in ipairs({ "W_Player_Journal_Main_C", "W_PlayerInventory_Main_C", "Abiotic_PlayerCharacter_C" }) do
            for _, o in ipairs(FindAllOf(cn) or {}) do f:write("instance ", o:GetFullName(), "\n") end
        end
        local journal
        for _, o in ipairs(FindAllOf("W_Player_Journal_Main_C") or {}) do
            if try(function() return o.W_Compendium_SoupRecipes.SoupListGridPanel:IsValid() end) == true then journal = o end
        end
        if not journal then f:write("no live journal\n"); return end
        f:write("LIVE ", journal:GetFullName(), " page=", tostring(try(function() return journal.CurrentPage end)), "\n")
        f:write("switcher active=", tostring(try(function() return name(journal.JournalWidgetSwitcher:GetActiveWidget()) end)), "\n")
        tree("soups", journal.W_Compendium_SoupRecipes); tree("brews", journal.W_Compendium_BrewRecipes)
        tree("distillations", journal.W_Compendium_Distillations); tree("index", journal.W_Compendium_Index)
        local inv
        for _, o in ipairs(FindAllOf("W_Inventory_CraftingArea_C") or {}) do
            if try(function() return o.CheckBox_FilterByAvailable:IsValid() end) == true then inv = o end
        end
        if inv then
            f:write("\n#### crafting filter checkbox\n")
            local w = inv.CheckBox_FilterByAvailable
            for _ = 1, 4 do
                if not w or not w:IsValid() then break end
                walk(w, 1, 2); w = w:GetParent()
            end
            f:write("text widget:\n"); walk(inv.FilterByAvailableText, 1, 1)
            f:write("label: ", tostring(try(function() return inv.FilterByAvailableText:GetText():ToString() end)), "\n")
        end
        local p
        for _, o in ipairs(FindAllOf("Abiotic_PlayerCharacter_C") or {}) do
            if try(function() return o:IsLocallyControlled() end) == true then p = o end
        end
        if p then
            f:write("\n#### player authority=", tostring(try(function() return p:HasAuthority() end)), "\n")
            local g = p.CharacterProgressionComponent
            for _, a in ipairs({ "ItemsPickedUpArray", "RecipesUnlockedArray", "ItemsDistilled" }) do
                f:write(a, " count=", tostring(try(function() return #g[a] end)), "\n")
            end
            for _, i in ipairs({ "CharacterInventory", "CharacterHotbarInventory", "CharacterEquipSlotInventory" }) do
                f:write(i, " slots=", tostring(try(function() return #p[i].CurrentInventory end)), "\n")
            end
        end
    end)
    f:write("\nDONE ", tostring(ok), " ", tostring(err), "\n"); f:close()
    print("[CraftableFilter] journal probe written\n")
end)
