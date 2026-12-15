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
local S = ns.Spells
local SIT = {}
ns.Situations = SIT

-- -----------------------------------------------------------------------------
-- Conditions communes / shared conditions
-- Une condition renvoie vrai, faux, ou "maybe" + une note quand l'information
-- manque (vie, mana, menace cachées) : la recommandation passe alors en
-- orange « à vérifier » au lieu d'être supprimée ou affirmée.
-- A condition returns true, false, or "maybe" + a note when information is
-- missing: the recommendation is then shown as "to check" (orange).
-- -----------------------------------------------------------------------------
local function openerWanted(st)
    local mode = ns.db and ns.db.opener or "elite"
    if mode == "never" then return false end
    if mode == "always" then return st.t.hostile end
    return st.t.hostile and st.t.long
end
local function crusaderPhase(st) return openerWanted(st) and not st.t.jotc end
local function wisdomPhase(st) return openerWanted(st) and not st.t.debuffed end
local function consecOK(st)
    if st.mana == nil then return "maybe", "mana inconnu" end
    return st.mana >= (ns.db and ns.db.consecMana or 30)
end
-- Vie sous un seuil ; inconnue → "maybe" (jamais « pleine »)
-- Health below a threshold; unknown → "maybe" (never "full")
local function hpBelow(st, limit)
    if st.hp == nil then return "maybe", "vie inconnue : seulement si ta vie est basse" end
    return st.hp < limit
end
local function lowHP(st) return hpBelow(st, ns.db and ns.db.emergencyHP or 35) end
-- Cible sous 20 % (Marteau de courroux) ; vie inconnue → le jeu décide
local function execute(st)
    if st.t.hp == nil then
        -- Vie cachée : le jeu dit lui-même si le Marteau est utilisable (cible
        -- sous 20 %) quand sa réponse est lisible (0.5.2).
        -- Hidden health: the game's own usability answer, when plain.
        local usable, _, status = S.Usable("wrath")
        if status == "plain" and usable then return true end
        return "maybe", "vie de la cible inconnue : sous 20 % seulement"
    end
    return st.t.hp < 20
end
-- Aggro perdue : API de menace si lisible, sinon cible de la cible (à vérifier)
-- Aggro lost: threat API when readable, else target's target (to check)
local function aggroLost(st)
    local t = st.t
    if not t.hostile then return false end
    local th = t.threat or {}
    if th.otherTank then return false end
    if th.known then
        if th.tanking == true or th.status == 3 then return false end
        if t.targeted and t.onMe == false then return true end
        return false
    end
    if t.targeted and t.onMe == false then return "maybe", "menace illisible : d'après la cible de la cible" end
    if t.targeted and t.onMe == nil then return "maybe", "cible de la cible illisible" end
    return false
end
-- Sceau actif et pas sur le point de finir (moins de 3 s : à remettre)
-- Seal active and not about to expire (under 3 s: refresh it)
local function sealOn(st, key) return st.seal == key and not (st.sealLeft and st.sealLeft < 3) end
-- 0.5.0-rc.3 : un sceau illisible n'est jamais traité comme absent.
-- needSeal : vrai si le sceau manque (absence confirmée ou fin proche),
-- "maybe" si l'état du sceau est inconnu. hasSeal : un sceau est-il actif ?
-- An unreadable seal is never treated as missing.
local SEAL_UNKNOWN = "sceau illisible : vérifie ton buff"
local function needSeal(st, key)
    if sealOn(st, key) then return false end
    if st.sealState == "unknown" then return "maybe", SEAL_UNKNOWN end
    return true
end
local function hasSeal(st)
    if st.seal then return true end
    if st.sealState == "unknown" then return "maybe", SEAL_UNKNOWN end
    return false
end
-- Retour en Autorité : seulement quand la consommation des échos est vue ;
-- consommation non observable → à vérifier par le joueur.
-- Back to Command only once echo consumption is seen; else to check.
local function needCommand(st)
    if sealOn(st, "command") then return false end
    if st.sealState == "unknown" then return "maybe", SEAL_UNKNOWN end
    if st.seal == "righteousness" and st.unsealed then
        local es = st.echoState
        if es == "releasing" then return false end
        -- Échos encore lus en clair : pas encore consommés / still read: not consumed yet
        if st.echoKnown and st.echo > 0 then return false end
        if es == "consumeUnknown" then return "maybe", "consommation des échos non vue : vérifie ton buff" end
    end
    return true
