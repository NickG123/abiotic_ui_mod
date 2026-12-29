-- Tests for logic.lua. Run at every load; the mod does not start if one fails.
local logic = require("logic")

local function need(row, count, extra)
    local n = { row = row, count = count or 1, hidden = false }
    for k, v in pairs(extra or {}) do n[k] = v end
    return n
end
local function entry(...) return { ingredients = { ... } } end

local cases = {
    { "has the ingredient", true, entry(need("a")), { a = 1 } },
    { "lacks the ingredient", false, entry(need("a")), {} },
    { "too few", false, entry(need("a", 3)), { a = 2 } },
    { "exactly enough", true, entry(need("a", 3)), { a = 3 } },
    { "needs every ingredient", false, entry(need("a"), need("b")), { a = 9 } },
    { "same item listed twice adds up", false, entry(need("a"), need("a")), { a = 1 } },
    { "same item listed twice, enough", true, entry(need("a"), need("a")), { a = 2 } },
    { "any of these", true, entry(need(nil, 1, { options = { "x", "y" } })), { y = 1 } },
    { "any of these, none carried", false, entry(need(nil, 1, { options = { "x", "y" } })), { a = 1 } },
    { "any of these does not reuse an exact ingredient", false, entry(need("x"), need(nil, 1, { options = { "x", "y" } })), { x = 1 } },
    { "competing groups", true, entry(need(nil, 1, { options = { "x", "y" } }), need(nil, 1, { options = { "x" } })), { x = 1, y = 1 } },
    { "mixed items in one group", true, entry(need(nil, 2, { options = { "x", "y" } })), { x = 1, y = 1 } },
    -- no-spoiler cases
    { "hidden state unreadable", false, { ingredients = { { row = "a", count = 1 } } }, { a = 1 } },
    { "undiscovered \"any of these\"", false, entry(need(nil, 1, { hidden = true, options = { "x" } })), { x = 1 } },
    { "undiscovered ingredient", false, entry(need("a", 1, { hidden = true })), { a = 1 } },
    { "one of several undiscovered", false, entry(need("a"), need("b", 1, { hidden = true })), { a = 1, b = 1 } },
    { "ingredients unreadable", false, {}, { a = 1 } },
    { "no ingredients read", false, entry(), { a = 1 } },
    { "nothing at all", false, nil, { a = 1 } },
}

