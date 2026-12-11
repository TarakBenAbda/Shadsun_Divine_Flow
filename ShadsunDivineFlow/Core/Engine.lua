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
local AURAS = { "retAura", "devotion", "sanctity", "concentration" }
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

-- Échos d'autorité (Courroux descellé) : par nom, sinon par icône du sceau.
-- Echoes of Command: by name, else by the seal's icon.
local function echoCount(buffs)
    local ok, a = S.HasEffect(buffs, "echoCommand")
    if ok then return math.max(a.count or 0, 1) end
    local cmdName = U.Norm(S.Name("command"))
    local cmdIcon = S.Icon("command")
    for _, b in ipairs(buffs) do
        if b.norm ~= cmdName and ((b.icon and b.icon == cmdIcon and (b.count or 0) > 0)
            or (b.norm and (b.norm:find("echo", 1, true) or b.norm:find("écho", 1, true)))) then
            return math.max(b.count or 0, 1)
        end
    end
    return 0
end

-- -----------------------------------------------------------------------------
-- Instantané de l'état / state snapshot
-- -----------------------------------------------------------------------------
function E.Snapshot()
    local st = { now = GetTime(), combat = (safe(UnitAffectingCombat, "player") and true) or InCombatLockdown() }
    -- Vie et mana : si le client les cache (valeur secrète), on suppose 100 %
    -- et les règles qui en dépendent restent prudentes.
    -- Health and mana: if hidden by the client, assume 100 %.
    local hp = pct(safe(UnitHealth, "player"), safe(UnitHealthMax, "player"))
    if hp == nil and UnitHealthPercent then
        local v = tonumber(safe(UnitHealthPercent, "player"))
        if v then hp = (v <= 1) and v * 100 or v end
    end
    local mana = pct(safe(UnitPower, "player", 0), safe(UnitPowerMax, "player", 0))
    st.hpKnown, st.manaKnown = hp ~= nil, mana ~= nil
    st.hp, st.mana = hp or 100, mana or 100
    local buffs = S.Auras("player", "HELPFUL")
    local pdebuffs = S.Auras("player", "HARMFUL")
    st.buffs = buffs
    for _, k in ipairs(SEALS) do
        if S.Known(k) and S.HasSpellAura(buffs, k) then st.seal = k; break end
    end
    st.echo = echoCount(buffs)
    st.rf = S.HasSpellAura(buffs, "rf") and true or false
    st.holyShield = S.HasSpellAura(buffs, "holyShield") and true or false
    st.forbearance = S.HasEffect(pdebuffs, "forbearance") and true or false
    st.aura = false
    for _, k in ipairs(AURAS) do if S.HasSpellAura(buffs, k) then st.aura = true; break end end
    st.blessing = false
    for _, k in ipairs(BLESSINGS) do if S.HasSpellAura(buffs, k, true) then st.blessing = true; break end end

    local t = { exists = safe(UnitExists, "target") and true or false }
    if t.exists then
        local dead = safe(UnitIsDeadOrGhost, "target") or safe(UnitIsDead, "target")
        t.hostile = (not dead) and (safe(UnitCanAttack, "player", "target") and true or false)
        -- Vie de la cible inconnue (secrète) : nil ; Marteau de courroux reste
        -- alors décidé par le jeu (sort utilisable seulement sous 20 %).
        -- Unknown (secret) target health: nil; Hammer of Wrath then relies on
        -- the game's own usability check (usable below 20 % only).
        t.hp = pct(safe(UnitHealth, "target"), safe(UnitHealthMax, "target"))
        local class = safe(UnitClassification, "target") or "normal"
        local tmax, pmax = tonumber(safe(UnitHealthMax, "target")) or 0, tonumber(safe(UnitHealthMax, "player")) or 1
        t.long = (class == "elite" or class == "rareelite" or class == "worldboss" or class == "rare") or (tmax >= 2.5 * pmax)
        local ctype = U.Norm(safe(UnitCreatureType, "target") or "") or ""
        t.undead, t.demon = S.CREATURE.undead[ctype] or false, S.CREATURE.demon[ctype] or false
        t.holy = t.undead or t.demon
        t.humanoid = (ctype == "humanoid" or ctype == "humanoïde")
        local tdebuffs = S.Auras("target", "HARMFUL")
        t.jotc = S.HasEffect(tdebuffs, "jotc") and true or false
        t.jow = S.HasEffect(tdebuffs, "jow") and true or false
        t.debuffed = t.jotc or t.jow
        t.stunned = (S.HasSpellAura(tdebuffs, "justice") or S.HasSpellAura(tdebuffs, "repentance")) and true or false
        t.targeted = safe(UnitExists, "targettarget") and true or false
        t.onMe = t.targeted and (safe(UnitIsUnit, "targettarget", "player") and true or false)
    end
    st.t = t
    st.judgementReady = S.Ready("judgement", st.now)
    st.judgementSoon = S.Remaining("judgement", st.now) <= 1.5
    return st
