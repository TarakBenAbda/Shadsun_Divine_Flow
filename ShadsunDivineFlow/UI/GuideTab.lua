-- =============================================================================
-- Shadsun Divine Flow — UI/GuideTab.lua
-- Auteur : Tarak Ben Abda – décembre 2026
-- FR : Onglet « Guidage » : contenu de l'encadré au centre de l'écran (modèle,
--      éléments, prochaines étapes, taille) et endroits où les couleurs
--      s'affichent. L'encadré reste visible pendant le réglage.
-- EN : "Guidance" tab: content of the centre panel (preset, items, upcoming
--      steps, size) and where the colours are shown.
-- =============================================================================
local _, ns = ...
local TR = ns.T
local U = ns.U
local W = ns.W
local GT = {}
ns.GuideTab = GT

-- Modèles / presets
GT.PRESETS = {
    icon = { icon = true, key = true, name = false, why = false, watch = false, steps = 0 },
    name = { icon = true, key = true, name = true, why = false, watch = false, steps = 0 },
    steps = { icon = true, key = true, name = false, why = false, watch = false, steps = 3 },
    full = { icon = true, key = true, name = true, why = true, watch = true, steps = 3 },
}
GT.PRESET_LIST = { { "icon", "Icône seule" }, { "name", "Icône + nom" }, { "steps", "Icône + prochaines étapes" }, { "full", "Complet" } }
GT.STEP_LIST = { { 0, "Aucune" }, { 1, "1 étape" }, { 2, "2 étapes" }, { 3, "3 étapes" } }
GT.MODE_LIST = { { "plan", "La suite prévue, avec le temps restant" }, { "ready", "Seulement les sorts déjà prêts" } }

function GT.Preset()
    local o = ns.db.hudOpts
    for _, p in ipairs(GT.PRESET_LIST) do
        local same = true
        for k, v in pairs(GT.PRESETS[p[1]]) do if o[k] ~= v then same = false end end
        if same then return p[1] end
    end
    return "custom"
end

function GT.Apply(id)
    for k, v in pairs(GT.PRESETS[id] or {}) do ns.db.hudOpts[k] = v end
end

