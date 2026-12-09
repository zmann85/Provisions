-- Provisions poison bar (rogues): two buttons, main hand and off hand.
--   * Each button shows the poison chosen for that hand, how many you carry, and the time left on the weapon.
--   * Left-click applies it to that weapon. Right-click picks a different poison (or Automatic).
--   * Automatic: main hand takes your best Instant Poison, off hand your best Deadly Poison (else whatever you have).
--     A chosen poison you've run out of falls back to another rank of the same poison.
--   * Pulses orange when you carry the poison but that weapon has nothing on it.
-- Weapon enchants can be secret during combat on this client: the last reading is kept through the fight.

local ADDON, NS = ...
NS = NS or {}
local PZ = {}
NS.poisons = PZ

local P = "|cff33ff99Provisions|r "
local function out(msg) (NS.print or print)(P .. msg) end

local GetItemInfo = (C_Item and C_Item.GetItemInfo) or _G.GetItemInfo
local GetItemInfoInstant = (C_Item and C_Item.GetItemInfoInstant) or _G.GetItemInfoInstant
local getCount = (C_Item and C_Item.GetItemCount) or _G.GetItemCount
local bagSlots = (C_Container and C_Container.GetContainerNumSlots) or _G.GetContainerNumSlots
local bagItemID = (C_Container and C_Container.GetContainerItemID) or _G.GetContainerItemID
local requestItem = C_Item and C_Item.RequestLoadItemDataByID
local isSecret = _G.issecretvalue or function() return false end

---------------------------------------------------------------- the poisons, weakest rank first
local FAMILIES = {
    { key = "instant",  ids = { 6947, 6949, 6950, 8926, 8927, 8928 } },
    { key = "deadly",   ids = { 2892, 2893, 8984, 8985, 20844 } },
    { key = "crippling", ids = { 3775, 3776 } },
    { key = "mind",     ids = { 5237, 6951, 9186 } },
    { key = "wound",    ids = { 10918, 10920, 10921, 10922 } },
}
local FAMILY_OF, RANK_OF = {}, {}
for _, f in ipairs(FAMILIES) do
    for r, id in ipairs(f.ids) do FAMILY_OF[id] = f.key; RANK_OF[id] = r end
end
local DEFAULT_FAMILY = { [16] = { "instant", "deadly" }, [17] = { "deadly", "instant" } }

-- poisons in your bags: known IDs, plus anything named "... Poison ..." (English) that has a Use: effect
local inBags = {} -- [itemID] = count
local function isPoison(id)
    if FAMILY_OF[id] then return true end
    local name = GetItemInfo and GetItemInfo(id)
    if name and name:find("Poison") and GetItemInfoInstant then
        local classID = select(6, GetItemInfoInstant(id))
        return classID == 0 -- consumable
    end
    return false
end
local function scanBags()
    wipe(inBags)
    if not (bagSlots and bagItemID) then return end
    local last = NUM_TOTAL_EQUIPPED_BAG_SLOTS
        or ((NUM_BAG_SLOTS or 4) + (NUM_REAGENTBAG_SLOTS or ((Enum and Enum.BagIndex and Enum.BagIndex.ReagentBag) and 1 or 0)))
    for bag = 0, last do
        for slot = 1, (bagSlots(bag) or 0) do
            local id = bagItemID(bag, slot)
            if id and inBags[id] == nil and isPoison(id) then
                inBags[id] = (getCount and getCount(id)) or 1
            end
        end
    end
end

local function bestOfFamily(family) -- highest rank you carry
    for _, f in ipairs(FAMILIES) do
        if f.key == family then
            for r = #f.ids, 1, -1 do
                if (inBags[f.ids[r]] or 0) > 0 then return f.ids[r] end
            end
        end
    end
end

