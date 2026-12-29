-- Development probe: how each recipe entry's slots are stored, to .dev/entries.txt. Read-only.
-- A row name is written only when the game itself shows that slot; hidden ones are written as "?".
local OUT = "Z:/home/movermeyer/src/github.com/movermeyer/abiotic_ui_mod/.dev/entries.txt"
local f
local function slot(label, w)
    if not w:IsValid() then return label .. "=none" end
    local hidden = w.HiddenItem
    local row = hidden == false and w.ItemInSlot.ItemDataTable.RowName:ToString() or "?"
    return string.format("%s[%s hidden=%s sub=%s n=%d empty=%s vis=%d]", label, row, tostring(hidden),
        tostring(w.IsRecipeSubstitute), w.ItemInSlot.ChangeableData.CurrentStack, tostring(w.Empty), w:GetVisibility())
end
local PAGES = {
    { "W_Compendium_SoupRecipes", "SoupListGridPanel", { "Item1", "Item2", "Item3", "Item4" }, "Unlocked", 24 },
    { "W_Compendium_BrewRecipes", "SoupListGridPanel", { "Item1" }, "Unlocked", 12 },
    { "W_Compendium_Distillations", "StackPanel", { "PrimaryDistillationItem" }, "AtLeastOneDistillation", 15 },
}
ExecuteInGameThread(function()
    f = assert(io.open(OUT, "w")); f:setvbuf("no")
    local ok, err = pcall(function()
        for _, j in ipairs(FindAllOf("W_Player_Journal_Main_C") or {}) do
            if j.JournalWidgetSwitcher:IsValid() and j.JournalWidgetSwitcher:GetActiveWidget():IsValid() then
                for _, p in ipairs(PAGES) do
                    local panel = j[p[1]][p[2]]
                    f:write("\n#### ", p[1], " children=", tostring(panel:GetChildrenCount()), "\n")
                    for i = 0, math.min(panel:GetChildrenCount(), p[5]) - 1 do
                        local e, out = panel:GetChildAt(i), {}
                        for _, s in ipairs(p[3]) do out[#out + 1] = slot(s, e[s]) end
                        f:write(string.format("%2d unlocked=%s vis=%d %s\n", i, tostring(e[p[4]]), e:GetVisibility(), table.concat(out, " ")))
                    end
                end
                return
            end
        end
        f:write("no live journal\n")
    end)
    f:write("DONE ", tostring(ok), " ", tostring(err), "\n"); f:close()
end)
print("[CraftableFilter] entry probe loaded\n")