function GT.Build(page, ctx)
    local inner = ctx.WIDTH - 32
    local half = math.floor(inner / 2) - 8
    local col2 = 16 + math.floor(inner / 2) + 8
    local function changed()
        ns.Hud.Layout()
        ns.UI.Refresh()
        ns.Bar.Update()
    end
    local function flag(tbl, label, key, x, y, tip)
        local c = W.Check(page, label, function() return tbl()[key] end, function(v) tbl()[key] = v; changed() end, tip)
        c:SetPoint("TOPLEFT", x, y)
        ctx.onRefresh(function() c:Refresh() end)
        GT.checks = GT.checks or {}
        GT.checks[key] = c
        return c
    end
    local function db() return ns.db end
    local function opts() return ns.db.hudOpts end

    local s1 = W.Section(page, "Encadré au centre de l'écran", inner)
    s1:SetPoint("TOPLEFT", 16, -76)
    flag(db, "Afficher l'encadré", "hud", 16, -94, "En combat ou avec une cible ennemie. Fonctionne aussi quand la barre est masquée.")
    local preset = W.Select(page, half, "Modèle : ", function()
        local l = {}
        for i, p in ipairs(GT.PRESET_LIST) do l[i] = p end
        if GT.Preset() == "custom" then l[#l + 1] = { "custom", "Personnalisé" } end
        return l
    end, GT.Preset, function(v) GT.Apply(v); changed() end, "Un point de départ : coche ou décoche ensuite ce que tu veux.")
    preset:SetPoint("TOPLEFT", col2, -96)

    local s2 = W.Section(page, "Ce que montre l'encadré", inner)
    s2:SetPoint("TOPLEFT", 16, -134)
    flag(opts, "Grande icône du sort", "icon", 16, -152, "Le sort à lancer maintenant.")
    flag(opts, "Touche à appuyer", "key", 16, -178, "Écrite sur l'icône, ou devant le nom si l'icône est masquée.")
    flag(opts, "Nom du sort", "name", 16, -204, "En vert quand tout est vérifié, en orange quand un point reste à vérifier.")
    flag(opts, "Explication", "why", col2, -152, "Pourquoi ce sort, par exemple « Remets le Sceau d'autorité ».")
    flag(opts, "Ligne orange « À surveiller »", "watch", col2, -178, "Ce que le jeu cache et que tu dois regarder toi-même, comme les échos.")

    local s3 = W.Section(page, "Prochaines étapes", inner)
    s3:SetPoint("TOPLEFT", 16, -242)
    local steps = W.Select(page, half, "Petites icônes : ", GT.STEP_LIST, function() return opts().steps end, function(v)
        opts().steps = v; changed()
    end, "Les sorts qui viennent après, à droite de la grande icône. Plus une étape est loin, plus elle est pâle et incertaine.")
    steps:SetPoint("TOPLEFT", 16, -262)
    local mode = W.Select(page, half, "Montrer : ", GT.MODE_LIST, function() return opts().stepMode end, function(v)
        opts().stepMode = v; changed()
    end, "La suite prévue : dans l'ordre où les lancer, même en recharge. Déjà prêts : seulement ce que tu peux lancer tout de suite, par priorité.")
    mode:SetPoint("TOPLEFT", col2, -262)
    flag(opts, "Temps restant sur les petites icônes", "stepTime", 16, -288, "Secondes avant de pouvoir lancer le sort.")

    local s4 = W.Section(page, "Taille et position", inner)
    s4:SetPoint("TOPLEFT", 16, -326)
    local size = W.Text(page, "GameFontHighlight", nil, "LEFT", 120)
    size:SetPoint("TOPLEFT", 16, -349)
    local function setScale(v) ns.Hud.SetScale(v); changed() end
    local minus = W.Button(page, "-", 28, 22, function() setScale(ns.Hud.Scale() - 0.1) end, "Réduire l'encadré.")
    minus:SetPoint("TOPLEFT", 140, -345)
    local plus = W.Button(page, "+", 28, 22, function() setScale(ns.Hud.Scale() + 0.1) end, "Agrandir l'encadré.")
    plus:SetPoint("LEFT", minus, "RIGHT", 4, 0)
    local full = W.Button(page, "100 %", 60, 22, function() setScale(1) end, "Taille d'origine.")
    full:SetPoint("LEFT", plus, "RIGHT", 4, 0)
    local reset = W.Button(page, "Replacer l'encadré", 170, 22, function()
        ns.Hud.Reset()
        ctx.setStatus(TR("Encadré replacé au centre."), U.colors.on)
    end, "Remet l'encadré à sa place d'origine.")
    reset:SetPoint("TOPLEFT", col2 + 2, -345)

    local s5 = W.Section(page, "Où allumer les couleurs", inner)
    s5:SetPoint("TOPLEFT", 16, -386)
    flag(db, "Mes barres d'action", "gameBars", 16, -404, "Vert : maintenant. Bleu : ensuite. Les macros comptent aussi ; « Maj » s'affiche sur le bouton quand il faut tenir cette touche.")
    flag(db, "Essential et Utility Cooldowns", "essential", col2, -404, "Les barres de recharges du jeu. Seuls les sorts que tu y as mis peuvent s'allumer.")
    local info = W.Text(page, "GameFontDisableSmall", nil, "LEFT", inner)
    info:SetPoint("TOPLEFT", 16, -434)
    local help = W.Text(page, "GameFontHighlightSmall",
        "Tant que cette fenêtre est ouverte, l'encadré montre un exemple : tire-le pour le déplacer. Le fond et le cadre doré disparaissent dès que tu la fermes.", "LEFT", inner)
    help:SetPoint("TOPLEFT", 16, -458)
    help:SetWordWrap(true)
    GT.preset, GT.steps, GT.mode, GT.plus, GT.minus, GT.full, GT.info = preset, steps, mode, plus, minus, full, info
    ctx.onRefresh(function()
        preset:Refresh(); steps:Refresh(); mode:Refresh()
        size:SetText(TR("Taille : %d %%", math.floor(ns.Hud.Scale() * 100 + 0.5)))
        if ns.db.gameBars then ns.GameBars.Scan() end
        ns.Essential.Scan()
        info:SetText(TR("Boutons reconnus : %d sur tes barres, %d dans les barres de recharges.", ns.GameBars.count, ns.Essential.count))
    end)
end