---------------------------------------------------------------- saved data
-- ProvisionsDB.poisonBar (all characters): show, locked, pos, grow, glow
-- ProvisionsCharDB.poisons (this character): [16] / [17] = chosen item ID (nil = Automatic)
local function db()
    ProvisionsDB = ProvisionsDB or {}
    ProvisionsDB.poisonBar = ProvisionsDB.poisonBar or {}
    local b = ProvisionsDB.poisonBar
    if b.show == nil then b.show = true end
    if b.locked == nil then b.locked = true end -- ready to use where it starts; Alt + click to move it
    if b.grow == nil then b.grow = "RIGHT" end
    if b.glow == nil then b.glow = true end
    return b
end
local function picks()
    ProvisionsCharDB = ProvisionsCharDB or {}
    ProvisionsCharDB.poisons = ProvisionsCharDB.poisons or {}
    return ProvisionsCharDB.poisons
end

-- what a hand's button uses now: chosen poison, else same poison another rank, else automatic
local function resolve(slot)
    local chosen = picks()[slot]
    if chosen then
        if (inBags[chosen] or 0) > 0 then return chosen end
        local fam = FAMILY_OF[chosen]
        local other = fam and bestOfFamily(fam)
        return other or chosen -- greyed out with 0 when nothing of it is left
    end
    for _, fam in ipairs(DEFAULT_FAMILY[slot]) do
        local id = bestOfFamily(fam)
        if id then return id end
    end
    for id, n in pairs(inBags) do if n > 0 then return id end end
    return nil
end

local function isRogue()
    local _, class = UnitClass("player")
    return class == "ROGUE"
end

-- a real weapon in that slot? (no shield or off-hand frill)
local function hasWeapon(slot)
    local id = GetInventoryItemID and GetInventoryItemID("player", slot)
    if not id or not GetItemInfoInstant then return false end
    return select(6, GetItemInfoInstant(id)) == 2
end

---------------------------------------------------------------- what's on the weapon
local enchantCache = {} -- [slot] = { active, expires, charges }: last good reading
local function readEnchant(slot)
    if not GetWeaponEnchantInfo then return end
    local secretNow = InCombatLockdown()
    if C_Secrets and C_Secrets.ShouldAurasBeSecret then
        local ok, res = pcall(C_Secrets.ShouldAurasBeSecret)
        if ok and res == true then secretNow = true end
    end
    if not secretNow then
        local ok, r, n = pcall(function()
            local t = { GetWeaponEnchantInfo() }
            return t, select("#", GetWeaponEnchantInfo())
        end)
        if ok then
            local has, ms, charges
            if slot == 17 then
                if n >= 8 then has, ms, charges = r[5], r[6], r[7] else has, ms, charges = r[4], r[5], r[6] end
            else
                has, ms, charges = r[1], r[2], r[3]
            end
            if not (isSecret(has) or isSecret(ms) or isSecret(charges)) then
                if has then enchantCache[slot] = { true, ms and (GetTime() + ms / 1000) or 0, charges or 0 }
                else enchantCache[slot] = { false } end
            end
        end
    end
    local c = enchantCache[slot]
    if not c then return nil end
    if c[1] and c[2] and c[2] > 0 and c[2] < GetTime() then return false end -- ran out during the fight
    return c[1], c[2], c[3]
end

---------------------------------------------------------------- look (shared with the rest of Provisions)
local BAR_GAP = 4
local MISSING = { 1, 0.55, 0.15 }
local HAND = { [16] = "Main hand", [17] = "Off hand" }
local SLOTS = { 16, 17 }
local function iconSize() return (NS.barDB and NS.barDB().iconSize) or 32 end
local function fontPath() return (NS.fontPath and NS.fontPath()) or STANDARD_TEXT_FONT end
local function accent() if NS.accent then return NS.accent() end return 0.05, 0.82, 0.62 end
local function addEdges(frame, r, g, b, a, layer)
    if NS.addEdges then return NS.addEdges(frame, r, g, b, a, layer) end
    local e = {}; function e:SetColor() end; return e
