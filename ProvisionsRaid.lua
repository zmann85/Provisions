-- Provisions raid bars: your own lists of raid consumables, one list per character and bar.
--   Raid bar     lasting raid buffs: flasks, elixirs, buff food, juju, world buffs, scrolls, weapon oils and stones
--   Raid stims   short-use items for certain fights: protection potions, Free Action, Stoneshield...
-- (Demonic and Dark Runes are on the main item bar: Rune macro.)
--   * Drag an item from your bags onto a bar to add it (or /prov raid add, /prov stims add <item link or ID>).
--   * Left-click uses it. Weapon oils, stones and poisons go straight onto your main hand (or off hand).
--   * Items you've run out of stay on the bar, greyed out with 0, as a restock reminder.
--   * Glow: pulsing orange when you carry the item but its buff isn't on you (in raids),
--     a steady green frame and the time left while the buff is up.
--   * Right-click an icon for its options (glow on/off, main or off hand, move, presets, remove).
-- Which buff an item gives is read from the game (the item's spell), so it works in any client language.
-- Items Provisions doesn't know yet are learned the first time you use them.

local ADDON, NS = ...
NS = NS or {}
local R = {}
NS.raid = R

local P = "|cff33ff99Provisions|r "
local function out(msg) (NS.print or print)(P .. msg) end

local GetItemInfo = (C_Item and C_Item.GetItemInfo) or _G.GetItemInfo
local GetItemSpell = (C_Item and C_Item.GetItemSpell) or _G.GetItemSpell
local GetItemInfoInstant = (C_Item and C_Item.GetItemInfoInstant) or _G.GetItemInfoInstant
local getCount = (C_Item and C_Item.GetItemCount) or _G.GetItemCount
local getItemCooldown = (C_Container and C_Container.GetItemCooldown) or _G.GetItemCooldown
local requestItem = C_Item and C_Item.RequestLoadItemDataByID
local function spellName(id)
    if C_Spell and C_Spell.GetSpellName then return C_Spell.GetSpellName(id) end
    return GetSpellInfo and (GetSpellInfo(id))
end

---------------------------------------------------------------- what the items are
-- A head start, so the glow works before you've used an item once. A wrong or missing ID here is harmless:
-- Provisions also learns from what actually happens when you use an item.
--   buff    lasting buff (raid bar)
--   stim    short buff for certain fights (raid stims bar)
--   weapon  goes on a weapon (oil, sharpening stone, weightstone, poison)
--   none    instant, nothing to watch (runes, potions: these belong on the main item bar)
local KNOWN = {}
local function known(kind, ...) for i = 1, select("#", ...) do KNOWN[(select(i, ...))] = kind end end
known("buff",
    13510, 13511, 13512, 13513, 13506,                                     -- flasks
    13452, 9206, 21546, 13454, 9264, 17708, 3825, 13445, 9179, 20007,      -- elixirs
    20004, 3826, 13453, 9187, 9088, 9155, 8951, 9224, 6373,
    20079, 20081, 20080,                                                   -- Zanza
    12451, 12460, 12455, 12457, 12450, 12458,                              -- juju
    12820, 8412, 8410, 8411, 8423, 8424, 21151, 18269, 18284,              -- Blasted Lands, firewater, drinks
    10310, 10309, 10305, 10306, 10307, 10308,                              -- scrolls IV
    13810, 13813)                                                          -- Blessed Sunfruit (+ juice)
known("stim",
    13457, 13456, 13458, 13459, 13461, 13460,                              -- greater protection potions
    6049, 6050, 6052, 6048, 6051,                                          -- protection potions
    5634, 20008, 3387, 13455, 9030, 12459, 13442, 2459)                    -- Free/Living Action, LIP, Stoneshield...
known("weapon",
    20749, 20748, 20750, 20747, 20746, 20745, 20744, 23123, 3824, 3829,    -- oils
    18262, 12404, 12643, 23122, 7964, 7965, 2871, 3241, 2863, 3240, 2862, 3239, -- stones
    8928, 8927, 8926, 20844, 8985, 8984, 10922, 9186, 3776)                -- poisons
local RUNES = { [12662] = true, [20520] = true } -- Demonic Rune, Dark Rune: main item bar
known("none", 12662, 20520, 13446, 13444,
    10646, 18641, 260817, 260816)                                          -- sapper charge, dynamite, grenades
-- WoW Forever items
known("buff", 250341, 247755, 250329, 287972, 12217,                       -- Gr. Mageblood, Minor Force, Phalanx, Rumsey Dark, Dragonbreath
    250068, 250069, 250070, 250071, 250072, 250081, 13935, 20452, 21023)   -- raid foods (Well Fed), 250081 Clam Linguine
known("stim", 250937, 250955, 250954, 9224, 287976)                        -- Spellblasting, slaying/purging potions, Free Action

---------------------------------------------------------------- presets
-- Ready-made lists for both bars. Loading one adds what you don't have yet (or replaces your lists).
-- Your own options per item (glow, hand) are kept.
local PRESETS = {}
-- A protection paladin's raid day: lasting buffs and fight stims, including the new WoW Forever elixirs.
-- No mana potions, runes or buff food (all on the main item bar; Dragonbreath Chili stays, it works on top
-- of Well Fed). Items that share a slot (oils, Blasted Lands buffs) become one selectable icon when loaded.
PRESETS[#PRESETS + 1] = {
    key = "protpaladin", name = "Protection Paladin", short = "Prot Paladin",
    note = "Tank raid day: flasks, elixirs, Blasted Lands buff, weapon oil, Stoneshield, sapper and dynamite.",
    raid = {
        13510,  -- Flask of the Titans
        13452,  -- Elixir of the Mongoose
        12820,  -- Winterfall Firewater
        13454,  -- Greater Arcane Elixir
        250341, -- Greater Mageblood Elixir
        247755, -- Elixir of Minor Force
        21546,  -- Elixir of Holy Power
        250329, -- Elixir of the Phalanx
        8411,   -- Lung Juice Cocktail (+25 Stamina)     } Blasted Lands buffs.
        8410,   -- R.O.I.D.S. (+25 Strength)             } Only one can be up at a time, so they share
        8412,   -- Ground Scorpok Assay (+25 Agility)    } one slot (right-click to pick)
        12217,  -- Dragonbreath Chili
        9088,   -- Gift of Arthas
        21151,  -- Rumsey Rum Black Label
        3824,   -- Shadow Oil      } one weapon slot:
        3829,   -- Frost Oil       } right-click to pick
        20750,  -- Wizard Oil      }
    },
    -- raid stims bar: fixed slots. All potions share one cooldown, so: the tank's potion, a sapper, a bomb.
    -- Extra potion slots and the other potions (protection, slaying, Free Action...) are a right-click away.
    stimPicks = {
        ["s:potion1"] = 13455, -- Greater Stoneshield Potion
        ["s:sapper"]  = 10646, -- Goblin Sapper Charge
        ["s:bomb"]    = 18641, -- Dense Dynamite
    },
}

local PRESET_BY_KEY = {}
for _, p in ipairs(PRESETS) do PRESET_BY_KEY[p.key] = p end

---------------------------------------------------------------- learned (all characters)
local function learned()
    ProvisionsDB = ProvisionsDB or {}
    ProvisionsDB.raidLearned = ProvisionsDB.raidLearned or {}
    local l = ProvisionsDB.raidLearned
    l.buff = l.buff or {}     -- [itemID] = true (gives a buff) / false (doesn't)
    l.weapon = l.weapon or {} -- [itemID] = true (goes on a weapon)
    l.dur = l.dur or {}       -- [item spellID] = buff duration in seconds, read out of combat (for in-fight timers)
    return l
end

local function isWeapon(id) return learned().weapon[id] or KNOWN[id] == "weapon" end
local function isWellFed(id) -- buff food from the shipped food table (flag w)
    local flags = NS.ITEMS and NS.ITEMS:match("\n" .. id .. "=f,%d*,%d*,(%a*)")
    return flags and flags:find("w") and true or false
end
-- "weapon", "buff", "none" (instant, nothing to watch) or "unknown" (not used yet)
local function kindOf(id)
    if isWeapon(id) then return "weapon" end
    local l = learned().buff[id]
    if l == true then return "buff" elseif l == false then return "none" end
    local k = KNOWN[id]
    if k == "none" then return "none" end
    if k == "buff" or k == "stim" or isWellFed(id) then return "buff" end
    return "unknown"
end

local function inRaid()
    if IsInRaid and IsInRaid() then return true end
    local _, kind = IsInInstance()
    return kind == "raid"
end

---------------------------------------------------------------- is the buff on you?
-- WoW Forever's client keeps combat data "secret": during combat addons may not read your auras (the game
-- raises an error, once per try). So Provisions reads them only while that's allowed and keeps the last
-- reading through the fight. Items you use from your bags in combat count as active until the fight ends.
local auraBySpell, auraByName = {}, {}
local aurasLocked = false   -- true while the game keeps auras secret (combat)
local usedInFight = {}      -- [item spellID] = expires (GetTime based, 0 = unknown): used during the current lockout
local itemSpells = {}       -- [spellID] = true: spells of items shown on the bars (their buff durations are learned)
local isSecret = _G.issecretvalue or function() return false end

local function aurasSecretNow()
    if InCombatLockdown() then return true end
    if C_Secrets and C_Secrets.ShouldAurasBeSecret then
        local ok, res = pcall(C_Secrets.ShouldAurasBeSecret)
        if ok and res == true then return true end
    end
    return false
end

local function readAuras(bySpell, byName)
    for i = 1, 40 do
        local name, spellId, expires, duration
        if C_UnitAuras and C_UnitAuras.GetAuraDataByIndex then
            local a = C_UnitAuras.GetAuraDataByIndex("player", i, "HELPFUL")
            if not a then break end
            name, spellId, expires, duration = a.name, a.spellId, a.expirationTime, a.duration
        else
            local n, _, _, _, dur, exp, _, _, _, sid = UnitBuff("player", i)
            if not n then break end
            name, spellId, expires, duration = n, sid, exp, dur
        end
        if isSecret(name) or isSecret(spellId) or isSecret(expires) then error("secret") end
        expires = expires or 0
        -- remember how long an item's buff lasts, so a use in combat can show a timer
        if spellId and itemSpells[spellId] and duration and not isSecret(duration) and duration > 0 then
            learned().dur[spellId] = math.floor(duration + 0.5)
        end
        if spellId then bySpell[spellId] = expires end
        if name and byName[name] == nil then byName[name] = expires end
    end
end

local function scanAuras()
    if aurasSecretNow() then aurasLocked = true; return end
    local bySpell, byName = {}, {}
    if pcall(readAuras, bySpell, byName) then
        auraBySpell, auraByName = bySpell, byName
        aurasLocked = false
        wipe(usedInFight)
    else
        aurasLocked = true -- keep the last good reading
    end
end

local wellFedName
local weaponCache = {} -- [slot] = { active, expires }: last good reading
local function weaponEnchant(slot) -- active, expires (GetTime() based)
    if not GetWeaponEnchantInfo then return false end
    if not aurasLocked then
        local ok, r, n = pcall(function()
            local t = { GetWeaponEnchantInfo() }
            return t, select("#", GetWeaponEnchantInfo())
        end)
        if ok then
            local has, ms
            if slot == 17 then
                if n >= 8 then has, ms = r[5], r[6] else has, ms = r[4], r[5] end -- newer clients add enchant IDs
            else
                has, ms = r[1], r[2]
            end
            if not (isSecret(has) or isSecret(ms)) then
                if has then weaponCache[slot] = { true, ms and (GetTime() + ms / 1000) or 0 }
                else weaponCache[slot] = { false } end
            end
        end
    end
    local c = weaponCache[slot]
    if not c then return nil end
    if c[1] and c[2] and c[2] > 0 and c[2] < GetTime() then return false end -- ran out during the fight
    return c[1], c[2]
end

