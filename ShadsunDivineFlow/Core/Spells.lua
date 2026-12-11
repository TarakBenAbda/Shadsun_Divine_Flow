-- =============================================================================
-- Shadsun Divine Flow — Core/Spells.lua
-- Auteur : Tarak Ben Abda – décembre 2026
-- FR : Catalogue des sorts du paladin (WoW Forever 1.60.1), lecture du grimoire,
--      recharges, utilisabilité, portée et auras. Chaque appel à l'API du jeu
--      passe par une enveloppe qui accepte l'ancienne API (GetSpellInfo…) et la
--      nouvelle (C_Spell, C_SpellBook, C_UnitAuras), sous pcall.
--      Les noms affichés et lancés viennent du grimoire du client (langue du
--      jeu). Les noms français / anglais du catalogue ne servent que de secours
--      quand un identifiant n'est pas reconnu (sorts propres à Forever).
--      Lecture seule : aucun sort n'est lancé ici.
-- EN : Paladin spell catalogue, spellbook scan, cooldowns, usability, range,
--      auras. Old and new API wrappers under pcall. Read-only.
-- =============================================================================
local _, ns = ...
local U = ns.U
local S = {}
ns.Spells = S

-- -----------------------------------------------------------------------------
-- Catalogue : identifiant de rang 1 (ou du talent), noms de secours EN / FR.
-- Les identifiants marqués « Forever » viennent de Wowhead Forever et restent
-- à confirmer en jeu (/sdf diag affiche ce qui est reconnu).
-- Catalogue: rank-1 (or talent) spell ID, fallback EN / FR names.
-- -----------------------------------------------------------------------------
S.CATALOG = {
    -- Sceaux / seals
    command       = { id = 20375,   en = "Seal of Command",          fr = "Sceau d'autorité",          seal = true },
    righteousness = { id = 21084,   en = "Seal of Righteousness",    fr = "Sceau de piété",            seal = true },
    crusader      = { id = 21082,   en = "Seal of the Crusader",     fr = "Sceau du Croisé",           seal = true },
    wisdom        = { id = 20166,   en = "Seal of Wisdom",           fr = "Sceau de sagesse",          seal = true },
    light         = { id = 20165,   en = "Seal of Light",            fr = "Sceau de lumière",          seal = true },
    justiceSeal   = { id = 20164,   en = "Seal of Justice",          fr = "Sceau de justice",          seal = true },
    fury          = { id = 1311649, en = "Seal of Fury",             fr = "Sceau de fureur",           seal = true },   -- Forever
    -- Attaques / attacks
    judgement     = { id = 20271,   en = "Judgement",                fr = "Jugement" },
    strike        = { id = 679,     en = "Holy Strike",              fr = "Frappe sacrée" },                         -- Forever
    consecration  = { id = 26573,   en = "Consecration",             fr = "Consécration" },
    wrath         = { id = 24275,   en = "Hammer of Wrath",          fr = "Marteau de courroux" },
    exorcism      = { id = 879,     en = "Exorcism",                 fr = "Exorcisme" },
    holyWrath     = { id = 2812,    en = "Holy Wrath",               fr = "Colère divine" },
    holyShock     = { id = 20473,   en = "Holy Shock",               fr = "Horion sacré" },
    holyShield    = { id = 20925,   en = "Holy Shield",              fr = "Bouclier sacré" },
    hotr          = {               en = "Hammer of the Righteous",  fr = "Marteau du vertueux" },                   -- Forever
    swift         = { id = 1310994, en = "Swift Judgement",          fr = "Jugement rapide" },                       -- Forever
    justice       = { id = 853,     en = "Hammer of Justice",        fr = "Marteau de la justice" },
    repentance    = { id = 20066,   en = "Repentance",               fr = "Repentir" },
    -- Défense / defence
    bulwark       = { id = 1311015, en = "Templar's Bulwark",        fr = "Rempart de templier" },                   -- Forever
    bubble        = { id = 642,     en = "Divine Shield",            fr = "Bouclier divin" },
    divProt       = { id = 498,     en = "Divine Protection",        fr = "Protection divine" },
    loh           = { id = 633,     en = "Lay on Hands",             fr = "Imposition des mains" },
    flash         = { id = 19750,   en = "Flash of Light",           fr = "Éclair lumineux" },
    -- Soutien / support
    rf            = { id = 25780,   en = "Righteous Fury",           fr = "Fureur vertueuse" },
    might         = { id = 19740,   en = "Blessing of Might",        fr = "Bénédiction de puissance",  blessing = true },
    bWisdom       = { id = 19742,   en = "Blessing of Wisdom",       fr = "Bénédiction de sagesse",    blessing = true },
    kings         = { id = 20217,   en = "Blessing of Kings",        fr = "Bénédiction des rois",      blessing = true },
    retAura       = { id = 7294,    en = "Retribution Aura",         fr = "Aura de vindicte",          aura = true },
    devotion      = { id = 465,     en = "Devotion Aura",            fr = "Aura de dévotion",          aura = true },
    -- Aura de sainteté : retirée du jeu dans WoW Forever (non cataloguée)
    -- Sanctity Aura: removed from WoW Forever (not listed)
    concentration = { id = 19746,   en = "Concentration Aura",       fr = "Aura de concentration",     aura = true },
    cleanse       = { id = 4987,    en = "Cleanse",                  fr = "Épuration" },
    bop           = { id = 1022,    en = "Blessing of Protection",   fr = "Bénédiction de protection" },
    freedom       = { id = 1044,    en = "Blessing of Freedom",      fr = "Bénédiction de liberté" },
    favor         = { id = 20216,   en = "Divine Favor",             fr = "Faveur divine" },
}

