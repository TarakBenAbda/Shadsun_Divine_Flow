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
GB.mods = {}       -- bouton → { clé → "shift" | "ctrl" | "alt" }
GB.direct = {}     -- clé → nombre de boutons sans touche à tenir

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

-- Sorts écrits dans une macro, avec la touche à tenir (Maj, Ctrl, Alt) :
-- { { key = "command", mod = "shift" }, { key = "judgement" } }
-- Spells written in a macro, with the modifier to hold.
function GB.ParseMacro(body)
    local out, seen = {}, {}
    local T = ns.Tracker
    if type(body) ~= "string" or not T then return out end
    for line in body:gmatch("[^\r\n]+") do
        local cmd, rest = line:match("^%s*(/%S+)%s+(.+)$")
        cmd = cmd and cmd:lower()
        if cmd and cmd ~= "/cancelaura" and cmd ~= "/run" and cmd ~= "/script" then
            for clause in rest:gmatch("[^;]+") do
                local mod, plain, any = nil, false, false
                for cond in clause:gmatch("%[(.-)%]") do
                    any = true
                    local found
                    for part in cond:gmatch("[^,]+") do
                        found = found or part:match("^%s*mod:(%a+)") or part:match("^%s*modifier:(%a+)")
                    end
                    if found then mod = mod or found else plain = true end
                end
                if plain or not any then mod = nil end
                local text = clause:gsub("%[.-%]", ""):gsub("^%s*reset=%S+%s*", "")
                for name in text:gmatch("[^,]+") do
                    name = name:gsub("%(.-%)%s*$", ""):gsub("^[%s!]+", ""):gsub("%s+$", "")
                    local key = name ~= "" and T.KeyOfName(name)
                    if key and not seen[key] then
                        seen[key] = true
                        out[#out + 1] = { key = key, mod = mod }
                    end
                end
            end
        end
    end
    return out
end

-- Texte d'une macro posée sur un emplacement / body of the macro in a slot
local function macroBody(slot, id, sub)
    if not GetMacroInfo then return nil end
    local idx
    if sub == "spell" then
        -- id = numéro du sort : la macro se retrouve par son nom affiché
        -- id = spell id: the macro is found by its displayed name
        local okT, name = pcall(GetActionText or function() end, slot)
        name = okT and U.Plain(name)
        if type(name) ~= "string" or name == "" or not GetMacroIndexByName then return nil end
        local okI, i = pcall(GetMacroIndexByName, name)
        idx = okI and tonumber(U.Plain(i))
    else
        idx = tonumber(id)
    end
    if not idx or idx <= 0 then return nil end
    local ok, _, _, body = pcall(GetMacroInfo, idx)
    return ok and U.Plain(body) or nil
end

-- Sorts contenus dans un emplacement → clés du catalogue
-- Spells held by a slot → catalogue keys
function GB.KeysOfSlot(slot)
    local T = ns.Tracker
    if not GetActionInfo or not T then return {} end
    local ok, kind, id, sub = pcall(GetActionInfo, slot)
    if not ok then return {} end
    kind, id, sub = U.Plain(kind), U.Plain(id), U.Plain(sub)
    if kind == "spell" and id then
        local key = T.KeyOfSpell(id)
        return key and { { key = key } } or {}
    end
    if kind ~= "macro" then return {} end
    local shown = T.KeyOfAction(slot)
    local list = GB.ParseMacro(macroBody(slot, id, sub))
    -- Deux macros du même nom : le texte trouvé peut être celui de l'autre. Le
    -- sort montré par le jeu fait foi. / Same-named macros: the shown spell wins.
    local has = false
    for _, e in ipairs(list) do if e.key == shown then has = true end end
    if shown and not has then list = { { key = shown } } end
    return list
end

GB.MOD_TEXT = { shift = "Maj", ctrl = "Ctrl", alt = "Alt" }

local function overlayFor(btn)
    local o = GB.overlays[btn]
    if o then return o end
    o = CreateFrame("Frame", nil, UIParent, "BackdropTemplate")
    o:SetBackdrop({ edgeFile = "Interface\\Buttons\\WHITE8X8", edgeSize = 2 })
    o:SetPoint("TOPLEFT", btn, "TOPLEFT", -2, 2)
    o:SetPoint("BOTTOMRIGHT", btn, "BOTTOMRIGHT", 2, -2)
    o:SetFrameStrata("HIGH")
    o:EnableMouse(false)
    -- « Maj », « Ctrl » : touche à tenir pour ce sort d'une macro
    -- Modifier to hold for this spell of a macro
    local m = o:CreateFontString(nil, "OVERLAY", "GameFontNormalSmall")
    m:SetPoint("BOTTOM", 0, 3)
    pcall(m.SetFont, m, STANDARD_TEXT_FONT or "Fonts\\FRIZQT__.TTF", 11, "THICKOUTLINE")
    o.mod = m
    o:Hide()
    o.btn = btn
    GB.overlays[btn] = o
    return o
end

-- Relit tes barres : quel bouton contient quel sort.
-- Rescans your bars: which button holds which spell.
function GB.Scan()
    wipe(GB.map)
    wipe(GB.mods)
    wipe(GB.direct)
    GB.count = 0
    for _, p in ipairs(GB.PREFIXES) do
        for i = 1, p[2] do
            local btn = _G[p[1] .. i]
            if type(btn) == "table" and type(btn.IsVisible) == "function" then
                local slot = actionOf(btn)
                local list = slot and GB.KeysOfSlot(slot) or {}
                for _, e in ipairs(list) do
                    GB.map[e.key] = GB.map[e.key] or {}
                    -- Boutons directs d'abord, « avec Maj » ensuite / direct first
                    table.insert(GB.map[e.key], e.mod and (#GB.map[e.key] + 1) or 1 + (GB.direct[e.key] or 0), btn)
                    if e.mod then
                        GB.mods[btn] = GB.mods[btn] or {}
                        GB.mods[btn][e.key] = e.mod
                    else
                        GB.direct[e.key] = (GB.direct[e.key] or 0) + 1
                    end
                end
                if #list > 0 then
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
                -- Un bouton de macro porte plusieurs sorts : la couleur la plus
                -- importante gagne (maintenant, ensuite, à surveiller, manque)
                -- A macro button holds several spells: highest priority wins
                local prio = c[5] or 0
                if o and btn:IsVisible() and (not shown[o] or prio > shown[o]) then
                    o:SetBackdropBorderColor(c[1], c[2], c[3], c[4] or 1)
                    local mod = GB.mods[btn] and GB.mods[btn][key]
                    o.mod:SetText(mod and ns.T(GB.MOD_TEXT[mod] or mod) or "")
                    o.mod:SetTextColor(c[1], c[2], c[3])
                    o:Show()
                    shown[o] = prio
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
            if type(t) == "string" and t ~= "" and t ~= RANGE_INDICATOR and t ~= "●" then
                local mod = GB.mods[btn] and GB.mods[btn][key]
                return mod and (ns.T(GB.MOD_TEXT[mod] or mod) .. "+" .. t) or t
            end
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
