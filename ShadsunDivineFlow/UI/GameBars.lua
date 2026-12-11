-- =============================================================================
-- Shadsun Divine Flow — UI/GameBars.lua
-- Auteur : Tarak Ben Abda – décembre 2026
-- FR : Mêmes couleurs que la barre Divine Flow sur les barres d'action du jeu
--      (et des add-ons de barres courants) : vert = sort conseillé, bleu =
--      suivant, orange = à surveiller, rouge = bénédiction, aura ou Épuration
--      qui manque. Un cadre coloré non sécurisé est posé par-dessus chaque
--      bouton qui contient le même sort : il ne touche pas au bouton, ne prend
--      pas la souris et peut donc changer en combat.
--      La correspondance bouton → sort est relue quand tes barres changent.
-- EN : Same colours on the game's action bars: an insecure coloured frame is
--      laid over every button holding the same spell (no click, combat-safe).
-- =============================================================================
local _, ns = ...
local U, W = ns.U, ns.W
local GB = {}
ns.GameBars = GB

-- Préfixes des boutons : barres de Blizzard, Bartender4, Dominos, ElvUI
-- Button prefixes: Blizzard bars, Bartender4, Dominos, ElvUI
GB.PREFIXES = {
    { "ActionButton", 12 }, { "MultiBarBottomLeftButton", 12 }, { "MultiBarBottomRightButton", 12 },
    { "MultiBarRightButton", 12 }, { "MultiBarLeftButton", 12 }, { "MultiBar5Button", 12 },
    { "MultiBar6Button", 12 }, { "MultiBar7Button", 12 }, { "BT4Button", 120 }, { "DominosActionButton", 120 },
}
for bar = 1, 10 do GB.PREFIXES[#GB.PREFIXES + 1] = { "ElvUI_Bar" .. bar .. "Button", 12 } end

GB.map = {}        -- clé de sort → { boutons } / spell key → { buttons }
GB.overlays = {}   -- bouton → cadre coloré / button → coloured frame
GB.count = 0

-- Emplacement d'action d'un bouton (barres de Blizzard ou d'add-ons)
-- Action slot of a button (Blizzard or add-on bars)
local function actionOf(btn)
    local ok, v
    if type(btn.CalculateAction) == "function" then
        ok, v = pcall(btn.CalculateAction, btn)
        if ok and tonumber(v) then return tonumber(v) end
    end
    if type(btn.GetPagedID) == "function" then
        ok, v = pcall(btn.GetPagedID, btn)
        if ok and tonumber(v) then return tonumber(v) end
    end
    if tonumber(rawget(btn, "action")) then return tonumber(rawget(btn, "action")) end
    if type(btn.GetAttribute) == "function" then
        ok, v = pcall(btn.GetAttribute, btn, "action")
        if ok and tonumber(v) then return tonumber(v) end
    end
    return nil
end

-- Sort contenu dans un emplacement → clé du catalogue
-- Spell held by a slot → catalogue key
local function keyOfSlot(slot)
    if not GetActionInfo then return nil end
    local ok, kind, id = pcall(GetActionInfo, slot)
    if not ok then return nil end
    kind, id = U.Plain(kind), U.Plain(id)
    if kind == "spell" and id then return ns.Tracker and ns.Tracker.KeyOfSpell(id) end
    if kind == "macro" and id and GetMacroSpell then
        local okM, sid = pcall(GetMacroSpell, id)
        sid = okM and U.Plain(sid)
        if sid then return ns.Tracker and ns.Tracker.KeyOfSpell(sid) end
    end
    return nil
end

local function overlayFor(btn)
    local o = GB.overlays[btn]
    if o then return o end
    o = CreateFrame("Frame", nil, UIParent, "BackdropTemplate")
    o:SetBackdrop({ edgeFile = "Interface\\Buttons\\WHITE8X8", edgeSize = 2 })
    o:SetPoint("TOPLEFT", btn, "TOPLEFT", -2, 2)
    o:SetPoint("BOTTOMRIGHT", btn, "BOTTOMRIGHT", 2, -2)
    o:SetFrameStrata("HIGH")
    o:EnableMouse(false)
    o:Hide()
    o.btn = btn
    GB.overlays[btn] = o
    return o
end

-- Relit tes barres : quel bouton contient quel sort.
-- Rescans your bars: which button holds which spell.
function GB.Scan()
    wipe(GB.map)
    GB.count = 0
    for _, p in ipairs(GB.PREFIXES) do
        for i = 1, p[2] do
            local btn = _G[p[1] .. i]
            if type(btn) == "table" and type(btn.IsVisible) == "function" then
                local slot = actionOf(btn)
                local key = slot and keyOfSlot(slot)
                if key then
                    GB.map[key] = GB.map[key] or {}
                    table.insert(GB.map[key], btn)
                    overlayFor(btn)
                    GB.count = GB.count + 1
                end
            end
        end
    end
end

-- Couleurs : { clé = { r, g, b, pulsation } } ; le reste est effacé.
-- Colours: { key = { r, g, b, pulse } }; everything else is cleared.
function GB.Paint(colors)
    local shown = {}
    if ns.db and ns.db.gameBars and colors then
        for key, c in pairs(colors) do
            for _, btn in ipairs(GB.map[key] or {}) do
                local o = GB.overlays[btn]
                if o and btn:IsVisible() then
                    o:SetBackdropBorderColor(c[1], c[2], c[3], c[4] or 1)
                    o:Show()
                    shown[o] = true
                end
            end
        end
    end
    for _, o in pairs(GB.overlays) do
        if not shown[o] then o:Hide() end
    end
end

-- Touche affichée par le jeu sur ton bouton qui contient ce sort
-- (« E », « s-R »…), ou nil / key shown by the game on your button
function GB.KeyOf(key)
    for _, btn in ipairs(GB.map[key] or {}) do
        local hk = rawget(btn, "HotKey")
        if not hk and btn.GetName then
            local okN, name = pcall(btn.GetName, btn)
            hk = okN and name and _G[name .. "HotKey"]
        end
        if hk and hk.GetText then
            local ok, t = pcall(hk.GetText, hk)
            t = ok and U.Plain(t)
            -- « ● » = indicateur de portée sans touche / range dot without key
            if type(t) == "string" and t ~= "" and t ~= RANGE_INDICATOR and t ~= "●" then return t end
        end
    end
    return nil
end

function GB.Refresh()
    GB.Scan()
    if not (ns.db and ns.db.gameBars) then GB.Paint(nil) end
end

local function later()
    if GB.scheduled then return end
    GB.scheduled = true
    C_Timer.After(0.3, function()
        GB.scheduled = nil
        local ok, err = pcall(GB.Scan)
        if not ok and ns.Diag then ns.Diag.Error("barres du jeu", err) end
    end)
end

ns.OnLogin(function()
    local _, class = UnitClass("player")
    if class ~= "PALADIN" then return end
    for _, ev in ipairs({ "ACTIONBAR_SLOT_CHANGED", "ACTIONBAR_PAGE_CHANGED", "UPDATE_BONUS_ACTIONBAR",
        "PLAYER_ENTERING_WORLD", "SPELLS_CHANGED", "UPDATE_MACROS" }) do
        ns.RegisterEvent(ev, later)
    end
    later()
end)
