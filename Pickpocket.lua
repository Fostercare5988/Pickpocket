-- Pickpocket: one key picks the pocket of every humanoid in reach while you are in stealth,
-- one mob after the other, and takes the loot. Nothing runs between presses but UNIT_DIED.
-- Doc headings are ClassicAPI's docs/api; NamPower's events are its EVENTS.md.
if not CLASSIC_API_VERSION then error("Pickpocket needs ClassicAPI.", 0) end

-- UNVERIFIED: the seconds until a picked mob has pockets again. A wrong guess costs one try
-- that fails with "No pockets to pick" and is skipped without a stop.
local FORGET = 600
-- UNVERIFIED: a pick that opens no loot window moves on after this many seconds.
local LOOT_WAIT = 1.5
local RUN_EVENTS = { "SPELL_GO_SELF", "SPELL_FAILED_SELF", "UI_ERROR_MESSAGE", "LOOT_OPENED", "LOOT_CLOSED" }

BINDING_HEADER_PICKPOCKET = "Pickpocket"
BINDING_NAME_PICKPOCKET_RUN = "Pick every pocket in reach"
Pickpocket = {}

local picked = {} -- GUID -> GetTime() of its pick, or of its "No pockets to pick"
local tried = {}  -- GUID -> true: failed in this run, left for the next press
local plates, cooldown = {}, {} -- buffers for C_NamePlate.GetNamePlateGUIDs and C_Spell.GetSpellCooldown
local spell        -- Pick Pocket's spell ID, read from the spellbook at each press
local run, runs = nil, 0 -- the current run's number; timers of an older run do nothing
local pending, last, went, waiting
local frame = CreateFrame("Frame")
local on = {}

-- A mob that can be picked now: hostile or neutral, not a player, alive, out of combat, not
-- picked lately, and in range. "C_Spell.IsSpellInRange" is nil for the wrong creature type,
-- so only humanoids pass. A GUID string is a unit token (NamePlate.md "GUID literals").
-- Asked once per mob at a key press, never on a timer: no event to wait for.
local function Pickable(guid)
    if not guid or tried[guid] or picked[guid] and GetTime() - picked[guid] < FORGET then return false end
    return UnitExists(guid) and not UnitIsPlayer(guid) and not UnitIsDead(guid) and UnitCanAttack("player", guid) -- vanillaforge-ignore: visibility-polled (at a key press)
        and not UnitAffectingCombat(guid) and C_Spell.IsSpellInRange(spell, guid) == true -- vanillaforge-ignore: combat-state-poll (at a key press)
end

-- Your target and the mob under the mouse first, then every unit with a nameplate.
local function Find()
    local guid = UnitGUID("target")
    if Pickable(guid) then return guid end
    guid = UnitGUID("mouseover")
    if Pickable(guid) then return guid end
    C_NamePlate.GetNamePlateGUIDs(plates)
    for i = 1, #plates do
        if Pickable(plates[i]) then return plates[i] end
    end
end

local function Stop()
    if not run then return end
    run, pending, went = nil, nil, nil
    if waiting then waiting:Cancel() waiting = nil end
    wipe(tried)
    for _, e in ipairs(RUN_EVENTS) do frame:UnregisterEvent(e) end
end

local function Next()
    if not run then return end
    if not IsStealthed() then return Stop() end
    local cd = C_Spell.GetSpellCooldown(spell, cooldown)
    if cd and cd.duration > 0 then -- the global cooldown of the last pick: wake when it ends
        local mine = run
        C_Timer.After(cd.startTime + cd.duration - GetTime(), function() if run == mine then Next() end end)
        return
    end
    local guid = Find()
    if not guid then return Stop() end
    pending, last, went = guid, guid, false
    CastSpellByID(spell, guid) -- "CastSpellByID": your target does not change
end

-- The next mob, in the next frame: a failure can fire inside the cast call itself.
local function Continue()
    if waiting then waiting:Cancel() waiting = nil end
    pending, went = nil, nil
    local mine = run
    C_Timer.After(0, function() if run == mine then Next() end end)
end

function Pickpocket.Run()
    spell = select(10, GetSpellInfo("Pick Pocket"))
    if not spell then return end -- not a rogue, or not learned yet
    Stop()
    if not IsStealthed() then
        return UIErrorsFrame:AddMessage(SPELL_FAILED_ONLY_STEALTHED, 1, 0.1, 0.1)
    end
    local now = GetTime()
    for guid, at in pairs(picked) do
        if now - at >= FORGET then picked[guid] = nil end
    end
    if not Find() then return UIErrorsFrame:AddMessage("No pockets in reach", 1, 0.1, 0.1) end
    runs = runs + 1
    run = runs
    for _, e in ipairs(RUN_EVENTS) do frame:RegisterEvent(e) end
    Next()
end

-- NamPower: the server took the pick. Its loot window comes next, or nothing (LOOT_WAIT).
function on.SPELL_GO_SELF(_, id, _, target)
    if id ~= spell then return end
    picked[target] = GetTime()
    if target == pending then
        went = true
        waiting = C_Timer.NewTimer(LOOT_WAIT, Continue)
    end
end

-- NamPower: the pick failed (range, line of sight, the mob turned). Skip it in this run.
function on.SPELL_FAILED_SELF(id)
    if id ~= spell or not pending then return end
    tried[pending] = true
    Continue()
end

-- Already picked, by you or another rogue, or nothing to steal: not tried again for a while.
function on.UI_ERROR_MESSAGE(message)
    if message == SPELL_FAILED_TARGET_NO_POCKETS and last then picked[last] = GetTime() end
end

function on.LOOT_OPENED()
    if not went then return end
    if waiting then waiting:Cancel() waiting = nil end
    for slot = GetNumLootItems(), 1, -1 do LootSlot(slot) end
end

-- Taken, or closed by you when your bags are full: on to the next.
function on.LOOT_CLOSED()
    if went then Continue() end
end

-- NamPower: a mob that died has new pockets when it comes back.
function on.UNIT_DIED(guid)
    picked[guid] = nil
end

frame:SetScript("OnEvent", function(_, event, arg1, arg2, arg3, arg4) on[event](arg1, arg2, arg3, arg4) end)
frame:RegisterEvent("UNIT_DIED")

SLASH_PICKPOCKET1 = "/pickpocket"
SlashCmdList.PICKPOCKET = Pickpocket.Run
