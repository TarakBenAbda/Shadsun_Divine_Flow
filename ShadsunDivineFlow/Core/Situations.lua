-- =============================================================================
-- Shadsun Divine Flow — Core/Situations.lua
-- Auteur : Tarak Ben Abda – décembre 2026
-- FR : Barres par situation et listes de priorités, tirées des guides Wowhead
--      WoW Forever 1.60.1 (Vindicte « Courroux descellé », Protection).
--      Chaque situation = 8 boutons + des règles ordonnées :
--        { sort, condition(st), "raison", solo = vrai si permis sans cible }.
--      Le moteur (Engine.lua) retient la première règle dont le sort est sur
--      la barre, connu, prêt, utilisable et dont la condition est vraie.
--      Les textes sont en français et traduits à l'affichage.
-- EN : Per-situation bars and priority lists from the Wowhead Forever guides.
--      The engine picks the first rule whose spell is on the bar, known,
--      ready, usable and whose condition holds.
-- =============================================================================
local _, ns = ...
local SIT = {}
ns.Situations = SIT

-- -----------------------------------------------------------------------------
-- Conditions communes / shared conditions
-- -----------------------------------------------------------------------------
-- Faut-il ouvrir avec un sceau à debuff (Croisé / Sagesse) ?
local function openerWanted(st)
    local mode = ns.db and ns.db.opener or "elite"
    if mode == "never" then return false end
    if mode == "always" then return st.t.hostile end
    return st.t.hostile and st.t.long
end
local function crusaderPhase(st) return openerWanted(st) and not st.t.jotc end
local function wisdomPhase(st) return openerWanted(st) and not st.t.debuffed end
local function consecOK(st) return st.mana >= (ns.db and ns.db.consecMana or 30) end
local function lowHP(st) return st.hp < (ns.db and ns.db.emergencyHP or 35) end
local function aggroLost(st) return st.t.hostile and st.t.targeted and not st.t.onMe end
-- Sceau actif et pas sur le point de finir (moins de 3 s : à remettre)
-- Seal active and not about to expire (under 3 s: refresh it)
local function sealOn(st, key) return st.seal == key and not (st.sealLeft and st.sealLeft < 3) end
-- Retour en Autorité seulement quand les échos sont dépensés (Courroux descellé)
local function needCommand(st)
    if sealOn(st, "command") then return false end
    -- Échos à libérer : on attend un coup sous Piété (nombre connu, ou passage en
    -- Piété il y a moins d'un coup d'arme) / echoes to release: wait one swing
    if st.seal == "righteousness" and (st.echo > 0 or st.releasing) then return false end
    return true
end

SIT.helpers = { sealOn = sealOn, openerWanted = openerWanted, crusaderPhase = crusaderPhase, consecOK = consecOK, lowHP = lowHP }

-- Règle d'échange de sceaux (Courroux descellé) commune à la Vindicte
local SWAP = { "righteousness", function(st) return st.seal == "command" and st.echo >= 3 end,
    "3 échos : passe en Piété pour le prochain coup" }

