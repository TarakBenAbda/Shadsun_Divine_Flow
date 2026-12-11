-- =============================================================================
-- Shadsun Divine Flow — UI/MainFrame.lua
-- Auteur : Tarak Ben Abda – décembre 2026
-- FR : Fenêtre de réglages (même style que les autres add-ons Shadsun) :
--      onglets Général, Raccourcis, Situations (aide-mémoire des priorités) et
--      Diagnostic ; boutons de taille ; entrée dans Échap > Options > AddOns.
-- EN : Settings window: General, Keys, Situations, Diagnostic tabs.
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
        key:SetText(K.KeyText(id))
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
    reset:SetPoint("TOPLEFT", col2 + 2, -172)

    local s2 = W.Section(page, "Guidage", inner)
    s2:SetPoint("TOPLEFT", 16, -236)
    local spec = W.Select(page, half, "Spécialisation : ", UI.SPEC_OPTIONS, function() return ns.db.spec end, function(v)
        ns.db.spec = v
        if not ns.Bar.Apply() then setStatus(TR("La barre changera à la fin du combat."), U.colors.gold) end
    end, "Automatique : la spécialisation où tu as le plus de points de talent (Protection ou Vindicte).")
    spec:SetPoint("TOPLEFT", 16, -256)
    local opener = W.Select(page, half, "Ouverture : ", UI.OPENER_OPTIONS, function() return ns.db.opener end, function(v)
        ns.db.opener = v
    end, "Premier Jugement sous Sceau du Croisé (Vindicte) ou de sagesse (Protection) pour poser le debuff, puis sceau principal.")
    opener:SetPoint("TOPLEFT", col2, -256)
    local consec = W.Select(page, half, "Consécration : ", UI.CONSEC_OPTIONS, function() return ns.db.consecMana end, function(v)
        ns.db.consecMana = v
    end, "En dessous de ce mana, la Consécration n'est plus conseillée : c'est elle qu'on coupe en premier.")
    consec:SetPoint("TOPLEFT", 16, -286)
    local emerg = W.Select(page, half, "Urgence sous : ", UI.EMERG_OPTIONS, function() return ns.db.emergencyHP end, function(v)
        ns.db.emergencyHP = v
    end, "Seuil de vie des alertes et de la barre Urgence (Protection).")
    emerg:SetPoint("TOPLEFT", col2, -286)
    onRefresh(function() spec:Refresh(); opener:Refresh(); consec:Refresh(); emerg:Refresh() end)

    local s4 = W.Section(page, "Apparence", inner)
    s4:SetPoint("TOPLEFT", 16, -324)
    local bgA = W.Slider(page, half, "Fond de la barre : ", 0, 100, 5, function() return ns.db.bgAlpha end, function(v)
        ns.db.bgAlpha = v
        ns.Bar.ApplyAlpha()
    end, "0 % : fond invisible, seuls les boutons restent.")
    bgA:SetPoint("TOPLEFT", 16, -344)
    UI.bgSlider = bgA
    local barA = W.Slider(page, half, "Barre entière : ", 20, 100, 5, function() return ns.db.barAlpha end, function(v)
        ns.db.barAlpha = v
        ns.Bar.ApplyAlpha()
    end, "Transparence de toute la barre, boutons compris.")
    barA:SetPoint("TOPLEFT", col2, -344)
    UI.barSlider = barA
    onRefresh(function() bgA:Refresh(); barA:Refresh() end)

    local s3 = W.Section(page, "Langue", inner)
    s3:SetPoint("TOPLEFT", 16, -392)
    local lang = W.Select(page, half, "Langue : ", UI.LANG_OPTIONS, function() return ns.db.lang end, function(v)
        ns.db.lang = v
        setStatus(TR("Cliquez sur « Appliquer (recharger) » pour changer la langue."), U.colors.gold)
    end, "Automatique : français sur un client français, anglais sinon.")
    lang:SetPoint("TOPLEFT", 16, -412)
    local apply = W.Button(page, "Appliquer (recharger)", 180, 22, function() ReloadUI() end, "Recharge l'interface pour appliquer la langue.")
    apply:SetPoint("TOPLEFT", col2 + 2, -412)
    onRefresh(function() lang:Refresh() end)

    local help = W.Text(page, "GameFontHighlightSmall",
        "La barre s'ajoute à tes barres d'action sans les remplacer. Le bouton vert est le sort conseillé, le bleu le suivant. Hors combat, la liste choisit la situation ; en combat, utilise « < » et « > » (ou leurs touches). Tire le coin en bas à droite pour redimensionner la barre. L'add-on conseille, c'est toi qui lances les sorts.",
        "LEFT", inner)
    help:SetPoint("TOPLEFT", 16, -452)
    help:SetWordWrap(true)
end

