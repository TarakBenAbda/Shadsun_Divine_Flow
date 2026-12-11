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
-- Recharges par défaut si le jeu ne donne rien / default cooldowns if the game gives none
T.DEFAULT_CD = { judgement = 10, strike = 6, consecration = 8, wrath = 6, exorcism = 15, holyWrath = 60,
    holyShock = 30, holyShield = 10, hotr = 6, swift = 30, justice = 60, repentance = 60, bulwark = 300,
    bubble = 300, divProt = 300, loh = 3600, bop = 300, favor = 120 }
-- Debuffs posés par le Jugement selon le sceau / debuffs applied by Judgement per seal
local JUDGE_DEBUFF = { crusader = "jotc", wisdom = "jow" }
local STUN = { justice = 3, repentance = 6 }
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

function T.CdDuration(key)
    local c = learned().cd[key]
    if type(c) == "number" and c > 1.6 then return c end
    local e = S.CATALOG[key]
    if e and e.id and GetSpellBaseCooldown then
        local ok, ms = pcall(GetSpellBaseCooldown, e.id)
        ms = ok and tonumber(U.Plain(ms)) or nil
        if ms and ms > 1600 then return ms / 1000 end
    end
    return T.DEFAULT_CD[key] or 0
end

function T.LearnCooldown(key, dur)
    dur = tonumber(dur)
    if key and dur and dur > 1.6 and dur < 7200 then learned().cd[key] = dur end
end

-- Recharge suivie restante / remaining tracked cooldown
function T.Remaining(key, now)
    local start = T.cdStart[key]
    if not start then return 0 end
    local rem = start + T.CdDuration(key) - (now or GetTime())
    if rem <= 0 then T.cdStart[key] = nil; return 0 end
    return rem
end

-- Recharge suivie pour l'affichage (début, durée) / tracked cooldown for display
function T.Cooldown(key, now)
    if T.Remaining(key, now) <= 0 then return 0, 0 end
    return T.cdStart[key], T.CdDuration(key)
end

-- -----------------------------------------------------------------------------
-- Sorts lancés / casts
-- -----------------------------------------------------------------------------
function T.Seal(now)
    if not T.seal then return nil end
    if T.sealExp and T.sealExp > 0 and (now or GetTime()) > T.sealExp then T.seal, T.sealExp, T.sealInst = nil, nil, nil end
    return T.seal, T.sealExp
end