-- Débuff à retirer sur toi : en tête des messages
-- Debuff to remove on you: first message
local function dispelAlert(st, out)
    -- Aussi au centre de l'écran (une fois toutes les 6 s au plus)
    -- Also in the centre of the screen (at most every 6 s)
    if st.dispel then out[#out + 1] = { "Débuff à retirer sur toi : Épuration (barre utilitaire)", big = true, key = "dispel" } end
end

-- Sceau absent ou sur le point de finir : message (et alerte au centre si
-- elle est activée). / Seal missing or about to end: message and alert.
local function sealAlert(st, out, main)
    if not (st.combat or st.t.hostile) then return end
    if not st.seal then
        out[#out + 1] = { "Plus de sceau actif : remets %s", icons = { main }, big = true, key = "seal" }
    elseif st.seal == main and st.sealLeft and st.sealLeft < 3 then
        out[#out + 1] = { "%s se termine : remets-le", icons = { main } }
    end
end

-- Alertes communes à la Vindicte / shared Retribution alerts
local function retAlerts(st, out)
    dispelAlert(st, out)
    if st.seal == "command" and st.echo >= 3 then
        out[#out + 1] = { "3 échos : passe en Sceau de piété", big = true, key = "swap" }
    elseif st.seal == "righteousness" and st.echo > 0 then
        out[#out + 1] = { "Laisse partir un coup sous Piété, puis reviens en Autorité" }
    end
    sealAlert(st, out, "command")
    -- À surveiller (le jeu cache le nombre d'échos) : ligne avec icônes et
    -- bouton Piété surligné ; puis, après Piété, un coup avant l'Autorité.
    -- Watch line (echo count hidden): icons and Righteousness button outlined.
    if st.releasing then
        out[#out + 1] = { "Un coup sous Piété, puis %s", watch = "command", icons = { "command" } }
    elseif st.seal == "command" and st.echoKnown == false and st.unsealed and st.combat then
        out[#out + 1] = { "À 3 échos : appuie sur %s", watch = "righteousness", icons = { "righteousness" } }
    end
end

local function protAlerts(st, out)
    dispelAlert(st, out)
    if not st.rf and (st.combat or st.t.hostile) then
        out[#out + 1] = { "Fureur vertueuse absente : pas de menace bonus", big = true, key = "rf" }
    end
    if lowHP(st) and st.combat then
        out[#out + 1] = { "Vie basse : barre Urgence (Rempart de templier)", big = true, key = "low" }
    end
    sealAlert(st, out, "fury")
end

-- -----------------------------------------------------------------------------
-- Situations (l'ordre donne le numéro de page : Vindicte 1-4, Protection 5-8)
-- Situations (order gives the page number: Retribution 1-4, Protection 5-8)
-- -----------------------------------------------------------------------------
SIT.LIST = {
    -- ===================== Vindicte / Retribution =====================
    {
        id = "ret_single", spec = "ret", label = "Élite / boss",
        desc = "Élites, boss et cibles qui durent. Croisé jugé en ouverture, puis Sceau d'autorité ; Courroux descellé : à 3 échos, un coup sous Piété puis retour en Autorité.",
        slots = { "crusader", "command", "righteousness", "judgement", "strike", "wrath", "exorcism", "justice" },
        rules = {
            { "crusader", function(st) return crusaderPhase(st) and st.seal ~= "crusader" end, "Ouverture : Sceau du Croisé pour poser son debuff" },
            { "judgement", function(st) return crusaderPhase(st) and st.seal == "crusader" end, "Juge le Croisé : la cible prend plus de dégâts sacrés" },
            { "command", function(st) return not crusaderPhase(st) and needCommand(st) end, "Remets le Sceau d'autorité", solo = true },
            { "judgement", function(st) return st.seal ~= nil and not crusaderPhase(st) end, "Jugement dès qu'il est prêt" },
            { "wrath", function(st) return st.t.hp == nil or st.t.hp < 20 end, "Cible sous 20 % : Marteau de courroux" },
            { "strike", nil, "Frappe sacrée : rafraîchit tes Jugements" },
            SWAP,
            { "exorcism", function(st) return st.t.holy end, "Mort-vivant ou démon : Exorcisme" },
        },
        alerts = retAlerts,
    },
    {
        id = "ret_solo", spec = "ret", label = "Solo / leveling",
        desc = "Monstres normaux qui meurent vite : pas de Croisé en ouverture. Sceau d'autorité, Jugement et Frappe sacrée dès qu'ils sont prêts.",
        slots = { "command", "righteousness", "judgement", "strike", "wrath", "exorcism", "consecration", "justice" },
        rules = {
            { "command", needCommand, "Remets le Sceau d'autorité", solo = true },
            { "judgement", function(st) return st.seal ~= nil end, "Jugement dès qu'il est prêt" },
            { "wrath", function(st) return st.t.hp == nil or st.t.hp < 20 end, "Cible sous 20 % : Marteau de courroux" },
            { "strike", nil, "Frappe sacrée : rafraîchit tes Jugements" },
            SWAP,
            { "exorcism", function(st) return st.t.holy end, "Mort-vivant ou démon : Exorcisme" },
        },
        alerts = retAlerts,
    },
    {
        id = "ret_aoe", spec = "ret", label = "Plusieurs ennemis",
        desc = "Groupe d'ennemis réunis. La Consécration passe avant les attaques de mono-cible tant que le mana le permet ; c'est elle qu'on coupe en premier quand le mana baisse.",
        slots = { "command", "righteousness", "judgement", "consecration", "strike", "wrath", "exorcism", "holyWrath" },
        rules = {
            { "command", needCommand, "Remets le Sceau d'autorité", solo = true },
            { "judgement", function(st) return st.seal ~= nil end, "Jugement dès qu'il est prêt" },
            { "consecration", consecOK, "Consécration sous le groupe" },
            { "holyWrath", function(st) return st.t.holy end, "Morts-vivants ou démons regroupés : Colère divine" },
            { "wrath", function(st) return st.t.hp == nil or st.t.hp < 20 end, "Cible sous 20 % : Marteau de courroux" },
            { "strike", nil, "Frappe sacrée : rafraîchit tes Jugements" },
            SWAP,
            { "exorcism", function(st) return st.t.holy end, "Mort-vivant ou démon : Exorcisme" },
        },
        alerts = function(st, out)
            retAlerts(st, out)
            if not consecOK(st) and st.combat then out[#out + 1] = { "Mana bas : Consécration mise de côté" } end
        end,
    },
    {
        id = "ret_control", spec = "ret", label = "Contrôle (étourdir)",
        desc = "Le Jugement d'autorité fait environ le double de dégâts sur une cible étourdie ou neutralisée : Marteau de la justice (ou Repentir sur un humanoïde), puis Jugement. Inutile contre les cibles insensibles.",
        slots = { "command", "justice", "repentance", "judgement", "strike", "wrath", "exorcism", "righteousness" },
        rules = {
            { "command", needCommand, "Remets le Sceau d'autorité", solo = true },
            { "judgement", function(st) return st.seal == "command" and st.t.stunned end, "Cible neutralisée : Jugement d'autorité (dégâts doublés)" },
            { "justice", function(st) return st.seal == "command" and not st.t.stunned and st.judgementSoon end, "Étourdis, puis juge" },
            { "repentance", function(st) return st.seal == "command" and not st.t.stunned and st.judgementSoon and st.t.humanoid end, "Repentir (humanoïde), puis juge" },
            { "judgement", function(st) return st.seal ~= nil end, "Jugement dès qu'il est prêt" },
            { "wrath", function(st) return st.t.hp == nil or st.t.hp < 20 end, "Cible sous 20 % : Marteau de courroux" },
            { "strike", nil, "Frappe sacrée : rafraîchit tes Jugements" },
            SWAP,
            { "exorcism", function(st) return st.t.holy end, "Mort-vivant ou démon : Exorcisme" },
        },
        alerts = retAlerts,
    },
    -- ===================== Protection =====================
    {
        id = "prot_single", spec = "prot", label = "Tank mono-cible",
        desc = "Boss et élites. Premier Jugement sous Sceau de sagesse pour poser le debuff, puis Sceau de fureur. Bouclier sacré le plus souvent possible, deux Frappes sacrées par Bouclier.",
        slots = { "fury", "wisdom", "judgement", "consecration", "holyShield", "strike", "exorcism", "wrath" },
        rules = {
            { "wisdom", function(st) return wisdomPhase(st) and st.seal ~= "wisdom" and st.seal ~= "crusader" end, "Ouverture : Sceau de sagesse pour le debuff du premier Jugement" },
            { "judgement", function(st) return wisdomPhase(st) and (st.seal == "wisdom" or st.seal == "crusader") end, "Juge la Sagesse : debuff posé, menace d'ouverture" },
            { "fury", function(st) return not wisdomPhase(st) and not sealOn(st, "fury") end, "Sceau de fureur pour tanker", solo = true },
            { "judgement", function(st) return st.seal == "fury" end, "Jugement : menace (hors recharge globale)" },
            { "consecration", consecOK, "Consécration si le mana le permet" },
            { "holyShield", nil, "Bouclier sacré : garde-le actif" },
            { "strike", nil, "Frappe sacrée : vise deux Frappes par Bouclier" },
            { "exorcism", function(st) return st.t.holy end, "Mort-vivant ou démon : Exorcisme" },
            { "wrath", function(st) return st.t.hp == nil or st.t.hp < 20 end, "Cible sous 20 % : Marteau de courroux" },
        },
        alerts = protAlerts,
    },
    {
        id = "prot_aoe", spec = "prot", label = "Tank pack",
        desc = "Plusieurs ennemis. Sceau de fureur, Jugement et Consécration en tête ; Colère divine monte devant le Bouclier sacré contre les morts-vivants et les démons. Pas de Marteau de courroux.",
        slots = { "fury", "judgement", "consecration", "holyWrath", "holyShield", "hotr", "strike", "exorcism" },
        rules = {
            { "fury", function(st) return not sealOn(st, "fury") end, "Sceau de fureur pour tanker", solo = true },
            { "judgement", function(st) return st.seal ~= nil end, "Jugement : menace (hors recharge globale)" },
            { "consecration", consecOK, "Consécration sous le groupe" },
            { "holyWrath", function(st) return st.t.holy end, "Morts-vivants ou démons : Colère divine" },
            { "holyShield", nil, "Bouclier sacré : garde-le actif" },
            { "hotr", nil, "Marteau du vertueux : cible et ennemis proches" },
            { "strike", nil, "Frappe sacrée" },
            { "exorcism", function(st) return st.t.holy end, "Mort-vivant ou démon : Exorcisme" },
        },
        alerts = function(st, out)
            protAlerts(st, out)
            if not consecOK(st) and st.combat then out[#out + 1] = { "Mana bas : Consécration mise de côté" } end
        end,
    },
    {
        id = "prot_taunt", spec = "prot", label = "Reprendre l'aggro",
        desc = "Un ennemi frappe un allié. Sous Sceau de fureur, le Jugement le force à t'attaquer 4 s ; Jugement rapide réinitialise le Jugement en secours. Astuce : Bouclier divin puis Jugement rapide garde l'ennemi sur toi pendant que tu es immunisé.",
        slots = { "fury", "judgement", "swift", "strike", "consecration", "justice", "bubble", "bop" },
        rules = {
            { "fury", function(st) return not sealOn(st, "fury") end, "Sceau de fureur : ton Jugement devient une provocation", solo = true },
            { "judgement", function(st) return aggroLost(st) and st.seal == "fury" end, "Provocation : Jugement sous Sceau de fureur" },
            { "swift", function(st) return aggroLost(st) and not st.judgementReady end, "Jugement rapide : réinitialise le Jugement" },
            { "justice", function(st) return aggroLost(st) and not st.judgementReady end, "Marteau de la justice pour gagner du temps" },
            { "judgement", function(st) return st.seal == "fury" end, "Jugement : menace (hors recharge globale)" },
            { "consecration", consecOK, "Consécration si le mana le permet" },
            { "strike", nil, "Frappe sacrée" },
        },
        alerts = function(st, out)
            if aggroLost(st) then out[#out + 1] = { "La cible frappe un allié : reprends-la", big = true, key = "aggro" } end
            protAlerts(st, out)
        end,
    },
    {
        id = "prot_emergency", spec = "prot", label = "Urgence",
        desc = "Défenses à utiliser selon ta vie : Rempart de templier (absorbe 100 % de ta vie pendant 8 s) en premier, Bouclier divin si la Longanimité le permet, Imposition des mains en dernier recours.",
        slots = { "bulwark", "divProt", "bubble", "loh", "flash", "justice", "bop", "cleanse" },
        rules = {
            { "bulwark", lowHP, "Vie basse : Rempart de templier", solo = true },
            { "bubble", function(st) return st.hp < 20 and not st.forbearance end, "Bouclier divin (applique Longanimité)", solo = true },
            { "divProt", function(st) return lowHP(st) and not st.forbearance end, "Protection divine", solo = true },
            { "loh", function(st) return st.hp < 15 end, "Dernier recours : Imposition des mains", solo = true },
            { "justice", function(st) return lowHP(st) end, "Étourdis l'ennemi qui te frappe" },
            { "flash", function(st) return lowHP(st) and not st.combat end, "Hors combat : Éclair lumineux", solo = true },
        },
        idle = "Aucune urgence : vie au-dessus du seuil",
        alerts = function(st, out)
            if not st.hpKnown then out[#out + 1] = { "Vie cachée par le jeu : surveille ta barre de vie" } end
            protAlerts(st, out)
        end,
    },
}

-- Barre utilitaire par spécialisation / utility bar per spec
SIT.UTILITY = {
    ret = { "might", "bWisdom", "kings", "retAura", "devotion", "cleanse", "bop", "loh" },
    prot = { "rf", "kings", "bWisdom", "retAura", "devotion", "cleanse", "bop", "loh" },
}

SIT.SPECS = { "ret", "prot" }
SIT.SPEC_LABEL = { ret = "Vindicte", prot = "Protection" }
SIT.NSLOTS, SIT.NUTIL = 8, 8

SIT.byId, SIT.pageOf = {}, {}
SIT.first, SIT.last = {}, {}
for page, s in ipairs(SIT.LIST) do
    s.page = page
    SIT.byId[s.id] = s
    SIT.pageOf[s.id] = page
    SIT.first[s.spec] = SIT.first[s.spec] or page
    SIT.last[s.spec] = page
end

function SIT.Get(page) return SIT.LIST[tonumber(page) or 0] end

function SIT.ForSpec(spec)
    local out = {}
    for _, s in ipairs(SIT.LIST) do if s.spec == spec then out[#out + 1] = s end end
    return out
end

-- Rôle d'un sort dans une situation (première raison trouvée) / spell role
function SIT.RoleOf(s, key)
    if not s then return nil end
    for _, r in ipairs(s.rules) do if r[1] == key then return r[3] end end
    return nil
end