end

-- -----------------------------------------------------------------------------
-- Évaluation / evaluation
-- Renvoie la règle « maintenant », la règle « ensuite » et les alertes.
-- Returns the "now" rule, the "next" rule and alerts.
-- -----------------------------------------------------------------------------
function E.Evaluate(sit, st)
    if not sit then return nil, nil, {} end
    local onBar = {}
    for _, k in ipairs(sit.slots) do onBar[k] = true end
    local now, nextR
    for _, r in ipairs(sit.rules) do
        local key = r[1]
        if onBar[key] and S.Known(key) and (r.solo or st.t.hostile) and S.Ready(key, st.now) then
            local usable = S.Usable(key)
            local cond = r[2]
            local okCond = true
            if cond then
                local ok, v = pcall(cond, st)
                okCond = ok and v and true or false
                if not ok and ns.Diag then ns.Diag.Error("règle " .. sit.id .. ":" .. key, v) end
            end
            if usable and okCond then
                if not now then now = r
                elseif key ~= now[1] then nextR = r; break end
            end
        end
    end
    local alerts = {}
    if sit.alerts then
        local ok, err = pcall(sit.alerts, st, alerts)
        if not ok and ns.Diag then ns.Diag.Error("alertes " .. sit.id, err) end
    end
    return now, nextR, alerts
end

-- Bénédiction et aura recommandées (une seule de chaque) / recommended blessing and aura
-- Vindicte : Puissance (Sagesse si mana < 30 %) ; aura de sainteté si apprise, sinon vindicte.
-- Protection : Rois si appris, sinon Sagesse ; aura de vindicte (menace), sinon dévotion.
function E.Recommended(spec, st)
    local function first(list) for _, k in ipairs(list) do if S.Known(k) then return k end end end
    local mana = st and st.mana or 100
    local r = {}
    if spec == "prot" then
        r.blessing = first({ "kings", "bWisdom", "might" })
        r.aura = first({ "retAura", "devotion" })
    else
        r.blessing = (mana < 30) and first({ "bWisdom", "might" }) or first({ "might", "bWisdom", "kings" })
        r.aura = first({ "sanctity", "retAura", "devotion" })
    end
    return r
end

-- Rôle de chaque bouton utilitaire (info-bulle) / utility button roles (tooltip)
E.UTIL_ROLE = {
    might = "Bénédiction de puissance : puissance d'attaque. Celle à garder en Vindicte.",
    bWisdom = "Bénédiction de sagesse : regain de mana. À prendre à la place quand le mana manque.",
    kings = "Bénédiction des rois : +10 % à toutes les caractéristiques. La meilleure en Protection.",
    retAura = "Aura de vindicte : dégâts sacrés à qui te frappe. L'aura du tank (menace).",
    sanctity = "Aura de sainteté : +10 % de dégâts sacrés. La meilleure aura en Vindicte.",
    devotion = "Aura de dévotion : armure en plus, si tu prends trop de dégâts.",
    concentration = "Aura de concentration : sorts moins interrompus.",
    cleanse = "Épuration : retire un poison, une maladie ou un effet magique (toi ou l'allié ciblé).",
    bop = "Bénédiction de protection : immunité physique 10 s sur un allié (pas sur un combattant au corps à corps).",
    loh = "Imposition des mains : soin complet, vide ton mana. Longue recharge.",
    rf = "Fureur vertueuse : plus de menace avec les sorts sacrés. Toujours active en tank.",
}
function E.UtilityRole(key) return E.UTIL_ROLE[key] end

-- Boutons utilitaires à signaler : seulement la bénédiction et l'aura
-- recommandées quand tu n'en as aucune, et la Fureur vertueuse en Protection.
-- Utility buttons to flag: only the recommended blessing / aura when none is up.
function E.UtilityNeeds(spec, st)
    local need = {}
    local inList = {}
    for _, k in ipairs(SIT.UTILITY[spec] or {}) do inList[k] = true end
    local rec = E.Recommended(spec, st)
    if spec == "prot" and not st.rf and inList.rf then need.rf = true end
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
    if prot > ret then return "prot" end
    return "ret"
end

function E.Spec()
    local pref = ns.db and ns.db.spec or "auto"
    if pref == "ret" or pref == "prot" then return pref end
    return E.DetectSpec()
end
