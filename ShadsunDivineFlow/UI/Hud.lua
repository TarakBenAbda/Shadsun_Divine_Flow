-- =============================================================================
-- Shadsun Divine Flow — UI/Hud.lua
-- Auteur : Tarak Ben Abda – décembre 2026
-- FR : Guidage au centre de l'écran (option) : grande icône du sort à lancer
--      avec sa touche, « Maintenant », raison, et l'étape à surveiller avec
--      ses icônes. Panneau non sécurisé (aucun bouton) : il peut apparaître et
--      disparaître en combat, et fonctionne même si la barre est masquée.
--      Visible en combat ou avec une cible ennemie. Il laisse passer les clics ;
--      il se déplace quand la fenêtre des réglages est ouverte.
-- EN : Centre-screen guidance (option): big icon and key, "Now", reason and
--      the watch step. Insecure panel (no buttons): combat-safe, works with
--      the bar hidden. Click-through; movable while the settings are open.
-- =============================================================================
local _, ns = ...
local U, W, S = ns.U, ns.W, ns.Spells
local TR = ns.T
local H = {}
ns.Hud = H

-- Encadré configurable (0.7.0) : ns.db.hudOpts dit ce qui est affiché, et le
-- cadre prend juste la place nécessaire.
-- Configurable panel: ns.db.hudOpts says what is shown; the frame fits it.
H.BIG, H.SMALL, H.TEXT_W, H.MAX_STEPS = 56, 38, 330, 3
H.STEP_ALPHA = { 0.95, 0.75, 0.55 }
local FONT = STANDARD_TEXT_FONT or "Fonts\\FRIZQT__.TTF"

local function text(f, template, size, flags, wrap)
    local fs = f:CreateFontString(nil, "OVERLAY", template)
    fs:SetJustifyH("LEFT")
    fs:SetWordWrap(wrap or false)
    pcall(fs.SetFont, fs, FONT, size, flags or "OUTLINE")
    return fs
end

local function opts() return ns.db.hudOpts end

function H.Scale() return tonumber(type(ns.db.scale) == "table" and ns.db.scale.hud) or 1 end
function H.SetScale(v)
    ns.db.scale = type(ns.db.scale) == "table" and ns.db.scale or {}
    ns.db.scale.hud = math.floor(U.Clamp(v, 0.5, 2) * 10 + 0.5) / 10
    H.Place()
end

function H.Build()
    if H.frame then return H.frame end
    local f = CreateFrame("Frame", "ShadsunDivineFlowHud", UIParent, "BackdropTemplate")
    f:SetFrameStrata("MEDIUM")
    f:SetClampedToScreen(true)
    f:SetMovable(true)
    f:EnableMouse(false)
    f:RegisterForDrag("LeftButton")
    f:SetScript("OnDragStart", function(self) if not InCombatLockdown() then self:StartMoving() end end)
    f:SetScript("OnDragStop", function(self)
        self:StopMovingOrSizing()
        local l, t, s = self:GetLeft(), self:GetTop(), H.Scale()
        if l and t then
            -- Position gardée en unités de l'écran, quelle que soit la taille
            -- Stored in screen units, whatever the scale
            ns.db.windows.hud = { x = math.floor(l * s + 0.5), y = math.floor(t * s - (UIParent:GetHeight() or 0) + 0.5) }
            H.Place()
        end
    end)
    f:SetBackdrop(W.PANEL_BACKDROP)
    f:SetBackdropColor(0, 0, 0, 0)
    f:SetBackdropBorderColor(0, 0, 0, 0)
    local icon = f:CreateTexture(nil, "ARTWORK")
    icon:SetSize(H.BIG, H.BIG)
    icon:SetTexCoord(0.08, 0.92, 0.08, 0.92)
    f.icon = icon
    f.key = text(f, "GameFontNormalLarge", 26, "THICKOUTLINE")
    f.key:SetPoint("CENTER", icon, "CENTER", 0, 0)
    f.key:SetTextColor(1, 0.85, 0.25)
    f.now = text(f, "GameFontNormalLarge", 18)
    f.now:SetWidth(H.TEXT_W)
    f.why = text(f, "GameFontHighlight", 13)
    f.why:SetWidth(H.TEXT_W)
    f.watch = text(f, "GameFontNormalLarge", 16)
    f.watch:SetWidth(H.TEXT_W)
    -- Petites icônes des prochaines étapes / small icons of the next steps
    f.steps = {}
    for i = 1, H.MAX_STEPS do
        local s = CreateFrame("Frame", nil, f)
        s:SetSize(H.SMALL, H.SMALL)
        s:EnableMouse(false)
        s.tex = s:CreateTexture(nil, "ARTWORK")
        s.tex:SetAllPoints(s)
        s.tex:SetTexCoord(0.08, 0.92, 0.08, 0.92)
        s.time = text(s, "GameFontNormalLarge", 17, "THICKOUTLINE")
        s.time:SetPoint("CENTER", 0, 0)
        s.time:SetTextColor(1, 1, 1)
        s.key = text(s, "GameFontNormalSmall", 11, "THICKOUTLINE")
        s.key:SetPoint("BOTTOMRIGHT", 0, 1)
        s.key:SetTextColor(1, 0.85, 0.25)
        s:Hide()
        f.steps[i] = s
    end
    -- Indication de déplacement, sous l'encadré / move hint, below the panel
    local hint = f:CreateFontString(nil, "OVERLAY", "GameFontDisableSmall")
    hint:SetPoint("TOPLEFT", f, "BOTTOMLEFT", 2, -2)
    hint:SetText(TR("Tire pour déplacer"))
    hint:Hide()
    f.hint = hint
    f:Hide()
    H.frame = f
    H.Layout()
    return f
