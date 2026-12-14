-- =============================================================================
-- Shadsun Divine Flow — Core/Recorder.lua
-- Auteur : Tarak Ben Abda – décembre 2026
-- FR : Enregistreur de combat, pour vérifier en jeu ce que le moteur a vu et
--      décidé. Commandes : /sdf record start | stop | export | clear | status.
--      Seulement les changements (cible, sceau, lancements, recommandation,
--      rejets, informations indisponibles, alertes, erreurs) : rien n'est écrit
--      à chaque image. Tampon circulaire de 1500 lignes, gardé dans les
--      réglages du personnage (local, jamais envoyé). Export en texte brut.
-- EN : Combat recorder. Only changes are logged; 1500-line ring buffer kept
--      in the character's saved variables (local only). Plain-text export.
-- =============================================================================
local _, ns = ...
local U = ns.U
local R = {}
ns.Recorder = R

R.MAX = 1500
R.last = {}           -- dernières valeurs écrites, par sujet / last values per topic

local function store()
    local db = ns.db
    if not db then return nil end
    if type(db.record) ~= "table" then db.record = {} end
    local r = db.record
    if type(r.lines) ~= "table" then r.lines = {} end
    r.head = tonumber(r.head) or 0
    r.count = tonumber(r.count) or 0
    return r
end

function R.On()
    local r = store()
    return r and r.on == true or false
end

