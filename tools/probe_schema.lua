-- Development probe: writes structure (never recipe contents) to .dev/schema2.txt
local OUT = "Z:/home/movermeyer/src/github.com/movermeyer/abiotic_ui_mod/.dev/schema2.txt"
local CLASSES = { "W_InventoryItemSlot_C", "Abiotic_InventoryComponent_C", "Abiotic_PlayerCharacter_C",
    "W_ItemListCheckbox_C", "W_RecipeFilterTab_C", "W_Inventory_CraftingArea_C", "W_Compendium_Index_C" }
local STRUCTS = { "AbioticRecipe", "AbioticItemInput", "AnyItemRowHandle", "AbioticInventoryItemSlot",
    "AbioticInventoryChangeableData", "GlobalItemRowHandle", "RecipeSubstituteRowHandle", "SoupRecipeRowHandle",
    "BrewingRecipeRowHandle", "ItemDistillationRowHandle", "DistillationEntry", "RecipeSubstitute",
    "AbioticRecipeSubstitute", "DataTableRowHandle" }

local function try(f, ...)
    local r = table.pack(pcall(f, ...))
    if r[1] then return table.unpack(r, 2, r.n) end
    return "<err>"
end
local function str(o) return o:GetFName():ToString() end
local function describe(p)
    local kind = try(function() return str(p:GetClass()) end)
    local extra = try(function()
        if kind == "ObjectProperty" then return str(p:GetPropertyClass()) end
        if kind == "StructProperty" then return str(p:GetStruct()) end
        if kind == "ArrayProperty" then
            local i = p:GetInner()
            if i:IsA(PropertyTypes.StructProperty) then return "of " .. str(i:GetStruct()) end
            if i:IsA(PropertyTypes.ObjectProperty) then return "of " .. str(i:GetPropertyClass()) end
            return "of " .. str(i:GetClass())
        end
        return ""
    end)
    return string.format("%s: %s %s", try(str, p), kind, extra)
end
local function dump(f, s, indent) s:ForEachProperty(function(p) f:write(indent, describe(p), "\n") end) end

print("[CraftableFilter] schema2 probe loaded\n")
ExecuteInGameThread(function()
    local f = assert(io.open(OUT, "w"))
    for _, name in ipairs(STRUCTS) do
        local any = false
        for _, kind in ipairs({ "ScriptStruct", "UserDefinedStruct" }) do
            for _, st in ipairs(FindObjects(0, kind, name, 0, 0, false) or {}) do
                any = true
                f:write("\n#### ", st:GetFullName(), "\n"); try(dump, f, st, "    ")
            end
        end
        if not any then f:write("\n#### NO STRUCT ", name, "\n") end
    end
    f:write("\n#### ALL TABLES\n")
    for _, t in ipairs(FindAllOf("DataTable") or {}) do
        local n = t:GetFullName()
        if n:find("Recipe") or n:find("Distill") or n:find("Substitut") or n:find("ItemTable") then f:write("    ", n, "\n") end
    end
    f:write("\n#### LIBRARY FUNCTIONS\n")
    for _, fn in ipairs(FindAllOf("Function") or {}) do
        local n = fn:GetFullName()
        if n:find("^Function /Script/AbioticFactor") and (n:find("Recipe") or n:find("Substitut") or n:find("Distill") or n:find("GlobalItem") or n:find("AnyItem")) then
            f:write("    ", n, "\n"); try(dump, f, fn, "        ")
        end
    end
    f:flush()
    for _, name in ipairs(CLASSES) do
        local class = (FindObjects(1, "WidgetBlueprintGeneratedClass", name, 0, 0, false) or {})[1]
            or (FindObjects(1, "BlueprintGeneratedClass", name, 0, 0, false) or {})[1]
        if class and class:IsValid() then
            f:write("\n#### ", class:GetFullName(), " super=", try(function() return str(class:GetSuperStruct()) end), "\n")
            try(dump, f, class, "    ")
            f:write("  -- functions\n")
            try(function() class:ForEachFunction(function(fn) f:write("    ", str(fn), "()\n"); try(dump, f, fn, "        ") end) end)
        else f:write("\n#### NOT LOADED ", name, "\n") end
        f:flush()
    end
    f:write("\nDONE\n"); f:close()
    print("[CraftableFilter] schema2 written\n")
end)