end

-- Place chaque élément choisi et ajuste la taille du cadre.
-- Une rangée d'icônes (grande, puis petites) ; les textes vont à droite s'il
-- n'y a pas de petites icônes, sinon dessous.
-- Places the chosen items and fits the frame.
function H.Layout()
    local f = H.frame
    if not f then return end
    local o, PAD = opts(), 4
    local n = U.Clamp(tonumber(o.steps) or 0, 0, H.MAX_STEPS)
    local x, w, h = PAD, 0, 0
    f.icon:ClearAllPoints()
    if o.icon then
        f.icon:SetPoint("TOPLEFT", x, -PAD)
        x = x + H.BIG
        w, h = x, PAD + H.BIG
    end
    for i, s in ipairs(f.steps) do
        s:ClearAllPoints()
        if i <= n then
            if x > PAD then x = x + 6 end
            s:SetPoint("TOPLEFT", x, o.icon and -(PAD + H.BIG - H.SMALL) or -PAD)
            x = x + H.SMALL
            w, h = x, math.max(h, PAD + H.SMALL)
        end
    end
    local beside = o.icon and n == 0
    local tx = beside and (PAD + H.BIG + 10) or PAD
    local ty = beside and (PAD + 4) or (h > 0 and h + 6 or PAD)
    for _, e in ipairs({ { "name", f.now, 22 }, { "why", f.why, 18 } }) do
        e[2]:ClearAllPoints()
        e[2]:SetShown(o[e[1]] and true or false)
        if o[e[1]] then
            e[2]:SetPoint("TOPLEFT", tx, -ty)
            ty = ty + e[3]
            w = math.max(w, tx + H.TEXT_W)
            h = math.max(h, ty)
        end
    end
    f.watch:ClearAllPoints()
    f.watch:SetShown(o.watch and true or false)
    if o.watch then
        f.watch:SetPoint("TOPLEFT", PAD, -(h > 0 and h + 6 or PAD))
        h = (h > 0 and h + 6 or PAD) + 20
        w = math.max(w, PAD + H.TEXT_W)
    end
    H.W, H.H = math.max(w + PAD, 40), math.max(h + PAD, 24)
    f:SetSize(H.W, H.H)
    H.Place()
end

function H.Place()
    local f = H.frame
    if not f then return end
    local s = H.Scale()
    f:SetScale(s)
    f:ClearAllPoints()
    local p = ns.db.windows.hud
    if p and p.x then f:SetPoint("TOPLEFT", UIParent, "TOPLEFT", p.x / s, p.y / s)
    else f:SetPoint("CENTER", UIParent, "CENTER", 0, -140 / s) end
end

function H.Reset()
    ns.db.windows.hud = nil
    H.Place()
end

