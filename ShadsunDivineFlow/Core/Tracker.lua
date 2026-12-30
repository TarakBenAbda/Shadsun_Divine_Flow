-- =============================================================================
-- Shadsun Divine Flow — Core/Tracker.lua
-- Auteur : Tarak Ben Abda – décembre 2026
-- FR : Suivi de l'état quand le jeu cache les valeurs en combat (valeurs
--      secrètes) : noms, charges et durées des auras, recharges des sorts.
--      Trois sources restent lisibles en combat :
--        1. les sorts que tu lances (UNIT_SPELLCAST_SUCCEEDED, identifiant du
--           sort) : sceau actif, recharges, debuffs posés par tes Jugements ;
--        2. le numéro d'instance de chaque aura (auraInstanceID, jamais secret) :
--           une aura lue hors combat reste reconnue en combat ;
--        3. la recharge de base des sorts (GetSpellBaseCooldown) et les durées
--           apprises hors combat (mémorisées par personnage).
--      Rappel WoW Forever : le Jugement ne consomme plus le sceau ; un sceau
--      dure 30 s (durée réelle apprise dès qu'elle est lisible).
--      Lecture seule : rien n'est lancé ici.
-- EN : State tracking when the client hides values in combat (secret values).
--      Uses your own casts, aura instance IDs (never secret) and base / learned
--      cooldowns and durations. Read-only.
-- =============================================================================
local _, ns = ...
local U = ns.U
local S = ns.Spells
local T = {}
ns.Tracker = T

T.casts = {}        -- clé → heure du dernier lancement / key → last cast time
T.cdStart = {}      -- clé → début de recharge suivie / tracked cooldown start
T.inst = {}         -- auraInstanceID → aura connue / known aura
T.prev = {}         -- instances vues au dernier relevé / instances seen last scan
T.debuff = {}       -- jotc / jow / stun → { at, dur }
T.hidden = {}       -- dernières valeurs cachées constatées / last hidden values seen
T.history = {}      -- derniers sorts suivis (diagnostic) / last tracked casts
T.auraIds = {}      -- numéros des auras présentes sur toi (événements) / your aura instance IDs

-- Durées par défaut (secondes), remplacées par celles apprises en jeu.
-- Default durations (seconds), replaced by values learned in game.
T.DEFAULT_DUR = { command = 30, righteousness = 30, crusader = 30, wisdom = 30, light = 30, justiceSeal = 30, fury = 30,
    holyShield = 10, divProt = 8, bubble = 12, bulwark = 8 }
-- Recharges de secours si le jeu cache la recharge et qu'aucune n'a été apprise.
-- Valeurs de WoW Forever 1.60.1 ; sources et statut dans docs/WOW_FOREVER_MECHANICS.md.
-- Jugement rapide et Marteau du vertueux : aucune source, pas de valeur inventée.
-- Fallback cooldowns (Forever 1.60.1), used only when hidden and not learned.
-- No made-up value for Swift Judgement and Hammer of the Righteous.
T.DEFAULT_CD = { judgement = 10, strike = 12, consecration = 8, wrath = 6, exorcism = 15, holyWrath = 60,
    holyShock = 10, holyShield = 10, justice = 60, repentance = 60, bulwark = 300,
    bubble = 300, divProt = 300, loh = 1200, bop = 300, favor = 120 }
-- Statut de chaque valeur : "confirmed" (Blizzard) ou "unverified"
-- Sorts qui ont une recharge propre sans valeur publiée (0.5.2)
T.UNKNOWN_CD = { swift = true, hotr = true }
T.DEFAULT_CD_STATUS = { holyShock = "confirmed", loh = "confirmed", judgement = "confirmed" }
-- Debuffs posés par le Jugement selon le sceau / debuffs applied by Judgement per seal
local JUDGE_DEBUFF = { crusader = "jotc", wisdom = "jow" }
-- Durée des debuffs de Jugement : 40 s sur Forever (non vérifiée, bêta) ;
-- remplacée par la durée lue sur la cible dès qu'elle est lisible.
-- Judgement debuff duration: 40 s on Forever (unverified), replaced when read.
T.JUDGE_DUR = 40
local STUN = { justice = 3, repentance = 6 }
-- Sorts qui donnent Longanimité (toi seulement) / spells giving you Forbearance
-- Rempart de templier : selon Warcraft Tavern (non vérifié en jeu).
T.FORBEARANCE = { bubble = true, divProt = true, bulwark = true }
T.FORBEARANCE_DUR = 60
-- Défensifs actifs suivis par leur lancement / defensives tracked from casts
T.DEFENSIVES = { bubble = true, divProt = true, bulwark = true }
-- Sorts qui laissent un effet sur toi / spells leaving an effect on you
T.SELF = { command = 1, righteousness = 1, crusader = 1, wisdom = 1, light = 1, justiceSeal = 1, fury = 1,
    holyShield = 1, rf = 1, might = 1, bWisdom = 1, kings = 1, retAura = 1, devotion = 1,
    concentration = 1, bubble = 1, divProt = 1, bulwark = 1 }

local function learned()
    local db = ns.db
    if not db then return { cd = {}, dur = {} } end
    db.learned = type(db.learned) == "table" and db.learned or {}
    db.learned.cd = type(db.learned.cd) == "table" and db.learned.cd or {}
    db.learned.dur = type(db.learned.dur) == "table" and db.learned.dur or {}
    return db.learned
end

-- -----------------------------------------------------------------------------
-- Correspondance nom / identifiant → clé du catalogue
-- Name / spell ID → catalogue key
-- -----------------------------------------------------------------------------
T.byName, T.byId = {}, {}
function T.Index()
    wipe(T.byName); wipe(T.byId)
    for key, e in pairs(S.CATALOG) do
        T.byName[U.Norm(S.Name(key))] = key
        if e.en then T.byName[U.Norm(e.en)] = T.byName[U.Norm(e.en)] or key end
        if e.fr then T.byName[U.Norm(e.fr)] = T.byName[U.Norm(e.fr)] or key end
        if e.id then T.byId[e.id] = key end
    end
    for id, name in pairs(S.bookIds) do
        local k = T.byName[U.Norm(name)]
        if k then T.byId[id] = k end
    end
    local ok, err = pcall(T.CheckSignature)
    if not ok and ns.Diag then ns.Diag.Error("signature", err) end
end

function T.KeyOfName(name)
    if type(name) ~= "string" then return nil end
    return T.byName[U.Norm(name)]
end

function T.KeyOfSpell(spellId)
    spellId = U.Plain(spellId)
    if spellId == nil then return nil end
    local k = T.byId[spellId]
    if k then return k end
    local name = S.Info(spellId)
    k = T.KeyOfName(name)
    if k then T.byId[spellId] = k end
    return k
end

-- -----------------------------------------------------------------------------
-- Durées et recharges / durations and cooldowns
-- -----------------------------------------------------------------------------
function T.Duration(key)
    local d = learned().dur[key]
    if type(d) == "number" and d > 0 then return d end
    return T.DEFAULT_DUR[key] or 0
end

function T.LearnDuration(key, dur)
    dur = tonumber(dur)
    if key and dur and dur > 0 and dur < 7200 then learned().dur[key] = dur end
end

-- Durée de recharge et sa provenance : "learned" (vue en jeu pour tes talents
-- actuels), "base" (GetSpellBaseCooldown, sans les talents), "default"
-- (valeur documentée), "none" (inconnue). / Cooldown duration and provenance.
function T.CdDuration(key)
    local c = learned().cd[key]
    if type(c) == "number" and c > 1.6 then return c, "learned" end
    local e = S.CATALOG[key]
    if e and e.id and GetSpellBaseCooldown then
        local ok, ms = pcall(GetSpellBaseCooldown, e.id)
        ms = ok and tonumber(U.Plain(ms)) or nil
        if ms and ms > 1600 then return ms / 1000, "base" end
    end
    local d = T.DEFAULT_CD[key]
    if d then return d, "default" end
    return 0, "none"
end

-- Signature de ce qui change les recharges et durées : version du jeu, sorts
-- connus, rangs de talents lisibles. Changée → données apprises effacées
-- (l'identifiant de l'écho est gardé). / Build signature; learned data wiped
-- when it changes (echo ID kept).
function T.Signature()
    local parts = {}
    if GetBuildInfo then
        local ok, v, b = pcall(GetBuildInfo)
        if ok then parts[#parts + 1] = tostring(U.Plain(v)) .. "/" .. tostring(U.Plain(b)) end
    end
    local keys = {}
    for k in pairs(S.CATALOG) do if S.Known(k) then keys[#keys + 1] = k end end
    table.sort(keys)
    parts[#parts + 1] = table.concat(keys, ",")
    local tal = {}
    if GetNumTalents and GetTalentInfo then
        for tab = 1, 3 do
            local okN, n = pcall(GetNumTalents, tab)
            n = okN and tonumber(U.Plain(n)) or 0
            for i = 1, n do
                local ok, name, _, _, _, rank = pcall(GetTalentInfo, tab, i)
                rank = ok and tonumber(U.Plain(rank)) or 0
                if rank > 0 then tal[#tal + 1] = tab .. "." .. i .. "=" .. rank end
            end
        end
    end
    parts[#parts + 1] = table.concat(tal, ",")
    -- Courroux descellé (talent passif, hors catalogue) / passive talent
    local uid = S.EFFECTS.unsealed and S.EFFECTS.unsealed.id
    if uid and IsPlayerSpell then
        local ok, v = pcall(IsPlayerSpell, uid)
        parts[#parts + 1] = (ok and U.Plain(v)) and "uw" or "-"
    end
    return table.concat(parts, "|")
end

-- Compare la signature : première fois (migration 0.4.7) → adoptée sans
-- effacer ; différente → recharges et durées apprises effacées.
-- First time (0.4.7 migration): adopted as is; different: learned data wiped.
function T.CheckSignature()
    local l = learned()
    local sig = T.Signature()
    if l.sig == nil then l.sig = sig; return false end
    if l.sig == sig then return false end
    -- 0.5.0-rc.2 : données gardées par signature (double spécialisation :
    -- celles de l'autre spécialisation reviennent au changement suivant).
    -- Data kept per signature (dual spec: restored when switching back).
    l.sets = type(l.sets) == "table" and l.sets or {}
    l.seq = (tonumber(l.seq) or 0) + 1
    l.sets[l.sig] = { cd = l.cd, dur = l.dur, echoId = l.echoId, echoName = l.echoName, seq = l.seq }
    local saved = l.sets[sig]
    l.sets[sig] = nil
    l.sig = sig
    if saved then
        l.cd, l.dur = type(saved.cd) == "table" and saved.cd or {}, type(saved.dur) == "table" and saved.dur or {}
        l.echoId, l.echoName = saved.echoId, saved.echoName
        T.echoSeenAt = nil
        T.restored = (T.restored or 0) + 1
        if ns.Recorder then ns.Recorder.Log("data", "Données apprises de cette configuration retrouvées") end
    else
        l.cd, l.dur, l.echoId, l.echoName = {}, {}, nil, nil
        T.echoSeenAt = nil
        T.invalidated = (T.invalidated or 0) + 1
        if ns.Recorder then ns.Recorder.Log("data", "Données apprises effacées : sorts ou talents changés") end
    end
    -- 4 configurations gardées au plus / at most 4 kept
    local n, oldest, oldKey = 0, math.huge, nil
    for k, v in pairs(l.sets) do
        n = n + 1
        local q = type(v) == "table" and tonumber(v.seq) or 0
        if q < oldest then oldest, oldKey = q, k end
    end
    if n > 4 and oldKey then l.sets[oldKey] = nil end
    return true
end

function T.LearnCooldown(key, dur)
    dur = tonumber(dur)
    if key and dur and dur > 1.6 and dur < 7200 then learned().cd[key] = dur end
end

-- Recharge suivie restante / remaining tracked cooldown
function T.Remaining(key, now)
    local start = T.cdStart[key]
    if not start then return 0 end
    local rem = start + (T.CdDuration(key)) - (now or GetTime())
    if rem <= 0 then T.cdStart[key] = nil; return 0 end
    return rem
end

-- Recharge suivie pour l'affichage (début, durée) / tracked cooldown for display
function T.Cooldown(key, now)
    if T.Remaining(key, now) <= 0 then return 0, 0 end
    return T.cdStart[key], (T.CdDuration(key))
end

-- -----------------------------------------------------------------------------
-- Sorts lancés / casts
-- -----------------------------------------------------------------------------
function T.Seal(now)
    if not T.seal then return nil end
    if T.sealExp and T.sealExp > 0 and (now or GetTime()) > T.sealExp then
        -- Fin estimée dépassée : gardée pour ne pas repartir à +30 s au relevé
        -- suivant (0.5.0-rc.2). / Kept so the next scan does not restart it.
        T.sealLast = { key = T.seal, exp = T.sealExp, castAt = T.casts[T.seal] }
        T.seal, T.sealExp, T.sealInst = nil, nil, nil
    end
    return T.seal, T.sealExp
end

T.uncertain = {}   -- clé → lancement attribué sans certitude / uncertain attribution
function T.OnCast(key, now, uncertain)
    if not key then return end
    now = now or GetTime()
    T.casts[key] = now
    T.uncertain[key] = uncertain and now or nil
    T.history[#T.history + 1] = string.format("%.1f %s", now, key)
    if #T.history > 8 then table.remove(T.history, 1) end
    if T.CdDuration(key) > 1.6 then T.cdStart[key] = now end
    -- 0.5.0-rc.4 : identité incertaine → seule la recharge est estimée (et
    -- marquée « lancement non confirmé ») ; aucun effet n'est supposé : pas de
    -- sceau, de debuff, de défensif, de Longanimité, d'enchaînement.
    -- Uncertain identity: only the cooldown is estimated; no effect assumed.
    if uncertain then
        if ns.Recorder then ns.Recorder.Log("cast", "Lancé (identité incertaine) : %s", key) end
        if ns.Sequence and ns.Sequence.OnUncertain then ns.Sequence.OnUncertain(key) end
        return
    end
    -- Jugement rapide : termine la recharge du Jugement (confirmé, Forever)
    -- Swift Judgement finishes Judgement's cooldown
    if key == "swift" then T.cdStart.judgement = nil end
    local e = S.CATALOG[key]
    if e and e.seal then
        local dur = T.Duration(key)
        T.seal, T.sealExp, T.sealInst = key, (dur > 0) and (now + dur) or 0, nil
        T.sealSrc = "cast"
    end
    -- Visait un autre ennemi : la recharge et la Longanimité comptent, mais
    -- rien n'est posé sur ta cible et l'enchaînement n'avance pas.
    -- Aimed at another enemy: nothing on your target, the sequence waits.
    local off = T.offSent[key] and (now - T.offSent[key]) < 3
    T.offSent[key] = nil
    if off then
        if ns.Recorder then ns.Recorder.Log("cast", "Lancé sur un autre ennemi (au survol) : %s", key) end
        return
    end
    if key == "judgement" then
        local seal = T.Seal(now)
        local d = seal and JUDGE_DEBUFF[seal]
        if d then T.debuff[d] = { at = now, dur = T.DebuffDuration(d), src = "cast" } end
    end
    -- Étourdissement : lancé avec succès ne veut pas dire qu'il a pris
    -- (cible insensible, résistance) → « supposé », jamais « confirmé ».
    -- Stun: a successful cast does not prove the stun landed → "assumed".
    if STUN[key] then T.debuff.stun = { at = now, dur = STUN[key], src = "assumed" } end
    if T.FORBEARANCE[key] then T.forbearanceAt = now end
    if T.SELF[key] then
        T.pending = { key = key, at = now }
        -- Effet déjà connu par son instance : la durée repart / known instance: duration restarts
        local dur = T.Duration(key)
        for _, a in pairs(T.inst) do
            if a.key == key and dur > 0 then a.expires, a.duration = now + dur, dur end
        end
    end
    if ns.Sequence then ns.Sequence.OnCast(key, now) end
    if ns.Recorder then ns.Recorder.Log("cast", "Lancé (confirmé) : %s", key) end
end

-- Durée d'un debuff de Jugement : apprise sur la cible, sinon 40 s (non vérifiée)
-- Judgement debuff duration: learned on the target, else 40 s (unverified)
function T.DebuffDuration(name)
    local d = learned().dur["debuff:" .. name]
    if type(d) == "number" and d > 0 then return d end
    return T.JUDGE_DUR
end

-- Debuff posé par tes sorts sur la cible actuelle / debuff applied on the current target
function T.Debuff(name, now)
    local d = T.debuff[name]
    if not d then return false end
    if (now or GetTime()) - d.at > d.dur then T.debuff[name] = nil; return false end
    return true, d.src
end

-- Longanimité suivie depuis tes lancements (60 s, non vérifiée sur Forever)
-- Forbearance tracked from your casts
function T.Forbearance(now)
    local at = T.forbearanceAt
    if not at then return false end
    if (now or GetTime()) - at > T.FORBEARANCE_DUR then T.forbearanceAt = nil; return false end
    return true
end

-- Défensif actif d'après son lancement et sa durée / defensive active from its cast
T.voided = {}      -- clé → lancement démenti par une lecture fiable / cast voided by a reliable read
function T.Void(key) T.voided[key] = T.casts[key] end

function T.Active(key, now)
    local at = T.casts[key]
    if not at then return false end
    if T.voided[key] and T.voided[key] == at then return false end
    if T.uncertain[key] and T.uncertain[key] == at then return false end
    local dur = T.Duration(key)
    return dur > 0 and ((now or GetTime()) - at) < dur
end

-- Remise à zéro de l'état lié au combat / combat state reset
function T.ResetCombat(reason)
    wipe(T.debuff)
    T.attempt = nil
    if ns.Sequence then ns.Sequence.Reset(reason) end
end

-- -----------------------------------------------------------------------------
-- Auras par numéro d'instance / auras by instance ID
-- -----------------------------------------------------------------------------
-- Aura lue en clair : mémorisée (et sa durée apprise).
-- Plainly read aura: remembered (and its duration learned).
function T.Remember(instance, a)
    if T.IsEchoName(a.name) then
        if not a.countHidden then T.EchoPlain(instance, a.count, a.spellId, a.name)
        else
            -- Nombre caché : identifiant appris ; nouvelle instance = nombre inconnu
            -- Hidden count: ID learned; new instance = unknown count
            local l = learned()
            if a.spellId then l.echoId = a.spellId end
            l.echoName = a.name
            if instance and T.echo.inst ~= instance then
                T.echo.inst, T.echo.count, T.echo.source, T.echo.at, T.echo.conf = instance, 1, "none", GetTime(), "minimum"
            end
        end
    end
    local key = T.KeyOfName(a.name)
    a.key = key
    if instance then T.inst[instance] = a end
    if key and a.duration and a.duration > 0 then T.LearnDuration(key, a.duration) end
    local e = key and S.CATALOG[key]
    if e and e.seal then
        -- Fin inconnue (le jeu ne la donne pas toujours) : durée apprise depuis
        -- maintenant, jamais « permanent » — sinon l'expiration en combat
        -- passait inaperçue (vu en 0.4.6). / Unknown end: learned duration from
        -- now, never "permanent" (expiry went unnoticed in combat).
        -- 0.5.0 : une estimation n'est jamais repoussée par un nouveau relevé
        -- (en 0.4.7, une estimation dépassée repartait à +30 s : sceau
        -- prolongé à tort). Seuls une fin lue en clair ou un lancement la changent.
        -- 0.5.0: an estimate is never pushed back by a later scan; only a
        -- plainly read end or a new cast changes it.
        local exp = (a.expires and a.expires > 0) and a.expires or nil
        local src = exp and "read" or nil
        if not exp then
            local dur = T.Duration(key)
            local last = T.sealLast
            if T.seal == key and T.sealExp and T.sealExp > 0 then exp, src = T.sealExp, T.sealSrc or "estimated"
            elseif last and last.key == key and T.casts[key] == last.castAt then
                -- Même sceau, aucun nouveau lancement : l'estimation reste dépassée
                exp, src = last.exp, "expired-estimate"
            elseif dur > 0 then exp, src = GetTime() + dur, "estimated" end
        end
        T.seal, T.sealExp, T.sealInst, T.sealSrc = key, exp or 0, instance, src or "estimated"
    end
end

-- Aura au nom caché : retrouvée par son instance, ou associée au sort que tu
-- viens de lancer si c'est la seule nouvelle aura.
-- Aura with a hidden name: found by instance, or matched to the spell you just
-- cast when it is the only new aura.
function T.Recall(instance, isNew, newCount, now)
    if not instance then return nil end
    local a = T.inst[instance]
    if a then
        -- Sceau suivi retrouvé par son instance : sa disparition sera vue
        -- Tracked seal found by instance: its removal will be noticed
        if a.key and a.key == T.seal and S.CATALOG[a.key] and S.CATALOG[a.key].seal then T.sealInst = instance end
        return a
    end
    local p = T.pending
    if isNew and newCount == 1 and p and (now - p.at) <= 1.5 then
        local dur = T.Duration(p.key)
        a = { name = S.Name(p.key), norm = U.Norm(S.Name(p.key)), icon = S.Icon(p.key), count = 0, key = p.key,
              duration = dur, expires = dur > 0 and (p.at + dur) or 0, recalled = true }
        T.inst[instance] = a
        T.pending = nil
        if S.CATALOG[p.key] and S.CATALOG[p.key].seal then T.sealInst = instance end
        return a
    end
    return nil
end

-- Fin du relevé de tes auras : oublie les instances disparues ; un sceau dont
-- l'instance a disparu sans nouveau lancement est terminé.
-- End of your aura scan: forget vanished instances; a seal whose instance
-- vanished without a new cast is over.
function T.EndScan(seen)
    for id in pairs(T.inst) do if not seen[id] then T.inst[id] = nil end end
    if T.sealInst and not seen[T.sealInst] then T.seal, T.sealExp, T.sealInst = nil, nil, nil end
    T.prev = seen
end

-- -----------------------------------------------------------------------------
-- Échos d'autorité (Courroux descellé) : chaque coup de mêlée stocke une copie
-- du sceau actif (15 s, 3 au plus) ; un coup sous un autre sceau les consomme
-- toutes. En combat, le nombre est caché sur le client du joueur.
-- 0.5.0 : aucune charge n'est inventée. Preuves acceptées :
--   - nombre lu en clair → « confirmé » ;
--   - apparition de l'aura (nouvelle instance) → « au moins 1 » ;
--   - mise à jour sans nombre lisible → « au moins » le dernier nombre connu
--     (en 0.4.7 : +1 par mise à jour, faux pour un simple rafraîchissement) ;
--   - disparition de l'instance → 0 confirmé (consommation ou expiration).
-- Machine d'état (T.EchoState) : inactive, building, ready, unknown,
-- releasing, consumed, consumeUnknown.
-- Echoes of Command (Unsealed Wrath). No stack is ever made up; accepted
-- proofs: plain count, new instance (>= 1), update (>= last known), removal (0).
-- -----------------------------------------------------------------------------
T.echo = { inst = nil, count = 0, at = 0, source = "none", conf = "none" }
-- Trace des événements d'aura et des échos pendant les combats (diagnostic)
-- Aura event and echo trace during fights (diagnostic)
T.auraStats = { events = 0, combat = 0, added = 0, updated = 0, removed = 0, unreadable = 0, found = 0 }
T.echoLog = {}
-- Talent Courroux descellé connu ? (sort du talent, ou écho déjà vu)
-- Unsealed Wrath known? (talent spell, or an echo already seen)
-- 0.5.0-rc.3 : état du talent, sans tenir un ancien identifiant pour preuve
--   confirmed : IsPlayerSpell vrai, ou écho lu en clair depuis le chargement
--               dans la configuration actuelle ;
--   absent    : IsPlayerSpell répond faux (en clair) ;
--   possible  : IsPlayerSpell illisible ou absent, identifiant d'écho appris ;
--   unknown   : rien de vérifiable.
-- Talent state; an old learned echo ID is never proof by itself.
function T.UnsealedState()
    local id = S.EFFECTS.unsealed and S.EFFECTS.unsealed.id
    if id and IsPlayerSpell then
        local ok, v = pcall(IsPlayerSpell, id)
        if ok then v = U.Plain(v) else v = nil end
        if v == true then return "confirmed" end
        if v == false then return "absent" end
    end
    if T.echoSeenAt then return "confirmed" end
    if learned().echoId ~= nil then return "possible" end
    return "unknown"
end

function T.HasUnsealed()
    local s_ = T.UnsealedState()
    return s_ == "confirmed" or s_ == "possible"
end

-- Durée d'un coup de l'arme principale (secours 3 s) / main-hand swing time
function T.Swing()
    if UnitAttackSpeed then
        local ok, mh = pcall(UnitAttackSpeed, "player")
        mh = ok and tonumber(U.Plain(mh)) or nil
        if mh and mh > 0.5 and mh < 6 then return mh end
    end
    return 3
end

-- Pas d'estimation : en 0.3.10, une aura nouvelle sous Autorité était prise
-- pour l'écho ; débuffs et effets d'arme faussaient le compte (vu en jeu).
-- No guessing: a new aura under Command was taken for the echo in 0.3.10.
local function logEcho(what)
    local e = T.echo
    T.echoLog[#T.echoLog + 1] = string.format("%.1f %s=%d", GetTime(), what, e.count)
    if #T.echoLog > 12 then table.remove(T.echoLog, 1) end
end
T.ECHO_MAX, T.ECHO_DUR = 3, 15

-- Noms possibles de l'écho (langue du client, apprise, anglais, français)
-- Possible echo names (client language, learned, English, French)
function T.EchoNames()
    local out, seen = {}, {}
    local function add(n) if type(n) == "string" and n ~= "" and not seen[n] then seen[n] = true; out[#out + 1] = n end end
    local l = learned()
    if l.echoId then add(S.Info(l.echoId)) end
    add(l.echoName)
    local e = S.EFFECTS.echoCommand
    add(e.en); add(e.fr)
    return out
end

function T.IsEchoName(name)
    if type(name) ~= "string" then return false end
    local n = U.Norm(name)
    for _, v in ipairs(T.EchoNames()) do if U.Norm(v) == n then return true end end
    return false
end

-- Écho lu en clair : identifiant et nom appris, nombre exact.
-- Plainly read echo: ID and name learned, exact count.
function T.EchoPlain(instance, count, spellId, name)
    local l = learned()
    if spellId then l.echoId = spellId end
    if name then l.echoName = name end
    T.echo.inst = instance or T.echo.inst
    T.echo.count = math.min(T.ECHO_MAX, math.max(0, tonumber(count) or 0))
    T.echo.at, T.echo.source, T.echo.conf = GetTime(), "read", "confirmed"
end

-- Instance actuelle de l'écho (données brutes, champs possiblement cachés)
-- Current echo instance (raw data, fields possibly hidden)
function T.FindEcho()
    local CU = C_UnitAuras
    if not CU then return nil end
    local l = learned()
    -- T.findOk : le jeu a-t-il répondu (même « aucun écho ») ? Sinon un nouvel
    -- écho passerait inaperçu. T.findOk: did the client answer at all?
    T.findOk = false
    if l.echoId and CU.GetPlayerAuraBySpellID then
        local ok, a = pcall(CU.GetPlayerAuraBySpellID, l.echoId)
        if ok then T.findOk = true end
        if ok and type(a) == "table" then return U.Plain(a.auraInstanceID), a end
    end
    if CU.GetAuraDataBySpellName then
        for _, n in ipairs(T.EchoNames()) do
            local ok, a = pcall(CU.GetAuraDataBySpellName, "player", n, "HELPFUL")
            if ok then T.findOk = true end
            if ok and type(a) == "table" then return U.Plain(a.auraInstanceID), a end
        end
    end
    return nil
end

local function contains(list, v)
    if type(list) ~= "table" or v == nil then return false end
    for _, x in ipairs(list) do if U.Plain(x) == v then return true end end
    return false
end

-- Nombre lisible d'une aura brute, sinon nil / readable count of a raw aura
local function plainCount(a)
    local c = a and U.Plain(a.applications)
    return type(c) == "number" and c or nil
end

-- Lecture prudente d'un champ de l'événement : en combat, certains champs
-- sont cachés (isFullUpdate, vu en jeu en 0.3.8) ; tout test direct
-- échouerait. Valeur cachée ou illisible → nil.
-- Careful field read: some event fields are secret in combat → nil.
local function field(t, k)
    if type(t) ~= "table" then return nil end
    local ok, v = pcall(function() return t[k] end)
    if not ok then return nil end
    return U.Plain(v)
end

local function idsOf(list)
    local out = {}
    if type(list) ~= "table" then return out end
    pcall(function()
        for _, x in ipairs(list) do
            local v = U.Plain(type(x) == "table" and field(x, "auraInstanceID") or x)
            if v ~= nil then out[#out + 1] = v end
        end
    end)
    return out
end

local function has(ids, v)
    for _, x in ipairs(ids) do if x == v then return true end end
    return false
end

local function resync(e, now)
    local inst, a = T.FindEcho()
    if inst then
        e.inst, e.at = inst, now
        local c = plainCount(a)
        if c then e.count, e.source, e.conf = c, "read", "confirmed" end
    elseif T.findOk then
        e.inst, e.count, e.conf = nil, 0, "unknown"
    end
end

-- Retrait observé de l'aura de l'écho : la cause est déduite sans jamais
-- affirmer qu'un coup a touché (0.5.0-rc.2) :
--   expired          : retrait à la fin lue de l'aura, ou 15 s après la
--                      dernière mise à jour vue (expiration naturelle) ;
--   consumed         : retrait AVANT la fin lue de l'aura, pendant une
--                      libération (seule une consommation retire les échos
--                      plus tôt d'après le talent) ;
--   consumedAssumed  : retrait tôt pendant une libération, fin non lue ;
--   disappeared      : retrait sans libération en cours.
-- Echo aura removal: cause deduced, never claiming a hit landed.
local function gone(e, now)
    local cause
    if e.exp then
        cause = (now < e.exp - 1) and "early-known" or "expired"
    elseif now - (e.at or now) >= T.ECHO_DUR - 0.5 then
        cause = "expired"
    else
        cause = "early-unknown"
    end
    local r = T.release
    local result
    if cause == "expired" then result = "expired"
    elseif r and not r.done then result = (cause == "early-known") and "consumed" or "consumedAssumed"
    else result = "disappeared" end
    T.echoGone = { cause = result, at = now }
    if r and not r.done then r.done, r.doneAt = result, now end
    if ns.Recorder then ns.Recorder.Log("echo", "Écho retiré : %s", result) end
end

function T.OnUnitAura(unitTarget, info)
    if U.Plain(unitTarget) ~= "player" then return end
    local e = T.echo
    local now = GetTime()
    if type(info) ~= "table" or field(info, "isFullUpdate") == true then return resync(e, now) end
    local removed = idsOf(field(info, "removedAuraInstanceIDs"))
    local added = idsOf(field(info, "addedAuras"))
    local updated = idsOf(field(info, "updatedAuraInstanceIDs"))
    for _, id in ipairs(added) do T.auraIds[id] = true end
    for _, id in ipairs(removed) do T.auraIds[id] = nil end
    local st = T.auraStats
    st.events = st.events + 1
    if InCombatLockdown and InCombatLockdown() then st.combat = st.combat + 1 end
    st.added, st.updated, st.removed = st.added + #added, st.updated + #updated, st.removed + #removed
    if #added + #updated + #removed == 0 then st.unreadable = st.unreadable + 1 end
    local before, beforeConf = e.count, e.conf
    if e.inst and has(removed, e.inst) then
        gone(e, now)
        e.inst, e.count, e.at, e.conf, e.source, e.exp = nil, 0, now, "confirmed", "events", nil
    end
    if #added > 0 then
        local inst, a = T.FindEcho()
        if inst then st.found = st.found + 1 end
        if inst and has(added, inst) then
            local c = plainCount(a)
            e.inst, e.at, e.source = inst, now, "events"
            local x = a and U.Plain(a.expirationTime)
            e.exp = (type(x) == "number" and x > 0) and x or nil
            if c then e.count, e.conf = c, "confirmed" else e.count, e.conf = 1, "minimum" end
        end
    end
    if e.inst and has(updated, e.inst) then
        local _, a = T.FindEcho()
        local c = plainCount(a)
        if c then e.count, e.conf = c, "confirmed"
        else e.count, e.conf = math.max(1, e.count or 0), "minimum" end
        -- Fin relue si lisible, sinon inconnue (une charge en plus peut la repousser)
        local x = a and U.Plain(a.expirationTime)
        e.exp = (type(x) == "number" and x > 0) and x or nil
        e.at, e.source = now, "events"
    end
    if e.count ~= before or e.conf ~= beforeConf then logEcho(e.source) end
end

-- Nombre d'échos et sa fiabilité : nombre (ou nil) et "confirmed",
-- "minimum" (au moins ce nombre), "unknown" ou "none".
-- Echo count and reliability.
function T.EchoCount(now)
    local e = T.echo
    now = now or GetTime()
    -- Plus de mise à jour depuis 15 s : l'aura a expiré si elle n'a pas été
    -- vue disparaître → nombre inconnu, pas zéro confirmé.
    if (e.count or 0) > 0 and now - e.at > T.ECHO_DUR + 0.5 then e.count, e.inst, e.conf = 0, nil, "unknown" end
    if e.source == "none" and e.conf ~= "minimum" then return nil, "none" end
    if e.conf == "unknown" then return nil, "unknown" end
    return e.count, e.conf
end

-- Passage en Piété avec des échos à libérer / switch to Righteousness to release
function T.StartRelease(now)
    T.release = { at = now or GetTime(), inst = T.echo.inst }
    if ns.Recorder then ns.Recorder.Log("echo", "Piété lancée : libération des échos en attente") end
end

-- État de Courroux descellé / Unsealed Wrath state
--   inactive, building, ready (3 confirmés), unknown, releasing,
--   consumed, consumeUnknown
function T.EchoState(now, seal)
    now = now or GetTime()
    if not T.HasUnsealed() then return "inactive" end
    local r = T.release
    if r then
        if seal ~= "righteousness" then T.release = nil
        elseif r.done == "consumed" or r.done == "consumedAssumed" or r.done == "expired" then return r.done
        elseif r.done == "disappeared" then return "consumedAssumed"
        elseif not r.inst then
            -- Écho non suivi : on attend d'abord le temps d'un coup d'arme (pour
            -- laisser frapper, jamais comme preuve), puis vérification visuelle.
            -- Untracked echo: wait one swing (timing only, never proof), then check.
            if now - r.at < T.Swing() + 0.5 then return "releasing" end
            return "consumeUnknown"
        elseif now - r.at > T.ECHO_DUR + 1 then return "consumeUnknown"
        else return "releasing" end
    end
    local n, conf = T.EchoCount(now)
    if conf == "confirmed" and n and n >= T.ECHO_MAX then return "ready" end
    if conf == "confirmed" or conf == "minimum" then return "building" end
    return "unknown"
end

-- -----------------------------------------------------------------------------
-- Événements / events
-- Tentative ≠ réussite : une tentative vient d'un clic (barre Divine Flow,
-- barres du jeu par UseAction, macros, CastSpellByName / ByID) ou de
-- UNIT_SPELLCAST_SENT ; seule UNIT_SPELLCAST_SUCCEEDED confirme un lancement.
-- Un échec (FAILED, INTERRUPTED) efface la tentative. Les fonctions du jeu
-- sont observées avec hooksecurefunc (lecture seule, aucune action).
-- Attempt is not success: attempts come from clicks (any bar, macros) or
-- UNIT_SPELLCAST_SENT; only SUCCEEDED confirms. Failures clear attempts.
-- -----------------------------------------------------------------------------
T.ATTEMPT_WINDOW = 1.5
T.castStats = { attempts = 0, success = 0, failed = 0, secretIds = 0, fromAttempt = 0, uncertain = 0 }
-- 0.5.0-rc.3 : plusieurs tentatives en attente (lancements rapprochés),
-- chacune avec son GUID quand il est lisible. Une tentative sans GUID ne
-- remplace jamais une tentative du même sort qui en a un. Une association
-- sans GUID des deux côtés n'est jamais certaine.
-- Several pending attempts, each with its GUID when readable; a GUID-less
-- attempt never replaces one with a GUID; association without matching
-- GUIDs is never certain.
T.attempts = {}

local function prune(now)
    local keep = {}
    for _, a in ipairs(T.attempts) do if now - a.at <= T.ATTEMPT_WINDOW then keep[#keep + 1] = a end end
    while #keep > 6 do table.remove(keep, 1) end
    T.attempts = keep
end

function T.Attempt(key, origin, guid)
    local now = GetTime()
    prune(now)
    if guid then
        for _, a in ipairs(T.attempts) do
            if a.guid == guid then a.key, a.origin = key, origin or a.origin; return end
        end
    elseif key then
        for _, a in ipairs(T.attempts) do
            if a.key == key and a.guid then return end      -- plus précise déjà là / more precise one kept
        end
    end
    T.attempts[#T.attempts + 1] = { key = key, at = now, origin = origin or "bar", guid = guid }
    T.attempt = T.attempts[#T.attempts]
    if key then
        T.castStats.attempts = T.castStats.attempts + 1
        if ns.Recorder then ns.Recorder.Log("attempt", "Tentative : %s (%s)", key, origin or "bar") end
    end
end

local function removeAttempt(x)
    for i, a in ipairs(T.attempts) do if a == x then table.remove(T.attempts, i); break end end
    if T.attempt == x then T.attempt = T.attempts[#T.attempts] end
end

-- Clé d'un emplacement de barre du jeu (sort ou macro) / key of a game bar slot
function T.KeyOfAction(slot)
    if not GetActionInfo then return nil end
    local ok, kind, id, sub = pcall(GetActionInfo, slot)
    if not ok then return nil end
    kind, id, sub = U.Plain(kind), U.Plain(id), U.Plain(sub)
    if kind == "spell" then return T.KeyOfSpell(id) end
    -- 0.7.0 : sur Forever, une macro qui montre un sort renvoie déjà le numéro
    -- du SORT (sous-type "spell"), pas celui de la macro.
    -- On Forever a macro showing a spell already returns the SPELL id.
    if kind == "macro" and sub == "spell" then return T.KeyOfSpell(id) end
    if kind == "macro" and GetMacroSpell then
        local okM, sid = pcall(GetMacroSpell, id)
        sid = okM and U.Plain(sid) or nil
        if sid then return T.KeyOfSpell(sid) end
    end
    return nil
end

-- Suivi incomplet : un lancement réussi n'a pas pu être identifié avec
-- certitude dans la fenêtre donnée (60 s par défaut ; la durée de la recharge
-- pour juger d'un sort jamais lancé). / Incomplete tracking within a horizon.
function T.TrackingGap(now, horizon)
    return T.gapAt ~= nil and ((now or GetTime()) - T.gapAt) < (horizon or 60)
end

function T.OnSpellcast(unitTarget, castGUID, spellId)
    if unitTarget ~= "player" then return end
    local now = GetTime()
    prune(now)
    local key, uncertain
    local guid = U.Plain(castGUID)
    if issecretvalue and issecretvalue(spellId) then
        T.hidden.cast = true
        T.castStats.secretIds = T.castStats.secretIds + 1
        local found
        if guid then
            for _, a in ipairs(T.attempts) do if a.guid == guid then found = a end end
        end
        if found then
            key, uncertain = found.key, found.linked and true or false
            removeAttempt(found)
        elseif #T.attempts > 0 then
            -- Pas de GUID commun : la tentative la plus récente sans GUID
            -- différent ; association incertaine. / No common GUID: uncertain.
            for i = #T.attempts, 1, -1 do
                local a = T.attempts[i]
                if not (a.guid and guid and a.guid ~= guid) then found = a; break end
            end
            if found then key, uncertain = found.key, true; removeAttempt(found) end
        end
        if key then T.castStats.fromAttempt = T.castStats.fromAttempt + 1 end
        if not key or uncertain then T.gapAt = now end
    else
        key = T.KeyOfSpell(spellId)
        for i = #T.attempts, 1, -1 do
            local a = T.attempts[i]
            if (guid and a.guid == guid) or (not a.guid and a.key == key) then removeAttempt(a) end
        end
    end
    if key then
        T.castStats.success = T.castStats.success + 1
        if uncertain then T.castStats.uncertain = T.castStats.uncertain + 1 end
        -- Piété lancée sous Autorité avec des échos : libération en attente
        -- Righteousness cast over Command with echoes: release pending
        -- 0.5.2 : tout passage Autorité → Piété avec le talent est une
        -- libération (l'enregistrement en jeu a montré un compteur « 0 »
        -- périmé, relu hors combat, qui empêchait l'attente du coup).
        -- Any Command → Righteousness switch with the talent is a release.
        if not uncertain and key == "righteousness" and T.seal == "command" and T.HasUnsealed() then
            T.StartRelease()
        elseif not uncertain and key ~= "righteousness" and S.CATALOG[key] and S.CATALOG[key].seal then
            T.release = nil
        end
        T.OnCast(key, now, uncertain)
    end
end

-- Échec ou interruption : la tentative ne compte pas / failure clears the attempt
function T.OnSpellFailed(unitTarget, castGUID, spellId)
    if unitTarget ~= "player" then return end
    local guid = U.Plain(castGUID)
    local key = (not (issecretvalue and issecretvalue(spellId))) and T.KeyOfSpell(spellId) or nil
    T.castStats.failed = T.castStats.failed + 1
    for i = #T.attempts, 1, -1 do
        local a = T.attempts[i]
        if (guid and a.guid == guid) or (key and a.key == key and not (a.guid and guid)) then
            key = key or a.key
            removeAttempt(a)
        end
    end
    T.lastFail = { key = key, at = GetTime() }
    if key and ns.Sequence then ns.Sequence.OnFail(key) end
    if ns.Recorder then ns.Recorder.Log("fail", "Échec ou interruption : %s", tostring(key)) end
end

-- Lancé sur un AUTRE ennemi que ta cible (macro « au survol ») ? Preuve : nom
-- du destinataire différent. Sinon, indice : ennemi survolé différent de ta
-- cible et macro « au survol » créée pour ce sort. Dans ce cas, on ne suppose
-- ni debuff ni étourdissement sur ta cible.
-- Cast at another enemy than your target (mouseover macro)? Then no debuff or
-- stun is assumed on your target.
local OFFABLE = { judgement = true, justice = true, repentance = true }
T.offSent = {}
function T.OffTarget(key, destName)
    if not OFFABLE[key] then return false end
    local function plain(fn, ...)
        if type(fn) ~= "function" then return nil end
        local ok, v = pcall(fn, ...)
        if not ok then return nil end
        return U.Plain(v)
    end
    local dest, target = U.Plain(destName), plain(UnitName, "target")
    if type(dest) == "string" and dest ~= "" and type(target) == "string" and dest ~= target then return true end
    if plain(UnitExists, "mouseover") ~= true or plain(UnitCanAttack, "player", "mouseover") ~= true then return false end
    if plain(UnitIsDeadOrGhost, "mouseover") == true then return false end
    if plain(UnitIsUnit, "mouseover", "target") ~= false then return false end
    return ns.Macros ~= nil and ns.Macros.HasMouseover(key)
end

function T.OnSpellSent(unitTarget, destName, castGUID, spellId)
    if unitTarget ~= "player" then return end
    local guid = U.Plain(castGUID)
    if not (issecretvalue and issecretvalue(spellId)) then
        local key = T.KeyOfSpell(spellId)
        if key then T.offSent[key] = T.OffTarget(key, destName) and GetTime() or nil end
    end
    if issecretvalue and issecretvalue(spellId) then
        -- Sort caché mais GUID lisible : rattaché (sans certitude) à la
        -- tentative la plus récente sans GUID. / Linked, without certainty.
        for i = #T.attempts, 1, -1 do
            local a = T.attempts[i]
            if not a.guid and guid then a.guid, a.linked = guid, true; return end
        end
        if guid then T.Attempt(nil, "envoi", guid) end
        return
    end
    -- Sort non catalogué : gardé aussi, pour qu'il ne soit pas confondu
    -- Non-catalogued spell kept too, so it is never mistaken for another
    T.Attempt(T.KeyOfSpell(spellId), "envoi", guid)
end

-- Observation des lancements hors de la barre Divine Flow (lecture seule)
-- Observing casts launched outside the Divine Flow bar (read-only)
local function installHooks()
    if not hooksecurefunc then return end
    pcall(hooksecurefunc, "UseAction", function(slot)
        local key = T.KeyOfAction(slot)
        if key then T.Attempt(key, "barre du jeu") end
    end)
    pcall(hooksecurefunc, "CastSpellByName", function(name)
        local key = T.KeyOfName(U.Plain(name))
        if key then T.Attempt(key, "macro") end
    end)
    pcall(hooksecurefunc, "CastSpellByID", function(id)
        local key = T.KeyOfSpell(U.Plain(id))
        if key then T.Attempt(key, "macro") end
    end)
end

ns.OnLogin(function()
    T.since = GetTime()
    installHooks()
    ns.RegisterEvent("UNIT_SPELLCAST_SUCCEEDED", function(_, ...) T.OnSpellcast(...) end)
    ns.RegisterEvent("UNIT_SPELLCAST_SENT", function(_, ...) T.OnSpellSent(...) end)
    for _, ev in ipairs({ "UNIT_SPELLCAST_FAILED", "UNIT_SPELLCAST_FAILED_QUIET", "UNIT_SPELLCAST_INTERRUPTED" }) do
        ns.RegisterEvent(ev, function(_, ...) T.OnSpellFailed(...) end)
    end
    ns.RegisterEvent("PLAYER_TARGET_CHANGED", function()
        wipe(T.debuff)
        if ns.Sequence then ns.Sequence.Reset("cible changée") end
    end)
    ns.RegisterEvent("PLAYER_DEAD", function()
        T.seal, T.sealExp, T.sealInst = nil, nil, nil
        T.release = nil
        T.ResetCombat("mort")
    end)
    ns.RegisterEvent("PLAYER_REGEN_ENABLED", function() T.ResetCombat("fin du combat") end)
    ns.RegisterEvent("UNIT_AURA", function(_, ...) T.OnUnitAura(...) end)
end)
