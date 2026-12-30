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
    if ns.Recorder and ns.Recorder.Log then pcall(ns.Recorder.Log, "erreur", "%s : %s", tostring(where), tostring(err)) end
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
    local combat = {}
    for _, k in ipairs(ns.Keys.COMBAT) do
        local list = ns.Keys.Keys(k.id)
        combat[#combat + 1] = k.command .. "=" .. (#list > 0 and table.concat(list, "/") or "aucune")
            .. (ns.Keys.Exists(k.id) and "" or " (absente de ce client)")
    end
    add("Touches de combat du jeu : " .. table.concat(combat, " · "))
    ns.GameBars.Scan()
    ns.Essential.Scan()
    add("Barres du jeu : " .. ns.GameBars.count .. " bouton(s) reconnu(s) · gestionnaire de recharges : "
        .. (ns.Essential.Available() and (ns.Essential.count .. " icône(s) reconnue(s)") or "absent"))
    local o = db.hudOpts or {}
    add("Encadré : " .. tostring(db.hud) .. " · icône " .. tostring(o.icon) .. " · touche " .. tostring(o.key) .. " · nom " .. tostring(o.name)
        .. " · explication " .. tostring(o.why) .. " · à surveiller " .. tostring(o.watch) .. " · étapes " .. tostring(o.steps) .. " (" .. tostring(o.stepMode) .. ")")
    local made = {}
    for _, m in ipairs(ns.Macros.LIST) do
        local st = ns.Macros.State(m)
        if st ~= "absent" then made[#made + 1] = m.name .. (st == "edited" and " (modifiée)" or "") end
    end
    add("Macros créées : " .. (#made > 0 and table.concat(made, " · ") or "aucune"))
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
        add("Échos d'autorité : " .. tostring(T.echo.count) .. " · fiabilité " .. tostring(T.echo.conf) .. " · état " .. tostring(T.EchoState(nil, seal)) .. " · source " .. tostring(T.echo.source) .. " · instance "
            .. tostring(T.echo.inst) .. " · identifiant appris " .. tostring(l.echoId) .. " · nom " .. tostring(l.echoName))
        local parts = {}
        for _, k in ipairs(sortedKeys(l.cd or {})) do parts[#parts + 1] = k .. "=" .. tostring(l.cd[k]) end
        add("Recharges apprises : " .. (#parts > 0 and table.concat(parts, " · ") or "aucune") .. " · effacements (talents changés) " .. tostring(T.invalidated or 0) .. " · configurations retrouvées " .. tostring(T.restored or 0))
        local cs = T.castStats
        add(string.format("Lancements : tentatives %d · réussis %d · échecs %d · identifiant caché %d (dont %d retrouvés par la tentative)",
            cs.attempts, cs.success, cs.failed, cs.secretIds, cs.fromAttempt))
        local okP, vP = false, nil
        if IsPlayerSpell and ns.Spells.EFFECTS.unsealed then okP, vP = pcall(IsPlayerSpell, ns.Spells.EFFECTS.unsealed.id) end
        add("Courroux descellé : état " .. tostring(T.UnsealedState()) .. " · IsPlayerSpell " .. (okP and tostring(U.Plain(vP)) or "indisponible")
            .. " · écho vu en clair " .. tostring(T.echoSeenAt ~= nil) .. " · lancements incertains " .. tostring(T.castStats.uncertain or 0))
        add("Suivi des lancements incomplet (60 s) : " .. tostring(T.TrackingGap()) .. " · dernier retrait d'écho : " .. tostring(T.echoGone and T.echoGone.cause or "aucun"))
        add("Longanimité suivie : " .. tostring(T.Forbearance()) .. " · enchaînement : " .. (ns.Sequence and ns.Sequence.Describe() or "?"))
        local prov = {}
        for _, k in ipairs({ "judgement", "strike", "consecration", "holyShield", "swift", "bulwark", "bubble", "divProt", "loh" }) do
            if ns.Spells.Known(k) then
                local d, src = T.CdDuration(k)
                prov[#prov + 1] = string.format("%s %s s (%s)", k, tostring(d), src)
            end
        end
        add("Recharges de secours : " .. (#prov > 0 and table.concat(prov, " · ") or "aucune"))
    end
    local last = B.last
    if last then
        local st = last.st
        local function p(v) return v and string.format("%.0f %%", v) or "inconnue" end
        add(string.format("Dernier état : vie %s · mana %s · sceau %s (%s) · échos %d (%s, état %s) · cible %s (vie %s, élite/longue %s, Croisé %s)",
            p(st.hp), p(st.mana), tostring(st.seal), tostring(st.sealSrc), st.echo or 0, tostring(st.echoConf), tostring(st.echoState),
            tostring(st.t.hostile), p(st.t.hp), tostring(st.t.long), tostring(st.t.jotc)))
        local th = st.t.threat or {}
        add("Menace : lisible " .. tostring(th.known or false) .. " · statut " .. tostring(th.status) .. " · tank de la cible " .. tostring(th.tanking)
            .. " · autre tank " .. tostring(th.otherTank))
        local n = last.now
        local rej = {}
        for _, x in ipairs(n and n.rejected or {}) do rej[#rej + 1] = x.key .. " (" .. x.why .. ")" end
        add("Conseil : maintenant " .. tostring(n and n[1]) .. " [" .. tostring(n and n.confidence) .. "]"
            .. ((n and #n.unknowns > 0) and (" à vérifier : " .. table.concat(n.unknowns, ", ")) or "")
            .. (#rej > 0 and (" · écartés : " .. table.concat(rej, ", ")) or "")
            .. " · ensuite " .. tostring(last.next and last.next[1]))
        add("Enregistreur : " .. (ns.Recorder and ns.Recorder.Status() or "?") .. " · spécialisation détectée par " .. tostring(ns.Engine.specSource))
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