end
-- Sceau principal de secours (sort principal pas encore appris)
-- Fallback main seal (main seal not learned yet)
local function fallbackRet(st) if S.Known("command") then return false end return needSeal(st, "righteousness") end
local function fallbackProt(st) if S.Known("fury") then return false end return needSeal(st, "righteousness") end
-- Jugement de menace : sous Sceau de fureur il PROVOQUE ; jamais quand un
-- autre tank a la cible (0.5.0-rc.2). / Under Seal of Fury Judgement taunts:
-- never when another tank holds the target.
local function otherTank(st) return st.t and st.t.threat and st.t.threat.otherTank == true end
local function protJudge(st)
    -- Autre tank : aucun Jugement si le sceau est Fureur OU inconnu (il
    -- pourrait provoquer) — 0.5.0-rc.4. / Other tank: no Judgement when the
    -- seal is Fury or unknown (it could taunt).
    if otherTank(st) and (st.seal == "fury" or st.sealState == "unknown"
        or (st.seal == nil and S.Known("fury"))) then return false end
    if st.seal == "fury" then return true end
    if not S.Known("fury") then return hasSeal(st) end
    if st.sealState == "unknown" then return "maybe", SEAL_UNKNOWN end
    return false
end
-- Tu encaisses (menace lisible, ou la cible te frappe) / you are tanking
local function tanking(st)
    local t = st.t or {}
    local th = t.threat or {}
    if th.tanking == true or th.status == 3 then return true end
    if t.onMe == true and st.combat then return true end
    return false
end
-- Groupe d'ennemis : jamais déduit d'une seule cible / group never inferred
local function group(st, base)
    if base ~= nil and not base then return false end
    return "maybe", "seulement si plusieurs ennemis t'entourent"
end

SIT.helpers = { sealOn = sealOn, openerWanted = openerWanted, crusaderPhase = crusaderPhase, consecOK = consecOK,
    lowHP = lowHP, aggroLost = aggroLost, needCommand = needCommand, tanking = tanking, otherTank = otherTank }

-- Échange de sceaux (Courroux descellé) : seulement 3 échos CONFIRMÉS et le
-- talent appris. / Seal swap: only with 3 CONFIRMED echoes and the talent.
local SWAP = { "righteousness", function(st)
        -- Talent exigé explicitement (0.5.0-rc.2) / talent explicitly required
        local ok = st.unsealed and st.seal == "command" and (st.echoState == "ready" or (st.echoKnown and st.echo >= 3))
        if ok and st.unsealedState == "possible" then return "maybe", "talent non vérifiable" end
        return ok
    end,
    "3 échos confirmés : passe en Piété pour le prochain coup", goal = "Déclencher les échos stockés" }
local RET_FALLBACK = { "righteousness", fallbackRet, "Sceau de piété : Autorité pas encore apprise", solo = true }
local PROT_FALLBACK = { "righteousness", fallbackProt, "Sceau de piété : Sceau de fureur pas encore appris", solo = true }

