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

H.W, H.H = 340, 92

function H.Build()
    if H.frame then return H.frame end
    local f = CreateFrame("Frame", "ShadsunDivineFlowHud", UIParent, "BackdropTemplate")
    f:SetSize(H.W, H.H)
    f:SetFrameStrata("MEDIUM")
    f:SetClampedToScreen(true)
    f:SetMovable(true)
    f:EnableMouse(false)
    f:RegisterForDrag("LeftButton")
    f:SetScript("OnDragStart", function(self) if not InCombatLockdown() then self:StartMoving() end end)
    f:SetScript("OnDragStop", function(self)
        self:StopMovingOrSizing()
        local l, t = self:GetLeft(), self:GetTop()
        if l and t then
            ns.db.windows.hud = { x = math.floor(l + 0.5), y = math.floor(t - (UIParent:GetHeight() or 0) + 0.5) }
            H.Place()
        end
    end)
    f:SetBackdrop(W.PANEL_BACKDROP)
    f:SetBackdropColor(0, 0, 0, 0)
    f:SetBackdropBorderColor(0, 0, 0, 0)
    -- Grande icône et sa touche / big icon and its key
    local icon = f:CreateTexture(nil, "ARTWORK")
    icon:SetSize(56, 56)
    icon:SetPoint("TOPLEFT", 4, -4)
    icon:SetTexCoord(0.08, 0.92, 0.08, 0.92)
    f.icon = icon
    local key = f:CreateFontString(nil, "OVERLAY", "GameFontNormalLarge")
    key:SetPoint("CENTER", icon, "CENTER", 0, 0)
    key:SetTextColor(1, 0.85, 0.25)
    pcall(key.SetFont, key, STANDARD_TEXT_FONT or "Fonts\\FRIZQT__.TTF", 26, "THICKOUTLINE")
    f.key = key
    local now = f:CreateFontString(nil, "OVERLAY", "GameFontNormalLarge")
    now:SetPoint("TOPLEFT", icon, "TOPRIGHT", 10, -2)
    now:SetWidth(H.W - 76)
    now:SetJustifyH("LEFT")
    now:SetWordWrap(false)
    pcall(now.SetFont, now, STANDARD_TEXT_FONT or "Fonts\\FRIZQT__.TTF", 18, "OUTLINE")
    f.now = now
    local why = f:CreateFontString(nil, "OVERLAY", "GameFontHighlight")
    why:SetPoint("TOPLEFT", now, "BOTTOMLEFT", 0, -4)
    why:SetWidth(H.W - 76)
    why:SetJustifyH("LEFT")
    why:SetWordWrap(false)
    pcall(why.SetFont, why, STANDARD_TEXT_FONT or "Fonts\\FRIZQT__.TTF", 13, "OUTLINE")
    f.why = why
    -- Étape à surveiller (orange, avec icônes) / watch step (orange, icons)
    local watch = f:CreateFontString(nil, "OVERLAY", "GameFontNormalLarge")
    watch:SetPoint("TOPLEFT", icon, "BOTTOMLEFT", 0, -6)
    watch:SetWidth(H.W - 8)
    watch:SetJustifyH("LEFT")
    watch:SetWordWrap(false)
    pcall(watch.SetFont, watch, STANDARD_TEXT_FONT or "Fonts\\FRIZQT__.TTF", 16, "OUTLINE")
    f.watch = watch
    -- Indication de déplacement (réglages ouverts) / move hint (settings open)
    local hint = f:CreateFontString(nil, "OVERLAY", "GameFontDisableSmall")
    hint:SetPoint("BOTTOMRIGHT", -4, 4)
    hint:SetText(TR("Tire pour déplacer"))
    hint:Hide()
    f.hint = hint
    f:Hide()
    H.frame = f
    H.Place()
    return f
end

function H.Place()
    local f = H.frame
    if not f then return end
    f:ClearAllPoints()
    local p = ns.db.windows.hud
    if p and p.x then f:SetPoint("TOPLEFT", UIParent, "TOPLEFT", p.x, p.y)
    else f:SetPoint("CENTER", UIParent, "CENTER", 0, -140) end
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

-- Mise à jour (appelée par la boucle de guidage) / update (from the guidance loop)
function H.Update(st, now, watch)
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
    if now then
        f.icon:SetTexture(S.Icon(now[1]))
        f.icon:Show()
        local lbl = ""
        for _, b in ipairs(ns.Bar.slots or {}) do
            if b.spellKey == now[1] and b:IsShown() then lbl = b.keyText:GetText() or "" end
        end
        f.key:SetText(lbl)
        local hex = (now.confidence == "conditional") and "ffff9933" or U.colors.on
        f.now:SetText(U.Color(hex, S.Name(now[1])))
        f.why:SetText(ns.Bar.WhyText and ns.Bar.WhyText(now) or TR(now[3]))
    else
        f.icon:Hide()
        f.key:SetText("")
        f.now:SetText(edit and U.Color(U.colors.dim, TR("Guidage au centre de l'écran")) or "")
        f.why:SetText("")
    end
    f.watch:SetText(watch and U.Color("ffff9933", ns.Bar.AlertText(watch)) or "")
end
