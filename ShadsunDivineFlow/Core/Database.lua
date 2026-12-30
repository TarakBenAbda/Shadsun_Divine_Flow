-- =============================================================================
-- Shadsun Divine Flow — Core/Database.lua
-- Auteur : Tarak Ben Abda – décembre 2026
-- FR : Réglages enregistrés par personnage (ShadsunDivineFlowDB) : valeurs par
--      défaut fusionnées sans écraser, schéma, bornes de sécurité.
--      Le brouillon 0.1.0 utilisait le même nom : ses clés sont nettoyées.
-- EN : Per-character saved settings: merged defaults, schema, safety bounds.
--      The 0.1.0 draft used the same name: its keys are cleaned up.
-- =============================================================================
local _, ns = ...
local U = ns.U
local DB = {}
ns.DB = DB

-- Schéma 2 (0.5.0) : enregistreur de combat (record), signature des données
-- apprises (learned.sig, adoptée sans effacer au premier lancement).
-- Schema 2 (0.5.0): combat recorder, signature of learned data.
DB.SCHEMA = 2

local DEFAULTS = {
    schema = DB.SCHEMA,
    lang = "auto",          -- auto | fr | en
    spec = "auto",          -- auto | ret | prot
    show = true,            -- barre affichée
    visMode = "always",     -- always | combat (seulement en combat)
    gameBars = true,        -- couleurs aussi sur les barres d'action du jeu
    essential = true,       -- couleurs aussi sur le gestionnaire de recharges (Essential Cooldowns)
    hud = false,            -- guidage au centre de l'écran
    -- Contenu de l'encadré / panel content. steps : 0 à 3 ; stepMode : plan | ready
    hudOpts = { icon = true, key = true, name = true, why = true, watch = true, steps = 3, stepMode = "plan", stepTime = true },
    keyMode = "custom",     -- custom | game (touches de tes barres du jeu)
    locked = false,         -- barre verrouillée (pas de déplacement)
    utility = true,         -- barre utilitaire
    showNext = true,        -- ligne « Ensuite »
    timers = true,          -- minuteurs sur les boutons (recharge, durée des effets)
    bigAlerts = true,       -- alertes au centre de l'écran
    sound = true,           -- son des alertes importantes
    opener = "elite",       -- sceau à debuff en ouverture : elite | always | never
    consecMana = 30,        -- pas de Consécration sous ce % de mana
    emergencyHP = 35,       -- seuil « urgence » (% de vie)
    bgAlpha = 88,           -- opacité du fond de la barre (%)
    barAlpha = 100,         -- opacité de toute la barre (%)
    page = { ret = 1, prot = 5 },
    minimap = { hide = false, minimapPos = 215 },
    windows = {},
    scale = {},
    record = { on = false },   -- enregistreur de combat (lignes, tampon circulaire)
}

-- Clés du brouillon 0.1.0 / 0.1.0 draft keys
local LEGACY = { "point", "rel", "x", "y", "hidden", "ret", "prot" }

local function merge(dst, src)
    for k, v in pairs(src) do
        if type(v) == "table" then
            if type(dst[k]) ~= "table" then dst[k] = {} end
            merge(dst[k], v)
        elseif dst[k] == nil then
            dst[k] = v
        end
    end
end

local function migrate(db)
    if not db.schema then
        if db.hidden ~= nil then db.show = not db.hidden end
        -- La spécialisation du brouillon (Protection par défaut) n'est pas
        -- reprise : retour au mode automatique selon les talents.
        db.spec = nil
        for _, k in ipairs(LEGACY) do db[k] = nil end
        if type(db.scale) ~= "table" then db.scale = nil end
    end
    -- 1 → 2 (0.4.x → 0.5.0) : rien n'est effacé. Positions, tailles, touches,
    -- préférences et données apprises sont gardées ; la signature des données
    -- apprises sera adoptée telle quelle au premier relevé du grimoire.
    -- 1 → 2: nothing is wiped; the learned-data signature is adopted as is.
    if (tonumber(db.schema) or 0) < 2 then
        if type(db.learned) == "table" then db.learned.sig = nil end
        if db.record ~= nil and type(db.record) ~= "table" then db.record = nil end
    end
    db.schema = DB.SCHEMA
end

function DB.Sanitize(db)
    if db.lang ~= "fr" and db.lang ~= "en" then db.lang = "auto" end
    if db.spec ~= "ret" and db.spec ~= "prot" then db.spec = "auto" end
    if db.opener ~= "always" and db.opener ~= "never" then db.opener = "elite" end
    if db.visMode ~= "combat" then db.visMode = "always" end
    if db.keyMode ~= "game" then db.keyMode = "custom" end
    db.consecMana = U.Clamp(db.consecMana, 0, 90)
    db.emergencyHP = U.Clamp(db.emergencyHP, 10, 60)
    db.bgAlpha = U.Clamp(db.bgAlpha, 0, 100)
    db.barAlpha = U.Clamp(db.barAlpha, 20, 100)
    db.page.ret = U.Clamp(db.page.ret, 1, 99)
    db.page.prot = U.Clamp(db.page.prot, 1, 99)
end

function DB.Init()
    ShadsunDivineFlowDB = type(ShadsunDivineFlowDB) == "table" and ShadsunDivineFlowDB or {}
    local db = ShadsunDivineFlowDB
    migrate(db)
    merge(db, DEFAULTS)
    DB.Sanitize(db)
    ns.db = db
    ns.ApplyLanguage()
end

ns.OnInit(DB.Init)
