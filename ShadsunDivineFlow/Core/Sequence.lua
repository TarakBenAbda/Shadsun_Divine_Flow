-- =============================================================================
-- Shadsun Divine Flow — Core/Sequence.lua
-- Auteur : Tarak Ben Abda – décembre 2026
-- FR : Moteur d'enchaînements. Un enchaînement est une suite courte de sorts
--      dont l'ordre compte (ouverture au Croisé, Marteau de la justice puis
--      Jugement…). Il avance seulement sur un lancement CONFIRMÉ
--      (UNIT_SPELLCAST_SUCCEEDED), jamais sur un clic. Il ne bloque rien : si
--      l'étape attendue n'est pas possible, la liste de priorités reprend.
--      Remise à zéro : changement de cible, mort, changement de
--      spécialisation, fin du combat, échec de l'étape attendue, délai dépassé.
--      États d'un enchaînement :
--        preparation  conditions réunies, première étape pas encore lancée
--        awaiting     une étape réussie, la suivante est attendue
--        done         toutes les étapes confirmées
--        interrupted  délai dépassé ou remise à zéro
--        failed       l'étape attendue a échoué
--      États d'une étape : available, attempted, succeeded, next.
-- EN : Sequence engine. Advances only on confirmed casts, never blocks the
--      priority list, resets on target change, death, spec change, combat end,
--      failure or timeout.
-- =============================================================================
local _, ns = ...
local SEQ = {}
ns.Sequence = SEQ

-- Définitions / definitions
--   steps : clés des sorts dans l'ordre ; window : délai max entre deux
--   étapes (s) ; reasons : texte de chaque étape ; spec : spécialisation.
-- 0.5.0-rc.2 : chaque définition porte
--   flows   : situations où l'enchaînement s'applique (ailleurs : ignoré) ;
--   valid   : condition de validité de chaque étape (en plus de la règle
--             de la situation, jamais à sa place) ;
--   abort   : condition d'interruption (raison ou nil) ;
--   confirm : une étape n'avance que sur un lancement confirmé.
-- Each definition has flows, per-step validity (on top of the flow's own
-- rule, never instead of it), an abort condition; steps advance on confirmed casts.
local function hostile(st) return st.t and st.t.hostile end
local function aggro(st)
    local h = ns.Situations and ns.Situations.helpers
    if not (h and h.aggroLost) then return nil end
    return (h.aggroLost(st))
end
SEQ.DEFS = {
    retOpener = { spec = "ret", label = "Ouverture au Croisé", window = 8, flows = { ret_single = true },
        steps = { "crusader", "judgement", "command" },
        reasons = { "Ouverture : Sceau du Croisé", "Juge le Croisé : debuff sur la cible", "Reviens en Sceau d'autorité" },
        valid = { nil, function(st) return st.seal == "crusader" end, nil },
        -- Objectif : Jugement du Croisé LU sur la cible / goal: debuff read on target
        goal = function(st)
            if st.t.jotcSrc == "read" then return true end
            if st.t.debuffReadable then return false end
        end,
        abort = function(st, idx)
            if not hostile(st) then return "cible perdue" end
            if idx == 2 and st.seal and st.seal ~= "crusader" then return "sceau changé" end
        end },
    protOpener = { spec = "prot", label = "Ouverture à la Sagesse", window = 8, flows = { prot_single = true },
        steps = { "wisdom", "judgement", "fury" },
        reasons = { "Ouverture : Sceau de sagesse", "Juge la Sagesse : debuff sur la cible", "Reviens en Sceau de fureur" },
        valid = { nil, function(st) return st.seal == "wisdom" end, nil },
        goal = function(st)
            if st.t.jowSrc == "read" then return true end
            if st.t.debuffReadable then return false end
        end,
        abort = function(st, idx)
            if not hostile(st) then return "cible perdue" end
            if idx == 2 and st.seal and st.seal ~= "wisdom" then return "sceau changé" end
        end },
    hojJudge = { spec = "ret", label = "Étourdir puis juger", window = 3, flows = { ret_control = true },
        steps = { "justice", "judgement" },
        reasons = { "Marteau de la justice", "Jugement pendant l'étourdissement (si l'étourdissement a pris)" },
        valid = { nil, function(st) return st.seal == "command" and st.t.stunned end },
        goal = function(st)
            if st.t.stunSrc == "read" then return true end
            if st.t.debuffReadable then return false end
        end,
        abort = function(st)
            if not hostile(st) then return "cible perdue" end
            if st.seal ~= "command" then return "sceau changé" end
        end },
    repJudge = { spec = "ret", label = "Repentir puis juger", window = 5, flows = { ret_control = true },
        steps = { "repentance", "judgement" },
        reasons = { "Repentir", "Jugement pendant le Repentir (si le Repentir a pris)" },
        valid = { nil, function(st) return st.seal == "command" and st.t.stunned end },
        goal = function(st)
            if st.t.stunSrc == "read" then return true end
            if st.t.debuffReadable then return false end
        end,
        abort = function(st)
            if not hostile(st) then return "cible perdue" end
            if st.seal ~= "command" then return "sceau changé" end
        end },
    swiftTaunt = { spec = "prot", label = "Provocation de secours", window = 4, flows = { prot_taunt = true },
        steps = { "swift", "judgement" },
        reasons = { "Jugement rapide : réinitialise le Jugement", "Jugement : provocation sous Sceau de fureur" },
        valid = { nil, function(st) return st.seal == "fury" and aggro(st) ~= false end },
        -- Objectif : la cible revient sur toi / goal: target back on you
        goal = function(st)
            local th = st.t.threat or {}
            if th.tanking == true or st.t.onMe == true then return true end
            if th.tanking == false or st.t.onMe == false then return false end
        end,
        abort = function(st)
            if not hostile(st) then return "cible perdue" end
            local th = st.t.threat or {}
            if th.otherTank then return "un autre tank a la cible" end
            if aggro(st) == false then return "menace reprise" end
            if st.seal and st.seal ~= "fury" then return "sceau changé" end
        end },
}
-- Ordre de priorité quand plusieurs pourraient démarrer / start priority
SEQ.ORDER = { "hojJudge", "repJudge", "swiftTaunt", "retOpener", "protOpener" }