function T.OnCast(key, now)
    if not key then return end
    now = now or GetTime()
    T.casts[key] = now
    T.history[#T.history + 1] = string.format("%.1f %s", now, key)
    if #T.history > 8 then table.remove(T.history, 1) end
    if T.CdDuration(key) > 1.6 then T.cdStart[key] = now end
    if key == "swift" then T.cdStart.judgement = nil end
    local e = S.CATALOG[key]
    if e and e.seal then
        local dur = T.Duration(key)
        T.seal, T.sealExp, T.sealInst = key, (dur > 0) and (now + dur) or 0, nil
    end
    if key == "judgement" then
        local seal = T.Seal(now)
        local d = seal and JUDGE_DEBUFF[seal]
        if d then T.debuff[d] = { at = now, dur = 10 } end
    end
    if STUN[key] then T.debuff.stun = { at = now, dur = STUN[key] } end
    if T.SELF[key] then
        T.pending = { key = key, at = now }
        -- Effet déjà connu par son instance : la durée repart / known instance: duration restarts
        local dur = T.Duration(key)
        for _, a in pairs(T.inst) do
            if a.key == key and dur > 0 then a.expires, a.duration = now + dur, dur end
        end
    end
end

-- Debuff posé par tes sorts sur la cible actuelle / debuff applied on the current target
function T.Debuff(name, now)
    local d = T.debuff[name]
    if not d then return false end
    if (now or GetTime()) - d.at > d.dur then T.debuff[name] = nil; return false end
    return true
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
                T.echo.inst, T.echo.count, T.echo.source, T.echo.at = instance, 0, "none", GetTime()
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
        local exp = (a.expires and a.expires > 0) and a.expires or nil
        if not exp then
            local dur = T.Duration(key)
            if T.seal == key and T.sealExp and T.sealExp > GetTime() then exp = T.sealExp
            elseif dur > 0 then exp = GetTime() + dur end
        end
        T.seal, T.sealExp, T.sealInst = key, exp or 0, instance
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
-- Échos d'autorité (Courroux descellé) : chaque coup porté sous Sceau
-- d'autorité ajoute une charge (15 s, 3 au plus) ; un coup sous un autre sceau
-- les consomme toutes. En combat, le nombre est caché ; on le reconstitue :
--   1. nombre lisible (hors combat, ou client qui ne le cache pas) ;
--   (le journal de combat est bloqué par le jeu sur WoW Forever : vu en jeu, 0.3.8)
--   2. événements UNIT_AURA : l'instance de l'écho est retrouvée par
--      l'identifiant du sort (appris hors combat) ou par son nom, puis chaque
--      mise à jour de cette instance compte pour une charge (plafond 3) ;
--      sa disparition remet à zéro.
-- Echoes of Command (Unsealed Wrath): each melee hit under Seal of Command
-- adds a stack (15 s, max 3); a hit under another seal consumes them. Hidden
-- in combat; rebuilt from plain count or UNIT_AURA updates of the
-- echo instance (+1 per update, capped at 3; removal resets).
-- -----------------------------------------------------------------------------
T.echo = { inst = nil, count = 0, at = 0, source = "none" }
-- Trace des événements d'aura et des échos pendant les combats (diagnostic)
-- Aura event and echo trace during fights (diagnostic)
T.auraStats = { events = 0, combat = 0, added = 0, updated = 0, removed = 0, unreadable = 0, found = 0 }
T.echoLog = {}
-- Talent Courroux descellé connu ? (sort du talent, ou écho déjà vu)
-- Unsealed Wrath known? (talent spell, or an echo already seen)
function T.HasUnsealed()
    local id = S.EFFECTS.unsealed and S.EFFECTS.unsealed.id
    if id and IsPlayerSpell then
        local ok, v = pcall(IsPlayerSpell, id)
        if ok and U.Plain(v) then return true end
    end
    return learned().echoId ~= nil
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
    T.echo.at, T.echo.source = GetTime(), "read"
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
        if c then e.count, e.source = c, "read" end
    else
        e.inst, e.count = nil, 0
    end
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
    local before = e.count
    if e.inst and has(removed, e.inst) then
        e.inst, e.count, e.at = nil, 0, now
        T.FindEcho()
        e.source = T.findOk and "events" or "none"
    end
    if #added > 0 then
        local inst, a = T.FindEcho()
        if inst then st.found = st.found + 1 end
        if inst and has(added, inst) then
            local c = plainCount(a)
            e.inst, e.at = inst, now
            e.count, e.source = c or 1, c and "read" or "events"
        end
    end
    if e.inst and has(updated, e.inst) then
        local _, a = T.FindEcho()
        local c = plainCount(a)
        if c then e.count, e.source = c, "read"
        else e.count, e.source = math.min(T.ECHO_MAX, e.count + 1), "events" end
        e.at = now
    end
    if e.count ~= before then logEcho(e.source) end
end

-- Nombre d'échos suivi, ou nil s'il n'est pas connu / tracked echo count or nil
function T.EchoCount(now)
    local e = T.echo
    now = now or GetTime()
    if e.count > 0 and now - e.at > T.ECHO_DUR + 0.5 then e.count, e.inst = 0, nil end
    if e.source == "none" then return nil end
    return e.count
end

-- -----------------------------------------------------------------------------
-- Événements / events
-- -----------------------------------------------------------------------------
-- Dernier bouton de la barre cliqué : secours si l'identifiant du sort lancé
-- est lui aussi caché. Last bar button clicked: fallback if the cast ID is hidden.
function T.Attempt(key) T.attempt = { key = key, at = GetTime() } end

function T.OnSpellcast(unitTarget, _, spellId)
    if unitTarget ~= "player" then return end
    local key
    if issecretvalue and issecretvalue(spellId) then
        T.hidden.cast = true
        local a = T.attempt
        if a and GetTime() - a.at <= 1 then key = a.key end
    else
        key = T.KeyOfSpell(spellId)
    end
    T.attempt = nil
    if key then T.OnCast(key) end
end

ns.OnLogin(function()
    ns.RegisterEvent("UNIT_SPELLCAST_SUCCEEDED", function(_, ...) T.OnSpellcast(...) end)
    ns.RegisterEvent("PLAYER_TARGET_CHANGED", function() wipe(T.debuff) end)
    ns.RegisterEvent("PLAYER_DEAD", function() T.seal, T.sealExp, T.sealInst = nil, nil, nil end)
    ns.RegisterEvent("UNIT_AURA", function(_, ...) T.OnUnitAura(...) end)
end)