end
local function itemIcon(id) return id and GetItemInfoInstant and select(5, GetItemInfoInstant(id)) or 134400 end
local function itemName(id) return (GetItemInfo and GetItemInfo(id)) or ("item " .. id) end
local function fmtTime(left)
    if left >= 3600 then return math.floor(left / 3600 + 0.5) .. "h" end
    if left >= 60 then return math.floor(left / 60 + 0.5) .. "m" end
    return math.floor(left) .. "s"
end
local GROW_ANCHOR = { RIGHT = "LEFT", LEFT = "RIGHT", UP = "BOTTOM", DOWN = "TOP" }

---------------------------------------------------------------- the bar
local bar
local buttons = {}
local layoutPending = false
local errorShown = false

local function changeAllowed(what)
    if InCombatLockdown() then
        out("the poison bar can't " .. (what or "change") .. " during combat - it will update after the fight")
        return false
    end
    return true
end

local function applyAnchor()
    local b = db()
    if not b.pos or InCombatLockdown() then return end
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

local refresh -- set below

local function unlock()
    local b = db()
    if not b.locked or not changeAllowed("unlock") then return end
    b.locked = false
    GameTooltip:Hide()
    refresh()
    if NS.panelRefresh then NS.panelRefresh() end
    out("poison bar unlocked - drag it, then click the key icon to lock it again")
end

local function setGlow(s, on)
    if s.glowing == on then return end
    s.glowing = on
    if on then s.glow:SetAlpha(1); s.glow.pulse:Play()
    else s.glow.pulse:Stop(); s.glow:SetAlpha(0) end
end

