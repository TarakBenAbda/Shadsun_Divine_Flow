-- =============================================================================
-- Shadsun Divine Flow — Core/Engine.lua
-- Auteur : Tarak Ben Abda – décembre 2026
-- FR : Moteur de guidage. Lit l'état (vie, mana, sceau actif, échos de
--      Courroux descellé, debuffs et type de la cible, recharges) puis
--      applique la liste de priorités de la situation affichée.
--      Il SUGGÈRE seulement : il ne lance aucun sort et ne modifie aucun
--      bouton en combat (règle de Blizzard). C'est le joueur qui appuie.
-- EN : Guidance engine. Reads state and applies the shown situation's
--      priority list. Suggest-only: never casts, never edits buttons in combat.
-- =============================================================================
local _, ns = ...
local U = ns.U
local S = ns.Spells
local SIT = ns.Situations
local E = {}
ns.Engine = E

local SEALS = { "command", "righteousness", "crusader", "wisdom", "light", "justiceSeal", "fury" }
local AURAS = { "retAura", "devotion", "concentration" }
local BLESSINGS = { "might", "bWisdom", "kings" }

-- Pourcentage, ou nil si la valeur est secrète ou absente.
-- Percentage, or nil when the value is secret or missing.
local function pct(cur, max)
    cur, max = tonumber(U.Plain(cur)), tonumber(U.Plain(max))
    if not cur or not max then return nil end
    if max <= 0 then return 100 end
    return cur * 100 / max
end

-- Appel protégé ; les valeurs secrètes deviennent nil.
-- Protected call; secret values become nil.
local function safe(fn, ...)
    if type(fn) ~= "function" then return nil end
    local ok, a, b = pcall(fn, ...)
    if ok then return U.Plain(a), U.Plain(b) end
    return nil
end

