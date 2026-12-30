-- =============================================================================
-- Shadsun Divine Flow — UI/Bar.lua
-- Auteur : Tarak Ben Abda – décembre 2026
-- FR : Barre de combat qui s'ajoute aux barres d'action du jeu (sans les
--      remplacer) :
--        • 8 boutons sécurisés (SecureActionButtonTemplate) qui lancent un sort
--          fixe ; cliquables et bindables (Bindings.xml, touches CLICK) ;
--        • la situation affichée (page) change par la liste hors combat, ou en
--          combat par les boutons « < » / « > » et leurs touches. Le changement
--          passe par un gestionnaire sécurisé (SecureHandlerAttributeTemplate) :
--          c'est l'action du joueur qui le déclenche, jamais l'add-on ;
--        • guidage : le bouton conseillé brille, « Maintenant » / « Ensuite »
--          et les alertes s'affichent ; recharges, portée et mana sur les
--          boutons ; alertes importantes au centre de l'écran ;
--        • barre utilitaire (bénédictions, auras, Épuration…), avec un repère
--          rouge quand une aura, une bénédiction ou la Fureur vertueuse manque.
--      Contenu des boutons modifié seulement hors combat (règle de Blizzard).
-- EN : Combat bar added next to the game's action bars: 8 secure spell
--      buttons, bindable; page switch through a secure handler (player input
--      only); guidance glow and text; utility bar. Contents change out of
--      combat only.
-- =============================================================================
local _, ns = ...
local TR = ns.T
local U = ns.U
local W = ns.W
local S = ns.Spells
local SIT = ns.Situations
local E = ns.Engine
local B = {}
ns.Bar = B

local NS, NU = SIT.NSLOTS, SIT.NUTIL
local SLOT, GAP, USLOT, UGAP, PAD = 48, 6, 30, 4, 10
B.WIDTH = PAD * 2 + NS * SLOT + (NS - 1) * GAP        -- 446
B.STRIP_H = 18                -- bandeau du haut : titre, Réglages, Fermer (zone de déplacement)
B.HEIGHT = 222
B.MIN_W, B.MIN_H, B.MAX_W, B.MAX_H = 120, 44, 960, 480
B.slots, B.utils, B.pages = {}, {}, {}
B.page, B.spec = 0, "ret"

local BORDER_IDLE = { W.BORDER[1], W.BORDER[2], W.BORDER[3] }
local GREEN = { 0.30, 1.00, 0.30 }
local BLUE = { 0.35, 0.65, 1.00 }
local RED = { 1.00, 0.25, 0.25 }
local ORANGE = { 1.00, 0.60, 0.15 }

-- -----------------------------------------------------------------------------
-- Gestionnaire sécurisé : affichage d'une page (exécuté par le jeu, aussi en
-- combat). Les attributs « p<page>s<i> » portent le nom du sort de chaque
-- bouton ; ils sont écrits hors combat par B.Apply().
-- Secure handler: shows a page; runs in the restricted environment.
-- -----------------------------------------------------------------------------
B.SNIPPET_PAGE = [=[
    if name ~= "page" then return end
    local p = tonumber(value) or 0
    local n = self:GetAttribute("nslots") or 8
    for i = 1, n do
        local b = self:GetFrameRef("slot" .. i)
        if b then
            local sp = self:GetAttribute("p" .. p .. "s" .. i)
            local mt = self:GetAttribute("m" .. p .. "s" .. i)
            if mt then
                b:SetAttribute("type", "macro")
                b:SetAttribute("macrotext", mt)
                b:SetAttribute("spell", sp)
                b:Show()
            elseif sp then
                b:SetAttribute("type", "spell")
                b:SetAttribute("spell", sp)
                b:SetAttribute("macrotext", nil)
                b:Show()
            else
                b:SetAttribute("type", nil)
                b:SetAttribute("spell", nil)
                b:SetAttribute("macrotext", nil)
                b:Hide()
            end
        end
    end
]=]

-- Bouton « < » / « > » : page suivante dans la spécialisation (boucle).
-- La barre est le parent du bouton : pas besoin de référence de cadre.
-- "<" / ">" button: next page within the spec (wraps). The bar is the
-- button's parent: no frame reference needed.
B.SNIPPET_STEP = [=[
    local h = self:GetParent()
    local p = tonumber(h:GetAttribute("page")) or 1
    local first = tonumber(h:GetAttribute("first")) or 1
    local last = tonumber(h:GetAttribute("last")) or first
    p = p + (tonumber(self:GetAttribute("step")) or 1)
    if p > last then p = first elseif p < first then p = last end
    h:SetAttribute("page", p)
]=]

-- -----------------------------------------------------------------------------
-- Construction / build
-- -----------------------------------------------------------------------------
-- Référence de cadre pour le gestionnaire sécurisé. Le client Forever n'a pas
-- la méthode frame:SetFrameRef (0.2.0 : erreur au chargement de la barre) :
-- on passe par la fonction globale de Blizzard SecureHandlerSetFrameRef.
-- Frame reference for the secure handler, through Blizzard's global function
-- (the Forever client has no frame:SetFrameRef method).
local function setRef(frame, label, ref)
    if SecureHandlerSetFrameRef then
        SecureHandlerSetFrameRef(frame, label, ref)
    else
        frame:SetAttribute("frameref-" .. label, GetFrameHandle(ref))
    end
end
B.SetRef = setRef

local function setBorder(b, c, a)
    b:SetBackdropBorderColor(c[1], c[2], c[3], a or 1)
end

local function keyFor(b)
    local keys = { GetBindingKey("CLICK " .. b.buttonName .. ":LeftButton") }
    return keys[1]
end