SEQ.active = nil      -- { id, idx (étape attendue), at, state, steps = {états} }
SEQ.last = nil        -- dernier enchaînement terminé (diagnostic, enregistreur)

local function log(fmt, ...)
    if ns.Recorder then ns.Recorder.Log("seq", fmt, ...) end
end

local function finish(state, why)
    local a = SEQ.active
    if not a then return end
    a.state, a.why = state, why
    -- Enchaînement de lancements terminé ≠ objectif atteint : l'objectif est
    -- évalué après le délai du serveur (SEQ.CheckGoal).
    -- Sequence done is not goal reached: goal checked after the server delay.
    if state == "done" then a.goalPending, a.doneAt = true, GetTime() end
    SEQ.last = a
    SEQ.active = nil
    log("%s : %s%s", SEQ.DEFS[a.id].label, state, why and (" (" .. why .. ")") or "")
end

-- Un lancement confirmé fait avancer (ou démarre) un enchaînement.
-- A confirmed cast advances (or starts) a sequence.
function SEQ.OnCast(key, now)
    now = now or GetTime()
    local a = SEQ.active
    if a then
        local def = SEQ.DEFS[a.id]
        -- Délai vérifié à la réception du lancement (rc.4) / timeout on the cast event
        if now - a.at > def.window then
            finish("interrupted", "délai dépassé")
            a = nil
        end
    end
    if a then
        local def = SEQ.DEFS[a.id]
        if def.steps[a.idx] == key then
            -- Validité vérifiée à la réception du lancement (état connu le
            -- plus récent + sceau suivi). / Validity checked on the cast event.
            local st = SEQ.CurrentState(now)
            if st then
                local why = def.abort and def.abort(st, a.idx)
                if why or not SEQ.StepValid(def, a.idx, st) then
                    finish("failed", why or "étape lancée hors conditions")
                    return
                end
            else
                -- État absent ou trop ancien : l'étape avance, mais
                -- l'objectif ne pourra pas être vérifié / stale state
                a.unverified = true
            end
            a.steps[a.idx] = "succeeded"
            a.idx, a.at = a.idx + 1, now
            if a.idx > #def.steps then finish("done") else a.steps[a.idx] = "next"; a.state = "awaiting"; log("%s : étape %d/%d", def.label, a.idx, #def.steps) end
            return
        end
    end
    -- Démarrage : le premier sort d'une définition de la spécialisation
    -- Start: first spell of a definition for the current spec
    local spec = ns.Engine and ns.Engine.Spec and ns.Engine.Spec() or nil
    -- Situation affichée au démarrage : l'enchaînement ne démarre que dans
    -- une de ses situations. / Starts only in one of its flows.
    local B = ns.Bar
    local sit = B and B.page and ns.Situations and ns.Situations.Get(B.page)
    for _, id in ipairs(SEQ.ORDER) do
        local def = SEQ.DEFS[id]
        if def.steps[1] == key and (not def.spec or def.spec == spec)
            and (not def.flows or (sit and def.flows[sit.id])) then
            if a then finish("interrupted", "autre enchaînement") end
            SEQ.active = { id = id, idx = 2, at = now, state = "awaiting", steps = { "succeeded", "next" },
                targetGuid = SEQ.TargetGuid() }
            log("%s : démarré", def.label)
            return
        end
    end
end

-- L'étape attendue a échoué / the expected step failed
function SEQ.OnFail(key)
    local a = SEQ.active
    if a and SEQ.DEFS[a.id].steps[a.idx] == key then finish("failed", "échec de " .. key) end
end

function SEQ.Reset(reason)
    if SEQ.active then finish("interrupted", reason) end
end

