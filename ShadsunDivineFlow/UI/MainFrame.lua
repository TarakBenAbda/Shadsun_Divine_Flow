-- =============================================================================
-- Shadsun Divine Flow — UI/MainFrame.lua
-- Auteur : Tarak Ben Abda – décembre 2026
-- FR : Fenêtre de réglages (même style que les autres add-ons Shadsun) :
--      onglets Général, Raccourcis (touches de combat du jeu et de la barre),
--      Macros, Situations, Apprendre et Diagnostic ; boutons de taille ; entrée dans Échap > Options > AddOns.
-- EN : Settings window: General, Keys, Macros, Situations, Learn, Diagnostic tabs.
-- =============================================================================
local _, ns = ...
local TR = ns.T
local U = ns.U
local W = ns.W
local K = ns.Keys
local S = ns.Spells
local SIT = ns.Situations
local UI = {}
ns.UI = UI

local WIDTH, HEIGHT = 660, 566
UI.WIDTH, UI.HEIGHT = WIDTH, HEIGHT
local frame
local pages = {}
local refreshers = {}
local function onRefresh(fn) refreshers[#refreshers + 1] = fn end

local function setStatus(msg, color)
    if frame then frame.status:SetText(msg and U.Color(color or U.colors.dim, msg) or "") end
end
UI.SetStatus = setStatus

-- -----------------------------------------------------------------------------
-- Capture d'une touche (modèle Photo Mode) / key capture
-- -----------------------------------------------------------------------------
local MODIFIERS = { LSHIFT = 1, RSHIFT = 1, LCTRL = 1, RCTRL = 1, LALT = 1, RALT = 1, UNKNOWN = 1 }
local MOUSE = { MiddleButton = "BUTTON3", Button4 = "BUTTON4", Button5 = "BUTTON5" }

local function comboOf(key)
    local prefix = ""
    if IsAltKeyDown() then prefix = prefix .. "ALT-" end
    if IsControlKeyDown() then prefix = prefix .. "CTRL-" end
    if IsShiftKeyDown() then prefix = prefix .. "SHIFT-" end
    return prefix .. key
end

local function stopCapture()
    if not frame or not frame.capturing then return end
    frame.capturing = nil
    frame.catcher:EnableKeyboard(false)
    frame.catcher:Hide()
    UI.Refresh()
end

local function finishCapture(combo)
    local id = frame.capturing
    stopCapture()
    local ok, replaced, err = K.SetKey(id, combo)
    local key = (GetBindingText and GetBindingText(combo, "KEY_")) or combo
    if ok then
        if replaced then
            setStatus(TR("Touche %s attribuée. Elle était utilisée par : %s.", key, replaced), U.colors.gold)
        else
            setStatus(TR("Touche %s attribuée.", key), U.colors.on)
        end
    else
        setStatus(TR("Touche non attribuée : %s", err or TR("raison inconnue.")), U.colors.off)
    end
    UI.Refresh()
end

local function startCapture(id)
    if InCombatLockdown() then setStatus(TR("Impossible de changer la touche en combat."), U.colors.off) return end
    frame.capturing = id
    frame.catcher:Show()
    frame.catcher:EnableKeyboard(true)
    if frame.catcher.SetPropagateKeyboardInput then frame.catcher:SetPropagateKeyboardInput(false) end
    setStatus(TR("Appuyez sur la touche voulue (avec Maj, Ctrl ou Alt si vous voulez). Échap : annuler."), U.colors.gold)
    UI.Refresh()
end

-- Ligne de raccourci alignée sur le bord droit de sa colonne : rien ne dépasse.
-- Key row right-aligned to its column edge: nothing overflows.
UI.keyRows = {}
UI.KEY_LABEL_W, UI.KEY_TEXT_W, UI.KEY_CHANGE_W, UI.KEY_CLEAR_W = 100, 62, 64, 60
local function keyRow(parent, id, x, right, y)
    local label = W.Text(parent, "GameFontHighlight", nil, "LEFT", UI.KEY_LABEL_W)
    label:SetPoint("TOPLEFT", x, y - 4)
    label:SetWordWrap(false)
    local key = W.Text(parent, "GameFontNormal", nil, "LEFT", UI.KEY_TEXT_W)
    key:SetPoint("TOPLEFT", x + UI.KEY_LABEL_W + 4, y - 4)
    key:SetWordWrap(false)
    local clear = W.Button(parent, "Retirer", UI.KEY_CLEAR_W, 22, function()
        if K.ClearKey(id) then setStatus(TR("Raccourci retiré.")) else setStatus(TR("Impossible en combat."), U.colors.off) end
        UI.Refresh()
    end, "Supprime ce raccourci.")
    clear:SetPoint("TOPRIGHT", parent, "TOPLEFT", right, y)
    local change = W.Button(parent, "Changer", UI.KEY_CHANGE_W, 22, function()
        if frame.capturing == id then stopCapture(); setStatus(nil) else stopCapture(); startCapture(id) end
    end, "Cliquez, puis appuyez sur la touche à utiliser.")
    change:SetPoint("RIGHT", clear, "LEFT", -4, 0)
    local row = { id = id, label = label, key = key, change = change, clear = clear, x = x, right = right }
    function row:Refresh()
        label:SetText(K.Short(id))
        -- Mode « barres du jeu » : boutons 1-8 et utilitaires suivent tes barres
        -- Game-bar mode: buttons 1-8 and utility follow your bars
        local follows = ns.db.keyMode == "game" and (id:find("^SLOT") or id:find("^UTIL"))
        key:SetText(follows and U.Color(U.colors.dim, TR("ta barre du jeu")) or K.KeyText(id))
        change:SetEnabled(not follows)
        clear:SetEnabled(not follows)
        change:SetText(frame.capturing == id and TR("Annuler") or TR("Changer"))
    end
    onRefresh(function() row:Refresh() end)
    UI.keyRows[#UI.keyRows + 1] = row
    return row
end

-- -----------------------------------------------------------------------------
-- Onglet Général / General tab
-- -----------------------------------------------------------------------------
UI.SPEC_OPTIONS = { { "auto", "Automatique (talents)" }, { "ret", "Vindicte" }, { "prot", "Protection" } }
UI.OPENER_OPTIONS = { { "elite", "Croisé / Sagesse sur élites et boss" }, { "always", "Sur toutes les cibles" }, { "never", "Jamais" } }
UI.CONSEC_OPTIONS = { { 0, "Toujours" }, { 20, "20 % de mana" }, { 30, "30 % de mana" }, { 40, "40 % de mana" }, { 50, "50 % de mana" } }
UI.EMERG_OPTIONS = { { 25, "25 % de vie" }, { 30, "30 % de vie" }, { 35, "35 % de vie" }, { 40, "40 % de vie" }, { 50, "50 % de vie" } }
UI.KEYMODE_OPTIONS = { { "custom", "Personnalisées" }, { "game", "Les mêmes que mes barres du jeu" } }
UI.VIS_OPTIONS = { { "always", "Toujours" }, { "combat", "Seulement en combat" } }
UI.LANG_OPTIONS = { { "auto", "Automatique" }, { "fr", "Français" }, { "en", "English" } }

local function check(page, label, key, x, y, tip, after)
    local c = W.Check(page, label, function() return ns.db[key] end, function(v)
        ns.db[key] = v
        if after then after(v) end
    end, tip)
    c:SetPoint("TOPLEFT", x, y)
    onRefresh(function() c:Refresh() end)
    return c
end

local function buildGeneral(page)
    local inner = WIDTH - 32
    local col2 = 16 + math.floor(inner / 2) + 8
    local half = math.floor(inner / 2) - 8
    local s1 = W.Section(page, "Barre", inner)
    s1:SetPoint("TOPLEFT", 16, -76)
    check(page, "Afficher la barre", "show", 16, -94, "Masque ou affiche toute la barre (hors combat).", function(v)
        if not ns.Bar.SetShown(v) then setStatus(TR("La barre changera à la fin du combat."), U.colors.gold) end
    end)
    check(page, "Verrouiller la position", "locked", 16, -120, "Empêche de déplacer la barre en la tirant.")
    check(page, "Barre utilitaire", "utility", 16, -146, "Bénédictions, auras, Épuration, Bénédiction de protection, Imposition des mains.", function()
        if not ns.Bar.Apply() then setStatus(TR("La barre changera à la fin du combat."), U.colors.gold) end
    end)
    check(page, "Afficher « Ensuite »", "showNext", 16, -172, "Montre aussi le sort suivant (bordure bleue).")
    check(page, "Alertes au centre de l'écran", "bigAlerts", col2, -94, "3 échos, Fureur vertueuse absente, vie basse, cible sur un allié.")
    check(page, "Son des alertes", "sound", col2, -120, "Son d'avertissement avec les alertes au centre de l'écran.")
    local mm = W.Check(page, "Bouton de la minicarte", function() return not ns.db.minimap.hide end, function(v)
        ns.db.minimap.hide = not v
        ns.Minimap.Apply()
    end, "Clic gauche : réglages · clic droit : afficher / masquer la barre.")
    mm:SetPoint("TOPLEFT", col2, -146)
    onRefresh(function() mm:Refresh() end)
    check(page, "Minuteurs sur les boutons", "timers", 16, -198, "Recharge restante au centre, durée restante du sceau, de la bénédiction ou de l'aura en bas, avec une jauge dorée.")
    local reset = W.Button(page, "Replacer la barre", 160, 22, function()
        if ns.Bar.ResetPosition() then setStatus(TR("Barre replacée en bas au centre, taille d'origine.")) else setStatus(TR("Impossible en combat."), U.colors.off) end
    end, "Remet la barre à sa place et à sa taille d'origine.")
    reset:SetPoint("TOPLEFT", col2 + 2, -224)
    check(page, "Couleurs aussi sur mes barres du jeu", "gameBars", col2, -172,
        "Vert, bleu, orange et rouge aussi sur tes propres barres d'action, là où tu as placé les mêmes sorts. Fonctionne aussi quand la barre Divine Flow est masquée.", function()
            if ns.GameBars then ns.GameBars.Refresh() end
        end)
    check(page, "Guidage au centre de l'écran", "hud", col2, -198,
        "Encadré avec le sort à lancer, au milieu de l'écran, en combat ou avec une cible ennemie. Son contenu se choisit dans l'onglet « Guidage ». Pour le déplacer : garde cette fenêtre ouverte et tire l'encadré.", function() UI.Refresh() end)
    local vis = W.Select(page, half, "Affichage : ", UI.VIS_OPTIONS, function() return ns.db.visMode end, function(v)
        ns.db.visMode = v
        if not ns.Bar.ApplyVisibility() then setStatus(TR("La barre changera à la fin du combat."), U.colors.gold) end
    end, "Toujours : la barre reste affichée. Seulement en combat : elle apparaît au début d'un combat et disparaît après. La touche « Afficher / masquer » (onglet Raccourcis) l'ouvre ou la ferme à tout moment.")
    vis:SetPoint("TOPLEFT", 16, -224)
    onRefresh(function() vis:Refresh() end)

    local s2 = W.Section(page, "Guidage", inner)
    s2:SetPoint("TOPLEFT", 16, -262)
    local spec = W.Select(page, half, "Spécialisation : ", UI.SPEC_OPTIONS, function() return ns.db.spec end, function(v)
        ns.db.spec = v
        if not ns.Bar.Apply() then setStatus(TR("La barre changera à la fin du combat."), U.colors.gold) end
    end, "Automatique : la spécialisation où tu as le plus de points de talent (Protection ou Vindicte).")
    spec:SetPoint("TOPLEFT", 16, -282)
    local opener = W.Select(page, half, "Ouverture : ", UI.OPENER_OPTIONS, function() return ns.db.opener end, function(v)
        ns.db.opener = v
    end, "Premier Jugement sous Sceau du Croisé (Vindicte) ou de sagesse (Protection) pour poser le debuff, puis sceau principal.")
    opener:SetPoint("TOPLEFT", col2, -282)
    local consec = W.Select(page, half, "Consécration : ", UI.CONSEC_OPTIONS, function() return ns.db.consecMana end, function(v)
        ns.db.consecMana = v
    end, "En dessous de ce mana, la Consécration n'est plus conseillée : c'est elle qu'on coupe en premier.")
    consec:SetPoint("TOPLEFT", 16, -312)
    local emerg = W.Select(page, half, "Urgence sous : ", UI.EMERG_OPTIONS, function() return ns.db.emergencyHP end, function(v)
        ns.db.emergencyHP = v
    end, "Seuil de vie des alertes et de la barre Urgence (Protection).")
    emerg:SetPoint("TOPLEFT", col2, -312)
    onRefresh(function() spec:Refresh(); opener:Refresh(); consec:Refresh(); emerg:Refresh() end)

    local s4 = W.Section(page, "Apparence", inner)
    s4:SetPoint("TOPLEFT", 16, -350)
    local bgA = W.Slider(page, half, "Fond de la barre : ", 0, 100, 5, function() return ns.db.bgAlpha end, function(v)
        ns.db.bgAlpha = v
        ns.Bar.ApplyAlpha()
    end, "0 % : fond invisible, seuls les boutons restent.")
    bgA:SetPoint("TOPLEFT", 16, -370)
    UI.bgSlider = bgA
    local barA = W.Slider(page, half, "Barre entière : ", 20, 100, 5, function() return ns.db.barAlpha end, function(v)
        ns.db.barAlpha = v
        ns.Bar.ApplyAlpha()
    end, "Transparence de toute la barre, boutons compris.")
    barA:SetPoint("TOPLEFT", col2, -370)
    UI.barSlider = barA
    onRefresh(function() bgA:Refresh(); barA:Refresh() end)

    local s3 = W.Section(page, "Langue", inner)
    s3:SetPoint("TOPLEFT", 16, -418)
    local lang = W.Select(page, half, "Langue : ", UI.LANG_OPTIONS, function() return ns.db.lang end, function(v)
        ns.db.lang = v
        setStatus(TR("Cliquez sur « Appliquer (recharger) » pour changer la langue."), U.colors.gold)
    end, "Automatique : français sur un client français, anglais sinon.")
    lang:SetPoint("TOPLEFT", 16, -438)
    local apply = W.Button(page, "Appliquer (recharger)", 180, 22, function() ReloadUI() end, "Recharge l'interface pour appliquer la langue.")
    apply:SetPoint("TOPLEFT", col2 + 2, -438)
    onRefresh(function() lang:Refresh() end)

    local help = W.Text(page, "GameFontHighlightSmall",
        "La barre s'ajoute à tes barres d'action sans les remplacer. Le bouton vert est le sort conseillé, le bleu le suivant. Hors combat, la liste choisit la situation ; en combat, utilise « < » et « > » (ou leurs touches). Tire le coin en bas à droite pour redimensionner la barre. L'add-on conseille, c'est toi qui lances les sorts.",
        "LEFT", inner)
    help:SetPoint("TOPLEFT", 16, -478)
    help:SetWordWrap(true)
end

-- -----------------------------------------------------------------------------
-- Onglet Raccourcis / Keys tab
-- -----------------------------------------------------------------------------
-- Touches de la barre Divine Flow / Divine Flow bar keys
local function buildBarKeys(page)
    local inner = WIDTH - 32
    local colW = math.floor((inner - 16) / 2)
    local x1, x2 = 16, 16 + colW + 16
    -- Touches : personnalisées, ou celles de tes barres du jeu
    -- Keys: custom, or those of your game bars
    local mode = W.Select(page, inner, "Touches des boutons : ", UI.KEYMODE_OPTIONS, function() return ns.db.keyMode end, function(v)
        ns.db.keyMode = v
        ns.Bar.RefreshKeys()
        UI.Refresh()
    end, "Personnalisées : les touches choisies ci-dessous. Les mêmes que mes barres du jeu : chaque bouton affiche la touche de ton bouton de barre qui contient le même sort ; appuie sur ta touche habituelle, ta barre lance le sort (les couleurs t'indiquent lequel).")
    mode:SetPoint("TOPLEFT", 16, -76)
    onRefresh(function() mode:Refresh() end)
    local s1 = W.Section(page, "Barre principale", colW)
    s1:SetPoint("TOPLEFT", x1, -108)
    local s2 = W.Section(page, "Barre utilitaire", colW)
    s2:SetPoint("TOPLEFT", x2, -108)
    local y1, y2 = -128, -128
    for _, k in ipairs(K.LIST) do
        if k.group == "main" then keyRow(page, k.id, x1, x1 + colW, y1); y1 = y1 - 26
        else keyRow(page, k.id, x2, x2 + colW, y2); y2 = y2 - 26 end
    end
    local help = W.Text(page, "GameFontHighlightSmall",
        "Les touches cliquent les boutons de la barre : elles marchent aussi en combat. Le sort d'un bouton change avec la situation affichée. Les mêmes raccourcis se trouvent dans Échap > Raccourcis > AddOns.",
        "LEFT", inner)
    help:SetPoint("TOPLEFT", 16, math.min(y1, y2) - 14)
    help:SetWordWrap(true)
end

-- Touches de combat du jeu : une ligne par action (rôle, touche, Changer, Retirer)
-- Game combat keys: one row per action
UI.combatRows = {}
local function buildCombatKeys(page)
    local inner = WIDTH - 32
    local s1 = W.Section(page, "Touches de combat du jeu", inner)
    s1:SetPoint("TOPLEFT", 16, -76)
    local y = -98
    for _, k in ipairs(K.COMBAT) do
        local id = k.id
        local label = W.Text(page, "GameFontHighlight", k.label, "LEFT", 220)
        label:SetPoint("TOPLEFT", 16, y - 2)
        label:SetWordWrap(false)
        local desc = W.Text(page, "GameFontDisableSmall", k.desc, "LEFT", inner)
        desc:SetPoint("TOPLEFT", 16, y - 23)
        desc:SetWordWrap(false)
        local key = W.Text(page, "GameFontNormal", nil, "LEFT", 226)
        key:SetPoint("TOPLEFT", 240, y - 2)
        key:SetWordWrap(false)
        local clear = W.Button(page, "Retirer", 70, 20, function()
            if K.ClearKey(id) then setStatus(TR("Raccourci retiré.")) else setStatus(TR("Impossible en combat."), U.colors.off) end
            UI.Refresh()
        end)
        clear:SetPoint("TOPRIGHT", page, "TOPRIGHT", -16, y)
        local change = W.Button(page, "Changer", 80, 20, function()
            if frame.capturing == id then stopCapture(); setStatus(nil) else stopCapture(); startCapture(id) end
        end)
        change:SetPoint("RIGHT", clear, "LEFT", -4, 0)
        local row = { id = id, label = label, key = key, change = change, clear = clear }
        function row:Refresh()
            local exists = K.Exists(id)
            local none = #K.Keys(id) == 0
            if not exists then key:SetText(U.Color(U.colors.dim, TR("absente de ce client")))
            elseif not none then key:SetText(K.KeyText(id))
            elseif K.UsedBy(k.suggest) then key:SetText(U.Color(U.colors.off, TR("aucune touche")))
            else
                local sug = (GetBindingText and GetBindingText(k.suggest, "KEY_")) or k.suggest
                key:SetText(U.Color(U.colors.off, TR("aucune touche")) .. U.Color(U.colors.dim, " · " .. TR("libre : %s", sug)))
            end
            change:SetEnabled(exists)
            clear:SetEnabled(exists and not none)
            change:SetText(frame.capturing == id and TR("Annuler") or TR("Changer"))
        end
        onRefresh(function() row:Refresh() end)
        UI.combatRows[#UI.combatRows + 1] = row
        y = y - 44
    end
    local apply = W.Button(page, "Mettre les touches conseillées", 230, 22, function()
        local done, taken = K.ApplySuggested()
        if not done then setStatus(TR("Impossible en combat."), U.colors.off) return end
        if #done == 0 and #taken == 0 then setStatus(TR("Toutes ces actions ont déjà une touche."), U.colors.on)
        elseif #taken == 0 then setStatus(TR("%d touche(s) ajoutée(s).", #done), U.colors.on)
        else
            local names = {}
            for i, id in ipairs(taken) do names[i] = K.Label(id) end
            setStatus(TR("%d touche(s) ajoutée(s). À choisir toi-même : %s.", #done, table.concat(names, ", ")), U.colors.gold)
        end
        UI.Refresh()
    end, "Remplit seulement les actions sans touche, et seulement avec une touche libre. Rien n'est remplacé.")
    apply:SetPoint("TOPLEFT", 16, y - 2)
    UI.combatApply = apply
    local help = W.Text(page, "GameFontHighlightSmall",
        "Ce sont les touches du jeu lui-même : elles marchent en combat, mais se changent hors combat. Pour viser le plus faible : barres de vie affichées, souris sur la plus courte, puis « Cibler sous la souris ».",
        "LEFT", inner - 246)
    help:SetPoint("TOPLEFT", 262, y)
    help:SetWordWrap(true)
end

-- Onglet Raccourcis : deux vues / Keys tab: two views
local function buildKeys(page)
    local views, current = {}, "combat"
    for _, id in ipairs({ "combat", "bar" }) do
        local v = CreateFrame("Frame", nil, page)
        v:SetPoint("TOPLEFT", 0, -30)
        v:SetSize(WIDTH, HEIGHT - 60)
        views[id] = v
    end
    function UI.KeysView(id)
        current = id
        for k, v in pairs(views) do v:SetShown(k == id) end
        if UI.keysTabs then UI.keysTabs:Refresh() end
    end
    UI.keysTabs = W.Segmented(page, { { "combat", "Ciblage et combat" }, { "bar", "Barre Divine Flow" } },
        function() return current end, function(id) stopCapture(); UI.KeysView(id) end, 200, 22)
    UI.keysTabs:SetPoint("TOPLEFT", 16, -74)
    buildCombatKeys(views.combat)
    buildBarKeys(views.bar)
    UI.KeysView("combat")
end

-- -----------------------------------------------------------------------------
-- Onglet Situations (aide-mémoire) / Situations tab
-- -----------------------------------------------------------------------------
local function sitOptions()
    local o = {}
    for _, s in ipairs(SIT.LIST) do o[#o + 1] = { s.page, TR(SIT.SPEC_LABEL[s.spec]) .. " · " .. TR(s.label) } end
    return o
end

-- Guide : identifiant de sort pour l'info-bulle du jeu (rang appris, sinon
-- identifiant du catalogue) / spell ID for the game tooltip
local function spellIdOf(key)
    local name = S.Name(key)
    local best
    for id, n in pairs(S.bookIds or {}) do
        if n == name and (not best or id > best) then best = id end
    end
    local e = S.CATALOG[key]
    return best or (e and e.id)
end
UI.SpellId = spellIdOf

-- Réserve de widgets du guide (réutilisés à chaque mise en page)
-- Guide widget pools (reused on each layout)
local pool = { text = {}, icon = {}, head = {} }
local used = { text = 0, icon = 0, head = 0 }
UI.guidePool, UI.guideUsed = pool, used

local function takeText(parent)
    used.text = used.text + 1
    local fs = pool.text[used.text]
    if not fs then
        fs = parent:CreateFontString(nil, "ARTWORK", "GameFontHighlight")
        fs:SetJustifyH("LEFT")
        fs:SetJustifyV("TOP")
        fs:SetWordWrap(true)
        fs:SetSpacing(2)
        pool.text[used.text] = fs
    end
    fs:ClearAllPoints()
    fs:Show()
    return fs
end

local function takeIcon(parent)
    used.icon = used.icon + 1
    local b = pool.icon[used.icon]
    if not b then
        b = CreateFrame("Button", nil, parent, "BackdropTemplate")
        b:SetSize(26, 26)
        b:SetBackdrop(W.PANEL_BACKDROP)
        b:SetBackdropColor(0, 0, 0, 0.7)
        b:SetBackdropBorderColor(W.BORDER[1], W.BORDER[2], W.BORDER[3], 1)
        local t = b:CreateTexture(nil, "ARTWORK")
        t:SetPoint("TOPLEFT", 2, -2)
        t:SetPoint("BOTTOMRIGHT", -2, 2)
        t:SetTexCoord(0.08, 0.92, 0.08, 0.92)
        b.tex = t
        -- Info-bulle du jeu (texte exact du sort, langue du client)
        -- Game tooltip (exact spell text, client language)
        b:SetScript("OnEnter", function(self)
            GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
            local ok = self.spellId and pcall(GameTooltip.SetSpellByID, GameTooltip, self.spellId)
            if not ok then
                GameTooltip:SetText(S.Name(self.key), 1, 0.82, 0)
            end
            if not S.Known(self.key) then GameTooltip:AddLine(TR(ns.Guide.NOT_KNOWN), 1, 0.5, 0.3, true) end
            if ns.Learn.chapterOf[self.key] then GameTooltip:AddLine(TR("Clic : ouvrir sa fiche (onglet Apprendre)"), 0.6, 1, 0.6, true) end
            GameTooltip:Show()
        end)
        b:SetScript("OnLeave", function() GameTooltip:Hide() end)
        b:SetScript("OnClick", function(self) ns.LearnTab.OpenSpell(self.key) end)
        pool.icon[used.icon] = b
    end
    b:ClearAllPoints()
    b:Show()
    return b
end

local function takeHead(parent)
    used.head = used.head + 1
    local h = pool.head[used.head]
    if not h then
        h = W.FlatButton(parent, 100, 22, "GameFontNormal")
        -- Flèche dessinée (la police du jeu n'a pas « ▼ ▶ » : carrés, vu en 0.4.0)
        -- Drawn arrow (the game font lacks "▼ ▶": squares, seen in 0.4.0)
        local arrow = h:CreateTexture(nil, "ARTWORK")
        arrow:SetSize(12, 12)
        arrow:SetPoint("LEFT", 8, 0)
        arrow:SetVertexColor(W.GOLD[1], W.GOLD[2], W.GOLD[3])
        h.arrow = arrow
        h.label:SetPoint("LEFT", 26, 0)
        h:SetScript("OnClick", function(self)
            UI.guideOpen[self.sid] = not UI.guideOpen[self.sid]
            UI.LayoutGuide()
        end)
        pool.head[used.head] = h
    end
    h:ClearAllPoints()
    h:Show()
    return h
end

-- Sections ouvertes par défaut / sections open by default
UI.guideOpen = { when = true, idea = true, talents = true, steps = true, switch = true, watch = true, alternatives = true, limits = true, mistakes = true, without = true }

-- Contenu affiché pour une situation : sections communes + sections propres
-- Content shown for a situation: own sections, then common ones
function UI.GuideBlocks(s)
    local G = ns.Guide
    local d = G.SIT[s.id] or {}
    local blocks = {}
    for _, sec in ipairs(G.SECTIONS) do
        local id, title = sec[1], sec[2]
        if id == "steps" and d.steps then
            local items = {}
            for _, st in ipairs(d.steps) do items[#items + 1] = { "spell", st[1], st[2] } end
            blocks[#blocks + 1] = { id = s.id .. ":" .. id, open = id, title = title, items = items }
        elseif d[id] then
            blocks[#blocks + 1] = { id = s.id .. ":" .. id, open = id, title = title, items = { { "p", d[id] } } }
        end
    end
    -- Sections communes, sous un titre, selon la spécialisation de la situation
    -- Common sections, under a heading, filtered by the situation's spec
    blocks[#blocks + 1] = { divider = G.COMMON_TITLE }
    for _, c in ipairs(G.COMMON) do
        if not c.spec or c.spec == s.spec then
            blocks[#blocks + 1] = { id = c.id, open = c.id, title = c.title, items = c.items }
        end
    end
    return blocks
end

-- Mise en page du guide dans la zone qui défile / guide layout in the scroll area
function UI.LayoutGuide()
    local gw = UI.guide
    if not gw then return end
    local s = SIT.Get(UI.sitShown) or SIT.LIST[1]
    local content, width = gw.content, gw.width
    used.text, used.icon, used.head = 0, 0, 0
    local y = 0
    -- Boutons de la barre : icônes avec info-bulle / bar buttons: icons with tooltip
    local lbl = takeText(content)
    lbl:SetFontObject("GameFontNormal")
    lbl:SetWidth(width)
    lbl:SetText(TR("Boutons de la barre (survole une icône pour lire le sort)"))
    lbl:SetPoint("TOPLEFT", 0, -y)
    y = y + 20
    for i, k in ipairs(s.slots) do
        local ic = takeIcon(content)
        ic.key, ic.spellId = k, spellIdOf(k)
        ic.tex:SetTexture(S.Icon(k))
        ic.tex:SetDesaturated(not S.Known(k))
        ic:SetPoint("TOPLEFT", (i - 1) * 32, -y)
    end
    y = y + 36
    local desc = takeText(content)
    desc:SetFontObject("GameFontHighlight")
    desc:SetWidth(width)
    desc:SetText(TR(s.desc))
    desc:SetPoint("TOPLEFT", 0, -y)
    y = y + (desc:GetStringHeight() or 14) + 12
    for _, blk in ipairs(UI.GuideBlocks(s)) do
      if blk.divider then
        -- Titre doré des sections communes / gold heading of the common sections
        y = y + 8
        local fs = takeText(content)
        fs:SetFontObject("GameFontNormalLarge")
        fs:SetWidth(width)
        fs:SetText(U.Color("ffffd100", TR(blk.divider)))
        fs:SetPoint("TOPLEFT", 0, -y)
        y = y + (fs:GetStringHeight() or 16) + 8
      else
        local open = UI.guideOpen[blk.open]
        local h = takeHead(content)
        h.sid, h.open = blk.open, open and true or false
        h:SetWidth(width)
        W.SetArrow(h.arrow, open and "down" or "right")
        h:SetText(TR(blk.title))
        h:SetPoint("TOPLEFT", 0, -y)
        y = y + 28
        if open then
            for _, it in ipairs(blk.items) do
                if it[1] == "p" then
                    local fs = takeText(content)
                    fs:SetFontObject("GameFontHighlight")
                    fs:SetWidth(width - 8)
                    fs:SetText(TR(it[2]))
                    fs:SetPoint("TOPLEFT", 8, -y)
                    y = y + (fs:GetStringHeight() or 14) + 10
                else
                    local key = it[2]
                    local ic = takeIcon(content)
                    ic.key, ic.spellId = key, spellIdOf(key)
                    ic.tex:SetTexture(S.Icon(key))
                    ic.tex:SetDesaturated(not S.Known(key))
                    ic:SetPoint("TOPLEFT", 8, -y)
                    local fs = takeText(content)
                    fs:SetFontObject("GameFontHighlight")
                    fs:SetWidth(width - 48)
                    local name = S.Known(key) and U.Color("ffffd100", S.Name(key))
                        or (U.Color(U.colors.dim, S.Name(key)) .. "  " .. U.Color("ffff8050", TR(ns.Guide.NOT_KNOWN)))
                    fs:SetText(name .. "\n" .. TR(it[3]))
                    fs:SetPoint("TOPLEFT", 42, -y)
                    y = y + math.max(28, (fs:GetStringHeight() or 14)) + 10
                end
            end
            y = y + 4
        end
      end
    end
    for i = used.text + 1, #pool.text do pool.text[i]:Hide() end
    for i = used.icon + 1, #pool.icon do pool.icon[i]:Hide() end
    for i = used.head + 1, #pool.head do pool.head[i]:Hide() end
    content:SetHeight(math.max(y, 10))
    gw.total = y
    local maxV = math.max(0, y - gw.scroll:GetHeight())
    if gw.scroll:GetVerticalScroll() > maxV then gw.scroll:SetVerticalScroll(maxV) end
    gw.maxV = maxV
end

local function buildSituations(page)
    local inner = WIDTH - 32
    UI.sitShown = UI.sitShown or 1
    local sel = W.Select(page, 320, "Situation : ", sitOptions, function() return UI.sitShown end, function(v)
        UI.sitShown = v
        if UI.guide then UI.guide.scroll:SetVerticalScroll(0) end
        UI.Refresh()
    end, "Choisis une situation pour lire son guide.")
    sel:SetPoint("TOPLEFT", 16, -76)
    local show = W.Button(page, "Afficher sur la barre", 170, 22, function()
        local s = SIT.Get(UI.sitShown)
        local bar = ns.Bar.frame
        if not bar then setStatus(TR("Barre réservée au paladin."), U.colors.off) return end
        if InCombatLockdown() then setStatus(TR("Impossible en combat."), U.colors.off) return end
        if s.spec ~= ns.Bar.spec then
            ns.db.spec = s.spec
            ns.Bar.Apply()
        end
        bar:SetAttribute("page", s.page)
        setStatus(TR("Situation affichée sur la barre."), U.colors.on)
        UI.Refresh()
    end, "Passe la barre sur cette situation (hors combat).")
    show:SetPoint("TOPRIGHT", page, "TOPRIGHT", -16, -76)
    -- Zone du guide qui défile à la molette / guide area scrolled with the wheel
    local holder = W.Panel(page, inner, HEIGHT - 150)
    holder:SetPoint("TOPLEFT", 16, -106)
    local scroll = CreateFrame("ScrollFrame", nil, holder)
    scroll:SetPoint("TOPLEFT", 10, -8)
    scroll:SetPoint("BOTTOMRIGHT", -16, 8)
    local content = CreateFrame("Frame", nil, scroll)
    content:SetSize(inner - 36, 10)
    scroll:SetScrollChild(content)
    scroll:EnableMouseWheel(true)
    -- Repère de défilement à droite / scroll marker on the right
    local track = holder:CreateTexture(nil, "ARTWORK")
    track:SetWidth(4)
    track:SetPoint("TOPRIGHT", -6, -8)
    track:SetPoint("BOTTOMRIGHT", -6, 8)
    track:SetColorTexture(0, 0, 0, 0.5)
    local thumb = holder:CreateTexture(nil, "OVERLAY")
    thumb:SetWidth(4)
    thumb:SetColorTexture(W.GOLD[1], W.GOLD[2], W.GOLD[3], 0.8)
    local function updateThumb()
        local gw = UI.guide
        local viewH = HEIGHT - 166
        local total = math.max(gw.total or viewH, viewH)
        local h = math.max(20, viewH * viewH / total)
        local frac = (gw.maxV and gw.maxV > 0) and (scroll:GetVerticalScroll() / gw.maxV) or 0
        thumb:SetHeight(h)
        thumb:ClearAllPoints()
        thumb:SetPoint("TOPRIGHT", holder, "TOPRIGHT", -6, -8 - frac * (viewH - h))
        thumb:SetShown((gw.maxV or 0) > 0)
    end
    scroll:SetScript("OnMouseWheel", function(self, delta)
        local maxV = UI.guide.maxV or 0
        self:SetVerticalScroll(math.min(math.max(self:GetVerticalScroll() - delta * 48, 0), maxV))
        updateThumb()
    end)
    local hint = W.Text(page, "GameFontDisableSmall", "Molette : faire défiler · clic sur un titre : ouvrir ou fermer · clic sur une icône : fiche du sort", "LEFT", inner)
    hint:SetPoint("TOPLEFT", holder, "BOTTOMLEFT", 2, -4)
    UI.guide = { scroll = scroll, content = content, width = inner - 40, holder = holder, updateThumb = updateThumb }
    UI.sitWidgets = { sel = sel, show = show, guide = UI.guide }
    onRefresh(function()
        sel:Refresh()
        UI.LayoutGuide()
        updateThumb()
    end)
end

-- -----------------------------------------------------------------------------
-- Onglet Diagnostic / Diagnostic tab
-- -----------------------------------------------------------------------------
local function diagText()
    if UI.diagMode == "record" and ns.Recorder then return ns.Recorder.Export() end
    return ns.Diag.Report()
end
UI.DiagText = diagText

local function buildDiag(page)
    local inner = WIDTH - 32
    local intro = W.Text(page, "GameFontHighlightSmall",
        "Rapport à copier (Ctrl+A puis Ctrl+C) si quelque chose ne marche pas : il montre les sorts reconnus dans ton grimoire et le contenu des boutons.",
        "LEFT", inner - 250)
    intro:SetPoint("TOPLEFT", 16, -80)
    intro:SetWordWrap(true)
    local box = W.CopyBox(page, inner, HEIGHT - 200)
    box:SetPoint("TOPLEFT", 16, -146)
    local selectAll = W.Button(page, "Tout sélectionner", 130, 22, function() box:SelectAll() end)
    selectAll:SetPoint("TOPRIGHT", page, "TOPRIGHT", -16, -78)
    local refresh = W.Button(page, "Actualiser", 100, 22, function() box:SetText(diagText()) end)
    refresh:SetPoint("RIGHT", selectAll, "LEFT", -4, 0)
    -- Rapport affiché : diagnostic ou enregistrement de combat (liste déroulante)
    -- Shown report: diagnostic or combat recording (dropdown)
    UI.diagMode = UI.diagMode or "diag"
    local mode = W.Select(page, 250, "Rapport", { { "diag", "Diagnostic" }, { "record", "Enregistrement de combat" } },
        function() return UI.diagMode end,
        function(v) UI.diagMode = v; box:SetText(diagText()); UI.Refresh() end,
        "Diagnostic : état actuel. Enregistrement : ce que le moteur a vu et décidé pendant tes combats (/sdf record start).")
    mode:SetPoint("TOPLEFT", 16, -114)
    local clear = W.Button(page, "Effacer", 90, 22, function()
        if ns.Recorder then ns.Recorder.Clear() end
        box:SetText(diagText())
    end)
    clear:SetPoint("TOPRIGHT", page, "TOPRIGHT", -16, -114)
    local rec = W.Button(page, "Démarrer l'enregistrement", 190, 22, function()
        local R = ns.Recorder
        if not R then return end
        if R.On() then R.Stop() else R.Start() end
        box:SetText(diagText())
        UI.Refresh()
    end)
    rec:SetPoint("RIGHT", clear, "LEFT", -4, 0)
    table.insert(refreshers, function()
        local on = ns.Recorder and ns.Recorder.On()
        rec:SetText(TR(on and "Arrêter l'enregistrement" or "Démarrer l'enregistrement"))
        clear:SetShown(UI.diagMode == "record")
    end)
    UI.diagBox = box
end

-- -----------------------------------------------------------------------------
-- Construction / build
-- -----------------------------------------------------------------------------
local TABS = { { "general", "Général" }, { "hud", "Guidage" }, { "keys", "Raccourcis" }, { "macros", "Macros" }, { "situations", "Situations" }, { "learn", "Apprendre" }, { "diag", "Diagnostic" } }

local function build()
    frame = W.Window("ShadsunDivineFlowFrame", WIDTH, HEIGHT, ns.title .. " " .. ns.version, "main")
    for _, t in ipairs(TABS) do
        local page = CreateFrame("Frame", nil, frame)
        page:SetAllPoints(frame)
        page:Hide()
        pages[t[1]] = page
    end
    local catcher = CreateFrame("Frame", nil, frame)
    catcher:SetAllPoints(frame)
    catcher:SetFrameLevel(frame:GetFrameLevel() + 30)
    catcher:EnableMouse(true)
    catcher:Hide()
    catcher:SetScript("OnKeyDown", function(_, key)
        if key == "ESCAPE" then stopCapture(); setStatus(TR("Changement annulé.")) return end
        if MODIFIERS[key] then return end
        finishCapture(comboOf(key))
    end)
    catcher:SetScript("OnMouseDown", function(_, button)
        if MOUSE[button] then finishCapture(comboOf(MOUSE[button])) return end
        stopCapture(); setStatus(TR("Changement annulé."))
    end)
    frame.catcher = catcher

    frame.status = W.Text(frame, "GameFontHighlightSmall", nil, "LEFT", WIDTH - 160)
    frame.status:SetPoint("BOTTOMLEFT", 18, 14)
    frame.status:SetWordWrap(false)
    local sig = W.Text(frame, "GameFontDisableSmall", ns.signature)
    sig:SetPoint("BOTTOMRIGHT", -14, 14)
    frame.signature = sig

    buildGeneral(pages.general)
    buildKeys(pages.keys)
    buildSituations(pages.situations)
    buildDiag(pages.diag)
    local ctx = { WIDTH = WIDTH, HEIGHT = HEIGHT, onRefresh = onRefresh, setStatus = setStatus }
    ns.MacrosTab.Build(pages.macros, ctx)
    ns.LearnTab.Build(pages.learn, ctx)
    ns.GuideTab.Build(pages.hud, ctx)

    frame.tabs = W.Tabs(frame, TABS, function(key)
        stopCapture()
        for k, p in pairs(pages) do p:SetShown(k == key) end
        if key == "diag" then UI.diagBox:SetText(diagText()) end
        if key == "situations" and ns.Bar.page > 0 then UI.sitShown = ns.Bar.page end
        UI.Refresh()
    end, WIDTH)
    W.ScaleButtons(frame, "config")
    frame:SetScript("OnHide", function() stopCapture() end)
    frame.tabs:Select("general")
end

function UI.Refresh()
    if not frame then return end
    for _, fn in ipairs(refreshers) do
        local ok, err = pcall(fn)
        if not ok then ns.Diag.Error("ui", err) end
    end
end

function UI.Show(tab)
    if not frame then build() end
    if tab then frame.tabs:Select(tab) end
    UI.Refresh()
    frame:Show()
end

function UI.Hide() if frame then frame:Hide() end end
function UI.Toggle()
    if frame and frame:IsShown() then frame:Hide() else UI.Show() end
end
function UI.Frame() return frame end
function UI.Pages() return pages end

function UI.ShowReport(mode)
    UI.diagMode = mode or "diag"
    UI.Show("diag")
    UI.diagBox:SetText(diagText())
    UI.diagBox:SelectAll()
end

ns.On("BINDING_CHANGED", function() UI.Refresh() end)
ns.On("SETTINGS_CHANGED", function() UI.Refresh() end)
ns.On("SPELLS_CHANGED", function() UI.Refresh() end)
ns.On("PAGE_CHANGED", function() UI.Refresh() end)

-- Entrée dans Options > AddOns / entry in Options > AddOns
ns.OnLogin(function()
    if not (Settings and Settings.RegisterCanvasLayoutCategory and Settings.RegisterAddOnCategory) then return end
    local canvas = CreateFrame("Frame")
    local logo = canvas:CreateTexture(nil, "ARTWORK")
    logo:SetSize(128, 128)
    logo:SetPoint("TOPLEFT", 12, -8)
    logo:SetTexture(ns.logo)
    canvas.logo = logo
    local t = W.Text(canvas, "GameFontNormalLarge", ns.title .. " " .. ns.version)
    t:SetPoint("TOPLEFT", 156, -20)
    local d = W.Text(canvas, "GameFontHighlight", "La configuration complète se trouve dans la fenêtre de l'add-on.", "LEFT", 420)
    d:SetPoint("TOPLEFT", 156, -52)
    local b = W.Button(canvas, "Ouvrir la configuration", 200, 24, function()
        if SettingsPanel and SettingsPanel:IsShown() and HideUIPanel and not InCombatLockdown() then HideUIPanel(SettingsPanel) end
        UI.Show()
    end)
    b:SetPoint("TOPLEFT", 156, -84)
    local c = W.Text(canvas, "GameFontDisableSmall", ns.signature)
    c:SetPoint("TOPLEFT", 156, -120)
    local ok, category = pcall(Settings.RegisterCanvasLayoutCategory, canvas, ns.title)
    if ok and category then
        pcall(Settings.RegisterAddOnCategory, category)
        ns.settingsCategory = category
    end
end)