local function openPicker(s)
    local slot = s.slot
    local cur = picks()[slot]
    local entries = {}
    local function mark(on) return on and "|cff33ff99>|r " or "    " end
    entries[#entries + 1] = { mark(cur == nil) .. "Automatic (" .. (slot == 16 and "best Instant" or "best Deadly") .. ")", function()
        picks()[slot] = nil
        refresh()
    end }
    -- known poisons by family, strongest rank first, then anything else that looks like a poison
    local listed = {}
    local function add(id)
        if listed[id] or (inBags[id] or 0) == 0 then return end
        listed[id] = true
        entries[#entries + 1] = { mark(cur == id) .. itemName(id) .. "  |cffaaaaaa(" .. inBags[id] .. ")|r", function()
            picks()[slot] = id
            refresh()
        end }
    end
    for _, f in ipairs(FAMILIES) do for r = #f.ids, 1, -1 do add(f.ids[r]) end end
    for id in pairs(inBags) do add(id) end
    if #entries == 1 then entries[#entries + 1] = { "|cff888888No poisons in your bags|r", nil } end
    if InCombatLockdown() then
        entries[#entries + 1] = { "|cff888888(a new pick takes effect after the fight)|r", nil }
    end
    local vertical = db().grow == "UP" or db().grow == "DOWN"
    if NS.raid and NS.raid.showMenu then NS.raid.showMenu(s, HAND[slot] .. " poison", entries, vertical) end
end

local function buildBar()
    local FONT = fontPath()
    local ar, ag, ab = accent()
    bar = CreateFrame("Frame", "ProvisionsPoisonBar", UIParent)
    bar:SetFrameStrata("MEDIUM")
    bar:SetClampedToScreen(true)
    bar:SetMovable(true)
    bar:EnableMouse(true)
    bar:RegisterForDrag("LeftButton")
    local function startMove() if not db().locked and not InCombatLockdown() then bar:StartMoving() end end
    local function stopMove()
        bar:StopMovingOrSizing(); savePos(); applyAnchor()
        if NS.placeBarButtons then NS.placeBarButtons(bar) end
    end
    bar:SetScript("OnDragStart", startMove)
    bar:SetScript("OnDragStop", stopMove)
    bar:SetScript("OnMouseUp", function(_, button) if button == "LeftButton" and IsAltKeyDown() then unlock() end end)
    if db().pos then applyAnchor() else bar:SetPoint("CENTER", UIParent, "CENTER", 0, -240) end

    local bg = bar:CreateTexture(nil, "BACKGROUND")
    bg:SetAllPoints()
    bg:SetColorTexture(0.077, 0.068, 0.058, 0.85)
    bar.edges = addEdges(bar, 1, 1, 1, 0.15)

    bar.dragLabel = bar:CreateFontString(nil, "OVERLAY")
    bar.dragLabel:SetFont(FONT, 11, "OUTLINE")
    bar.dragLabel:SetTextColor(ar, ag, ab, 1)
    bar.dragLabel:SetText("poisons - drag")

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
            GameTooltip:SetOwner(self, "ANCHOR_TOP"); GameTooltip:AddLine(tip); GameTooltip:Show()
        end)
        b:SetScript("OnLeave", function() e:SetColor(1, 1, 1, 0.3); GameTooltip:Hide() end)
        b:SetScript("OnClick", onClick)
        b:Hide()
        return b
    end
    bar.lockBtn = miniButton("Interface\\Icons\\INV_Misc_Key_03", "Lock the poison bar in place", function()
        if not changeAllowed("lock") then return end
        db().locked = true
        GameTooltip:Hide()
        refresh()
        if NS.panelRefresh then NS.panelRefresh() end
    end)
    bar.lockBtn:SetPoint("BOTTOMRIGHT", bar, "TOPRIGHT", 0, 3)
    bar.gearBtn = miniButton("Interface\\Icons\\INV_Misc_Gear_01", "Provisions settings", function()
        GameTooltip:Hide()
        if NS.openSettings then NS.openSettings(4, 3) end
    end)
    bar.gearBtn:SetPoint("RIGHT", bar.lockBtn, "LEFT", -4, 0)
    bar.dragLabel:SetPoint("RIGHT", bar.gearBtn, "LEFT", -6, 0)

    for i, slot in ipairs(SLOTS) do
        local s = CreateFrame("Button", "ProvisionsPoisonButton" .. i, bar, "SecureActionButtonTemplate")
        s.slot = slot
        s:RegisterForClicks("AnyUp")
        s:SetAttribute("useOnKeyDown", false)
        s:SetAttribute("alt-type1", "macro")  -- Alt + left-click unlocks: applies nothing
        s:SetAttribute("alt-macrotext1", "")
        s:EnableMouse(true)
        s:RegisterForDrag("LeftButton")
        s:SetScript("OnDragStart", startMove)
        s:SetScript("OnDragStop", stopMove)

        s.tex = s:CreateTexture(nil, "ARTWORK")
        s.tex:SetPoint("TOPLEFT", 1, -1); s.tex:SetPoint("BOTTOMRIGHT", -1, 1)
        s.tex:SetTexCoord(0.08, 0.92, 0.08, 0.92)
        s.edges = addEdges(s, 1, 1, 1, 0.2, "OVERLAY")

        s.over = CreateFrame("Frame", nil, s)
        s.over:SetAllPoints()
        s.over:SetFrameLevel(s:GetFrameLevel() + 3)
        s.count = s.over:CreateFontString(nil, "OVERLAY")
        s.count:SetFont(FONT, 12, "OUTLINE")
        s.count:SetPoint("BOTTOMRIGHT", -2, 2)
        s.time = s.over:CreateFontString(nil, "OVERLAY")
        s.time:SetFont(FONT, 11, "OUTLINE")
        s.time:SetPoint("TOP", 0, -2)
        s.hand = s.over:CreateFontString(nil, "OVERLAY") -- MH / OH
        s.hand:SetFont(FONT, 9, "OUTLINE")
        s.hand:SetPoint("BOTTOMLEFT", 2, 2)
        s.hand:SetTextColor(0.8, 0.8, 0.8)
        s.hand:SetText(slot == 16 and "MH" or "OH")

        -- same glow as the raid bars, orange: poison in your bags but nothing on that weapon
        s.glow = CreateFrame("Frame", nil, s)
        s.glow:SetPoint("TOPLEFT", -3, 3); s.glow:SetPoint("BOTTOMRIGHT", 3, -3)
        s.glow:SetFrameLevel(s.over:GetFrameLevel() + 1)
        local function gEdge(p1, p2, w, h)
            local t = s.glow:CreateTexture(nil, "OVERLAY")
            t:SetColorTexture(MISSING[1], MISSING[2], MISSING[3], 1)
            t:SetPoint(p1); t:SetPoint(p2)
            if w then t:SetWidth(w) else t:SetHeight(h) end
        end
        gEdge("TOPLEFT", "TOPRIGHT", nil, 3); gEdge("BOTTOMLEFT", "BOTTOMRIGHT", nil, 3)
        gEdge("TOPLEFT", "BOTTOMLEFT", 3); gEdge("TOPRIGHT", "BOTTOMRIGHT", 3)
        s.glow.halo = s.glow:CreateTexture(nil, "BACKGROUND")
        s.glow.halo:SetTexture("Interface\\Buttons\\UI-ActionButton-Border")
        s.glow.halo:SetBlendMode("ADD")
        s.glow.halo:SetVertexColor(MISSING[1], MISSING[2], MISSING[3], 1)
        s.glow.halo:SetPoint("CENTER", s, "CENTER", 0, 0)
        local wash = s.glow:CreateTexture(nil, "ARTWORK")
        wash:SetPoint("TOPLEFT", 4, -4); wash:SetPoint("BOTTOMRIGHT", -4, 4)
        wash:SetBlendMode("ADD")
        wash:SetColorTexture(MISSING[1], MISSING[2], MISSING[3], 0.35)
        local pulse = s.glow:CreateAnimationGroup()
        pulse:SetLooping("BOUNCE")
        local a = pulse:CreateAnimation("Alpha")
        a:SetFromAlpha(1); a:SetToAlpha(0.45); a:SetDuration(0.6)
        if a.SetSmoothing then a:SetSmoothing("IN_OUT") end
        s.glow.pulse = pulse
        s.glow:SetAlpha(0)

        s:SetScript("OnEnter", function(self)
            self.edges:SetColor(ar, ag, ab, 1)
            GameTooltip:SetOwner(self, "ANCHOR_TOP")
            local id = self.itemID
            if id and GameTooltip.SetItemByID then GameTooltip:SetItemByID(id)
            else GameTooltip:AddLine(HAND[self.slot] .. ": no poison") end
            local function hint(k, v) GameTooltip:AddDoubleLine(k, v, 1, 1, 1, 0.7, 0.7, 0.7) end
            GameTooltip:AddLine(" ")
            GameTooltip:AddLine("Provisions poisons: " .. HAND[self.slot], ar, ag, ab)
            local active, exp, charges = readEnchant(self.slot)
            if not hasWeapon(self.slot) then hint("Weapon", "none in this slot")
            elseif active then
                local txt = (exp and exp > 0) and (fmtTime(exp - GetTime()) .. " left") or "on"
                if charges and charges > 0 then txt = txt .. ", " .. charges .. " charges" end
                hint("On the weapon", txt)
            elseif active == false then hint("On the weapon", "nothing") end
            if not picks()[self.slot] then GameTooltip:AddLine("Automatic pick", 0.6, 0.6, 0.6) end
            if db().locked then hint("Left-click", "apply to " .. HAND[self.slot]:lower()) else hint("Drag", "move the bar (lock it to apply)") end
            hint("Right-click", "pick a poison")
            if db().locked then hint("Alt + click", "unlock the bar") end
            GameTooltip:Show()
        end)
        s:SetScript("OnLeave", function(self) self.edges:SetColor(1, 1, 1, 0.2); GameTooltip:Hide() end)
        s:HookScript("OnClick", function(self, button)
            if button == "RightButton" then openPicker(self)
            elseif button == "LeftButton" and IsAltKeyDown() then unlock() end
        end)
        buttons[i] = s
    end