local function showTip(self)
    local key = self.spellKey
    GameTooltip:SetOwner(self, "ANCHOR_TOP")
    if not key then
        GameTooltip:SetText(TR("Emplacement vide"), 1, 0.82, 0)
        GameTooltip:Show()
        return
    end
    GameTooltip:SetText(S.Name(key), 1, 0.82, 0)
    local role = self.isUtil and E.UtilityRole(key) or SIT.RoleOf(SIT.Get(B.page), key)
    if role then GameTooltip:AddLine(TR(role), 1, 1, 1, true) end
    if self.isUtil then
        local rec = E.Recommended(B.spec, B.last and B.last.st)
        if rec.blessing == key or rec.aura == key then
            GameTooltip:AddLine(TR("Recommandé pour toi maintenant."), 0.4, 1, 0.4, true)
        end
        if S.CATALOG[key] and S.CATALOG[key].blessing then
            GameTooltip:AddLine(TR("Une seule de tes bénédictions à la fois sur une même cible."), 0.75, 0.75, 0.75, true)
        end
        if self.missing then GameTooltip:AddLine(TR("Absent : à lancer"), 1, 0.4, 0.4, true) end
    end
    -- Sort conseillé : objectif, ce qui reste à vérifier, sorts écartés
    -- Suggested spell: goal, what to check, skipped spells
    local now = B.last and B.last.now
    if not self.isUtil and now and now.key == key then
        if now.goal then GameTooltip:AddLine(TR("Objectif : %s", TR(now.goal)), 0.4, 1, 0.4, true) end
        if now.unknowns and #now.unknowns > 0 then
            local parts = {}
            for _, u in ipairs(now.unknowns) do parts[#parts + 1] = TR(u) end
            GameTooltip:AddLine(TR("à vérifier : %s", table.concat(parts, ", ")), 1, 0.6, 0.15, true)
        end
        if now.rejected and #now.rejected > 0 then
            local parts = {}
            for _, x in ipairs(now.rejected) do parts[#parts + 1] = S.Name(x.key) .. " (" .. TR(x.why) .. ")" end
            GameTooltip:AddLine(TR("Écartés : %s", table.concat(parts, ", ")), 0.75, 0.75, 0.75, true)
        end
    end
    local k = keyFor(self)
    GameTooltip:AddLine(TR("Touche : %s", k and ((GetBindingText and GetBindingText(k, "KEY_")) or k) or TR("aucune")), 0.8, 0.8, 0.8)
    local sitT = SIT.Get(B.page)
    if S.HELPFUL[key] and not self.isUtil and sitT and sitT.selfCast and sitT.selfCast[key] then
        GameTooltip:AddLine(TR("Clic : toujours sur toi"), 0.6, 0.6, 0.6)
    elseif key == "cleanse" then
        GameTooltip:AddLine(TR("Clic : sur toi ; Maj + clic : sur ta cible amicale"), 0.6, 0.6, 0.6)
    elseif S.HELPFUL[key] then
        GameTooltip:AddLine(TR("Clic : sur ta cible amicale, sinon sur toi"), 0.6, 0.6, 0.6)
    else
        GameTooltip:AddLine(TR("Clic : lance le sort"), 0.6, 0.6, 0.6)
    end
    GameTooltip:Show()
end

local function makeButton(name, parent, size, isUtil)
    local b = CreateFrame("Button", name, parent, "SecureActionButtonTemplate,BackdropTemplate")
    b:SetSize(size, size)
    b:SetBackdrop(W.PANEL_BACKDROP)
    b:SetBackdropColor(0, 0, 0, 0.75)
    setBorder(b, BORDER_IDLE)
    b.buttonName, b.isUtil = name, isUtil
    local icon = b:CreateTexture(nil, "ARTWORK")
    icon:SetPoint("TOPLEFT", 2, -2)
    icon:SetPoint("BOTTOMRIGHT", -2, 2)
    icon:SetTexCoord(0.08, 0.92, 0.08, 0.92)
    b.icon = icon
    local cd = CreateFrame("Cooldown", nil, b, "CooldownFrameTemplate")
    cd:SetAllPoints(icon)
    -- Pas de chiffres du jeu : ils se superposaient au gros minuteur (« 125 », vu en 0.4.0)
    -- No game numbers: they overlapped the big timer
    cd:SetHideCountdownNumbers(true)
    b.cd = cd
    local glow = b:CreateTexture(nil, "OVERLAY")
    glow:SetPoint("TOPLEFT", -size * 0.22, size * 0.22)
    glow:SetPoint("BOTTOMRIGHT", size * 0.22, -size * 0.22)
    glow:SetTexture("Interface\\Buttons\\UI-ActionButton-Border")
    glow:SetBlendMode("ADD")
    glow:Hide()
    b.glow = glow
    local key = b:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
    key:SetPoint("TOPRIGHT", -3, -3)
    key:SetJustifyH("RIGHT")
    b.keyText = key
    -- Minuteurs (style « gros chiffre ») : un grand nombre blanc cerné de noir
    -- au centre de l'icône (recharge, sinon durée restante de l'effet actif)
    -- et une jauge dorée sous le bouton pour la durée de l'effet.
    -- Timers ("big number" style): large white outlined number in the centre
    -- (cooldown, else remaining effect duration) and a gold gauge under the button.
    local cdText = b:CreateFontString(nil, "OVERLAY", "GameFontNormalLarge")
    cdText:SetPoint("CENTER", 0, 0)
    cdText:SetTextColor(1, 1, 1)
    b.cdText = cdText
    -- Échos d'autorité (bouton Piété) : chiffre en bas à gauche et halo vert
    -- à 3 charges. Le halo est une barre de progression (2 à 3) qui accepte
    -- le nombre même caché par le jeu : il s'allume sans que l'add-on le lise.
    -- Echoes (Righteousness button): count bottom-left and a green glow at 3
    -- stacks, drawn by a 2-to-3 status bar that accepts the hidden count.
    if not isUtil then
        local echoText = b:CreateFontString(nil, "OVERLAY", "GameFontNormalLarge")
        echoText:SetPoint("BOTTOMLEFT", 3, 2)
        echoText:SetTextColor(1, 0.6, 0.15)
        b.echoText = echoText
        local eb = CreateFrame("StatusBar", nil, b)
        eb:SetPoint("TOPLEFT", -size * 0.22, size * 0.22)
        eb:SetPoint("BOTTOMRIGHT", size * 0.22, -size * 0.22)
        eb:SetStatusBarTexture("Interface\\Buttons\\UI-ActionButton-Border")
        eb:SetStatusBarColor(GREEN[1], GREEN[2], GREEN[3], 1)
        eb:SetMinMaxValues(2, 3)
        eb:SetValue(0)
        eb:Hide()
        b.echoBar = eb
    end
    b.timer = cdText
    local track = b:CreateTexture(nil, "BACKGROUND")
    track:SetHeight(4)
    track:SetPoint("TOPLEFT", b, "BOTTOMLEFT", 0, -2)
    track:SetPoint("TOPRIGHT", b, "BOTTOMRIGHT", 0, -2)
    track:SetColorTexture(0, 0, 0, 0.75)
    track:Hide()
    b.track = track
    local gauge = b:CreateTexture(nil, "ARTWORK")
    gauge:SetHeight(4)
    gauge:SetPoint("TOPLEFT", track, "TOPLEFT", 0, 0)
    gauge:SetColorTexture(0.95, 0.66, 0.25, 1)
    gauge:Hide()
    b.gauge = gauge
    local hl = b:CreateTexture(nil, "HIGHLIGHT")
    hl:SetAllPoints(icon)
    hl:SetColorTexture(1, 1, 1, 0.15)
    b:SetScript("OnEnter", showTip)
    b:SetScript("OnLeave", function() GameTooltip:Hide() end)
    -- Clic mémorisé : secours si le jeu cache l'identifiant du sort lancé
    -- Click remembered: fallback if the client hides the cast spell ID
    b:HookScript("PostClick", function(self)
        local T = ns.Tracker
        if not T then return end
        local key = T.KeyOfName(U.Plain(self:GetAttribute("spell"))) or self.spellKey
        if key then T.Attempt(key) end
    end)
    b:SetAttribute("type", nil)
    return b
end

local function makeStep(name, parent, text, step)
    local b = CreateFrame("Button", name, parent, "SecureHandlerClickTemplate,BackdropTemplate")
    b:SetSize(22, 22)
    b:SetBackdrop(W.PANEL_BACKDROP)
    b:SetBackdropColor(W.FIELD_BG[1], W.FIELD_BG[2], W.FIELD_BG[3], W.FIELD_BG[4])
    setBorder(b, BORDER_IDLE)
    local fs = b:CreateFontString(nil, "ARTWORK", "GameFontNormal")
    fs:SetPoint("CENTER", 0, 0)
    fs:SetText(text)
    b.label = fs
    b.buttonName = name
    b:SetAttribute("step", step)
    b:SetAttribute("_onclick", B.SNIPPET_STEP)
    b:SetScript("OnEnter", function(self)
        setBorder(self, W.GOLD)
        local k = keyFor(self)
        W.ShowTip(self, step < 0 and "Situation précédente" or "Situation suivante",
            TR("Marche aussi en combat. Touche : %s", k and ((GetBindingText and GetBindingText(k, "KEY_")) or k) or TR("aucune")))
    end)
    b:SetScript("OnLeave", function(self) setBorder(self, BORDER_IDLE); GameTooltip:Hide() end)
    return b
end

local function sitOptions()
    local o = {}
    for _, s in ipairs(SIT.ForSpec(B.spec)) do o[#o + 1] = { s.page, s.label } end
    return o
end
-- « Auto · Vindicte » : montre la spécialisation retenue en mode automatique.
-- "Auto · Retribution": shows the spec picked in automatic mode.
local function specOptions()
    return { { "auto", TR("Auto") .. " · " .. TR(SIT.SPEC_LABEL[B.spec] or "Vindicte") }, { "ret", "Vindicte" }, { "prot", "Protection" } }
end

local function combatRefusal(what)
    U.Print(TR(what))
end

function B.Build()
    if B.frame then return B.frame end
    local bar = CreateFrame("Frame", "ShadsunDivineFlowBar", UIParent, "SecureHandlerAttributeTemplate,BackdropTemplate")
    B.frame = bar
    bar:SetSize(B.WIDTH, B.HEIGHT)
    bar:SetFrameStrata("MEDIUM")
    bar:SetClampedToScreen(true)
    bar:SetBackdrop(W.BACKDROP)
    bar:SetBackdropColor(0.05, 0.05, 0.07, 0.88)
    bar:SetBackdropBorderColor(0.72, 0.58, 0.32, 1)
    bar:SetMovable(true)
    bar:EnableMouse(true)
    bar:RegisterForDrag("LeftButton")
    -- Position gardée par l'add-on seul : le jeu ne l'enregistre pas en plus
    -- (sinon les deux positions se contredisent au rechargement : la barre saute).
    -- Position kept by the add-on only (otherwise the bar jumps on reload).
    if bar.SetDontSavePosition then pcall(bar.SetDontSavePosition, bar, true) end
    bar:SetScript("OnDragStart", function(self)
        if ns.db.locked or InCombatLockdown() then return end
        -- Un redimensionnement resté actif (souris relâchée hors du coin) est arrêté
        -- A resize left running (mouse released off the corner) is stopped
        if self.sizing then self.sizing = nil; self:StopMovingOrSizing(); B.SaveSize() end
        self:StartMoving()
    end)
    bar:SetScript("OnDragStop", function(self)
        self:StopMovingOrSizing()
        B.SavePosition()
    end)
    B.RestorePosition()

    -- Ligne du haut : spécialisation, situation, < >, réglages (positions : B.Layout)
    bar.specSel = W.Select(bar, 134, "", specOptions, function() return ns.db.spec end, function(v)
        if InCombatLockdown() then combatRefusal("Impossible en combat : la spécialisation change hors combat."); return end
        ns.db.spec = v
        B.Apply()
    end, "Automatique : selon tes talents.", "Spécialisation")
    bar.sitSel = W.Select(bar, 154, "", sitOptions, function() return B.page > 0 and B.page or nil end, function(v)
        if InCombatLockdown() then combatRefusal("En combat, change de situation avec « < » et « > » ou leurs touches."); return end
        bar:SetAttribute("page", v)
    end, "Hors combat : choisis la barre. En combat : « < » et « > » ou leurs touches.", "Situation")
    bar.prev = makeStep("ShadsunDivineFlowPrev", bar, "<", -1)
    bar.next = makeStep("ShadsunDivineFlowNext", bar, ">", 1)
    -- Bandeau du haut : poignée de déplacement, titre, Réglages et Fermer.
    -- Top strip: drag handle, title, Settings and Close.
    local strip = CreateFrame("Frame", nil, bar)
    strip:SetHeight(B.STRIP_H)
    strip:EnableMouse(true)
    strip:RegisterForDrag("LeftButton")
    strip:SetScript("OnDragStart", function() bar:GetScript("OnDragStart")(bar) end)
    strip:SetScript("OnDragStop", function() bar:GetScript("OnDragStop")(bar) end)
    strip:SetScript("OnEnter", function(self)
        W.ShowTip(self, "Déplacer", "Tire ce bandeau pour déplacer la barre (hors combat, barre déverrouillée).")
    end)
    strip:SetScript("OnLeave", function() GameTooltip:Hide() end)
    local line = strip:CreateTexture(nil, "ARTWORK")
    line:SetHeight(1)
    line:SetPoint("BOTTOMLEFT", 0, 0)
    line:SetPoint("BOTTOMRIGHT", 0, 0)
    line:SetColorTexture(W.GOLD[1], W.GOLD[2], W.GOLD[3], 0.25)
    strip.title = W.Text(bar, "GameFontNormalSmall", "Divine Flow", "LEFT")
    strip.title:SetWordWrap(false)
    bar.strip = strip
    local close = CreateFrame("Button", nil, bar, "UIPanelCloseButton")
    close:SetSize(20, 20)
    close:SetScript("OnClick", function()
        if not B.SetShown(false) then U.Print(TR("La barre changera à la fin du combat.")) end
        ns.Fire("SETTINGS_CHANGED")
        U.Print(TR("barre fermée : /sdf ou le bouton de la minicarte pour la rouvrir."))
    end)
    close:SetScript("OnEnter", function(self) W.ShowTip(self, "Fermer", "Masque la barre. Pour la rouvrir : /sdf ou le bouton de la minicarte.") end)
    close:SetScript("OnLeave", function() GameTooltip:Hide() end)
    bar.close = close
    -- Replacer : position et taille par défaut (hors combat)
    -- Reset: default position and size (out of combat)
    local reset = W.IconButton(bar, "Interface\\Buttons\\UI-RefreshButton", "Replacer",
        "Remet la barre à sa place et à sa taille par défaut (hors combat).", function()
            if not B.ResetPosition() then combatRefusal("Impossible en combat.") end
        end, B.STRIP_H)
    reset.icon:SetTexCoord(0, 1, 0, 1)
    bar.reset = reset
    -- Afficher / masquer par une touche, aussi en combat (gestionnaire sécurisé)
    -- Show / hide with a key, also in combat (secure handler)
    local tg = CreateFrame("Button", "ShadsunDivineFlowToggle", UIParent, "SecureHandlerClickTemplate")
    setRef(tg, "bar", bar)
    tg:SetAttribute("_onclick", [[
        local bar = self:GetFrameRef("bar")
        if bar:IsShown() then bar:Hide() else bar:Show() end
    ]])
    tg:HookScript("OnClick", function()
        ns.db.show = bar:IsShown() and true or false
        if not InCombatLockdown() then B.ApplyVisibility() else B.pending = true end
        ns.Fire("SETTINGS_CHANGED")
    end)
    B.toggleBtn = tg
    -- Réglages à gauche du titre ; icône du marteau, zoomée (sans le cercle doré)
    -- Settings left of the title; hammer icon, zoomed (without the gold ring)
    bar.config = W.IconButton(bar, ns.icon, "Réglages", "Ouvre la fenêtre de Shadsun Divine Flow.", function() ns.UI.Toggle() end, B.STRIP_H)
    bar.config.icon:SetTexCoord(0.2, 0.8, 0.2, 0.8)

    -- Boutons de la situation / situation buttons
    for i = 1, NS do
        local b = makeButton("ShadsunDivineFlowSlot" .. i, bar, SLOT, false)
        b:Hide()
        B.slots[i] = b
        setRef(bar, "slot" .. i, b)
    end
    bar:SetAttribute("nslots", NS)
    bar:SetAttribute("_onattributechanged", B.SNIPPET_PAGE)
    bar:HookScript("OnAttributeChanged", function(_, name, value)
        if name == "page" then
            local ok, err = pcall(B.OnPage, value)
            if not ok then ns.Diag.Error("page", err) end
        end
    end)

    -- Guidage : grande icône du sort conseillé et quatre lignes de texte
    -- Guidance: large icon of the suggested spell and four text lines
    local nowIcon = bar:CreateTexture(nil, "ARTWORK")
    nowIcon:SetTexCoord(0.08, 0.92, 0.08, 0.92)
    nowIcon:Hide()
    bar.nowIcon = nowIcon
    -- Touche du bouton conseillé sur la grande icône (la même que sur la barre)
    -- Key of the suggested button on the big icon (same as on the bar)
    -- En grand, au centre de l'icône (doré, cerné de noir) : on ne peut pas
    -- cliquer cette icône, sa touche doit donc se lire d'un coup d'œil.
    -- Large, centred on the icon (gold, black outline).
    local nowKey = bar:CreateFontString(nil, "OVERLAY", "GameFontNormalLarge")
    nowKey:SetPoint("CENTER", nowIcon, "CENTER", 0, 0)
    nowKey:SetJustifyH("CENTER")
    nowKey:SetTextColor(1, 0.85, 0.25)
    bar.nowKey = nowKey
    bar.nowText = W.Text(bar, "GameFontNormal", nil, "LEFT")
    bar.whyText = W.Text(bar, "GameFontHighlightSmall", nil, "LEFT")
    bar.nextText = W.Text(bar, "GameFontHighlightSmall", nil, "LEFT")
    bar.infoText = W.Text(bar, "GameFontHighlightSmall", nil, "LEFT")
    bar.lines = { bar.nowText, bar.whyText, bar.nextText, bar.infoText }
    for _, fs in ipairs(bar.lines) do fs:SetWordWrap(false) end

    -- Barre utilitaire / utility bar
    for i = 1, NU do
        local b = makeButton("ShadsunDivineFlowUtil" .. i, bar, USLOT, true)
        b:Hide()
        B.utils[i] = b
    end

    -- Taille de la barre : libre, par le coin en bas à droite. Les boutons
    -- « - », « + », « 100 % » ne sont plus sur la barre (place gagnée pour la
    -- barre utilitaire) ; ils restent dans la fenêtre des réglages.
    -- Bar size: free resize by the corner; no scale buttons on the bar.
    ns.db.scale = type(ns.db.scale) == "table" and ns.db.scale or {}
    local function applyScale()
        if InCombatLockdown() then return end
        ns.db.scale.bar = nil
        bar:SetScale(1)
    end
    bar.ApplyScale = applyScale
    applyScale()

    -- Bouton « À surveiller » : toujours le Sceau de piété en Vindicte (sort
    -- fixe, donc cliquable et autorisé en combat), à gauche de la ligne
    -- « À 3 échos ». Le bouton « Maintenant » ne peut pas l'être : son sort
    -- change en combat, ce que le jeu interdit.
    -- Watch button: always Seal of Righteousness in Retribution (fixed spell,
    -- so clickable in combat), left of the "At 3 echoes" line.
    local wb = makeButton("ShadsunDivineFlowWatch", bar, SLOT, true)
    wb:Hide()
    B.watchBtn = wb

    -- Redimensionnement libre par le coin inférieur droit (hors combat).
    -- Free resize from the bottom-right corner (out of combat).
    bar:SetResizable(true)
    if bar.SetResizeBounds then
        bar:SetResizeBounds(B.MIN_W, B.MIN_H, B.MAX_W, B.MAX_H)
    elseif bar.SetMinResize then
        bar:SetMinResize(B.MIN_W, B.MIN_H)
        bar:SetMaxResize(B.MAX_W, B.MAX_H)
    end
    local grip = CreateFrame("Button", nil, bar)
    grip:SetSize(16, 16)
    grip:SetPoint("BOTTOMRIGHT", -4, 4)
    grip:SetNormalTexture("Interface\\ChatFrame\\UI-ChatIM-SizeGrabber-Up")
    grip:SetHighlightTexture("Interface\\ChatFrame\\UI-ChatIM-SizeGrabber-Highlight")
    grip:SetPushedTexture("Interface\\ChatFrame\\UI-ChatIM-SizeGrabber-Down")
    grip:SetScript("OnMouseDown", function()
        if ns.db.locked or InCombatLockdown() then return end
        bar.sizing = true
        bar:StartSizing("BOTTOMRIGHT")
    end)
    grip:SetScript("OnMouseUp", function()
        if not bar.sizing then return end
        bar.sizing = nil
        bar:StopMovingOrSizing()
        B.SaveSize()
        B.SavePosition()
    end)
    -- Souris relâchée hors du coin : le redimensionnement s'arrête quand même
    -- Mouse released off the corner: resizing still stops
    grip:SetScript("OnHide", function()
        if bar.sizing then bar.sizing = nil; bar:StopMovingOrSizing(); B.SaveSize() end
    end)
    grip:SetScript("OnEnter", function(self)
        W.ShowTip(self, "Redimensionner", "Tire ce coin pour changer la taille de la barre (hors combat, barre déverrouillée).")
    end)
    grip:SetScript("OnLeave", function() GameTooltip:Hide() end)
    bar.grip = grip
    bar:SetScript("OnSizeChanged", function(self, w, h)
        if InCombatLockdown() then return end
        local ok, err = pcall(B.Layout, w, h)
        if not ok then ns.Diag.Error("layout", err) end
    end)
    local sz = ns.db.windows.barSize
    bar:SetSize(sz and sz.w or B.WIDTH, sz and sz.h or B.HEIGHT)
    B.Layout(bar:GetWidth(), bar:GetHeight())
    B.ApplyAlpha()

    -- Alerte au centre de l'écran (non sécurisée) / centre-screen alert
    local al = CreateFrame("Frame", nil, UIParent, "BackdropTemplate")
    al:SetSize(700, 40)
    al:SetFrameStrata("HIGH")
    al:SetClampedToScreen(true)
    al:SetMovable(true)
    al:EnableMouse(false)
    al:RegisterForDrag("LeftButton")
    al:SetScript("OnDragStart", function(self) if not InCombatLockdown() then self:StartMoving() end end)
    al:SetScript("OnDragStop", function(self)
        self:StopMovingOrSizing()
        local x, y = self:GetCenter()
        local cx, cy = UIParent:GetCenter()
        if x and cx then ns.db.windows.alert = { x = math.floor(x - cx + 0.5), y = math.floor(y - cy + 0.5) } end
        B.PlaceAlert()
    end)
    al.text = al:CreateFontString(nil, "OVERLAY", "GameFontNormalLarge")
    al.text:SetPoint("CENTER")
    al.text:SetTextColor(1, 0.82, 0.25)
    al:Hide()
    al:SetScript("OnUpdate", function(self, elapsed)
        self.left = (self.left or 0) - elapsed
        if self.left <= 0 then self:Hide() return end
        self:SetAlpha(math.min(1, self.left / 0.6))
    end)
    B.alert = al
    B.lastBig = {}
    B.PlaceAlert()

    -- Boucle de guidage (10 fois par seconde) / guidance loop
    local ticker = CreateFrame("Frame", nil, UIParent)
    ticker.acc = 0
    ticker:SetScript("OnUpdate", function(self, elapsed)
        self.acc = self.acc + elapsed
        if self.acc < 0.1 then return end
        self.acc = 0
        local ok, err = pcall(B.Update)
        if not ok then
            ns.Diag.Error("guidage", err)
            -- L'erreur s'affiche aussi sur la barre, pour une capture d'écran
            -- The error is also shown on the bar, for a screenshot
            if B.frame and B.frame.infoText then
                pcall(B.frame.infoText.SetText, B.frame.infoText, U.Color(U.colors.off, TR("Erreur interne : %s (/sdf diag)", tostring(err):sub(1, 160))))
            end
        end
    end)
    B.ticker = ticker
    return bar
end

-- -----------------------------------------------------------------------------
-- Mise en page selon la taille de la barre (redimensionnement libre).
-- Tout est recalculé : boutons, textes, barre utilitaire ; rien ne dépasse.
-- Layout from the bar size (free resize): nothing overflows.
-- -----------------------------------------------------------------------------
function B.Metrics(w, h)
    w = U.Clamp(math.floor(w + 0.5), B.MIN_W, B.MAX_W)
    h = U.Clamp(math.floor(h + 0.5), B.MIN_H, B.MAX_H)
    local m = { w = w, h = h }
    -- Marges et écarts qui se réduisent avec la barre / margins shrink with the bar
    m.pad = (w >= 300) and PAD or 4
    m.gap = (w >= 300) and GAP or 2
    m.slot = U.Clamp(math.floor((w - m.pad * 2 - (NS - 1) * m.gap) / NS), 10, 96)
    m.stripY = -3
    local y = m.stripY - B.STRIP_H - 3
    -- Ligne du haut : spécialisation + situation + < >, puis situation + < >,
    -- puis seulement < > quand la place manque ; masquée si la hauteur manque.
    -- Top row shrinks: spec + situation + arrows, situation + arrows, arrows only.
    local needRow = 22 + 4
    m.showRow = (h - m.pad - (-y) - m.slot) >= needRow
    local free = w - m.pad * 2 - (22 + 2 + 22) - 4
    m.showSpec = m.showRow and free >= 250
    m.showSit = m.showRow and free >= 110
    if m.showSpec then
        m.spec = math.floor((free - 4) * 0.46)
        m.sit = free - 4 - m.spec
    elseif m.showSit then
        m.spec, m.sit = 0, free
    else
        m.spec, m.sit = 0, 0
    end
    m.rowY = y
    if m.showRow then y = y - 22 - 6 end
    m.slotY = y
    y = y - m.slot - 6
    m.textY = y
    -- Barre utilitaire et boutons de taille en bas, si la place le permet
    -- Utility row and size buttons at the bottom, when there is room
    m.showScale = false
    local reserve = 0
    local uFit = math.floor((w - m.pad * 2 - reserve - (NU - 1) * UGAP) / NU)
    m.util = U.Clamp(math.min(math.floor(m.slot * 0.62), uFit), 10, 56)
    local bottom = h - m.pad
    m.showUtil = (bottom - m.util - 4) >= (-m.textY)
    m.utilY = -(bottom - m.util)
    local textBottom = m.showUtil and (bottom - m.util - 6) or bottom
    -- Textes proportionnels aux boutons (vu en 0.4.1 : texte coupé quand la
    -- barre rapetisse) / text scaled with the buttons
    m.fontNow = U.Clamp(math.floor(m.slot * 0.27 + 0.5), 8, 16)
    m.fontLine = U.Clamp(math.floor(m.slot * 0.23 + 0.5), 7, 14)
    m.lineH = m.fontLine + 4
    local nowH = m.fontNow + 4
    local avail = textBottom - (-m.textY)
    -- Lignes 1 et 3 à la taille de « Maintenant », 2 et 4 plus petites
    -- Lines 1 and 3 use the "Now" size, 2 and 4 smaller
    local heights = { nowH, m.lineH, nowH, m.lineH }
    m.lines, m.textH = 0, 0
    for i = 1, 4 do
        if m.textH + heights[i] <= avail then m.lines, m.textH = i, m.textH + heights[i] else break end
    end
    m.icon = (m.lines >= 2) and math.min(math.floor(m.slot * 0.75), nowH + m.lineH) or 0
    -- Ligne 3 (« À surveiller » ou « Ensuite ») à la taille de « Maintenant » ;
    -- bouton « À surveiller » à gauche des lignes 3 et 4
    -- Line 3 uses the "Now" size; watch button left of lines 3-4
    m.watch = (m.lines >= 3 and m.icon > 0) and math.min(m.icon, nowH + m.lineH) or 0
    return m
end

function B.Layout(w, h)
    local bar = B.frame
    if not bar or InCombatLockdown() then return end
    local m = B.Metrics(w, h)
    B.metrics = m
    -- Bandeau / strip
    bar.close:ClearAllPoints()
    bar.close:SetPoint("TOPRIGHT", -2, -2)
    bar.config:ClearAllPoints()
    bar.config:SetPoint("TOPLEFT", m.pad, m.stripY)
    bar.strip:ClearAllPoints()
    bar.strip:SetPoint("TOPLEFT", bar.config, "TOPRIGHT", 4, 0)
    bar.reset:ClearAllPoints()
    bar.reset:SetPoint("RIGHT", bar.close, "LEFT", -2, 0)
    bar.strip:SetPoint("RIGHT", bar.reset, "LEFT", -4, 0)
    bar.strip.title:SetWidth(math.max(1, m.w - m.pad * 2 - B.STRIP_H * 2 - 34))
    bar.strip.title:ClearAllPoints()
    bar.strip.title:SetPoint("LEFT", bar.config, "RIGHT", 6, 0)
    bar.strip.title:SetShown(m.w >= 170)
    -- Ligne du haut / top row
    bar.specSel:SetShown(m.showSpec)
    bar.sitSel:SetShown(m.showSit)
    bar.prev:SetShown(m.showRow)
    bar.next:SetShown(m.showRow)
    if m.showSpec then
        bar.specSel:SetWidth(m.spec)
        bar.specSel:ClearAllPoints()
        bar.specSel:SetPoint("TOPLEFT", m.pad, m.rowY)
    end
    if m.showSit then
        bar.sitSel:SetWidth(m.sit)
        bar.sitSel:ClearAllPoints()
        if m.showSpec then bar.sitSel:SetPoint("LEFT", bar.specSel, "RIGHT", 4, 0)
        else bar.sitSel:SetPoint("TOPLEFT", m.pad, m.rowY) end
    end
    bar.prev:ClearAllPoints()
    if m.showSit then bar.prev:SetPoint("LEFT", bar.sitSel, "RIGHT", 4, 0)
    else bar.prev:SetPoint("TOPLEFT", m.pad, m.rowY) end
    bar.next:ClearAllPoints()
    bar.next:SetPoint("LEFT", bar.prev, "RIGHT", 2, 0)
    -- Boutons de la situation / situation buttons
    for i, b in ipairs(B.slots) do
        b:SetSize(m.slot, m.slot)
        b:ClearAllPoints()
        b:SetPoint("TOPLEFT", m.pad + (i - 1) * (m.slot + m.gap), m.slotY)
        local g = m.slot * 0.22
        b.glow:ClearAllPoints()
        b.glow:SetPoint("TOPLEFT", -g, g)
        b.glow:SetPoint("BOTTOMRIGHT", g, -g)
        b.keyText:SetShown(m.slot >= 22)
        B.SetTimerFont(b, m.slot)
    end
    -- Textes / text
    local tx = m.pad + (m.icon > 0 and (m.icon + 8) or 0)
    bar.nowIcon:SetSize(math.max(1, m.icon), math.max(1, m.icon))
    bar.nowIcon:ClearAllPoints()
    bar.nowIcon:SetPoint("TOPLEFT", m.pad, m.textY)
    local font = STANDARD_TEXT_FONT or "Fonts\\FRIZQT__.TTF"
    local yOff = 0
    for i, fs in ipairs(bar.lines) do
        local px = (i == 1 or i == 3) and m.fontNow or m.fontLine
        if fs.sdfFont ~= px then
            fs.sdfFont = px
            pcall(fs.SetFont, fs, font, px, "")
        end
        fs:SetWidth(math.max(1, m.w - tx - m.pad))
        fs:ClearAllPoints()
        fs:SetPoint("TOPLEFT", tx, m.textY - yOff)
        fs:SetShown(i <= m.lines)
        if i == 3 then m.line3Y = m.textY - yOff end
        yOff = yOff + ((i == 1 or i == 3) and (m.fontNow + 4) or m.lineH)
    end
    -- Bouton « À surveiller » sous la grande icône / watch button under the big icon
    local wb = B.watchBtn
    if wb then
        wb:ClearAllPoints()
        wb:SetSize(math.max(1, m.watch), math.max(1, m.watch))
        wb:SetPoint("TOPLEFT", m.pad + math.floor((m.icon - m.watch) / 2), (m.line3Y or m.textY) + 2)
        wb:SetShown(m.watch > 0 and wb.spellKey ~= nil)
        wb.keyText:SetShown(m.watch >= 22)
        B.SetTimerFont(wb, m.watch)
    end
    pcall(bar.nowKey.SetFont, bar.nowKey, font, U.Clamp(math.floor(m.icon * 0.5 + 0.5), 9, 28), "THICKOUTLINE")
    -- Barre utilitaire / utility row
    for i, b in ipairs(B.utils) do
        b:SetSize(m.util, m.util)
        b:ClearAllPoints()
        b:SetPoint("TOPLEFT", m.pad + (i - 1) * (m.util + UGAP), m.utilY)
        b:SetShown(m.showUtil and ns.db.utility and b.spellKey ~= nil)
        b.keyText:SetShown(m.util >= 22)
        B.SetTimerFont(b, m.util)
    end
end

-- Police du gros chiffre proportionnelle au bouton, contour épais
-- Big-number font scaled to the button, thick outline
function B.SetTimerFont(b, size)
    local px = U.Clamp(math.floor(size * 0.42 + 0.5), 9, 32)
    if b.timerFont == px then return end
    b.timerFont = px
    pcall(b.cdText.SetFont, b.cdText, STANDARD_TEXT_FONT or "Fonts\\FRIZQT__.TTF", px, "THICKOUTLINE")
end

function B.SaveSize()
    local bar = B.frame
    if not bar then return end
    ns.db.windows.barSize = { w = math.floor(bar:GetWidth() + 0.5), h = math.floor(bar:GetHeight() + 0.5) }
end

-- Transparence : fond de la barre et barre entière (réglages Apparence).
-- Transparency: bar background and whole bar (Appearance settings).
function B.ApplyAlpha()
    local bar = B.frame
    if not bar then return end
    local bg = U.Clamp(ns.db.bgAlpha, 0, 100) / 100
    bar:SetBackdropColor(0.05, 0.05, 0.07, bg)
    bar:SetBackdropBorderColor(0.72, 0.58, 0.32, math.max(bg, 0.25))
    bar:SetAlpha(U.Clamp(ns.db.barAlpha, 20, 100) / 100)
end

function B.ResetSize()
    if InCombatLockdown() or not B.frame then return false end
    ns.db.windows.barSize = nil
    B.frame:SetSize(B.WIDTH, B.HEIGHT)
    B.Layout(B.WIDTH, B.HEIGHT)
    return true
end

-- Position mémorisée par le coin haut-gauche (stable quand la taille change)
-- Position saved by the top-left corner (stable when the size changes)
function B.SavePosition()
    local bar = B.frame
    if not bar then return end
    local l, t = bar:GetLeft(), bar:GetTop()
    if not (l and t) then return end
    local sc = (bar:GetEffectiveScale() or 1) / (UIParent:GetEffectiveScale() or 1)
    local x, y = l * sc, t * sc - (UIParent:GetHeight() or 0)
    ns.db.windows.bar = { point = "TOPLEFT", relPoint = "TOPLEFT", x = math.floor(x + 0.5), y = math.floor(y + 0.5) }
    bar:ClearAllPoints()
    bar:SetPoint("TOPLEFT", UIParent, "TOPLEFT", ns.db.windows.bar.x / sc, ns.db.windows.bar.y / sc)
end

function B.RestorePosition()
    local bar = B.frame
    if not bar or InCombatLockdown() then return end
    bar:ClearAllPoints()
    local p = ns.db.windows.bar
    if p and p.point then
        bar:SetPoint(p.point, UIParent, p.relPoint or p.point, p.x or 0, p.y or 0)
    else
        bar:SetPoint("CENTER", UIParent, "CENTER", 0, -170)
    end
end

function B.ResetPosition()
    if InCombatLockdown() then return false end
    ns.db.windows.bar = nil
    ns.db.scale.bar = nil
    B.RestorePosition()
    if ns.Hud then ns.Hud.Reset() end
    ns.db.windows.alert = nil
    B.PlaceAlert()
    if B.frame then B.frame.ApplyScale() end
    B.ResetSize()
    return true
end

-- -----------------------------------------------------------------------------
-- Contenu des boutons (hors combat) / button contents (out of combat)
-- -----------------------------------------------------------------------------
function B.ApplyClicks()
    if InCombatLockdown() then B.pending = true; return end
    local down = GetCVarBool and GetCVarBool("ActionButtonUseKeyDown")
    local mode = down and "AnyDown" or "AnyUp"
    B.clickMode = mode
    for _, b in ipairs(B.slots) do b:RegisterForClicks(mode) end
    for _, b in ipairs(B.utils) do b:RegisterForClicks(mode) end
    if B.watchBtn then B.watchBtn:RegisterForClicks(mode) end
    if B.toggleBtn then B.toggleBtn:RegisterForClicks(mode) end
    if B.frame then
        B.frame.prev:RegisterForClicks(mode)
        B.frame.next:RegisterForClicks(mode)
    end
end

function B.Apply()
    local bar = B.frame
    if not bar then return false end
    if InCombatLockdown() then B.pending = true; return false end
    B.pending = nil
    ns.Diag.Count("applies")
    S.Scan()
    local spec = E.Spec()
    B.spec = spec
    for page, s in ipairs(SIT.LIST) do
        -- Même liste que le moteur (E.SlotsOf) : ce qui est conseillé est sur la barre
        -- Same list as the engine: what is suggested is on the bar
        local list = E.SlotsOf(s)
        B.pages[page] = list
        for i = 1, NS do
            local k = list[i]
            bar:SetAttribute("p" .. page .. "s" .. i, k and S.Name(k) or nil)
            bar:SetAttribute("m" .. page .. "s" .. i, k and S.MacroFor(k, s) or nil)
        end
    end
    bar:SetAttribute("first", SIT.first[spec])
    bar:SetAttribute("last", SIT.last[spec])
    -- Utilitaire / utility
    local ulist = {}
    for _, k in ipairs(SIT.UTILITY[spec] or {}) do if S.Known(k) then ulist[#ulist + 1] = k end end
    B.ulist = ulist
    for i, b in ipairs(B.utils) do
        local k = ulist[i]
        b.spellKey = k
        if k and ns.db.utility then
            if S.HELPFUL[k] then
                b:SetAttribute("type", "macro")
                b:SetAttribute("macrotext", S.MacroFor(k))
            else
                b:SetAttribute("type", "spell")
                b:SetAttribute("macrotext", nil)
            end
            b:SetAttribute("spell", S.Name(k))
            b.icon:SetTexture(S.Icon(k))
            b:Show()
        else
            b:SetAttribute("type", nil)
            b:SetAttribute("spell", nil)
            b:Hide()
        end
    end
    -- Bouton « À surveiller » : Sceau de piété en Vindicte (talent Courroux descellé)
    local wb = B.watchBtn
    if spec == "ret" and S.Known("righteousness") and S.Known("command") then
        wb.spellKey = "righteousness"
        wb:SetAttribute("type", "spell")
        wb:SetAttribute("spell", S.Name("righteousness"))
        wb.icon:SetTexture(S.Icon("righteousness"))
    else
        wb.spellKey = nil
        wb:SetAttribute("type", nil)
        wb:SetAttribute("spell", nil)
    end
    B.ApplyClicks()
    B.Layout(bar:GetWidth(), bar:GetHeight())
    local page = U.Clamp(ns.db.page[spec], SIT.first[spec], SIT.last[spec])
    bar:SetAttribute("page", 0)
    bar:SetAttribute("page", page)
    B.RefreshKeys()
    B.ApplyVisibility()
    ns.Fire("SPELLS_CHANGED")
    return true
end

-- Appelée après chaque changement de page (aussi en combat, depuis le
-- gestionnaire sécurisé) : met à jour les icônes, non protégées.
-- Called after each page change (also in combat): updates icons only.
function B.OnPage(value)
    local page = tonumber(value) or 0
    if page < 1 then return end
    B.page = page
    local s = SIT.Get(page)
    if s and ns.db then ns.db.page[s.spec] = page end
    local list = B.pages[page] or {}
    for i, b in ipairs(B.slots) do
        local k = list[i]
        b.spellKey = k
        b.cdStart, b.cdDur = nil, nil
        if k then b.icon:SetTexture(S.Icon(k)) end
        b.glow:Hide()
        setBorder(b, BORDER_IDLE)
    end
    if B.frame then B.frame.sitSel:Refresh(); B.frame.specSel:Refresh() end
    ns.Fire("PAGE_CHANGED", page)
end

-- Touche affichée sur un bouton : la tienne (personnalisée) ou celle de ton
-- bouton de barre du jeu qui contient le même sort (mode « barres du jeu »).
-- Key shown on a button: custom, or the one of your game-bar button holding
-- the same spell ("game bars" mode).
-- Sorts qui doivent viser le joueur (Urgence : Imposition des mains, Éclair
-- lumineux ; Épuration) : la macro Divine Flow le garantit, pas un bouton de
-- barre du jeu (il vise la cible amie sélectionnée). Leur touche reste celle
-- de Divine Flow (0.5.0-rc.3). / Self-only spells keep the Divine Flow key.
function B.SelfOnly(key, isUtil)
    if key == "cleanse" then return true end
    local sit = SIT.Get(B.page)
    return (not isUtil) and sit and sit.selfCast and sit.selfCast[key] and true or false
end

function B.KeyLabel(b)
    if ns.db.keyMode == "game" and b.spellKey and ns.GameBars and not B.SelfOnly(b.spellKey, b.isUtil) then
        return ns.GameBars.KeyOf(b.spellKey) or ""
    end
    return U.ShortKey(keyFor(b))
end

function B.RefreshKeys()
    for _, b in ipairs(B.slots) do b.keyText:SetText(B.KeyLabel(b)) end
    for _, b in ipairs(B.utils) do b.keyText:SetText(B.KeyLabel(b)) end
end

function B.SetShown(v)
    ns.db.show = v and true or false
    if not B.frame then return true end
    return B.ApplyVisibility()
end

-- Affichage : masquée, toujours, ou seulement en combat. Le jeu applique
-- lui-même la condition (pilote d'état), donc la barre apparaît aussi au
-- début d'un combat, là où un add-on ne peut plus l'afficher.
-- Visibility: hidden, always, or combat only, applied by the game itself
-- (state driver), so the bar also appears when a fight starts.
function B.VisibilityCondition()
    if not ns.db.show then return "hide" end
    if ns.db.visMode == "combat" then return "[combat] show; hide" end
    return "show"
end

function B.ApplyVisibility()
    local bar = B.frame
    if not bar then return true end
    if InCombatLockdown() then B.pending = true; return false end
    local cond = B.VisibilityCondition()
    B.visCond = cond
    if RegisterStateDriver then
        if UnregisterStateDriver then pcall(UnregisterStateDriver, bar, "visibility") end
        local ok = pcall(RegisterStateDriver, bar, "visibility", cond)
        if ok then return true end
    end
    bar:SetShown(cond == "show")
    return true
end

-- -----------------------------------------------------------------------------
-- Guidage / guidance
-- -----------------------------------------------------------------------------
-- Position de l'alerte du centre (déplaçable, réglages ouverts)
-- Centre alert position (movable while the settings are open)
function B.PlaceAlert()
    local al = B.alert
    if not al then return end
    local p = ns.db.windows.alert
    al:ClearAllPoints()
    al:SetPoint("CENTER", UIParent, "CENTER", p and p.x or 0, p and p.y or 170)
end

-- Réglages ouverts : l'alerte se montre avec un texte d'exemple et se tire.
-- Settings open: the alert shows a sample text and can be dragged.
function B.EditAlert(on)
    local al = B.alert
    if not al then return end
    if on and ns.db.bigAlerts then
        al.editing = true
        al:EnableMouse(true)
        al:SetBackdrop(W.PANEL_BACKDROP)
        al:SetBackdropColor(0, 0, 0, 0.5)
        al:SetBackdropBorderColor(W.GOLD[1], W.GOLD[2], W.GOLD[3], 0.8)
        al.text:SetText(TR("Alerte au centre de l'écran (tire pour déplacer)"))
        al.left = 1e9
        al:SetAlpha(1)
        al:Show()
    elseif al.editing then
        al.editing = nil
        al:EnableMouse(false)
        al:SetBackdrop(nil)
        al.left = 0
        al:Hide()
    end
end

-- Une alerte déjà montrée il y a moins de 6 s laisse la place à la suivante :
-- une alerte qui se répète ne bloque jamais les autres (0.5.0-rc.2).
-- An alert shown less than 6 s ago yields to the next one.
function B.CanShowBig(key)
    local t = B.lastBig and B.lastBig[key]
    return not t or (GetTime() - t) >= 6
end

function B.ShowBig(msg, key)
    if B.alert and B.alert.editing then return end
    if not ns.db.bigAlerts then return end
    local now = GetTime()
    key = key or msg
    if B.lastBig[key] and now - B.lastBig[key] < 6 then return end
    B.lastBig[key] = now
    B.alert.text:SetText(msg)      -- déjà traduit, avec icônes / already translated, with icons
    B.alert.left = 2.2
    B.alert:SetAlpha(1)
    B.alert:Show()
    if ns.db.sound and PlaySound then
        pcall(PlaySound, (SOUNDKIT and SOUNDKIT.RAID_WARNING) or 8959)
    end
    B.bigShown = (B.bigShown or 0) + 1
end

local function updateCooldown(b, key)
    -- Recharge lue, ou suivie quand le jeu la cache en combat
    -- Cooldown read, or tracked when hidden in combat
    local start, dur = S.CooldownInfo(key)
    if start ~= b.cdStart or dur ~= b.cdDur then
        b.cdStart, b.cdDur = start, dur
        -- SetCooldown(0, 0) efface la recharge sur tous les clients (Clear() n'existe pas partout)
        -- SetCooldown(0, 0) clears on every client (Clear() is not always available)
        if start and start > 0 and dur and dur > 1.6 then b.cd:SetCooldown(start, dur) else b.cd:SetCooldown(0, 0) end
    end
end

-- Texte d'une durée : « 1h », « 13 » (minutes), « 45 » (secondes), « 4.2 »
-- Duration text: "1h", "13" (minutes), "45" (seconds), "4.2"
function B.FormatTime(sec, precise)
    if not sec or sec <= 0 then return "" end
    if sec >= 3600 then return math.floor(sec / 3600 + 0.5) .. "h" end
    if sec >= 60 then return tostring(math.floor(sec / 60 + 0.5)) end
    if precise and sec < 10 then return string.format("%.1f", sec) end
    return tostring(math.floor(sec + 0.5))
end

-- Effet actif du sort sur toi (sceau, bénédiction, aura, bouclier…) : aura trouvée.
-- Active effect of the spell on you: the matching aura, if any.
local TIMED = { command = 1, righteousness = 1, crusader = 1, wisdom = 1, light = 1, justiceSeal = 1, fury = 1,
    holyShield = 1, rf = 1, might = 1, bWisdom = 1, kings = 1, retAura = 1, devotion = 1,
    concentration = 1, bubble = 1, divProt = 1, bulwark = 1 }
local function activeAura(key, buffs)
    if not TIMED[key] or not buffs then return nil end
    local ok, a = S.HasSpellAura(buffs, key, S.CATALOG[key] and S.CATALOG[key].blessing)
    return ok and a or nil
end

local function updateTimers(b, key, st)
    local width = b:GetWidth() or 0
    local show = ns.db.timers and width >= 18
    local rem = S.Remaining(key, st.now)
    local a = activeAura(key, st.buffs)
    local left = a and a.expires and a.expires > 0 and (a.expires - st.now) or 0
    -- Gros chiffre : recharge en priorité, sinon durée restante de l'effet
    -- Big number: cooldown first, otherwise remaining effect duration
    local txt = ""
    if show and rem > 0 and rem < math.huge then
        txt = B.FormatTime(rem, true)
        b.cdText:SetTextColor(1, 1, 1)
    elseif show and left > 0 then
        txt = B.FormatTime(left)
        b.cdText:SetTextColor(1, 0.95, 0.8)
    end
    b.cdText:SetText(txt)
    -- Jauge sous le bouton : durée de l'effet actif / gauge under the button
    if show and a then
        local frac = (left > 0 and a.duration and a.duration > 0) and math.min(1, left / a.duration) or 1
        b.track:Show()
        b.gauge:SetWidth(math.max(1, width * frac))
        b.gauge:Show()
    else
        b.track:Hide()
        b.gauge:Hide()
    end
end
B.UpdateTimers = updateTimers

-- Texte d'une alerte, avec icônes de sorts et touche du bouton surveillé
-- Alert text, with spell icons and the watched button's key
-- Raison affichée, avec ce qui reste à vérifier / reason with what to check
function B.WhyText(now)
    local txt = TR(now[3])
    if now.step then txt = TR(now.step) .. " " .. tostring(now.stepPos or "") .. " · " .. txt end
    if now.unknowns and #now.unknowns > 0 then
        local parts = {}
        for _, u in ipairs(now.unknowns) do parts[#parts + 1] = TR(u) end
        txt = txt .. " · " .. TR("à vérifier : %s", table.concat(parts, ", "))
    end
    return txt
end

function B.AlertText(a)
    if not a.icons then return TR(a[1]) end
    local parts = {}
    for i, key in ipairs(a.icons) do
        local txt = "|T" .. tostring(S.Icon(key)) .. ":14:14|t"
        if i == #a.icons then txt = txt .. " " .. S.Name(key) end
        parts[#parts + 1] = txt
    end
    local msg = TR(a[1], unpack(parts))
    local keyLabel
    for _, b in ipairs(B.slots or {}) do
        if b.spellKey == a.watch and b.keyText then keyLabel = b.keyText:GetText() end
    end
    if keyLabel and keyLabel ~= "" then msg = msg .. " (" .. keyLabel .. ")" end
    return msg
end

-- Échos sur le bouton Piété / echoes on the Righteousness button
local function updateEcho(b, key, st)
    if not b.echoText then return end
    if key ~= "righteousness" or B.spec ~= "ret" then
        b.echoText:SetText(""); b.echoBar:Hide(); return
    end
    if st.echoKnown then
        b.echoText:SetText(st.echo > 0 and tostring(st.echo) or "")
        b.echoBar:Hide()
        return
    end
    -- Nombre caché : affiché tel quel par le jeu, sans être lu
    -- Hidden count: displayed by the game as is, never read
    local T = ns.Tracker
    local inst, a = T.FindEcho()
    if not inst then b.echoText:SetText(""); b.echoBar:Hide(); return end
    local okTxt, str = false, nil
    if C_UnitAuras and C_UnitAuras.GetAuraApplicationDisplayCount then
        okTxt, str = pcall(C_UnitAuras.GetAuraApplicationDisplayCount, "player", inst, 1, T.ECHO_MAX)
    end
    if not (okTxt and str ~= nil and pcall(b.echoText.SetText, b.echoText, str)) then
        pcall(b.echoText.SetText, b.echoText, a.applications)
    end
    if pcall(b.echoBar.SetValue, b.echoBar, a.applications) then b.echoBar:Show() else b.echoBar:Hide() end
end
B.UpdateEcho = updateEcho

local function tint(b, key, hostile)
    local usable, noMana = S.RawUsable(S.Name(key))
    local range = hostile and S.RawInRange(S.Name(key), "target")
    if noMana then b.icon:SetVertexColor(0.4, 0.45, 1)
    elseif range == false then b.icon:SetVertexColor(1, 0.35, 0.35)
    elseif not usable then b.icon:SetVertexColor(0.45, 0.45, 0.45)
    else b.icon:SetVertexColor(1, 1, 1) end
end

-- Couleurs des barres du jeu / game-bar colours
-- Bleu (« Ensuite ») seulement pour une suite entièrement vérifiable : une
-- suite « à vérifier » reste écrite mais n'allume aucune touche (0.5.0).
-- Blue only for a fully checkable next step.
function B.NextLit(nxt)
    return nxt ~= nil and ns.db.showNext and #(nxt.unknowns or {}) == 0
end

-- Couleur d'une recommandation : vert = vérifiée, orange = à vérifier
-- Recommendation colour: green = verified, orange = to check
function B.NowColor(now)
    if now and now.confidence == "conditional" then return ORANGE end
    return GREEN
end

local function paintGameBars(now, nxt, watch, need, pulse, st)
    if not ns.GameBars then return end
    local colors = {}
    -- Cible amie : aucune couleur sur les sorts personnels des barres du jeu
    local function allowed(k) return not (st and st.friendlyTarget and B.SelfOnly(k)) end
    for k in pairs(need or {}) do if allowed(k) then colors[k] = { RED[1], RED[2], RED[3], pulse, 1 } end end
    if watch and watch.watch then colors[watch.watch] = { ORANGE[1], ORANGE[2], ORANGE[3], pulse, 2 } end
    if B.NextLit(nxt) and allowed(nxt[1]) then colors[nxt[1]] = { BLUE[1], BLUE[2], BLUE[3], 1, 3 } end
    if now and allowed(now[1]) then local c = B.NowColor(now); colors[now[1]] = { c[1], c[2], c[3], pulse, 4 } end
    local okG, errG = pcall(ns.GameBars.Paint, colors)
    if not okG then ns.Diag.Error("barres du jeu", errG) end
    if ns.Essential then
        local okC, errC = pcall(ns.Essential.Paint, colors)
        if not okC then ns.Diag.Error("gestionnaire de recharges", errC) end
    end
end

function B.Update()
    local bar = B.frame
    if not bar or B.page < 1 then return end
    -- Barre masquée : le guidage tourne quand même pour les couleurs des
    -- barres du jeu (si l'option est active) / hidden bar: guidance still
    -- runs for the game-bar colours
    local visible = bar:IsShown()
    -- L'enregistreur actif continue d'observer les décisions, barre masquée
    -- An active recorder keeps observing decisions with the bar hidden
    local recording = ns.Recorder and ns.Recorder.On()
    if not visible and not ns.db.gameBars and not ns.db.essential and not ns.db.hud and not recording then
        if ns.GameBars then pcall(ns.GameBars.Paint, nil) end
        if ns.Essential then pcall(ns.Essential.Paint, nil) end
        if ns.Hud then pcall(ns.Hud.Update, nil) end
        return
    end
    local st = E.Snapshot()
    local sit = SIT.Get(B.page)
    local now, nxt, alerts = E.Evaluate(sit, st)
    B.last = { now = now, next = nxt, alerts = alerts, st = st }
    -- Enregistreur de combat : changements seulement / combat recorder: changes only
    if ns.Recorder and ns.Recorder.On() then
        local okR, errR = pcall(ns.Recorder.Observe, sit, st, now, nxt, alerts)
        if not okR then ns.Diag.Error("enregistreur", errR) end
    end
    local pulse = 0.55 + 0.45 * math.abs(math.sin(st.now * 4))
    -- Mode « barres du jeu » : touches relues (le sort d'un bouton change avec
    -- la situation) / game-bar mode: keys refreshed every tick
    if ns.db.keyMode == "game" then B.RefreshKeys() end
    if not visible then
        local watchH
        for _, a in ipairs(alerts) do if a.watch then watchH = a; break end end
        paintGameBars(now, nxt, watchH, E.UtilityNeeds(B.spec, st), pulse, st)
        for _, a in ipairs(alerts) do
            if a.big and B.CanShowBig(a.key or a[1]) then B.ShowBig(B.AlertText(a), a.key or a[1]); break end
        end
        if ns.Hud then
            local okH, errH = pcall(ns.Hud.Update, st, now, watchH, nxt, sit)
            if not okH then ns.Diag.Error("guidage au centre", errH) end
        end
        return
    end
    -- Étape « à surveiller » : bouton concerné encadré en orange
    -- Watch step: the related button gets an orange outline
    local watch
    for _, a in ipairs(alerts) do if a.watch then watch = a; break end end
    B.watch = watch
    for _, b in ipairs(B.slots) do
        local k = b.spellKey
        if k and b:IsShown() then
            local okCd, errCd = pcall(updateCooldown, b, k)
            if not okCd then ns.Diag.Error("recharge " .. k, errCd) end
            pcall(tint, b, k, st.t.hostile)
            pcall(updateTimers, b, k, st)
            local okE, errE = pcall(updateEcho, b, k, st)
            if not okE then ns.Diag.Error("échos", errE) end
            if now and now[1] == k then
                local c = B.NowColor(now)
                b.glow:SetVertexColor(c[1], c[2], c[3])
                b.glow:SetAlpha(pulse)
                b.glow:Show()
                setBorder(b, c)
            elseif B.NextLit(nxt) and nxt[1] == k then
                b.glow:Hide()
                setBorder(b, BLUE)
            elseif watch and watch.watch == k then
                b.glow:Hide()
                setBorder(b, ORANGE, pulse)
            else
                b.glow:Hide()
                setBorder(b, BORDER_IDLE)
            end
        end
    end
    -- Grande icône du sort conseillé / large icon of the suggested spell
    if now and B.metrics and B.metrics.icon > 0 then
        bar.nowIcon:SetTexture(S.Icon(now[1]))
        bar.nowIcon:Show()
        local keyLabel = ""
        for _, b in ipairs(B.slots) do
            if b.spellKey == now[1] and b:IsShown() then keyLabel = b.keyText:GetText() or "" end
        end
        bar.nowKey:SetText(keyLabel)
        bar.nowKey:Show()
    else
        bar.nowIcon:Hide()
        bar.nowKey:Hide()
    end
    -- Textes / text
    bar.whyText:SetText(now and U.Color("ffc8c8c8", B.WhyText(now)) or "")
    if now then
        local hex = (now.confidence == "conditional") and "ffff9933" or U.colors.on
        bar.nowText:SetText(TR("Maintenant : %s", U.Color(hex, S.Name(now[1]))))
    elseif sit and sit.idle and st.t then
        local idle = sit.idle
        if type(idle) == "function" then local okI, v = pcall(idle, st); idle = okI and v or nil end
        bar.nowText:SetText(U.Color(U.colors.dim, TR(idle or "")))
    elseif not st.t.hostile then
        bar.nowText:SetText(U.Color(U.colors.dim, TR("Pas de cible ennemie")))
    else
        bar.nowText:SetText(U.Color(U.colors.dim, TR("Attaque automatique : attends la prochaine recharge")))
    end
    -- Ligne 3 : l'étape à surveiller (orange, taille de « Maintenant ») si elle
    -- existe, sinon « Ensuite » ; ligne 4 : « Ensuite » ou le premier message.
    -- Line 3: the watch step (orange, "Now" size) if any, else "Next";
    -- line 4: "Next" or the first message.
    local nextLine = (nxt and ns.db.showNext) and TR("Ensuite : %s", U.Color("ff8cb8ff", S.Name(nxt[1]))) or ""
    local info
    for _, a in ipairs(alerts) do if not a.watch then info = a; break end end
    local infoLine = info and U.Color("ffffa040", B.AlertText(info)) or ""
    if watch then
        bar.nextText:SetText(U.Color("ffff9933", B.AlertText(watch)))
        bar.infoText:SetText(nextLine ~= "" and nextLine or infoLine)
    else
        bar.nextText:SetText(nextLine)
        bar.infoText:SetText(infoLine)
    end
    -- Bouton « À surveiller » : vif et encadré en orange quand c'est le moment
    -- de regarder les échos, estompé sinon / bright when relevant, dimmed otherwise
    local wb = B.watchBtn
    if wb and wb.spellKey and wb:IsShown() then
        pcall(updateCooldown, wb, wb.spellKey)
        pcall(tint, wb, wb.spellKey, st.t.hostile)
        -- Touche du bouton Piété de la barre / key of the bar's Righteousness button
        local lbl = ""
        for _, sb in ipairs(B.slots) do
            if sb.spellKey == wb.spellKey and sb:IsShown() then lbl = sb.keyText:GetText() or "" end
        end
        wb.keyText:SetText(lbl)
        if watch and watch.watch == wb.spellKey then
            wb:SetAlpha(1)
            setBorder(wb, ORANGE, pulse)
        else
            wb:SetAlpha(0.35)
            setBorder(wb, BORDER_IDLE)
        end
    end
    -- Une seule alerte au centre à la fois : la plus importante (la 1re)
    -- Only one centre alert at a time: the most important (first)
    for _, a in ipairs(alerts) do
        if a.big and B.CanShowBig(a.key or a[1]) then B.ShowBig(B.AlertText(a), a.key or a[1]); break end
    end
    -- Utilitaire / utility
    local need = E.UtilityNeeds(B.spec, st)
    B.utilNeed = need
    for _, b in ipairs(B.utils) do
        local k = b.spellKey
        if k and b:IsShown() then
            pcall(updateCooldown, b, k)
            pcall(updateTimers, b, k, st)
            b.missing = need[k] and true or false
            if b.missing then setBorder(b, RED, pulse) else setBorder(b, BORDER_IDLE) end
        end
    end
    -- Mêmes couleurs sur les barres d'action du jeu / same colours on the game bars
    paintGameBars(now, nxt, watch, need, pulse, st)
    if ns.Hud then
        local okH, errH = pcall(ns.Hud.Update, st, now, watch, nxt, sit)
        if not okH then ns.Diag.Error("guidage au centre", errH) end
    end
end

-- -----------------------------------------------------------------------------
-- Événements / events
-- -----------------------------------------------------------------------------
local function later()
    if B.scheduled then return end
    B.scheduled = true
    C_Timer.After(0.5, function()
        B.scheduled = nil
        local ok, err = pcall(B.Apply)
        if not ok then ns.Diag.Error("apply", err) end
    end)
end

ns.OnLogin(function()
    local _, class = UnitClass("player")
    B.isPaladin = (class == "PALADIN")
    if not B.isPaladin then
        ns.Diag.Log("Personnage non paladin : barre désactivée.")
        return
    end
    B.Build()
    B.Apply()
    for _, ev in ipairs({ "SPELLS_CHANGED", "LEARNED_SPELL_IN_TAB", "CHARACTER_POINTS_CHANGED", "PLAYER_TALENT_UPDATE", "ACTIVE_TALENT_GROUP_CHANGED" }) do
        ns.RegisterEvent(ev, later)
    end
    ns.RegisterEvent("PLAYER_REGEN_ENABLED", function()
        if B.pending then B.Apply() end
    end)
    ns.RegisterEvent("UPDATE_BINDINGS", function() B.RefreshKeys(); ns.Fire("BINDING_CHANGED") end)
    ns.RegisterEvent("CVAR_UPDATE", function(_, name)
        if name == "ActionButtonUseKeyDown" or name == "ACTION_BUTTON_USE_KEY_DOWN" then B.ApplyClicks() end
    end)
end)