-- Débuff à retirer sur toi : en tête des messages
-- Debuff to remove on you: first message
local FRIEND = "Attention, cible amie sélectionnée : utilise le bouton Divine Flow (tes barres du jeu lanceraient le sort sur elle)"
local function dispelAlert(st, out)
    if st.dispel then out[#out + 1] = { "Débuff à retirer sur toi : Épuration (barre utilitaire)", big = true, key = "dispel", prio = 3 } end
    if st.dispel and st.friendlyTarget then out[#out + 1] = { FRIEND } end
end

-- Sceau absent ou sur le point de finir / seal missing or about to end
local function sealAlert(st, out, main)
    if not (st.combat or st.t.hostile) then return end
    if not S.Known(main) then main = "righteousness" end
    if st.sealState == "unknown" and st.sealProbablyExpired then
        -- Estimation seulement : formulé comme probable, jamais affirmé
        out[#out + 1] = { "Sceau probablement expiré (durée estimée) : remets %s", icons = { main }, big = true, key = "seal", prio = 3 }
    elseif st.sealState == "unknown" then
        out[#out + 1] = { "Sceau illisible : vérifie que %s est actif", icons = { main } }
    elseif not st.seal then
        out[#out + 1] = { "Plus de sceau actif : remets %s", icons = { main }, big = true, key = "seal", prio = 3 }
    elseif st.seal == main and st.sealLeft and st.sealLeft < 3 then
        if st.sealSrc == "read" then out[#out + 1] = { "%s se termine : remets-le", icons = { main } }
        else out[#out + 1] = { "%s se termine (durée estimée) : remets-le", icons = { main } } end
    end
end

-- Alertes communes à la Vindicte : machine d'état de Courroux descellé
-- Shared Retribution alerts: Unsealed Wrath state machine
local function retAlerts(st, out)
    dispelAlert(st, out)
    local es = st.echoState
    -- Rien sur les échos sans le talent (état résiduel ignoré)
    -- Nothing about echoes without the talent (stale state ignored)
    if not st.unsealed then sealAlert(st, out, "command"); return end
    if st.seal == "command" and (es == "ready" or (st.echoKnown and st.echo >= 3)) then
        out[#out + 1] = { "3 échos confirmés : passe en Sceau de piété", big = st.unsealedState == "confirmed", key = "swap", prio = 4 }
    end
    sealAlert(st, out, "command")
    -- Lignes « à surveiller » (orange) quand le jeu cache l'information.
    -- La disparition de l'écho ne prouve pas qu'un coup a touché : trois
    -- messages distincts (consommation confirmée, probable, expiration).
    -- Watch lines; an echo vanishing does not prove a hit landed.
    if st.seal == "righteousness" and (es == "releasing" or (st.echoKnown and st.echo > 0)) then
        out[#out + 1] = { "Attends ton prochain coup réussi, puis %s", watch = "command", icons = { "command" } }
    elseif st.seal == "righteousness" and es == "consumed" then
        out[#out + 1] = { "Consommation des échos confirmée : reviens en %s", icons = { "command" }, big = true, key = "consumed", prio = 4 }
    elseif st.seal == "righteousness" and es == "consumedAssumed" then
        out[#out + 1] = { "Échos disparus (consommation probable) : reviens en %s", icons = { "command" }, big = true, key = "consumed", prio = 4 }
    elseif st.seal == "righteousness" and es == "expired" then
        out[#out + 1] = { "Échos expirés : reviens en %s", icons = { "command" }, big = true, key = "consumed", prio = 4 }
    elseif st.seal == "righteousness" and es == "consumeUnknown" then
        out[#out + 1] = { "Consommation des échos inconnue : vérifie visuellement, puis %s", watch = "command", icons = { "command" } }
    elseif st.seal == "command" and st.combat and (es == "unknown" or (es == "building" and not st.echoKnown)) then
        if st.unsealedState == "possible" then
            out[#out + 1] = { "Nombre d'échos indisponible (talent non vérifiable) : vérifie ton buff ; à 3, appuie sur %s", watch = "righteousness", icons = { "righteousness" } }
        else
            out[#out + 1] = { "Nombre d'échos indisponible : vérifie ton buff ; à 3, appuie sur %s", watch = "righteousness", icons = { "righteousness" } }
        end
    end
end

local function protAlerts(st, out)
    dispelAlert(st, out)
    if S.Known("rf") and not st.rf and (st.combat or st.t.hostile) then
        if st.rfState == "absent" then
            out[#out + 1] = { "Fureur vertueuse absente : pas de menace bonus", big = true, key = "rf", prio = 3 }
        elseif st.rfState == "unknown" then
            out[#out + 1] = { "Fureur vertueuse illisible : vérifie ton buff" }
        else
            out[#out + 1] = { "Fureur vertueuse absente à la dernière lecture : vérifie ton buff" }
        end
    end
    if lowHP(st) == true and st.combat then
        out[#out + 1] = { "Vie basse : barre Urgence (Rempart de templier)", big = true, key = "low", prio = 1 }
    end
    sealAlert(st, out, "fury")
end

local TAUNT_NOTE = "si la cible n'est pas insensible à la provocation"

-- -----------------------------------------------------------------------------
-- Situations (l'ordre donne le numéro de page : Vindicte 1-4, Protection 5-8)
-- Chaque règle : { sort, condition(st), "raison", solo, goal, unverified }.
-- Les sorts en fin de liste « slots » servent de secours quand un sort plus
-- haut n'est pas appris (8 boutons au plus sur la barre).
-- Situations (order gives the page number). Trailing slots are fallbacks used
-- when a spell above is not learned (8 buttons max).
-- -----------------------------------------------------------------------------
SIT.LIST = {
    -- ===================== Vindicte / Retribution =====================
    {
        id = "ret_single", spec = "ret", label = "Élite / boss",
        desc = "Élites, boss et cibles qui durent. Croisé jugé en ouverture, puis Sceau d'autorité ; Courroux descellé : à 3 échos, un coup sous Piété puis retour en Autorité.",
        slots = { "crusader", "command", "righteousness", "judgement", "strike", "wrath", "exorcism", "justice", "consecration" },
        rules = {
            { "crusader", function(st) return crusaderPhase(st) and st.seal ~= "crusader" end, "Ouverture : Sceau du Croisé pour poser son debuff", goal = "Debuff du Croisé sur la cible" },
            { "judgement", function(st) return crusaderPhase(st) and st.seal == "crusader" end, "Juge le Croisé : la cible prend plus de dégâts sacrés", goal = "Debuff du Croisé sur la cible" },
            { "command", function(st) if crusaderPhase(st) then return false end return needCommand(st) end, "Remets le Sceau d'autorité", solo = true, goal = "Sceau principal actif" },
            RET_FALLBACK,
            { "judgement", function(st) if crusaderPhase(st) then return false end return hasSeal(st) end, "Jugement dès qu'il est prêt", goal = "Dégâts" },
            { "wrath", execute, "Cible sous 20 % : Marteau de courroux", goal = "Achever" },
            { "strike", nil, "Frappe sacrée dès qu'elle est prête", goal = "Dégâts" },
            SWAP,
            { "exorcism", function(st) return st.t.holy end, "Mort-vivant ou démon : Exorcisme", goal = "Dégâts" },
            { "consecration", consecOK, "Consécration si le mana le permet", goal = "Dégâts" },
        },
        alerts = retAlerts,
    },
    {
        id = "ret_solo", spec = "ret", label = "Solo / leveling",
        desc = "Monstres normaux qui meurent vite : pas de Croisé en ouverture. Sceau d'autorité (Piété avant le talent), Jugement et Frappe sacrée dès qu'ils sont prêts.",
        slots = { "command", "righteousness", "judgement", "strike", "wrath", "exorcism", "consecration", "justice" },
        rules = {
            { "command", needCommand, "Remets le Sceau d'autorité", solo = true, goal = "Sceau principal actif" },
            RET_FALLBACK,
            { "judgement", hasSeal, "Jugement dès qu'il est prêt", goal = "Dégâts" },
            { "wrath", execute, "Cible sous 20 % : Marteau de courroux", goal = "Achever" },
            { "strike", nil, "Frappe sacrée dès qu'elle est prête", goal = "Dégâts" },
            SWAP,
            { "exorcism", function(st) return st.t.holy end, "Mort-vivant ou démon : Exorcisme", goal = "Dégâts" },
            { "consecration", function(st) local ok, note = consecOK(st); if ok and st.t.long then return ok, note end return false end, "Cible qui dure : Consécration si le mana le permet", goal = "Dégâts" },
        },
        alerts = retAlerts,
    },
    {
        id = "ret_aoe", spec = "ret", label = "Plusieurs ennemis",
        desc = "Groupe d'ennemis réunis. La Consécration passe avant les attaques de mono-cible tant que le mana le permet ; c'est elle qu'on coupe en premier quand le mana baisse.",
        slots = { "command", "righteousness", "judgement", "consecration", "strike", "wrath", "exorcism", "holyWrath" },
        rules = {
            { "command", needCommand, "Remets le Sceau d'autorité", solo = true, goal = "Sceau principal actif" },
            RET_FALLBACK,
            { "judgement", hasSeal, "Jugement dès qu'il est prêt", goal = "Dégâts" },
            { "consecration", consecOK, "Consécration sous le groupe", goal = "Dégâts de zone" },
            { "holyWrath", function(st) return group(st, st.t.holy) end, "Morts-vivants ou démons regroupés : Colère divine", goal = "Dégâts de zone" },
            { "wrath", execute, "Cible sous 20 % : Marteau de courroux", goal = "Achever" },
            { "strike", nil, "Frappe sacrée dès qu'elle est prête", goal = "Dégâts" },
            SWAP,
            { "exorcism", function(st) return st.t.holy end, "Mort-vivant ou démon : Exorcisme", goal = "Dégâts" },
        },
        alerts = function(st, out)
            retAlerts(st, out)
            if consecOK(st) == false and st.combat then out[#out + 1] = { "Mana bas : Consécration mise de côté" } end
        end,
    },
    {
        id = "ret_control", spec = "ret", label = "Contrôle (étourdir)",
        desc = "Le Jugement d'autorité fait environ le double de dégâts sur une cible étourdie ou neutralisée : Marteau de la justice (ou Repentir sur un humanoïde), puis Jugement. Inutile contre les cibles insensibles.",
        slots = { "command", "justice", "repentance", "judgement", "strike", "wrath", "exorcism", "righteousness" },
        rules = {
            { "command", needCommand, "Remets le Sceau d'autorité", solo = true, goal = "Sceau principal actif" },
            RET_FALLBACK,
            { "judgement", function(st)
                if not (st.seal == "command" and st.t.stunned) then return false end
                if st.t.stunSrc == "assumed" then return "maybe", "étourdissement non confirmé" end
                return true
            end, "Cible neutralisée : Jugement d'autorité (dégâts doublés)", goal = "Dégâts doublés" },
            { "justice", function(st) return st.seal == "command" and not st.t.stunned and st.judgementSoon and not st.t.boss end,
                "Étourdis, puis juge", goal = "Préparer le Jugement", unverified = "si la cible n'est pas insensible" },
            { "repentance", function(st) return st.seal == "command" and not st.t.stunned and st.judgementSoon and st.t.humanoid and not st.t.boss end,
                "Repentir (humanoïde), puis juge", goal = "Préparer le Jugement", unverified = "si la cible n'est pas insensible" },
            { "judgement", hasSeal, "Jugement dès qu'il est prêt", goal = "Dégâts" },
            { "wrath", execute, "Cible sous 20 % : Marteau de courroux", goal = "Achever" },
            { "strike", nil, "Frappe sacrée dès qu'elle est prête", goal = "Dégâts" },
            SWAP,
            { "exorcism", function(st) return st.t.holy end, "Mort-vivant ou démon : Exorcisme", goal = "Dégâts" },
        },
        alerts = function(st, out)
            retAlerts(st, out)
            if st.t.boss and st.combat then out[#out + 1] = { "Boss : souvent insensible aux étourdissements" } end
        end,
    },
    -- ===================== Protection =====================
    {
        id = "prot_single", spec = "prot", label = "Tank mono-cible",
        desc = "Boss et élites. Premier Jugement sous Sceau de sagesse pour poser le debuff, puis Sceau de fureur. Jugement, Bouclier sacré et Frappe sacrée dès qu'ils sont prêts, Consécration si le mana le permet.",
        slots = { "fury", "wisdom", "judgement", "consecration", "holyShield", "strike", "exorcism", "wrath", "righteousness" },
        rules = {
            { "wisdom", function(st) return wisdomPhase(st) and st.seal ~= "wisdom" and st.seal ~= "crusader" end, "Ouverture : Sceau de sagesse pour le debuff du premier Jugement", goal = "Debuff de Sagesse" },
            { "judgement", function(st) return wisdomPhase(st) and (st.seal == "wisdom" or st.seal == "crusader") end, "Juge la Sagesse : debuff posé, menace d'ouverture", goal = "Debuff de Sagesse" },
            { "fury", function(st) if wisdomPhase(st) then return false end return needSeal(st, "fury") end, "Sceau de fureur pour tanker", solo = true, goal = "Menace et absorption" },
            PROT_FALLBACK,
            { "judgement", protJudge, "Jugement : menace", goal = "Menace" },
            { "consecration", consecOK, "Consécration si le mana le permet", goal = "Menace" },
            { "holyShield", function(st) return not st.holyShieldRead end, "Bouclier sacré : garde-le actif", goal = "Blocage" },
            { "strike", nil, "Frappe sacrée dès qu'elle est prête", goal = "Menace" },
            { "exorcism", function(st) return st.t.holy end, "Mort-vivant ou démon : Exorcisme", goal = "Menace" },
            { "wrath", execute, "Cible sous 20 % : Marteau de courroux", goal = "Achever" },
        },
        alerts = protAlerts,
    },
    {
        id = "prot_aoe", spec = "prot", label = "Tank pack",
        desc = "Plusieurs ennemis. Sceau de fureur, Consécration en tête tant que le mana le permet, Jugement, Bouclier sacré ; Colère divine contre les morts-vivants et les démons. Pas de Marteau de courroux.",
        slots = { "fury", "judgement", "consecration", "holyWrath", "holyShield", "hotr", "strike", "exorcism", "righteousness" },
        rules = {
            { "fury", function(st) return needSeal(st, "fury") end, "Sceau de fureur pour tanker", solo = true, goal = "Menace et absorption" },
            PROT_FALLBACK,
            -- Priorité défensive : tu encaisses (menace lisible ou la cible te
            -- frappe) → Bouclier sacré avant la menace de zone.
            -- Defensive priority when you are tanking.
            { "holyShield", function(st) return tanking(st) and not st.holyShield and not st.holyShieldTracked end, "Tu encaisses : Bouclier sacré d'abord", goal = "Encaisser" },
            { "consecration", consecOK, "Consécration sous le groupe", goal = "Menace de zone" },
            { "judgement", protJudge, "Jugement : menace", goal = "Menace" },
            { "holyWrath", function(st)
                if not (st.t.holy and st.combat) then return false end
                -- Sous les coups, son incantation peut être retardée ou gênée
                -- (temps d'incantation non vérifié sur Forever) : à décider.
                if tanking(st) then return "maybe", "incantation sous les coups : temps d'incantation non vérifié sur Forever" end
                return group(st, true)
            end, "Morts-vivants ou démons : Colère divine", goal = "Menace de zone" },
            { "holyShield", function(st) return not st.holyShieldRead end, "Bouclier sacré : garde-le actif", goal = "Blocage" },
            { "hotr", nil, "Marteau du vertueux : cible et ennemis proches", goal = "Menace de zone" },
            { "strike", nil, "Frappe sacrée", goal = "Menace" },
            { "exorcism", function(st) return st.t.holy end, "Mort-vivant ou démon : Exorcisme", goal = "Menace" },
        },
        alerts = function(st, out)
            protAlerts(st, out)
            if consecOK(st) == false and st.combat then out[#out + 1] = { "Mana bas : Consécration mise de côté" } end
        end,
    },
    {
        id = "prot_taunt", spec = "prot", label = "Reprendre l'aggro",
        desc = "Un ennemi frappe un allié. Sous Sceau de fureur, le Jugement le force à t'attaquer quelques secondes ; Jugement rapide réinitialise le Jugement en secours. Si un autre tank a la cible, laisse-la.",
        slots = { "fury", "judgement", "swift", "strike", "consecration", "justice", "bubble", "bop", "righteousness" },
        rules = {
            { "fury", function(st) return needSeal(st, "fury") end, "Sceau de fureur : ton Jugement devient une provocation", solo = true, goal = "Provocation possible" },
            { "judgement", function(st)
                if st.seal ~= "fury" then return false end
                return aggroLost(st)
            end, "Provocation : Jugement sous Sceau de fureur", goal = "Reprendre la cible", unverified = TAUNT_NOTE },
            { "swift", function(st)
                if st.judgementReady then return false end
                return aggroLost(st)
            end, "Jugement rapide : réinitialise le Jugement", goal = "Provocation de secours" },
            { "justice", function(st)
                if st.judgementReady or st.t.boss then return false end
                return aggroLost(st)
            end, "Marteau de la justice pour gagner du temps", goal = "Gagner du temps", unverified = "si la cible n'est pas insensible" },
            PROT_FALLBACK,
            { "judgement", protJudge, "Jugement : menace", goal = "Menace" },
            { "consecration", consecOK, "Consécration si le mana le permet", goal = "Menace" },
            { "strike", nil, "Frappe sacrée", goal = "Menace" },
        },
        alerts = function(st, out)
            local lost, note = aggroLost(st)
            if lost == true then out[#out + 1] = { "La cible frappe un allié : reprends-la", big = true, key = "aggro", prio = 2 }
            elseif lost == "maybe" then out[#out + 1] = { "La cible frappe peut-être un allié : vérifie sa cible" } end
            if st.t.threat and st.t.threat.otherTank then out[#out + 1] = { "Un autre tank a la cible : laisse-la" } end
            protAlerts(st, out)
        end,
    },
    {
        id = "prot_emergency", spec = "prot", label = "Urgence",
        desc = "Défenses à utiliser selon ta vie, une à la fois : Rempart de templier (absorbe 100 % de ta vie pendant 8 s), Protection divine ou Bouclier divin si la Longanimité le permet, Imposition des mains sur toi en dernier recours.",
        slots = { "bulwark", "divProt", "bubble", "loh", "flash", "justice", "bop", "cleanse" },
        selfCast = { loh = true, flash = true },
        rules = {
            { "bulwark", function(st) if st.defActive then return false end return lowHP(st) end, "Vie basse : Rempart de templier", solo = true, goal = "Survivre" },
            { "divProt", function(st)
                if st.defActive or st.forbearance then return false end
                local low, note = lowHP(st)
                if low and st.src.forbearance == "unknown" then return "maybe", "Longanimité illisible" end
                return low, note
            end, "Protection divine (applique Longanimité)", solo = true, goal = "Survivre" },
            { "bubble", function(st)
                if st.defActive or st.forbearance then return false end
                local low, note = hpBelow(st, 20)
                if low and st.src.forbearance == "unknown" then return "maybe", "Longanimité illisible" end
                -- En groupe, tu tanks pour les autres : effet sur la menace non
                -- vérifié sur Forever → à décider par toi.
                if low and st.group then return "maybe", "en groupe : la cible peut quitter ton personnage (non vérifié)" end
                return low, note
            end, "Bouclier divin (applique Longanimité)", solo = true, goal = "Survivre" },
            { "loh", function(st) return hpBelow(st, 15) end, "Dernier recours : Imposition des mains sur toi", solo = true, goal = "Survivre" },
            { "justice", function(st) if st.t.boss then return false end return lowHP(st) end, "Étourdis l'ennemi qui te frappe", goal = "Gagner du temps", unverified = "si la cible n'est pas insensible" },
            { "flash", function(st) if st.combat then return false end return lowHP(st) end, "Hors combat : Éclair lumineux sur toi", solo = true, goal = "Se soigner" },
        },
        idle = function(st)
            if not st.hpKnown then return "Vie inconnue : surveille ta barre de vie" end
            if lowHP(st) == true then return "Aucun défensif disponible : recule, potion ou demande un soin" end
            return "Aucune urgence : vie au-dessus du seuil"
        end,
        alerts = function(st, out, now)
            if not st.hpKnown then out[#out + 1] = { "Vie cachée par le jeu : surveille ta barre de vie" } end
            if not now and lowHP(st) == true and st.combat then
                out[#out + 1] = { "Aucun défensif disponible : recule, potion ou demande un soin", big = true, key = "nodef", prio = 1 }
            end
            if now and now.key == "bubble" then
                out[#out + 1] = { "Bouclier divin : effet sur ta menace non vérifié sur Forever ; reprends la cible ensuite" }
            end
            if st.defActive then out[#out + 1] = { "Un défensif est déjà actif : pas de doublon" } end
            -- Sort personnel conseillé avec une cible amie : la macro Divine
            -- Flow vise toi, pas forcément tes barres du jeu.
            if now and (now.key == "loh" or now.key == "flash") and st.friendlyTarget then
                out[#out + 1] = { FRIEND, prio = 2 }
            end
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