end

-- counts, timers, glow: allowed at any time
local function updateVisuals()
    if not bar or not bar:IsShown() then return end
    local glowOn = db().glow
    local dead = UnitIsDeadOrGhost("player")
    for _, s in ipairs(buttons) do
        local id = s.itemID
        local weapon = hasWeapon(s.slot)
        local count = id and (inBags[id] or (getCount and getCount(id)) or 0) or 0
        s.tex:SetTexture(id and itemIcon(id) or "Interface\\Icons\\INV_Misc_QuestionMark")
        s.count:SetText(id and count or "")
        local usable = weapon and count > 0
        s.tex:SetDesaturated(not usable)
        s.tex:SetAlpha(usable and 1 or 0.4)
        if count == 0 and id then s.count:SetTextColor(1, 0.35, 0.3) else s.count:SetTextColor(1, 1, 1) end
        local active, exp = readEnchant(s.slot)
        if active and exp and exp > 0 then
            local left = exp - GetTime()
            s.time:SetText(left > 0 and fmtTime(left) or "")
            if left < 120 then s.time:SetTextColor(1, 0.35, 0.3) else s.time:SetTextColor(1, 0.9, 0.5) end
        else
            s.time:SetText("")
        end
        setGlow(s, glowOn and usable and active == false and not dead and true or false)
    end