-- active (true/false/nil = can't tell), expires (0 = no timer). hand: 16 main, 17 off hand (weapon items)
local function buffState(id, hand)
    local kind = kindOf(id)
    if kind == "weapon" then return weaponEnchant(hand or 16) end
    if kind == "none" then return nil end
    local sName, sID = nil, nil
    if GetItemSpell then sName, sID = GetItemSpell(id) end
    if sID and not isSecret(sID) then itemSpells[sID] = true end
    if aurasLocked and sID and usedInFight[sID] then -- used this fight: up until its learned duration runs out
        local until_ = usedInFight[sID]
        if until_ > 0 and until_ < GetTime() then return false end
        return true, until_
    end
    local exp = (sID and auraBySpell[sID]) or (sName and auraByName[sName])
    if exp == nil and isWellFed(id) then
        wellFedName = wellFedName or spellName(19705) or "Well Fed"
        exp = auraByName[wellFedName]
    end
    if exp ~= nil and exp > 0 and exp < GetTime() then exp = nil end -- ran out since the last reading
    if exp ~= nil then
        if kind == "unknown" and not aurasLocked then learned().buff[id] = true end -- seen its buff: watch it from now on
        return true, exp
    end
    if kind == "unknown" then return nil end
    return false
end

-- How long an item's buff lasts, from its tooltip ("... for 2 min.", "Lasts 1 hour."; English client).
-- The duration seen on the real buff (learned().dur) wins over this.
local tipDur = {} -- [itemID] = seconds, or false (no duration on the tooltip)
local UNIT_SECONDS = { sec = 1, secs = 1, second = 1, seconds = 1, min = 60, mins = 60, minute = 60, minutes = 60,
                       hr = 3600, hrs = 3600, hour = 3600, hours = 3600 }
local scanTip
local function tooltipLinesByID(id)
    local lines = {}
    if C_TooltipInfo and C_TooltipInfo.GetItemByID then
        local data = C_TooltipInfo.GetItemByID(id)
        if data and data.lines then
            for _, l in ipairs(data.lines) do if l.leftText then lines[#lines + 1] = l.leftText end end
            return lines
        end
    end
    if not scanTip then
        scanTip = CreateFrame("GameTooltip", "ProvisionsRaidScanTip", nil, "GameTooltipTemplate")
        scanTip:SetOwner(WorldFrame, "ANCHOR_NONE")
    end
    scanTip:ClearLines()
    scanTip:SetItemByID(id)
    for i = 1, scanTip:NumLines() do
        local fs = _G["ProvisionsRaidScanTipTextLeft" .. i]
        local t = fs and fs:GetText()
        if t then lines[#lines + 1] = t end
    end
    return lines
end
local function durationFromText(text)
    local secs
    -- the last "for <n> <unit>" / "lasts <n> <unit>" on the line ("12 mana per 5 sec for 1 hour" = 1 hour)
    for n, unit in text:lower():gmatch("for%s+(%d+)%s*(%a+)") do
        if UNIT_SECONDS[unit] then secs = tonumber(n) * UNIT_SECONDS[unit] end
    end
    for n, unit in text:lower():gmatch("lasts%s+(%d+)%s*(%a+)") do
        if UNIT_SECONDS[unit] then secs = tonumber(n) * UNIT_SECONDS[unit] end
    end
    return secs
end
local function tooltipDuration(id)
    if not id then return nil end
    if tipDur[id] ~= nil then return tipDur[id] or nil end
    local ok, lines = pcall(tooltipLinesByID, id)
    if not ok or not lines or #lines == 0 then return nil end -- not loaded yet: try again later
    for _, line in ipairs(lines) do
        if not isSecret(line) and line:find("^Use:") then
            local secs = durationFromText(line)
            tipDur[id] = secs or false
            return secs
        end
    end
    if #lines > 1 then tipDur[id] = false end
    return nil
end
R.tooltipDuration = tooltipDuration

-- an item spell was cast while auras are secret: remember it so its icon counts as active
local function noteUsedInFight(spellID, at, itemID)
    if not (aurasLocked and spellID) or isSecret(spellID) then return end
    local dur = learned().dur[spellID] or tooltipDuration(itemID)
    local untilNew = dur and ((at or GetTime()) + dur) or 0
    local old = usedInFight[spellID]
    if old == nil or (untilNew > 0 and (old == 0 or untilNew > old)) then usedInFight[spellID] = untilNew end
end

---------------------------------------------------------------- slots: items that fill the same functional slot
-- A bar entry is either an item ID (number) or a slot ("g:<key>", string). A slot shows one icon: the item
-- you picked for it (right-click), else the first of its items you carry, in the order below.
local SLOT_GROUPS = {
    { key = "weapon", label = "Weapon oil / stone", ids = {
        20749, 20748, 23123, 3824, 3829, 20750, 20747, 20746, 20745, 20744,             -- oils
        18262, 23122, 12404, 12643, 7964, 7965, 2871, 3241, 2863, 3240, 2862, 3239 } }, -- stones
    { key = "flask",       label = "Flask",                             ids = { 13510, 13512, 13511, 13513, 13506 } },
    { key = "ap",          label = "Juju Might / Winterfall Firewater", ids = { 12460, 12820 } },
    { key = "rum",         label = "Rumsey Rum",                        ids = { 21151, 287972 } },
    { key = "zanza",       label = "Zanza",                             ids = { 20079, 20081, 20080 } },
    { key = "freeaction",  label = "Free Action Potion",                ids = { 5634, 287976 } },
    { key = "mageblood",   label = "Mageblood",                         ids = { 250341, 20007 } },
    { key = "arcane",      label = "Arcane elixir",                     ids = { 13454, 9155 } },
    { key = "agility",     label = "Agility elixir",                    ids = { 13452, 9187 } },
    -- Blasted Lands buffs exclude each other: only one can be up at a time
    { key = "blasted",     label = "Blasted Lands buff",                ids = { 8410, 8412, 8411, 8423, 8424 } },
    { key = "prot_fire",   label = "Fire protection",                   ids = { 13457, 6049 } },
    { key = "prot_frost",  label = "Frost protection",                  ids = { 13456, 6050 } },
    { key = "prot_nature", label = "Nature protection",                 ids = { 13458, 6052 } },
    { key = "prot_shadow", label = "Shadow protection",                 ids = { 13459, 6048 } },
    { key = "prot_arcane", label = "Arcane protection",                 ids = { 13461 } },
    { key = "prot_holy",   label = "Holy protection",                   ids = { 13460, 6051 } },
}
local GROUP_BY_KEY, GROUP_OF = {}, {}
for _, g in ipairs(SLOT_GROUPS) do
    GROUP_BY_KEY[g.key] = g
    for _, id in ipairs(g.ids) do GROUP_OF[id] = g.key end
end
local POISONS = {}
for _, id in ipairs({ 8928, 8927, 8926, 20844, 8985, 8984, 10922, 9186, 3776 }) do POISONS[id] = true end

local function groupOf(id) -- slot key for an item, or nil
    if GROUP_OF[id] then return GROUP_OF[id] end
    if isWeapon(id) and not POISONS[id] then return "weapon" end -- weapon items you taught Provisions
end
local function entryFor(id) local g = groupOf(id); return g and ("g:" .. g) or id end
local function groupKey(entry) return type(entry) == "string" and entry:match("^g:(.+)$") or nil end
local function members(entry)
    local key = groupKey(entry)
    if not key then return { entry } end
    local g = GROUP_BY_KEY[key]
    local list, seen = {}, {}
    for _, id in ipairs(g and g.ids or {}) do list[#list + 1] = id; seen[id] = true end
    if key == "weapon" then
        for id in pairs(learned().weapon) do
            if not seen[id] and not POISONS[id] then list[#list + 1] = id; seen[id] = true end
        end
    end
    return list
end
local function itemCount(id) return (getCount and getCount(id)) or 0 end
-- the item an entry uses now
local function resolve(entry, opts)
    if not groupKey(entry) then return entry end
    local pick = opts and opts.pick
    if pick and itemCount(pick) > 0 then return pick end
    local list = members(entry)
    for _, id in ipairs(list) do if itemCount(id) > 0 then return id end end
    return pick or list[1]
end
local function entryLabel(entry)
    local key = groupKey(entry)
    if key then return (GROUP_BY_KEY[key] and GROUP_BY_KEY[key].label) or key end
    return (GetItemInfo and GetItemInfo(entry)) or ("item " .. tostring(entry))
end
local function entryKind(entry)
    local key = groupKey(entry)
    if key == "weapon" then return "weapon" end
    if key then return "buff" end
    return kindOf(entry)
end
-- buff state of an entry: a slot counts as up when any of its items' buffs is on you
local function entryState(entry, hand)
    local key = groupKey(entry)
    if not key then return buffState(entry, hand) end
    if key == "weapon" then return weaponEnchant(hand or 16) end
    local any, best = nil, nil
    for _, id in ipairs(members(entry)) do
        local active, exp = buffState(id, hand)
        if active then
            if best == nil or (exp or 0) == 0 or (best ~= 0 and exp > best) then best = exp or 0 end
            any = true
        elseif active == false and any == nil then any = false end
    end
    if any then return true, best end
    return any
end
-- buff food stays on the main bar's Buff food button; Dragonbreath Chili works on top of it
local CHILI = 12217
local foodSpellName
local function isFood(id)
    if id == CHILI then return false end
    -- Provisions' own food table (everything you sit down to eat or drink)
    if NS.ITEMS and NS.ITEMS:find("\n" .. id .. "=f,", 1, true) then return true end
    -- else: filed as Food & Drink AND eaten with the game's "Food" spell. Raid drinks such as Rumsey Rum
    -- are filed as Food & Drink too, but have their own spell, so they stay.
    if GetItemInfoInstant and GetItemSpell then
        local classID, subClassID = select(6, GetItemInfoInstant(id))
        if classID == 0 and subClassID == 5 then
            foodSpellName = foodSpellName or spellName(433) -- "Food", in the client's language
            local sName = GetItemSpell(id)
            return sName ~= nil and sName == foodSpellName
        end
    end
    return false
end

---------------------------------------------------------------- stims bar: fixed slots
-- All potions share one cooldown, so the stims bar is a few fixed slots: 1-3 potion slots, a sapper slot and
-- a bomb slot. Each slot uses the item you picked for it (right-click), else the first one you carry.
-- The sapper, bomb and anti-venom slots only show while you carry one.
local STIM_POTIONS = { -- Automatic order for the potion slots
    13455, 5634, 287976, 250937, 20008, 3387, 9030, 13442, 2459, 250955, 9224, 250954,
    13457, 13456, 13458, 13459, 13461, 13460, 6049, 6050, 6052, 6048, 6051,
}
local SAPPERS = { 10646 }
local BOMBS = { 18641, 260817, 260816, 15993, 10562, 10586, 16005, 10514, 4390, 10507 }
local ANTIVENOMS = { 19440, 6453, 6452 } -- Powerful, Strong, Anti-Venom (strongest first)
local STIM_POTION_SET, SAPPER_SET, BOMB_SET, ANTIVENOM_SET = {}, {}, {}, {}
for _, id in ipairs(STIM_POTIONS) do STIM_POTION_SET[id] = true end
for _, id in ipairs(SAPPERS) do SAPPER_SET[id] = true end
for _, id in ipairs(BOMBS) do BOMB_SET[id] = true end
for _, id in ipairs(ANTIVENOMS) do ANTIVENOM_SET[id] = true end
local STIM_LABEL = { potion = "Potion", sapper = "Sapper charge", bomb = "Bomb", antivenom = "Anti-venom" }

local function bagItemIDs() -- distinct items in your bags, reagent bag included
    local last = NUM_TOTAL_EQUIPPED_BAG_SLOTS
        or ((NUM_BAG_SLOTS or 4) + (NUM_REAGENTBAG_SLOTS or ((Enum and Enum.BagIndex and Enum.BagIndex.ReagentBag) and 1 or 0)))
    local slotsOf = (C_Container and C_Container.GetContainerNumSlots) or _G.GetContainerNumSlots
    local idAt = (C_Container and C_Container.GetContainerItemID) or _G.GetContainerItemID
    local list, seen = {}, {}
    if not (slotsOf and idAt) then return list end
    for bag = 0, last do
        for slot = 1, (slotsOf(bag) or 0) do
            local id = idAt(bag, slot)
            if id and not seen[id] then seen[id] = true; list[#list + 1] = id end
        end
    end
    return list
end
local function classOf(id)
    if not GetItemInfoInstant then return nil end
    local classID, subClassID = select(6, GetItemInfoInstant(id))
    return classID, subClassID
end
local function isAntiVenom(id)
    if ANTIVENOM_SET[id] then return true end
    local name = GetItemInfo and GetItemInfo(id) -- anti-venoms WoW Forever might add (English name)
    return name ~= nil and name:find("Anti%-Venom") ~= nil
end
local function isStimPotion(id)
    if STIM_POTION_SET[id] then return true end
    if RUNES[id] or isAntiVenom(id) then return false end
    if NS.ITEMS and NS.ITEMS:find("\n" .. id .. "=p,", 1, true) then return false end -- healing/mana: main bar
    local c, sub = classOf(id)
    return c == 0 and sub == 1 -- Potion
end
local function isBomb(id)
    if BOMB_SET[id] then return true end
    if SAPPER_SET[id] then return false end
    local c, sub = classOf(id)
    return c == 7 and sub == 2 -- Explosives
end
local function stimKind(entry) return type(entry) == "string" and entry:match("^s:(%a+)") or nil end
local function stimCandidates(kind) -- known ones first (in order), then others from your bags
    local list, seen = {}, {}
    local function add(id) if not seen[id] then seen[id] = true; list[#list + 1] = id end end
    local base = (kind == "sapper" and SAPPERS) or (kind == "bomb" and BOMBS)
        or (kind == "antivenom" and ANTIVENOMS) or STIM_POTIONS
    for _, id in ipairs(base) do add(id) end
    for _, id in ipairs(bagItemIDs()) do
        if (kind == "potion" and isStimPotion(id)) or (kind == "bomb" and isBomb(id))
            or (kind == "sapper" and SAPPER_SET[id]) or (kind == "antivenom" and isAntiVenom(id)) then add(id) end
    end
    return list
end
local function stimKindOf(id) -- which kind of stims slot an item fits, if any
    if SAPPER_SET[id] then return "sapper" end
    if isAntiVenom(id) then return "antivenom" end
    if isBomb(id) then return "bomb" end
    if isStimPotion(id) then return "potion" end
end

---------------------------------------------------------------- look (shared with the rest of Provisions)
local BAR_GAP = 4
local MISSING = { 1, 0.55, 0.15 } -- pulsing orange: carry it, buff not on you
local function iconSize() return (NS.barDB and NS.barDB().iconSize) or 32 end
local function fontPath() return (NS.fontPath and NS.fontPath()) or STANDARD_TEXT_FONT end
local function accent() if NS.accent then return NS.accent() end return 0.05, 0.82, 0.62 end
local function addEdges(frame, r, g, b, a, layer)
    if NS.addEdges then return NS.addEdges(frame, r, g, b, a, layer) end
    local e = {}; function e:SetColor() end; return e
end
local function itemIcon(id)
    return id and GetItemInfoInstant and select(5, GetItemInfoInstant(id)) or 134400
end
local function itemName(id) return (GetItemInfo and GetItemInfo(id)) or ("item " .. id) end
local function fmtTime(left)
    if left >= 3600 then return math.floor(left / 3600 + 0.5) .. "h" end
    if left >= 60 then return math.floor(left / 60 + 0.5) .. "m" end
    return math.floor(left) .. "s"
end
local function changeAllowed(label, what)
    if InCombatLockdown() then
        out("the " .. label .. " can't " .. (what or "change") .. " during combat - try again after the fight")
        return false
    end
    return true
end
local GROW_ANCHOR = { RIGHT = "LEFT", LEFT = "RIGHT", UP = "BOTTOM", DOWN = "TOP" }

---------------------------------------------------------------- right-click menu (shared by both bars)
local menu
local function buildMenu()
    local FONT = fontPath()
    local ar, ag, ab = accent()
    menu = CreateFrame("Frame", "ProvisionsRaidMenu", UIParent)
    menu:SetFrameStrata("FULLSCREEN_DIALOG") -- above the settings window
    menu:SetToplevel(true)
    menu:SetClampedToScreen(true)
    menu:EnableMouse(true)
    tinsert(UISpecialFrames, "ProvisionsRaidMenu") -- Escape closes it
    local bg = menu:CreateTexture(nil, "BACKGROUND")
    bg:SetAllPoints()
    bg:SetColorTexture(0.077, 0.068, 0.058, 0.97)
    addEdges(menu, 1, 1, 1, 0.2)
    menu.title = menu:CreateFontString(nil, "OVERLAY")
    menu.title:SetFont(FONT, 12, "")
    menu.title:SetTextColor(ar, ag, ab, 1)
    menu.title:SetPoint("TOPLEFT", 10, -9)
    menu.title:SetJustifyH("LEFT")
    menu.rows = {}
    -- closes when the mouse has been away from it and its icon for a moment
    local away, tick = 0, 0
    menu:SetScript("OnUpdate", function(self, dt)
        tick = tick + dt
        if tick < 0.1 then return end
        local step = tick; tick = 0
        local over = self:IsMouseOver() or (self.owner and self.owner:IsVisible() and self.owner:IsMouseOver())
        if over then away = 0 else away = away + step; if away > 1.2 then self:Hide() end end
    end)
    menu:SetScript("OnHide", function() away, tick = 0, 0 end)
    menu.font = FONT
    menu:Hide()
end

local function menuRow(i)
    local r = menu.rows[i]
    if r then return r end
    local ar, ag, ab = accent()
    r = CreateFrame("Button", nil, menu)
    r:SetHeight(20)
    r.hl = r:CreateTexture(nil, "BACKGROUND")
    r.hl:SetAllPoints()
    r.hl:SetColorTexture(ar, ag, ab, 0.18)
    r.hl:Hide()
    r.text = r:CreateFontString(nil, "OVERLAY")
    r.text:SetFont(menu.font, 12, "")
    r.text:SetPoint("LEFT", 10, 0)
    r.text:SetJustifyH("LEFT")
    r:SetScript("OnEnter", function(self) self.hl:Show() end)
    r:SetScript("OnLeave", function(self) self.hl:Hide() end)
    r:SetScript("OnClick", function(self)
        menu:Hide()
        if self.fn then self.fn() end
    end)
    menu.rows[i] = r
    return r
end

local function showMenu(owner, title, entries, vertical)
    if not menu then buildMenu() end
    if menu:IsShown() and menu.owner == owner then menu:Hide(); return end
    GameTooltip:Hide()
    menu.title:SetText(title)
    local w = math.max(menu.title:GetStringWidth() + 20, 150)
    for i, e in ipairs(entries) do
        local r = menuRow(i)
        r.text:SetText(e[1])
        r.fn = e[2]
        r:EnableMouse(not e.header)
        r.hl:Hide()
        r.text:ClearAllPoints()
        r.text:SetPoint("LEFT", e.header and 10 or (e.indent and 20 or 10), 0)
        if e.header then r.text:SetTextColor(0.55, 0.55, 0.55, 1) else r.text:SetTextColor(1, 1, 1, 1) end
        r:ClearAllPoints()
        r:SetPoint("TOPLEFT", menu, "TOPLEFT", 0, -(26 + (i - 1) * 20))
        r:SetPoint("RIGHT", menu, "RIGHT", 0, 0)
        w = math.max(w, r.text:GetStringWidth() + 24)
        r:Show()
    end
    for i = #entries + 1, #menu.rows do menu.rows[i]:Hide() end
    menu:SetSize(w, 26 + #entries * 20 + 6)
    menu:ClearAllPoints()
    if vertical == "below" then menu:SetPoint("TOP", owner, "BOTTOM", 0, -6)
    elseif vertical then menu:SetPoint("LEFT", owner, "RIGHT", 6, 0)
    else menu:SetPoint("BOTTOM", owner, "TOP", 0, 6) end
    menu.owner = owner
    menu:Show()
end

R.showMenu = showMenu -- the poison bar uses the same menu

-- icon picker (like the item bar's right-click list): Auto at the slot, then one icon per item, opening
-- away from the bar. onPick(id or nil for Auto).
local picker
local function openPicker(owner, ids, current, size, vertical, onPick)
    if picker and picker:IsShown() and picker.owner == owner then picker:Hide(); return end
    local ar, ag, ab = accent()
    if not picker then
        picker = CreateFrame("Frame", "ProvisionsStimPicker", UIParent)
        picker:SetFrameStrata("FULLSCREEN_DIALOG")
        picker:SetClampedToScreen(true)
        picker:EnableMouse(true)
        tinsert(UISpecialFrames, "ProvisionsStimPicker")
        local bg = picker:CreateTexture(nil, "BACKGROUND")
        bg:SetAllPoints()
        bg:SetColorTexture(0.077, 0.068, 0.058, 0.95)
        addEdges(picker, 1, 1, 1, 0.2)
        picker.buttons = {}
        local away, tick = 0, 0
        picker:SetScript("OnUpdate", function(self, dt)
            tick = tick + dt
            if tick < 0.1 then return end
            local step = tick; tick = 0
            local over = self:IsMouseOver() or (self.owner and self.owner:IsVisible() and self.owner:IsMouseOver())
            if over then away = 0 else away = away + step; if away > 1.2 then self:Hide() end end
        end)
        picker:SetScript("OnHide", function() away, tick = 0, 0 end)
    end
    GameTooltip:Hide()
    local FONT = fontPath()
    local gap = 4
    local entries = { false } -- false = Auto
    for _, id in ipairs(ids) do entries[#entries + 1] = id end
    for i, id in ipairs(entries) do
        local b = picker.buttons[i]
        if not b then
            b = CreateFrame("Button", nil, picker)
            b.tex = b:CreateTexture(nil, "ARTWORK")
            b.tex:SetPoint("TOPLEFT", 1, -1); b.tex:SetPoint("BOTTOMRIGHT", -1, 1)
            b.tex:SetTexCoord(0.08, 0.92, 0.08, 0.92)
            b.edges = addEdges(b, 1, 1, 1, 0.2, "OVERLAY")
            b.count = b:CreateFontString(nil, "OVERLAY")
            b.count:SetPoint("BOTTOMRIGHT", -2, 2)
            b.label = b:CreateFontString(nil, "OVERLAY")
            b.label:SetPoint("CENTER")
            b:SetScript("OnEnter", function(self)
                self.edges:SetColor(ar, ag, ab, 1)
                GameTooltip:SetOwner(self, picker.vertical and "ANCHOR_BOTTOM" or "ANCHOR_RIGHT")
                if self.itemID and GameTooltip.SetItemByID then GameTooltip:SetItemByID(self.itemID)
                else
                    GameTooltip:AddLine("Auto")
                    GameTooltip:AddLine("The first one you carry that no other slot uses.", 0.8, 0.8, 0.8, true)
                end
                GameTooltip:Show()
            end)
            b:SetScript("OnLeave", function(self)
                if self.current then self.edges:SetColor(ar, ag, ab, 1) else self.edges:SetColor(1, 1, 1, 0.2) end
                GameTooltip:Hide()
            end)
            b:SetScript("OnClick", function(self)
                picker:Hide()
                GameTooltip:Hide()
                if picker.onPick then picker.onPick(self.itemID) end
            end)
            picker.buttons[i] = b
        end
        b:SetSize(size, size)
        b:ClearAllPoints()
        local off = gap + (i - 1) * (size + gap)
        if vertical then b:SetPoint("LEFT", picker, "LEFT", off, 0)
        else b:SetPoint("BOTTOM", picker, "BOTTOM", 0, off) end
        b.count:SetFont(FONT, math.max(9, math.floor(size * 0.38)), "OUTLINE")
        b.label:SetFont(FONT, math.max(9, math.floor(size * 0.34)), "OUTLINE")
        if id then
            b.itemID = id
            b.tex:SetTexture(itemIcon(id))
            b.count:SetText(itemCount(id))
            b.label:SetText("")
        else
            b.itemID = nil
            b.tex:SetColorTexture(0.075, 0.113, 0.141, 1)
            b.count:SetText("")
            b.label:SetText("Auto")
            b.label:SetTextColor(ar, ag, ab, 1)
        end
        b.current = (id or nil) == current
        if b.current then b.edges:SetColor(ar, ag, ab, 1) else b.edges:SetColor(1, 1, 1, 0.2) end
        b:Show()
    end
    for i = #entries + 1, #picker.buttons do picker.buttons[i]:Hide() end
    local length = gap + #entries * (size + gap)
    picker:ClearAllPoints()
    if vertical then
        picker:SetSize(length, size + gap * 2)
        picker:SetPoint("LEFT", owner, "RIGHT", 4, 0)
    else
        picker:SetSize(size + gap * 2, length)
        picker:SetPoint("BOTTOM", owner, "TOP", 0, 4)
    end
    picker.owner, picker.onPick, picker.vertical = owner, onPick, vertical
    picker:Show()
end

-- loadOnly: the settings' Load button (Save, Export and Import have their own buttons there)
local function presetMenu(owner, vertical, loadOnly)
    local ar, ag, ab = accent()
    local color = string.format("|cff%02x%02x%02x", math.floor(ar * 255 + 0.5), math.floor(ag * 255 + 0.5), math.floor(ab * 255 + 0.5))
    local selected = R.selectedPreset()
    local function label(name, tag)
        local text = name
        if tag then text = text .. "  |cff9d9d9d" .. tag .. "|r" end
        if name == selected then text = color .. name .. "|r  " .. color .. "(selected)|r" .. (tag and ("  |cff9d9d9d" .. tag .. "|r") or "") end
        return text
    end
    local entries = { { "Load onto both raid bars:", nil, header = true } }
    for _, p in ipairs(PRESETS) do
        entries[#entries + 1] = { label(p.name, "built in"), function() R.askPreset(p.key) end, indent = true }
    end
    local mine = R.userPresets()
    for _, p in ipairs(mine) do
        local name = p.name
        entries[#entries + 1] = { label(name), function() R.askPreset(name) end, indent = true }
    end
    if not loadOnly then
        entries[#entries + 1] = { "More:", nil, header = true }
        entries[#entries + 1] = { "Save these bars as a preset...", function() R.askSave(R.selectedPreset()) end, indent = true }
        entries[#entries + 1] = { "Export these bars...", function() R.exportCurrent() end, indent = true }
        entries[#entries + 1] = { "Import a preset string...", function() R.importBox() end, indent = true }
    end
    if #mine > 0 then
        entries[#entries + 1] = { "|cffff6060Delete one of yours...|r", function()
            local del = {}
            for _, p in ipairs(R.userPresets()) do
                local name = p.name
                del[#del + 1] = { name, function()
                    local dialog = StaticPopup_Show("PROVISIONS_RAID_PRESET_DELETE", name)
                    if dialog then dialog.data = name end
                end }
            end
            showMenu(owner, "Delete a preset", del, vertical)
        end, indent = not loadOnly }
    end
    showMenu(owner, "Raid bar presets", entries, vertical)
end
R.presetMenu = presetMenu

---------------------------------------------------------------- one bar
local BARS, BAR_LIST = {}, {}

local function newBar(cfg)
    local B = { cfg = cfg }
    local bar
    local slots = {}
    local layoutPending = false
    local errorShown = false
    local label = cfg.label

    function B.db()
        ProvisionsDB = ProvisionsDB or {}
        ProvisionsDB[cfg.dbKey] = ProvisionsDB[cfg.dbKey] or {}
        local b = ProvisionsDB[cfg.dbKey]
        if b.show == nil then b.show = "always" end   -- always | raid | hide
        if b.locked == nil then b.locked = false end  -- first time: unlocked, so it can be placed
        if b.grow == nil then b.grow = "RIGHT" end
        if b.glow == nil then                         -- both | missing | active | off
            if b.remind == "off" then b.glow = "active" else b.glow = cfg.glow end -- v1.7 test setting
        end
        b.remind = nil
        return b
    end
    local db = B.db
    function B.char()
        ProvisionsCharDB = ProvisionsCharDB or {}
        ProvisionsCharDB[cfg.charKey] = ProvisionsCharDB[cfg.charKey] or {}
        local c = ProvisionsCharDB[cfg.charKey]
        c.items = c.items or {}
        c.opts = c.opts or {}
        return c
    end
    local charDB = B.char
    local function itemOpts(id)
        local c = charDB()
        c.opts[id] = c.opts[id] or {}
        return c.opts[id]
    end
    local function reminds(id) -- missing-glow for this item
        local o = charDB().opts[id]
        if o and o.remind ~= nil then return o.remind end
        return true
    end
    local function weaponSlot(id) local o = charDB().opts[id]; return (o and o.offhand) and 17 or 16 end

    -- fixed-slot bar (stims): the slots, and which item each uses now
    local function fixedEntries()
        local n = math.max(1, math.min(3, charDB().potionSlots or 1))
        local list = {}
        for i = 1, n do list[#list + 1] = "s:potion" .. i end
        list[#list + 1] = "s:sapper"
        list[#list + 1] = "s:bomb"
        list[#list + 1] = "s:antivenom"
        return list
    end
    local function resolveFixed()
        local c = charDB()
        local out, used = {}, {}
        local entries = fixedEntries()
        for _, e in ipairs(entries) do -- your picks you carry come first
            local p = c.opts[e] and c.opts[e].pick
            if p and itemCount(p) > 0 then out[e] = p; used[p] = true end
        end
        for _, e in ipairs(entries) do -- the rest: first one you carry that no other slot uses
            if not out[e] then
                local found
                for _, id in ipairs(stimCandidates(stimKind(e):gsub("%d+$", ""))) do
                    if itemCount(id) > 0 and not used[id] then found = id; break end
                end
                if found then used[found] = true end
                out[e] = found or (c.opts[e] and c.opts[e].pick) or nil
            end
        end
        return out
    end
    local function slotKind(entry) return (stimKind(entry) or ""):gsub("%d+$", "") end -- potion / sapper / bomb
    -- each stims slot has a macro that uses what the slot shows (like the item bar's macros)
    local MACRO_OF = { ["s:potion1"] = "StimPotion", ["s:potion2"] = "StimPotion2", ["s:potion3"] = "StimPotion3",
                       ["s:sapper"] = "StimSapper", ["s:bomb"] = "StimBomb", ["s:antivenom"] = "StimAntiVenom" }
    -- the slots on screen: potion slots always, the sapper, bomb and anti-venom slots only while you carry one
    local function visibleFixed(resolved)
        local list = {}
        for _, e in ipairs(fixedEntries()) do
            local id = resolved[e]
            if slotKind(e) == "potion" or (id and itemCount(id) > 0) then list[#list + 1] = e end
        end
        return list
    end
    local function updateMacros(resolved)
        if not (cfg.fixed and NS.setMacro and NS.macroBody) or InCombatLockdown() then return end
        local shown = {}
        for _, e in ipairs(visibleFixed(resolved)) do shown[e] = true end
        local created = {}
        for e, name in pairs(MACRO_OF) do
            local what = (STIM_LABEL[slotKind(e)] or "item"):lower()
            -- slots you use get their macro; switched-off potion slots only keep an existing one up to date
            if NS.setMacro(name, NS.macroBody(resolved[e], what), shown[e] and true or false) then created[#created + 1] = name end
        end
        if #created > 0 then
            table.sort(created)
            out("created macro(s) " .. table.concat(created, ", ") .. ". Shift + drag a raid stims slot onto your action bars to place its macro (they're also in /macro).")
        end
    end
    -- the slot macros for the settings window: what each uses now, and making one on demand
    if cfg.fixed then
        function B.macroList()
            local resolved = resolveFixed()
            local list, potions = {}, 0
            for _, e in ipairs(fixedEntries()) do
                local kind = slotKind(e)
                local label = STIM_LABEL[kind] or "Item"
                if kind == "potion" then potions = potions + 1; label = "Potion slot " .. potions end
                list[#list + 1] = { name = MACRO_OF[e], label = label, id = resolved[e] }
            end
            return list
        end
        function B.ensureMacro(name)
            if InCombatLockdown() or not (NS.setMacro and NS.macroBody) then return end
            local resolved = resolveFixed()
            for e, n in pairs(MACRO_OF) do
                if n == name then
                    local kind = slotKind(e)
                    NS.setMacro(name, NS.macroBody(resolved[e], (STIM_LABEL[kind] or "item"):lower()), true)
                end
            end
        end
    end
    -- an item for a slot: dropped on it, or /prov stims add (first fitting slot)
    local function putInSlot(entry, id)
        local kind = stimKindOf(id)
        if not kind or (entry and slotKind(entry) ~= kind) then
            out(itemName(id) .. " doesn't fit " .. (entry and ("the " .. STIM_LABEL[slotKind(entry)]:lower() .. " slot") or "the raid stims bar")
                .. ": it takes potions, sapper charges, bombs and anti-venoms")
            return
        end
        if not entry then
            for _, e in ipairs(fixedEntries()) do
                if slotKind(e) == kind then entry = entry or e end
            end
        end
        itemOpts(entry).pick = id
        out(itemName(id) .. " is now on the raid stims bar (" .. STIM_LABEL[kind]:lower() .. " slot)")
        R.refreshAll()
    end
    B.weaponSlot, B.reminds = weaponSlot, reminds
    local function vertical() return db().grow == "UP" or db().grow == "DOWN" end

    local function frozen() return InCombatLockdown() end -- the bar holds protected buttons

    local function applyAnchor()
        local b = db()
        if not b.pos or frozen() then return end
        bar:ClearAllPoints()
        bar:SetPoint(GROW_ANCHOR[b.grow] or "LEFT", UIParent, "BOTTOMLEFT", b.pos[1], b.pos[2])
    end
    local function savePos()
        local b = db()
        local anchor = GROW_ANCHOR[b.grow] or "LEFT"
        local l, r, t, bt = bar:GetLeft(), bar:GetRight(), bar:GetTop(), bar:GetBottom()
        if not (l and r and t and bt) then return end
        local x, y
        if anchor == "LEFT" then x, y = l, (t + bt) / 2
        elseif anchor == "RIGHT" then x, y = r, (t + bt) / 2
        elseif anchor == "BOTTOM" then x, y = (l + r) / 2, bt
        else x, y = (l + r) / 2, t end
        b.pos = { x, y }
    end

    -- put an entry (item or slot) on the bar if it isn't there yet; returns true when added
    function B.addEntry(entry)
        local c = charDB()
        for _, have in ipairs(c.items) do if have == entry then return false end end
        c.items[#c.items + 1] = entry
        return true
    end
    function B.addItem(id, quiet)
        id = tonumber(id)
        if not id then return end
        if not changeAllowed(label, "take new items") then return end
        if cfg.fixed then putInSlot(nil, id); return end
        if RUNES[id] then out(itemName(id) .. " is on the main item bar (Rune macro), so it isn't added here"); return end
        if isFood(id) then
            out(itemName(id) .. " is buff food: that's the Buff food button on the main item bar (right-click it to pick a dish)")
            return
        end
        if requestItem then pcall(requestItem, id) end
        local entry = entryFor(id)
        local added = B.addEntry(entry)
        if groupKey(entry) then
            itemOpts(entry).pick = id -- what you dropped is what the slot uses
            if not quiet then
                out(itemName(id) .. (added and " added to the " .. label .. " as its " or " now used for the ")
                    .. entryLabel(entry) .. " slot (right-click it to pick)")
            end
        elseif not quiet then
            if not added then out(itemName(id) .. " is already on the " .. label)
            else
                out("added " .. itemName(id) .. " to the " .. label)
                if cfg.key == "raid" and KNOWN[id] == "stim" then out("tip: short-use items like this one fit the raid stims bar (/prov stims add)") end
            end
        end
        R.refreshAll()
    end
    local function removeItem(id)
        if not changeAllowed(label) then return end
        local c = charDB()
        for i, have in ipairs(c.items) do
            if have == id then table.remove(c.items, i); break end
        end
        c.opts[id] = nil
        R.refreshAll()
    end
    local function moveItem(id, step)
        if not changeAllowed(label) then return end
        local items = charDB().items
        for i, have in ipairs(items) do
            if have == id then
                local j = i + step
                if j >= 1 and j <= #items then items[i], items[j] = items[j], items[i] end
                break
            end
        end
        R.refreshAll()
    end
    -- move an item to the other bar
    local function sendTo(other, id)
        if not changeAllowed(label) then return end
        local o = charDB().opts[id]
        removeItem(id)
        other.addEntry(id)
        if o then other.char().opts[id] = o end
        out(entryLabel(id) .. " moved to the " .. other.cfg.label)
        R.refreshAll()
    end

    -- an item dropped from the cursor onto the bar
    local function takeCursorItem()
        local kind, id = GetCursorInfo()
        if kind ~= "item" or not id then return false end
        ClearCursor()
        B.addItem(id)
        return true
    end

    local function unlock()
        local b = db()
        if not b.locked or not changeAllowed(label, "unlock") then return end
        b.locked = false
        GameTooltip:Hide()
        R.refreshAll()
        if NS.panelRefresh then NS.panelRefresh() end
        out(label .. " unlocked - drag it, then click the key icon to lock it again")
    end

    local menuOpen -- right-click on an icon, set below

    local function buildBar()
        local FONT = fontPath()
        local ar, ag, ab = accent()
        bar = CreateFrame("Frame", cfg.frame, UIParent)
        bar:SetFrameStrata("MEDIUM")
        bar:SetClampedToScreen(true)
        bar:SetMovable(true)
        bar:EnableMouse(true)
        bar:RegisterForDrag("LeftButton")
        bar.startMove = function()
            if db().locked or frozen() then return end
            bar:StartMoving()
        end
        bar.stopMove = function()
            bar:StopMovingOrSizing()
            savePos()
            applyAnchor()
            if NS.placeBarButtons then NS.placeBarButtons(bar) end
        end
        bar:SetScript("OnDragStart", bar.startMove)
        bar:SetScript("OnDragStop", bar.stopMove)
        bar:SetScript("OnReceiveDrag", takeCursorItem)
        bar:SetScript("OnMouseUp", function(_, button)
            if takeCursorItem() then return end
            if button == "LeftButton" and IsAltKeyDown() then unlock() end
        end)
        if db().pos then applyAnchor() else bar:SetPoint("CENTER", UIParent, "CENTER", 0, cfg.y) end

        local bg = bar:CreateTexture(nil, "BACKGROUND")
        bg:SetAllPoints()
        bg:SetColorTexture(0.077, 0.068, 0.058, 0.85)
        bar.edges = addEdges(bar, 1, 1, 1, 0.15)
        bar.accent = { ar, ag, ab }

        bar.dragLabel = bar:CreateFontString(nil, "OVERLAY")
        bar.dragLabel:SetFont(FONT, 11, "OUTLINE")
        bar.dragLabel:SetTextColor(ar, ag, ab, 1)
        bar.dragLabel:SetText(label .. " - drag to move")

        local function miniButton(icon, tip, onClick)
            local b = CreateFrame("Button", nil, bar)
            b:SetSize(18, 18)
            local t = b:CreateTexture(nil, "ARTWORK")
            t:SetPoint("TOPLEFT", 1, -1); t:SetPoint("BOTTOMRIGHT", -1, 1)
            t:SetTexture(icon)
            t:SetTexCoord(0.08, 0.92, 0.08, 0.92)
            local e = addEdges(b, 1, 1, 1, 0.3, "OVERLAY")
            b:SetScript("OnEnter", function(self)
                e:SetColor(ar, ag, ab, 1)
                GameTooltip:SetOwner(self, "ANCHOR_TOP")
                GameTooltip:AddLine(tip)
                GameTooltip:Show()
            end)
            b:SetScript("OnLeave", function() e:SetColor(1, 1, 1, 0.3); GameTooltip:Hide() end)
            b:SetScript("OnClick", onClick)
            b:Hide()
            return b
        end
        bar.lockBtn = miniButton("Interface\\Icons\\INV_Misc_Key_03", "Lock the " .. label .. " in place", function()
            if not changeAllowed(label, "lock") then return end
            db().locked = true
            GameTooltip:Hide()
            R.refreshAll()
            if NS.panelRefresh then NS.panelRefresh() end
        end)
        bar.lockBtn:SetPoint("BOTTOMRIGHT", bar, "TOPRIGHT", 0, 3)
        bar.gearBtn = miniButton("Interface\\Icons\\INV_Misc_Gear_01", "Provisions settings", function()
            GameTooltip:Hide()
            if NS.openSettings then NS.openSettings(4, cfg.sub) end
        end)
        bar.gearBtn:SetPoint("RIGHT", bar.lockBtn, "LEFT", -4, 0)
        bar.dragLabel:SetPoint("RIGHT", bar.gearBtn, "LEFT", -6, 0)

        -- drop target at the end of the bar: shown while unlocked or while the list is empty
        local add = CreateFrame("Button", nil, bar)
        add:EnableMouse(true)
        add:RegisterForDrag("LeftButton")
        add:SetScript("OnDragStart", bar.startMove)
        add:SetScript("OnDragStop", bar.stopMove)
        add.bg = add:CreateTexture(nil, "ARTWORK")
        add.bg:SetPoint("TOPLEFT", 1, -1); add.bg:SetPoint("BOTTOMRIGHT", -1, 1)
        add.bg:SetColorTexture(0.075, 0.113, 0.141, 1)
        add.edges = addEdges(add, 1, 1, 1, 0.2, "OVERLAY")
        add.plus = add:CreateFontString(nil, "OVERLAY")
        add.plus:SetFont(FONT, 18, "OUTLINE")
        add.plus:SetPoint("CENTER", 0, 1)
        add.plus:SetTextColor(ar, ag, ab, 1)
        add.plus:SetText("+")
        add:SetScript("OnReceiveDrag", takeCursorItem)
        add:SetScript("OnMouseUp", function(self, button)
            if takeCursorItem() then return end
            if button == "RightButton" then presetMenu(self, vertical())
            elseif button == "LeftButton" and IsAltKeyDown() then unlock() end
        end)
        add:SetScript("OnEnter", function(self)
            self.edges:SetColor(ar, ag, ab, 1)
            GameTooltip:SetOwner(self, "ANCHOR_TOP")
            GameTooltip:AddLine(cfg.addTitle)
            GameTooltip:AddLine("Drag an item from your bags and drop it here.", 0.8, 0.8, 0.8, true)
            GameTooltip:AddLine("Or type /prov " .. cfg.key .. " add and shift-click the item.", 0.8, 0.8, 0.8, true)
            GameTooltip:AddLine("Right-click: presets - load, save your own, import or export.", 0.8, 0.8, 0.8, true)
            GameTooltip:Show()
        end)
        add:SetScript("OnLeave", function(self) self.edges:SetColor(1, 1, 1, 0.2); GameTooltip:Hide() end)
        bar.add = add
    end

    local function setGlow(s, state)
        if s.glowState == state then return end
        s.glowState = state
        if not state then
            s.glow.pulse:Stop()
            s.glow:SetAlpha(0)
            return
        end
        local r, g, b
        if state == "missing" then r, g, b = MISSING[1], MISSING[2], MISSING[3] else r, g, b = accent() end
        for _, t in ipairs(s.glow.edges) do t:SetColorTexture(r, g, b, 1) end
        s.glow.halo:SetVertexColor(r, g, b, 1)
        s.glow.wash:SetColorTexture(r, g, b, state == "missing" and 0.35 or 0.15)
        s.glow:SetAlpha(1)
        if state == "missing" then s.glow.pulse:Play() else s.glow.pulse:Stop() end
    end

    local function makeSlot(i)
        local FONT = fontPath()
        local ar, ag, ab = accent()
        local s = CreateFrame("Button", cfg.button .. i, bar, "SecureActionButtonTemplate")
        s:RegisterForClicks("AnyUp")
        s:HookScript("PostClick", function(self, button)
            if button == "LeftButton" and self.itemID and self:GetAttribute("type1") then R.noteItemUse(self.itemID) end
        end)
        s:SetAttribute("useOnKeyDown", false)    -- act on mouse-up like our other handlers
        s:SetAttribute("alt-type1", "macro")     -- Alt + left-click is for unlocking: uses nothing
        s:SetAttribute("alt-macrotext1", "")
        s:EnableMouse(true)
        s:RegisterForDrag("LeftButton")
        s:SetScript("OnDragStart", function(self)
            if cfg.fixed and IsShiftKeyDown() and self.entry and MACRO_OF[self.entry] and PickupMacro
                and not InCombatLockdown() and GetMacroIndexByName(MACRO_OF[self.entry]) > 0 then
                PickupMacro(MACRO_OF[self.entry]) -- onto your action bars
                return
            end
            bar.startMove()
        end)
        s:SetScript("OnDragStop", bar.stopMove)
        s:SetScript("OnReceiveDrag", function(self)
            if not cfg.fixed then return takeCursorItem() end
            local kind, id = GetCursorInfo()
            if kind ~= "item" or not id then return end
            ClearCursor()
            if changeAllowed(label) then putInSlot(self.entry, id) end
        end)

        s.tex = s:CreateTexture(nil, "ARTWORK")
        s.tex:SetPoint("TOPLEFT", 1, -1); s.tex:SetPoint("BOTTOMRIGHT", -1, 1)
        s.tex:SetTexCoord(0.08, 0.92, 0.08, 0.92)
        s.edges = addEdges(s, 1, 1, 1, 0.2, "OVERLAY")

        s.cd = CreateFrame("Cooldown", nil, s, "CooldownFrameTemplate")
        s.cd:SetPoint("TOPLEFT", 1, -1); s.cd:SetPoint("BOTTOMRIGHT", -1, 1)
        if s.cd.SetHideCountdownNumbers then s.cd:SetHideCountdownNumbers(true) end

        -- texts sit above the cooldown swipe
        s.over = CreateFrame("Frame", nil, s)
        s.over:SetAllPoints()
        s.over:SetFrameLevel(s.cd:GetFrameLevel() + 2)
        s.count = s.over:CreateFontString(nil, "OVERLAY")
        s.count:SetFont(FONT, 12, "OUTLINE")
        s.count:SetPoint("BOTTOMRIGHT", -2, 2)
        s.time = s.over:CreateFontString(nil, "OVERLAY")
        s.time:SetFont(FONT, 11, "OUTLINE")
        s.time:SetPoint("TOP", 0, -2)

        -- glow: a frame around the icon (a plain child frame, so it may change in combat).
        -- Missing buff: pulsing orange with a soft wash. Buff active: steady accent colour.
        s.glow = CreateFrame("Frame", nil, s)
        s.glow:SetPoint("TOPLEFT", -3, 3); s.glow:SetPoint("BOTTOMRIGHT", 3, -3)
        s.glow:SetFrameLevel(s.over:GetFrameLevel() + 1)
        s.glow.edges = {}
        local function gEdge(p1, p2, w, h)
            local t = s.glow:CreateTexture(nil, "OVERLAY")
            t:SetColorTexture(ar, ag, ab, 1)
            t:SetPoint(p1); t:SetPoint(p2)
            if w then t:SetWidth(w) else t:SetHeight(h) end
            s.glow.edges[#s.glow.edges + 1] = t
        end
        gEdge("TOPLEFT", "TOPRIGHT", nil, 3); gEdge("BOTTOMLEFT", "BOTTOMRIGHT", nil, 3)
        gEdge("TOPLEFT", "BOTTOMLEFT", 3); gEdge("TOPRIGHT", "BOTTOMRIGHT", 3)
        -- soft halo around the icon: the game's action button glow, added on top (brightens, never darkens)
        s.glow.halo = s.glow:CreateTexture(nil, "BACKGROUND")
        s.glow.halo:SetTexture("Interface\\Buttons\\UI-ActionButton-Border")
        s.glow.halo:SetBlendMode("ADD")
        s.glow.halo:SetPoint("CENTER", s, "CENTER", 0, 0)
        s.glow.wash = s.glow:CreateTexture(nil, "ARTWORK")
        s.glow.wash:SetPoint("TOPLEFT", 4, -4); s.glow.wash:SetPoint("BOTTOMRIGHT", -4, 4)
        s.glow.wash:SetBlendMode("ADD")
        local pulse = s.glow:CreateAnimationGroup()
        pulse:SetLooping("BOUNCE")
        local a = pulse:CreateAnimation("Alpha")
        a:SetFromAlpha(1); a:SetToAlpha(0.45); a:SetDuration(0.6)
        if a.SetSmoothing then a:SetSmoothing("IN_OUT") end
        s.glow.pulse = pulse
        s.glow:SetAlpha(0)

        s:SetScript("OnEnter", function(self)
            self.edges:SetColor(ar, ag, ab, 1)
            local id, entry = self.itemID, self.entry
            local b = db()
            local function hint(k, v) GameTooltip:AddDoubleLine(k, v, 1, 1, 1, 0.7, 0.7, 0.7) end
            if cfg.fixed then
                -- stims slot: the item, whose pick it is, and right-click to pick
                GameTooltip:SetOwner(self, "ANCHOR_TOP")
                local kindName = STIM_LABEL[slotKind(entry)] or "Slot"
                if id and GameTooltip.SetItemByID then GameTooltip:SetItemByID(id)
                else GameTooltip:AddLine(kindName .. ": none in your bags") end
                GameTooltip:AddLine(" ")
                GameTooltip:AddLine("Provisions " .. label, ar, ag, ab)
                local pick = charDB().opts[entry] and charDB().opts[entry].pick
                hint(kindName .. " slot", not pick and "automatic"
                    or (pick == id and "your pick" or (itemName(pick) .. " is out, using this")))
                if id then
                    local active, exp = buffState(id)
                    if active then hint("Buff", (exp and exp > 0) and (fmtTime(exp - GetTime()) .. " left") or "active") end
                end
                if b.locked then hint("Left-click", "use") else hint("Drag", "move the bar (lock it to use items)") end
                hint("Right-click", "pick the " .. kindName:lower())
                if MACRO_OF[entry] then hint("Shift + drag", "its macro " .. MACRO_OF[entry] .. " to your action bars") end
                if b.locked then hint("Alt + click", "unlock the bar") end
                GameTooltip:Show()
                return
            end
            if not id then return end
            GameTooltip:SetOwner(self, "ANCHOR_TOP")
            if GameTooltip.SetItemByID then GameTooltip:SetItemByID(id) else GameTooltip:AddLine(itemName(id)) end
            GameTooltip:AddLine(" ")
            GameTooltip:AddLine("Provisions " .. label, ar, ag, ab)
            if groupKey(entry) then
                local o = charDB().opts[entry]
                local pick = o and o.pick
                hint(entryLabel(entry) .. " slot", not pick and "automatic"
                    or (pick == id and "your pick" or (itemName(pick) .. " is out, using this")))
            end
            local kind = entryKind(entry)
            local active, exp = entryState(entry, weaponSlot(entry))
            if kind == "weapon" then
                local hand = weaponSlot(entry) == 17 and "Off hand" or "Main hand"
                if active then
                    hint(hand, (exp and exp > 0) and (fmtTime(exp - GetTime()) .. " left") or "enchanted")
                else hint(hand, "nothing applied") end
            elseif kind == "buff" then
                if active then hint("Buff", (exp and exp > 0) and (fmtTime(exp - GetTime()) .. " left") or "active")
                else hint("Buff", "not on you") end
                if not reminds(entry) then GameTooltip:AddLine("No orange glow for this item (right-click to switch it on)", 0.6, 0.6, 0.6, true) end
            elseif kind == "unknown" then
                GameTooltip:AddLine("Use it once so Provisions can learn its buff", 0.7, 0.7, 0.7, true)
            end
            if b.locked then
                hint("Left-click", kind == "weapon" and ("apply to " .. (weaponSlot(entry) == 17 and "off hand" or "main hand")) or "use")
            else
                hint("Drag", "move the bar (lock it to use items)")
            end
            hint("Right-click", groupKey(entry) and "pick the item, options" or "options")
            if b.locked then hint("Alt + click", "unlock the bar") end
            GameTooltip:Show()
        end)
        s:SetScript("OnLeave", function(self)
            self.edges:SetColor(1, 1, 1, 0.2)
            GameTooltip:Hide()
        end)
        s:HookScript("OnClick", function(self, button)
            if button == "RightButton" then menuOpen(self)
            elseif button == "LeftButton" and IsAltKeyDown() then unlock()
            elseif button == "LeftButton" and self.itemID and SpellIsTargeting and SpellIsTargeting()
                and not isWeapon(self.itemID) and db().locked then
                -- the item wants a target item: it goes on a weapon. Remember that for next time.
                learned().weapon[self.itemID] = true
                out(itemName(self.itemID) .. ": click your weapon this time. From now on Provisions puts it on your weapon for you (right-click the icon to pick main or off hand).")
                R.refreshAll()
            end
        end)
        s:Hide()
        return s
    end

    -- counts, cooldowns, buff timers, glow: allowed at any time, also in combat (auras scanned by the caller)
    local function updateVisuals()
        if not bar or not bar:IsShown() then return end
        local b = db()
        local raid = inRaid()
        local wantMissing = (b.glow == "both" or b.glow == "missing") and raid
        local wantActive = (b.glow == "both" or b.glow == "active")
        local dead = UnitIsDeadOrGhost("player")
        local now = GetTime()
        for _, s in ipairs(slots) do
            local id = s:IsShown() and s.itemID
            if s:IsShown() and not id then -- empty fixed slot
                s.count:SetText(""); s.time:SetText(""); setGlow(s, nil)
                if s.cd.Clear then s.cd:Clear() end
            end
            if id then
                local entry = s.entry
                local count = (getCount and getCount(id)) or 0
                s.count:SetText(count)
                s.tex:SetDesaturated(count == 0)
                s.tex:SetAlpha(count == 0 and 0.4 or 1)
                if count == 0 then s.count:SetTextColor(1, 0.35, 0.3) else s.count:SetTextColor(1, 1, 1) end

                if getItemCooldown then
                    pcall(function() -- cooldowns can be secret in combat too: then the swipe just stays as it is
                        local start, dur, enable = getItemCooldown(id)
                        if isSecret(start) or isSecret(dur) then return end
                        if start and dur and dur > 1.5 and enable ~= 0 and enable ~= false then s.cd:SetCooldown(start, dur)
                        elseif s.cd.Clear then s.cd:Clear() else s.cd:SetCooldown(0, 0) end
                    end)
                end

                local kind, active, exp
                if cfg.fixed then
                    kind = kindOf(id)
                    active, exp = buffState(id)
                else
                    kind = entryKind(entry)
                    active, exp = entryState(entry, weaponSlot(entry))
                end
                if active and exp and exp > 0 then
                    local left = exp - now
                    s.time:SetText(left > 0 and fmtTime(left) or "")
                    if left < 120 then s.time:SetTextColor(1, 0.35, 0.3) else s.time:SetTextColor(1, 0.9, 0.5) end
                else
                    s.time:SetText("")
                end
                local state
                if active and wantActive then
                    state = "active"
                elseif wantMissing and active == false and count > 0 and reminds(entry) and not dead
                    and (kind == "buff" or kind == "weapon") then
                    state = "missing"
                end
                setGlow(s, state)
            end
        end
    end
    B.updateVisuals = updateVisuals

    -- tidy the list: items that share a slot become that slot (once), buff food leaves for the main bar
    local function normalize()
        local c = charDB()
        local list, seen, firstOf, removed = {}, {}, {}, {}
        for _, e in ipairs(c.items) do
            local entry = e
            if type(e) == "number" then
                if isFood(e) then
                    removed[#removed + 1] = e
                    c.opts[e] = nil
                    entry = nil
                else
                    local g = entryFor(e)
                    if g ~= e then
                        -- the first item of a slot hands its options (glow, hand) to the slot
                        if not firstOf[g] and not c.opts[g] then c.opts[g] = c.opts[e] end
                        firstOf[g] = true
                        c.opts[e] = nil
                        entry = g
                    end
                end
            end
            if entry ~= nil and not seen[entry] then seen[entry] = true; list[#list + 1] = entry end
        end
        c.items = list
        for _, id in ipairs(removed) do
            out(itemName(id) .. " left the " .. label .. ": buff food is the Buff food button on the main item bar")
        end
    end

    -- which icons, in which order, where: only outside combat (protected buttons)
    local function layout()
        if InCombatLockdown() then layoutPending = true; return end
        layoutPending = false
        local b = db()
        local unlocked = not b.locked
        local visible = b.show == "always" or (b.show == "raid" and (inRaid() or unlocked))
        if not visible then
            if bar then bar:Hide() end
            return
        end
        if not bar then buildBar() end
        local resolved
        if cfg.fixed then
            local c0 = charDB()
            if #c0.items > 0 then -- a list from before the fixed slots: its first potion becomes potion slot 1's pick
                for _, e in ipairs(c0.items) do
                    local id0 = type(e) == "number" and e or (groupKey(e) and members(e)[1])
                    if id0 and isStimPotion(id0) then
                        c0.opts["s:potion1"] = c0.opts["s:potion1"] or {}
                        c0.opts["s:potion1"].pick = c0.opts["s:potion1"].pick or id0
                        break
                    end
                end
                c0.items = {}
            end
            resolved = resolveFixed()
            pcall(updateMacros, resolved)
        else
            normalize()
        end
        local size = b.iconSize or iconSize() -- own size, else the item bar's
        local grow = b.grow or "RIGHT"
        local c = charDB()
        local items = cfg.fixed and visibleFixed(resolved) or c.items
        local n = 0
        local function place(frame)
            frame:ClearAllPoints()
            local off = BAR_GAP + n * (size + BAR_GAP)
            if grow == "LEFT" then frame:SetPoint("RIGHT", bar, "RIGHT", -off, 0)
            elseif grow == "UP" then frame:SetPoint("BOTTOM", bar, "BOTTOM", 0, off)
            elseif grow == "DOWN" then frame:SetPoint("TOP", bar, "TOP", 0, -off)
            else frame:SetPoint("LEFT", bar, "LEFT", off, 0) end
            n = n + 1
        end
        for i, entry in ipairs(items) do
            local id
            if cfg.fixed then id = resolved[entry] else id = resolve(entry, c.opts[entry]) end
            local s = slots[i] or makeSlot(i)
            slots[i] = s
            s:SetSize(size, size)
            s.glow.halo:SetSize(size * 1.9, size * 1.9) -- the texture's glow ring sits inside its edges
            s.count:SetFont(fontPath(), math.max(9, math.floor(size * 0.38)), "OUTLINE")
            s.time:SetFont(fontPath(), math.max(8, math.floor(size * 0.32)), "OUTLINE")
            place(s)
            s.entry, s.itemID = entry, id
            s.tex:SetTexture(id and itemIcon(id) or "Interface\\Icons\\INV_Misc_QuestionMark")
            if id and requestItem then pcall(requestItem, id) end
            if not id then
                s:SetAttribute("type1", nil) -- empty slot: nothing to use
                s.tex:SetDesaturated(true); s.tex:SetAlpha(0.4)
            elseif b.locked then
                if entryKind(entry) == "weapon" then
                    s:SetAttribute("type1", "macro")
                    s:SetAttribute("macrotext1", "/use item:" .. id .. "\n/use " .. weaponSlot(entry))
                    s:SetAttribute("item", nil)
                else
                    s:SetAttribute("type1", "item")
                    s:SetAttribute("item", "item:" .. id)
                    s:SetAttribute("macrotext1", nil)
                end
            else
                s:SetAttribute("type1", nil) -- unlocked = moving the bar: clicks use nothing
            end
            s:Show()
        end
        for i = #items + 1, #slots do slots[i].itemID, slots[i].entry = nil, nil; slots[i]:Hide() end

        local showAdd = (not cfg.fixed) and (unlocked or #items == 0)
        bar.add:SetShown(showAdd)
        if showAdd then bar.add:SetSize(size, size); place(bar.add) end

        local ar, ag, ab = bar.accent[1], bar.accent[2], bar.accent[3]
        if unlocked then bar.edges:SetColor(ar, ag, ab, 1) else bar.edges:SetColor(1, 1, 1, 0.15) end
        bar.dragLabel:SetShown(unlocked)
        bar.lockBtn:SetShown(unlocked)
        if NS.placeBarButtons then NS.placeBarButtons(bar) end
        bar.gearBtn:SetShown(unlocked)
        local length = BAR_GAP + math.max(n, 1) * (size + BAR_GAP)
        if grow == "UP" or grow == "DOWN" then bar:SetSize(size + BAR_GAP * 2, length)
        else bar:SetSize(length, size + BAR_GAP * 2) end
        applyAnchor()
        bar:Show()
    end

    function B.refresh()
        local ok, err = pcall(layout)
        if not ok and not errorShown then
            errorShown = true
            out(label .. " error: " .. tostring(err))
        end
    end
    function B.pending() return layoutPending end
    function B.safeVisuals()
        local ok, err = pcall(updateVisuals)
        if not ok and not errorShown then
            errorShown = true
            out(label .. " error: " .. tostring(err))
        end
    end
    function B.shown() return bar and bar:IsShown() end

    menuOpen = function(slot)
        local id = slot.entry
        if not id then return end
        if cfg.fixed then
            local kind = slotKind(id)
            local c = charDB()
            local cur = c.opts[id] and c.opts[id].pick
            local ids = {}
            for _, mid in ipairs(stimCandidates(kind)) do
                if itemCount(mid) > 0 or mid == cur then ids[#ids + 1] = mid end
            end
            openPicker(slot, ids, cur, slot:GetWidth() or 32, vertical(), function(pick)
                if not changeAllowed(label) then return end
                itemOpts(id).pick = pick
                R.refreshAll()
            end)
            return
        end
        local entries = {}
        local kind = entryKind(id)
        -- a slot: pick which of its items it uses
        if groupKey(id) then
            local o = charDB().opts[id]
            local cur = o and o.pick
            local function mark(on) return on and "|cff33ff99>|r " or "    " end
            entries[#entries + 1] = { mark(cur == nil) .. "Automatic (first one you carry)", function()
                if not changeAllowed(label) then return end
                itemOpts(id).pick = nil
                R.refreshAll()
            end }
            local shown = 0
            for _, mid in ipairs(members(id)) do
                local n = itemCount(mid)
                if n > 0 or mid == cur then
                    shown = shown + 1
                    entries[#entries + 1] = { mark(cur == mid) .. itemName(mid) .. "  |cffaaaaaa(" .. n .. ")|r", function()
                        if not changeAllowed(label) then return end
                        itemOpts(id).pick = mid
                        R.refreshAll()
                    end }
                end
            end
            if shown == 0 then entries[#entries + 1] = { "|cff888888None of these in your bags|r", nil } end
        end
        if kind == "weapon" then
            local off = weaponSlot(id) == 17
            entries[#entries + 1] = { off and "Put it on: off hand  (switch to main hand)" or "Put it on: main hand  (switch to off hand)", function()
                if not changeAllowed(label) then return end
                itemOpts(id).offhand = not off or nil
                R.refreshAll()
            end }
        end
        if kind == "buff" or kind == "weapon" or kind == "unknown" then
            local on = reminds(id)
            entries[#entries + 1] = { (on and "Orange glow when missing: on" or "Orange glow when missing: off") .. "  (click to switch)", function()
                itemOpts(id).remind = not on
                R.visualsAll()
            end }
        end
        local items = charDB().items
        local pos = 0
        for i, have in ipairs(items) do if have == id then pos = i end end
        local EARLIER = { RIGHT = "Move left", LEFT = "Move right", UP = "Move down", DOWN = "Move up" }
        local LATER = { RIGHT = "Move right", LEFT = "Move left", UP = "Move up", DOWN = "Move down" }
        local grow = db().grow or "RIGHT"
        if pos > 1 then entries[#entries + 1] = { EARLIER[grow], function() moveItem(id, -1) end } end
        if pos < #items then entries[#entries + 1] = { LATER[grow], function() moveItem(id, 1) end } end
        local other = BARS[cfg.other]
        if other and not other.cfg.fixed then entries[#entries + 1] = { "Move to the " .. other.cfg.label, function() sendTo(other, id) end } end
        entries[#entries + 1] = { "Presets...", function() presetMenu(slot, vertical()) end }
        entries[#entries + 1] = { "|cffff6060Remove from the " .. label .. "|r", function() removeItem(id) end }
        showMenu(slot, entryLabel(id), entries, vertical())
    end

    function B.resetPosition()
        if not changeAllowed(label, "move") then return end
        db().pos = nil
        if bar then bar:ClearAllPoints(); bar:SetPoint("CENTER", UIParent, "CENTER", 0, cfg.y) end
    end

    function B.isShown() return db().show ~= "hide" end
    function B.toggleShown()
        local b = db()
        if not changeAllowed(label, "be shown or hidden") then return end
        if b.show == "hide" then b.show = b.lastShow or "always"
        else b.lastShow = b.show; b.show = "hide" end
        R.refreshAll()
        if NS.panelRefresh then NS.panelRefresh() end
    end

    function B.get(what)
        local b = db()
        if what == "Show" then return b.show
        elseif what == "Potions" then return math.max(1, math.min(3, charDB().potionSlots or 1))
        elseif what == "Size" then return b.iconSize or iconSize()
        elseif what == "Glow" then return b.glow
        elseif what == "Lock" then return b.locked
        elseif what == "Grow" then return b.grow end
    end
    function B.set(what, v)
        local b = db()
        if what == "Glow" then b.glow = v; R.visualsAll(); return end
        if not changeAllowed(label) then return end
        if what == "Potions" then
            charDB().potionSlots = math.max(1, math.min(3, tonumber(v) or 1))
        elseif what == "Size" then
            v = math.max(20, math.min(56, math.floor((tonumber(v) or 32) + 0.5)))
            if b.iconSize == v then return end
            b.iconSize = v
        elseif what == "Show" then if v ~= "hide" then b.lastShow = v end b.show = v
        elseif what == "Lock" then b.locked = v
        elseif what == "Grow" then
            if b.grow == v then return end
            b.grow = v
            if bar and bar:IsShown() then savePos() end -- stays where it is, pinned on the new side
        end
        R.refreshAll()
    end

    function B.list()
        if cfg.fixed then
            out(label .. ":")
            local resolved = resolveFixed()
            for i, e in ipairs(fixedEntries()) do
                local id = resolved[e]
                local pick = charDB().opts[e] and charDB().opts[e].pick
                out(string.format("  %d. %s slot: %s%s", i, STIM_LABEL[slotKind(e)],
                    id and (itemName(id) .. " (" .. itemCount(id) .. " in bags)") or "nothing in your bags",
                    pick and (pick == id and ", your pick" or ", your pick " .. itemName(pick) .. " is out") or ", automatic"))
            end
            return
        end
        local items = charDB().items
        if #items == 0 then out("your " .. label .. " is empty - drag items from your bags onto it"); return end
        out(label .. ":")
        local c = charDB()
        for i, entry in ipairs(items) do
            local kind = entryKind(entry)
            local id = resolve(entry, c.opts[entry])
            local pick = c.opts[entry] and c.opts[entry].pick
            local name = groupKey(entry) and (entryLabel(entry) .. " slot: " .. itemName(id)
                .. (not pick and " (automatic)" or (pick == id and " (your pick)" or " (your pick " .. itemName(pick) .. " is out)")))
                or itemName(id)
            out(string.format("  %d. %s [%d] - %s, %d in bags", i, name, id,
                kind == "weapon" and ("weapon, " .. (weaponSlot(entry) == 17 and "off hand" or "main hand"))
                or kind == "buff" and ("buff" .. (reminds(entry) and "" or ", no orange glow"))
                or kind == "none" and "no lasting buff" or "buff not learned yet",
                itemCount(id)))
        end
    end

    BARS[cfg.key] = B
    BAR_LIST[#BAR_LIST + 1] = B
    return B
end

newBar({ key = "raid", other = "stims", label = "raid bar", addTitle = "Add a raid buff consumable",
         dbKey = "raidBar", charKey = "raid", frame = "ProvisionsRaidBar", button = "ProvisionsRaidButton",
         y = -140, glow = "both", sub = 1 })
newBar({ key = "stims", other = "raid", label = "raid stims bar", addTitle = "Add a raid stim", fixed = true,
         dbKey = "stimsBar", charKey = "stims", frame = "ProvisionsStimsBar", button = "ProvisionsStimsButton",
         y = -190, glow = "active", sub = 2 })

function R.refreshAll()
    for _, B in ipairs(BAR_LIST) do B.refresh() end
    R.visualsAll()
    if NS.refreshBarToggles then pcall(NS.refreshBarToggles) end
    if NS.panelRefresh then pcall(NS.panelRefresh) end -- macro icons in the settings follow your bags
    if not InCombatLockdown() and BARS.stims and BARS.stims.macroList then -- read potion durations before fights
        for _, m in ipairs(BARS.stims.macroList()) do if m.id then tooltipDuration(m.id) end end
    end
end
function R.isShown(key) return BARS[key] and BARS[key].isShown() end
function R.toggleShown(key) if BARS[key] then BARS[key].toggleShown() end end
function R.visualsAll()
    pcall(scanAuras)
    for _, B in ipairs(BAR_LIST) do if B.shown() then B.safeVisuals() end end
end
R.refresh = R.refreshAll

---------------------------------------------------------------- one-time tidy-up of v1.7 test lists
-- Short-use items leave the raid bar for the raid stims bar; runes leave for the main item bar.
local function migrate()
    ProvisionsCharDB = ProvisionsCharDB or {}
    local c = ProvisionsCharDB
    if c.raidSplit then return end
    c.raidSplit = true
    local raid, stims = BARS.raid.char(), BARS.stims.char()
    local keep, moved, runes = {}, 0, 0
    for _, id in ipairs(raid.items) do
        if RUNES[id] then runes = runes + 1; raid.opts[id] = nil
        elseif KNOWN[id] == "stim" then
            local dup = false
            for _, have in ipairs(stims.items) do if have == id then dup = true end end
            if not dup then stims.items[#stims.items + 1] = id end
            if raid.opts[id] then stims.opts[id] = raid.opts[id]; raid.opts[id] = nil end
            moved = moved + 1
        else keep[#keep + 1] = id end
    end
    raid.items = keep
    if moved > 0 then out(moved .. " short-use item(s) moved from the raid bar to the new raid stims bar") end
    if runes > 0 then out("runes now live on the main item bar (Rune macro) and were taken off the raid bar") end
end

---------------------------------------------------------------- presets
-- Built-in presets (PRESETS above) plus your own, saved account-wide in ProvisionsDB.presets so every
-- character can load them. A preset holds:
--   raid       = { item ID or "g:<slot>" ... }      raid bar icons, in order
--   raidOpts   = { [entry] = { pick, offhand, remind } }   (built-ins use opts = { [id] = {...} })
--   stimPicks  = { ["s:potion1"] = id, ... }       raid stims slot picks
--   potionSlots = 1..3                              raid stims potion slots (own presets only)
function R.presets() return PRESETS end
function R.userPresets()
    ProvisionsDB = ProvisionsDB or {}
    ProvisionsDB.presets = ProvisionsDB.presets or {}
    return ProvisionsDB.presets
end
local function trim(s) return ((s or ""):gsub("^%s+", ""):gsub("%s+$", "")) end
local function builtinNamed(name)
    local low = trim(name):lower()
    for _, p in ipairs(PRESETS) do
        if p.key == low or p.name:lower() == low or (p.short and p.short:lower() == low) then return p end
    end
end
local function userIndex(name)
    local low = trim(name):lower()
    for i, p in ipairs(R.userPresets()) do if p.name:lower() == low then return i end end
end
function R.findPreset(key)
    if type(key) ~= "string" or trim(key) == "" then return end
    local p = builtinNamed(key)
    if p then return p end
    local i = userIndex(key)
    return i and R.userPresets()[i]
end
local function summary(p)
    local stims = 0
    for _ in pairs(p.stimPicks or {}) do stims = stims + 1 end
    local text = #(p.raid or {}) .. " raid bar icon(s), " .. stims .. " raid stims pick(s)"
    if p.potionSlots and p.potionSlots > 1 then text = text .. ", " .. p.potionSlots .. " potion slots" end
    return text
end

-- mode "add": append what's missing, keep your lists and order. "replace": the preset becomes your lists.
function R.applyPreset(key, mode)
    local p = R.findPreset(key)
    if not p then out("no preset called \"" .. tostring(key) .. "\""); return end
    if InCombatLockdown() then out("presets can't be loaded during combat - try again after the fight"); return end
    local added = 0
    for _, which in ipairs({ "raid", "stims" }) do
        local c = BARS[which].char()
        if BARS[which].cfg.fixed then
            if mode == "replace" then wipe(c.opts) end
            for entry, id in pairs(p.stimPicks or {}) do
                c.opts[entry] = c.opts[entry] or {}
                if mode == "replace" or not c.opts[entry].pick then
                    c.opts[entry].pick = id
                    added = added + 1
                end
                if requestItem then pcall(requestItem, id) end
            end
            if p.potionSlots and (mode == "replace" or p.potionSlots > (c.potionSlots or 1)) then
                c.potionSlots = math.max(1, math.min(3, p.potionSlots))
            end
        else
        if mode == "replace" then wipe(c.items) end
        if mode == "replace" then wipe(c.opts) end
        local have = {}
        for _, e in ipairs(c.items) do have[e] = true end
        for _, id in ipairs(p[which] or {}) do
            local entry
            if type(id) == "string" then
                local g = groupKey(id)
                if g and GROUP_BY_KEY[g] then entry = id end
            elseif type(id) == "number" and not isFood(id) then
                entry = entryFor(id) -- items that share a slot land in one icon
            end
            if entry and not have[entry] then
                c.items[#c.items + 1] = entry
                have[entry] = true
                added = added + 1
                local src = (p.raidOpts and p.raidOpts[id]) or (p.opts and p.opts[id])
                if src and not c.opts[entry] then
                    c.opts[entry] = {}
                    for k, v in pairs(src) do c.opts[entry][k] = v end
                end
            end
            if type(id) == "number" and requestItem then pcall(requestItem, id) end
            local o = p.raidOpts and p.raidOpts[id]
            if o and o.pick and requestItem then pcall(requestItem, o.pick) end
        end
        end
    end
    if mode == "replace" then
        out("raid bar and raid stims bar set to the " .. p.name .. " preset. Right-click an icon to remove what you don't use.")
    else
        out(p.name .. " preset: added " .. added .. " icon(s) or slot pick(s) to your raid bar and raid stims bar.")
    end
    R.setSelected(p.name)
    R.refreshAll()
end

StaticPopupDialogs["PROVISIONS_RAID_PRESET"] = {
    text = "Load the %s preset onto this character's raid bar and raid stims bar?\n\n%s\n\nAdd missing keeps your lists and adds what's not on them. Replace makes the preset your lists.",
    button1 = "Add missing",
    button2 = "Cancel",
    button3 = "Replace",
    OnAccept = function(_, data) R.applyPreset(data, "add") end,
    OnAlt = function(_, data) R.applyPreset(data, "replace") end,
    timeout = 0,
    whileDead = true,
    hideOnEscape = true,
    preferredIndex = 3,
}
function R.askPreset(key)
    local p = R.findPreset(key)
    if not p then return end
    if #BARS.raid.char().items == 0 and #BARS.stims.char().items == 0 and not next(BARS.stims.char().opts) then
        R.applyPreset(key, "add"); return
    end
    local dialog = StaticPopup_Show("PROVISIONS_RAID_PRESET", p.name, p.note or summary(p))
    if dialog then dialog.data = key end
end

---------------------------------------------------------------- your own presets
-- Save this character's raid bar (icons, slot picks, hand, glow) and raid stims slots as a preset.
function R.savePreset(name)
    name = trim(name):gsub("[|\r\n]", "")
    if name == "" then out("give the preset a name"); return end
    if #name > 40 then name = name:sub(1, 40) end
    if builtinNamed(name) then out("\"" .. name .. "\" is a built-in preset - pick another name"); return end
    local p = R.fromBars(name)
    if not p then
        out("your raid bar is empty and no raid stims slot has a pick - nothing to save"); return
    end
    local list = R.userPresets()
    local i = userIndex(name)
    if i then
        p.name = list[i].name -- keep how you wrote it first
        list[i] = p
        name = p.name
        out("preset \"" .. name .. "\" updated: " .. summary(p) .. ".")
    else
        list[#list + 1] = p
        out("preset \"" .. name .. "\" saved for all your characters: " .. summary(p) .. ".")
    end
    R.setSelected(name)
    return p
end

-- this character's bars as a preset table (nil when both are empty)
function R.fromBars(name)
    local raidC, stimsC = BARS.raid.char(), BARS.stims.char()
    local p = { name = name, raid = {}, raidOpts = {}, stimPicks = {}, potionSlots = stimsC.potionSlots or 1 }
    for _, e in ipairs(raidC.items) do
        p.raid[#p.raid + 1] = e
        local o = raidC.opts[e]
        if o then
            local copy = { pick = o.pick, offhand = o.offhand or nil }
            if o.remind == false then copy.remind = false end
            if next(copy) ~= nil then p.raidOpts[e] = copy end
        end
    end
    for entry, o in pairs(stimsC.opts) do
        if type(entry) == "string" and entry:match("^s:%a+%d?$") and type(o) == "table" and o.pick then
            p.stimPicks[entry] = o.pick
        end
    end
    if #p.raid == 0 and next(p.stimPicks) == nil then return end
    return p
end

-- the preset this character last loaded or saved (shown in the settings)
function R.setSelected(name)
    ProvisionsCharDB = ProvisionsCharDB or {}
    ProvisionsCharDB.preset = name
    if NS.panelRefresh then NS.panelRefresh() end
end
function R.selectedPreset()
    local name = ProvisionsCharDB and ProvisionsCharDB.preset
    local p = name and R.findPreset(name)
    return p and p.name
end
-- Export: your bars as they are now, under the selected preset's name
function R.exportCurrent()
    local name = R.selectedPreset() or ((UnitName and UnitName("player") or "My") .. "'s raid bars")
    local p = R.fromBars(name)
    if not p then out("your raid bars are empty - nothing to export"); return end
    R.exportBox(p)
end

function R.deletePreset(name)
    local i = userIndex(name or "")
    if not i then out("no preset of yours called \"" .. tostring(name) .. "\""); return end
    local p = table.remove(R.userPresets(), i)
    out("preset \"" .. p.name .. "\" deleted")
    if NS.panelRefresh then NS.panelRefresh() end
end

StaticPopupDialogs["PROVISIONS_RAID_PRESET_DELETE"] = {
    text = "Delete your preset \"%s\"?\n\nBars it was loaded onto stay as they are.",
    button1 = "Delete",
    button2 = "Cancel",
    OnAccept = function(_, data) R.deletePreset(data) end,
    timeout = 0,
    whileDead = true,
    hideOnEscape = true,
    preferredIndex = 3,
}

-- export string: !PROV1!n=<name>;r=<entries>;s=<stims picks>;k=<potion slots>#<checksum>
--   entry: item ID or g<slot>, flags /p<pick ID> /o (off hand) /x (glow off). Stims: potion1.13455,sapper.10646
local EXPORT_TAG = "!PROV1!"
local STIM_KEYS = { potion1 = true, potion2 = true, potion3 = true, sapper = true, bomb = true, antivenom = true }
local function checksum(s)
    local n = 0
    for i = 1, #s do n = (n * 31 + s:byte(i)) % 1048573 end
    return string.format("%05x", n)
end
local function escName(s)
    return (s:gsub("[^%w%-%(%)'%.!]", function(ch) return string.format("%%%02X", ch:byte()) end))
end
local function unescName(s)
    return (s:gsub("%%(%x%x)", function(h) return string.char(tonumber(h, 16)) end))
end

function R.encodePreset(p)
    local parts = { "n=" .. escName(p.name or "Preset") }
    local r = {}
    for _, e in ipairs(p.raid or {}) do
        local g = groupKey(e)
        local tok = g and ("g" .. g) or tostring(e)
        local o = (p.raidOpts and p.raidOpts[e]) or (p.opts and p.opts[e])
        if o then
            if o.pick then tok = tok .. "/p" .. o.pick end
            if o.offhand then tok = tok .. "/o" end
            if o.remind == false then tok = tok .. "/x" end
        end
        r[#r + 1] = tok
    end
    parts[#parts + 1] = "r=" .. table.concat(r, ",")
    local st = {}
    for entry, id in pairs(p.stimPicks or {}) do
        local k = entry:match("^s:(%w+)$")
        if k and STIM_KEYS[k] then st[#st + 1] = k .. "." .. id end
    end
    table.sort(st)
    parts[#parts + 1] = "s=" .. table.concat(st, ",")
    if p.potionSlots then parts[#parts + 1] = "k=" .. p.potionSlots end
    local body = table.concat(parts, ";")
    return EXPORT_TAG .. body .. "#" .. checksum(body)
end

-- returns a preset table, or nil and the reason
function R.decodePreset(str)
    str = (tostring(str or ""):gsub("%s", ""))
    local ver = str:match("^!PROV(%d+)!")
    if not ver then return nil, "that isn't a Provisions preset string" end
    if ver ~= "1" then return nil, "that preset string is from a newer Provisions version - update Provisions" end
    local body, sum = str:match("^!PROV1!(.-)#(%x+)$")
    if not body then return nil, "the string is cut off - copy all of it" end
    if checksum(body) ~= sum:lower() then return nil, "the string is cut off or was changed - copy all of it" end
    local p = { raid = {}, raidOpts = {}, stimPicks = {} }
    local seen = {}
    for part in body:gmatch("[^;]+") do
        local k, v = part:match("^(%a)=(.*)$")
        if k == "n" then
            p.name = trim(unescName(v)):gsub("[|\r\n]", ""):sub(1, 40)
        elseif k == "r" then
            for tok in v:gmatch("[^,]+") do
                local head, flags = tok:match("^([^/]+)(.*)$")
                local entry
                if head and head:sub(1, 1) == "g" then
                    local g = head:sub(2)
                    if GROUP_BY_KEY[g] then entry = "g:" .. g end
                else
                    local id = tonumber(head)
                    if id and id > 0 and id < 10000000 and id == math.floor(id) then entry = id end
                end
                if entry and not seen[entry] then
                    seen[entry] = true
                    p.raid[#p.raid + 1] = entry
                    local o = {}
                    for flag in (flags or ""):gmatch("/([^/]+)") do
                        local pick = tonumber(flag:match("^p(%d+)$") or "")
                        if pick then o.pick = pick
                        elseif flag == "o" then o.offhand = true
                        elseif flag == "x" then o.remind = false end
                    end
                    if next(o) ~= nil then p.raidOpts[entry] = o end
                end
            end
        elseif k == "s" then
            for sk, id in v:gmatch("(%w+)%.(%d+)") do
                if STIM_KEYS[sk] then p.stimPicks["s:" .. sk] = tonumber(id) end
            end
        elseif k == "k" then
            p.potionSlots = math.max(1, math.min(3, tonumber(v) or 1))
        end
    end
    if #p.raid == 0 and next(p.stimPicks) == nil then return nil, "that preset string is empty" end
    if not p.name or p.name == "" then p.name = "Imported preset" end
    return p
end

-- store an imported preset under a free name (never over a built-in or one of yours)
local function storeImported(p)
    local base, name, n = p.name, p.name, 1
    while builtinNamed(name) or userIndex(name) do
        n = n + 1
        name = base .. " (" .. n .. ")"
    end
    p.name = name
    local list = R.userPresets()
    list[#list + 1] = p
    return p
end
function R.importString(str)
    local p, err = R.decodePreset(str)
    if not p then out(err); return nil, err end
    storeImported(p)
    out("preset \"" .. p.name .. "\" imported: " .. summary(p) .. ".")
    R.askPreset(p.name)
    return p
end

-- small text window for names and preset strings
local box
local function makeButton(parent, text, w)
    local ar, ag, ab = accent()
    local b = CreateFrame("Button", nil, parent)
    b:SetSize(w or 90, 22)
    local bg = b:CreateTexture(nil, "ARTWORK")
    bg:SetPoint("TOPLEFT", 1, -1); bg:SetPoint("BOTTOMRIGHT", -1, 1)
    bg:SetColorTexture(0.075, 0.113, 0.141, 1)
    b.edges = addEdges(b, 1, 1, 1, 0.2, "OVERLAY")
    b.text = b:CreateFontString(nil, "OVERLAY")
    b.text:SetFont(fontPath(), 12, "")
    b.text:SetPoint("CENTER")
    b.text:SetText(text)
    b:SetScript("OnEnter", function(self) self.edges:SetColor(ar, ag, ab, 1) end)
    b:SetScript("OnLeave", function(self) self.edges:SetColor(1, 1, 1, 0.2) end)
    return b
end
-- onOK(text) returns true to close; readOnly shows text to copy
local function textBox(title, hint, text, okText, onOK, readOnly)
    if not box then
        local ar, ag, ab = accent()
        box = CreateFrame("Frame", "ProvisionsPresetBox", UIParent)
        box:SetSize(460, 150)
        box:SetPoint("CENTER", 0, 150)
        box:SetFrameStrata("FULLSCREEN_DIALOG")
        box:SetToplevel(true)
        box:EnableMouse(true)
        box:SetClampedToScreen(true)
        tinsert(UISpecialFrames, "ProvisionsPresetBox")
        local bg = box:CreateTexture(nil, "BACKGROUND")
        bg:SetAllPoints()
        bg:SetColorTexture(0.077, 0.068, 0.058, 0.97)
        addEdges(box, 1, 1, 1, 0.2)
        box.title = box:CreateFontString(nil, "OVERLAY")
        box.title:SetFont(fontPath(), 14, "")
        box.title:SetTextColor(ar, ag, ab, 1)
        box.title:SetPoint("TOPLEFT", 14, -12)
        box.hint = box:CreateFontString(nil, "OVERLAY")
        box.hint:SetFont(fontPath(), 12, "")
        box.hint:SetPoint("TOPLEFT", 14, -34)
        box.hint:SetWidth(432)
        box.hint:SetJustifyH("LEFT")
        box.hint:SetWordWrap(true)
        local eb = CreateFrame("EditBox", nil, box)
        eb:SetSize(432, 24)
        eb:SetPoint("BOTTOMLEFT", 14, 44)
        eb:SetFont(fontPath(), 12, "")
        eb:SetTextInsets(6, 6, 0, 0)
        eb:SetAutoFocus(false)
        eb:SetMaxLetters(0)
        local ebg = eb:CreateTexture(nil, "BACKGROUND")
        ebg:SetAllPoints()
        ebg:SetColorTexture(0, 0, 0, 0.6)
        addEdges(eb, 1, 1, 1, 0.2)
        eb:SetScript("OnEscapePressed", function() box:Hide() end)
        eb:SetScript("OnEnterPressed", function() box.ok:Click() end)
        eb:SetScript("OnTextChanged", function(self, user)
            if user and box.readOnly and self:GetText() ~= box.fixed then
                self:SetText(box.fixed)
                self:HighlightText()
            end
        end)
        eb:SetScript("OnEditFocusGained", function(self) self:HighlightText() end)
        box.edit = eb
        box.ok = makeButton(box, "OK")
        box.ok:SetPoint("BOTTOMRIGHT", box, "BOTTOM", -4, 12)
        box.ok:SetScript("OnClick", function()
            if box.onOK then
                if box.onOK(box.edit:GetText()) then box:Hide() end
            else box:Hide() end
        end)
        box.cancel = makeButton(box, "Cancel")
        box.cancel:SetPoint("BOTTOMLEFT", box, "BOTTOM", 4, 12)
        box.cancel:SetScript("OnClick", function() box:Hide() end)
    end
    box.title:SetText(title)
    box.hint:SetText(hint)
    box.hint:SetTextColor(0.8, 0.8, 0.8, 1)
    box.onOK, box.readOnly, box.fixed = onOK, readOnly, text
    box.ok.text:SetText(okText or "OK")
    box.cancel:SetShown(not readOnly)
    box.ok:ClearAllPoints()
    if readOnly then box.ok:SetPoint("BOTTOM", box, "BOTTOM", 0, 12)
    else box.ok:SetPoint("BOTTOMRIGHT", box, "BOTTOM", -4, 12) end
    box.edit:SetText(text or "")
    box:Show()
    box.edit:SetFocus()
    box.edit:HighlightText()
end
local function boxError(msg)
    if box then box.hint:SetText(msg); box.hint:SetTextColor(1, 0.4, 0.4, 1) end
end

function R.askSave(name)
    textBox("Save as a preset",
        "Saves this character's raid bar (icons, slot picks, hand, glow) and raid stims slots. Your presets work on all your characters. Using a name you already have updates that preset.",
        (name and not builtinNamed(name)) and name or "", "Save", function(text)
            if trim(text) == "" then boxError("Type a name for the preset."); return false end
            if builtinNamed(text) then boxError("\"" .. trim(text) .. "\" is a built-in preset - pick another name."); return false end
            return R.savePreset(text) ~= nil
        end)
end
function R.exportBox(p)
    textBox("Export: " .. p.name,
        "Your raid bar and raid stims bar as they are now. Press Ctrl+C to copy the string, then share it. Others paste it with Import (Provisions settings, Raid bar tab).",
        R.encodePreset(p), "Close", nil, true)
end
function R.importBox()
    textBox("Import a preset",
        "Paste a Provisions preset string (Ctrl+V). It's saved as one of your presets; then you choose whether to load it.",
        "", "Import", function(text)
            local p, err = R.decodePreset(text)
            if not p then boxError(err .. "."); return false end
            storeImported(p)
            out("preset \"" .. p.name .. "\" imported: " .. summary(p) .. ".")
            C_Timer.After(0, function() R.askPreset(p.name) end)
            return true
        end)
end

-- right-click menu for one of your presets
function R.userPresetMenu(owner, name, vertical)
    local p = R.findPreset(name)
    if not p then return end
    showMenu(owner, p.name, {
        { "Load...", function() R.askPreset(p.name) end },
        { "Export string", function() R.exportBox(p) end },
        { "Update from these bars", function() R.savePreset(p.name) end },
        { "|cffff6060Delete|r", function()
            local dialog = StaticPopup_Show("PROVISIONS_RAID_PRESET_DELETE", p.name)
            if dialog then dialog.data = p.name end
        end },
    }, vertical)
end

---------------------------------------------------------------- item uses you click (readable in combat)
-- The game hides buffs during fights, but which item you clicked is known. A use counts when the item's
-- cooldown started just now (or the cooldown can't be read); a click on an item still on cooldown doesn't.
local function cooldownStart(id)
    if not getItemCooldown then return nil end
    local ok, start, duration = pcall(getItemCooldown, id)
    if not ok or isSecret(start) or isSecret(duration) then return nil end
    return start or 0, duration or 0
end
function R.noteItemUse(id)
    if type(id) ~= "number" or not GetItemSpell then return end
    local _, sID = GetItemSpell(id)
    if not sID or isSecret(sID) then return end
    local clicked = GetTime()
    local function check(retry)
        local start, duration = cooldownStart(id)
        if start == 0 and retry then C_Timer.After(1, function() check(false) end); return end -- cooldown not there yet
        if start and start > 0 and duration > 1.5 and math.abs(start - clicked) > 1.5 then return end -- was on cooldown
        if start == 0 then return end -- nothing happened
        if aurasLocked or aurasSecretNow() then
            aurasLocked = true
            noteUsedInFight(sID, clicked, id)
        else
            pcall(scanAuras)
        end
        R.visualsAll()
    end
    C_Timer.After(0.4, function() check(true) end)
end
-- items and item macros used from your action bars
if hooksecurefunc and _G.UseAction then
    hooksecurefunc("UseAction", function(slot)
        pcall(function()
            local kind, id = GetActionInfo(slot)
            if isSecret(kind) or isSecret(id) then return end
            if kind == "item" then R.noteItemUse(id)
            elseif kind == "macro" and GetMacroInfo then
                local _, _, body = GetMacroInfo(id)
                local item = body and not isSecret(body) and tonumber(body:match("/use%s+item:(%d+)"))
                if item then R.noteItemUse(item) end
            end
        end)
    end)
end

---------------------------------------------------------------- settings (used by the settings window)
function R.stimMacros() return BARS.stims.macroList() end
function R.ensureStimMacro(name) BARS.stims.ensureMacro(name) end

-- keys: raidShow, raidGlow, raidLock, raidGrow, raidSize, stimsShow, stimsPotions, stimsGlow, stimsLock, stimsGrow, stimsSize
local function split(key)
    local which, what = key:match("^(raid)(%u%a*)$")
    if not which then which, what = key:match("^(stims)(%u%a*)$") end
    return BARS[which or ""], what
end
function R.get(key) local B, what = split(key); return B and B.get(what) end
function R.set(key, v) local B, what = split(key); if B then B.set(what, v) end end
function R.resetPosition() for _, B in ipairs(BAR_LIST) do B.resetPosition() end end

-- /prov raid ... and /prov stims ...   (input keeps its case so item links survive)
function R.slash(which, input)
    local B = BARS[which] or BARS.raid
    input = input or ""
    local cmd, rest = input:match("^%s*(%S*)%s*(.-)%s*$")
    cmd = (cmd or ""):lower()
    if cmd == "add" then
        local id = tonumber(rest:match("item:(%d+)") or rest:match("^(%d+)$"))
        if not id and rest ~= "" and GetItemInfo then
            local _, link = GetItemInfo(rest) -- an item name you have seen this session
            id = link and tonumber(link:match("item:(%d+)"))
        end
        if id then B.addItem(id) else out("usage: /prov " .. which .. " add <shift-click an item, or its ID>") end
    elseif cmd == "list" then
        B.list()
    elseif cmd == "preset" or cmd == "presets" then
        local name, mode = rest:match("^(.-)%s+(%S+)$")
        if not (mode and mode:lower() == "replace") then name, mode = rest, nil end
        if name == "" then
            local names = {}
            for _, p in ipairs(PRESETS) do names[#names + 1] = p.key .. " (" .. p.name .. ")" end
            for _, p in ipairs(R.userPresets()) do names[#names + 1] = p.name end
            out("presets (fill both bars): " .. table.concat(names, ", ") .. ". Usage: /prov raid preset <name> [replace]")
        else
            R.applyPreset(name, mode and "replace" or "add")
        end
    elseif cmd == "save" then
        if rest == "" then R.askSave() else R.savePreset(rest) end
    elseif cmd == "export" then
        local p = R.findPreset(rest)
        if p then R.exportBox(p) else out("usage: /prov raid export <preset name>") end
    elseif cmd == "import" then
        if rest == "" then R.importBox() else R.importString(rest) end
    elseif cmd == "delete" then
        R.deletePreset(rest)
    elseif cmd == "clear" then
        if not changeAllowed(B.cfg.label) then return end
        wipe(B.char().items)
        out(B.cfg.label .. " emptied for this character")
        R.refreshAll()
    else
        out("/prov " .. which .. " add <item> = add an item (or drag it onto the bar), /prov " .. which
            .. " list, /prov " .. which .. " clear, /prov raid preset <name> [replace] = fill both bars,"
            .. " /prov raid save|export|delete <name>, /prov raid import")
    end
end

---------------------------------------------------------------- events
local ev = CreateFrame("Frame")
ev:SetScript("OnEvent", function(_, event, a1, _, a3)
    if event == "PLAYER_REGEN_ENABLED" then
        local any = false
        for _, B in ipairs(BAR_LIST) do if B.pending() then any = true end end
        if any then R.refreshAll() else R.visualsAll() end
    elseif event == "BAG_UPDATE_DELAYED" then
        R.refreshAll() -- a slot may switch items (and its macro with it); in combat this waits for the fight to end
    elseif event == "PLAYER_ENTERING_WORLD" or event == "GROUP_ROSTER_UPDATE" or event == "ZONE_CHANGED_NEW_AREA" then
        if event == "PLAYER_ENTERING_WORLD" then
            pcall(migrate)
            C_Timer.After(3, R.refreshAll)
        end
        R.refreshAll()
    elseif event == "UNIT_SPELLCAST_SUCCEEDED" then
        if a1 ~= "player" or not a3 or not GetItemSpell or isSecret(a3) then return end
        noteUsedInFight(a3)
        if aurasLocked then R.visualsAll(); return end -- learning waits for a fight-free use
        -- one of your bar items was used: if its buff never shows up, it's an instant item (no glow)
        for _, B in ipairs(BAR_LIST) do
            local ids = {}
            for _, entry in ipairs(B.char().items) do
                for _, mid in ipairs(members(entry)) do ids[#ids + 1] = mid end
            end
            for _, id in ipairs(ids) do
                if kindOf(id) == "unknown" then
                    local _, sID = GetItemSpell(id)
                    if sID == a3 then
                        C_Timer.After(1, function()
                            pcall(scanAuras)
                            if aurasLocked then return end -- can't tell in combat: try again next time
                            local active = buffState(id)
                            if active == nil and kindOf(id) == "unknown" then learned().buff[id] = false end
                            R.visualsAll()
                        end)
                    end
                end
            end
        end
    else
        R.visualsAll()
    end
end)
for _, e in ipairs({ "PLAYER_ENTERING_WORLD", "PLAYER_REGEN_ENABLED", "GROUP_ROSTER_UPDATE", "ZONE_CHANGED_NEW_AREA",
                     "BAG_UPDATE_DELAYED", "BAG_UPDATE_COOLDOWN", "SPELL_UPDATE_COOLDOWN", "GET_ITEM_INFO_RECEIVED",
                     "PLAYER_DEAD", "PLAYER_ALIVE", "PLAYER_UNGHOST", "UNIT_SPELLCAST_SUCCEEDED" }) do
    pcall(ev.RegisterEvent, ev, e)
end
pcall(ev.RegisterUnitEvent, ev, "UNIT_AURA", "player")
pcall(ev.RegisterUnitEvent, ev, "UNIT_INVENTORY_CHANGED", "player")

-- buff timers count down: refresh once a second while a bar is up
C_Timer.NewTicker(1, function()
    for _, B in ipairs(BAR_LIST) do if B.shown() then R.visualsAll(); return end end
end)
