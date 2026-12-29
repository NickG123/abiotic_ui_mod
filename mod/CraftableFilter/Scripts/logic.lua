-- Decides which group each recipe entry belongs to. Pure Lua: no game access, so selftest.lua can cover it.
--
-- No-spoiler rule: groups may only follow from what the game already shows. Anything undiscovered, or anything the mod
-- cannot read, counts as unknown. A recipe that is still unnamed in the game stays unnamed in every group.
local M = {}

-- entry: { known = bool, ingredients = { { row = string, count = int, hidden = bool, options = {row, ...} | nil } } }
--   hidden: the game shows this slot as "?".
--   options: the items that satisfy an "any of these" ingredient.
-- carried: { [row] = count }
function M.available(entry, carried)
    if not entry or not entry.ingredients or #entry.ingredients == 0 then return false end

    local left = {}
    for row, count in pairs(carried) do left[row] = count end

    -- Exact ingredients first; the same item can be listed more than once, so counts are taken off as we go.
    local flexible = {}
    for _, need in ipairs(entry.ingredients) do
        if need.hidden ~= false then return false end
        local count = math.max(need.count or 1, 1)
        if need.options then
            for _ = 1, count do flexible[#flexible + 1] = need.options end
        else
            if not need.row or (left[need.row] or 0) < count then return false end
            left[need.row] = left[need.row] - count
        end
    end

    -- Then one carried item per "any of these" unit, backtracking when two groups compete for the same item.
    local function assign(i)
        local options = flexible[i]
        if not options then return true end
        for _, row in ipairs(options) do
            if (left[row] or 0) > 0 then
                left[row] = left[row] - 1
                if assign(i + 1) then return true end
                left[row] = left[row] + 1
            end
        end
        return false
    end
    return assign(1)
end

-- What the groups need to know about an entry:
--   known     the player has made it (the game shows its name)
--   revealed  the game shows every ingredient
--   can       every ingredient is revealed and carried
function M.classify(entry, carried)
    local c = { known = false, revealed = false, can = false }
    if not entry or not entry.ingredients then return c end
    c.known = entry.known == true
    c.revealed = #entry.ingredients > 0
    for _, need in ipairs(entry.ingredients) do
        if need.hidden ~= false then c.revealed = false end
    end
    c.can = M.available(entry, carried)
    return c
end

-- 1 new and can be made, 2 known and can be made, 3 new with every ingredient revealed but not all carried, 4 known,
-- 5 new with an ingredient the game still shows as "?". Nothing finer, so a group never hints at anything undiscovered.
function M.group(c)
    if c.can then return c.known and 2 or 1 end
    if c.known then return 4 end
    return c.revealed and 3 or 5
end

-- Whether an entry uses an item, going only by slots the game shows. discovered: the player has already found this item,
-- so the game shows it in every recipe, even if this slot has not been refreshed yet.
function M.uses(entry, row, discovered)
    for _, need in ipairs(entry and entry.ingredients or {}) do
        if need.row == row and (need.hidden == false or discovered == true) then return true end
        if need.hidden == false then
            for _, option in ipairs(need.options or {}) do if option == row then return true end end
        end
    end
    return false
end

-- Grid cells for the shown entries, without gaps; every group starts on a new row.
-- cells: { { shown = bool, group = int, rank = int or nil } } in the game's order; rank orders entries inside a group.
-- Returns { { row, col, band } or false } in the same order, and the bands: { { group, row } }.
function M.layout(cells, columns)
    local order, out, bands = {}, {}, {}
    for i, c in ipairs(cells) do
        out[i] = false
        if c.shown then order[#order + 1] = i end
    end
    table.sort(order, function(a, b)
        local x, y = cells[a], cells[b]
        if x.group ~= y.group then return x.group < y.group end
        if (x.rank or 0) ~= (y.rank or 0) then return (x.rank or 0) < (y.rank or 0) end
        return a < b
    end)
    local row, col = 0, 0
    for n, i in ipairs(order) do
        local group = cells[i].group
        if n == 1 or group ~= bands[#bands].group then
            if col > 0 then row, col = row + 1, 0 end
            bands[#bands + 1] = { group = group, row = row }
        end
        out[i] = { row = row, col = col, band = #bands }
        col = col + 1
        if col == columns then row, col = row + 1, 0 end
    end
    return out, bands
end

-- For a page that is one vertical stack: how far to shift each entry so the chosen ones come first, under a heading.
-- items: { { height = number, first = bool } } in the game's order. The heading is the last widget of the stack.
-- Returns the shifts and the heading's shift; all zero and nil when nothing is chosen.
function M.stack(items, headingHeight)
    local chosen, total = 0, 0
    for _, item in ipairs(items) do
        total = total + item.height
        if item.first then chosen = chosen + item.height end
    end
    local shifts, any = {}, false
    local from, first, rest = 0, headingHeight, headingHeight + chosen
    for i, item in ipairs(items) do
        if item.first then
            shifts[i], first, any = first - from, first + item.height, true
        else
            shifts[i], rest = rest - from, rest + item.height
        end
        from = from + item.height
    end
    if any then return shifts, -total end
    for i in ipairs(items) do shifts[i] = 0 end
    return shifts, nil
end

-- Tooltip: the game writes "(used in 16 soup recipes)"; the mod's lines follow the same wording.
local OWN_LINES = { "^%(used in %d+ brew recipes?%)$", "^%(distills to .+%)$" }

-- facts: { brews = int, distillsTo = { name, ... } }
function M.tooltipLines(facts)
    local out = {}
    if facts.brews > 0 then out[1] = string.format("(used in %d brew recipe%s)", facts.brews, facts.brews == 1 and "" or "s") end
    for _, item in ipairs(facts.distillsTo) do out[#out + 1] = "(distills to " .. item .. ")" end
    return out
end

-- The text the tooltip should have: the game's own line, if it shows one, and then the mod's lines. Lines the mod added
-- earlier, possibly for another item, are dropped first. An empty result means the text should be hidden.
function M.tooltipText(current, lines)
    local out = {}
    for line in current:gmatch("[^\r\n]+") do
        local own = false
        for _, pattern in ipairs(OWN_LINES) do own = own or line:find(pattern) ~= nil end
        if not own then out[#out + 1] = line end
    end
    for _, line in ipairs(lines) do out[#out + 1] = line end
    return table.concat(out, "\n")
end

return M