-- Charges de Courroux descellé (échos d'autorité) : par nom, sinon par icône
-- du sceau. Renvoie le nombre et vrai s'il est caché par le jeu (combat).
-- Unsealed Wrath stacks (echoes): by name, else by the seal's icon.
-- Returns the count and true when hidden by the client.
local function echoCount(buffs)
    for _, key in ipairs({ "unsealed", "echoCommand" }) do
        local ok, a = S.HasEffect(buffs, key)
        if ok then return math.max(a.count or 0, 1), a.countHidden, a.instance, a.expires, a.name end
    end
    local cmdName = U.Norm(S.Name("command"))
    local cmdIcon = S.Icon("command")
    for _, b in ipairs(buffs) do
        if b.norm ~= cmdName and ((b.icon and b.icon == cmdIcon and (b.count or 0) > 0)
            or (b.norm and (b.norm:find("echo", 1, true) or b.norm:find("écho", 1, true)))) then
            return math.max(b.count or 0, 1), b.countHidden, b.instance, b.expires, b.name
        end
    end
    return 0, false
end

-- -----------------------------------------------------------------------------
-- Menace (API du jeu, valeurs secrètes possibles) / threat
-- status : 0-3 ou nil (inconnu) ; tanking : vrai / faux / nil ;
-- otherTank : la cible frappe un allié désigné tank (rôle lisible).
-- -----------------------------------------------------------------------------
function E.Threat(t)
    local th = { known = false }
    if not (t and t.hostile) then return th end
    th.status = tonumber(safe(UnitThreatSituation, "player", "target"))
    if UnitDetailedThreatSituation then
        local ok, isTanking = pcall(UnitDetailedThreatSituation, "player", "target")
        if ok then
            isTanking = U.Plain(isTanking)
            if isTanking == true or isTanking == false then th.tanking = isTanking end
        end
    end
    th.known = th.status ~= nil or th.tanking ~= nil
    if t.targeted and t.onMe == false and UnitGroupRolesAssigned then
        local role = safe(UnitGroupRolesAssigned, "targettarget")
        th.otherTank = (role == "TANK")
    end
    return th
end

-- -----------------------------------------------------------------------------
-- Instantané de l'état / state snapshot
-- Chaque information garde sa provenance dans st.src :
--   "read" (lue en clair), "tracked" (déduite de tes lancements),
--   "estimated" (durée ou recharge supposée), "unknown" (cachée par le jeu).
-- Une information inconnue reste inconnue : jamais remplacée par une valeur
-- rassurante (0.4.7 mettait vie et mana à 100 %).
-- Every value keeps its provenance in st.src; unknown stays unknown.
-- -----------------------------------------------------------------------------
-- Délai accordé au serveur entre un lancement réussi et l'effet visible (s)
-- Server delay between a successful cast and the visible effect
E.GRACE = 0.5

function E.Snapshot()
    local st = { now = GetTime(), combat = (safe(UnitAffectingCombat, "player") and true) or InCombatLockdown() }
    st.src = {}
    local hp = pct(safe(UnitHealth, "player"), safe(UnitHealthMax, "player"))
    if hp == nil and UnitHealthPercent then
        local v = tonumber(safe(UnitHealthPercent, "player"))
        if v then hp = (v <= 1) and v * 100 or v end
    end
    local mana = pct(safe(UnitPower, "player", 0), safe(UnitPowerMax, "player", 0))
    st.hpKnown, st.manaKnown = hp ~= nil, mana ~= nil
    st.hp, st.mana = hp, mana
    st.src.hp, st.src.mana = hp and "read" or "unknown", mana and "read" or "unknown"
    local T = ns.Tracker
    local buffs = S.Auras("player", "HELPFUL")
    local pdebuffs = S.Auras("player", "HARMFUL")
    local hid = S.hidden.playerHELPFUL or {}
    local unread = hid.names or (hid.failed and true) or false
    st.hidden = { auras = unread, counts = hid.counts or false, failed = hid.failed or false }
    st.buffs = buffs
    for _, k in ipairs(SEALS) do
        local on, a = S.HasSpellAura(buffs, k)
        if S.Known(k) and on then st.seal = k; st.sealSrc = (a and a.recalled) and "tracked" or "read"; break end
    end
    -- 0.5.0-rc.3 : buffs lisibles sans sceau → le sceau suivi est démenti
    -- définitivement (il ne reviendra pas si la lecture se perd ensuite).
    -- Readable buffs without a seal: the tracked seal is permanently voided.
    if T and not unread and not st.seal and T.seal and (st.now - (T.casts[T.seal] or 0)) > E.GRACE then
        if ns.Recorder then ns.Recorder.Change("contra:seal", T.casts[T.seal] or 0, "Contradiction : sceau suivi mais absent à la lecture") end
        T.seal, T.sealExp, T.sealInst, T.sealLast = nil, nil, nil, nil
    end
    -- Noms cachés en combat : sceau suivi d'après tes lancements (le Jugement
    -- ne consomme plus le sceau dans Forever), ajouté aux auras pour le minuteur.
    -- Hidden names: seal tracked from your casts, added for the timer.
    if T then
        local tseal, texp = T.Seal(st.now)
        if unread and not st.seal and tseal then
            st.seal, st.sealSrc = tseal, T.sealSrc or "tracked"
            local dur = T.Duration(tseal)
            buffs[#buffs + 1] = { name = S.Name(tseal), norm = U.Norm(S.Name(tseal)), icon = S.Icon(tseal), count = 0,
                duration = dur, expires = texp or 0, tracked = true }
        end
    end
    for _, b in ipairs(buffs) do
        if st.seal and b.norm == U.Norm(S.Name(st.seal)) and b.expires and b.expires > 0 then
            st.sealLeft = b.expires - st.now
            if not b.tracked and not b.recalled then st.sealSrc = "read" end
        end
    end
    -- Fin estimée dépassée mais sceau encore lu : durée restante inconnue
    -- Estimated end passed but seal still read: remaining time unknown
    if st.sealLeft and st.sealLeft < 0 then st.sealLeft = nil end
    st.src.seal = st.seal and (st.sealSrc or "read") or (unread and "unknown" or "read")
    -- État du sceau : confirmed (lu), absent (lecture fiable sans sceau),
    -- tracked (suivi / estimé), unknown (illisible, rien de suivi).
    -- Seal state: confirmed, absent (reliable read), tracked, unknown.
    if st.seal then st.sealState = (st.sealSrc == "read" and not unread) and "confirmed" or "tracked"
    else st.sealState = unread and "unknown" or "absent" end
    -- Illisible, mais la fin estimée du dernier sceau lancé est passée
    -- Unreadable, but the estimated end of the last cast seal has passed
    local last = T and T.sealLast
    st.sealProbablyExpired = st.sealState == "unknown" and last ~= nil and T.casts[last.key] == last.castAt and last.key or nil
    -- Échos (Courroux descellé) : jamais inventés / echoes: never made up
    local n, hiddenCount, echoInst, echoExp, echoName = echoCount(buffs)
    local conf
    if not unread and not hiddenCount then
        st.echo, conf = n, "confirmed"
        if T then
            T.echo.count, T.echo.conf, T.echo.source = n, "confirmed", "read"
            if n == 0 then T.echo.inst, T.echo.exp = nil, nil
            else
                if echoInst then T.echo.inst = echoInst end
                T.echo.exp = (echoExp and echoExp > 0) and echoExp or nil
            end
            T.echo.at = st.now
        end
    else
        local tc
        if T then tc, conf = T.EchoCount(st.now) end
        -- Écho visible d'une autre instance que celle suivie : inconnu
        if tc and hiddenCount and echoInst and T.echo.inst ~= echoInst then tc, conf = nil, "unknown" end
        -- Lecture refusée (combat) : seule une instance suivie par les
        -- événements du combat compte ; « aucun écho » n'y est pas fiable.
        -- Read refused: only an instance tracked by combat events counts.
        if tc and unread and (T.echo.inst == nil or T.echo.source ~= "events") then tc, conf = nil, "unknown" end
        st.echo, conf = tc or 0, tc and conf or "unknown"
    end
    st.echoConf = conf
    st.echoKnown = (conf == "confirmed")
    st.echoMin = (conf == "minimum") and st.echo or nil
    st.echoSource = st.echoKnown and ((T and T.echo.source) or "read") or (conf == "minimum" and "events" or "unknown")
    -- Talent : confirmed (IsPlayerSpell ou écho lu), absent, possible
    -- (identifiant appris mais rien de vérifiable), unknown.
    -- Seul un écho (Écho d'autorité…) lu en clair prouve le talent
    if T and n > 0 and not unread and T.IsEchoName(echoName) then T.echoSeenAt = st.now end
    st.unsealedState = T and T.UnsealedState() or "unknown"
    st.unsealed = (st.unsealedState == "confirmed" or st.unsealedState == "possible")
    st.echoState = T and T.EchoState(st.now, st.seal) or "inactive"
    st.src.echo = conf
    st.rf = S.HasSpellAura(buffs, "rf") and true or false
    -- Bouclier sacré : lu actif, ou suivi actif quand les buffs sont illisibles
    -- Holy Shield: read active, or tracked active when buffs are unreadable
    st.holyShieldRead = (not unread) and (S.HasSpellAura(buffs, "holyShield") and true or false)
    st.holyShield = S.HasSpellAura(buffs, "holyShield") and true or false
    st.holyShieldTracked = unread and T and T.Active("holyShield", st.now) or false
    -- Longanimité : lue, sinon suivie depuis tes lancements (Bouclier divin,
    -- Protection divine, Rempart de templier). / Forbearance: read, else tracked.
    -- 0.5.0-rc.2 : lecture fiable prioritaire ; le suivi ne sert que si la
    -- lecture est impossible, ou juste après le lancement (délai du serveur).
    -- Reliable read wins; tracking only when unreadable or just after the cast.
    local hd = S.hidden.playerHARMFUL or {}
    local debReadable = not (hd.names or hd.failed)
    local fRead = S.HasEffect(pdebuffs, "forbearance") and true or false
    local fTracked = T and T.Forbearance(st.now) or false
    if debReadable and not fRead and fTracked and T.forbearanceAt and st.now - T.forbearanceAt > E.GRACE then
        fTracked = false
        T.forbearanceAt = nil     -- démenti définitif / permanently voided
        if ns.Recorder then ns.Recorder.Change("contra:forb", T.forbearanceAt, "Contradiction : Longanimité suivie mais absente à la lecture") end
    end
    st.forbearance = fRead or fTracked
    st.src.forbearance = fRead and "read" or (fTracked and "tracked" or (debReadable and "read" or "unknown"))
    -- Défensif déjà actif (pas de doublon) / defensive already active
    st.defActive = false
    for k in pairs(T and T.DEFENSIVES or {}) do
        local read = S.HasSpellAura(buffs, k)
        local tracked = T and T.Active(k, st.now)
        -- Buffs lisibles : le lancement suivi ne compte que pendant le délai du serveur
        if tracked and not unread and not read and (st.now - (T.casts[k] or st.now)) > E.GRACE then
            tracked = false
            T.Void(k)     -- démenti définitif / permanently voided
        end
        if read or tracked then st.defActive = k; break end
    end
    -- Débuff à retirer par Épuration / debuff to remove with Cleanse
    st.dispel = S.Known("cleanse") and S.Dispellable("player") or false
    st.aura = false
    for _, k in ipairs(AURAS) do if S.HasSpellAura(buffs, k) then st.aura = true; break end end
    st.blessing = false
    for _, k in ipairs(BLESSINGS) do if S.HasSpellAura(buffs, k, true) then st.blessing = true; break end end
    if unread then
        local last = E.lastPlain
        st.aura = st.aura or (last and last.aura) or false
        st.blessing = st.blessing or (last and last.blessing) or false
        -- Fureur vertueuse : lancée depuis la dernière lecture → suivie active ;
        -- sinon dernière lecture ; sans lecture ni lancement → inconnue.
        local castAt = T and T.casts.rf
        if castAt and (not last or castAt > (last.at or 0)) then st.rf, st.rfState = true, "tracked"
        elseif last then st.rf, st.rfState = last.rf or false, "tracked"
        else st.rf, st.rfState = false, "unknown" end
    else
        st.rfState = st.rf and "confirmed" or "absent"
        E.lastPlain = { aura = st.aura, blessing = st.blessing, rf = st.rf, at = st.now }
    end

    local t = { exists = safe(UnitExists, "target") and true or false }
    if t.exists then
        local dead = safe(UnitIsDeadOrGhost, "target") or safe(UnitIsDead, "target")
        t.dead = dead and true or false
        t.hostile = (not dead) and (safe(UnitCanAttack, "player", "target") and true or false)
        -- Vie de la cible inconnue (secrète) : nil ; Marteau de courroux reste
        -- alors décidé par le jeu (sort utilisable seulement sous 20 %).
        t.hp = pct(safe(UnitHealth, "target"), safe(UnitHealthMax, "target"))
        local class = safe(UnitClassification, "target") or "normal"
        t.boss = (class == "worldboss")
        local tmax, pmax = tonumber(safe(UnitHealthMax, "target")) or 0, tonumber(safe(UnitHealthMax, "player")) or 1
        t.long = (class == "elite" or class == "rareelite" or class == "worldboss" or class == "rare") or (tmax >= 2.5 * pmax)
        local ctype = U.Norm(safe(UnitCreatureType, "target") or "") or ""
        t.undead, t.demon = S.CREATURE.undead[ctype] or false, S.CREATURE.demon[ctype] or false
        t.holy = t.undead or t.demon
        t.humanoid = (ctype == "humanoid" or ctype == "humanoïde")
        local tdebuffs = S.Auras("target", "HARMFUL")
        local th_ = S.hidden.targetHARMFUL or {}
        -- Lecture fiable des débuffs de la cible : elle l'emporte sur le suivi
        -- (après le délai du serveur). / Reliable target read wins over tracking.
        local tReadable = not (th_.names or th_.failed)
        local function tracked(name)
            if not T then return false end
            local on = T.Debuff(name, st.now)
            if on and tReadable and (st.now - T.debuff[name].at) > E.GRACE then
                if ns.Recorder then ns.Recorder.Change("contra:" .. name, T.debuff[name].at, "Contradiction : %s suivi mais absent sur la cible", name) end
                T.debuff[name] = nil
                return false
            end
            return on
        end
        t.debuffReadable = tReadable
        local jr, wr = S.HasEffect(tdebuffs, "jotc") and true or false, S.HasEffect(tdebuffs, "jow") and true or false
        t.jotcSrc = jr and "read" or nil
        t.jowSrc = wr and "read" or nil
        t.jotc = (jr or tracked("jotc")) and true or false
        t.jow = (wr or tracked("jow")) and true or false
        t.debuffed = t.jotc or t.jow
        -- Étourdissement : lu = sûr ; déduit d'un lancement = supposé
        -- Stun: read = sure; deduced from a cast = assumed
        local stunRead = (S.HasSpellAura(tdebuffs, "justice") or S.HasSpellAura(tdebuffs, "repentance")) and true or false
        local stunTracked = (not stunRead) and tracked("stun") or false
        t.stunned = stunRead or (stunTracked and true or false)
        t.stunSrc = stunRead and "read" or (stunTracked and "assumed" or nil)
        st.hidden.target = (S.hidden.targetHARMFUL or {}).names or false
        t.targeted = safe(UnitExists, "targettarget") and true or false
        if t.targeted then
            local me = U.Plain(select(2, pcall(UnitIsUnit, "targettarget", "player")))
            if me == true or me == false then t.onMe = me end
        end
        t.threat = E.Threat(t)
        -- Identité de la cible (lisible seulement) / target identity (plain only)
        local guid = UnitGUID and U.Plain(select(2, pcall(UnitGUID, "target"))) or nil
        t.guid = type(guid) == "string" and guid or nil
    end
    st.t = t
    st.group = safe(IsInGroup) and true or false
    -- Cible amie (pas toi) : les sorts personnels de tes barres du jeu
    -- partiraient sur elle. / Friendly target (not you).
    st.friendlyTarget = false
    if t.exists and not t.hostile and UnitIsFriend then
        local f = safe(UnitIsFriend, "player", "target")
        local me = safe(UnitIsUnit, "target", "player")
        st.friendlyTarget = (f == true or f == 1) and me ~= true
    end
    st.judgementReady = S.Ready("judgement", st.now)
    st.judgementSoon = S.Remaining("judgement", st.now) <= 1.5
    st.hidden.cooldowns = T and T.hidden.cooldowns or false
    st.cds = {}
    return st
end

-- -----------------------------------------------------------------------------
-- Profil du personnage (niveau, talents connus) / character profile
-- -----------------------------------------------------------------------------
function E.Profile()
    return {
        command = S.Known("command"), righteousness = S.Known("righteousness"), fury = S.Known("fury"),
        unsealed = ns.Tracker and ns.Tracker.HasUnsealed() or false, holyShield = S.Known("holyShield"),
        bulwark = S.Known("bulwark"), swift = S.Known("swift"), repentance = S.Known("repentance"),
    }
end

-- Boutons réellement posés sur la barre d'une situation (sorts connus, dans
-- l'ordre, 8 au plus) : seule source pour la barre et le moteur.
-- Buttons actually placed on a situation bar: single source for bar and engine.
function E.SlotsOf(sit)
    local list = {}
    if not sit then return list end
    for _, k in ipairs(sit.slots) do
        if S.Known(k) and #list < (SIT.NSLOTS or 8) then list[#list + 1] = k end
    end
    return list
end

-- -----------------------------------------------------------------------------
-- Vérification d'une règle / rule check
-- Renvoie nil (règle hors sujet : sort absent de la barre) ou un verdict :
--   ok, unknowns (à vérifier par le joueur), why (rejet), loud (rejet à
--   montrer : recharge, mana, portée, sort non appris).
-- -----------------------------------------------------------------------------
local RANGE_WORD = { out = "hors de portée" }

local function cdOf(st, key)
    local c = st.cds and st.cds[key]
    if not c then
        c = S.CdState(key, st.now)
        if st.cds then st.cds[key] = c end
    end
    return c
end

function E.Check(r, st, onBar)
    local key = r[1]
    if not onBar[key] then return nil end
    local v = { ok = false, unknowns = {} }
    if not S.Known(key) then v.why, v.loud = "pas encore appris", true; return v end
    if not r.solo and not st.t.hostile then v.why = "pas de cible ennemie"; return v end
    if st.used and st.used[key] then v.why = "vient d'être lancé"; return v end
    local forced = st.ready and st.ready[key]
    if not forced then
        local c = (st.cooling and st.cooling[key]) and { state = "cooling", confirmed = true } or cdOf(st, key)
        if c.state == "cooling" then
            v.why, v.loud = c.confirmed and "en recharge" or "en recharge (estimée)", true
            return v
        elseif c.state == "unknown" then
            v.unknowns[#v.unknowns + 1] = "recharge inconnue"
        elseif not c.confirmed and c.source == "uncertain" then
            v.unknowns[#v.unknowns + 1] = "lancement non confirmé"
        elseif not c.confirmed and c.source == "unreadable" then
            v.unknowns[#v.unknowns + 1] = "recharge non lisible"
        elseif not c.confirmed and c.source ~= "idle" and c.source ~= "read" and c.source ~= "learned" and c.source ~= "nocd" and c.source ~= nil then
            -- Durée apprise en jeu (configuration actuelle) + lancement
            -- confirmé : déduction fiable, pas d'orange (0.5.1). Restent à
            -- vérifier : durée de base ou documentée, lancement incertain.
            -- Learned duration + confirmed cast: reliable deduction.
            v.unknowns[#v.unknowns + 1] = "recharge estimée"
        end
    end
    -- 0.5.0 : l'utilisabilité réelle s'applique aussi à « Ensuite » (avant,
    -- la simulation l'ignorait : Marteau de courroux pouvait s'allumer en
    -- bleu alors que la cible était au-dessus de 20 %). Seule exception : le
    -- Jugement juste après un sceau simulé (le sceau n'existe pas encore).
    -- Real usability now also applies to "Next"; only exception: Judgement
    -- right after a simulated seal.
    if not (st.simulated and key == "judgement" and st.sealSrc == "simulated") then
        local usable, noMana, ustatus = S.Usable(key)
        if noMana then v.why, v.loud = "mana insuffisant", true; return v end
        if not usable then v.why, v.loud = "inutilisable maintenant", true; return v end
        -- Utilisabilité illisible (API en erreur) : jamais « vérifié ».
        -- Cachée en combat (valeur secrète) : seuls comptent ce que le jeu
        -- y ajoute au-delà du mana (cible sous 20 % pour Marteau de courroux)
        -- et un mana inconnu ou bas ; sinon la barre restait orange en
        -- permanence en combat (retour du joueur, 0.5.1).
        -- Hidden usability only matters for Hammer of Wrath or unknown/low mana.
        if ustatus == "error" or (ustatus == "secret" and ((key == "wrath" and st.t.hp == nil) or st.mana == nil or st.mana < 15)) then
            v.unknowns[#v.unknowns + 1] = "utilisabilité inconnue"
        end
    end
    local e = S.CATALOG[key]
    local kind = e and e.range
    if kind and kind ~= "self" and kind ~= "help" then
        if not st.t.hostile then v.why = "pas de cible ennemie"; return v end
        local rs = S.RangeState(key)
        if rs == "out" and kind == "aoe" and st.combat then
            -- Ta cible est loin, mais d'autres ennemis peuvent t'entourer : la
            -- distance d'une seule cible ne prouve rien (0.5.0-rc.2).
            -- Target far away, others may surround you.
            v.unknowns[#v.unknowns + 1] = "ta cible est loin : seulement si d'autres ennemis t'entourent"
        elseif rs == "out" then
            v.why, v.loud = (kind == "aoe") and "aucun ennemi au contact" or RANGE_WORD.out, true
            return v
        elseif rs == "unknown" then
            v.unknowns[#v.unknowns + 1] = (kind == "aoe") and "ennemis au contact non vérifiés" or "portée inconnue"
        end
    end
    if r[2] then
        local ok, res, note = pcall(r[2], st)
        if not ok then
            if ns.Diag then ns.Diag.Error("règle " .. key, res) end
            v.why = "erreur de règle"
            return v
        end
        if not res then v.why = "pas nécessaire maintenant"; return v end
        if res == "maybe" then v.maybe = true; v.unknowns[#v.unknowns + 1] = note or "condition non vérifiable" end
    end
    if r.unverified then v.unknowns[#v.unknowns + 1] = r.unverified end
    v.ok = true
    return v
end

local function makeRec(r, v, extra)
    extra = extra or {}
    local reason = extra.reason or r[3]
    local rec = { r[1], nil, reason, key = r[1], reason = reason, goal = r.goal, step = extra.step, stepPos = extra.stepPos,
        unknowns = v.unknowns, maybe = v.maybe, rejected = extra.rejected or {}, alternatives = {} }
    rec.confidence = (#v.unknowns > 0) and "conditional" or "verified"
    return rec
end

-- -----------------------------------------------------------------------------
-- Simulation du premier sort pour « Ensuite » : l'état change (sceau posé,
-- Jugement en recharge, debuff posé, étourdissement supposé…) ; le résultat
-- est une anticipation, jamais une certitude.
-- Simulates the first spell for "Next": an anticipation, never a certainty.
-- -----------------------------------------------------------------------------
function E.Simulate(st, key)
    local T = ns.Tracker
    local sim = setmetatable({}, { __index = st })
    local t = {}
    for k, v in pairs(st.t or {}) do t[k] = v end
    sim.t = t
    sim.simulated = true
    sim.used = { [key] = true }
    sim.cooling, sim.ready = {}, {}
    for k, v in pairs(st.cooling or {}) do sim.cooling[k] = v end
    sim.cooling[key] = true
    sim.cds = st.cds
    local e = S.CATALOG[key]
    if e and e.seal then
        sim.seal, sim.sealSrc = key, "simulated"
        sim.sealLeft = (T and T.Duration(key)) or 30
        if key == "righteousness" and st.seal == "command" and st.unsealed then sim.echoState = "releasing" end
        if key == "command" then sim.echoState = st.unsealed and "unknown" or "inactive"; sim.echo = 0; sim.echoKnown = false end
    end
    if key == "judgement" then
        sim.judgementReady, sim.judgementSoon = false, false
        if st.seal == "crusader" then t.jotc, t.debuffed = true, true end
        if st.seal == "wisdom" then t.jow, t.debuffed = true, true end
    end
    if key == "swift" then
        sim.cooling.judgement = nil
        sim.ready.judgement = true
        sim.judgementReady, sim.judgementSoon = true, true
    end
    if key == "justice" or key == "repentance" then t.stunned, t.stunSrc = true, "assumed" end
    if T and T.FORBEARANCE[key] then sim.forbearance = true end
    if T and T.DEFENSIVES[key] then sim.defActive = key end
    if key == "rf" then sim.rf = true end
    if key == "holyShield" then sim.holyShield = true end
    return sim
end

-- -----------------------------------------------------------------------------
-- Évaluation / evaluation
-- Renvoie la recommandation « maintenant », l'anticipation « ensuite » et les
-- alertes. Une recommandation porte : sort, raison, étape d'enchaînement,
-- confiance ("verified" = tout vérifié, "conditional" = à vérifier par le
-- joueur), éléments non vérifiables, sorts plus prioritaires écartés et
-- pourquoi, solutions de remplacement.
-- Returns the "now" recommendation, the "next" anticipation and alerts.
-- -----------------------------------------------------------------------------
local function pick(sit, st, onBar, skip, rejected)
    local SEQ = ns.Sequence
    -- Étape d'enchaînement attendue : prioritaire seulement si la règle de la
    -- situation pour ce sort est entièrement valide (conditions comprises) et
    -- si l'étape l'est aussi ; jamais de contournement du moteur central.
    -- Expected sequence step: first only if the flow's own rule fully passes
    -- (conditions included) and the step is valid; never bypasses the engine.
    if SEQ and not st.simulated then
        local key, reason, idx, n, def = SEQ.Expected(st, sit.id)
        if key and onBar[key] and key ~= skip and SEQ.StepValid(def, idx, st) then
            for _, rule in ipairs(sit.rules) do
                if rule[1] == key then
                    local v = E.Check(rule, st, onBar)
                    if v and v.ok then
                        if key == "judgement" and st.t.stunSrc == "assumed" and (def.steps[1] == "justice" or def.steps[1] == "repentance") then
                            local dup = false
                            for _, u in ipairs(v.unknowns) do if u == "étourdissement non confirmé" then dup = true end end
                            if not dup then v.unknowns[#v.unknowns + 1] = "étourdissement non confirmé" end
                        end
                        return makeRec(rule, v, { reason = reason, step = def.label, stepPos = idx .. "/" .. n, rejected = rejected })
                    end
                end
            end
        end
    end
    for _, r in ipairs(sit.rules) do
        if r[1] ~= skip then
            local v = E.Check(r, st, onBar)
            if v then
                if v.ok then return makeRec(r, v, { rejected = rejected }) end
                if v.loud and rejected and #rejected < 4 then
                    local dup = false
                    for _, x in ipairs(rejected) do if x.key == r[1] then dup = true end end
                    if not dup then rejected[#rejected + 1] = { key = r[1], why = v.why } end
                end
            end
        end
    end
    return nil
end

function E.Evaluate(sit, st)
    if not sit then return nil, nil, {} end
    local onBar = {}
    for _, k in ipairs(E.SlotsOf(sit)) do onBar[k] = true end
    local rejected = {}
    local now = pick(sit, st, onBar, nil, rejected)
    local nextR
    if now then
        local sim = E.Simulate(st, now.key)
        -- Enchaînement : l'étape suivante d'abord / sequence: following step first
        local SEQ = ns.Sequence
        local afterKey, afterReason, afterIdx, afterDef
        if SEQ and now.step then afterKey, afterReason, afterIdx, afterDef = SEQ.After() end
        if afterKey and onBar[afterKey] and SEQ.StepValid(afterDef, afterIdx, sim) then
            for _, r in ipairs(sit.rules) do
                if r[1] == afterKey then
                    local v = E.Check(r, sim, onBar)
                    if v and v.ok then nextR = makeRec(r, v, { reason = afterReason }); break end
                end
            end
        end
        nextR = nextR or pick(sit, sim, onBar, now.key, nil)
        if nextR then
            nextR.confidence = "anticipated"
            now.alternatives[1] = nextR.key
        end
    end
    -- Objectif des enchaînements terminés / goal of finished sequences
    if ns.Sequence and not st.simulated then pcall(ns.Sequence.CheckGoal, st) end
    local alerts = {}
    if sit.alerts then
        local ok, err = pcall(sit.alerts, st, alerts, now)
        if not ok and ns.Diag then ns.Diag.Error("alertes " .. sit.id, err) end
    end
    -- Tout ce qui est utile est hors de portée : le dire
    -- Everything useful is out of range: say so
    if not now and st.t.hostile then
        local out = 0
        for _, x in ipairs(rejected) do if x.why == "hors de portée" or x.why == "aucun ennemi au contact" then out = out + 1 end end
        if out > 0 and out == #rejected then alerts[#alerts + 1] = { "Hors de portée : rapproche-toi de la cible", key = "range" } end
    end
    -- Priorité des alertes : urgence d'abord (une alerte répétitive comme
    -- l'Épuration ne masque jamais une urgence). Tri stable.
    -- Alert priority: emergency first; stable sort.
    for i, a in ipairs(alerts) do a._i = i end
    table.sort(alerts, function(x, y)
        local px, py = x.prio or 6, y.prio or 6
        if px ~= py then return px < py end
        return x._i < y._i
    end)
    E.lastRejected = rejected
    return now, nextR, alerts
end

-- -----------------------------------------------------------------------------
-- Prochaines étapes de l'encadré (0.7.0) / upcoming steps for the panel
-- E.Plan : les n sorts suivants dans l'ordre probable. L'horloge simulée avance
--   d'une recharge globale par sort ; si rien n'est prêt, elle saute au premier
--   sort qui revient. wait = secondes avant de le lancer ; cd = il attend sa
--   propre recharge (seul cas où l'encadré écrit un chiffre). Prévision :
--   une condition que le jeu cache (« maybe ») n'est jamais annoncée.
-- E.ReadyList : les sorts lançables tout de suite, par priorité.
-- E.Plan: the next n spells in their likely order (simulated clock).
-- E.ReadyList: spells castable right now, by priority.
-- -----------------------------------------------------------------------------
E.PLAN_HORIZON = 15
local GCD = 1.5

local function onBarOf(sit)
    local t = {}
    for _, k in ipairs(E.SlotsOf(sit)) do t[k] = true end
    return t
end

function E.Plan(sit, st, now, nxt, n)
    local out = {}
    if not sit or not (st.t and st.t.hostile) or (n or 0) < 1 then return out end
    local onBar = onBarOf(sit)
    local avail = {}
    for k in pairs(onBar) do
        local c = cdOf(st, k)
        if c.state == "unknown" then avail[k] = math.huge
        else avail[k] = (c.state == "cooling") and math.max(0, c.remaining or 0) or 0 end
    end
    local clock, sim = 0, st
    local function cast(key)
        sim = E.Simulate(sim, key)
        local dur = ns.Tracker and ns.Tracker.CdDuration(key) or 0
        avail[key] = (dur > 1.6) and (clock + dur) or 0
        if key == "swift" then avail.judgement = clock end
        clock = clock + GCD
    end
    if now then cast(now.key) end
    if now and nxt and not nxt.maybe then
        out[1] = { key = nxt.key, wait = clock, cd = (avail[nxt.key] or 0) > 0 }
        cast(nxt.key)
    end
    while #out < n do
        -- Durée du sceau à cet instant / seal time left at that moment
        local probe = setmetatable({}, { __index = sim })
        probe.simulated, probe.cooling, probe.ready = true, {}, {}
        for k in pairs(onBar) do probe.ready[k] = true end
        if type(sim.sealLeft) == "number" then
            local since = (sim.sealSrc == "simulated") and GCD or clock
            probe.sealLeft = math.max(0, sim.sealLeft - since)
        end
        local best, bestAt
        for _, r in ipairs(sit.rules) do
            local at = avail[r[1]]
            if at and at < math.huge and not (bestAt and at >= bestAt and bestAt > clock) then
                local v = E.Check(r, probe, onBar)
                if v and v.ok and not v.maybe then
                    if at <= clock + 0.25 then best, bestAt = r[1], clock; break end
                    if not bestAt or at < bestAt then best, bestAt = r[1], at end
                end
            end
        end
        if not best or bestAt > E.PLAN_HORIZON then break end
        clock = bestAt
        out[#out + 1] = { key = best, wait = clock, cd = avail[best] > 0 }
        cast(best)
    end
    return out
end

function E.ReadyList(sit, st, now, n)
    local out, seen = {}, { [now and now.key or ""] = true }
    if not sit or not (st.t and st.t.hostile) then return out end
    local onBar = onBarOf(sit)
    for _, r in ipairs(sit.rules) do
        if #out >= (n or 0) then break end
        if not seen[r[1]] then
            local v = E.Check(r, st, onBar)
            if v and v.ok and not v.maybe then
                seen[r[1]] = true
                out[#out + 1] = { key = r[1], wait = 0 }
            end
        end
    end
    return out
end

-- Bénédiction et aura recommandées (une seule de chaque) / recommended blessing and aura
-- Vindicte : Puissance (Sagesse si mana < 30 %) ; aura de vindicte (la sainteté n'existe plus dans Forever).
-- Protection : Rois si appris, sinon Sagesse ; aura de vindicte (menace), sinon dévotion.
function E.Recommended(spec, st)
    local function first(list) for _, k in ipairs(list) do if S.Known(k) then return k end end end
    -- Mana inconnu : pas de bascule sur la Sagesse (rien de supposé)
    -- Unknown mana: no switch to Wisdom (nothing assumed)
    local mana = st and st.mana or 100
    local r = {}
    if spec == "prot" then
        r.blessing = first({ "kings", "bWisdom", "might" })
        r.aura = first({ "retAura", "devotion" })
    else
        r.blessing = (mana < 30) and first({ "bWisdom", "might" }) or first({ "might", "bWisdom", "kings" })
        r.aura = first({ "retAura", "devotion" })
    end
    return r
end

-- Rôle de chaque bouton utilitaire (info-bulle) / utility button roles (tooltip)
E.UTIL_ROLE = {
    might = "Bénédiction de puissance : puissance d'attaque. Celle à garder en Vindicte.",
    bWisdom = "Bénédiction de sagesse : regain de mana. À prendre à la place quand le mana manque.",
    kings = "Bénédiction des rois : +10 % à toutes les caractéristiques. La meilleure en Protection.",
    retAura = "Aura de vindicte : dégâts sacrés à qui te frappe. L'aura du tank (menace).",
    devotion = "Aura de dévotion : armure en plus, si tu prends trop de dégâts.",
    concentration = "Aura de concentration : sorts moins interrompus.",
    cleanse = "Épuration : retire un poison, une maladie ou un effet magique sur toi ; Maj + clic : sur l'allié ciblé.",
    bop = "Bénédiction de protection : immunité physique 10 s sur un allié (pas sur un combattant au corps à corps).",
    loh = "Imposition des mains : soin complet, vide ton mana. Longue recharge.",
    rf = "Fureur vertueuse : plus de menace avec les sorts sacrés. Toujours active en tank.",
}
function E.UtilityRole(key) return E.UTIL_ROLE[key] end

-- Boutons utilitaires à signaler : la bénédiction et l'aura recommandées
-- quand tu n'en as aucune, la Fureur vertueuse en Protection, et Épuration
-- quand un débuff que tu peux retirer est sur toi.
-- Utility buttons to flag: only the recommended blessing / aura when none is up.
function E.UtilityNeeds(spec, st)
    local need = {}
    local inList = {}
    for _, k in ipairs(SIT.UTILITY[spec] or {}) do inList[k] = true end
    local rec = E.Recommended(spec, st)
    if spec == "prot" and not st.rf and inList.rf then need.rf = true end
    if st.dispel and inList.cleanse then need.cleanse = true end
    if not st.aura and rec.aura and inList[rec.aura] then need[rec.aura] = true end
    if not st.blessing and rec.blessing and inList[rec.blessing] then need[rec.blessing] = true end
    return need
end

-- Spécialisation effective : réglage, sinon talents (Protection = onglet 2,
-- Vindicte = onglet 3), sinon Vindicte.
-- Effective spec: setting, else talents (Prot tab 2, Ret tab 3), else Ret.
local function tabPoints(i)
    if not GetTalentTabInfo then return 0 end
    local ok, _, _, c, _, e = pcall(GetTalentTabInfo, i)
    if not ok then return 0 end
    -- Selon le client, les points sont en 3e ou 5e position / position varies
    for _, v in ipairs({ c, e }) do if type(v) == "number" and v <= 61 then return v end end
    return 0
end

function E.DetectSpec()
    local prot, ret = tabPoints(2), tabPoints(3)
    E.talents = { prot = prot, ret = ret }
    if prot > 0 or ret > 0 then
        E.specSource = "talents"
        if prot > ret then return "prot" end
        return "ret"
    end
    -- Talents illisibles (vu sur Forever : 0/0) : sorts de talent connus
    -- Unreadable talents (seen on Forever: 0/0): known talent spells
    local p = (S.Known("holyShield") and 1 or 0) + (S.Known("bulwark") and 1 or 0) + (S.Known("swift") and 1 or 0)
    local r = (S.Known("command") and 1 or 0) + (S.Known("repentance") and 1 or 0)
    if p > r then E.specSource = "sorts"; return "prot" end
    if r > 0 then E.specSource = "sorts"; return "ret" end
    E.specSource = "défaut"
    return "ret"
end

function E.Spec()
    local pref = ns.db and ns.db.spec or "auto"
    local spec = (pref == "ret" or pref == "prot") and pref or E.DetectSpec()
    if E.lastSpec and E.lastSpec ~= spec then ns.Fire("SPEC_CHANGED", spec) end
    E.lastSpec = spec
    return spec
end