return function()
    local failed = {}
    for _, c in ipairs(cases) do
        local ok, got = pcall(logic.available, c[3], c[4])
        if not ok or got ~= c[2] then failed[#failed + 1] = c[1] .. " -> " .. tostring(got) end
    end

    local carried = { a = 2 }
    logic.available(entry(need("a")), carried)
    if carried.a ~= 2 then failed[#failed + 1] = "changes the caller's inventory" end

    local checks = #cases + 1
    local function check(label, ok) checks = checks + 1; if not ok then failed[#failed + 1] = label end end

    local hiddenOne = entry(need("a"), need("b", 1, { hidden = true }))
    local function soup(known, e) e.known = known; return e end
    local bag = { a = 1, b = 1 }
    local newCan = logic.classify(soup(false, entry(need("a"))), bag)
    local knownCan = logic.classify(soup(true, entry(need("a"))), bag)
    local known = logic.classify(soup(true, entry(need("z"))), bag)
    local theory = logic.classify(soup(false, entry(need("z"))), bag)
    local mystery = logic.classify(soup(false, hiddenOne), bag)
    local unreadable = logic.classify(nil, bag)

    local function groupIs(c, g) return logic.group(c) == g end
    check("group: new, can make", groupIs(newCan, 1))
    check("group: known, can make", groupIs(knownCan, 2))
    check("group: known", groupIs(known, 4))
    check("group: theoretical", groupIs(theory, 3))
    check("group: unknown ingredient, even when all are carried", groupIs(mystery, 5))
    check("group: unreadable counts as unknown", groupIs(unreadable, 5))

    check("uses: shown ingredient", logic.uses(entry(need("a"), need("b")), "b"))
    check("uses: other item", not logic.uses(entry(need("a")), "b"))
    check("uses: undiscovered ingredient stays secret", not logic.uses(hiddenOne, "b"))
    check("uses: discovered item, slot not refreshed yet", logic.uses(hiddenOne, "b", true))
    check("uses: any of these", logic.uses(entry(need(nil, 1, { options = { "x", "y" } })), "y"))
    check("uses: undiscovered any of these stays secret", not logic.uses(entry(need(nil, 1, { hidden = true, options = { "x" } })), "x", true))
    check("uses: unreadable", not logic.uses(nil, "a", true))

    -- game order, by group: 5, 3, 4, 3 (hidden), 1, 5
    local cells = { { shown = true, group = 5 }, { shown = true, group = 3 }, { shown = true, group = 4 },
        { shown = false, group = 3 }, { shown = true, group = 1 }, { shown = true, group = 5 } }
    local p, bands = logic.layout(cells, 2)
    local function at(i, row, col, band) return p[i] and p[i].row == row and p[i].col == col and p[i].band == band end
    check("layout: groups start on new rows", at(5, 0, 0, 1) and at(2, 1, 0, 2) and at(3, 2, 0, 3))
    check("layout: keeps the game's order inside a group", at(1, 3, 0, 4) and at(6, 3, 1, 4))
    check("layout: hidden entry gets no cell", p[4] == false)
    check("layout: bands", #bands == 4 and bands[1].group == 1 and bands[2].group == 3 and bands[3].group == 4
        and bands[4].group == 5 and bands[4].row == 3)
    local same = {}
    for i = 1, 7 do same[i] = { shown = true, group = 1 } end
    p = logic.layout(same, 3)
    check("layout: one group is the game's own layout", at(1, 0, 0, 1) and at(3, 0, 2, 1) and at(4, 1, 0, 1) and at(7, 2, 0, 1))
    check("layout: full last row leaves no blank row", (function()
        local _, b = logic.layout({ { shown = true, group = 1 }, { shown = true, group = 1 }, { shown = true, group = 2 } }, 2)
        return b[2].row == 1
    end)())

    p, bands = logic.layout({ { shown = true, group = 0, rank = 5 }, { shown = true, group = 1 }, { shown = true, group = 0, rank = 1 } }, 3)
    check("layout: rank orders a group, group 0 comes first", at(3, 0, 0, 1) and at(1, 0, 1, 1) and at(2, 1, 0, 2) and bands[1].group == 0)

    local shifts, heading = logic.stack({ { height = 10 }, { height = 20, first = true }, { height = 30 } }, 5)
    check("stack: chosen entry goes first, under the heading", shifts[2] == -5 and heading == -60)
    check("stack: the others follow in order", shifts[1] == 25 and shifts[3] == 5)
    shifts, heading = logic.stack({ { height = 10 }, { height = 20 } }, 5)
    check("stack: nothing chosen moves nothing", shifts[1] == 0 and shifts[2] == 0 and heading == nil)
    shifts = logic.stack({ { height = 10, first = true }, { height = 10 }, { height = 10, first = true } }, 5)
    check("stack: several chosen", shifts[1] == 5 and shifts[3] == -5 and shifts[2] == 15)

    local lines = logic.tooltipLines({ brews = 3, distillsTo = { "X" } })
    local soupLine = "(used in 16 soup recipes)"
    local full = soupLine .. "\n(used in 3 brew recipes)\n(distills to X)"
    check("tooltip: added below the game's line", logic.tooltipText(soupLine, lines) == full)
    check("tooltip: applying twice changes nothing", logic.tooltipText(full, lines) == full)
    check("tooltip: lines of another item are dropped", logic.tooltipText("(used in 1 brew recipe)\n(distills to Y)", {}) == "")
    check("tooltip: the game's line survives", logic.tooltipText(full, {}) == soupLine)
    check("tooltip: no facts, no lines", #logic.tooltipLines({ brews = 0, distillsTo = {} }) == 0)
    check("tooltip: one brew", logic.tooltipLines({ brews = 1, distillsTo = {} })[1] == "(used in 1 brew recipe)")

    return checks, failed
end