end

-- which poison each button uses, macros, size and place: only outside combat (protected buttons)
local function layout()
    if InCombatLockdown() then layoutPending = true; return end
    layoutPending = false
    local b = db()
    if not isRogue() or not b.show then
        if bar then bar:Hide() end
        return
    end
    if not bar then buildBar() end
    local size = iconSize()
    local grow = b.grow or "RIGHT"
    for i, s in ipairs(buttons) do
        s:SetSize(size, size)
        s.glow.halo:SetSize(size * 1.9, size * 1.9)
        s.count:SetFont(fontPath(), math.max(9, math.floor(size * 0.38)), "OUTLINE")
        s.time:SetFont(fontPath(), math.max(8, math.floor(size * 0.32)), "OUTLINE")
        s.hand:SetFont(fontPath(), math.max(7, math.floor(size * 0.26)), "OUTLINE")
        s:ClearAllPoints()
        local off = BAR_GAP + (i - 1) * (size + BAR_GAP)
        if grow == "LEFT" then s:SetPoint("RIGHT", bar, "RIGHT", -off, 0)
        elseif grow == "UP" then s:SetPoint("BOTTOM", bar, "BOTTOM", 0, off)
        elseif grow == "DOWN" then s:SetPoint("TOP", bar, "TOP", 0, -off)
        else s:SetPoint("LEFT", bar, "LEFT", off, 0) end
        local id = resolve(s.slot)
        s.itemID = id
        if requestItem and id then pcall(requestItem, id) end
        if b.locked and id then
            s:SetAttribute("type1", "macro")
            s:SetAttribute("macrotext1", "/use item:" .. id .. "\n/use " .. s.slot)
        else
            s:SetAttribute("type1", nil) -- unlocked (moving) or nothing to apply
        end
        s:Show()
    end
    local ar, ag, ab = accent()
    if b.locked then bar.edges:SetColor(1, 1, 1, 0.15) else bar.edges:SetColor(ar, ag, ab, 1) end
    bar.dragLabel:SetShown(not b.locked)
    bar.lockBtn:SetShown(not b.locked)
    if NS.placeBarButtons then NS.placeBarButtons(bar) end
    bar.gearBtn:SetShown(not b.locked)
    local length = BAR_GAP + #SLOTS * (size + BAR_GAP)
    if grow == "UP" or grow == "DOWN" then bar:SetSize(size + BAR_GAP * 2, length)
    else bar:SetSize(length, size + BAR_GAP * 2) end
    applyAnchor()
    bar:Show()
