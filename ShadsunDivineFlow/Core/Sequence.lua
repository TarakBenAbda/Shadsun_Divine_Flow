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
SEQ.DEFS = {
    retOpener = { spec = "ret", label = "Ouverture au Croisé", window = 8,
        steps = { "crusader", "judgement", "command" },
        reasons = { "Ouverture : Sceau du Croisé", "Juge le Croisé : debuff sur la cible", "Reviens en Sceau d'autorité" } },
    protOpener = { spec = "prot", label = "Ouverture à la Sagesse", window = 8,
        steps = { "wisdom", "judgement", "fury" },
        reasons = { "Ouverture : Sceau de sagesse", "Juge la Sagesse : debuff sur la cible", "Reviens en Sceau de fureur" } },
    hojJudge = { spec = "ret", label = "Étourdir puis juger", window = 3,
        steps = { "justice", "judgement" },
        reasons = { "Marteau de la justice", "Jugement pendant l'étourdissement (si l'étourdissement a pris)" } },
    repJudge = { spec = "ret", label = "Repentir puis juger", window = 5,
        steps = { "repentance", "judgement" },
        reasons = { "Repentir", "Jugement pendant le Repentir (si le Repentir a pris)" } },
    swiftTaunt = { spec = "prot", label = "Provocation de secours", window = 4,
        steps = { "swift", "judgement" },
        reasons = { "Jugement rapide : réinitialise le Jugement", "Jugement : provocation sous Sceau de fureur" } },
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
        if def.steps[a.idx] == key then
            a.steps[a.idx] = "succeeded"
            a.idx, a.at = a.idx + 1, now
            if a.idx > #def.steps then finish("done") else a.steps[a.idx] = "next"; a.state = "awaiting"; log("%s : étape %d/%d", def.label, a.idx, #def.steps) end
            return
        end
    end
    -- Démarrage : le premier sort d'une définition de la spécialisation
    -- Start: first spell of a definition for the current spec
    local spec = ns.Engine and ns.Engine.Spec and ns.Engine.Spec() or nil
    for _, id in ipairs(SEQ.ORDER) do
        local def = SEQ.DEFS[id]
        if def.steps[1] == key and (not def.spec or def.spec == spec) then
            if a then finish("interrupted", "autre enchaînement") end
            SEQ.active = { id = id, idx = 2, at = now, state = "awaiting", steps = { "succeeded", "next" } }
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

-- Étape attendue maintenant, ou nil (délai vérifié) / expected step or nil
function SEQ.Expected(now)
    local a = SEQ.active
    if not a then return nil end
    local def = SEQ.DEFS[a.id]
    if (now or GetTime()) - a.at > def.window then finish("interrupted", "délai dépassé"); return nil end
    return def.steps[a.idx], def.reasons[a.idx], a.idx, #def.steps, def
end

-- Étape après l'étape attendue (pour « Ensuite ») / step after the expected one
function SEQ.After()
    local a = SEQ.active
    if not a then return nil end
    local def = SEQ.DEFS[a.id]
    return def.steps[a.idx + 1], def.reasons[a.idx + 1]
end

-- Texte d'état pour le diagnostic / state text for the diagnostic
function SEQ.Describe()
    local a = SEQ.active
    if a then
        local def = SEQ.DEFS[a.id]
        return string.format("%s : étape %d/%d (%s)", def.label, a.idx, #def.steps, def.steps[a.idx] or "?")
    end
    local l = SEQ.last
    if l then return string.format("aucun (dernier : %s, %s)", SEQ.DEFS[l.id].label, l.state) end
    return "aucun"
end

ns.On("SPEC_CHANGED", function() SEQ.Reset("spécialisation changée") end)