-- Ajoute une ligne (seulement si l'enregistrement est actif)
-- Adds a line (only while recording)
function R.Log(kind, fmt, ...)
    local r = store()
    if not (r and r.on) then return end
    local ok, text = pcall(string.format, fmt, ...)
    if not ok then text = tostring(fmt) end
    local t = (GetTime() - (r.t0 or GetTime()))
    local line = string.format("%7.1f %-8s %s", t, kind, text)
    r.head = (r.head % R.MAX) + 1
    r.lines[r.head] = line
    r.count = math.min(R.MAX, r.count + 1)
end

-- N'écrit que si la valeur a changé pour ce sujet / logs only on change
function R.Change(topic, value, fmt, ...)
    if not R.On() then return end
    value = tostring(value)
    if R.last[topic] == value then return end
    R.last[topic] = value
    R.Log(topic, fmt, ...)
end

local function header()
    local E, S = ns.Engine, ns.Spells
    local lines = {}
    local build = "?"
    if GetBuildInfo then
        local ok, v, b = pcall(GetBuildInfo)
        if ok then build = tostring(U.Plain(v)) .. " (" .. tostring(U.Plain(b)) .. ")" end
    end
    local level = UnitLevel and U.Plain(select(2, pcall(UnitLevel, "player"))) or "?"
    lines[#lines + 1] = string.format("Shadsun Divine Flow %s · client %s · niveau %s", ns.version, build, tostring(level))
    local spec = E and E.Spec and E.Spec() or "?"
    local t = E and E.talents or {}
    lines[#lines + 1] = string.format("Spécialisation %s (talents lus : Protection %s, Vindicte %s ; détection %s)",
        tostring(spec), tostring(t.prot or "?"), tostring(t.ret or "?"), tostring(E and E.specSource or "?"))
    local known = {}
    if S then for k in pairs(S.CATALOG) do if S.Known(k) then known[#known + 1] = k end end end
    table.sort(known)
    lines[#lines + 1] = "Sorts connus : " .. table.concat(known, ", ")
    local B = ns.Bar
    local sit = B and B.page and ns.Situations.Get(B.page)
    lines[#lines + 1] = "Situation : " .. tostring(sit and sit.id or "?")
    return lines
end

function R.Start()
    local r = store()
    if not r then return end
    wipe(R.last)
    r.on, r.t0 = true, GetTime()
    r.started = date and date("%Y-%m-%d %H:%M") or "?"
    for _, l in ipairs(header()) do R.Log("début", "%s", l) end
end

function R.Stop()
    local r = store()
    if not r or not r.on then return end
    R.Log("fin", "Enregistrement arrêté")
    r.on = false
end

function R.Clear()
    local r = store()
    if not r then return end
    local on = r.on
    r.lines, r.head, r.count = {}, 0, 0
    wipe(R.last)
    if on then r.t0 = GetTime(); for _, l in ipairs(header()) do R.Log("début", "%s", l) end end
end

function R.Status()
    local r = store()
    if not r then return "?" end
    local TR = ns.T
    return TR("%s · %d ligne(s) sur %d", TR(r.on and "en cours" or "arrêté"), r.count, R.MAX)
end

-- Texte complet, du plus ancien au plus récent / full text, oldest first
function R.Export()
    local r = store()
    if not r then return "" end
    local out = { "Enregistrement Shadsun Divine Flow — " .. tostring(r.started or "?") .. " — " .. R.Status() }
    local first = (r.count < R.MAX) and 1 or ((r.head % R.MAX) + 1)
    for i = 0, r.count - 1 do
        local idx = ((first - 1 + i) % R.MAX) + 1
        local l = r.lines[idx]
        if l then out[#out + 1] = l end
    end
    return table.concat(out, "\n")
end

-- Appelé par la barre à chaque évaluation : écrit seulement les changements.
-- Called by the bar on every evaluation: logs changes only.
function R.Observe(sit, st, now, nxt, alerts)
    if not R.On() then return end
    local S = ns.Spells
    R.Change("flow", sit and sit.id, "Situation : %s", tostring(sit and sit.id))
    local t = st.t or {}
    R.Change("target", tostring(t.exists) .. tostring(t.hostile) .. tostring(t.long), "Cible : %s",
        t.exists and ((t.hostile and "ennemie" or "non hostile") .. (t.long and ", longue" or "")) or "aucune")
    R.Change("seal", tostring(st.seal) .. ":" .. tostring(st.sealSrc), "Sceau : %s (%s)", tostring(st.seal), tostring(st.sealSrc))
    R.Change("info", tostring(st.hpKnown) .. tostring(st.manaKnown) .. tostring(st.hidden and st.hidden.auras) .. tostring(st.hidden and st.hidden.cooldowns),
        "Infos : vie %s, mana %s, auras %s, recharges %s",
        st.hpKnown and "lue" or "inconnue", st.manaKnown and "lu" or "inconnu",
        (st.hidden and st.hidden.auras) and "cachées" or "lues", (st.hidden and st.hidden.cooldowns) and "cachées" or "lues")
    R.Change("echo", tostring(st.echoState) .. tostring(st.echo) .. tostring(st.echoConf), "Échos : état %s, nombre %s (%s)",
        tostring(st.echoState), tostring(st.echo), tostring(st.echoConf))
    if now then
        local rej = {}
        for _, x in ipairs(now.rejected or {}) do rej[#rej + 1] = x.key .. "=" .. x.why end
        R.Change("reco", now.key .. now.confidence .. (now.step or ""),
            "Maintenant : %s [%s] %s%s%s", now.key, now.confidence, tostring(now.reason),
            (#(now.unknowns or {}) > 0) and (" · à vérifier : " .. table.concat(now.unknowns, ", ")) or "",
            (#rej > 0) and (" · écartés : " .. table.concat(rej, ", ")) or "")
    else
        R.Change("reco", "none", "Maintenant : rien")
    end
    R.Change("next", nxt and nxt.key or "none", "Ensuite : %s", nxt and (nxt.key .. " (" .. tostring(nxt.reason) .. ")") or "rien")
    for _, a in ipairs(alerts or {}) do
        R.Change("alert:" .. tostring(a.key or a[1]), "on", "Alerte : %s", tostring(a[1]))
    end
    if S and st.cds then
        for k, c in pairs(st.cds) do
            R.Change("cd:" .. k, c.state .. c.source, "Recharge %s : %s (%s%s)", k, c.state, c.source, c.confirmed and ", confirmée" or ", estimée")
        end
    end
    local seq = ns.Sequence and ns.Sequence.Describe() or "aucun"
    R.Change("seq", seq, "Enchaînement : %s", seq)
end

-- Enregistrement en cours avant un rechargement : il continue
-- Recording running before a reload: it goes on
ns.OnLogin(function()
    local r = store()
    if r and r.on then
        r.t0 = GetTime()
        R.Log("début", "Reprise après chargement (temps remis à zéro)")
        for _, l in ipairs(header()) do R.Log("début", "%s", l) end
    end
end)