-- -----------------------------------------------------------------------------
-- Onglet Raccourcis / Keys tab
-- -----------------------------------------------------------------------------
local function buildKeys(page)
    local inner = WIDTH - 32
    local colW = math.floor((inner - 16) / 2)
    local x1, x2 = 16, 16 + colW + 16
    local s1 = W.Section(page, "Barre principale", colW)
    s1:SetPoint("TOPLEFT", x1, -76)
    local s2 = W.Section(page, "Barre utilitaire", colW)
    s2:SetPoint("TOPLEFT", x2, -76)
    local y1, y2 = -96, -96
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

-- -----------------------------------------------------------------------------
-- Onglet Situations (aide-mémoire) / Situations tab
-- -----------------------------------------------------------------------------
local function sitOptions()
    local o = {}
    for _, s in ipairs(SIT.LIST) do o[#o + 1] = { s.page, TR(SIT.SPEC_LABEL[s.spec]) .. " · " .. TR(s.label) } end
    return o
end

function UI.PriorityText(s)
    local lines, n = {}, 0
    for _, r in ipairs(s.rules) do
        n = n + 1
        local name = S.Name(r[1])
        if not S.Known(r[1]) then name = U.Color(U.colors.dim, name .. " (" .. TR("non appris") .. ")") end
        lines[#lines + 1] = n .. ". " .. name .. " — " .. TR(r[3])
    end
    return table.concat(lines, "\n")
end

local function buildSituations(page)
    local inner = WIDTH - 32
    UI.sitShown = UI.sitShown or 1
    local sel = W.Select(page, 320, "Situation : ", sitOptions, function() return UI.sitShown end, function(v)
        UI.sitShown = v
        UI.Refresh()
    end, "Choisis une situation pour relire sa liste de priorités.")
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
    local desc = W.Text(page, "GameFontHighlight", nil, "LEFT", inner)
    desc:SetPoint("TOPLEFT", 16, -108)
    desc:SetWordWrap(true)
    local s1 = W.Section(page, "Boutons", inner)
    s1:SetPoint("TOPLEFT", 16, -164)
    local slots = W.Text(page, "GameFontHighlightSmall", nil, "LEFT", inner)
    slots:SetPoint("TOPLEFT", 16, -182)
    slots:SetWordWrap(true)
    local s2 = W.Section(page, "Priorités (de haut en bas)", inner)
    s2:SetPoint("TOPLEFT", 16, -218)
    local prio = W.Text(page, "GameFontHighlightSmall", nil, "LEFT", inner)
    prio:SetPoint("TOPLEFT", 16, -236)
    prio:SetWordWrap(true)
    prio:SetSpacing(3)
    UI.sitWidgets = { sel = sel, desc = desc, slots = slots, prio = prio, show = show }
    onRefresh(function()
        local s = SIT.Get(UI.sitShown) or SIT.LIST[1]
        sel:Refresh()
        desc:SetText(TR(s.desc))
        local names = {}
        for _, k in ipairs(s.slots) do
            names[#names + 1] = S.Known(k) and S.Name(k) or U.Color(U.colors.dim, S.Name(k))
        end
        slots:SetText(table.concat(names, " · "))
        prio:SetText(UI.PriorityText(s))
    end)
end

-- -----------------------------------------------------------------------------
-- Onglet Diagnostic / Diagnostic tab
-- -----------------------------------------------------------------------------
local function buildDiag(page)
    local inner = WIDTH - 32
    local intro = W.Text(page, "GameFontHighlightSmall",
        "Rapport à copier (Ctrl+A puis Ctrl+C) si quelque chose ne marche pas : il montre les sorts reconnus dans ton grimoire et le contenu des boutons.",
        "LEFT", inner - 250)
    intro:SetPoint("TOPLEFT", 16, -80)
    intro:SetWordWrap(true)
    local box = W.CopyBox(page, inner, HEIGHT - 170)
    box:SetPoint("TOPLEFT", 16, -116)
    local selectAll = W.Button(page, "Tout sélectionner", 130, 22, function() box:SelectAll() end)
    selectAll:SetPoint("TOPRIGHT", page, "TOPRIGHT", -16, -78)
    local refresh = W.Button(page, "Actualiser", 100, 22, function() box:SetText(ns.Diag.Report()) end)
    refresh:SetPoint("RIGHT", selectAll, "LEFT", -4, 0)
    UI.diagBox = box
end

-- -----------------------------------------------------------------------------
-- Construction / build
-- -----------------------------------------------------------------------------
local TABS = { { "general", "Général" }, { "keys", "Raccourcis" }, { "situations", "Situations" }, { "diag", "Diagnostic" } }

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

    frame.tabs = W.Tabs(frame, TABS, function(key)
        stopCapture()
        for k, p in pairs(pages) do p:SetShown(k == key) end
        if key == "diag" then UI.diagBox:SetText(ns.Diag.Report()) end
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

function UI.ShowReport()
    UI.Show("diag")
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