-- Étape attendue maintenant, ou nil : délai, situation et conditions
-- d'interruption vérifiés (l'interruption n'est appliquée que sur l'état
-- réel, jamais sur une simulation).
-- Expected step or nil: timeout, flow and abort conditions checked.
function SEQ.Expected(st, sitId)
    local a = SEQ.active
    if not a then return nil end
    local def = SEQ.DEFS[a.id]
    local now = (type(st) == "table" and st.now) or (type(st) == "number" and st) or GetTime()
    if now - a.at > def.window then finish("interrupted", "délai dépassé"); return nil end
    if type(st) == "table" then
        if def.abort and not st.simulated then
            local why = def.abort(st, a.idx)
            if why then finish("interrupted", why); return nil end
        end
        if sitId and def.flows and not def.flows[sitId] then return nil end
    end
    return def.steps[a.idx], def.reasons[a.idx], a.idx, #def.steps, def
end

-- État le plus récent connu, avec le sceau suivi par les lancements
-- Latest known state, with the cast-tracked seal
-- Lancement d'identité incertaine : jamais d'avancée ni de démarrage (rc.4)
-- Uncertain cast: never advances nor starts a sequence
function SEQ.OnUncertain(key)
    local a = SEQ.active
    if a and SEQ.DEFS[a.id].steps[a.idx] == key then
        log("%s : étape %s lancée sans certitude, non comptée", SEQ.DEFS[a.id].label, key)
    end
end

-- Identité de la cible au moment de l'événement (lisible seulement)
-- Target identity at event time (plain only)
function SEQ.TargetGuid()
    if not UnitGUID then return nil end
    local ok, g = pcall(UnitGUID, "target")
    g = ok and ns.U.Plain(g) or nil
    return type(g) == "string" and g or nil
end

SEQ.FRESH = 1.0      -- âge maximal de l'état pour valider une étape (s)
SEQ.GOAL_MAX = 5.0   -- délai maximal pour vérifier un objectif (s)

function SEQ.CurrentState(now)
    local last = ns.Bar and ns.Bar.last and ns.Bar.last.st
    if not last then return nil end
    -- État trop ancien : inutilisable / stale state: unusable
    if (now or GetTime()) - (last.now or 0) > SEQ.FRESH then return nil end
    local T = ns.Tracker
    local seal = T and T.seal
    if not seal then return last end
    return setmetatable({ seal = seal, simulated = true }, { __index = last })
end

-- Objectif d'un enchaînement terminé : atteint, non atteint, non vérifiable
-- Goal of a finished sequence: reached, not reached, not verifiable
function SEQ.CheckGoal(st)
    local l = SEQ.last
    if not (l and l.goalPending) then return end
    if st.now - (l.doneAt or st.now) < 0.5 then return end
    l.goalPending = nil
    local def = SEQ.DEFS[l.id]
    local v
    -- Non vérifiable : état trop ancien au lancement, vérification trop
    -- tardive, ou cible différente / non identifiable (rc.4).
    -- Not verifiable: stale state, late check, other or unidentifiable target.
    local sameTarget = l.targetGuid ~= nil and st.t and st.t.guid ~= nil and st.t.guid == l.targetGuid
    local fresh = (st.now - (l.doneAt or st.now)) <= SEQ.GOAL_MAX
    if def.goal and sameTarget and fresh and not l.unverified then
        local ok, r = pcall(def.goal, st)
        if ok then v = r end
    end
    l.goal = (v == true) and "atteint" or ((v == false) and "non atteint" or "non vérifiable")
    if ns.Recorder then ns.Recorder.Log("seq", "%s : objectif %s", def.label, l.goal) end
end

-- Validité d'une étape dans l'état donné / step validity in a state
function SEQ.StepValid(def, idx, st)
    local f = def.valid and def.valid[idx]
    if not f then return true end
    local ok, v = pcall(f, st)
    return ok and v and true or false
end

-- Étape après l'étape attendue (pour « Ensuite ») / step after the expected one
function SEQ.After()
    local a = SEQ.active
    if not a then return nil end
    local def = SEQ.DEFS[a.id]
    return def.steps[a.idx + 1], def.reasons[a.idx + 1], a.idx + 1, def
end

-- Texte d'état pour le diagnostic / state text for the diagnostic
function SEQ.Describe()
    local a = SEQ.active
    if a then
        local def = SEQ.DEFS[a.id]
        return string.format("%s : étape %d/%d (%s)", def.label, a.idx, #def.steps, def.steps[a.idx] or "?")
    end
    local l = SEQ.last
    if l then return string.format("aucun (dernier : %s, %s%s)", SEQ.DEFS[l.id].label, l.state, l.goal and (", objectif " .. l.goal) or "") end
    return "aucun"
end

ns.On("SPEC_CHANGED", function() SEQ.Reset("spécialisation changée") end)
-- Changement de situation (page) : l'enchaînement en cours s'arrête
-- Flow (page) change: the running sequence stops
local lastPage
ns.On("PAGE_CHANGED", function(page)
    if lastPage and page ~= lastPage then SEQ.Reset("situation changée") end
    lastPage = page
end)