-- Sorts d'aide : lancés sur la cible amicale si tu en as une, sinon sur toi
-- (jamais sur la cible « douce », l'allié le plus proche, choisie par le jeu).
-- Helpful spells: cast on your friendly target if any, otherwise on yourself
-- (never on the game's soft target, the nearest ally).
S.HELPFUL = { might = true, bWisdom = true, kings = true, bop = true, freedom = true, cleanse = true,
    loh = true, flash = true }

-- Texte de macro d'un sort d'aide / macro text of a helpful spell
function S.HelpMacro(key)
    return "/cast [@target,help,nodead][@player] " .. S.Name(key)
end

-- Effets observés (auras), sans bouton / observed auras, no button
S.EFFECTS = {
    jotc        = { id = 21183,  en = "Judgement of the Crusader", fr = "Jugement du Croisé" },
    jow         = { id = 20186,  en = "Judgement of Wisdom",       fr = "Jugement de sagesse" },
    forbearance = { id = 25771,  en = "Forbearance",               fr = "Longanimité" },
    echoCommand = {              en = "Echo of Command",           fr = "Écho d'autorité" },                         -- Forever
    unsealed    = { id = 1310735, en = "Unsealed Wrath",           fr = "Courroux descellé" },                       -- Forever
}

S.CREATURE = {
    undead = { ["undead"] = true, ["mort-vivant"] = true },
    demon = { ["demon"] = true, ["démon"] = true },
}

local BOOK = (BOOKTYPE_SPELL or "spell")
S.resolved = {}       -- clé → { name, icon, known, source }
S.book = {}           -- nom normalisé → nom réel
S.bookIds = {}        -- identifiant → nom réel
S.effectNames = {}    -- clé d'effet → { noms normalisés }

-- -----------------------------------------------------------------------------
-- Enveloppes d'API / API wrappers
-- -----------------------------------------------------------------------------
local function try(fn, ...)
    if type(fn) ~= "function" then return false end
    return pcall(fn, ...)
end

-- Nom et icône d'un sort (identifiant ou nom) / spell name and icon
function S.Info(spell)
    if spell == nil then return nil end
    if C_Spell and C_Spell.GetSpellInfo then
        local ok, info = try(C_Spell.GetSpellInfo, spell)
        if ok and type(info) == "table" and info.name then return info.name, info.iconID, info.spellID end
    end
    local ok, name, _, icon, _, _, _, id = try(GetSpellInfo, spell)
    if ok and name then return name, icon, id end
    return nil
end

function S.Texture(spell)
    if C_Spell and C_Spell.GetSpellTexture then
        local ok, t = try(C_Spell.GetSpellTexture, spell)
        if ok and t then return t end
    end
    local ok, t = try(GetSpellTexture, spell)
    if ok and t then return t end
    local _, icon = S.Info(spell)
    return icon
end

-- Début et durée de la recharge ; 3e valeur vraie si le jeu les cache (combat).
-- Cooldown start and duration; 3rd value true when hidden by the client.
local function isSecret(v) return issecretvalue ~= nil and v ~= nil and issecretvalue(v) or false end
function S.RawCooldown(spell)
    if C_Spell and C_Spell.GetSpellCooldown then
        local ok, info = try(C_Spell.GetSpellCooldown, spell)
        if ok and type(info) == "table" then
            if isSecret(info.startTime) or isSecret(info.duration) then return 0, 0, true end
            return tonumber(info.startTime) or 0, tonumber(info.duration) or 0, false
        end
    end
    local ok, start, duration = try(GetSpellCooldown, spell)
    if ok and start ~= nil then
        if isSecret(start) or isSecret(duration) then return 0, 0, true end
        return tonumber(start) or 0, tonumber(duration) or 0, false
    end
    return 0, 0, false
end

-- Utilisable ? (utilisable, manque de mana) / usable, out of mana
-- Valeur cachée par le jeu : supposée utilisable (le jeu refusera sinon).
-- Hidden value: assumed usable (the game refuses otherwise).
function S.PlainUsable(usable, noMana)
    if isSecret(usable) then usable = true end
    if isSecret(noMana) then noMana = false end
    return usable and true or false, noMana and true or false
end
function S.RawUsable(spell)
    if C_Spell and C_Spell.IsSpellUsable then
        local ok, usable, noMana = try(C_Spell.IsSpellUsable, spell)
        if ok then return S.PlainUsable(usable, noMana) end
    end
    local ok, usable, noMana = try(IsUsableSpell, spell)
    if ok then return S.PlainUsable(usable, noMana) end
    return true, false
end

-- Portée : true, false, ou nil (inconnue / sans objet)
function S.RawInRange(spell, unit)
    local ok, r
    if C_Spell and C_Spell.IsSpellInRange then
        ok, r = try(C_Spell.IsSpellInRange, spell, unit or "target")
        r = U.Plain(r)
        if ok then if r == nil then return nil end return (r == true or r == 1) end
    end
    ok, r = try(IsSpellInRange, spell, unit or "target")
    r = U.Plain(r)
    if ok and r ~= nil then return r == 1 end
    return nil
end

-- Auras d'une unité : liste { name, norm, icon, count, source, spellId,
-- duration, expires }. En combat, le jeu cache ces champs (valeurs secrètes) :
-- pour toi, l'aura est alors retrouvée par son numéro d'instance (Tracker).
-- S.hidden indique ce qui était caché au dernier relevé.
-- Unit auras. In combat, fields are hidden (secret); your own auras are then
-- recalled by instance ID (Tracker). S.hidden tells what was hidden.
S.hidden = {}
function S.Auras(unit, filter)
    local out = {}
    local T = ns.Tracker
    local mine = (unit == "player" and (filter or "HELPFUL") == "HELPFUL" and T ~= nil)
    local raw = {}
    local hidden = { names = false, counts = false, failed = false, unit = unit }
    for i = 1, 40 do
        local name, icon, count, source, spellId, duration, expires, instance
        local got = false
        if C_UnitAuras and C_UnitAuras.GetAuraDataByIndex then
            local ok, a = try(C_UnitAuras.GetAuraDataByIndex, unit, i, filter)
            -- Lecture refusée par le jeu (combat) : à signaler, pas « aucune aura »
            -- Read refused by the client (combat): flagged, not "no aura"
            if not ok then hidden.failed = tostring(a or "?"); break end
            if ok and type(a) == "table" then
                got = true
                name, icon, count, source, spellId = a.name, a.icon, a.applications, a.sourceUnit, a.spellId
                duration, expires, instance = a.duration, a.expirationTime, U.Plain(a.auraInstanceID)
            elseif ok then
                break
            end
        end
        if not got and UnitAura then
            local ok, n, ic, c, _, dur, exp, src, _, _, sid = try(UnitAura, unit, i, filter)
            if not ok and type(UnitAura) == "function" then hidden.failed = tostring(n or "?"); break end
            if ok and n ~= nil then got = true; name, icon, count, source, spellId, duration, expires = n, ic, c, src, sid, dur, exp end
        end
        if not got then break end
        raw[#raw + 1] = { name = name, icon = icon, count = count, source = source, spellId = spellId,
                          duration = duration, expires = expires, instance = instance }
    end
    -- Nouvelles instances au nom caché (pour reconnaître l'effet d'un sort lancé)
    -- New instances with a hidden name (to recognise the effect of a cast)
    local seen, newHidden = {}, 0
    for _, r in ipairs(raw) do
        if r.instance then
            seen[r.instance] = true
            if unit == "player" and T then T.auraIds[r.instance] = true end
        end
        if mine and isSecret(r.name) and r.instance and not T.inst[r.instance] and not T.prev[r.instance] then
            newHidden = newHidden + 1
        end
    end
    local now = GetTime()
    for _, r in ipairs(raw) do
        local name, icon, count = U.Plain(r.name), U.Plain(r.icon), U.Plain(r.count)
        if isSecret(r.count) then hidden.counts = true end
        local entry
        if type(name) == "string" then
            entry = { name = name, norm = U.Norm(name), icon = icon, count = tonumber(count) or 0, source = U.Plain(r.source),
                      spellId = U.Plain(r.spellId), duration = tonumber(U.Plain(r.duration)) or 0,
                      expires = tonumber(U.Plain(r.expires)) or 0, instance = r.instance }
            -- Nom lisible mais nombre caché : signalé (pas de « 1 » inventé)
            -- Readable name but hidden count: flagged (no made-up "1")
            if isSecret(r.count) then entry.countHidden = true end
            if mine then T.Remember(r.instance, entry) end
        else
            hidden.names = true
            local known = mine and T.Recall(r.instance, not T.prev[r.instance], newHidden, now)
            if known then
                entry = {}
                for k, v in pairs(known) do entry[k] = v end
                entry.recalled = true
                entry.instance = r.instance
                -- Charges : lisibles à part ? sinon dernière valeur connue, marquée
                -- Stacks: readable on their own? else last known value, flagged
                if type(count) == "number" then entry.count = count else entry.countHidden = true end
            end
        end
        if entry then out[#out + 1] = entry end
    end
    -- Lecture refusée : rien n'a disparu, on n'oublie rien
    -- Read refused: nothing vanished, forget nothing
    if mine and not hidden.failed then T.EndScan(seen) end
    S.hidden[unit .. (filter or "HELPFUL")] = hidden
    if hidden.names and T then T.hidden.auras = true end
    if hidden.counts and T then T.hidden.counts = true end
    if hidden.failed and T then T.hidden.failed = hidden.failed end
    -- Relevé gardé pour le diagnostic (le dernier en combat)
    -- Kept for the diagnostic (last one in combat)
    if mine and T and InCombatLockdown and InCombatLockdown() then
        local names = {}
        for _, a in ipairs(out) do names[#names + 1] = tostring(a.name) .. (a.countHidden and "(x?)" or (a.count > 0 and ("x" .. a.count) or "")) end
        T.combatRead = { n = #raw, kept = #out, failed = hidden.failed, names = table.concat(names, ", "),
            namesHidden = hidden.names, countsHidden = hidden.counts }
    end
    return out
end

-- Débuff que TU peux retirer sur toi (filtre « HARMFUL|RAID » du jeu :
-- poison, maladie, magie selon tes sorts). Trois méthodes, car le jeu peut en
-- refuser certaines en combat. Renvoie true, false, ou nil (inconnu).
-- Debuff YOU can dispel on yourself (game's "HARMFUL|RAID" filter).
-- Three methods; returns true, false or nil (unknown).
function S.Dispellable(unit)
    unit = unit or "player"
    local F = "HARMFUL|RAID"
    local CU = C_UnitAuras
    local T = ns.Tracker
    -- Chaque méthode répond true, false ou nil (refus) ; un « oui » l'emporte,
    -- car en combat le jeu peut répondre « rien » à tort (vu pour les échos).
    -- Each method answers true, false or nil; a "yes" wins.
    local answers = {}
    local function plain(v) if v == nil or isSecret(v) then return nil end return v end
    if CU and CU.GetAuraDataByIndex then
        local ok, a = try(CU.GetAuraDataByIndex, unit, 1, F)
        answers.index = ok and (a ~= nil) or nil
    end
    if CU and CU.GetAuraSlots then
        local ok, n = pcall(function() return select("#", CU.GetAuraSlots(unit, F)) end)
        answers.slots = (ok and type(n) == "number") and (n > 1) or nil
    end
    if CU and CU.GetUnitAuraInstanceIDs then
        local ok, n = pcall(function() local ids = CU.GetUnitAuraInstanceIDs(unit, F); return ids and #ids or 0 end)
        answers.ids = (ok and type(n) == "number") and (n > 0) or nil
    end
    -- 4e méthode : débuffs suivis par leur numéro (événements d'aura), filtre
    -- « que tu peux retirer » demandé pour chacun.
    -- 4th method: auras tracked by instance ID, dispel filter asked for each.
    if unit == "player" and T and T.auraIds and CU and CU.IsAuraFilteredOutByInstanceID then
        local any, got = false, false
        for id in pairs(T.auraIds) do
            local ok, out = pcall(CU.IsAuraFilteredOutByInstanceID, unit, id, F)
            if ok then out = plain(out) else out = nil end
            if out ~= nil then got = true end
            if out == false then any = true end      -- pas filtré = débuff retirable
        end
        if got then answers.tracked = any end
    end
    if not (CU and CU.GetAuraDataByIndex) and UnitAura then
        local ok, n = try(UnitAura, unit, 1, F)
        answers.legacy = ok and (n ~= nil) or nil
    end
    if T then T.dispelAnswers = answers end
    local result
    for _, v in pairs(answers) do
        if v == true then return true end
        if v == false then result = false end
    end
    return result
end

-- -----------------------------------------------------------------------------
-- Grimoire / spellbook
-- -----------------------------------------------------------------------------
local function addBook(name, id)
    if type(name) ~= "string" or name == "" then return end
    S.book[U.Norm(name)] = name
    if id then S.bookIds[id] = name end
end

local function scanLegacy()
    if not (GetNumSpellTabs and GetSpellTabInfo and GetSpellBookItemName) then return false end
    local okN, nTabs = pcall(GetNumSpellTabs)
    if not okN or not nTabs then return false end
    for tab = 1, nTabs do
        local ok, _, _, offset, num = pcall(GetSpellTabInfo, tab)
        if ok and offset and num then
            for i = offset + 1, offset + num do
                local okName, name = pcall(GetSpellBookItemName, i, BOOK)
                local id
                if GetSpellBookItemInfo then
                    local okInfo, kind, sid = pcall(GetSpellBookItemInfo, i, BOOK)
                    if okInfo and (kind == "SPELL" or kind == nil) then id = sid end
                end
                if okName then addBook(name, id) end
            end
        end
    end
    return true
end

local function scanModern()
    local SB = C_SpellBook
    if not (SB and SB.GetNumSpellBookSkillLines and SB.GetSpellBookSkillLineInfo and SB.GetSpellBookItemInfo) then return false end
    local bank = (Enum and Enum.SpellBookSpellBank and Enum.SpellBookSpellBank.Player) or 0
    local okN, n = pcall(SB.GetNumSpellBookSkillLines)
    if not okN or not n then return false end
    for line = 1, n do
        local ok, info = pcall(SB.GetSpellBookSkillLineInfo, line)
        if ok and type(info) == "table" and info.itemIndexOffset then
            for i = info.itemIndexOffset + 1, info.itemIndexOffset + (info.numSpellBookItems or 0) do
                local okI, item = pcall(SB.GetSpellBookItemInfo, i, bank)
                if okI and type(item) == "table" then addBook(item.name, item.spellID or item.actionID) end
            end
        end
    end
    return true
end

local function namesOf(entry)
    local list = {}
    local local_ = entry.id and S.Info(entry.id)
    if local_ then list[#list + 1] = local_ end
    if entry.fr then list[#list + 1] = entry.fr end
    if entry.en then list[#list + 1] = entry.en end
    return list
end

-- Relit le grimoire et résout chaque sort du catalogue.
-- Rescans the spellbook and resolves every catalogue spell.
function S.Scan()
    wipe(S.book); wipe(S.bookIds)
    S.scanMode = scanLegacy() and "legacy" or (scanModern() and "modern" or "none")
    local nKnown = 0
    for key, e in pairs(S.CATALOG) do
        local r = { known = false }
        local display
        for _, n in ipairs(namesOf(e)) do
            display = display or n
            local real = S.book[U.Norm(n)]
            if real then r.name, r.known = real, true; break end
        end
        if not r.known and e.id and S.bookIds[e.id] then r.name, r.known = S.bookIds[e.id], true end
        if not r.known and e.id and IsPlayerSpell then
            local ok, v = pcall(IsPlayerSpell, e.id)
            if ok and v then r.known = true; r.name = S.Info(e.id) end
        end
        r.name = r.name or display or key
        r.icon = (r.known and S.Texture(r.name)) or (e.id and S.Texture(e.id)) or 134400
        S.resolved[key] = r
        if r.known then nKnown = nKnown + 1 end
    end
    for key, e in pairs(S.EFFECTS) do
        local set = {}
        for _, n in ipairs(namesOf(e)) do set[#set + 1] = U.Norm(n) end
        S.effectNames[key] = set
    end
    S.nKnown = nKnown
    if ns.Tracker then ns.Tracker.Index() end
    return nKnown
end

function S.Get(key) return S.resolved[key] end
function S.Known(key) local r = S.resolved[key]; return r and r.known or false end
function S.Name(key) local r = S.resolved[key]; return r and r.name or key end
function S.Icon(key) local r = S.resolved[key]; return r and r.icon or 134400 end

-- Recharge restante en secondes, hors recharge globale (≤ 1,5 s).
-- Lisible : utilisée (et sa durée apprise) ; cachée en combat : recharge
-- suivie depuis ton dernier lancement.
-- Remaining cooldown, ignoring the GCD. Readable: used (duration learned);
-- hidden in combat: tracked from your last cast.
function S.CooldownInfo(key, now)
    now = now or GetTime()
    local T = ns.Tracker
    local start, duration, secret = S.RawCooldown(S.Name(key))
    if secret then
        if T then T.hidden.cooldowns = true; return T.Cooldown(key, now) end
        return 0, 0
    end
    if start and start > 0 and duration and duration > 1.6 then
        if T then T.LearnCooldown(key, duration); T.cdStart[key] = start end
        return start, duration
    end
    if T and T.cdStart[key] and start == 0 then T.cdStart[key] = nil end
    return start or 0, duration or 0
end

function S.Remaining(key, now)
    if not S.Known(key) then return math.huge end
    now = now or GetTime()
    local start, duration = S.CooldownInfo(key, now)
    if not start or start == 0 or duration == 0 then return 0 end
    if duration <= 1.6 then return 0 end
    local rem = start + duration - now
    return rem > 0 and rem or 0
end

function S.Ready(key, now, slack)
    return S.Remaining(key, now) <= (slack or 0.25)
end

function S.Usable(key)
    if not S.Known(key) then return false, false end
    return S.RawUsable(S.Name(key))
end

-- -----------------------------------------------------------------------------
-- Correspondance d'auras / aura matching
-- -----------------------------------------------------------------------------
function S.HasEffect(list, key)
    local names = S.effectNames[key]
    if not names then return false end
    for _, a in ipairs(list) do
        for _, n in ipairs(names) do if a.norm == n then return true, a end end
    end
    return false
end

-- Aura portant le nom d'un sort du catalogue (sceau, aura, bouclier…)
function S.HasSpellAura(list, key, contains)
    local r = S.resolved[key]
    if not r then return false end
    local target = U.Norm(r.name)
    for _, a in ipairs(list) do
        if a.norm == target or (contains and a.norm and a.norm:find(target, 1, true)) then return true, a end
    end
    return false
end
