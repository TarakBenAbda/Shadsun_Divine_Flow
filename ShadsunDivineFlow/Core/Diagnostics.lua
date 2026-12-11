-- =============================================================================
-- Shadsun Divine Flow — Core/Diagnostics.lua
-- Auteur : Tarak Ben Abda – décembre 2026
-- FR : Compteurs, journal, capture d'erreurs et rapport copiable (/sdf diag).
--      Le rapport liste les sorts reconnus ou non dans ton grimoire, le contenu
--      des boutons et tes auras : c'est lui qui confirme en jeu les noms et
--      identifiants propres à Forever. Il reste en français (support).
-- EN : Counters, log, error capture, copyable report (/sdf diag).
-- =============================================================================
local _, ns = ...
local U = ns.U
local D = {}
ns.Diag = D

D.counters = { errors = 0, applies = 0 }
D.errors = {}
D.log = {}
local MAX_LOG, MAX_ERR = 40, 10

function D.Count(key) D.counters[key] = (D.counters[key] or 0) + 1 end

function D.Log(msg)
    local line = (date and date("%H:%M:%S") or "") .. " " .. tostring(msg)
    D.log[#D.log + 1] = line
    if #D.log > MAX_LOG then table.remove(D.log, 1) end
end

function D.Error(where, err)
    D.Count("errors")
    local entry = { where = where, err = tostring(err), time = date and date("%H:%M:%S") or "" }
    D.errors[#D.errors + 1] = entry
    if #D.errors > MAX_ERR then table.remove(D.errors, 1) end
    if not D.announced then
        D.announced = true
        U.Print(ns.T("une erreur interne a été interceptée. Tapez /sdf diag pour le rapport."))
    end
    D.Log("ERREUR " .. where .. " : " .. tostring(err))
end

local function sortedKeys(t)
    local out = {}
    for k in pairs(t) do out[#out + 1] = k end
    table.sort(out)
    return out
end

function D.Report()
    local S, B, SIT, E = ns.Spells, ns.Bar, ns.Situations, ns.Engine
    local db = ns.db or {}
    local out = {}
    local function add(s) out[#out + 1] = s end
    local version, build, _, toc = GetBuildInfo()
    add(ns.title .. " " .. ns.version .. " — rapport de diagnostic (" .. (date and date("%Y-%m-%d %H:%M") or "") .. ")")
    add("Client : " .. tostring(version) .. " build " .. tostring(build) .. " · TOC " .. tostring(toc)
        .. " · langue " .. tostring(GetLocale()) .. " · interface de l'add-on : " .. tostring(ns.Lang()))
    local _, class = UnitClass("player")
    add("Classe : " .. tostring(class) .. " · niveau " .. tostring(UnitLevel and UnitLevel("player")) .. " · combat : " .. tostring(InCombatLockdown()))
    local t = E.talents or {}
    add("Spécialisation : réglage " .. tostring(db.spec) .. " · retenue " .. tostring(B.spec) .. " · talents Protection "
        .. tostring(t.prot) .. " / Vindicte " .. tostring(t.ret))
    add("Grimoire : lecture " .. tostring(S.scanMode) .. " · sorts du catalogue connus : " .. tostring(S.nKnown))
    local known, unknown = {}, {}
    for _, key in ipairs(sortedKeys(S.CATALOG)) do
        local r = S.resolved[key]
        local e = S.CATALOG[key]
        if r and r.known then known[#known + 1] = key .. "=" .. tostring(r.name)
        else unknown[#unknown + 1] = key .. "(" .. tostring(e.id or "sans id") .. ")" end
    end
    add("Connus : " .. (#known > 0 and table.concat(known, " · ") or "aucun"))
    add("Non trouvés : " .. (#unknown > 0 and table.concat(unknown, " · ") or "aucun"))
    local sit = SIT.Get(B.page)
    add("Situation : page " .. tostring(B.page) .. " (" .. tostring(sit and sit.id) .. ") · clics " .. tostring(B.clickMode)
        .. " · ActionButtonUseKeyDown " .. tostring(GetCVar and GetCVar("ActionButtonUseKeyDown")))
    local slots = {}
    for i, b in ipairs(B.slots or {}) do
        slots[#slots + 1] = i .. "=" .. tostring(b:GetAttribute("spell") or "-") .. (b:IsShown() and "" or " (masqué)")
    end
    add("Boutons : " .. (#slots > 0 and table.concat(slots, " · ") or "barre non construite"))
    local utils = {}
    for i, b in ipairs(B.utils or {}) do
        utils[#utils + 1] = i .. "=" .. tostring(b:GetAttribute("spell") or "-") .. (b:GetAttribute("type") == "macro" and " (cible amicale ou toi)" or "")
    end
    if #utils > 0 then add("Utilitaire : " .. table.concat(utils, " · ")) end
    local keys = {}
    for _, k in ipairs(ns.Keys.LIST) do
        local list = ns.Keys.Keys(k.id)
        if #list > 0 then keys[#keys + 1] = k.id .. "=" .. table.concat(list, "/") end
    end
    add("Raccourcis : " .. (#keys > 0 and table.concat(keys, " ") or "aucun"))
    add("Options : barre " .. tostring(db.show) .. " · verrou " .. tostring(db.locked) .. " · utilitaire " .. tostring(db.utility)
        .. " · ensuite " .. tostring(db.showNext) .. " · alertes " .. tostring(db.bigAlerts) .. " · son " .. tostring(db.sound)
        .. " · ouverture " .. tostring(db.opener) .. " · Consécration ≥ " .. tostring(db.consecMana) .. " % · urgence < "
        .. tostring(db.emergencyHP) .. " %")
    local buffs = {}
    for _, a in ipairs(S.Auras("player", "HELPFUL")) do
        buffs[#buffs + 1] = tostring(a.name) .. (a.count and a.count > 0 and (" x" .. a.count) or "") .. " [" .. tostring(a.spellId or "?") .. "]"
    end
    add("Tes auras : " .. (#buffs > 0 and table.concat(buffs, " · ") or "aucune"))
    -- Valeurs cachées par le jeu en combat et suivi de secours
    -- Values hidden by the client in combat and fallback tracking
    local T = ns.Tracker
    if T then
        local h = T.hidden
        add("Valeurs cachées vues (combat) : noms d'auras " .. tostring(h.auras or false) .. " · lecture refusée " .. tostring(h.failed and true or false) .. " · charges "
            .. tostring(h.counts or false) .. " · recharges "
            .. tostring(h.cooldowns or false) .. " · sort lancé " .. tostring(h.cast or false))
        local seal, exp = T.Seal()
        local nInst = 0
        for _ in pairs(T.inst) do nInst = nInst + 1 end
        add("Suivi : sceau " .. tostring(seal) .. (exp and exp > 0 and string.format(" (%.0f s)", exp - GetTime()) or "")
            .. " · auras reconnues " .. nInst .. " · derniers sorts : " .. (#T.history > 0 and table.concat(T.history, ", ") or "aucun"))
        if h.failed then add("Lecture des auras refusée par le jeu en combat : " .. tostring(h.failed)) end
        local cr = T.combatRead
        if cr then
            add("Dernier relevé en combat : " .. cr.n .. " auras, " .. cr.kept .. " reconnues · noms cachés " .. tostring(cr.namesHidden)
                .. " · charges cachées " .. tostring(cr.countsHidden) .. " · refus " .. tostring(cr.failed or false)
                .. (cr.names ~= "" and (" · " .. cr.names) or ""))
        else
            add("Dernier relevé en combat : aucun depuis le chargement")
        end
        local l = db.learned or {}
        local as = T.auraStats
        add(string.format("Événements d'aura : %d (dont %d en combat) · ajoutées %d · mises à jour %d · retirées %d · illisibles %d · écho trouvé %d",
            as.events, as.combat, as.added, as.updated, as.removed, as.unreadable, as.found))
        add("Débuff à retirer (Épuration) : " .. tostring(ns.Spells.Dispellable("player")))
        local da = {}
        for k, v in pairs(T.dispelAnswers or {}) do da[#da + 1] = k .. "=" .. tostring(v) end
        table.sort(da)
        add("Méthodes Épuration : " .. (#da > 0 and table.concat(da, " · ") or "aucune réponse"))
        add("Échos pendant les combats : " .. (#T.echoLog > 0 and table.concat(T.echoLog, ", ") or "aucun changement"))
        add("Échos d'autorité : " .. tostring(T.echo.count) .. " · source " .. tostring(T.echo.source) .. " · instance "
            .. tostring(T.echo.inst) .. " · identifiant appris " .. tostring(l.echoId) .. " · nom " .. tostring(l.echoName))
        local parts = {}
        for _, k in ipairs(sortedKeys(l.cd or {})) do parts[#parts + 1] = k .. "=" .. tostring(l.cd[k]) end
        add("Recharges apprises : " .. (#parts > 0 and table.concat(parts, " · ") or "aucune"))
    end
    local last = B.last
    if last then
        local st = last.st
        add(string.format("Dernier état : vie %.0f %% · mana %.0f %% · sceau %s · échos %d%s · cible %s (vie %.0f %%, élite/longue %s, Croisé %s)",
            st.hp, st.mana, tostring(st.seal), st.echo or 0, " (" .. tostring(st.echoSource) .. ")", tostring(st.t.hostile),
            st.t.hp or 0, tostring(st.t.long), tostring(st.t.jotc)))
        add("Conseil : maintenant " .. tostring(last.now and last.now[1]) .. " · ensuite " .. tostring(last.next and last.next[1]))
    end
    local c = D.counters
    add(string.format("Compteurs : erreurs %d · mises à jour des boutons %d", c.errors, c.applies))
    if #D.errors > 0 then
        add("Erreurs récentes :")
        for i = #D.errors, math.max(1, #D.errors - 4), -1 do
            local e = D.errors[i]
            add("  [" .. e.time .. "] " .. e.where .. " : " .. e.err)
        end
    else
        add("Aucune erreur enregistrée.")
    end
    if #D.log > 0 then
        add("Journal :")
        for i = math.max(1, #D.log - 10), #D.log do add("  " .. D.log[i]) end
    end
    return table.concat(out, "\n")
end