-- Réglages ouverts : le panneau se montre et se déplace ; sinon il laisse
-- passer les clics. / Settings open: shown and movable; else click-through.
local function editing()
    local cf = ns.UI and ns.UI.Frame and ns.UI.Frame()
    return cf and cf:IsShown() and not InCombatLockdown()
end

-- Touche d'un sort : bouton de la barre Divine Flow, sinon ta barre du jeu
-- Key of a spell: Divine Flow button, else your game bar
function H.KeyFor(key)
    for _, b in ipairs(ns.Bar.slots or {}) do
        if b.spellKey == key and b:IsShown() then
            local t = b.keyText:GetText()
            if t and t ~= "" then return t end
        end
    end
    return ns.GameBars and ns.GameBars.KeyOf(key) or ""
end

-- Exemple montré pendant le réglage, sans cible / sample shown while editing
local function sample(sit)
    local list = {}
    for _, k in ipairs(ns.Engine.SlotsOf(sit)) do if #list < 4 then list[#list + 1] = k end end
    if #list == 0 then return nil, {} end
    local steps = {}
    for i = 2, #list do steps[#steps + 1] = { key = list[i], wait = (i - 1) * 2, cd = i > 2 } end
    return { list[1], nil, "Exemple : ici s'affiche l'explication", key = list[1], confidence = "verified", unknowns = {} }, steps
end

local function drawSteps(f, list)
    local o = opts()
    for i, s in ipairs(f.steps) do
        local e = i <= (tonumber(o.steps) or 0) and list[i]
        if e then
            s.tex:SetTexture(S.Icon(e.key))
            s:SetAlpha(H.STEP_ALPHA[i])
            local wait = math.floor((e.wait or 0) + 0.5)
            -- Chiffre seulement si le sort attend sa propre recharge
            -- Number only when the spell waits for its own cooldown
            s.time:SetText((o.stepTime and e.cd and wait > 0) and tostring(wait) or "")
            s.key:SetText(o.key and H.KeyFor(e.key) or "")
            s.spellKey = e.key
            s:Show()
        else
            s.spellKey = nil
            s:Hide()
        end
    end
end

-- Mise à jour (appelée par la boucle de guidage) / update (from the guidance loop)
function H.Update(st, now, watch, nxt, sit)
    local f = H.frame
    if not (ns.db and ns.db.hud) then
        if f then f:Hide() end
        if ns.Bar.EditAlert then ns.Bar.EditAlert(editing()) end
        return
    end
    f = f or H.Build()
    local edit = editing()
    if ns.Bar.EditAlert then ns.Bar.EditAlert(edit) end
    f:EnableMouse(edit and true or false)
    f.hint:SetShown(edit and true or false)
    f:SetBackdropColor(0, 0, 0, edit and 0.5 or 0)
    f:SetBackdropBorderColor(W.GOLD[1], W.GOLD[2], W.GOLD[3], edit and 0.8 or 0)
    local active = st and (st.combat or (st.t and st.t.hostile))
    if not active and not edit then f:Hide(); return end
    f:Show()
    local o = opts()
    local steps = {}
    if edit and not active then
        now, steps = sample(sit)
    elseif (tonumber(o.steps) or 0) > 0 and st then
        if o.stepMode == "ready" then steps = ns.Engine.ReadyList(sit, st, now, o.steps)
        else steps = ns.Engine.Plan(sit, st, now, nxt, o.steps) end
    end
    drawSteps(f, steps)
    if now then
        local lbl = o.key and H.KeyFor(now[1]) or ""
        f.icon:SetTexture(S.Icon(now[1]))
        f.icon:SetShown(o.icon and true or false)
        f.key:SetText(o.icon and lbl or "")
        local hex = (now.confidence == "conditional") and "ffff9933" or U.colors.on
        local title = U.Color(hex, S.Name(now[1]))
        if not o.icon and lbl ~= "" then title = U.Color("ffffd940", "[" .. lbl .. "] ") .. title end
        f.now:SetText(title)
        f.why:SetText(ns.Bar.WhyText and ns.Bar.WhyText(now) or TR(now[3]))
    else
        f.icon:Hide()
        f.key:SetText("")
        f.now:SetText("")
        f.why:SetText("")
    end
    f.watch:SetText(watch and U.Color("ffff9933", ns.Bar.AlertText(watch)) or "")
end