end

refresh = function()
    local ok, err = pcall(function() scanBags(); layout(); updateVisuals() end)
    if not ok and not errorShown then
        errorShown = true
        out("poison bar error: " .. tostring(err))
    end
end
local function safeVisuals()
    local ok, err = pcall(updateVisuals)
    if not ok and not errorShown then
        errorShown = true
        out("poison bar error: " .. tostring(err))
    end
end
PZ.refresh = refresh

---------------------------------------------------------------- settings (used by the settings window)
-- keys: poisonShow, poisonLock, poisonGrow, poisonGlow
function PZ.get(key)
    local b = db()
    if key == "poisonShow" then return b.show
    elseif key == "poisonLock" then return b.locked
    elseif key == "poisonGrow" then return b.grow
    elseif key == "poisonGlow" then return b.glow end
end
function PZ.set(key, v)
    local b = db()
    if key == "poisonGlow" then b.glow = v; safeVisuals(); return end
    if not changeAllowed() then return end
    if key == "poisonShow" then b.show = v
    elseif key == "poisonLock" then b.locked = v
    elseif key == "poisonGrow" then
        if b.grow == v then return end
        b.grow = v
        if bar and bar:IsShown() then savePos() end
    end
    refresh()
end
function PZ.resetPosition()
    if not changeAllowed("move") then return end
    db().pos = nil
    if bar then bar:ClearAllPoints(); bar:SetPoint("CENTER", UIParent, "CENTER", 0, -240) end
end

-- /prov poisons [lock|unlock|show|hide|auto]
function PZ.slash(input)
    local cmd = ((input or ""):match("^%s*(%S*)") or ""):lower()
    if cmd == "unlock" then unlock()
    elseif cmd == "lock" then PZ.set("poisonLock", true)
    elseif cmd == "show" then PZ.set("poisonShow", true)
    elseif cmd == "hide" then PZ.set("poisonShow", false)
    elseif cmd == "auto" then wipe(picks()); refresh(); out("both poison buttons back to Automatic")
    else
        if not isRogue() then out("the poison bar is for rogues") end
        out("/prov poisons lock | unlock | show | hide | auto (both hands back to the automatic pick). Right-click a button to pick a poison.")
    end
end

---------------------------------------------------------------- events
local ev = CreateFrame("Frame")
ev:SetScript("OnEvent", function(_, event)
    if event == "PLAYER_REGEN_ENABLED" then
        refresh()
    elseif event == "PLAYER_ENTERING_WORLD" then
        refresh()
        C_Timer.After(3, refresh)
    elseif event == "BAG_UPDATE_DELAYED" or event == "PLAYER_EQUIPMENT_CHANGED" or event == "GET_ITEM_INFO_RECEIVED" then
        if InCombatLockdown() then scanBags(); layoutPending = true; safeVisuals() else refresh() end
    else
        safeVisuals()
    end
end)
for _, e in ipairs({ "PLAYER_ENTERING_WORLD", "PLAYER_REGEN_ENABLED", "BAG_UPDATE_DELAYED", "PLAYER_EQUIPMENT_CHANGED",
                     "GET_ITEM_INFO_RECEIVED", "PLAYER_DEAD", "PLAYER_ALIVE", "PLAYER_UNGHOST" }) do
    pcall(ev.RegisterEvent, ev, e)
end
pcall(ev.RegisterUnitEvent, ev, "UNIT_INVENTORY_CHANGED", "player")

-- timers count down: once a second while the bar is up
C_Timer.NewTicker(1, function() if bar and bar:IsShown() then safeVisuals() end end)
