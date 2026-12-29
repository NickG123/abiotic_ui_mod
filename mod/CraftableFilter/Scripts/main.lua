-- CraftableFilter: sorts the journal's soups, brews and concoctions into groups by what you carry and have discovered.
-- Right-clicking an ingredient in the inventory offers to show the recipes that use it, as an extra group on top; also
-- its distillation, once the player has distilled it.
-- Item tooltips also say in how many brews an item is used and what it distills to.
-- Client-side only: it changes nothing but this player's own widgets.
local logic = require("logic")
local game = require("game")

local DEBUG = true          -- logs counts only, never item or recipe names
local TICK_MS = 30           -- while the inventory is open, so the menu option appears at once
local SLOW_TICKS = 8        -- pages, and a closed inventory, are only looked at every 8th tick
local MAX_ERRORS = 5

local function log(msg) print("[CraftableFilter] " .. tostring(msg) .. "\n") end

local tests, failed = require("selftest")()
log(string.format("self-test: %d checks, %d failed", tests, #failed))
for _, f in ipairs(failed) do log("  FAILED: " .. f) end
if #failed > 0 then return end

local NOUN = { soup = "SOUPS", brew = "BREWS", concoction = "CONCOCTIONS", distillation = "DISTILLATIONS" }
local GROUPS = { "NEW %s YOU CAN MAKE", "KNOWN %s YOU CAN MAKE", "NEW %s, MISSING INGREDIENTS", "OTHER KNOWN %s",
    "%s WITH UNKNOWN INGREDIENTS" }     -- numbered as in logic.group
local FOCUS_GROUP, FOCUS_CAPTION = 0, "%s USING THIS INGREDIENT"
local MENU_CAPTIONS = { soup = "Show soups using this", brew = "Show brews using this", concoction = "Show concoctions using this",
    distillation = "Show distillation" }
local FOCUS_GRACE = 30      -- ticks the page gets to open

local focus = nil           -- { kind, row, ticks }: the page and ingredient chosen in the right-click menu

local reported, lastReport = {}, nil

local function apply(page, carried)
    local entries, own = game.entries(page.panel)
    local cells, shown, errors, counts = {}, 0, 0, { [FOCUS_GROUP] = 0, 0, 0, 0, 0, 0 }
    local wanted = focus and focus.kind == page.kind and focus.row
    for i, w in ipairs(entries) do
        local entry
        local ok, c = pcall(function()
            entry = game.readEntry(page.kind, w)
            return logic.classify(entry, carried)
        end)
        if not ok then
            errors = errors + 1
            c = tostring(c)
            if DEBUG and not reported[c] then reported[c] = true; log("entry unreadable: " .. c) end
            entry, c = nil, logic.classify(nil)
        end
        local visible, rank = game.visible(w), logic.group(c)
        local group = wanted and logic.uses(entry, wanted) and FOCUS_GROUP or rank
        cells[i] = { shown = visible, group = group, rank = rank }
        if visible then shown = shown + 1; counts[group] = counts[group] + 1 end
    end
    local placed, bands = logic.layout(cells, page.columns)
    local headings = { [FOCUS_GROUP] = string.format("%s (%d)", FOCUS_CAPTION:format(NOUN[page.kind]), counts[FOCUS_GROUP]) }
    for group, caption in ipairs(GROUPS) do
        headings[group] = string.format("%s (%d)", caption:format(NOUN[page.kind]), counts[group])
    end
    game.arrange(page, entries, own, placed, bands, headings, log)
    if DEBUG then
        local report = string.format("%s: %d entries, %d shown (using it %d, groups %s), %d unreadable", page.kind,
            #entries, shown, counts[FOCUS_GROUP], table.concat(counts, "/"), errors)
        if report ~= lastReport then lastReport = report; log(report) end
    end
end

-- The distillation page keeps the game's own order; only the entry chosen in the right-click menu is moved to the top.
local function applyDistillations(page, player)
    local entries, own = game.entries(page.panel)
    local wanted = focus and focus.kind == page.kind and focus.row
    if not wanted and not own.Heading0 then return end
    local distilled = wanted and game.distilled(player)
    local items, count = {}, 0
    for i, w in ipairs(entries) do
        local visible = game.visible(w)
        local first = wanted and visible and logic.uses(game.readDistillation(w, distilled), wanted) or false
        items[i] = { height = visible and game.height(w) or 0, first = first }
        if first then count = count + 1 end
    end
    local shifts, headingShift = logic.stack(items, game.HEADING_HEIGHT)
    local caption = string.format("%s (%d)", FOCUS_CAPTION:format(NOUN[page.kind]), count)
    game.restack(page, entries, own, shifts, headingShift, caption, log)
    if DEBUG then
        local report = string.format("distillation: %d entries, %d moved to the top", #entries, count)
        if report ~= lastReport then lastReport = report; log(report) end
    end
end

-- Runs one feature; switches it off after repeated errors, without affecting the other.
local failures = {}
local function guard(feature, fn)
    if (failures[feature] or 0) >= MAX_ERRORS then return end
    local ok, err = pcall(fn)
    if ok then failures[feature] = 0; return end
    failures[feature] = (failures[feature] or 0) + 1
    log(feature .. " error: " .. tostring(err))
    if failures[feature] >= MAX_ERRORS then log(feature .. " switched off after repeated errors") end
end

local FACTS_TICKS = 60      -- how long the facts about the hovered item are kept
local facts                 -- { row, tick, lines }
local function describeHovered(player, tick)
    local tip, row = game.hoveredTooltip(player)
    if not tip then return end
    if not facts or facts.row ~= row or tick - facts.tick > FACTS_TICKS then
        facts = { row = row, tick = tick, lines = logic.tooltipLines(game.itemFacts(player, row, logic.uses)) }
    end
    if game.updateTooltip(tip, function(current) return logic.tooltipText(current, facts.lines) end) and DEBUG then
        log(string.format("tooltip updated, %d lines added", #facts.lines))
    end
end

local tick, open, slowest = 0, false, 5
LoopInGameThreadWithDelay(TICK_MS, function()
    tick = tick + 1
    local slow = tick % SLOW_TICKS == 0
    if not open and not slow then return end
    local player
    guard("inventory", function() player = game.playerWithInventoryOpen() end)
    open = player ~= nil
    if not open then focus = nil; return end

    guard("menu", function()
        local kind, row = game.clickedOption(player, MENU_CAPTIONS, logic.uses, log)
        if not kind then return end
        focus = { kind = kind, row = row, ticks = 0 }
        game.showPage(player, kind)
        slow = true
        log(kind .. " page opened from the menu")
    end)
    guard("tooltip", function() describeHovered(player, tick) end)
    if focus then focus.ticks = focus.ticks + 1 end
    if not slow then return end

    guard("groups", function()
        local page = game.openPage(player)
        if focus and focus.ticks > FOCUS_GRACE and not (page and page.kind == focus.kind) then focus = nil end
        if not page then return end
        local started = os.clock()
        if page.kind == "distillation" then applyDistillations(page, player) else apply(page, game.carried(player)) end
        local ms = (os.clock() - started) * 1000
        if DEBUG and ms > slowest * 1.5 then slowest = ms; log(string.format("slow update: %.1f ms", ms)) end
    end)
end)
log("ready")
