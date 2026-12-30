-- =============================================================================
-- Shadsun Divine Flow — tests/run_tests.lua
-- Auteur : Tarak Ben Abda – décembre 2026
-- FR : Tests hors jeu sous Lua 5.1 avec le client simulé strict (wowmock.lua).
--      Ce n'est PAS le jeu : les gestionnaires sécurisés, le grimoire et les
--      auras sont simulés. Usage : lua5.1 run_tests.lua [dossier de l'add-on]
-- EN : Offline test runner (Lua 5.1, strict simulated client).
-- =============================================================================
local rprint = print
rprint(string.rep("=", 70))
rprint(" Shadsun Divine Flow — tests hors jeu / offline tests")
rprint(" Auteur : Tarak Ben Abda")
rprint(string.rep("=", 70))
local HERE = (arg[0]:match("^(.*[/\\])") or "./")
local ADDON = arg[1] or (HERE .. "../ShadsunDivineFlow")
local M = dofile(HERE .. "wowmock.lua")
local passed, failed, results = 0, 0, {}
local function check(name, cond, detail)
    if cond then passed = passed + 1; results[#results + 1] = "  OK    " .. name
    else failed = failed + 1; results[#results + 1] = "  ÉCHEC " .. name .. (detail and (" — " .. tostring(detail)) or "") end
end
local function section(t) results[#results + 1] = "-- " .. t end

-- -----------------------------------------------------------------------------
-- Données simulées : paladine niveau 53, client français
-- Simulated data: level 53 paladin, French client
-- -----------------------------------------------------------------------------
-- id → { nom français, icône } ; les identifiants propres à Forever sont
-- volontairement inconnus de GetSpellInfo pour tester le secours par nom.
local SPELLS = {
    [20375] = { "Sceau d’autorité", 132347 }, [21084] = { "Sceau de piété", 132325 }, [21082] = { "Sceau du Croisé", 135924 },
    [20166] = { "Sceau de sagesse", 135960 }, [20165] = { "Sceau de lumière", 135917 }, [20164] = { "Sceau de justice", 135971 },
    [20271] = { "Jugement", 135959 }, [679] = { "Frappe sacrée", 135891 }, [26573] = { "Consécration", 135926 },
    [24275] = { "Marteau de courroux", 132326 }, [879] = { "Exorcisme", 135903 }, [2812] = { "Colère divine", 135902 },
    [20473] = { "Horion sacré", 135972 }, [20925] = { "Bouclier sacré", 135880 }, [853] = { "Marteau de la justice", 135963 },
    [20066] = { "Repentir", 135942 }, [642] = { "Bouclier divin", 135896 }, [498] = { "Protection divine", 135954 },
    [633] = { "Imposition des mains", 135928 }, [19750] = { "Éclair lumineux", 135907 }, [25780] = { "Fureur vertueuse", 135962 },
    [19740] = { "Bénédiction de puissance", 135906 }, [19742] = { "Bénédiction de sagesse", 135970 }, [20217] = { "Bénédiction des rois", 135995 },
    [7294] = { "Aura de vindicte", 135873 }, [465] = { "Aura de dévotion", 135893 }, [20218] = { "Aura de sainteté", 135934 },
    [19746] = { "Aura de concentration", 135933 }, [4987] = { "Épuration", 135949 }, [1022] = { "Bénédiction de protection", 135964 },
    [1044] = { "Bénédiction de liberté", 135968 }, [20216] = { "Faveur divine", 135915 },
    [21183] = { "Jugement du Croisé", 135924 }, [20186] = { "Jugement de sagesse", 135960 }, [25771] = { "Longanimité", 136066 },
}
local NAME_ICON = {}
for _, v in pairs(SPELLS) do NAME_ICON[v[1]] = v[2] end
-- Sorts propres à Forever (inconnus par identifiant) / Forever-only spells
NAME_ICON["Sceau de fureur"] = 135930; NAME_ICON["Rempart de templier"] = 135874
NAME_ICON["Jugement rapide"] = 135961; NAME_ICON["Marteau du vertueux"] = 236253

local RET_BOOK = { "Attaque", "Sceau d’autorité", "Sceau de piété", "Sceau du Croisé", "Sceau de sagesse", "Sceau de lumière",
    "Jugement", "Frappe sacrée", "Consécration", "Marteau de courroux", "Exorcisme", "Colère divine", "Marteau de la justice",
    "Repentir", "Bouclier divin", "Protection divine", "Imposition des mains", "Éclair lumineux", "Fureur vertueuse",
    "Bénédiction de puissance", "Bénédiction de sagesse", "Bénédiction des rois", "Aura de vindicte", "Aura de dévotion",
    "Aura de sainteté", "Épuration", "Bénédiction de protection", "Bénédiction de liberté", "Sceau de fureur", "Jugement rapide" }
local book = RET_BOOK

local unit, auras, cds, usable, nomana, bindings, cvars, talents
local function resetWorld()
    unit = {
        player = { exists = true, hp = 9000, max = 9000, mana = 5000, maxMana = 5000, class = "PALADIN", level = 53 },
        target = { exists = false },
        targettarget = { exists = false },
    }
    auras = { player = { HELPFUL = {}, HARMFUL = {} }, target = { HELPFUL = {}, HARMFUL = {} } }
    cds, usable, nomana = {}, {}, {}
    cvars = { ActionButtonUseKeyDown = "1" }
    talents = { 0, 5, 31 }
end
bindings = {}

local function installGlobals()
    M.ResetEvents()
    M.timers = {}
    M.combat = false
    M.casts = {}
    _G.CreateFrame = M.CreateFrame
    _G.SecureHandlerSetFrameRef = M.SecureHandlerSetFrameRef
    _G.wipe = function(t) for k in pairs(t) do t[k] = nil end return t end
    _G.tinsert = table.insert
    _G.date = os.date
    _G.GetTime = function() return M.time end
    _G.debugstack = function() return "(pile simulée)" end
    _G.print = function(...)
        local t = {}
        for i = 1, select("#", ...) do t[#t + 1] = tostring(select(i, ...)) end
        M.printed[#M.printed + 1] = table.concat(t, " ")
    end
    _G.GetLocale = function() return M.locale end
    _G.GetBuildInfo = function() return "1.60.1", "70938", "Nov 2026", 16001 end
    _G.InCombatLockdown = function() return M.combat end
    _G.IsShiftKeyDown = function() return M.shift end
    _G.IsControlKeyDown = function() return M.ctrl end
    _G.IsAltKeyDown = function() return M.alt end
    _G.C_Timer = { After = function(_, fn) table.insert(M.timers, fn) end }
    _G.GetCVar = function(n) return cvars[n] end
    _G.GetCVarBool = function(n) return cvars[n] == "1" end
    _G.ReloadUI = function() M.reloaded = true end
    _G.PlaySound = function() M.sounds = (M.sounds or 0) + 1 end
    _G.SOUNDKIT = { RAID_WARNING = 8959 }
    -- Raccourcis / bindings
    _G.GetBindingKey = function(action)
        local out = {}
        for k, a in pairs(bindings) do if a == action then out[#out + 1] = k end end
        table.sort(out)
        return unpack(out)
    end
    _G.GetBindingAction = function(k) return bindings[k] or "" end
    _G.GetBindingText = function(k) return k end
    _G.GetBindingName = function(a) return ({ TOGGLEWORLDMAP = "Ouvrir la carte" })[a] or a end
    _G.SetBinding = function(k, a)
        if M.combat then error("mock: SetBinding bloqué en combat") end
        bindings[k] = a
        M.FireEvent("UPDATE_BINDINGS")
        return true
    end
    -- Liste des actions du jeu / game binding list
    local cmds = { "TARGETNEARESTENEMY", "TARGETPREVIOUSENEMY", "TARGETMOUSEOVER", "TARGETLASTTARGET", "ASSISTTARGET", "NAMEPLATES", "STARTATTACK" }
    if M.missingCommand then for i = #cmds, 1, -1 do if cmds[i] == M.missingCommand then table.remove(cmds, i) end end end
    _G.GetNumBindings = function() return #cmds end
    _G.GetBinding = function(i) return cmds[i], "TARGETING" end
    -- Macros du jeu : limites et blocage en combat du vrai client
    -- Game macros: real client limits, blocked in combat
    M.macros = M.keepMacros or { general = {}, char = {} }
    local function noCombat(n) if M.combat then error("mock: " .. n .. " bloqué en combat") end end
    local function nchars(s) return select(2, s:gsub("[^\128-\191]", "")) end
    local function macroAt(i) if i > 120 then return M.macros.char[i - 120] end return M.macros.general[i] end
    _G.GetNumMacros = function() return #M.macros.general, #M.macros.char end
    _G.GetMacroInfo = function(i) local m = type(i) == "number" and macroAt(i); if m then return m.name, m.icon, m.body end end
    _G.GetMacroIndexByName = function(n)
        for i, m in ipairs(M.macros.general) do if m.name == n then return i end end
        for i, m in ipairs(M.macros.char) do if m.name == n then return 120 + i end end
        return 0
    end
    _G.CreateMacro = function(n, icon, body, per)
        noCombat("CreateMacro")
        assert(nchars(n) <= 16, "nom trop long"); assert(#body <= 255, "texte trop long"); assert(icon ~= nil)
        local list = per and M.macros.char or M.macros.general
        if #list >= (per and 18 or 120) then error("limite de macros atteinte") end
        list[#list + 1] = { name = n, icon = icon, body = body }
        return (per and 120 or 0) + #list
    end
    _G.EditMacro = function(i, n, icon, body) noCombat("EditMacro"); local m = macroAt(i); m.name, m.icon, m.body = n or m.name, icon or m.icon, body or m.body; return i end
    _G.PickupMacro = function(i) noCombat("PickupMacro"); M.cursor = macroAt(i) end
    _G.UnitName = function(n) return (unit[n] or {}).name end
    _G.SaveBindings = function() M.savedBindings = (M.savedBindings or 0) + 1 end
    _G.GetCurrentBindingSet = function() return 2 end
    -- Sorts / spells (ancienne API seulement : C_Spell absent comme en Classic)
    _G.GetSpellInfo = function(s)
        if type(s) == "number" then local v = SPELLS[s]; if v then return v[1], nil, v[2], 0, 0, 0, s end return nil end
        for _, n in ipairs(book) do if n == s then return n, nil, NAME_ICON[n] or 134400 end end
        return nil
    end
    _G.GetSpellTexture = function(s)
        if type(s) == "number" then local v = SPELLS[s]; return v and v[2] end
        return NAME_ICON[s]
    end
    _G.GetSpellCooldown = function(s) local c = cds[s]; if c then return c[1], c[2], 1 end return 0, 0, 1 end
    _G.IsUsableSpell = function(s) if nomana[s] then return false, true end return usable[s] ~= false, false end
    _G.IsSpellInRange = function() return 1 end
    _G.BOOKTYPE_SPELL = "spell"
    _G.GetNumSpellTabs = function() return 2 end
    _G.GetSpellTabInfo = function(tab)
        if tab == 1 then return "Général", 0, 0, 1 end
        return "Paladin", 0, 1, #book - 1
    end
    _G.GetSpellBookItemName = function(i) return book[i] end
    _G.GetSpellBookItemInfo = function(i) return "SPELL", nil end
    _G.GetTalentTabInfo = function(i) return "Onglet " .. i, 0, talents[i] or 0, "fond" end
    -- Unités / units
    local function u(n) return unit[n] or { exists = false } end
    _G.UnitClass = function() return "Paladin", u("player").class end
    _G.UnitLevel = function() return 53 end
    _G.UnitExists = function(n) return u(n).exists end
    _G.UnitIsDeadOrGhost = function(n) return u(n).dead or false end
    _G.UnitIsDead = _G.UnitIsDeadOrGhost
    _G.UnitCanAttack = function(_, n) return u(n).hostile or false end
    _G.UnitHealth = function(n) return u(n).hp or 0 end
    _G.UnitHealthMax = function(n) return u(n).max or 0 end
    _G.UnitPower = function(n) return u(n).mana or 0 end
    _G.UnitPowerMax = function(n) return u(n).maxMana or 0 end
    _G.UnitClassification = function(n) return u(n).classif or "normal" end
    _G.UnitCreatureType = function(n) return u(n).ctype end
    _G.UnitIsUnit = function(a, b) if a == "mouseover" then return u("mouseover").same or false end return a == "targettarget" and b == "player" and u("targettarget").isPlayer or false end
    _G.UnitAffectingCombat = function() return M.inFight or false end
    _G.UnitAura = function(n, i, filter)
        local list = auras[n] and auras[n][filter or "HELPFUL"] or {}
        local a = list[i]
        if not a then return nil end
        return a[1], a.icon or NAME_ICON[a[1]] or 134400, a.count or 0, nil, a.dur or 0, a.exp or 0, a.src or "player", false, false, a.id
    end
    _G.UIParent = M.CreateFrame("Frame", "UIParent")
    rawset(UIParent, "__right", 1280); rawset(UIParent, "__top", 720)
    _G.Minimap = M.CreateFrame("Frame", "Minimap"); Minimap:SetSize(140, 140)
    _G.UISpecialFrames = {}
    _G.SlashCmdList = {}
    _G.GameTooltip = M.CreateFrame("GameTooltip", "GameTooltip", UIParent, "GameTooltipTemplate")
    _G.Settings = {
        RegisterCanvasLayoutCategory = function(frame, name) return { frame = frame, name = name } end,
        RegisterAddOnCategory = function(c) M.settingsCategory = c end,
    }
    _G.LibStub = nil
    -- Pilote d'état du jeu (affichage selon [combat]) / game state driver
    M.drivers = {}
    function M.EvalDrivers()
        for f, cond in pairs(M.drivers) do
            local show = cond == "show" or (cond:find("[combat]", 1, true) ~= nil and (M.inFight or false))
            local was = M.restricted
            M.restricted = true
            f:SetShown(show)
            M.restricted = was
        end
    end
    _G.RegisterStateDriver = function(f, attr, cond) if attr == "visibility" then M.drivers[f] = cond; M.EvalDrivers() end end
    _G.UnregisterStateDriver = function(f, attr) if attr == "visibility" then M.drivers[f] = nil end end
    _G.GetActionInfo = function(slot) local a = M.actions and M.actions[slot]; if a then return a[1], a[2], a[3] end end
    _G.GetActionText = function(slot) local a = M.actions and M.actions[slot]; return a and a[4] end
    _G.C_CooldownViewer, _G.EssentialCooldownViewer, _G.UtilityCooldownViewer = nil, nil, nil
end

local function loadAddon(sv)
    _G.ShadsunDivineFlowDB = sv
    local ns = {}
    local toc = assert(io.open(ADDON .. "/ShadsunDivineFlow.toc")):read("*a")
    for line in toc:gmatch("[^\r\n]+") do
        if not line:match("^#") and line:match("%.lua$") then
            local path = ADDON .. "/" .. line:gsub("\\", "/")
            local chunk, err = loadfile(path)
            if not chunk then error("chargement " .. path .. " : " .. err) end
            chunk("ShadsunDivineFlow", ns)
        end
    end
    return ns
end

local function boot(sv)
    installGlobals()
    M.printed = {}
    local ns = loadAddon(sv)
    M.FireEvent("ADDON_LOADED", "ShadsunDivineFlow")
    M.FireEvent("PLAYER_LOGIN")
    M.RunTimers()
    return ns
end

local function tick(ns) M.time = M.time + 0.2; ns.Bar.Update() end
local function setTarget(t) unit.target = t; unit.target.exists = true end
local function buff(name, extra) local a = extra or {}; a[1] = name; table.insert(auras.player.HELPFUL, a) end
local function clearBuffs() auras.player.HELPFUL = {} end
local function nowKey(ns) return ns.Bar.last and ns.Bar.last.now and ns.Bar.last.now[1] end
local function nextKey(ns) return ns.Bar.last and ns.Bar.last.next and ns.Bar.last.next[1] end
local function slotOf(ns, key)
    for i, b in ipairs(ns.Bar.slots) do if b.spellKey == key then return b, i end end
end

-- =============================================================================
-- 1. Chargement / loading
-- =============================================================================
section("Chargement")
resetWorld()
local okBoot, ns = pcall(boot, { point = "CENTER", x = 0, y = -190, hidden = false, spec = "prot", ret = 2, scale = 0.8 })
check("Chargement complet (ordre du .toc, ADDON_LOADED, PLAYER_LOGIN)", okBoot, ns)
if not okBoot then for _, r in ipairs(results) do rprint(r) end os.exit(1) end
check("Réglages du brouillon 0.1.0 nettoyés (clés retirées, schéma 2, spécialisation automatique)", ns.db.point == nil and ns.db.ret == nil and ns.db.schema == 2
    and ns.db.spec == "auto" and type(ns.db.scale) == "table")
check("Brouillon en Protection : retour en automatique, Vindicte selon les talents", ns.Bar.spec == "ret")
check("Barre complète construite (bouton Réglages, 8 boutons, textes)", _G.ShadsunDivineFlowBar and _G.ShadsunDivineFlowBar.config ~= nil
    and _G.ShadsunDivineFlowBar.infoText ~= nil and ns.Bar.page == 1)
check("Liste des situations : jamais « 0 » affiché", not (_G.ShadsunDivineFlowBar.sitSel.label.__text or ""):find("0", 1, true))
check("Commande /sdf, Options > AddOns, minicarte, compartiment", type(SlashCmdList.SHADSUNDIVINEFLOW) == "function"
    and M.settingsCategory ~= nil and _G.LibDBIcon10_ShadsunDivineFlow ~= nil and type(ShadsunDivineFlow_OnAddonCompartmentClick) == "function")
check("Libellés des 18 raccourcis dans la liste du jeu", _G["BINDING_NAME_CLICK ShadsunDivineFlowSlot1:LeftButton"] == "Bouton 1"
    and _G["BINDING_NAME_CLICK ShadsunDivineFlowNext:LeftButton"] == "Situation suivante" and BINDING_HEADER_SHADSUNDIVINEFLOW ~= nil)
local bar = _G.ShadsunDivineFlowBar
check("Barre sécurisée créée avec 8 boutons et 8 utilitaires", bar ~= nil and _G.ShadsunDivineFlowSlot8 ~= nil and _G.ShadsunDivineFlowUtil8 ~= nil)
check("Aucune erreur interne au démarrage", ns.Diag.counters.errors == 0, ns.Diag.errors[1] and ns.Diag.errors[1].err)

-- =============================================================================
-- 2. Grimoire / spellbook
-- =============================================================================
section("Grimoire")
local S = ns.Spells
check("Sort reconnu par identifiant (Jugement)", S.Known("judgement") and S.Name("judgement") == "Jugement")
check("Apostrophe typographique du client acceptée (Sceau d’autorité)", S.Known("command") and S.Name("command") == "Sceau d’autorité")
check("Sort Forever reconnu par son nom de secours (Sceau de fureur)", S.Known("fury") and S.Name("fury") == "Sceau de fureur")
check("Sort non appris non reconnu (Rempart de templier, Bouclier sacré)", not S.Known("bulwark") and not S.Known("holyShield"))
check("Spécialisation automatique selon les talents : Vindicte (31 points)", ns.Engine.DetectSpec() == "ret")

-- =============================================================================
-- 3. Barre et situations / bar and situations
-- =============================================================================
section("Barre et situations")
check("Spécialisation Vindicte : pages 1 à 4", bar:GetAttribute("first") == 1 and bar:GetAttribute("last") == 4)
check("Page mémorisée restaurée (0.1.0 : V2 non reprise, page 1 par défaut)", ns.Bar.page == 1)
local s1 = ns.Situations.Get(1)
check("Page 1 : boutons = sorts connus de la situation, dans l'ordre", _G.ShadsunDivineFlowSlot1:GetAttribute("spell") == "Sceau du Croisé"
    and _G.ShadsunDivineFlowSlot2:GetAttribute("spell") == "Sceau d’autorité" and _G.ShadsunDivineFlowSlot1:GetAttribute("type") == "spell")
check("Contenu des boutons posé par le gestionnaire sécurisé", M.restrictedRuns > 0)
_G.ShadsunDivineFlowSlot4:Click("LeftButton", true)
check("Clic sur un bouton : lance le sort du bouton (Jugement)", M.casts[#M.casts] == "Jugement")
_G.ShadsunDivineFlowUtil1:Click("LeftButton", true)
check("Bénédiction : sur la cible amicale, sinon sur toi (jamais la cible douce)",
    M.casts[#M.casts] == "/cast [@target,help,nodead][@player] Bénédiction de puissance", M.casts[#M.casts])
_G.ShadsunDivineFlowUtil4:Click("LeftButton", true)
check("Aura : lancée directement (pas de cible)", M.casts[#M.casts] == "Aura de vindicte", M.casts[#M.casts])
check("Clics enregistrés selon ActionButtonUseKeyDown (appui)", _G.ShadsunDivineFlowSlot1.__clicks[1] == "AnyDown")
-- Liste déroulante de situation hors combat
bar.sitSel:Click()
check("Liste des situations : 4 situations de Vindicte", ns.W.Menu.frame:IsShown() and ns.W.Menu.Find("Plusieurs ennemis") ~= nil
    and ns.W.Menu.Find("Tank pack") == nil and ns.W.Menu.Find("Élite / boss").check:IsShown())
ns.W.Menu.Find("Plusieurs ennemis"):Click()
check("Choix dans la liste : page 3 affichée en un clic", ns.Bar.page == 3 and ns.db.page.ret == 3
    and _G.ShadsunDivineFlowSlot4:GetAttribute("spell") == "Consécration")
-- Combat : < et > fonctionnent (gestionnaire sécurisé), la liste refuse
M.combat = true
local okNext = pcall(function() _G.ShadsunDivineFlowNext:Click("LeftButton", true) end)
check("En combat : « > » passe à la page suivante (environnement sécurisé)", okNext and ns.Bar.page == 4)
_G.ShadsunDivineFlowNext:Click("LeftButton", true)
check("En combat : « > » boucle de la dernière à la première page", ns.Bar.page == 1)
_G.ShadsunDivineFlowPrev:Click("LeftButton", true)
check("En combat : « < » revient à la dernière page", ns.Bar.page == 4)
local okSel = pcall(function() bar.sitSel:Click(); ns.W.Menu.Find("Solo / leveling"):Click() end)
check("En combat : la liste refuse sans erreur et explique quoi faire", okSel and ns.Bar.page == 4 and M.printed[#M.printed]:find("« < »", 1, true) ~= nil)
local okApply = pcall(ns.Bar.Apply)
check("En combat : la mise à jour des boutons est différée", okApply and ns.Bar.pending == true)
M.combat = false
M.FireEvent("PLAYER_REGEN_ENABLED")
check("Fin du combat : mise à jour différée appliquée", not ns.Bar.pending)
check("Aucune erreur interne (barre)", ns.Diag.counters.errors == 0, ns.Diag.errors[1] and ns.Diag.errors[1].err)

-- =============================================================================
-- 4. Guidage Vindicte / Retribution guidance
-- =============================================================================
section("Guidage Vindicte")
bar:SetAttribute("page", 1)
tick(ns)
check("Sans cible : seul le sceau est conseillé (Sceau d'autorité)", nowKey(ns) == "command")
setTarget({ hostile = true, hp = 50000, max = 50000, classif = "elite" })
tick(ns)
check("Élite sans debuff : ouverture Sceau du Croisé", nowKey(ns) == "crusader")
check("Bouton conseillé en surbrillance verte", slotOf(ns, "crusader").glow:IsShown())
buff("Sceau du Croisé")
tick(ns)
check("Croisé actif : Jugement pour poser le debuff", nowKey(ns) == "judgement")
auras.target.HARMFUL = { { "Jugement du Croisé" } }
cds["Jugement"] = { M.time, 8 }
clearBuffs(); buff("Sceau du Croisé")
tick(ns)
check("Debuff posé : retour au Sceau d'autorité", nowKey(ns) == "command")
check("« Ensuite » : Frappe sacrée", nextKey(ns) == "strike")
clearBuffs(); buff("Sceau d’autorité")
tick(ns)
check("Autorité active, Jugement en recharge : Frappe sacrée", nowKey(ns) == "strike")
cds["Frappe sacrée"] = { M.time, 10 }
-- Talent Courroux descellé appris (exigé explicitement depuis rc.2)
_G.IsPlayerSpell = function(id) return id == 1310735 end
buff("Écho d'autorité", { count = 3 })
tick(ns)
check("3 échos (Courroux descellé) : Sceau de piété conseillé", nowKey(ns) == "righteousness")
check("3 échos : alerte au centre de l'écran", ns.Bar.alert:IsShown() and (ns.Bar.alert.text.__text or ""):find("3 échos") ~= nil)
clearBuffs(); buff("Sceau de piété"); buff("Écho d'autorité", { count = 3 })
tick(ns)
check("Sous Piété avec échos encore lus : on attend le coup (pas de retour en Autorité)", nowKey(ns) ~= "command"
    and (bar.nextText.__text or ""):find("Attends ton prochain coup réussi", 1, true) ~= nil, bar.nextText.__text)
clearBuffs(); buff("Sceau de piété")
tick(ns)
check("Échos dépensés : retour en Sceau d'autorité", nowKey(ns) == "command")
_G.IsPlayerSpell = nil
-- Échos reconnus par l'icône du sceau si le nom diffère
clearBuffs(); buff("Sceau d’autorité"); buff("Nom inattendu", { count = 3, icon = 132347 })
tick(ns)
check("Échos reconnus aussi par l'icône du Sceau d'autorité", ns.Bar.last.st.echo == 3)
clearBuffs(); buff("Sceau d’autorité")
cds = {}
unit.target.hp = 8000
tick(ns)
check("Jugement prêt : priorité au Jugement", nowKey(ns) == "judgement")
cds["Jugement"] = { M.time, 8 }
tick(ns)
check("Cible sous 20 % : Marteau de courroux", nowKey(ns) == "wrath")
-- Monstre normal en Solo : pas d'ouverture au Croisé
bar:SetAttribute("page", 2)
cds = {}
auras.target.HARMFUL = {}
setTarget({ hostile = true, hp = 3000, max = 3000, classif = "normal", ctype = "Mort-vivant" })
clearBuffs(); buff("Sceau d’autorité")
tick(ns)
check("Solo : Jugement direct, pas de Croisé", nowKey(ns) == "judgement")
cds["Jugement"] = { M.time, 8 }; cds["Frappe sacrée"] = { M.time, 9 }
tick(ns)
check("Mort-vivant : Exorcisme conseillé", nowKey(ns) == "exorcism")
-- Mana bas en AoE
bar:SetAttribute("page", 3)
cds = { ["Jugement"] = { M.time, 8 } }
unit.player.mana = 800
M.inFight = true
tick(ns)
check("Plusieurs ennemis, mana bas : Consécration écartée et signalée", nowKey(ns) ~= "consecration"
    and ns.Bar.last.alerts[#ns.Bar.last.alerts][1]:find("Mana bas") ~= nil)
unit.player.mana = 5000
tick(ns)
check("Plusieurs ennemis, mana suffisant : Consécration", nowKey(ns) == "consecration")
unit.target.ctype = "Mort-vivant"
cds["Consécration"] = { M.time, 8 }
tick(ns)
check("Plusieurs ennemis, morts-vivants : Colère divine conseillée après la Consécration", nowKey(ns) == "holyWrath", nowKey(ns))
unit.target.ctype = nil; cds["Consécration"] = nil
M.inFight = false
-- Utilitaire : aura et bénédiction absentes
check("Utilitaire : une seule bénédiction (Puissance) et une seule aura (Vindicte ; la Sainteté n'existe plus) signalées",
    ns.Bar.utils[1].missing and ns.Bar.utils[4].missing and not ns.Bar.utils[2].missing
    and not ns.Bar.utils[3].missing and not ns.Bar.utils[5].missing)
unit.player.mana = 1000
tick(ns)
check("Utilitaire : mana bas → Bénédiction de sagesse recommandée à la place", ns.Bar.utils[2].missing and not ns.Bar.utils[1].missing)
unit.player.mana = 5000
buff("Bénédiction de puissance supérieure"); buff("Aura de vindicte")
tick(ns)
check("Utilitaire : bénédiction supérieure et aura reconnues", not ns.Bar.utils[1].missing and not ns.Bar.utils[5].missing)
GameTooltip:SetOwner(UIParent)
ns.Bar.utils[3].__scripts.OnEnter(ns.Bar.utils[3])
local tipTxt = {}
for _, l in ipairs(GameTooltip.lines) do tipTxt[#tipTxt + 1] = l.left end
tipTxt = table.concat(tipTxt, " | ")
check("Info-bulle utilitaire : rôle de la bénédiction et règle « une seule à la fois »",
    tipTxt:find("rois", 1, true) and tipTxt:find("Une seule", 1, true), tipTxt)
check("Guidage : grande icône du sort conseillé affichée", bar.nowIcon:IsShown())
-- Minuteurs / timers
bar:SetAttribute("page", 2)
clearBuffs(); buff("Sceau d’autorité", { dur = 1800, exp = M.time + 780 })
cds = { ["Jugement"] = { M.time - 2, 10 } }
tick(ns)
local sc = slotOf(ns, "command")
local jb = slotOf(ns, "judgement")
check("Minuteur : gros chiffre au centre pour la durée du sceau (13, en minutes) et jauge sous le bouton",
    sc.cdText.__text == "13" and sc.gauge:IsShown() and sc.track:IsShown(), sc.cdText.__text)
check("Minuteur : gros chiffre de la recharge du Jugement (7.8)", jb.cdText.__text == "7.8", jb.cdText.__text)
check("Minuteur : police grande à contour épais, proportionnelle au bouton",
    sc.cdText.__fontSize == 20 and sc.cdText.__fontFlags == "THICKOUTLINE", sc.cdText.__fontSize)
ns.db.timers = false
tick(ns)
check("Minuteurs désactivables dans les réglages", sc.cdText.__text == "" and jb.cdText.__text == "" and not sc.gauge:IsShown())
ns.db.timers = true
cds = {}
bar:SetAttribute("page", 3)
check("Recharges effacées sans Cooldown:Clear() (absent du client)", ns.Diag.counters.errors == 0, ns.Diag.errors[1] and ns.Diag.errors[1].err)
check("Aucune erreur interne (guidage Vindicte)", ns.Diag.counters.errors == 0, ns.Diag.errors[1] and ns.Diag.errors[1].err)

-- Sceau lu sans heure de fin, puis combat (lecture refusée) : l'expiration
-- est vue grâce à la durée apprise (vu en 0.4.6 : jamais « remets le sceau »)
do
    local realIdx = C_UnitAuras and C_UnitAuras.GetAuraDataByIndex
    ns.db.learned.dur.command = 30          -- durée réelle d'un sceau / real seal duration
    ns.Tracker.seal, ns.Tracker.sealExp = nil, nil
    M.combat, M.inFight = false, false
    clearBuffs(); buff("Sceau d’autorité", { dur = 0, exp = 0 })
    unit.target = { exists = true, hostile = true, hp = 3000, max = 3000 }
    M.combat = false; bar:SetAttribute("page", 2)
    cds = {}
    tick(ns)
    local realAuraX = _G.UnitAura
    _G.UnitAura = function() error("restricted") end
    M.combat, M.inFight = true, true
    tick(ns)
    check("Sceau sans heure de fin : toujours vu actif en combat juste après", ns.Bar.last.st.seal == "command")
    M.time = M.time + 31
    ns.Bar.lastBig = {}
    tick(ns)
    local hasSeal = false
    for _, a in ipairs(ns.Bar.last.alerts) do if a.key == "seal" then hasSeal = true end end
    check("Sceau expiré en combat (durée apprise) : « Remets le Sceau d'autorité » et message « Plus de sceau actif »",
        ns.Bar.last.st.seal == nil and nowKey(ns) == "command" and hasSeal, nowKey(ns))
    _G.UnitAura = realAuraX
    M.combat, M.inFight = false, false
    clearBuffs(); tick(ns)
end
-- Alerte du centre déplaçable (réglages ouverts) / movable centre alert
ns.db.bigAlerts = true; ns.db.hud = false
ns.UI.Show(); tick(ns)
check("Alerte du centre : visible et déplaçable quand la fenêtre des réglages est ouverte",
    ns.Bar.alert:IsShown() and ns.Bar.alert.__mouse == true and (ns.Bar.alert.text.__text or ""):find("tire pour déplacer", 1, true) ~= nil)
ns.UI.Hide(); tick(ns)
check("Alerte du centre : masquée à la fermeture des réglages", not ns.Bar.alert:IsShown() and ns.Bar.alert.__mouse == false)

-- Débuff retirable par Épuration (filtre HARMFUL|RAID) / dispellable debuff
auras.player["HARMFUL|RAID"] = { { "Poison corrosif" } }
tick(ns)
check("Débuff retirable sur toi : Épuration en rouge dans l'utilitaire et message en tête",
    ns.Bar.utilNeed.cleanse == true and (ns.Bar.last.alerts[1] or {})[1] == "Débuff à retirer sur toi : Épuration (barre utilitaire)")
auras.player["HARMFUL|RAID"] = {}
tick(ns)
check("Débuff retiré : Épuration plus signalée", not ns.Bar.utilNeed.cleanse)
-- Alerte au centre de l'écran pour l'Épuration / centre-screen Cleanse alert
ns.Bar.lastBig = {}
auras.player["HARMFUL|RAID"] = { { "Poison corrosif" } }
tick(ns)
check("Débuff retirable : alerte aussi au centre de l'écran", ns.Bar.alert:IsShown()
    and (ns.Bar.alert.text.__text or ""):find("Épuration", 1, true) ~= nil)
auras.player["HARMFUL|RAID"] = {}
tick(ns)
-- En-tête : Réglages à gauche du titre ; texte qui suit la taille de la barre
-- Header: settings left of the title; text follows the bar size
local barF = ns.Bar.frame
check("En-tête : bouton Réglages à gauche du titre « Divine Flow »",
    barF.config.__point[1] == "TOPLEFT" and barF.strip.title.__point[2] == barF.config)
ns.Bar.Layout(446, 222)
local bigNow, bigLine = barF.nowText.__fontSize, barF.whyText.__fontSize
ns.Bar.Layout(220, 120)
local smallNow, smallLine = barF.nowText.__fontSize, barF.whyText.__fontSize
check("Redimensionnement : le texte rapetisse avec les boutons (" .. tostring(bigNow) .. " → " .. tostring(smallNow) .. ")",
    bigNow and smallNow and smallNow < bigNow and smallLine < bigLine and barF.nowText:GetWidth() <= 220)
ns.Bar.Layout(446, 222)
-- Touche du bouton conseillé sur la grande icône / key on the big icon
ns.Bar.slots[1].keyText:SetText("1")
cds = {}; clearBuffs()
tick(ns)
local nk = nowKey(ns)
local keyWanted = ""
for _, b in ipairs(ns.Bar.slots) do if b.spellKey == nk then keyWanted = b.keyText.__text or "" end end
check("Grande icône « Maintenant » : affiche la touche du bouton conseillé (la même que sur la barre)",
    nk ~= nil and barF.nowKey.__text == keyWanted, tostring(nk) .. " / " .. tostring(barF.nowKey.__text))
check("Grande icône : touche en grand, au centre, contour épais", barF.nowKey.__point[1] == "CENTER"
    and (barF.nowKey.__fontSize or 0) >= 14 and barF.nowKey.__fontFlags == "THICKOUTLINE", barF.nowKey.__fontSize)
-- Couleurs sur les barres d'action du jeu / colours on the game's action bars
local ab1 = M.CreateFrame("Button", "ActionButton1", UIParent); _G.ActionButton1 = ab1; rawset(ab1, "action", 7)
local ab2 = M.CreateFrame("Button", "ActionButton2", UIParent); _G.ActionButton2 = ab2; rawset(ab2, "action", 8)
M.actions = { [7] = { "spell", ns.Spells.CATALOG[nk].id }, [8] = { "spell", 642 } }
ns.GameBars.Scan()
tick(ns)
local ov = ns.GameBars.overlays[ab1]
-- Touches « les mêmes que mes barres du jeu » / keys "same as my game bars"
local hk1 = ab1:CreateFontString(nil, "OVERLAY", "NumberFontNormal"); hk1:SetText("E"); rawset(ab1, "HotKey", hk1)
ns.db.keyMode = "game"
tick(ns)
local slotNk
for _, b in ipairs(ns.Bar.slots) do if b.spellKey == nk and b:IsShown() then slotNk = b end end
check("Touches « les mêmes que mes barres du jeu » : le bouton et la grande icône affichent la touche de ta barre (E)",
    slotNk and slotNk.keyText.__text == "E" and barF.nowKey.__text == "E", slotNk and slotNk.keyText.__text)
ns.db.keyMode = "custom"
tick(ns)
ns.Bar.RefreshKeys()
check("Touches personnalisées : retour aux touches choisies dans la fenêtre", slotNk.keyText.__text ~= "E")
check("Barres du jeu : le bouton qui contient le sort conseillé est encadré en vert, les autres non",
    ov and ov:IsShown() and ov.__backdropBorder == nil and ov.__border and ov.__border[2] == 1
    and not (ns.GameBars.overlays[ab2] and ns.GameBars.overlays[ab2]:IsShown()), ov and ov.__border and table.concat(ov.__border, ","))
ns.Bar.SetShown(false)
ov:Hide()
tick(ns)
check("Barres du jeu : couleurs gardées même quand la barre Divine Flow est masquée", not barF:IsShown() and ov:IsShown())
ns.db.gameBars = false
tick(ns)
check("Barres du jeu : option désactivée (barre masquée) → plus aucun cadre", not ov:IsShown())
ns.db.gameBars = true
ns.Bar.SetShown(true)
ns.db.gameBars = false
tick(ns)
check("Barres du jeu : option désactivée → plus aucun cadre", not ov:IsShown())
ns.db.gameBars = true
_G.ActionButton1, _G.ActionButton2, M.actions = nil, nil, nil
ns.GameBars.Scan()
-- Guidage au centre de l'écran / centre-screen guidance
ns.db.hud = true
tick(ns)
local hud = ns.Hud.frame
local nkH = nowKey(ns)
local keyH = ""
for _, b in ipairs(ns.Bar.slots) do if b.spellKey == nkH and b:IsShown() then keyH = b.keyText.__text or "" end end
check("Guidage au centre : grande icône du sort conseillé, sa touche en grand et « Maintenant »",
    hud and hud:IsShown() and hud.icon.__tex == ns.Spells.Icon(nkH) and hud.key.__text == keyH
    and (hud.now.__text or ""):find(ns.Spells.Name(nkH), 1, true) ~= nil, hud and hud.now.__text)
check("Guidage au centre : laisse passer les clics (fenêtre des réglages fermée)", hud.__mouse == false)
ns.UI.Show()
tick(ns)
check("Guidage au centre : déplaçable quand la fenêtre des réglages est ouverte", hud.__mouse == true and hud.hint:IsShown())
ns.UI.Hide()
tick(ns)
ns.Bar.SetShown(false)
tick(ns)
check("Guidage au centre : fonctionne aussi quand la barre est masquée", not barF:IsShown() and hud:IsShown())
ns.Bar.SetShown(true)
ns.db.hud = false
tick(ns)
check("Guidage au centre : option désactivée → masqué", not hud:IsShown())

-- Valeurs secrètes du client (vie, auras de la cible) / client secret values
local SECRET = setmetatable({}, { __tostring = function() return "<secret>" end })
_G.issecretvalue = function(v) return v == SECRET end
local realUH, realAura = _G.UnitHealth, _G.UnitAura
_G.UnitHealth = function() return SECRET end
_G.UnitAura = function(n, i, f) if n == "target" and i == 1 then return SECRET, SECRET, SECRET end return realAura(n, i, f) end
auras.target.HARMFUL = { { "x" } }
bar:SetAttribute("page", 2)
cds = {}
unit.target = { exists = true, hostile = true, hp = 1, max = 3000 }
local errBefore = ns.Diag.counters.errors
clearBuffs(); buff("Sceau d’autorité")
local okSecret = pcall(tick, ns)
check("Valeurs secrètes (vie, auras) : aucune erreur, guidage affiché", okSecret and ns.Diag.counters.errors == errBefore
    and nowKey(ns) == "judgement" and ns.Bar.last.st.t.hp == nil, ns.Diag.errors[#ns.Diag.errors] and ns.Diag.errors[#ns.Diag.errors].err)
cds["Jugement"] = { M.time, 8 }
tick(ns)
check("Vie de la cible secrète : Marteau de courroux décidé par le jeu (sort utilisable)", nowKey(ns) == "wrath")
usable["Marteau de courroux"] = false
tick(ns)
check("Vie de la cible secrète, Marteau inutilisable : pas de Marteau conseillé", nowKey(ns) ~= "wrath")
usable["Marteau de courroux"] = nil
_G.UnitHealth, _G.UnitAura, _G.issecretvalue = realUH, realAura, nil
auras.target.HARMFUL = {}

-- Combat : le jeu cache noms, charges et durées des auras, recharges et
-- utilisabilité (valeurs secrètes). Suivi par instance et par sorts lancés.
-- Combat: client hides aura fields, cooldowns, usability. Tracking fallback.
do
    local realCD, realUsable = _G.GetSpellCooldown, _G.IsUsableSpell
    local hide = false
    _G.issecretvalue = function(v) return v == SECRET end
    _G.C_UnitAuras = { GetAuraDataByIndex = function(n, i, filter)
        local list = auras[n] and auras[n][filter or "HELPFUL"] or {}
        local a = list[i]
        if not a then return nil end
        local function h(v) if hide then return SECRET end return v end
        return { name = h(a[1]), icon = h(a.icon or NAME_ICON[a[1]] or 134400), applications = h(a.count or 0),
                 sourceUnit = "player", spellId = h(a.id), duration = h(a.dur or 0), expirationTime = h(a.exp or 0),
                 auraInstanceID = a.inst }
    end }
    _G.GetSpellCooldown = function(s2) if hide then return SECRET, SECRET, 1 end return realCD(s2) end
    _G.IsUsableSpell = function(s2) if hide then return SECRET, SECRET end return realUsable(s2) end
    local function cast(id) M.FireEvent("UNIT_SPELLCAST_SUCCEEDED", "player", "Cast-guid", id) end
    bar:SetAttribute("page", 2)
    cds = {}
    unit.target = { exists = true, hostile = true, hp = 3000, max = 3000 }
    clearBuffs()
    buff("Sceau d’autorité", { inst = 101, dur = 30, exp = M.time + 20 })
    buff("Bénédiction de puissance", { inst = 102, dur = 300, exp = M.time + 250 })
    buff("Courroux descellé", { inst = 105, count = 1, dur = 20, exp = M.time + 15 })
    tick(ns)
    check("Hors combat : sceau lu en clair, durée de 30 s apprise", ns.Bar.last.st.seal == "command"
        and ns.Tracker.Duration("command") == 30 and ns.Bar.last.st.echoKnown == true)
    hide, M.combat, M.inFight = true, true, true
    tick(ns)
    local st = ns.Bar.last.st
    check("Combat, noms cachés : sceau reconnu par son numéro d'instance (pas de « Remets le sceau »)",
        st.seal == "command" and st.hidden.auras and nowKey(ns) == "judgement", tostring(st.seal) .. " / " .. tostring(nowKey(ns)))
    check("Combat, noms cachés : bénédiction toujours vue (pas de repère rouge)", st.blessing == true)
    -- rc.3 : talent explicitement absent (un écho vu plus tôt dans la
    -- session prouverait sinon le talent) / talent explicitly absent
    _G.IsPlayerSpell = function() return false end
    tick(ns)
    st = ns.Bar.last.st
    check("Combat, charges cachées, talent absent : pas d'étape « à surveiller »", st.echoKnown == false and not ns.Bar.watch)
    _G.IsPlayerSpell = function(id) return id == 1310735 end
    tick(ns)
    st = ns.Bar.last.st
    local rbW = slotOf(ns, "righteousness")
    local txtW = ns.Bar.frame.nextText.__text or ""
    check("Combat, charges cachées : 3e ligne « Nombre d'échos indisponible : vérifie ton buff ; à 3, appuie sur [icône] Sceau de piété », bouton Piété cliquable et vif, « Ensuite » en 4e ligne",
        st.echoKnown == false and st.echo == 0 and ns.Bar.watch and ns.Bar.watch.watch == "righteousness"
        and txtW:find("Nombre d'échos indisponible : vérifie ton buff", 1, true) and txtW:find("|T", 1, true) and txtW:find("Sceau de piété", 1, true)
        and ns.Bar.frame.infoText.__text:find("Ensuite", 1, true)
        and ns.Bar.watchBtn:IsShown() and ns.Bar.watchBtn:GetAttribute("type") == "spell"
        and ns.Bar.watchBtn:GetAttribute("spell") == "Sceau de piété" and ns.Bar.watchBtn.__alpha == 1
        and rbW.__border and rbW.__border[1] == 1 and rbW.__border[2] == 0.6, txtW)
    -- Passage en Piété : un coup d'arme (2,6 s) avant de remettre l'Autorité
    _G.UnitAttackSpeed = function() return 2.6 end
    local savedAuras = auras.player.HELPFUL
    auras.player.HELPFUL = { savedAuras[2], savedAuras[3] }   -- l'Autorité part, le reste demeure (noms cachés)
    cast(21084)
    M.time = M.time + 1
    tick(ns)
    local relTxt = ns.Bar.frame.nextText.__text or ""
    check("Après Piété : pas de retour immédiat en Autorité, « Attends ton prochain coup réussi » (Autorité encadrée)",
        ns.Bar.last.st.echoState == "releasing" and nowKey(ns) ~= "command" and relTxt:find("Attends ton prochain coup réussi, puis", 1, true) ~= nil and ns.Bar.watchBtn.__alpha < 1
        and ns.Bar.watch.watch == "command", relTxt)
    M.time = M.time + 2
    tick(ns)
    check("Un coup d'arme plus tard sans preuve : toujours en attente (la vitesse de l'arme ne prouve rien)",
        ns.Bar.last.st.echoState == "releasing" and nowKey(ns) ~= "command", nowKey(ns))
    M.FireEvent("UNIT_AURA", "player", { removedAuraInstanceIDs = { ns.Tracker.release and ns.Tracker.release.inst or -1 } })
    tick(ns)
    local consTxt = ""
    for _, a in ipairs(ns.Bar.last.alerts) do if a.key == "consumed" then consTxt = a[1] end end
    check("Écho retiré (événement) : « Consommation des échos confirmée », Sceau d'autorité conseillé",
        ns.Bar.last.st.echoState == "consumed" and nowKey(ns) == "command" and consTxt:find("confirmée", 1, true) ~= nil, nowKey(ns))
    cast(20375)
    auras.player.HELPFUL = savedAuras
    ns.Tracker.cdStart = {}
    tick(ns)
    _G.IsPlayerSpell, _G.UnitAttackSpeed = nil, nil
    cast(20271)
    tick(ns)
    local jb2 = slotOf(ns, "judgement")
    check("Combat, recharges cachées : Jugement suivi après lancement (pas reconseillé, minuteur affiché)",
        nowKey(ns) ~= "judgement" and jb2.cdText.__text ~= "" and ns.Bar.last.st.hidden.cooldowns, jb2.cdText.__text)
    check("Combat, utilisabilité cachée : la Frappe sacrée reste conseillée", nowKey(ns) == "strike", nowKey(ns))
    -- Clic sur la Frappe, identifiant du sort caché : suivi par le clic
    slotOf(ns, "strike"):Click("LeftButton")
    cast(SECRET)
    tick(ns)
    check("Combat, sort lancé caché : recharge suivie grâce au clic sur la barre", ns.Tracker.Remaining("strike") > 0
        and nowKey(ns) ~= "strike", nowKey(ns))
    -- Le sceau expire : instance disparue, sceau à remettre
    table.remove(auras.player.HELPFUL, 1)
    tick(ns)
    check("Combat : sceau disparu → « Remets le Sceau d'autorité »", ns.Bar.last.st.seal == nil and nowKey(ns) == "command", nowKey(ns))
    cast(20375)
    table.insert(auras.player.HELPFUL, { "Sceau d’autorité", inst = 103, dur = 30, exp = M.time + 30 })
    tick(ns)
    local sc2 = slotOf(ns, "command")
    check("Combat : sceau relancé reconnu (nouvelle instance associée au lancement) et minuteur de 30 s",
        ns.Bar.last.st.seal == "command" and nowKey(ns) ~= "command" and sc2.cdText.__text == "30" and sc2.gauge:IsShown(), sc2.cdText.__text)
    M.time = M.time + 28
    tick(ns)
    check("Sceau à moins de 3 s de la fin : à remettre", nowKey(ns) == "command", nowKey(ns))
    -- Aucune aura lisible du tout : sceau suivi par le seul lancement
    auras.player.HELPFUL = { { "Inconnu", inst = 900 } }
    ns.Tracker.prev[900] = true
    cast(20375)
    tick(ns)
    check("Combat, aucune aura reconnue : sceau suivi d'après le lancement", ns.Bar.last.st.seal == "command" and nowKey(ns) ~= "command")
    -- Croisé jugé sur un élite : debuff suivi
    M.combat = false; bar:SetAttribute("page", 1); M.combat = true
    unit.target.classif = "elite"
    auras.target.HARMFUL = { { "Jugement du Croisé" } }
    _G.UnitAura = function(n, i, f) if n == "target" and i == 1 then return SECRET, SECRET, SECRET end return realAura(n, i, f) end
    cast(21082); M.time = M.time + 2; cds = {}; ns.Tracker.cdStart = {}
    cast(20271)
    tick(ns)
    check("Combat, debuffs de la cible cachés : Croisé jugé suivi (on passe à l'Autorité)", ns.Bar.last.st.t.jotc == true
        and nowKey(ns) == "command", nowKey(ns))
    local rep2 = ns.Diag.Report()
    check("Diagnostic : valeurs cachées et suivi listés", rep2:find("noms d'auras true", 1, true) and rep2:find("Suivi : sceau", 1, true) ~= nil)
    check("Aucune erreur interne (combat, valeurs cachées)", ns.Diag.counters.errors == 0, ns.Diag.errors[1] and ns.Diag.errors[1].err)
    -- Échos d'autorité (Courroux descellé) / Echoes of Command
    local E2 = ns.Tracker
    unit.target.classif = nil; auras.target.HARMFUL = {}
    M.combat = false; bar:SetAttribute("page", 2); M.combat = true
    local function echoAura() for _, a in ipairs(auras.player.HELPFUL) do if a.id == 1311999 then return a end end end
    local function raw(a) local function h(v) if hide then return SECRET end return v end
        return { name = h(a[1]), applications = h(a.count or 0), auraInstanceID = a.inst, spellId = h(a.id) } end
    C_UnitAuras.GetPlayerAuraBySpellID = function(id) local a = echoAura(); if a and a.id == id then return raw(a) end end
    C_UnitAuras.GetAuraDataBySpellName = function(_, name) local a = echoAura(); if a and a[1] == name then return raw(a) end end
    C_UnitAuras.GetAuraApplicationDisplayCount = function(_, inst) local a = echoAura()
        if a and a.inst == inst then if hide then return SECRET end return tostring(a.count) end end
    hide, M.combat, M.inFight = false, false, false
    ns.Tracker.cdStart = {}; cds = { ["Jugement"] = { M.time, 8 }, ["Frappe sacrée"] = { M.time, 6 } }
    auras.player.HELPFUL = { { "Sceau d’autorité", inst = 201, dur = 30, exp = M.time + 25 },
                             { "Écho d'autorité", inst = 202, id = 1311999, count = 2, dur = 15, exp = M.time + 14 } }
    tick(ns)
    local rb = slotOf(ns, "righteousness")
    check("Échos lisibles : nombre affiché sur le bouton Piété, identifiant de l'écho appris",
        ns.Bar.last.st.echo == 2 and rb.echoText.__text == "2" and ns.db.learned.echoId == 1311999, rb.echoText.__text)
    -- Combat : nombre caché, suivi par les événements d'aura
    hide, M.combat, M.inFight = true, true, true
    auras.player.HELPFUL[2] = nil
    M.FireEvent("UNIT_AURA", "player", { removedAuraInstanceIDs = { 202 } })
    tick(ns)
    check("Combat : écho consommé (instance disparue) → nombre inconnu (un nouvel écho pourrait échapper au jeu), pas d'échange conseillé",
        ns.Bar.last.st.echo == 0 and not ns.Bar.last.st.echoKnown)
    auras.player.HELPFUL[2] = { "Écho d'autorité", inst = 203, id = 1311999, count = 1, dur = 15, exp = M.time + 15 }
    M.FireEvent("UNIT_AURA", "player", { addedAuras = { { auraInstanceID = 203 } } })
    tick(ns)
    check("Combat, nombre caché : nouvel écho retrouvé par son identifiant → 1 charge", ns.Bar.last.st.echo == 1
        and ns.Bar.last.st.echoSource == "events", ns.Bar.last.st.echo)
    -- isFullUpdate caché en combat (vu en jeu) : ignoré, pas d'erreur
    for _ = 1, 3 do M.FireEvent("UNIT_AURA", "player", { isFullUpdate = SECRET, updatedAuraInstanceIDs = { 203 } }) end
    tick(ns)
    local big3 = false
    for _, a in ipairs(ns.Bar.last.alerts) do if a.key == "swap" then big3 = true end end
    check("Combat, nombre caché : une mise à jour n'ajoute pas d'écho (au moins 1, pas d'échange inventé)",
        ns.Bar.last.st.echo == 1 and ns.Bar.last.st.echoConf == "minimum" and not big3 and nowKey(ns) ~= "righteousness"
        and ns.Bar.watch and ns.Bar.watch.watch == "righteousness", ns.Bar.last.st.echo)
    M.time = M.time + 16
    tick(ns)
    check("Échos expirés après 15 s sans coup → 0", ns.Bar.last.st.echo == 0)
    -- Suivi impossible : le jeu affiche lui-même le nombre et le halo
    E2.echo.source = "none"; E2.echo.count = 0
    tick(ns)
    check("Nombre illisible et non suivi : chiffre et halo de 3 charges passés au jeu sans lecture",
        ns.Bar.last.st.echoKnown == false and rb.echoBar:IsShown() and rb.echoText.__text == SECRET)
    local rep3 = ns.Diag.Report()
    -- Cas vu en jeu (0.3.8) : en combat, le jeu REFUSE de lister les auras
    -- (erreur), sans valeur secrète. Sceau suivi par les lancements, écho estimé.
    -- Seen in game: in combat the client refuses to list auras (error).
    do
        local realIdx, realPABS, realName = C_UnitAuras.GetAuraDataByIndex, C_UnitAuras.GetPlayerAuraBySpellID, C_UnitAuras.GetAuraDataBySpellName
        local refuse = function() error("restricted: tainted execution") end
        hide = false; M.combat, M.inFight = false, false
        E2.echo = { inst = nil, count = 0, at = 0, source = "none" }; ns.Tracker.inst = {}; ns.Tracker.prev = {}
        auras.player.HELPFUL = { { "Sceau d’autorité", inst = 801, dur = 30, exp = M.time + 30 } }
        tick(ns)
        M.combat, M.inFight = true, true
        C_UnitAuras.GetAuraDataByIndex, C_UnitAuras.GetPlayerAuraBySpellID, C_UnitAuras.GetAuraDataBySpellName = refuse, refuse, refuse
        tick(ns)
        local stR = ns.Bar.last.st
        check("Lecture des auras refusée en combat : pas de « Remets le sceau » (sceau suivi)", stR.seal == "command"
            and stR.hidden.failed and nowKey(ns) ~= "command", tostring(stR.seal) .. "/" .. tostring(nowKey(ns)))
        -- Cas vu en 0.4.0 : le jeu ne refuse pas la recherche par identifiant mais
        -- répond « aucun écho » alors que 3 échos sont à l'écran → ligne affichée
        C_UnitAuras.GetPlayerAuraBySpellID = function() return nil end
        C_UnitAuras.GetAuraDataBySpellName = function() return nil end
        tick(ns)
        local txt04 = ns.Bar.frame.nextText.__text or ""
        check("Lecture refusée et « aucun écho » du jeu : nombre inconnu, ligne « À surveiller : à 3 Écho d'autorité » affichée",
            ns.Bar.last.st.echoKnown == false and ns.Bar.watch and ns.Bar.watch.watch == "righteousness"
            and txt04:find("Nombre d'échos indisponible", 1, true) ~= nil, txt04)
        C_UnitAuras.GetPlayerAuraBySpellID, C_UnitAuras.GetAuraDataBySpellName = refuse, refuse
        -- Compte lu avant le combat (1 écho, instance connue) : périmé en combat → inconnu
        ns.Tracker.echo = { inst = 950, count = 1, at = M.time, source = "read" }
        tick(ns)
        check("Combat : un nombre d'échos lu avant le combat n'est pas repris (périmé), ligne « À 3 échos » affichée",
            ns.Bar.last.st.echoKnown == false and ns.Bar.watch ~= nil)
        -- Débuff retirable en combat : lecture refusée, mais suivi par son numéro
        -- (événements d'aura) et filtre « que tu peux retirer » demandé pour lui
        C_UnitAuras.IsAuraFilteredOutByInstanceID = function(_, id, f) if f == "HARMFUL|RAID" then return id ~= 960 end return true end
        M.FireEvent("UNIT_AURA", "player", { addedAuras = { { auraInstanceID = 960 } } })
        ns.Bar.lastBig = {}
        tick(ns)
        check("Combat, lecture refusée : poison suivi par son numéro → Épuration signalée (bouton rouge, alerte au centre)",
            ns.Bar.last.st.dispel == true and ns.Bar.utilNeed.cleanse == true and ns.Bar.alert:IsShown())
        M.FireEvent("UNIT_AURA", "player", { removedAuraInstanceIDs = { 960 } })
        tick(ns)
        check("Combat : poison retiré → Épuration plus signalée", not ns.Bar.last.st.dispel)
        C_UnitAuras.IsAuraFilteredOutByInstanceID = nil
        -- Une aura apparaît (écho ? débuff ? effet d'arme ?) : pas d'estimation
        M.time = M.time + 3
        M.FireEvent("UNIT_AURA", "player", { isFullUpdate = SECRET, addedAuras = { { auraInstanceID = 802 } } })
        M.FireEvent("UNIT_AURA", "player", { updatedAuraInstanceIDs = { 802 } })
        M.FireEvent("UNIT_AURA", "player", { updatedAuraInstanceIDs = { 802 } })
        tick(ns)
        local swapR = false
        for _, a in ipairs(ns.Bar.last.alerts) do if a.key == "swap" then swapR = true end end
        check("Lecture refusée : aura inconnue jamais prise pour l'écho (pas de « passe en Piété » trop tôt, vu en jeu)",
            ns.Bar.last.st.echoKnown == false and not swapR and nowKey(ns) ~= "righteousness", tostring(ns.Bar.last.st.echo))
        -- Débuff à retirer, lecture refusée : vu par les emplacements (GetAuraSlots)
        C_UnitAuras.GetAuraSlots = function(_, f) if f == "HARMFUL|RAID" then return nil, 7 end return nil end
        tick(ns)
        local cl = utilOf and utilOf(ns, "cleanse")
        check("Lecture refusée : débuff retirable vu par ses emplacements → Épuration signalée", ns.Bar.last.st.dispel == true
            and ns.Bar.utilNeed.cleanse == true and (ns.Bar.last.alerts[1] or {})[1]:find("Épuration", 1, true) ~= nil)
        C_UnitAuras.GetAuraSlots = function() return nil end
        tick(ns)
        check("Plus de débuff : Épuration n'est plus signalée", ns.Bar.last.st.dispel == false and not ns.Bar.utilNeed.cleanse)
        C_UnitAuras.GetAuraSlots = nil
        local repR = ns.Diag.Report()
        check("Diagnostic : lecture refusée, dernier relevé, événements d'aura et trace des échos affichés",
            repR:find("Lecture des auras refusée", 1, true) and repR:find("Dernier relevé en combat", 1, true)
            and repR:find("Événements d'aura :", 1, true) and repR:find("Débuff à retirer", 1, true) ~= nil)
        C_UnitAuras.GetAuraDataByIndex, C_UnitAuras.GetPlayerAuraBySpellID, C_UnitAuras.GetAuraDataBySpellName = realIdx, realPABS, realName
        -- Nom lisible, nombre caché : pas de « 1 » inventé
        C_UnitAuras.GetAuraDataByIndex = function(n, i, f)
            local list = auras[n] and auras[n][f or "HELPFUL"] or {}
            local a = list[i]; if not a then return nil end
            return { name = a[1], icon = 134400, applications = SECRET, sourceUnit = "player", spellId = a.id,
                     duration = SECRET, expirationTime = SECRET, auraInstanceID = a.inst }
        end
        E2.echo = { inst = nil, count = 0, at = 0, source = "none" }
        auras.player.HELPFUL = { { "Sceau d’autorité", inst = 811 }, { "Écho d'autorité", inst = 812, id = 1311999 } }
        tick(ns)
        check("Nom lisible mais nombre caché : nombre d'échos inconnu, pas 1", ns.Bar.last.st.echoKnown == false
            and ns.Bar.last.st.seal == "command", tostring(ns.Bar.last.st.echo))
        C_UnitAuras.GetAuraDataByIndex = realIdx
        M.combat, M.inFight = true, true
        ns.Diag.counters.errors = 0
    end
    check("Diagnostic : échos listés, plus de test du journal de combat (bloqué par le jeu)",
        rep3:find("Échos d'autorité :", 1, true) ~= nil and not rep3:find("Journal de combat", 1, true))
    check("Aucun abonnement au journal de combat (fenêtre « action bloquée » du jeu)",
        ns.Tracker.StartCombatLogProbe == nil and ns.Tracker.clog == nil)
    check("Aucune erreur interne (échos)", ns.Diag.counters.errors == 0, ns.Diag.errors[1] and ns.Diag.errors[1].err)
    E2.echo = { inst = nil, count = 0, at = 0, source = "none" }
    _G.GetSpellCooldown, _G.IsUsableSpell, _G.C_UnitAuras, _G.issecretvalue, _G.UnitAura = realCD, realUsable, nil, nil, realAura
    M.combat, M.inFight = false, false
    auras.target.HARMFUL = {}; unit.target.classif = nil; clearBuffs(); cds = {}
    ns.Tracker.cdStart = {}; ns.Tracker.seal = nil; ns.Tracker.inst = {}; ns.Tracker.prev = {}; ns.Tracker.debuff = {}
end

-- =============================================================================
-- 5. Protection
-- =============================================================================
section("Protection")
book = { "Attaque", "Sceau d’autorité", "Sceau de piété", "Sceau du Croisé", "Sceau de sagesse", "Jugement", "Frappe sacrée",
    "Consécration", "Marteau de courroux", "Exorcisme", "Colère divine", "Marteau de la justice", "Bouclier divin",
    "Imposition des mains", "Éclair lumineux", "Fureur vertueuse", "Bénédiction de sagesse", "Bénédiction des rois",
    "Aura de vindicte", "Aura de dévotion", "Épuration", "Bénédiction de protection", "Sceau de fureur", "Jugement rapide",
    "Bouclier sacré", "Rempart de templier", "Marteau du vertueux" }
talents = { 0, 31, 5 }
ns.db.spec = "auto"
ns.Bar.Apply()
check("Talents Protection : barres de Protection (pages 5 à 8)", ns.Bar.spec == "prot" and bar:GetAttribute("first") == 5 and ns.Bar.page == 5)
check("Sorts Forever par nom : Rempart, Marteau du vertueux", S.Known("bulwark") and S.Known("hotr"))
check("Barre utilitaire Protection : Fureur vertueuse en premier", ns.Bar.utils[1].spellKey == "rf")
clearBuffs(); cds = {}; auras.target.HARMFUL = {}
setTarget({ hostile = true, hp = 90000, max = 90000, classif = "worldboss" })
M.inFight = true
tick(ns)
check("Fureur vertueuse absente : alerte et bouton utilitaire signalé", ns.Bar.utils[1].missing
    and ns.Bar.last.alerts[1][1]:find("Fureur vertueuse") ~= nil)
check("Boss : ouverture Sceau de sagesse", nowKey(ns) == "wisdom")
buff("Fureur vertueuse"); buff("Sceau de sagesse")
tick(ns)
check("Sagesse active : Jugement pour le debuff", nowKey(ns) == "judgement")
auras.target.HARMFUL = { { "Jugement de sagesse" } }
cds["Jugement"] = { M.time, 8 }
tick(ns)
check("Debuff posé : Sceau de fureur", nowKey(ns) == "fury")
clearBuffs(); buff("Fureur vertueuse"); buff("Sceau de fureur")
tick(ns)
check("Fureur active : Consécration (mana suffisant)", nowKey(ns) == "consecration")
cds["Consécration"] = { M.time, 8 }
tick(ns)
check("Puis Bouclier sacré", nowKey(ns) == "holyShield")
-- Reprendre l'aggro
bar:SetAttribute("page", 7)
cds = {}
unit.targettarget = { exists = true, isPlayer = false }
tick(ns)
check("Cible sur un allié : Jugement de provocation et alerte", nowKey(ns) == "judgement" and ns.Bar.last.alerts[1][1]:find("allié") ~= nil)
cds["Jugement"] = { M.time, 8 }
tick(ns)
check("Jugement en recharge : Jugement rapide", nowKey(ns) == "swift")
-- Urgence
bar:SetAttribute("page", 8)
unit.targettarget = { exists = true, isPlayer = true }
unit.player.hp = 2500
tick(ns)
check("Vie basse : Rempart de templier", nowKey(ns) == "bulwark")
table.insert(auras.player.HARMFUL, { "Longanimité" })
unit.player.hp = 1200
cds["Rempart de templier"] = { M.time, 240 }
tick(ns)
check("Longanimité : pas de Bouclier divin, Imposition des mains en dernier recours", nowKey(ns) == "loh")
unit.player.hp = 9000
auras.player.HARMFUL = {}
tick(ns)
check("Vie pleine : aucune urgence affichée", nowKey(ns) == nil and (bar.nowText.__text or ""):find("Aucune urgence") ~= nil)
M.inFight = false
check("Aucune erreur interne (Protection)", ns.Diag.counters.errors == 0, ns.Diag.errors[1] and ns.Diag.errors[1].err)

-- =============================================================================
-- 6. Raccourcis / keys
-- =============================================================================
section("Raccourcis")
local K = ns.Keys
local ok = K.SetKey("SLOT1", "1")
check("Touche attribuée au bouton 1 (touche CLICK)", ok and bindings["1"] == "CLICK ShadsunDivineFlowSlot1:LeftButton")
check("Touche affichée sur le bouton", (_G.ShadsunDivineFlowSlot1.keyText.__text or "") == "1")
bindings["F"] = "TOGGLEWORLDMAP"
local ok2, replaced = K.SetKey("NEXT", "F")
check("Touche déjà utilisée : remplacement signalé", ok2 and replaced == "Ouvrir la carte")
K.SetKey("SLOT1", "SHIFT-2")
check("Nouvelle touche : l'ancienne est retirée", bindings["1"] == nil and bindings["SHIFT-2"] ~= nil
    and _G.ShadsunDivineFlowSlot1.keyText.__text == "M2")
M.combat = true
check("En combat : attribution refusée", K.SetKey("SLOT2", "3") == false)
M.combat = false
check("Retirer : raccourci supprimé", K.ClearKey("SLOT1") and #K.Keys("SLOT1") == 0)

-- =============================================================================
-- 7. Fenêtre de réglages / settings window
-- =============================================================================
section("Fenêtre")
ns.UI.Show()
local f = ns.UI.Frame()
check("Fenêtre ouverte, onglet Général", f:IsShown() and f.tabs.current == "general")
check("Signature « Créé par Shadsun »", f.signature.__text == "Créé par Shadsun")
check("Logo : médaillon en haut à gauche de la fenêtre, icône de minicarte", f.logo ~= nil and f.logo.__tex == ns.medallion
    and ns.icon == "Interface\\AddOns\\ShadsunDivineFlow\\Media\\icon")
check("Logo : affiché dans Échap > Options > AddOns", M.settingsCategory.frame.logo.__tex == ns.logo)
for _, tab in ipairs({ "hud", "keys", "macros", "situations", "learn", "diag", "general" }) do f.tabs:Select(tab) end
check("Tous les onglets s'ouvrent sans erreur", ns.Diag.counters.errors == 0, ns.Diag.errors[1] and ns.Diag.errors[1].err)
f.scaleButtons.plus:Click(); f.scaleButtons.plus:Click()
check("Taille : « + » agrandit la fenêtre (pas de 10 %)", f.__scale == 1.2 and ns.db.scale.config == 1.2)
for _ = 1, 10 do f.scaleButtons.minus:Click() end
check("Taille : minimum 70 %", f.__scale == 0.7)
f.scaleButtons.reset:Click()
check("Taille : « 100 % » rétablit la taille", f.__scale == 1)
-- Déplacement : position par le coin haut-gauche ; redimensionnement resté actif arrêté
bar.sizing = true
bar:GetScript("OnDragStart")(bar)
check("Déplacement : un redimensionnement resté actif est arrêté avant de déplacer", bar.sizing == nil)
rawset(bar, "__left", 300); rawset(bar, "__top", 400)
bar:GetScript("OnDragStop")(bar)
check("Déplacement : position enregistrée par le coin haut-gauche", ns.db.windows.bar and ns.db.windows.bar.point == "TOPLEFT"
    and ns.db.windows.bar.relPoint == "TOPLEFT" and ns.db.windows.bar.x == 300 and ns.db.windows.bar.y == 400 - (UIParent:GetHeight() or 0))
check("Barre : plus de boutons « - », « + », « 100 % » (taille libre par le coin), échelle 1",
    bar.scaleButtons == nil and bar.__scale == 1 and ns.db.scale.bar == nil)
-- Bouton Fermer et bandeau de déplacement / close button and drag strip
bar.close:Click()
check("Bouton Fermer : barre masquée, message pour la rouvrir", not bar:IsShown() and ns.db.show == false
    and M.printed[#M.printed]:find("/sdf", 1, true) ~= nil)
SlashCmdList.SHADSUNDIVINEFLOW("")
check("/sdf rouvre la barre fermée", bar:IsShown() and ns.db.show == true)
check("Bandeau de déplacement en haut de la barre", bar.strip ~= nil and bar.strip.__scripts.OnDragStart ~= nil)
-- Redimensionnement libre et transparence / free resize and transparency
bar:SetSize(700, 260)
local mt = ns.Bar.metrics
check("Redimensionnement : boutons agrandis avec la barre", mt.slot > 48 and ns.Bar.slots[1].__w == mt.slot, mt.slot)
check("Redimensionnement : les 8 boutons tiennent dans la largeur",
    10 + 8 * mt.slot + 7 * 6 <= 700 - 10 and mt.util * 8 + 7 * 4 + 10 + 160 <= 700, mt.slot .. "/" .. mt.util)
bar.grip.__scripts.OnMouseDown(bar.grip); bar.grip.__scripts.OnMouseUp(bar.grip)
check("Redimensionnement : taille mémorisée", ns.db.windows.barSize and ns.db.windows.barSize.w == 700)
bar:SetSize(360, 150)
mt = ns.Bar.metrics
check("Barre réduite (360 × 150) : listes et boutons dans le cadre, lignes de texte réduites",
    mt.pad + mt.spec + 4 + mt.sit + 4 + 46 <= 360 - mt.pad and mt.lines < 4 and not bar.infoText:IsShown(), mt.lines)
bar:SetSize(120, 44)
mt = ns.Bar.metrics
check("Taille minimale (120 × 44) : 8 boutons dans la largeur, listes, textes et utilitaire masqués",
    mt.pad * 2 + 8 * mt.slot + 7 * mt.gap <= 120 and not bar.sitSel:IsShown() and not bar.specSel:IsShown()
    and mt.lines == 0 and not ns.Bar.utils[1]:IsShown() and bar.close:IsShown(), mt.slot)
bar:SetSize(240, 90)
mt = ns.Bar.metrics
check("Barre étroite (240 × 90) : situation et < > gardés, spécialisation masquée",
    bar.sitSel:IsShown() and not bar.specSel:IsShown() and bar.prev:IsShown() and mt.pad + mt.sit + 4 + 46 <= 240 - mt.pad, mt.sit)
M.combat = true
local okRs = pcall(function() bar.grip.__scripts.OnMouseDown(bar.grip) end)
check("En combat : pas de redimensionnement (aucune erreur)", okRs and not bar.__sizing)
M.combat = false
ns.Bar.ResetSize()
check("Taille d'origine rétablie", bar.__w == ns.Bar.WIDTH and ns.Bar.metrics.slot == 48 and bar.infoText:IsShown())
ns.UI.bgSlider.slider:SetValue(40)
ns.UI.barSlider.slider:SetValue(70)
check("Transparence : fond et barre entière réglables (curseurs)", ns.db.bgAlpha == 40 and ns.db.barAlpha == 70 and bar.__alpha == 0.7)
ns.UI.bgSlider.slider:SetValue(88); ns.UI.barSlider.slider:SetValue(100)
-- Listes déroulantes de l'onglet Général
local function findSelect(prefix)
    for _, w in ipairs(M.allFrames) do
        if w.__type == "Button" and w.label and (w.label.__text or ""):find("^" .. prefix) then return w end
    end
end
local opener = findSelect("Ouverture : ")
opener:Click(); ns.W.Menu.Find("Jamais"):Click()
check("Liste « Ouverture » : choix en un clic", ns.db.opener == "never")
opener:Click(); ns.W.Menu.Find("Croisé / Sagesse sur élites et boss"):Click()
local consec = findSelect("Consécration : ")
consec:Click(); ns.W.Menu.Find("50 % de mana"):Click()
check("Liste « Consécration » : seuil de mana", ns.db.consecMana == 50)
local spec = findSelect("Spécialisation : ")
spec:Click(); ns.W.Menu.Find("Vindicte"):Click()
check("Liste « Spécialisation » : retour en Vindicte, barres changées", ns.Bar.spec == "ret" and bar:GetAttribute("first") == 1)
-- Situations : guide complet / full guide
f.tabs:Select("situations")
local sw = ns.UI.sitWidgets
local function guideTexts()
    local out = {}
    for i = 1, ns.UI.guideUsed.text do out[#out + 1] = ns.UI.guidePool.text[i].__text or "" end
    for i = 1, ns.UI.guideUsed.head do out[#out + 1] = ns.UI.guidePool.head[i]:GetText() or "" end
    return table.concat(out, "\n")
end
local gt = guideTexts()
local function headOf(title)
    for i = 1, ns.UI.guideUsed.head do
        local h = ns.UI.guidePool.head[i]
        if (h:GetText() or "") == title then return h end
    end
end
local hq, hm, hs = headOf("Quand choisir cette situation"), headOf("Erreurs fréquentes"), headOf("Lire ton écran")
check("Guide : les 6 sections de la situation ouvertes (dont « Erreurs fréquentes »), sections communes repliées (flèche dessinée, pas de ▼ ▶)",
    hq and hq.open and headOf("Le déroulé, étape par étape").open and hm and hm.open and headOf("Pour jouer sans l'add-on").open
    and hs and not hs.open and hq.arrow.__rotation == -math.pi / 2 and hs.arrow.__rotation == 0
    and not gt:find("▼", 1, true) and not gt:find("▶", 1, true) and gt:find("Ton sceau ajoute des dégâts sacrés", 1, true) ~= nil
    and gt:find("Laisser le sceau tomber", 1, true) ~= nil)
check("Guide : chaque étape avec le nom du sort et son explication (Jugement)", gt:find("Jugement dès qu'il est prêt : gros dégâts", 1, true) ~= nil)
check("Guide : titre « Bases communes à toutes les situations » puis sections communes (échos en Vindicte, Épuration)",
    gt:find("Bases communes à toutes les situations", 1, true) and gt:find("Courroux descellé et les échos", 1, true)
    and gt:find("Bénédictions, auras et Épuration", 1, true) and not gt:find("La menace en Protection", 1, true))
-- Ouvrir une section commune repliée / open a folded common section
hs:Click()
check("Guide : clic sur « Lire ton écran » → section dépliée", guideTexts():find("Un bouton grisé n'est pas utilisable", 1, true) ~= nil)
check("Minuteurs : chiffres du jeu masqués sur les boutons (pas de chiffres superposés)", ns.Bar.slots[1].cd.__hideNums == true)
headOf("Lire ton écran"):Click()
check("Guide : second clic → repliée", guideTexts():find("Un bouton grisé n'est pas utilisable", 1, true) == nil)
-- Info-bulle du jeu sur une icône / game tooltip on an icon
local ic1 = ns.UI.guidePool.icon[1]
ic1:GetScript("OnEnter")(ic1)
check("Guide : survol d'une icône → info-bulle du jeu du sort (SetSpellByID)", GameTooltip.__spell ~= nil)
GameTooltip:Hide()
-- Défilement à la molette, borné / bounded wheel scroll
local sc = ns.UI.guide.scroll
sc:GetScript("OnMouseWheel")(sc, -50)
check("Guide : défilement à la molette, borné à la fin du texte", sc:GetVerticalScroll() > 0
    and sc:GetVerticalScroll() <= (ns.UI.guide.maxV or 0))
sc:GetScript("OnMouseWheel")(sc, 50)
check("Guide : retour en haut", sc:GetVerticalScroll() == 0)
-- Sorts absents du grimoire : signalés automatiquement (spécialisation active)
sw.sel:Click(); ns.W.Menu.Find("Protection · Urgence"):Click()
gt = guideTexts()
local allMatch, anyUnknown = true, false
for i = 1, ns.UI.guideUsed.icon do
    local ic = ns.UI.guidePool.icon[i]
    if ic.tex.__desat ~= (not ns.Spells.Known(ic.key)) then allMatch = false end
    if not ns.Spells.Known(ic.key) then anyUnknown = true end
end
check("Guide Protection : section « La menace en Protection », pas de section sur les échos",
    gt:find("La menace en Protection", 1, true) ~= nil and not gt:find("Courroux descellé et les échos", 1, true))
check("Guide : sorts absents de ton grimoire grisés et signalés automatiquement (selon la spécialisation active)",
    allMatch and anyUnknown and gt:find("Pas dans tes sorts actuels", 1, true) ~= nil)
sw.show:Click()
check("« Afficher sur la barre » : passe en Protection, page Urgence", ns.Bar.spec == "prot" and ns.Bar.page == 8)
-- Diagnostic
f.tabs:Select("diag")
local rep = ns.UI.diagBox.edit.__text or ""
check("Diagnostic : sorts connus, non trouvés, boutons, auras", rep:find("Connus :", 1, true) and rep:find("Non trouvés :", 1, true)
    and rep:find("Boutons :", 1, true) and rep:find("Tes auras :", 1, true))
-- Affichage : seulement en combat, touche « Afficher / masquer », bouton Replacer
-- Visibility: combat only, toggle key, reset button
ns.db.visMode = "combat"; ns.Bar.ApplyVisibility()
check("Affichage « Seulement en combat » : barre masquée hors combat", not bar:IsShown() and ns.Bar.visCond == "[combat] show; hide")
M.inFight = true; M.EvalDrivers()
check("Affichage « Seulement en combat » : la barre apparaît au début du combat (par le jeu)", bar:IsShown())
M.inFight = false; M.EvalDrivers()
ns.db.visMode = "always"; ns.Bar.ApplyVisibility()
check("Affichage « Toujours » : barre affichée", bar:IsShown())
check("Raccourci « Afficher / masquer la barre » dans la liste", ns.Keys.byId.TOGGLE ~= nil
    and _G["BINDING_NAME_CLICK ShadsunDivineFlowToggle:LeftButton"] == "Afficher / masquer la barre")
ns.db.keyMode = "game"; ns.UI.Refresh()
local rowS1, rowT
for _, r in ipairs(ns.UI.keyRows) do if r.id == "SLOT1" then rowS1 = r elseif r.id == "TOGGLE" then rowT = r end end
check("Onglet Raccourcis, mode « barres du jeu » : boutons 1-8 « ta barre du jeu » (non modifiables), « Afficher / masquer » reste réglable",
    (rowS1.key.__text or ""):find("ta barre du jeu", 1, true) and rowS1.change.__enabled == false and rowT.change.__enabled ~= false)
ns.db.keyMode = "custom"; ns.UI.Refresh()
M.combat = true
_G.ShadsunDivineFlowToggle:Click("LeftButton")
check("Touche « Afficher / masquer » en combat : barre masquée (gestionnaire sécurisé)", not bar:IsShown() and ns.db.show == false)
_G.ShadsunDivineFlowToggle:Click("LeftButton")
check("Touche « Afficher / masquer » : de nouveau affichée", bar:IsShown() and ns.db.show == true)
M.combat = false
M.FireEvent("PLAYER_REGEN_ENABLED")
bar:SetSize(300, 150)
bar.reset:Click()
check("Bouton « Replacer » (à côté de X) : taille et position par défaut", bar:GetWidth() == ns.Bar.WIDTH
    and bar:GetHeight() == ns.Bar.HEIGHT and ns.db.windows.bar == nil and bar.reset.__point[2] == bar.close)
-- Commandes
SlashCmdList.SHADSUNDIVINEFLOW("")
check("/sdf masque la barre", not bar:IsShown() and ns.db.show == false)
SlashCmdList.SHADSUNDIVINEFLOW("")
check("/sdf l'affiche de nouveau", bar:IsShown() and ns.db.show == true)
SlashCmdList.SHADSUNDIVINEFLOW("lock")
check("/sdf lock verrouille la barre", ns.db.locked == true)
SlashCmdList.SHADSUNDIVINEFLOW("lock")
check("Aucune erreur interne (fenêtre)", ns.Diag.counters.errors == 0, ns.Diag.errors[1] and ns.Diag.errors[1].err)

-- Mise en page : rien ne dépasse / layout: nothing overflows
local overflow = {}
for _, r in ipairs(ns.UI.keyRows) do
    local changeLeft = r.right - ns.UI.KEY_CLEAR_W - 4 - ns.UI.KEY_CHANGE_W
    if r.x + ns.UI.KEY_LABEL_W + 4 + ns.UI.KEY_TEXT_W > changeLeft - 4 then overflow[#overflow + 1] = r.id end
    if r.right > ns.UI.WIDTH - 16 then overflow[#overflow + 1] = r.id .. " hors cadre" end
end
check("Raccourcis : lignes alignées à droite, sans chevauchement ni dépassement", #overflow == 0, overflow[1])

-- Longueur des textes de la barre (une ligne chacun, police réduite ≈ 6 px)
-- Bar text length (one line each, small font ≈ 6 px per character)
local function ulen(t) local _, n = t:gsub("[^\128-\191]", ""); return n end
local long = {}
for _, lang in ipairs({ "fr", "en" }) do
    ns.db.lang = lang; ns.ResetLang()
    for _, sit in ipairs(ns.Situations.LIST) do
        for _, r in ipairs(sit.rules) do if ulen(ns.T(r[3])) > 70 then long[#long + 1] = ns.T(r[3]) end end
        if ulen(ns.T(sit.label)) > 19 then long[#long + 1] = ns.T(sit.label) end
    end
    for _, txt in ipairs({ "3 échos : passe en Sceau de piété", "Laisse partir un coup sous Piété, puis reviens en Autorité",
        "Fureur vertueuse absente : pas de menace bonus", "Vie basse : barre Urgence (Rempart de templier)",
        "La cible frappe un allié : reprends-la", "Mana bas : Consécration mise de côté", "Aucune urgence : vie au-dessus du seuil",
        "Attaque automatique : attends la prochaine recharge" }) do
        if ulen(ns.T(txt)) > 70 then long[#long + 1] = ns.T(txt) end
    end
    for _, o in ipairs({ "Vindicte", "Protection" }) do if ulen(ns.T("Auto") .. " · " .. ns.T(o)) > 18 then long[#long + 1] = ns.T(o) end end
end
ns.db.lang = "auto"; ns.ResetLang()
check("Barre : chaque texte tient sur sa ligne (français et anglais)", #long == 0, long[1])
local B = ns.Bar
local mt0 = ns.Bar.Metrics(ns.Bar.WIDTH, ns.Bar.HEIGHT)
local topRow = mt0.pad + mt0.spec + 4 + mt0.sit + 4 + 22 + 2 + 22
check("Barre : ligne du haut dans le cadre", topRow <= B.WIDTH - mt0.pad, topRow)
local utilRight = 10 + 8 * 30 + 7 * 4
local scaleLeft = B.WIDTH - 10 - 46 - 3 - 22 - 3 - 22 - 5 - 40
check("Barre : boutons de taille à droite des utilitaires", utilRight + 8 <= scaleLeft, utilRight .. " / " .. scaleLeft)

-- =============================================================================
-- 8. Anglais / English
-- =============================================================================
section("Anglais")
M.locale = "enUS"
resetWorld(); book = RET_BOOK
local startE = #M.allFrames
local nsE = boot(nil)
nsE.UI.Show()
unit.target = { exists = true, hostile = true, hp = 100, max = 100 }
nsE.Bar.Update()
local FR_WORDS = { "Sceau", "Barre", "Raccourcis", "Situation précédente", "Maintenant", "Ensuite", "Réglages", "Taille", "Bouton ",
    "Vindicte", "Guidage", "Afficher", "Changer", "Retirer" }
local leftovers = {}
local fe = nsE.UI.Frame()
for _, tab in ipairs({ "general", "hud", "keys", "macros", "situations", "learn" }) do
    fe.tabs:Select(tab)
    check("Barre en anglais : « Now » affiché (" .. tab .. ")", (nsE.Bar.frame.nowText.__text or ""):find("Now:", 1, true) ~= nil)
    for idx = startE + 1, #M.allFrames do
        local w = M.allFrames[idx]
        local txt = (w.__type == "Button" and w.label and w.label.__text) or w.__text
        if type(txt) == "string" and w:IsVisible() then
            for _, word in ipairs(FR_WORDS) do
                if txt:find(word, 1, true) and not txt:find("Seal", 1, true) then
                    -- les noms de sorts viennent du client (ici français) : normal
                    local spellName = false
                    for n in pairs(NAME_ICON) do if txt:find(n, 1, true) then spellName = true end end
                    if not spellName then leftovers[#leftovers + 1] = txt end
                end
            end
        end
    end
end
check("Interface en anglais : aucun texte français (hors noms de sorts du client)", #leftovers == 0, leftovers[1])
fe.tabs:Select("situations")
local gtE = {}
for i = 1, nsE.UI.guideUsed.text do gtE[#gtE + 1] = nsE.UI.guidePool.text[i].__text or "" end
for i = 1, nsE.UI.guideUsed.head do gtE[#gtE + 1] = nsE.UI.guidePool.head[i]:GetText() or "" end
gtE = table.concat(gtE, "\n")
check("Guide en anglais : titres et explications traduits", gtE:find("Step by step", 1, true) and gtE:find("When to choose this situation", 1, true)
    and not gtE:find("Quand choisir", 1, true) and not gtE:find("Ton sceau ajoute", 1, true), gtE:sub(1, 120))
check("Raccourcis en anglais dans la liste du jeu", _G["BINDING_NAME_CLICK ShadsunDivineFlowSlot1:LeftButton"] == "Button 1")
M.locale = "frFR"

-- =============================================================================
-- 9. Personnage non paladin / non-paladin character
-- =============================================================================
section("Autre classe")
resetWorld(); unit.player.class = "WARLOCK"
local nsW = boot(nil)
check("Démoniste : pas de barre, pas d'erreur", nsW.Bar.frame == nil and nsW.Diag.counters.errors == 0)
SlashCmdList.SHADSUNDIVINEFLOW("")
check("Démoniste : /sdf explique que la barre est réservée au paladin", M.printed[#M.printed]:find("paladin", 1, true) ~= nil)

if os.getenv("SDF_LAYOUT") then
    M.locale = (os.getenv("SDF_LAYOUT") == "en") and "enUS" or "frFR"
    resetWorld(); book = RET_BOOK
    local nsL = boot(nil)
    unit.target = { exists = true, hostile = true, hp = 50000, max = 50000, classif = "elite" }
    auras.player.HELPFUL = { { "Sceau d’autorité" }, { "Écho d'autorité", count = 3 } }
    cds["Jugement"] = { M.time, 8 }
    nsL.Keys.SetKey("SLOT1", "1"); nsL.Keys.SetKey("SLOT2", "SHIFT-2"); nsL.Keys.SetKey("NEXT", "BUTTON4")
    nsL.Bar.Update()
    local F
    local function visible(w)
        while w do
            if not w.__shown then return false end
            if w == F then return true end
            w = w.__parent
        end
        return false
    end
    local cache
    local function size(w)
        local tw, th = w.__w or 0, w.__h or 0
        if w.__type == "FontString" then
            local txt = (w.__text or ""):gsub("|c%x%x%x%x%x%x%x%x", ""):gsub("|r", "")
            local per = ({ GameFontNormalLarge = 10.5, GameFontNormal = 7.4, GameFontHighlight = 7.4,
                GameFontHighlightSmall = 6.4, GameFontDisableSmall = 6.4, GameFontDisable = 7.4, GameFontNormalSmall = 6.4 })[w.__font or ""] or 7
            local _, accents = txt:gsub("[\195\194]", "")
            local est = (#txt - accents) * per
            if tw == 0 or est < tw then tw = (tw == 0) and est or tw end
            if th == 0 then th = 14 end
        end
        return tw, th
    end
    local function anchorPos(r, pt)
        local x = pt:find("LEFT") and r.l or (pt:find("RIGHT") and r.l + r.w or r.l + r.w / 2)
        local y = pt:find("TOP") and r.t or (pt:find("BOTTOM") and r.t + r.h or r.t + r.h / 2)
        return x, y
    end
    local rect
    function rect(w)
        if cache[w] then return cache[w] end
        if w == F then cache[w] = { l = 0, t = 0, w = F:GetWidth(), h = F:GetHeight() }; return cache[w] end
        -- Zone qui défile ancrée par deux coins : marges de son cadre
        -- Scroll frame anchored by two corners: its holder's insets
        if w.__type == "ScrollFrame" and w.__parent then
            local pr = rect(w.__parent)
            cache[w] = { l = pr.l + 10, t = pr.t + 8, w = pr.w - 26, h = pr.h - 16 }
            return cache[w]
        end
        local p = w.__point
        local parent = w.__parent or F
        local tw, th = size(w)
        if w.__type == "Button" and w.__templates:find("UIPanelCloseButton") then tw, th = 24, 24 end
        if not p then
            local pr = rect(parent); cache[w] = { l = pr.l, t = pr.t, w = (tw > 0 and tw or pr.w), h = (th > 0 and th or pr.h) }
            return cache[w]
        end
        local point, rel, relPoint, x, y = p[1], parent, p[1], 0, 0
        if type(p[2]) == "number" then x, y = p[2], p[3] or 0
        elseif type(p[2]) == "table" then rel, relPoint, x, y = p[2], p[3] or p[1], p[4] or 0, p[5] or 0
        elseif p[2] == nil and p[3] then relPoint, x, y = p[3], p[4] or 0, p[5] or 0 end
        cache[w] = { l = 0, t = 0, w = tw, h = th }   -- garde contre les cycles
        local rr = rect(rel)
        local ax, ay = anchorPos(rr, relPoint)
        ax, ay = ax + x, ay - y
        local l = point:find("LEFT") and ax or (point:find("RIGHT") and ax - tw or ax - tw / 2)
        local t = point:find("TOP") and ay or (point:find("BOTTOM") and ay - th or ay - th / 2)
        cache[w] = { l = l, t = t, w = tw, h = th }
        return cache[w]
    end
    local function dump(name)
        cache = {}
        local out = io.open(HERE .. "layout_" .. name .. ".tsv", "w")
        out:write(string.format("FRAME\t0\t0\t%d\t%d\t%s\n", F:GetWidth(), F:GetHeight(), ""))
        for _, w in ipairs(M.allFrames) do
            if w ~= F and visible(w) and (w.__type == "Button" or w.__type == "CheckButton" or w.__type == "FontString" or w.__type == "EditBox")
                and not (w.__type == "FontString" and w.__parent and (w.__parent.__type == "Button") and not w.__parent.spellKey) then
                local r = rect(w)
                -- Contenu d'une zone qui défile : seule la partie visible compte
                -- (le jeu coupe le reste) / scrolled content: only the visible part
                local sf = w.__parent
                while sf and sf.__type ~= "ScrollFrame" do sf = sf.__parent end
                if sf and w.__type ~= "EditBox" then
                    local vr = rect(sf.__parent)
                    if r.t + r.h > vr.t + vr.h or r.t < vr.t then r = nil end
                end
                if r and w.__type == "EditBox" and w.__parent and w.__parent.__type == "ScrollFrame" then
                    local hr = rect(w.__parent.__parent)
                    r = { l = hr.l + 6, t = hr.t + 6, w = hr.w - 12, h = hr.h - 12 }
                end
                local txt = w.__text or ""
                if w.__type == "Button" and w.label then txt = w.label.__text or txt end
                txt = tostring(txt):gsub("|c%x%x%x%x%x%x%x%x", ""):gsub("|r", ""):gsub("[\t\n]", " ")
                local kind = w.__type
                if kind == "Button" and w.__templates:find("BackdropTemplate") then kind = (w.icon and "IconButton") or "FlatButton" end
                if kind == "Button" and w.__templates:find("UIPanelCloseButton") then kind = "Close" end
                if w.__type == "FontString" and w.__parent and w.__parent.spellKey then kind = "KeyText" end
                if kind == "IconButton" and w.glow and w.glow.__shown then kind = "IconGlow" end
                if r then out:write(string.format("%s\t%d\t%d\t%d\t%d\t%s\n", kind, r.l, r.t, r.w, r.h, txt)) end
            end
        end
        out:close()
    end
    F = nsL.Bar.frame
    dump("barre")
    nsL.UI.Show()
    F = nsL.UI.Frame()
    for _, tab in ipairs({ "general", "hud", "keys", "macros", "situations", "learn", "diag" }) do
        F.tabs:Select(tab)
        dump(tab)
    end
    F.tabs:Select("keys"); nsL.UI.KeysView("bar"); dump("keysbar")
    nsL.LearnTab.chapter = "compare"; F.tabs:Select("learn"); dump("learnseals")
    nsL.LearnTab.chapter = "attacks"; F.tabs:Select("learn"); dump("learnattacks")
end
-- =============================================================================
-- 13. Scénarios 0.5.0 (rapport généré : tests/TEST_RESULTS.md)
-- FR : Chaque scénario part d'un add-on fraîchement chargé (client simulé) :
--      état initial, événements, résultat attendu, résultat obtenu, statut.
--      PASS / FAIL / SKIPPED. Rien ici ne vaut une vérification en jeu.
-- EN : 0.5.0 scenarios, each on a freshly loaded add-on (simulated client).
-- =============================================================================
section("Scénarios 0.5.0")
local SCEN = {}
local PROT_BOOK = { "Attaque", "Sceau de piété", "Sceau du Croisé", "Sceau de sagesse", "Sceau de fureur", "Jugement", "Frappe sacrée",
    "Consécration", "Marteau de courroux", "Exorcisme", "Colère divine", "Marteau de la justice", "Bouclier sacré", "Rempart de templier",
    "Jugement rapide", "Bouclier divin", "Protection divine", "Imposition des mains", "Éclair lumineux", "Fureur vertueuse",
    "Bénédiction des rois", "Bénédiction de sagesse", "Aura de vindicte", "Aura de dévotion", "Épuration", "Bénédiction de protection" }
local LOW_BOOK = { "Attaque", "Sceau de piété", "Sceau du Croisé", "Jugement", "Frappe sacrée", "Marteau de la justice",
    "Protection divine", "Imposition des mains", "Bénédiction de puissance", "Aura de dévotion" }
local CLEAR = { "issecretvalue", "C_UnitAuras", "UnitThreatSituation", "UnitDetailedThreatSituation", "UnitGroupRolesAssigned",
    "hooksecurefunc", "IsPlayerSpell", "UseAction", "CastSpellByName", "CastSpellByID", "UnitAttackSpeed", "GetSpellBaseCooldown" }
local sns
local function fresh(opts)
    opts = opts or {}
    for _, g in ipairs(CLEAR) do _G[g] = nil end
    resetWorld()
    if opts.talents then talents = opts.talents end
    book = opts.book or RET_BOOK
    if opts.before then opts.before() end
    sns = boot(opts.sv)
    M.time = M.time + 1
    if opts.page then _G.ShadsunDivineFlowBar:SetAttribute("page", opts.page) end
    sns.Bar.Update()
    return sns
end
local function upd() M.time = M.time + 0.2; sns.Bar.Update(); return sns.Bar.last end
local function nk() local l = sns.Bar.last; return l and l.now and l.now.key end
local function nc() local l = sns.Bar.last; return l and l.now and l.now.confidence end
local function nx() local l = sns.Bar.last; return l and l.next and l.next.key end
local function hasAlert(pat)
    for _, a in ipairs(sns.Bar.last.alerts or {}) do if tostring(a[1]):find(pat, 1, true) then return true end end
    return false
end
local function rej(key)
    for _, x in ipairs((sns.Bar.last.now or {}).rejected or sns.Engine.lastRejected or {}) do if x.key == key then return x.why end end
    for _, x in ipairs(sns.Engine.lastRejected or {}) do if x.key == key then return x.why end end
    return nil
end
local function unk(pat)
    local n = sns.Bar.last.now
    for _, u in ipairs(n and n.unknowns or {}) do if u:find(pat, 1, true) then return true end end
    return false
end
local function hideAuras()
    _G.issecretvalue = function(v) return v == SECRET end
    _G.UnitAura = function(n, i, f)
        local a = auras[n] and auras[n][f or "HELPFUL"] and auras[n][f or "HELPFUL"][i]
        if not a then return nil end
        return SECRET, SECRET, SECRET, nil, SECRET, SECRET, nil, false, false, SECRET
    end
end
local function hideCooldowns()
    _G.issecretvalue = function(v) return v == SECRET end
    _G.GetSpellCooldown = function() return SECRET, SECRET, 1 end
end
local function cast(id) M.FireEvent("UNIT_SPELLCAST_SUCCEEDED", "player", "Cast-guid", id) end
local function scenario(id, name, init, events, expected, fn)
    local ok, res, obtained = pcall(fn)
    local status
    if not ok then status, obtained = "FAIL", "erreur : " .. tostring(res)
    elseif res == "skip" then status = "SKIPPED"
    else status = res and "PASS" or "FAIL" end
    if ok and sns and sns.Diag.counters.errors > 0 and status == "PASS" then
        status, obtained = "FAIL", "erreur interne : " .. tostring(sns.Diag.errors[1] and sns.Diag.errors[1].err)
    end
    SCEN[#SCEN + 1] = { id = id, name = name, init = init, events = events, expected = expected, obtained = tostring(obtained or ""), status = status }
    check("Scénario " .. id .. " : " .. name, status ~= "FAIL", obtained)
end

-- ----------------------------------------------------------------- Moteur ----
scenario("M01", "Portée hors de portée : Jugement écarté",
    "Vindicte, Solo, Sceau d'autorité actif, cible hostile", "Jugement hors de portée (IsSpellInRange = 0)",
    "Jugement non conseillé ; écarté « hors de portée »", function()
    fresh({ page = 2, before = function() _G.IsSpellInRange = function(n) if n == "Jugement" then return 0 end return 1 end end })
    _G.IsSpellInRange = function(n) if n == "Jugement" then return 0 end return 1 end
    buff("Sceau d’autorité"); setTarget({ hostile = true, hp = 3000, max = 3000 }); upd()
    return nk() ~= "judgement" and rej("judgement") == "hors de portée", tostring(nk()) .. " / " .. tostring(rej("judgement"))
end)
scenario("M02", "Portée inconnue : conseillé en orange « portée inconnue »",
    "Vindicte, Solo, Autorité active, cible hostile", "IsSpellInRange renvoie nil",
    "Jugement conseillé, confiance conditional, « portée inconnue »", function()
    fresh({ page = 2 })
    _G.IsSpellInRange = function() return nil end
    buff("Sceau d’autorité"); setTarget({ hostile = true, hp = 3000, max = 3000 }); upd()
    return nk() == "judgement" and nc() == "conditional" and unk("portée inconnue"), tostring(nk()) .. " " .. tostring(nc())
end)
scenario("M03", "Consécration sans ennemi au contact",
    "Vindicte, Plusieurs ennemis, Autorité, Jugement en recharge", "Frappe sacrée (sonde de mêlée) hors de portée",
    "Consécration non conseillée, écartée « aucun ennemi au contact »", function()
    fresh({ page = 3 })
    _G.IsSpellInRange = function(n) if n == "Frappe sacrée" or n == "Jugement" then return 0 end return 1 end
    buff("Sceau d’autorité"); setTarget({ hostile = true, hp = 3000, max = 3000 }); cds["Jugement"] = { M.time, 8 }; upd()
    return nk() ~= "consecration" and rej("consecration") == "aucun ennemi au contact", tostring(nk()) .. " / " .. tostring(rej("consecration"))
end)
scenario("M04", "Vie inconnue : pas d'« Aucune urgence »",
    "Protection, Urgence, en combat", "UnitHealth(player) secret",
    "Rempart conseillé en orange (« vie inconnue ») ; jamais « Aucune urgence »", function()
    fresh({ page = 8, book = PROT_BOOK, talents = { 0, 31, 5 } })
    _G.issecretvalue = function(v) return v == SECRET end
    local real = _G.UnitHealth
    _G.UnitHealth = function(n) if n == "player" then return SECRET end return real(n) end
    M.combat, M.inFight = true, true
    upd()
    local txt = sns.Bar.frame.nowText.__text or ""
    M.combat, M.inFight = false, false
    return nk() == "bulwark" and nc() == "conditional" and unk("vie inconnue") and not txt:find("Aucune urgence", 1, true)
        and sns.Bar.last.st.hp == nil, tostring(nk()) .. " " .. tostring(nc()) .. " " .. txt
end)
scenario("M05", "Vie inconnue, défensifs en recharge : message « Vie inconnue »",
    "Protection, Urgence, combat, tous les défensifs en recharge", "UnitHealth(player) secret",
    "Pas de conseil ; texte « Vie inconnue : surveille ta barre de vie »", function()
    fresh({ page = 8, book = PROT_BOOK, talents = { 0, 31, 5 } })
    _G.issecretvalue = function(v) return v == SECRET end
    local real = _G.UnitHealth
    _G.UnitHealth = function(n) if n == "player" then return SECRET end return real(n) end
    for _, n in ipairs({ "Rempart de templier", "Protection divine", "Bouclier divin", "Imposition des mains" }) do cds[n] = { M.time, 300 } end
    M.combat, M.inFight = true, true
    upd()
    local txt = sns.Bar.frame.nowText.__text or ""
    M.combat, M.inFight = false, false
    return nk() == nil and txt:find("Vie inconnue", 1, true) ~= nil, txt
end)
scenario("M06", "Mana inconnu : Consécration à vérifier",
    "Protection, Tank mono-cible, Fureur active, Jugement en recharge", "UnitPower secret",
    "Consécration conseillée en orange (« mana inconnu »)", function()
    fresh({ page = 5, book = PROT_BOOK, talents = { 0, 31, 5 }, sv = { opener = "never" } })
    _G.issecretvalue = function(v) return v == SECRET end
    _G.UnitPower = function() return SECRET end
    buff("Sceau de fureur"); buff("Fureur vertueuse"); setTarget({ hostile = true, hp = 3000, max = 3000 }); cds["Jugement"] = { M.time, 8 }
    upd()
    return nk() == "consecration" and nc() == "conditional" and unk("mana inconnu"), tostring(nk()) .. " " .. tostring(nc())
end)
scenario("M07", "Recharge estimée en combat",
    "Vindicte, Solo, Autorité, cible hostile, combat", "Recharges cachées ; Jugement lancé (succès)",
    "Jugement écarté « en recharge (estimée) » ; 10 s après : conseillé en orange « recharge estimée »", function()
    fresh({ page = 2 })
    buff("Sceau d’autorité"); setTarget({ hostile = true, hp = 9000, max = 9000 }); upd()
    hideCooldowns(); M.combat, M.inFight = true, true
    cast(20271); upd()
    local r1 = rej("judgement")
    M.time = M.time + 10.5; upd()
    local ok = r1 == "en recharge (estimée)" and nk() == "judgement" and nc() == "conditional" and unk("recharge estimée")
    M.combat, M.inFight = false, false
    return ok, tostring(r1) .. " / " .. tostring(nk()) .. " " .. tostring(nc())
end)
scenario("M08", "Recharge inconnue (Jugement rapide, aucune valeur publiée)",
    "Protection, Reprendre l'aggro, combat", "Recharges cachées ; Jugement rapide lancé ; Jugement lancé",
    "Jugement rapide reconseillé seulement en orange « recharge inconnue », jamais comme sûr", function()
    fresh({ page = 7, book = PROT_BOOK, talents = { 0, 31, 5 } })
    buff("Sceau de fureur"); buff("Fureur vertueuse")
    setTarget({ hostile = true, hp = 9000, max = 9000 }); unit.targettarget = { exists = true, isPlayer = false }
    hideCooldowns(); M.combat, M.inFight = true, true
    cast(1310994); cast(20271); upd()
    local d, src = sns.Tracker.CdDuration("swift")
    local ok = nk() == "swift" and nc() == "conditional" and unk("recharge inconnue") and src == "none"
    M.combat, M.inFight = false, false
    return ok, tostring(nk()) .. " " .. tostring(nc()) .. " src=" .. tostring(src)
end)
scenario("M09", "Données apprises effacées quand les sorts changent",
    "Vindicte, recharge du Jugement apprise (8 s)", "Nouveau sort appris (Bouclier sacré) puis relecture du grimoire",
    "Recharges apprises effacées, compteur d'effacements = 1", function()
    fresh({ page = 2 })
    sns.Tracker.LearnCooldown("judgement", 8)
    local before = sns.db.learned.cd.judgement
    book = { unpack(RET_BOOK) }; book[#book + 1] = "Bouclier sacré"
    sns.Bar.Apply()
    return before == 8 and sns.db.learned.cd.judgement == nil and sns.Tracker.invalidated == 1,
        tostring(before) .. " → " .. tostring(sns.db.learned.cd.judgement)
end)
scenario("M10", "Migration des réglages 0.4.7 (schéma 1)",
    "Réglages 0.4.7 : position, taille, page, seuils, touches, données apprises", "Chargement de la 0.5.0",
    "Tout est gardé, schéma 2, signature adoptée sans effacer les données apprises", function()
    local sv = { schema = 1, lang = "fr", spec = "ret", consecMana = 45, emergencyHP = 40, page = { ret = 3, prot = 6 },
        windows = { bar = { x = 100, y = -500, w = 520, h = 150 } }, keyMode = "game", hud = true,
        learned = { cd = { judgement = 8, strike = 10 }, dur = { command = 30 }, echoId = 1311703 } }
    fresh({ sv = sv })
    local db = sns.db
    local ok = db.schema == 2 and db.consecMana == 45 and db.emergencyHP == 40 and db.page.ret == 3 and db.keyMode == "game"
        and db.hud == true and db.windows.bar.x == 100 and db.learned.cd.judgement == 8 and db.learned.echoId == 1311703
        and type(db.learned.sig) == "string" and (sns.Tracker.invalidated or 0) == 0
    return ok, "schéma " .. tostring(db.schema) .. ", jugement " .. tostring(db.learned.cd.judgement)
end)
scenario("M11", "Tentative depuis une barre du jeu (identifiant caché)",
    "Vindicte, combat, identifiant du sort lancé caché", "UseAction(slot de la Frappe sacrée), puis SUCCEEDED secret",
    "Lancement attribué à la Frappe sacrée ; recharge suivie", function()
    fresh({ page = 2, before = function()
        _G.UseAction = function() end
        _G.hooksecurefunc = function(name, fn) local orig = _G[name]; _G[name] = function(...) orig(...); fn(...) end end
    end })
    M.actions = { [7] = { "spell", 679 } }
    _G.issecretvalue = function(v) return v == SECRET end
    M.combat, M.inFight = true, true
    _G.UseAction(7)
    cast(SECRET)
    local ok = sns.Tracker.casts.strike ~= nil and sns.Tracker.castStats.fromAttempt == 1
    M.combat, M.inFight = false, false
    M.actions = nil
    return ok, "strike=" .. tostring(sns.Tracker.casts.strike)
end)
scenario("M12", "Tentative échouée : pas attribuée",
    "Vindicte, combat, identifiant caché", "Clic sur Frappe sacrée, UNIT_SPELLCAST_FAILED, puis SUCCEEDED secret",
    "Rien d'attribué à la Frappe sacrée", function()
    fresh({ page = 2 })
    _G.issecretvalue = function(v) return v == SECRET end
    sns.Tracker.Attempt("strike", "test")
    M.FireEvent("UNIT_SPELLCAST_FAILED", "player", "guid", 679)
    cast(SECRET)
    return sns.Tracker.casts.strike == nil and sns.Tracker.castStats.failed == 1, tostring(sns.Tracker.casts.strike)
end)
scenario("M13", "Tentative sans réussite : rien n'est lancé",
    "Vindicte", "Tentative seule (clic), aucun SUCCEEDED",
    "Aucune recharge suivie, aucun lancement confirmé", function()
    fresh({ page = 2 })
    sns.Tracker.Attempt("judgement", "test")
    return sns.Tracker.casts.judgement == nil and sns.Tracker.cdStart.judgement == nil, "ok"
end)
scenario("M14", "« Ensuite » simulé : ouverture au Croisé",
    "Vindicte, Élite / boss, cible élite sans debuff, Sceau du Croisé actif", "Évaluation",
    "Maintenant Jugement ; Ensuite Sceau d'autorité (après le Jugement simulé)", function()
    fresh({ page = 1 })
    buff("Sceau du Croisé"); setTarget({ hostile = true, hp = 50000, max = 50000, classif = "elite" }); upd()
    return nk() == "judgement" and nx() == "command", tostring(nk()) .. " → " .. tostring(nx())
end)
scenario("M15", "« Ensuite » simulé : sceau absent",
    "Vindicte, Solo, aucun sceau, cible hostile", "Évaluation",
    "Maintenant Sceau d'autorité ; Ensuite Jugement (le sceau simulé le rend possible)", function()
    fresh({ page = 2 })
    setTarget({ hostile = true, hp = 3000, max = 3000 }); upd()
    return nk() == "command" and nx() == "judgement" and sns.Bar.last.next.confidence == "anticipated", tostring(nk()) .. " → " .. tostring(nx())
end)
scenario("M16", "Enchaînement Marteau de la justice → Jugement",
    "Vindicte, Contrôle, Autorité, cible humanoïde", "Marteau de la justice lancé (succès)",
    "Jugement conseillé, étape « Étourdir puis juger 2/2 », en orange « étourdissement non confirmé »", function()
    fresh({ page = 4 })
    buff("Sceau d’autorité"); setTarget({ hostile = true, hp = 9000, max = 9000, ctype = "Humanoïde" }); upd()
    cast(853); upd()
    local n = sns.Bar.last.now
    return n and n.key == "judgement" and n.step == "Étourdir puis juger" and n.stepPos == "2/2" and nc() == "conditional"
        and unk("étourdissement non confirmé"), tostring(n and n.key) .. " " .. tostring(n and n.step)
end)
scenario("M17", "Enchaînement remis à zéro au changement de cible",
    "Enchaînement Marteau → Jugement en cours", "PLAYER_TARGET_CHANGED",
    "Plus d'enchaînement actif (interrompu)", function()
    fresh({ page = 4 })
    cast(853)
    local before = sns.Sequence.active ~= nil
    M.FireEvent("PLAYER_TARGET_CHANGED")
    return before and sns.Sequence.active == nil and sns.Sequence.last.state == "interrupted", sns.Sequence.Describe()
end)
scenario("M18", "Enchaînement en échec si l'étape attendue échoue",
    "Enchaînement Marteau → Jugement en cours", "UNIT_SPELLCAST_FAILED du Jugement",
    "Enchaînement « failed »", function()
    fresh({ page = 4 })
    cast(853)
    M.FireEvent("UNIT_SPELLCAST_FAILED", "player", "guid", 20271)
    return sns.Sequence.active == nil and sns.Sequence.last.state == "failed", sns.Sequence.Describe()
end)
scenario("M19", "Enregistreur : démarrage, export, tampon circulaire",
    "Vindicte", "/sdf record start, évaluations, 1600 lignes, export, stop",
    "En-tête avec version et sorts connus ; 1500 lignes au plus ; arrêt", function()
    fresh({ page = 2 })
    SlashCmdList.SHADSUNDIVINEFLOW("record start")
    setTarget({ hostile = true, hp = 3000, max = 3000 }); upd()
    local exp = sns.Recorder.Export()
    local head = exp:find(sns.version, 1, true) and exp:find("Sorts connus", 1, true) and exp:find("Maintenant", 1, true)
    for i = 1, 1600 do sns.Recorder.Log("test", "ligne %d", i) end
    local count = sns.db.record.count
    local last = sns.Recorder.Export():find("ligne 1600", 1, true)
    SlashCmdList.SHADSUNDIVINEFLOW("record stop")
    return head and count == 1500 and last and not sns.Recorder.On(), "lignes " .. tostring(count)
end)
scenario("M20", "Enregistreur arrêté : rien n'est écrit",
    "Vindicte, enregistreur arrêté", "Évaluations",
    "Aucune ligne", function()
    fresh({ page = 2 })
    setTarget({ hostile = true, hp = 3000, max = 3000 }); upd(); upd()
    return (sns.db.record.count or 0) == 0, tostring(sns.db.record.count)
end)
-- --------------------------------------------------------------- Vindicte ----
scenario("V01", "Bas niveau sans Sceau d'autorité : Piété",
    "Vindicte niveau bas (Autorité non apprise), Solo, cible hostile", "Évaluation",
    "Sceau de piété conseillé comme sceau principal ; Ensuite Jugement", function()
    fresh({ page = 2, book = LOW_BOOK, talents = { 0, 0, 5 } })
    setTarget({ hostile = true, hp = 3000, max = 3000 }); upd()
    return nk() == "righteousness" and nx() == "judgement", tostring(nk()) .. " → " .. tostring(nx())
end)
scenario("V02", "Sans Courroux descellé : pas d'échange ni de ligne à surveiller",
    "Vindicte, Autorité active, combat, auras cachées, talent absent", "Évaluation",
    "Pas de Sceau de piété conseillé, pas de ligne « Nombre d'échos »", function()
    fresh({ page = 2 })
    buff("Sceau d’autorité"); setTarget({ hostile = true, hp = 9000, max = 9000 }); upd()
    hideAuras(); M.combat, M.inFight = true, true; cast(20375); upd()
    local ok = nk() ~= "righteousness" and not sns.Bar.watch
    M.combat, M.inFight = false, false
    return ok, tostring(nk())
end)
scenario("V03", "3 échos confirmés : échange et alerte",
    "Vindicte, Autorité active, Jugement et Frappe en recharge", "Écho d'autorité x3 lu en clair",
    "Sceau de piété conseillé (vert), alerte « 3 échos confirmés »", function()
    fresh({ page = 2 })
    _G.IsPlayerSpell = function(id) return id == 1310735 end
    buff("Sceau d’autorité"); buff("Écho d'autorité", { count = 3 }); setTarget({ hostile = true, hp = 9000, max = 9000 })
    cds["Jugement"] = { M.time, 8 }; cds["Frappe sacrée"] = { M.time, 10 }; upd()
    return nk() == "righteousness" and nc() == "verified" and hasAlert("3 échos confirmés"), tostring(nk())
end)
scenario("V04", "Échos en mise à jour sans nombre lisible : jamais incrémentés",
    "Vindicte, combat, écho retrouvé (instance 300), nombre caché", "3 événements UNIT_AURA « mise à jour »",
    "Nombre « au moins 1 », pas d'échange conseillé", function()
    fresh({ page = 2 })
    _G.IsPlayerSpell = function(id) return id == 1310735 end
    sns.Tracker.echo = { inst = 300, count = 1, at = M.time, source = "events", conf = "minimum" }
    for _ = 1, 3 do M.FireEvent("UNIT_AURA", "player", { updatedAuraInstanceIDs = { 300 } }) end
    local n, conf = sns.Tracker.EchoCount()
    return n == 1 and conf == "minimum" and sns.Tracker.EchoState() == "building", tostring(n) .. " " .. tostring(conf)
end)
scenario("V05", "Libération : disparition de l'écho (fin non lue) = consommation supposée",
    "Vindicte, Autorité, écho suivi (instance 301), talent appris", "Piété lancée ; UNIT_AURA retire 301",
    "« releasing » puis « consumedAssumed » (rc.2 : jamais « confirmée » sans fin lue) ; Sceau d'autorité conseillé ensuite", function()
    fresh({ page = 2 })
    _G.IsPlayerSpell = function(id) return id == 1310735 end
    setTarget({ hostile = true, hp = 9000, max = 9000 })
    cast(20375)
    sns.Tracker.echo = { inst = 301, count = 3, at = M.time, source = "events", conf = "minimum" }
    cast(21084)
    local s1 = sns.Tracker.EchoState(nil, "righteousness")
    M.FireEvent("UNIT_AURA", "player", { removedAuraInstanceIDs = { 301 } })
    local s2 = sns.Tracker.EchoState(nil, "righteousness")
    buff("Sceau de piété"); upd()
    return s1 == "releasing" and s2 == "consumedAssumed" and nk() == "command", s1 .. " → " .. s2 .. " / " .. tostring(nk())
end)
scenario("V06", "Libération non observable : vérification manuelle",
    "Vindicte, Autorité, échos d'instance inconnue (nombre caché), combat", "Piété lancée, 4 s sans retrait d'écho visible",
    "« consumeUnknown » : Autorité conseillée en orange, ligne « Consommation des échos inconnue »", function()
    fresh({ page = 2 })
    _G.IsPlayerSpell = function(id) return id == 1310735 end
    setTarget({ hostile = true, hp = 9000, max = 9000 })
    hideAuras(); M.combat, M.inFight = true, true
    cast(20375)
    sns.Tracker.echo = { inst = nil, count = 0, at = M.time, source = "none", conf = "unknown" }
    cast(21084); buff("Sceau de piété")
    -- 0.5.2 : on laisse d'abord le temps d'un coup d'arme avant la vérification visuelle
    M.time = M.time + 4; upd()
    local txt = sns.Bar.frame.nextText.__text or ""
    local ok = sns.Bar.last.st.echoState == "consumeUnknown" and nk() == "command" and nc() == "conditional"
        and txt:find("Consommation des échos inconnue", 1, true) ~= nil
    M.combat, M.inFight = false, false
    return ok, tostring(sns.Bar.last.st.echoState) .. " " .. tostring(nk()) .. " " .. tostring(nc())
end)
scenario("V07", "Estimation de fin de sceau jamais prolongée",
    "Sceau d'autorité suivi, fin estimée dépassée", "Relevé : sceau visible sans fin lisible",
    "Fin estimée inchangée (pas de +30 s)", function()
    fresh({ page = 2 })
    local T = sns.Tracker
    T.seal, T.sealExp, T.sealSrc = "command", M.time - 1, "estimated"
    T.Remember(500, { name = "Sceau d’autorité", norm = "sceau d'autorité", count = 0, duration = 0, expires = 0 })
    return T.sealExp == M.time - 1, string.format("%.1f (maintenant %.1f)", T.sealExp or -1, M.time)
end)
scenario("V08", "Contrôle contre un boss : pas d'étourdissement",
    "Vindicte, Contrôle, Autorité, cible boss, Jugement bientôt prêt", "Évaluation",
    "Marteau de la justice non conseillé ; message « Boss : souvent insensible »", function()
    fresh({ page = 4 })
    buff("Sceau d’autorité"); setTarget({ hostile = true, hp = 900000, max = 900000, classif = "worldboss" })
    cds["Jugement"] = { M.time - 7, 8 }; cds["Frappe sacrée"] = { M.time, 10 }
    M.combat, M.inFight = true, true; upd()
    local ok = nk() ~= "justice" and hasAlert("Boss")
    M.combat, M.inFight = false, false
    return ok, tostring(nk())
end)
scenario("V09", "Colère divine : groupe jamais déduit d'une cible",
    "Vindicte, Plusieurs ennemis, cible morte-vivante, Jugement et Consécration en recharge", "Évaluation",
    "Colère divine en orange (« plusieurs ennemis »)", function()
    fresh({ page = 3 })
    buff("Sceau d’autorité"); setTarget({ hostile = true, hp = 9000, max = 9000, ctype = "Mort-vivant" })
    cds["Jugement"] = { M.time, 8 }; cds["Consécration"] = { M.time, 8 }; upd()
    return nk() == "holyWrath" and nc() == "conditional" and unk("plusieurs ennemis"), tostring(nk()) .. " " .. tostring(nc())
end)
-- ------------------------------------------------------------- Protection ----
scenario("P01", "Sans Sceau de fureur : Piété puis Jugement",
    "Protection bas niveau (Fureur non apprise), Tank mono-cible", "Évaluation",
    "Sceau de piété conseillé ; ensuite Jugement", function()
    local b = {}
    for _, n in ipairs(PROT_BOOK) do if n ~= "Sceau de fureur" then b[#b + 1] = n end end
    fresh({ page = 5, book = b, talents = { 0, 31, 5 }, sv = { opener = "never" } })
    setTarget({ hostile = true, hp = 3000, max = 3000 }); upd()
    return nk() == "righteousness" and nx() == "judgement", tostring(nk()) .. " → " .. tostring(nx())
end)
scenario("P02", "Menace lisible : tu tanks, pas de provocation",
    "Protection, Reprendre l'aggro, Fureur active", "UnitDetailedThreatSituation = tank ; cible de la cible = allié (illisible)",
    "Pas de Jugement de provocation, pas d'alerte d'aggro", function()
    fresh({ page = 7, book = PROT_BOOK, talents = { 0, 31, 5 } })
    _G.UnitThreatSituation = function() return 3 end
    _G.UnitDetailedThreatSituation = function() return true, 3, 100, 100, 5000 end
    buff("Sceau de fureur"); buff("Fureur vertueuse")
    setTarget({ hostile = true, hp = 9000, max = 9000 }); unit.targettarget = { exists = true, isPlayer = false }; upd()
    return not hasAlert("frappe un allié") and sns.Bar.last.now and sns.Bar.last.now.reason ~= "Provocation : Jugement sous Sceau de fureur",
        tostring(nk()) .. " " .. tostring(sns.Bar.last.now and sns.Bar.last.now.reason)
end)
scenario("P03", "Menace lisible : aggro perdue",
    "Protection, Reprendre l'aggro, Fureur active", "Statut de menace 1, la cible frappe un allié",
    "Jugement de provocation conseillé (orange : insensibilité non vérifiable) et alerte rouge", function()
    fresh({ page = 7, book = PROT_BOOK, talents = { 0, 31, 5 } })
    _G.UnitThreatSituation = function() return 1 end
    _G.UnitDetailedThreatSituation = function() return false, 1, 60, 60, 3000 end
    buff("Sceau de fureur"); buff("Fureur vertueuse")
    setTarget({ hostile = true, hp = 9000, max = 9000 }); unit.targettarget = { exists = true, isPlayer = false }; upd()
    return nk() == "judgement" and sns.Bar.last.now.reason == "Provocation : Jugement sous Sceau de fureur" and nc() == "conditional"
        and hasAlert("La cible frappe un allié"), tostring(nk()) .. " " .. tostring(nc())
end)
scenario("P04", "Un autre tank a la cible",
    "Protection, Reprendre l'aggro, groupe", "La cible frappe un allié de rôle TANK",
    "Pas de provocation ; message « Un autre tank a la cible »", function()
    fresh({ page = 7, book = PROT_BOOK, talents = { 0, 31, 5 } })
    _G.UnitThreatSituation = function() return 1 end
    _G.UnitGroupRolesAssigned = function() return "TANK" end
    buff("Sceau de fureur"); buff("Fureur vertueuse")
    setTarget({ hostile = true, hp = 9000, max = 9000 }); unit.targettarget = { exists = true, isPlayer = false }; upd()
    return (not sns.Bar.last.now or sns.Bar.last.now.reason ~= "Provocation : Jugement sous Sceau de fureur") and hasAlert("Un autre tank"),
        tostring(nk())
end)
scenario("P05", "Menace illisible : provocation à vérifier",
    "Protection, Reprendre l'aggro", "Pas d'API de menace ; la cible frappe un allié",
    "Provocation en orange, « menace illisible »", function()
    fresh({ page = 7, book = PROT_BOOK, talents = { 0, 31, 5 } })
    buff("Sceau de fureur"); buff("Fureur vertueuse")
    setTarget({ hostile = true, hp = 9000, max = 9000 }); unit.targettarget = { exists = true, isPlayer = false }; upd()
    return nk() == "judgement" and nc() == "conditional" and unk("menace illisible"), tostring(nk()) .. " " .. tostring(nc())
end)
scenario("P06", "Pas de défensif en double",
    "Protection, Urgence, vie 20 %, combat", "Rempart de templier lancé (succès)",
    "Protection divine et Bouclier divin non conseillés ; message « déjà actif »", function()
    fresh({ page = 8, book = PROT_BOOK, talents = { 0, 31, 5 } })
    unit.player.hp = 1800; M.combat, M.inFight = true, true
    setTarget({ hostile = true, hp = 9000, max = 9000 })
    cast(1311015); cds["Rempart de templier"] = { M.time, 300 }; upd()
    local ok = nk() ~= "divProt" and nk() ~= "bubble" and hasAlert("déjà actif")
    M.combat, M.inFight = false, false
    return ok, tostring(nk())
end)
scenario("P07", "Longanimité suivie quand elle n'est pas lisible",
    "Protection, Urgence, vie 15 %, combat, débuffs illisibles", "Bouclier divin lancé, 13 s plus tard",
    "Bouclier divin et Protection divine non conseillés (Longanimité suivie)", function()
    fresh({ page = 8, book = PROT_BOOK, talents = { 0, 31, 5 } })
    unit.player.hp = 1300; M.combat, M.inFight = true, true
    cds["Rempart de templier"] = { M.time, 300 }; cds["Imposition des mains"] = { M.time, 1200 }
    hideAuras()
    -- Lecture des débuffs refusée en combat (comme en jeu) : sinon une liste
    -- vide lisible prouve l'absence de Longanimité (rc.2)
    local hid = _G.UnitAura
    _G.UnitAura = function(n, i, f) if n == "player" and f == "HARMFUL" then error("restricted") end return hid(n, i, f) end
    cast(642); M.time = M.time + 13; upd()
    local ok = sns.Bar.last.st.forbearance and nk() ~= "bubble" and nk() ~= "divProt"
    M.combat, M.inFight = false, false
    return ok, tostring(nk()) .. " forbearance=" .. tostring(sns.Bar.last.st.forbearance)
end)
scenario("P08", "Imposition des mains et Éclair lumineux toujours sur toi ; Épuration sur toi",
    "Protection, page Urgence, utilitaire", "Lecture des macros des boutons",
    "Macros « /cast [@player] » ; Épuration : Maj pour l'allié ciblé", function()
    fresh({ page = 8, book = PROT_BOOK, talents = { 0, 31, 5 } })
    local bar8 = _G.ShadsunDivineFlowBar
    local loh, flash
    for i = 1, 8 do
        local m = bar8:GetAttribute("m8s" .. i)
        if m and m:find("Imposition", 1, true) then loh = m end
        if m and m:find("Éclair", 1, true) then flash = m end
    end
    local cl
    for _, b in ipairs(sns.Bar.utils) do if b.spellKey == "cleanse" then cl = b:GetAttribute("macrotext") end end
    return loh == "/cast [@player] Imposition des mains" and flash == "/cast [@player] Éclair lumineux"
        and cl == "/cast [mod:shift,@target,help,nodead][@player] Épuration", tostring(loh) .. " | " .. tostring(cl)
end)
scenario("P09", "Aucun défensif disponible : alerte rouge",
    "Protection, Urgence, vie 20 %, combat", "Tous les défensifs en recharge",
    "Pas de conseil ; alerte « Aucun défensif disponible »", function()
    fresh({ page = 8, book = PROT_BOOK, talents = { 0, 31, 5 } })
    unit.player.hp = 1800; M.combat, M.inFight = true, true
    for _, n in ipairs({ "Rempart de templier", "Protection divine", "Bouclier divin", "Imposition des mains", "Marteau de la justice" }) do cds[n] = { M.time, 300 } end
    upd()
    local ok = nk() == nil and hasAlert("Aucun défensif disponible")
    M.combat, M.inFight = false, false
    return ok, tostring(nk())
end)
scenario("P10", "Spécialisation détectée par les sorts quand les talents sont illisibles",
    "Talents lus 0/0 (comme sur Forever)", "Grimoire de Protection (Bouclier sacré, Rempart)",
    "Spécialisation Protection, source « sorts »", function()
    fresh({ book = PROT_BOOK, talents = { 0, 0, 0 } })
    return sns.Engine.DetectSpec() == "prot" and sns.Engine.specSource == "sorts", tostring(sns.Engine.specSource)
end)
-- ------------------------------------------------------- Non-régression ----
scenario("N01", "Ouverture Vindicte inchangée (élite)",
    "Vindicte, Élite / boss, cible élite", "Évaluation sans sceau",
    "Sceau du Croisé conseillé", function()
    fresh({ page = 1 })
    setTarget({ hostile = true, hp = 50000, max = 50000, classif = "elite" }); upd()
    return nk() == "crusader", tostring(nk())
end)
scenario("N02", "Ouverture Protection inchangée",
    "Protection, Tank mono-cible, cible élite, Fureur vertueuse", "Évaluation sans sceau",
    "Sceau de sagesse conseillé", function()
    fresh({ page = 5, book = PROT_BOOK, talents = { 0, 31, 5 } })
    buff("Fureur vertueuse"); setTarget({ hostile = true, hp = 50000, max = 50000, classif = "elite" }); upd()
    return nk() == "wisdom", tostring(nk())
end)
scenario("N03", "Interface en jeu (combat) : en-game validation",
    "Client réel", "—", "À vérifier en jeu (IN_GAME_VALIDATION.md)", function() return "skip", "non testable hors jeu" end)

-- ----------------------------------------------------- rc.2 (audit n° 2) ----
section("Scénarios 0.5.0-rc.2")
local function captureBars()
    local cap = {}
    sns.GameBars.Paint = function(c) cap.colors = c end
    return cap
end
-- BUG-01 : enchaînements soumis aux conditions et aux situations
scenario("B01a", "Enchaînement Jugement rapide : menace reprise entre-temps",
    "Protection, Reprendre l'aggro, Fureur, menace : la cible frappe un allié", "Jugement rapide lancé ; puis la menace revient (tu tanks)",
    "Enchaînement interrompu ; pas de Jugement de provocation conseillé", function()
    fresh({ page = 7, book = PROT_BOOK, talents = { 0, 31, 5 } })
    local status = 1
    _G.UnitThreatSituation = function() return status end
    _G.UnitDetailedThreatSituation = function() return status == 3, status, 50, 50, 100 end
    buff("Sceau de fureur"); buff("Fureur vertueuse")
    setTarget({ hostile = true, hp = 9000, max = 9000 }); unit.targettarget = { exists = true, isPlayer = false }
    cast(1310994); upd()
    local during = sns.Bar.last.now and sns.Bar.last.now.step
    status = 3; unit.targettarget = { exists = true, isPlayer = true }
    upd()
    local n = sns.Bar.last.now
    return during ~= nil and sns.Sequence.active == nil and not (n and n.step) and not (n and n.reason == "Provocation : Jugement sous Sceau de fureur"),
        tostring(during) .. " → " .. tostring(n and n.key) .. " / " .. sns.Sequence.Describe()
end)
scenario("B01b", "Enchaînement Jugement rapide : un autre tank prend la cible",
    "Protection, Reprendre l'aggro, Fureur", "Jugement rapide lancé ; la cible frappe un allié de rôle TANK",
    "Enchaînement interrompu, Jugement non conseillé (il provoquerait)", function()
    fresh({ page = 7, book = PROT_BOOK, talents = { 0, 31, 5 } })
    local role = "DAMAGER"
    _G.UnitThreatSituation = function() return 1 end
    _G.UnitGroupRolesAssigned = function() return role end
    buff("Sceau de fureur"); buff("Fureur vertueuse")
    setTarget({ hostile = true, hp = 9000, max = 9000 }); unit.targettarget = { exists = true, isPlayer = false }
    cast(1310994); upd()
    role = "TANK"; upd()
    return nk() ~= "judgement" and sns.Sequence.active == nil, tostring(nk()) .. " / " .. sns.Sequence.Describe()
end)
scenario("B01c", "Ouverture au Croisé abandonnée si le sceau change",
    "Vindicte, Élite / boss, cible élite", "Croisé lancé, puis Autorité lancée (le joueur change d'avis)",
    "Plus d'étape « Ouverture au Croisé » sur le Jugement", function()
    fresh({ page = 1 })
    setTarget({ hostile = true, hp = 50000, max = 50000, classif = "elite" })
    cast(21082); cast(20375); buff("Sceau d’autorité"); upd()
    local n = sns.Bar.last.now
    return not (n and n.step == "Ouverture au Croisé"), tostring(n and n.key) .. " " .. tostring(n and n.step)
end)
scenario("B01d", "Enchaînement hors de sa situation : ignoré",
    "Vindicte, page Solo, Autorité", "Marteau de la justice lancé",
    "Aucune étape « Étourdir puis juger » en Solo", function()
    fresh({ page = 2 })
    buff("Sceau d’autorité"); setTarget({ hostile = true, hp = 9000, max = 9000 })
    cast(853); upd()
    local n = sns.Bar.last.now
    return not (n and n.step), tostring(n and n.key) .. " " .. tostring(n and n.step)
end)
scenario("B01e", "Étape d'enchaînement soumise à la condition de la règle",
    "Vindicte, Contrôle, sceau Piété (pas Autorité)", "Marteau de la justice lancé",
    "Pas d'étape « Étourdir puis juger » (le Jugement doublé exige l'Autorité)", function()
    fresh({ page = 4 })
    buff("Sceau de piété"); setTarget({ hostile = true, hp = 9000, max = 9000 })
    cast(21084); cast(853); upd()
    local n = sns.Bar.last.now
    return not (n and n.step == "Étourdir puis juger"), tostring(n and n.key) .. " " .. tostring(n and n.step)
end)
-- BUG-02 : pas de Jugement sous Fureur quand un autre tank a la cible
for _, pg in ipairs({ 5, 6, 7 }) do
    scenario("B02-" .. pg, "Autre tank : aucun Jugement sous Fureur (page " .. pg .. ")",
        "Protection, Fureur active, Jugement prêt", "La cible frappe un allié de rôle TANK",
        "Le Jugement (qui provoquerait) n'est conseillé ni maintenant ni ensuite", function()
        fresh({ page = pg, book = PROT_BOOK, talents = { 0, 31, 5 }, sv = { opener = "never" } })
        _G.UnitThreatSituation = function() return 1 end
        _G.UnitGroupRolesAssigned = function() return "TANK" end
        buff("Sceau de fureur"); buff("Fureur vertueuse")
        setTarget({ hostile = true, hp = 9000, max = 9000 }); unit.targettarget = { exists = true, isPlayer = false }; upd()
        return nk() ~= "judgement" and nx() ~= "judgement", tostring(nk()) .. " → " .. tostring(nx())
    end)
end
-- BUG-03 : talent Courroux descellé exigé
scenario("B03", "Sans talent, 3 échos résiduels : pas d'échange",
    "Vindicte, Autorité, talent absent, compteur résiduel à 3 et buff lu x3", "Évaluation",
    "Pas de Sceau de piété, pas d'alerte « 3 échos confirmés »", function()
    fresh({ page = 2 })
    -- rc.3 : un écho lu en clair prouve le talent ; « absent » doit donc être
    -- explicite (IsPlayerSpell = faux) / talent explicitly absent
    _G.IsPlayerSpell = function() return false end
    buff("Sceau d’autorité"); buff("Écho d'autorité", { count = 3 }); setTarget({ hostile = true, hp = 9000, max = 9000 })
    cds["Jugement"] = { M.time, 8 }; cds["Frappe sacrée"] = { M.time, 10 }
    sns.Tracker.echo = { inst = 9, count = 3, at = M.time, source = "read", conf = "confirmed" }
    upd()
    return nk() ~= "righteousness" and not hasAlert("3 échos"), tostring(nk())
end)
-- BUG-04 : disparition ≠ consommation
local function echoSetup(exp)
    fresh({ page = 2 })
    _G.IsPlayerSpell = function(id) return id == 1310735 end
    setTarget({ hostile = true, hp = 9000, max = 9000 })
    cast(20375)
    sns.Tracker.echo = { inst = 401, count = 3, at = M.time, source = "events", conf = "minimum", exp = exp }
    cast(21084); buff("Sceau de piété")
end
scenario("B04a", "Expiration naturelle : pas de consommation",
    "Piété lancée avec 3 échos (instance 401)", "Aucun coup ; 16 s plus tard l'aura est retirée",
    "État « expired », message « Échos expirés », jamais « consommation »", function()
    echoSetup(nil)
    M.time = M.time + 16
    M.FireEvent("UNIT_AURA", "player", { removedAuraInstanceIDs = { 401 } }); upd()
    local st = sns.Bar.last.st
    return st.echoState == "expired" and hasAlert("Échos expirés") and not hasAlert("onsommation") and nk() == "command",
        tostring(st.echoState)
end)
scenario("B04b", "Disparition tôt sans fin connue : consommation supposée",
    "Piété lancée avec 3 échos, fin de l'aura inconnue", "Aura retirée 1 s après",
    "État « consumedAssumed », message sans « confirmée »", function()
    echoSetup(nil)
    M.time = M.time + 1
    M.FireEvent("UNIT_AURA", "player", { removedAuraInstanceIDs = { 401 } }); upd()
    local st = sns.Bar.last.st
    local conf = false
    for _, a in ipairs(sns.Bar.last.alerts) do if tostring(a[1]):find("confirmée", 1, true) then conf = true end end
    return st.echoState == "consumedAssumed" and not conf and nk() == "command", tostring(st.echoState)
end)
scenario("B04c", "Disparition avant la fin lue : consommation confirmée",
    "Piété lancée avec 3 échos, fin de l'aura connue (dans 10 s)", "Aura retirée 1 s après",
    "État « consumed »", function()
    echoSetup(M.time + 10)
    M.time = M.time + 1
    M.FireEvent("UNIT_AURA", "player", { removedAuraInstanceIDs = { 401 } }); upd()
    return sns.Bar.last.st.echoState == "consumed", tostring(sns.Bar.last.st.echoState)
end)
scenario("B04d", "Coup raté et changement de cible : toujours en attente",
    "Piété lancée avec 3 échos", "3 s sans retrait d'aura, changement de cible",
    "État « releasing » maintenu, Autorité pas conseillée", function()
    echoSetup(nil)
    M.time = M.time + 3; M.FireEvent("PLAYER_TARGET_CHANGED"); upd()
    return sns.Bar.last.st.echoState == "releasing" and nk() ~= "command", tostring(sns.Bar.last.st.echoState) .. " " .. tostring(nk())
end)
scenario("B04e", "Événement d'aura incomplet : rien de conclu",
    "Piété lancée avec 3 échos", "UNIT_AURA sans liste (isFullUpdate secret), puis table vide",
    "État « releasing » maintenu", function()
    echoSetup(nil)
    _G.issecretvalue = function(v) return v == SECRET end
    M.FireEvent("UNIT_AURA", "player", { isFullUpdate = SECRET })
    M.FireEvent("UNIT_AURA", "player", {})
    upd()
    return sns.Bar.last.st.echoState == "releasing", tostring(sns.Bar.last.st.echoState)
end)
-- BUG-05 : recharges et utilisabilité inconnues
local function cdScen(id, name, setup)
    scenario(id, name, "Vindicte, Solo, Autorité, cible hostile", "API de recharge : " .. name,
        "Jamais « vérifié » : Jugement conseillé en orange ou écarté, recharge non confirmée", function()
        fresh({ page = 2 })
        buff("Sceau d’autorité"); setTarget({ hostile = true, hp = 9000, max = 9000 })
        setup()
        upd()
        local c = sns.Spells.CdState("judgement")
        return (not c.confirmed) and nc() ~= "verified", tostring(nk()) .. " " .. tostring(nc()) .. " cd=" .. c.state .. "/" .. tostring(c.source)
    end)
end
cdScen("B05a", "erreur de l'API", function() _G.GetSpellCooldown = function() error("API refusée") end end)
cdScen("B05b", "réponse nil", function() _G.GetSpellCooldown = function() return nil end end)
cdScen("B05c", "API absente", function() _G.GetSpellCooldown = nil end)
scenario("B05d", "Utilisabilité cachée : Marteau de courroux à vérifier (0.5.1 : seul cas où elle compte, avec un mana inconnu ou bas)",
    "Vindicte, Solo, Autorité, cible à 10 % (vie cachée), Jugement en recharge", "IsUsableSpell et vie de la cible secrets",
    "Marteau de courroux conseillé en orange « utilisabilité inconnue »", function()
    fresh({ page = 2 })
    buff("Sceau d’autorité"); setTarget({ hostile = true, hp = 900, max = 9000 })
    cds["Jugement"] = { M.time, 8 }
    _G.issecretvalue = function(v) return v == SECRET end
    _G.IsUsableSpell = function() return SECRET, SECRET end
    -- Vie de la cible cachée aussi : rien ne prouve qu'elle est sous 20 %
    local realH = _G.UnitHealth
    _G.UnitHealth = function(n) if n == "target" then return SECRET end return realH(n) end
    upd()
    return nk() == "wrath" and nc() == "conditional" and unk("utilisabilité inconnue"), tostring(nk()) .. " " .. tostring(nc())
end)
scenario("B05e", "Utilisabilité : erreur de l'API",
    "Vindicte, Solo, Autorité, cible hostile", "IsUsableSpell lève une erreur",
    "Jamais « vérifié »", function()
    fresh({ page = 2 })
    buff("Sceau d’autorité"); setTarget({ hostile = true, hp = 9000, max = 9000 })
    _G.IsUsableSpell = function() error("refus") end
    upd()
    return nc() ~= "verified", tostring(nk()) .. " " .. tostring(nc())
end)
-- BUG-06 : lecture fiable prioritaire sur le suivi
scenario("B06a", "Croisé jugé mais debuff absent à la lecture",
    "Vindicte, Élite, debuffs de la cible lisibles", "Jugement lancé sous Croisé, aucun debuff sur la cible",
    "Jugement du Croisé considéré absent (lecture prioritaire)", function()
    fresh({ page = 1 })
    setTarget({ hostile = true, hp = 50000, max = 50000, classif = "elite" }); buff("Sceau du Croisé")
    cast(21082); cast(20271); M.time = M.time + 1; upd()
    return sns.Bar.last.st.t.jotc == false, tostring(sns.Bar.last.st.t.jotc)
end)
scenario("B06b", "Marteau de la justice réussi mais pas d'étourdissement lu",
    "Vindicte, Contrôle, debuffs de la cible lisibles", "Marteau de la justice lancé, aucun étourdissement sur la cible",
    "Cible non étourdie", function()
    fresh({ page = 4 })
    buff("Sceau d’autorité"); setTarget({ hostile = true, hp = 9000, max = 9000 })
    cast(853); M.time = M.time + 1; upd()
    return sns.Bar.last.st.t.stunned == false, tostring(sns.Bar.last.st.t.stunned)
end)
scenario("B06c", "Repentir réussi mais pas d'effet lu",
    "Vindicte, Contrôle, debuffs lisibles", "Repentir lancé, rien sur la cible", "Cible non neutralisée", function()
    fresh({ page = 4 })
    buff("Sceau d’autorité"); setTarget({ hostile = true, hp = 9000, max = 9000, ctype = "Humanoïde" })
    cast(20066); M.time = M.time + 1; upd()
    return sns.Bar.last.st.t.stunned == false, tostring(sns.Bar.last.st.t.stunned)
end)
scenario("B06d", "Bouclier divin lancé, Longanimité absente à la lecture",
    "Protection, débuffs du joueur lisibles", "Bouclier divin lancé, aucune Longanimité lue", "Longanimité absente", function()
    fresh({ page = 8, book = PROT_BOOK, talents = { 0, 31, 5 } })
    cast(642); M.time = M.time + 1; upd()
    return sns.Bar.last.st.forbearance == false, tostring(sns.Bar.last.st.forbearance)
end)
scenario("B06e", "Rempart lancé, buff absent à la lecture",
    "Protection, buffs lisibles", "Rempart de templier lancé, pas de buff lu", "Aucun défensif actif", function()
    fresh({ page = 8, book = PROT_BOOK, talents = { 0, 31, 5 } })
    cast(1311015); M.time = M.time + 1; upd()
    return sns.Bar.last.st.defActive == false, tostring(sns.Bar.last.st.defActive)
end)
scenario("B06f", "Sceau lancé mais absent à la lecture ; Fureur vertueuse lue absente",
    "Protection, buffs lisibles", "Sceau de fureur lancé, aucun buff ; Fureur vertueuse vue avant puis absente",
    "Sceau absent, Fureur vertueuse absente", function()
    fresh({ page = 5, book = PROT_BOOK, talents = { 0, 31, 5 } })
    buff("Fureur vertueuse"); upd(); clearBuffs()
    cast(1311649); upd()
    return sns.Bar.last.st.seal == nil and sns.Bar.last.st.rf == false, tostring(sns.Bar.last.st.seal) .. " " .. tostring(sns.Bar.last.st.rf)
end)
-- BUG-07 : Protection en zone
scenario("B07a", "Pack : cible loin, autres ennemis possibles",
    "Protection, Tank pack, combat, Fureur, Jugement en recharge", "Cible hors de portée de mêlée",
    "Consécration non écartée : conseillée en orange (ennemis proches non vérifiés)", function()
    fresh({ page = 6, book = PROT_BOOK, talents = { 0, 31, 5 } })
    _G.IsSpellInRange = function(n) if n == "Frappe sacrée" then return 0 end return 1 end
    buff("Sceau de fureur"); buff("Fureur vertueuse"); setTarget({ hostile = true, hp = 9000, max = 9000 })
    cds["Jugement"] = { M.time, 8 }
    M.combat, M.inFight = true, true; upd()
    local ok = nk() == "consecration" and nc() == "conditional"
    M.combat, M.inFight = false, false
    return ok, tostring(nk()) .. " " .. tostring(nc())
end)
scenario("B07b", "Pack : tu encaisses, Bouclier sacré en priorité",
    "Protection, Tank pack, combat, tu tanks (menace 3), Bouclier sacré absent", "Évaluation",
    "Bouclier sacré avant la Consécration", function()
    fresh({ page = 6, book = PROT_BOOK, talents = { 0, 31, 5 } })
    _G.UnitThreatSituation = function() return 3 end
    buff("Sceau de fureur"); buff("Fureur vertueuse"); setTarget({ hostile = true, hp = 9000, max = 9000 })
    unit.targettarget = { exists = true, isPlayer = true }
    M.combat, M.inFight = true, true; upd()
    local ok = nk() == "holyShield"
    M.combat, M.inFight = false, false
    return ok, tostring(nk())
end)
scenario("B07c", "Bouclier divin en groupe pendant que tu tanks : à vérifier",
    "Protection, Urgence, vie 15 %, en groupe, Rempart et Protection divine en recharge", "Évaluation",
    "Bouclier divin conseillé en orange avec la note de groupe", function()
    fresh({ page = 8, book = PROT_BOOK, talents = { 0, 31, 5 } })
    _G.IsInGroup = function() return true end
    unit.player.hp = 1300; M.combat, M.inFight = true, true
    cds["Rempart de templier"] = { M.time, 300 }; cds["Protection divine"] = { M.time, 300 }
    upd()
    local ok = nk() == "bubble" and nc() == "conditional" and unk("groupe")
    M.combat, M.inFight = false, false; _G.IsInGroup = nil
    return ok, tostring(nk()) .. " " .. tostring(nc())
end)
-- BUG-08 : enregistreur
scenario("B08a", "Enregistreur : vie, mana, menace, raisons, alertes, rejets, barre masquée",
    "Protection, enregistrement actif, barre masquée, couleurs des barres et centre désactivés", "Changements de vie, de menace et d'alertes",
    "Lignes vie/mana chiffrées, menace, apparition et disparition d'alerte, rejets sans conseil, spécialisation", function()
    fresh({ page = 8, book = PROT_BOOK, talents = { 0, 31, 5 }, sv = { gameBars = false, hud = false } })
    SlashCmdList.SHADSUNDIVINEFLOW("record start")
    sns.Bar.SetShown(false)
    local status = 3
    _G.UnitThreatSituation = function() return status end
    setTarget({ hostile = true, hp = 9000, max = 9000 })
    M.combat, M.inFight = true, true
    unit.player.hp = 1800
    for _, n in ipairs({ "Rempart de templier", "Protection divine", "Bouclier divin", "Imposition des mains", "Marteau de la justice" }) do cds[n] = { M.time, 300 } end
    upd(); status = 1; upd(); unit.player.hp = 9000; upd()
    M.combat, M.inFight = false, false
    local exp = sns.Recorder.Export()
    local ok = exp:find("Vie 20 %%") and exp:find("Menace") and exp:find("Alerte disparue", 1, true)
        and exp:find("Rejets", 1, true) and exp:find("Spécialisation", 1, true)
    sns.Recorder.Stop()
    return ok and true or false, (exp:gsub("\n", " | ")):sub(1, 300)
end)
scenario("B08b", "Enregistreur : valeurs secrètes jamais écrites",
    "Enregistrement actif", "Vie et menace secrètes", "« inconnue », aucune valeur secrète dans l'export", function()
    fresh({ page = 2 })
    SlashCmdList.SHADSUNDIVINEFLOW("record start")
    _G.issecretvalue = function(v) return v == SECRET end
    _G.UnitHealth = function() return SECRET end
    _G.UnitThreatSituation = function() return SECRET end
    setTarget({ hostile = true, hp = 9000, max = 9000 }); upd()
    local exp = sns.Recorder.Export()
    sns.Recorder.Stop()
    return exp:find("<secret>", 1, true) == nil and exp:find("Vie inconnue", 1, true) ~= nil, (exp:gsub("\n", " | ")):sub(1, 200)
end)
-- Vérifications complémentaires
scenario("C1", "Ancienne tentative jamais associée à un autre lancement (GUID)",
    "Vindicte, identifiant de sort caché", "Envoi de la Frappe (GUID g1), puis réussite d'un autre lancement (GUID g2, identifiant caché)",
    "Rien d'attribué à la Frappe", function()
    fresh({ page = 2 })
    _G.issecretvalue = function(v) return v == SECRET end
    M.FireEvent("UNIT_SPELLCAST_SENT", "player", "cible", "g1", 679)
    M.FireEvent("UNIT_SPELLCAST_SUCCEEDED", "player", "g2", SECRET)
    local a = sns.Tracker.casts.strike
    M.FireEvent("UNIT_SPELLCAST_SUCCEEDED", "player", "g1", SECRET)
    return a == nil and sns.Tracker.casts.strike ~= nil, tostring(a) .. " / " .. tostring(sns.Tracker.casts.strike)
end)
scenario("C2", "Double spécialisation : changement Vindicte → Protection → Vindicte",
    "Talents illisibles (0/0), grimoire Vindicte, recharge du Jugement apprise 8 s", "Changement de grimoire (Protection) puis retour",
    "Pages 5-8 puis 1-4 ; la recharge apprise de Vindicte revient", function()
    fresh({ page = 2, talents = { 0, 0, 0 } })
    sns.Tracker.LearnCooldown("judgement", 8)
    book = PROT_BOOK; M.FireEvent("ACTIVE_TALENT_GROUP_CHANGED"); M.RunTimers()
    local prot = sns.Bar.spec == "prot" and _G.ShadsunDivineFlowBar:GetAttribute("first") == 5 and sns.db.learned.cd.judgement == nil
    book = RET_BOOK; M.FireEvent("ACTIVE_TALENT_GROUP_CHANGED"); M.RunTimers()
    return prot and sns.Bar.spec == "ret" and sns.db.learned.cd.judgement == 8,
        tostring(prot) .. " / " .. tostring(sns.Bar.spec) .. " / " .. tostring(sns.db.learned.cd.judgement)
end)
scenario("C4", "Fin de sceau estimée dépassée puis relevé : pas de redémarrage",
    "Sceau d'autorité lancé (fin estimée), 31 s passées", "Relevé : sceau visible sans fin lisible, à plusieurs reprises",
    "Pas de nouvelle fin estimée à +30 s", function()
    fresh({ page = 2 })
    local T = sns.Tracker
    cast(20375); M.time = M.time + 31
    T.Seal()
    T.Remember(600, { name = "Sceau d’autorité", norm = "sceau d'autorité", count = 0, duration = 0, expires = 0 })
    local e1 = T.sealExp
    M.time = M.time + 1; T.Seal()
    T.Remember(600, { name = "Sceau d’autorité", norm = "sceau d'autorité", count = 0, duration = 0, expires = 0 })
    return (e1 or 0) < M.time - 1 and (T.sealExp or 0) < M.time, string.format("%.1f / %.1f (maintenant %.1f)", e1 or -1, T.sealExp or -1, M.time)
end)
scenario("C5", "Alerte d'urgence prioritaire sur une alerte répétitive",
    "Protection, Urgence, débuff à retirer, vie 20 %, tout en recharge", "Évaluation",
    "L'alerte au centre est « Aucun défensif disponible », pas l'Épuration", function()
    fresh({ page = 8, book = PROT_BOOK, talents = { 0, 31, 5 } })
    unit.player.hp = 1800; M.combat, M.inFight = true, true
    auras.player.HARMFUL = { { "Poison" } }
    _G.UnitAura = (function(real) return function(n, i, f)
        if n == "player" and f == "HARMFUL|RAID" then if i == 1 then return "Poison" end return nil end
        return real(n, i, f) end end)(_G.UnitAura)
    for _, n in ipairs({ "Rempart de templier", "Protection divine", "Bouclier divin", "Imposition des mains", "Marteau de la justice" }) do cds[n] = { M.time, 300 } end
    upd()
    local txt = sns.Bar.alert.text.__text or ""
    M.combat, M.inFight = false, false
    return sns.Bar.last.st.dispel == true and txt:find("Aucun défensif", 1, true) ~= nil, txt
end)
scenario("C5b", "Vie basse prioritaire sur l'Épuration (Tank mono-cible)",
    "Protection, Tank mono-cible, débuff à retirer, vie 20 %, combat", "Évaluation",
    "L'alerte au centre est « Vie basse », pas l'Épuration", function()
    fresh({ page = 5, book = PROT_BOOK, talents = { 0, 31, 5 } })
    unit.player.hp = 1800; M.combat, M.inFight = true, true
    buff("Fureur vertueuse"); buff("Sceau de fureur")
    _G.UnitAura = (function(real) return function(n, i, f)
        if n == "player" and f == "HARMFUL|RAID" then if i == 1 then return "Poison" end return nil end
        return real(n, i, f) end end)(_G.UnitAura)
    upd()
    local txt = sns.Bar.alert.text.__text or ""
    M.combat, M.inFight = false, false
    return sns.Bar.last.st.dispel == true and txt:find("Vie basse", 1, true) ~= nil, txt
end)
scenario("C6", "Même confiance sur la barre, le centre et les barres du jeu",
    "Vindicte, Solo, guidage au centre actif", "Portée inconnue (conseil orange)",
    "Bordure orange sur la barre, texte orange au centre, orange sur les barres du jeu", function()
    fresh({ page = 2, sv = { hud = true } })
    local cap = captureBars()
    _G.IsSpellInRange = function() return nil end
    buff("Sceau d’autorité"); setTarget({ hostile = true, hp = 9000, max = 9000 }); upd()
    local key = nk()
    local b
    for _, x in ipairs(sns.Bar.slots) do if x.spellKey == key then b = x end end
    local col = cap.colors and cap.colors[key]
    local hud = sns.Hud.frame and sns.Hud.frame.now.__text or ""
    return nc() == "conditional" and b and b.__border and b.__border[2] == 0.6 and col and col[2] == 0.6 and hud:find("ffff9933", 1, true) ~= nil,
        tostring(key) .. " " .. tostring(col and col[2]) .. " " .. hud
end)

-- ----------------------------------------------------- rc.3 (audit n° 3) ----
section("Scénarios 0.5.0-rc.3")
local function refuse(filter)
    local real = _G.UnitAura
    _G.UnitAura = function(n, i, f)
        if n == "player" and (f or "HELPFUL") == filter then error("restricted: secret while tainted") end
        return real(n, i, f)
    end
    return function() _G.UnitAura = real end
end
local function refuseTarget()
    local real = _G.UnitAura
    _G.UnitAura = function(n, i, f) if n == "target" then error("restricted") end return real(n, i, f) end
end
-- BUG-09 : sceau inconnu ≠ sceau absent
scenario("S1", "Auras illisibles, aucun lancement : sceau inconnu",
    "Vindicte, Solo, combat, cible hostile", "Lecture des buffs refusée, aucun sceau lancé depuis le chargement",
    "Pas de « Plus de sceau actif » ; Autorité conseillée en orange « sceau illisible »", function()
    fresh({ page = 2 })
    setTarget({ hostile = true, hp = 9000, max = 9000 }); M.combat, M.inFight = true, true
    refuse("HELPFUL"); upd()
    local ok = not hasAlert("Plus de sceau actif") and nk() == "command" and nc() == "conditional" and unk("sceau illisible")
        and sns.Bar.last.st.sealState == "unknown"
    M.combat, M.inFight = false, false
    return ok, tostring(nk()) .. " " .. tostring(nc()) .. " " .. tostring(sns.Bar.last.st.sealState)
end)
scenario("S2", "Auras illisibles, Autorité lancée : sceau suivi",
    "Vindicte, Solo, combat", "Autorité lancée (réussie), puis lecture refusée",
    "Sceau suivi (état tracked), pas d'alerte, Jugement conseillé", function()
    fresh({ page = 2 })
    setTarget({ hostile = true, hp = 9000, max = 9000 }); M.combat, M.inFight = true, true
    cast(20375); refuse("HELPFUL"); upd()
    local st = sns.Bar.last.st
    local ok = st.sealState == "tracked" and st.seal == "command" and not hasAlert("Plus de sceau") and nk() == "judgement"
    M.combat, M.inFight = false, false
    return ok, tostring(st.sealState) .. " " .. tostring(nk())
end)
scenario("S3", "Auras lisibles sans sceau : absence confirmée",
    "Vindicte, Solo, combat", "Aucun sceau dans les buffs lisibles", "Alerte « Plus de sceau actif », état absent", function()
    fresh({ page = 2 })
    setTarget({ hostile = true, hp = 9000, max = 9000 }); M.combat, M.inFight = true, true; upd()
    local ok = hasAlert("Plus de sceau actif") and sns.Bar.last.st.sealState == "absent" and nc() == "verified"
    M.combat, M.inFight = false, false
    return ok, tostring(sns.Bar.last.st.sealState)
end)
scenario("S4", "Protection, auras illisibles, aucun lancement",
    "Protection, Tank mono-cible, combat", "Lecture des buffs refusée", "Sceau de fureur en orange, pas d'alerte affirmative", function()
    fresh({ page = 5, book = PROT_BOOK, talents = { 0, 31, 5 }, sv = { opener = "never" } })
    setTarget({ hostile = true, hp = 9000, max = 9000 }); M.combat, M.inFight = true, true
    refuse("HELPFUL"); upd()
    local ok = nk() == "fury" and nc() == "conditional" and not hasAlert("Plus de sceau actif")
    M.combat, M.inFight = false, false
    return ok, tostring(nk()) .. " " .. tostring(nc())
end)
-- BUG-10 : association des tentatives
local function secretOn() _G.issecretvalue = function(v) return v == SECRET end end
scenario("G1", "Tentative sans GUID : association incertaine",
    "Vindicte, identifiant caché", "Clic (sans GUID) puis réussite secrète GUID g1",
    "Lancement noté incertain, recharge jamais confirmée", function()
    fresh({ page = 2 }); secretOn()
    _G.GetSpellCooldown = function() return SECRET, SECRET, 1 end
    sns.Tracker.Attempt("strike", "test")
    M.FireEvent("UNIT_SPELLCAST_SUCCEEDED", "player", "g1", SECRET)
    local c = sns.Spells.CdState("strike")
    return sns.Tracker.casts.strike ~= nil and sns.Tracker.uncertain.strike ~= nil and not c.confirmed and c.source == "uncertain",
        tostring(sns.Tracker.uncertain.strike) .. " " .. tostring(c.source)
end)
scenario("G2", "GUID de réussite absent : association incertaine",
    "Vindicte, identifiant caché", "Envoi Frappe g1, réussite secrète sans GUID lisible", "Lancement incertain", function()
    fresh({ page = 2 }); secretOn()
    M.FireEvent("UNIT_SPELLCAST_SENT", "player", "cible", "g1", 679)
    M.FireEvent("UNIT_SPELLCAST_SUCCEEDED", "player", SECRET, SECRET)
    return sns.Tracker.uncertain.strike ~= nil, tostring(sns.Tracker.uncertain.strike)
end)
scenario("G3", "Deux lancements rapprochés",
    "Vindicte, identifiants cachés", "Envoi Frappe g1, envoi Jugement g2, réussites g1 puis g2",
    "Chaque réussite attribuée au bon sort, avec certitude", function()
    fresh({ page = 2 }); secretOn()
    M.FireEvent("UNIT_SPELLCAST_SENT", "player", "cible", "g1", 679)
    M.FireEvent("UNIT_SPELLCAST_SENT", "player", "cible", "g2", 20271)
    M.FireEvent("UNIT_SPELLCAST_SUCCEEDED", "player", "g1", SECRET)
    local s1 = sns.Tracker.casts.strike ~= nil and sns.Tracker.casts.judgement == nil
    M.FireEvent("UNIT_SPELLCAST_SUCCEEDED", "player", "g2", SECRET)
    return s1 and sns.Tracker.casts.judgement ~= nil and not sns.Tracker.uncertain.strike and not sns.Tracker.uncertain.judgement,
        tostring(s1)
end)
scenario("G4", "Tentative puis sort non catalogué",
    "Vindicte, identifiant caché", "Clic Frappe (sans GUID), envoi d'un autre sort g5 (Pierre de foyer), réussite g5 secrète",
    "Rien d'attribué à la Frappe", function()
    fresh({ page = 2 }); secretOn()
    sns.Tracker.Attempt("strike", "test")
    M.FireEvent("UNIT_SPELLCAST_SENT", "player", "", "g5", 8690)
    M.FireEvent("UNIT_SPELLCAST_SUCCEEDED", "player", "g5", SECRET)
    return sns.Tracker.casts.strike == nil, tostring(sns.Tracker.casts.strike)
end)
scenario("G5", "Ordre inattendu : réussite avant l'envoi",
    "Vindicte, identifiant caché", "Réussite secrète g1, puis envoi Frappe g1",
    "Aucune attribution certaine ; suivi marqué incomplet", function()
    fresh({ page = 2 }); secretOn()
    M.FireEvent("UNIT_SPELLCAST_SUCCEEDED", "player", "g1", SECRET)
    M.FireEvent("UNIT_SPELLCAST_SENT", "player", "cible", "g1", 679)
    return sns.Tracker.casts.strike == nil and sns.Tracker.TrackingGap(), tostring(sns.Tracker.casts.strike)
end)
scenario("G6", "Clic reçu après l'envoi : GUID gardé",
    "Vindicte, identifiant caché", "Envoi Frappe g1, puis PostClick (sans GUID), réussite g1 secrète",
    "Attribution certaine à la Frappe", function()
    fresh({ page = 2 }); secretOn()
    M.FireEvent("UNIT_SPELLCAST_SENT", "player", "cible", "g1", 679)
    sns.Tracker.Attempt("strike", "bar")
    M.FireEvent("UNIT_SPELLCAST_SUCCEEDED", "player", "g1", SECRET)
    return sns.Tracker.casts.strike ~= nil and not sns.Tracker.uncertain.strike, tostring(sns.Tracker.uncertain.strike)
end)
scenario("G7", "Suivi incomplet et longue recharge",
    "Protection, recharges cachées, chargé depuis 2000 s, lancement non identifié il y a 90 s", "Évaluation d'Imposition des mains (20 min)",
    "Recharge « non lisible », jamais disponible présumée", function()
    fresh({ page = 8, book = PROT_BOOK, talents = { 0, 31, 5 } }); secretOn()
    sns.Tracker.since = M.time - 2000
    sns.Tracker.gapAt = M.time - 90
    _G.GetSpellCooldown = function() return SECRET, SECRET, 1 end
    local c = sns.Spells.CdState("loh")
    return c.source == "unreadable", tostring(c.source)
end)
-- BUG-11 : suivi invalidé ne réapparaît pas
local function staleScen(id, name, pageOpts, doCast, after, check_)
    scenario(id, "Effet démenti puis lecture perdue : " .. name, "Lecture fiable puis indisponible", "Lancé, absent à la lecture 1 s après, puis lecture refusée",
        "L'effet ne réapparaît pas", function()
        fresh(pageOpts)
        setTarget({ hostile = true, hp = 9000, max = 9000, ctype = "Humanoïde" })
        doCast(); M.time = M.time + 1; upd()
        after(); M.combat, M.inFight = true, true; upd()
        local ok, info = check_(sns.Bar.last.st)
        M.combat, M.inFight = false, false
        return ok, info
    end)
end
local PROT = { page = 8, book = PROT_BOOK, talents = { 0, 31, 5 } }
staleScen("I1", "Longanimité", PROT, function() cast(642) end, function() refuse("HARMFUL") end,
    function(st) return st.forbearance == false, tostring(st.forbearance) end)
staleScen("I2", "défensif (Rempart)", PROT, function() cast(1311015) end, function() refuse("HELPFUL") end,
    function(st) return st.defActive == false, tostring(st.defActive) end)
staleScen("I3", "sceau", { page = 2 }, function() cast(20375) end, function() refuse("HELPFUL") end,
    function(st) return st.seal == nil and st.sealState == "unknown", tostring(st.seal) .. " " .. tostring(st.sealState) end)
staleScen("I4", "Jugement du Croisé", { page = 1 }, function() buff("Sceau du Croisé"); cast(21082); cast(20271) end, function() refuseTarget() end,
    function(st) return st.t.jotc == false, tostring(st.t.jotc) end)
staleScen("I5", "étourdissement", { page = 4 }, function() cast(853) end, function() refuseTarget() end,
    function(st) return st.t.stunned == false, tostring(st.t.stunned) end)
staleScen("I6", "Fureur vertueuse", PROT, function() buff("Fureur vertueuse"); upd(); clearBuffs() end, function() refuse("HELPFUL") end,
    function(st) return st.rf == false, tostring(st.rf) end)
-- BUG-12 : Colère divine et Bouclier sacré en tank
scenario("H1", "Colère divine pendant que tu encaisses : à vérifier",
    "Protection, Tank pack, combat, tu tanks, morts-vivants, Bouclier sacré lu actif, Jugement et Consécration en recharge", "Évaluation",
    "Colère divine en orange (incantation non vérifiée sous les coups) ; Bouclier sacré pas renouvelé", function()
    fresh({ page = 6, book = PROT_BOOK, talents = { 0, 31, 5 } })
    _G.UnitThreatSituation = function() return 3 end
    buff("Sceau de fureur"); buff("Fureur vertueuse"); buff("Bouclier sacré")
    setTarget({ hostile = true, hp = 9000, max = 9000, ctype = "Mort-vivant" }); unit.targettarget = { exists = true, isPlayer = true }
    cds["Jugement"] = { M.time, 8 }; cds["Consécration"] = { M.time, 8 }
    M.combat, M.inFight = true, true; upd()
    local ok = nk() == "holyWrath" and nc() == "conditional" and unk("incantation")
    M.combat, M.inFight = false, false
    return ok, tostring(nk()) .. " " .. tostring(nc())
end)
scenario("H2", "Bouclier sacré suivi actif (auras illisibles) : pas de priorité défensive",
    "Protection, Tank pack, combat, tu tanks", "Bouclier sacré lancé il y a 2 s, buffs illisibles",
    "Pas de « Tu encaisses : Bouclier sacré d'abord »", function()
    fresh({ page = 6, book = PROT_BOOK, talents = { 0, 31, 5 } })
    _G.UnitThreatSituation = function() return 3 end
    setTarget({ hostile = true, hp = 9000, max = 9000 })
    M.combat, M.inFight = true, true
    cast(1311649); cast(20925); M.time = M.time + 2; refuse("HELPFUL"); upd()
    local n = sns.Bar.last.now
    local ok = not (n and n.reason == "Tu encaisses : Bouclier sacré d'abord")
    M.combat, M.inFight = false, false
    return ok, tostring(n and n.key) .. " " .. tostring(n and n.reason)
end)
-- BUG-13 : talent Courroux descellé
scenario("U1", "Ancien identifiant d'écho, talent absent",
    "Vindicte, identifiant d'écho appris autrefois, IsPlayerSpell = faux, compteur résiduel 3", "Évaluation sous Autorité",
    "Talent absent : pas d'échange ni de ligne d'échos", function()
    fresh({ page = 2, sv = { learned = { echoId = 1311703, cd = {}, dur = {} } } })
    _G.IsPlayerSpell = function() return false end
    buff("Sceau d’autorité"); setTarget({ hostile = true, hp = 9000, max = 9000 })
    sns.Tracker.echo = { inst = 9, count = 3, at = M.time, source = "events", conf = "confirmed" }
    M.combat, M.inFight = true, true; upd()
    local ok = sns.Bar.last.st.unsealedState == "absent" and nk() ~= "righteousness" and not sns.Bar.watch
    M.combat, M.inFight = false, false
    return ok, tostring(sns.Bar.last.st.unsealedState) .. " " .. tostring(nk())
end)
scenario("U2", "Talent non vérifiable (IsPlayerSpell absent), identifiant appris",
    "Vindicte, IsPlayerSpell indisponible, identifiant d'écho appris, combat, buffs illisibles, Autorité suivie", "Évaluation",
    "État « possible » ; ligne d'échos marquée « talent non vérifiable », jamais d'échange vert", function()
    fresh({ page = 2, sv = { learned = { echoId = 1311703, cd = {}, dur = {} } } })
    setTarget({ hostile = true, hp = 9000, max = 9000 }); M.combat, M.inFight = true, true
    cast(20375); refuse("HELPFUL"); upd()
    local txt = sns.Bar.frame.nextText.__text or ""
    local ok = sns.Bar.last.st.unsealedState == "possible" and txt:find("talent non vérifiable", 1, true) ~= nil
        and not (nk() == "righteousness" and nc() == "verified")
    M.combat, M.inFight = false, false
    return ok, tostring(sns.Bar.last.st.unsealedState) .. " " .. txt
end)
scenario("U4", "Écho lu en clair : talent confirmé même sans IsPlayerSpell",
    "Vindicte, IsPlayerSpell indisponible", "Écho d'autorité x2 lu", "État « confirmed »", function()
    fresh({ page = 2 })
    buff("Sceau d’autorité"); buff("Écho d'autorité", { count = 2 }); upd()
    return sns.Bar.last.st.unsealedState == "confirmed", tostring(sns.Bar.last.st.unsealedState)
end)
scenario("U3", "Talent confirmé", "Vindicte, IsPlayerSpell = vrai", "Évaluation", "État « confirmed »", function()
    fresh({ page = 2 }); _G.IsPlayerSpell = function(id) return id == 1310735 end; upd()
    return sns.Bar.last.st.unsealedState == "confirmed", tostring(sns.Bar.last.st.unsealedState)
end)
-- BUG-14 : moteur d'enchaînements
scenario("Q1", "Plus aucun contournement des conditions (ignoreCond)", "Code source", "Lecture de Core/Engine.lua",
    "Le mot ignoreCond n'existe plus", function()
    local src = assert(io.open(ADDON .. "/Core/Engine.lua")):read("*a")
    return src:find("ignoreCond", 1, true) == nil, "présent : " .. tostring(src:find("ignoreCond", 1, true) ~= nil)
end)
scenario("Q2", "Enchaînement lancé hors de sa situation : jamais démarré",
    "Vindicte, page Solo", "Marteau de la justice lancé, puis passage en page Contrôle", "Aucun enchaînement actif, aucune étape", function()
    fresh({ page = 2 })
    buff("Sceau d’autorité"); setTarget({ hostile = true, hp = 9000, max = 9000 })
    cast(853)
    local started = sns.Sequence.active ~= nil
    _G.ShadsunDivineFlowBar:SetAttribute("page", 4); upd()
    local n = sns.Bar.last.now
    return not started and not (n and n.step), tostring(started) .. " " .. tostring(n and n.step)
end)
scenario("Q3", "Étape lancée alors qu'elle n'est pas valide : échec",
    "Vindicte, Contrôle, Autorité", "Marteau de la justice, puis l'Autorité tombe (Piété), puis Jugement lancé",
    "Enchaînement « failed » (pas « done »)", function()
    fresh({ page = 4 })
    buff("Sceau d’autorité"); setTarget({ hostile = true, hp = 9000, max = 9000 }); upd()
    cast(853); clearBuffs(); buff("Sceau de piété"); sns.Tracker.seal = "righteousness"; upd()
    cast(20271)
    local l = sns.Sequence.last
    return l and l.state ~= "done", tostring(l and l.state) .. " " .. tostring(l and l.why)
end)
scenario("Q3b", "Validité vérifiée à la réception du lancement (sans évaluation entre-temps)",
    "Vindicte, Contrôle, Autorité", "Marteau de la justice, puis sceau Piété lancé et Jugement lancé sans évaluation intermédiaire",
    "Enchaînement non « done »", function()
    fresh({ page = 4 })
    buff("Sceau d’autorité"); setTarget({ hostile = true, hp = 9000, max = 9000 }); upd()
    cast(853); cast(21084); cast(20271)
    local l = sns.Sequence.last
    return l and l.state ~= "done", tostring(l and l.state) .. " " .. tostring(l and l.why)
end)
scenario("Q4", "Enchaînement terminé ≠ objectif atteint",
    "Vindicte, Élite, debuffs de la cible lisibles", "Croisé, Jugement, Autorité lancés ; aucun Jugement du Croisé sur la cible",
    "Enchaînement « done », objectif « non atteint » ; avec le debuff lu : « atteint »", function()
    fresh({ page = 1 })
    -- rc.4 : l'objectif exige une cible identifiable (même GUID)
    _G.UnitGUID = function(u) if u == "target" then return "Creature-1" end end
    setTarget({ hostile = true, hp = 50000, max = 50000, classif = "elite" })
    buff("Sceau du Croisé"); cast(21082); upd(); cast(20271); clearBuffs(); buff("Sceau d’autorité"); cast(20375)
    M.time = M.time + 1; upd()
    local g1 = sns.Sequence.last and sns.Sequence.last.state == "done" and sns.Sequence.last.goal
    fresh({ page = 1 })
    -- rc.4 : l'objectif exige une cible identifiable (même GUID)
    _G.UnitGUID = function(u) if u == "target" then return "Creature-1" end end
    setTarget({ hostile = true, hp = 50000, max = 50000, classif = "elite" })
    buff("Sceau du Croisé"); cast(21082); upd(); cast(20271); auras.target.HARMFUL = { { "Jugement du Croisé" } }
    clearBuffs(); buff("Sceau d’autorité"); cast(20375)
    M.time = M.time + 1; upd()
    local g2 = sns.Sequence.last and sns.Sequence.last.goal
    _G.UnitGUID = nil
    return g1 == "non atteint" and g2 == "atteint", tostring(g1) .. " / " .. tostring(g2)
end)
-- Vérifications finales
scenario("F1", "Touches de tes barres du jeu et cible amie : sorts personnels protégés",
    "Protection, Urgence, mode « touches de mes barres du jeu », vie 10 %, allié ciblé", "Évaluation",
    "Touche Divine Flow pour Imposition des mains, pas de couleur sur la barre du jeu, alerte « cible amie »", function()
    fresh({ page = 8, book = PROT_BOOK, talents = { 0, 31, 5 }, sv = { keyMode = "game" } })
    local cap = captureBars()
    _G.UnitIsFriend = function(_, u) return u == "target" end
    sns.GameBars.KeyOf = function(k) return "G" .. k end
    unit.player.hp = 900
    for _, n in ipairs({ "Rempart de templier", "Protection divine", "Bouclier divin" }) do cds[n] = { M.time, 300 } end
    setTarget({ hostile = false, hp = 5000, max = 5000 }); upd()
    local b
    for _, x in ipairs(sns.Bar.slots) do if x.spellKey == "loh" then b = x end end
    local lbl = b and sns.Bar.KeyLabel(b) or "?"
    local ok = nk() == "loh" and lbl ~= "Gloh" and not (cap.colors and cap.colors.loh) and hasAlert("cible amie")
    _G.UnitIsFriend = nil
    return ok, tostring(nk()) .. " " .. lbl
end)
scenario("F2", "Vie, menace et auras inconnues : indications cohérentes",
    "Protection, Tank mono-cible, combat, vie secrète, menace absente, buffs illisibles", "Évaluation",
    "Aucune affirmation (pas de « Vie basse », « Plus de sceau », « frappe un allié » en grand) ; conseil orange", function()
    fresh({ page = 5, book = PROT_BOOK, talents = { 0, 31, 5 }, sv = { opener = "never" } })
    secretOn()
    local real = _G.UnitHealth
    _G.UnitHealth = function(n) if n == "player" then return SECRET end return real(n) end
    setTarget({ hostile = true, hp = 9000, max = 9000 }); unit.targettarget = { exists = true, isPlayer = false }
    M.combat, M.inFight = true, true; refuse("HELPFUL"); upd()
    local bigs = {}
    for _, a in ipairs(sns.Bar.last.alerts) do if a.big then bigs[#bigs + 1] = a.key end end
    local ok = #bigs == 0 and nc() == "conditional"
    M.combat, M.inFight = false, false
    return ok, table.concat(bigs, ",") .. " " .. tostring(nc())
end)
scenario("F3", "Guide synchronisé avec les règles",
    "Guide et situations", "Comparaison", "Chaque sort du déroulé du guide est sur la barre de la situation (ou Fureur vertueuse) ; chaque règle a son sort sur la barre", function()
    local bad = {}
    for _, s_ in ipairs(sns.Situations.LIST) do
        local slots = {}
        for _, k in ipairs(s_.slots) do slots[k] = true end
        for _, stp in ipairs((sns.Guide.SIT[s_.id] or {}).steps or {}) do
            if not slots[stp[1]] and stp[1] ~= "rf" then bad[#bad + 1] = s_.id .. ":" .. stp[1] end
        end
        for _, r in ipairs(s_.rules) do if not slots[r[1]] then bad[#bad + 1] = s_.id .. ":règle " .. r[1] end end
    end
    return #bad == 0, table.concat(bad, ", ")
end)

-- ----------------------------------------------------- rc.4 (audit n° 4) ----
section("Scénarios 0.5.0-rc.4")
local function uncertainCast(key, id)
    -- Tentative sans GUID puis réussite à identifiant caché : association incertaine
    sns.Tracker.Attempt(key, "test")
    M.FireEvent("UNIT_SPELLCAST_SUCCEEDED", "player", "gX" .. id, SECRET)
end
-- BUG-15 : un lancement incertain n'a que des effets supposés
scenario("K1", "Sceau lancé sans certitude : pas de sceau suivi",
    "Vindicte, combat, buffs illisibles, aucun sceau suivi", "Autorité attribuée sans certitude",
    "Sceau inconnu (orange), pas « suivi » ; enregistreur : « identité incertaine »", function()
    fresh({ page = 2 }); secretOn()
    SlashCmdList.SHADSUNDIVINEFLOW("record start")
    setTarget({ hostile = true, hp = 9000, max = 9000 }); M.combat, M.inFight = true, true
    refuse("HELPFUL")
    uncertainCast("command", 20375); upd()
    local st = sns.Bar.last.st
    local exp = sns.Recorder.Export()
    local ok = st.sealState == "unknown" and st.seal == nil and exp:find("identité incertaine", 1, true) ~= nil
        and exp:find("Lancé (confirmé) : command", 1, true) == nil
    sns.Recorder.Stop(); M.combat, M.inFight = false, false
    return ok, tostring(st.sealState) .. " " .. tostring(st.seal)
end)
scenario("K2", "Jugement rapide sans certitude : recharge du Jugement inchangée",
    "Protection, recharges cachées, Jugement lancé (confirmé)", "Jugement rapide attribué sans certitude",
    "Le Jugement reste en recharge suivie", function()
    fresh({ page = 7, book = PROT_BOOK, talents = { 0, 31, 5 } }); secretOn()
    _G.GetSpellCooldown = function() return SECRET, SECRET, 1 end
    cast(20271)
    uncertainCast("swift", 1310994)
    return sns.Tracker.cdStart.judgement ~= nil and sns.Tracker.Remaining("judgement") > 0, tostring(sns.Tracker.cdStart.judgement)
end)
scenario("K3", "Défensif lancé sans certitude : ni actif ni Longanimité",
    "Protection, Urgence, combat, auras illisibles", "Rempart de templier attribué sans certitude",
    "Aucun défensif actif, pas de Longanimité suivie", function()
    fresh({ page = 8, book = PROT_BOOK, talents = { 0, 31, 5 } }); secretOn()
    M.combat, M.inFight = true, true; refuse("HELPFUL"); refuse("HARMFUL")
    uncertainCast("bulwark", 1311015); upd()
    local st = sns.Bar.last.st
    M.combat, M.inFight = false, false
    return st.defActive == false and st.forbearance == false, tostring(st.defActive) .. " " .. tostring(st.forbearance)
end)
scenario("K4", "Étape d'enchaînement lancée sans certitude : pas d'avancée",
    "Vindicte, Contrôle, Autorité, enchaînement Marteau → Jugement en cours", "Jugement attribué sans certitude",
    "Enchaînement toujours en attente du Jugement (ni avancé ni terminé)", function()
    fresh({ page = 4 }); secretOn()
    buff("Sceau d’autorité"); setTarget({ hostile = true, hp = 9000, max = 9000 }); upd()
    cast(853); upd()
    uncertainCast("judgement", 20271)
    local a = sns.Sequence.active
    return a ~= nil and a.idx == 2, sns.Sequence.Describe()
end)
scenario("K5", "Enchaînement non démarré par un lancement incertain",
    "Vindicte, Contrôle", "Marteau de la justice attribué sans certitude", "Aucun enchaînement actif", function()
    fresh({ page = 4 }); secretOn()
    setTarget({ hostile = true, hp = 9000, max = 9000 }); upd()
    uncertainCast("justice", 853)
    return sns.Sequence.active == nil, sns.Sequence.Describe()
end)
-- BUG-16 : sceau inconnu et autre tank
for _, pg in ipairs({ 5, 6, 7 }) do
    scenario("T16-" .. pg, "Sceau inconnu et autre tank : pas de Jugement (page " .. pg .. ")",
        "Protection, combat, buffs illisibles, aucun sceau suivi", "La cible frappe un allié de rôle TANK",
        "Jugement conseillé ni maintenant ni ensuite (il pourrait provoquer)", function()
        fresh({ page = pg, book = PROT_BOOK, talents = { 0, 31, 5 }, sv = { opener = "never" } })
        _G.UnitThreatSituation = function() return 1 end
        _G.UnitGroupRolesAssigned = function() return "TANK" end
        setTarget({ hostile = true, hp = 9000, max = 9000 }); unit.targettarget = { exists = true, isPlayer = false }
        -- Sceau de fureur inutilisable (mana) : la règle de Jugement est atteinte
        nomana["Sceau de fureur"] = true
        M.combat, M.inFight = true, true; refuse("HELPFUL"); upd()
        local ok = sns.Bar.last.st.sealState == "unknown" and nk() ~= "judgement" and nx() ~= "judgement"
        M.combat, M.inFight = false, false
        return ok, tostring(nk()) .. " → " .. tostring(nx())
    end)
end
-- BUG-17 : fraîcheur des enchaînements
scenario("Q5", "Délai dépassé vérifié au lancement",
    "Vindicte, Contrôle, enchaînement Marteau → Jugement (fenêtre 3 s)", "4 s sans évaluation, puis Jugement lancé",
    "Enchaînement interrompu, pas « done »", function()
    fresh({ page = 4 })
    buff("Sceau d’autorité"); setTarget({ hostile = true, hp = 9000, max = 9000 }); upd()
    cast(853); upd()
    M.time = M.time + 4; cast(20271)
    local l = sns.Sequence.last
    return sns.Sequence.active == nil and l and l.state == "interrupted", tostring(l and l.state)
end)
scenario("Q6", "État trop ancien au lancement : objectif non vérifiable",
    "Vindicte, Élite, ouverture au Croisé", "Dernière évaluation vieille de 3 s quand les étapes sont lancées",
    "Objectif « non vérifiable » même si le debuff est lu ensuite", function()
    fresh({ page = 1 })
    _G.UnitGUID = function(u) if u == "target" then return "Creature-1" end end
    setTarget({ hostile = true, hp = 50000, max = 50000, classif = "elite" })
    buff("Sceau du Croisé"); cast(21082); upd()
    M.time = M.time + 3
    cast(20271); auras.target.HARMFUL = { { "Jugement du Croisé" } }; clearBuffs(); buff("Sceau d’autorité"); cast(20375)
    M.time = M.time + 1; upd()
    _G.UnitGUID = nil
    return sns.Sequence.last and sns.Sequence.last.goal == "non vérifiable", tostring(sns.Sequence.last and sns.Sequence.last.goal)
end)
scenario("Q7", "Cible changée avant la vérification de l'objectif",
    "Vindicte, Élite, ouverture au Croisé terminée", "Nouvelle cible (autre GUID) avant la vérification",
    "Objectif « non vérifiable »", function()
    fresh({ page = 1 })
    local g = "Creature-1"
    _G.UnitGUID = function(u) if u == "target" then return g end end
    setTarget({ hostile = true, hp = 50000, max = 50000, classif = "elite" })
    buff("Sceau du Croisé"); cast(21082); upd(); cast(20271); upd()
    clearBuffs(); buff("Sceau d’autorité"); cast(20375)
    g = "Creature-2"; auras.target.HARMFUL = { { "Jugement du Croisé" } }
    M.time = M.time + 1; upd()
    _G.UnitGUID = nil
    return sns.Sequence.last and sns.Sequence.last.goal == "non vérifiable", tostring(sns.Sequence.last and sns.Sequence.last.goal)
end)
scenario("Q8", "Vérification de l'objectif trop tardive",
    "Vindicte, Élite, ouverture au Croisé terminée", "Aucune évaluation pendant 10 s",
    "Objectif « non vérifiable »", function()
    fresh({ page = 1 })
    _G.UnitGUID = function(u) if u == "target" then return "Creature-1" end end
    setTarget({ hostile = true, hp = 50000, max = 50000, classif = "elite" })
    buff("Sceau du Croisé"); cast(21082); upd(); cast(20271); upd()
    clearBuffs(); buff("Sceau d’autorité"); cast(20375); auras.target.HARMFUL = { { "Jugement du Croisé" } }
    M.time = M.time + 10; upd()
    _G.UnitGUID = nil
    return sns.Sequence.last and sns.Sequence.last.goal == "non vérifiable", tostring(sns.Sequence.last and sns.Sequence.last.goal)
end)
scenario("Q9", "Identité de la cible indisponible : objectif non vérifiable",
    "Vindicte, Élite, UnitGUID indisponible", "Ouverture au Croisé terminée, debuff lu",
    "Objectif « non vérifiable »", function()
    fresh({ page = 1 })
    setTarget({ hostile = true, hp = 50000, max = 50000, classif = "elite" })
    buff("Sceau du Croisé"); cast(21082); upd(); cast(20271); upd()
    clearBuffs(); buff("Sceau d’autorité"); cast(20375); auras.target.HARMFUL = { { "Jugement du Croisé" } }
    M.time = M.time + 1; upd()
    return sns.Sequence.last and sns.Sequence.last.goal == "non vérifiable", tostring(sns.Sequence.last and sns.Sequence.last.goal)
end)

-- ------------------------------------------------- Couleurs (0.5.0) ----
section("Couleurs des touches (0.5.0)")
scenario("COL1", "Bleu : Marteau de courroux pas prêt, jamais « Ensuite »",
    "Vindicte, Solo, Autorité, Jugement prêt, vie de la cible cachée (combat)", "Marteau de courroux inutilisable (cible au-dessus de 20 %)",
    "Ensuite ≠ Marteau de courroux ; pas de bleu sur son bouton (barre et barres du jeu)", function()
    fresh({ page = 2 }); secretOn()
    local cap = captureBars()
    buff("Sceau d’autorité"); setTarget({ hostile = true, hp = 9000, max = 9000 })
    local real = _G.UnitHealth
    _G.UnitHealth = function(n) if n == "target" then return SECRET end return real(n) end
    usable["Marteau de courroux"] = false
    M.combat, M.inFight = true, true; upd()
    local col = cap.colors and cap.colors.wrath
    local b
    for _, x in ipairs(sns.Bar.slots) do if x.spellKey == "wrath" then b = x end end
    local blueBar = b and b.__border and b.__border[3] == 1 and b.__border[1] < 0.5
    local ok = nx() ~= "wrath" and not col and not blueBar
    M.combat, M.inFight = false, false
    return ok, tostring(nk()) .. " → " .. tostring(nx())
end)
scenario("COL2", "Bleu : Marteau de courroux en recharge, jamais « Ensuite »",
    "Vindicte, Solo, Autorité, Jugement prêt, cible à 10 %", "Marteau de courroux en recharge (6 s)",
    "Ensuite ≠ Marteau de courroux", function()
    fresh({ page = 2 })
    buff("Sceau d’autorité"); setTarget({ hostile = true, hp = 900, max = 9000 })
    cds["Marteau de courroux"] = { M.time, 6 }; upd()
    return nk() ~= "wrath" and nx() ~= "wrath", tostring(nk()) .. " → " .. tostring(nx())
end)
scenario("COL3", "Bleu seulement pour une suite vérifiable",
    "Vindicte, Solo, Autorité, Jugement prêt", "« Ensuite » à vérifier (portée inconnue de la Frappe sacrée)",
    "Pas de bleu sur un « Ensuite » à vérifier ; vert sur le Jugement vérifié", function()
    fresh({ page = 2 })
    local cap = captureBars()
    _G.IsSpellInRange = function(n) if n == "Frappe sacrée" then return nil end return 1 end
    buff("Sceau d’autorité"); setTarget({ hostile = true, hp = 9000, max = 9000 }); upd()
    local nxr = sns.Bar.last.next
    local now = cap.colors and cap.colors.judgement
    local ok = nk() == "judgement" and nc() == "verified" and now and now[1] < 0.5 and now[2] > 0.8
        and (not nxr or #nxr.unknowns == 0 or not (cap.colors and cap.colors[nxr.key]))
    return ok, tostring(nk()) .. " → " .. tostring(nxr and nxr.key) .. " " .. tostring(nxr and #nxr.unknowns)
end)
scenario("COL4", "Vert seulement pour le sort conseillé, une seule touche",
    "Vindicte, Solo, Autorité, Jugement prêt", "Évaluation", "Un seul bouton vert (Jugement) ; aucun autre en vert", function()
    fresh({ page = 2 })
    local cap = captureBars()
    buff("Sceau d’autorité"); setTarget({ hostile = true, hp = 9000, max = 9000 }); upd()
    local greens = {}
    for k, c in pairs(cap.colors or {}) do if c[2] > 0.8 and c[1] < 0.5 and c[3] < 0.6 then greens[#greens + 1] = k end end
    return #greens == 1 and greens[1] == nk(), table.concat(greens, ",")
end)
scenario("COL5", "Rien d'allumé sans conseil",
    "Vindicte, Solo, pas de cible", "Hors combat, sceau actif", "Aucune couleur verte ni bleue", function()
    fresh({ page = 2 })
    local cap = captureBars()
    buff("Sceau d’autorité"); upd()
    local lit = {}
    for k, c in pairs(cap.colors or {}) do if not (c[1] > 0.8 and c[2] < 0.4) then lit[#lit + 1] = k end end
    return #lit == 0, table.concat(lit, ",")
end)

scenario("COL6", "Combat, recharges cachées : vert pour un sort suivi (durée vue en jeu)",
    "Vindicte, Solo, Autorité, combat, recharges cachées, recharge du Jugement apprise (8 s)", "Jugement lancé (confirmé), 9 s plus tard",
    "Jugement conseillé en vert (lancement confirmé + durée apprise en jeu), pas « recharge estimée »", function()
    fresh({ page = 2 })
    sns.Tracker.LearnCooldown("judgement", 8)
    buff("Sceau d’autorité"); setTarget({ hostile = true, hp = 9000, max = 9000 }); upd()
    secretOn(); _G.GetSpellCooldown = function() return SECRET, SECRET, 1 end
    sns.Tracker.since = M.time - 100
    M.combat, M.inFight = true, true
    cast(20271); M.time = M.time + 9; upd()
    local ok = nk() == "judgement" and nc() == "verified"
    M.combat, M.inFight = false, false
    return ok, tostring(nk()) .. " " .. tostring(nc()) .. " " .. table.concat((sns.Bar.last.now or {}).unknowns or {}, ",")
end)
scenario("COL7", "Combat, utilisabilité cachée, mana connu : vert",
    "Vindicte, Solo, Autorité, mana 100 %", "IsUsableSpell secret", "Jugement en vert ; Marteau de courroux resterait à vérifier", function()
    fresh({ page = 2 })
    buff("Sceau d’autorité"); setTarget({ hostile = true, hp = 9000, max = 9000 })
    secretOn(); _G.IsUsableSpell = function() return SECRET, SECRET end
    upd()
    return nk() == "judgement" and nc() == "verified", tostring(nk()) .. " " .. tostring(nc())
end)

section("Enregistrement en jeu du 14 décembre (0.5.2)")
scenario("R1", "Passage en Piété en combat : attente du coup, pas de retour immédiat",
    "Vindicte, Autorité, talent, combat, auras illisibles, dernier relevé hors combat : 0 écho", "Piété lancée",
    "« Attends ton prochain coup réussi » d'abord ; puis vérification visuelle (Autorité en orange)", function()
    fresh({ page = 1 })
    _G.IsPlayerSpell = function(id) return id == 1310735 end
    buff("Sceau d’autorité"); setTarget({ hostile = true, hp = 9000, max = 9000 }); upd()
    M.combat, M.inFight = true, true; refuse("HELPFUL")
    cast(20375); cast(21084); upd()
    local s1, k1 = sns.Bar.last.st.echoState, nk()
    M.time = M.time + 5; upd()
    local s2, k2, c2 = sns.Bar.last.st.echoState, nk(), nc()
    M.combat, M.inFight = false, false
    return s1 == "releasing" and k1 ~= "command" and s2 == "consumeUnknown" and k2 == "command" and c2 == "conditional",
        tostring(s1) .. " " .. tostring(k1) .. " → " .. tostring(s2) .. " " .. tostring(k2)
end)
scenario("R2", "Sceau relancé : pas de « recharge inconnue » (les sceaux n'ont pas de recharge)",
    "Vindicte, recharges cachées", "Autorité lancée", "Recharge de l'Autorité prête, pas inconnue", function()
    fresh({ page = 2 }); secretOn(); _G.GetSpellCooldown = function() return SECRET, SECRET, 1 end
    cast(20375)
    local c = sns.Spells.CdState("command")
    return c.state == "ready", c.state .. " " .. c.source
end)
scenario("R3", "Marteau de courroux : vie de la cible cachée mais le jeu dit utilisable",
    "Vindicte, Solo, Autorité, Jugement en recharge, vie de la cible secrète", "IsUsableSpell(Marteau) = vrai en clair",
    "Marteau de courroux en vert (le jeu vérifie lui-même les 20 %)", function()
    fresh({ page = 2 }); secretOn()
    buff("Sceau d’autorité"); setTarget({ hostile = true, hp = 900, max = 9000 })
    local realH = _G.UnitHealth
    _G.UnitHealth = function(n) if n == "target" then return SECRET end return realH(n) end
    cds["Jugement"] = { M.time, 8 }; upd()
    return nk() == "wrath" and nc() == "verified", tostring(nk()) .. " " .. tostring(nc())
end)
scenario("R4", "Enregistreur : texte d'alerte complet",
    "Enregistrement actif, sceau finissant", "Alerte « … se termine »", "Pas de « %s » dans l'export", function()
    fresh({ page = 2 })
    SlashCmdList.SHADSUNDIVINEFLOW("record start")
    buff("Sceau d’autorité", { dur = 30, exp = M.time + 2 }); setTarget({ hostile = true, hp = 9000, max = 9000 })
    M.combat, M.inFight = true, true; upd(); M.combat, M.inFight = false, false
    local exp = sns.Recorder.Export(); sns.Recorder.Stop()
    return exp:find("se termine", 1, true) ~= nil and exp:find("%s", 1, true) == nil, (exp:match("Alerte[^\n]*") or "?")
end)

-- -----------------------------------------------------------------------------
-- 0.6.0 : touches de combat, macros, apprendre / combat keys, macros, learn
-- -----------------------------------------------------------------------------
section("Touches de combat (0.6.0)")
for k in pairs(bindings) do bindings[k] = nil end
M.keepMacros = nil
fresh({ page = 2 })
local KC, MC, LN = sns.Keys, sns.Macros, sns.Learn
bindings["F"] = "ACTIONBUTTON3"
bindings["BUTTON4"] = "STARTATTACK"
local done, taken = KC.ApplySuggested()
check("K60-1 Touches conseillées : Tab, Maj+Tab, souris 3 et 5, Ctrl+Tab ajoutées sur des touches libres", bindings["TAB"] == "TARGETNEARESTENEMY"
    and bindings["SHIFT-TAB"] == "TARGETPREVIOUSENEMY" and bindings["BUTTON5"] == "TARGETMOUSEOVER" and bindings["BUTTON3"] == "TARGETLASTTARGET"
    and bindings["CTRL-TAB"] == "NAMEPLATES" and #done == 5)
check("K60-2 Touche déjà prise (F) : jamais remplacée, signalée", bindings["F"] == "ACTIONBUTTON3" and #taken == 1 and taken[1] == "ASSIST")
check("K60-3 Attaque auto déjà réglée : inchangée", bindings["BUTTON4"] == "STARTATTACK")
local okK, repl = KC.SetKey("NEXTENEMY", "E")
check("K60-4 Changer une touche de combat : l'ancienne est libérée, pas de fausse action remplacée", okK and repl == nil and bindings["E"] == "TARGETNEARESTENEMY" and bindings["TAB"] == nil)
M.combat = true
check("K60-5 En combat : rien n'est changé, sans erreur", KC.ApplySuggested() == nil and KC.SetKey("NEXTENEMY", "TAB") == false and KC.ClearKey("NEXTENEMY") == false)
M.combat = false
sns.UI.Show("keys")
check("K60-6 Onglet Raccourcis : vue Ciblage et combat d'abord, 7 lignes", #sns.UI.combatRows == 7 and sns.UI.combatRows[1].change:IsVisible()
    and not sns.UI.keyRows[1].change:IsVisible())
sns.UI.keysTabs.buttons[2]:Click()
check("K60-7 Vue Barre Divine Flow : anciennes lignes toujours là", sns.UI.keyRows[1].change:IsVisible() and not sns.UI.combatRows[1].change:IsVisible())
sns.UI.keysTabs.buttons[1]:Click()
sns.UI.combatRows[5].change:Click()
local catcher = sns.UI.Frame().catcher
catcher:GetScript("OnKeyDown")(catcher, "G")
check("K60-8 Capture au clavier : touche attribuée à « Cible de ton allié »", bindings["G"] == "ASSISTTARGET")
M.missingCommand = "TARGETMOUSEOVER"; bindings["BUTTON5"] = nil
fresh({ page = 2 })
check("K60-9 Action absente du client : jamais attribuée", not sns.Keys.Exists("HOVERTARGET") and sns.Keys.ApplySuggested() ~= nil and bindings["BUTTON5"] == nil)
M.missingCommand = nil

section("Macros (0.6.0)")
fresh({ page = 2 })
MC = sns.Macros
local bad, names = {}, {}
local LONG = { command = "Sceau d’autorité", justice = "Marteau de la justice", bop = "Bénédiction de protection" }
for _, m in ipairs(MC.LIST) do
    local body = MC.Body(m)
    if #body > 255 then bad[#bad + 1] = m.name .. " : " .. #body end
    if #m.name > 16 or names[m.name] then bad[#bad + 1] = "nom " .. m.name end
    names[m.name] = true
    for _, k in ipairs(m.keys) do if not sns.Spells.CATALOG[k] then bad[#bad + 1] = m.id .. " : sort " .. k end end
    for line in body:gmatch("[^\n]+") do
        if not (line == "#showtooltip" or line:find("^/cast ") or line:find("^/startattack") or line:find("^/targetenemy ") or line:find("^/assist ") or line:find("^/cancelaura ")) then
            bad[#bad + 1] = m.id .. " : ligne " .. line
        end
    end
    local _, open = body:gsub("%[", ""); local _, close = body:gsub("%]", "")
    if open ~= close then bad[#bad + 1] = m.id .. " : crochets" end
end
check("M60-1 Toutes les macros : 255 octets au plus, nom court et unique, commandes connues, sorts du catalogue", #bad == 0, table.concat(bad, " ; "))
check("M60-2 Rien n'est créé tant que tu ne tires pas une icône", #M.macros.char == 0 and #M.macros.general == 0)
sns.UI.Show("macros")
local MT = sns.MacrosTab
local function iconOf(id) for i = 1, MT.view.used.icon do local b = MT.view.pool.icon[i]; if b.macro == MC.byId[id] then return b end end end
check("M60-3 Onglet Macros : groupe Vindicte affiché, une icône par macro", MT.filter == "ret" and iconOf("wrathover") ~= nil and iconOf("tauntover") == nil)
local ic = iconOf("wrathover")
ic:GetScript("OnDragStart")(ic)
check("M60-4 Tirer l'icône : macro créée pour le personnage, avec le nom du sort du client, posée sur le curseur", #M.macros.char == 1
    and M.macros.char[1].body == "#showtooltip\n/cast [@mouseover,harm,nodead][harm,nodead] Marteau de courroux" and M.cursor == M.macros.char[1])
ic = iconOf("wrathover"); ic:Click()
check("M60-5 Deuxième fois : la même macro est reprise, pas de doublon", #M.macros.char == 1 and M.cursor == M.macros.char[1])
M.macros.char[1].body = "#showtooltip\n/cast Marteau de courroux"
MT.Layout(); ic = iconOf("wrathover"); ic:Click()
check("M60-6 Macro modifiée par toi : jamais écrasée", M.macros.char[1].body == "#showtooltip\n/cast Marteau de courroux" and MC.State(MC.byId.wrathover) == "edited")
local btn; for i = 1, MT.view.used.button do btn = MT.view.pool.button[i] end
if btn then btn:Click() end
check("M60-7 Bouton « Remettre le texte d'origine » : seulement à ta demande", btn ~= nil and MC.State(MC.byId.wrathover) == "ok")
M.combat = true
local okC, errC = MC.Pickup(MC.byId.strike)
M.combat = false
check("M60-8 En combat : refus expliqué, aucune erreur du jeu", okC == false and errC:find("combat", 1, true) ~= nil and #M.macros.char == 1)
local okU, errU = MC.Pickup(MC.byId.bulwark)
check("M60-9 Sort pas encore appris : refus expliqué, rien de créé", okU == false and errU:find("Rempart", 1, true) ~= nil and #M.macros.char == 1)
for i = 2, 18 do M.macros.char[i] = { name = "X" .. i, icon = 1, body = "" } end
check("M60-10 Liste du personnage pleine : créée dans la liste commune", MC.Pickup(MC.byId.strike) and #M.macros.general == 1)
for i = 2, 120 do M.macros.general[i] = { name = "Y" .. i, icon = 1, body = "" } end
local okF, errF = MC.Pickup(MC.byId.attack)
check("M60-11 Tout est plein : message clair, aucune erreur", okF == false and errF:find("Plus de place", 1, true) ~= nil)
check("M60-12 Aucune erreur interne", sns.Diag.counters.errors == 0, sns.Diag.errors[1] and sns.Diag.errors[1].err)

section("Lancer au survol : rien n'est supposé sur ta cible (0.6.0)")
local function judgeOver(opts)
    M.keepMacros = opts.macro and { general = {}, char = { { name = "DF Reprise", icon = 1, body = "x" } } } or nil
    fresh({ page = 2 })
    M.keepMacros = nil
    buff("Sceau du Croisé"); setTarget({ hostile = true, hp = 9000, max = 9000, classif = "elite", name = opts.target })
    unit.mouseover = opts.over and { exists = true, hostile = true, name = opts.dest, same = opts.same } or nil
    M.FireEvent("PLAYER_TARGET_CHANGED"); upd()
    sns.Tracker.OnCast("crusader", M.time)
    M.FireEvent("UNIT_SPELLCAST_SENT", "player", opts.dest, "g1", 20271)
    M.FireEvent("UNIT_SPELLCAST_SUCCEEDED", "player", "g1", 20271)
    unit.mouseover = nil
    return sns.Tracker.Debuff("jotc", M.time), sns.Tracker.casts.judgement == M.time
end
local d1, c1 = judgeOver({ target = "Ogre", dest = "Ogre" })
check("O60-1 Jugement normal : debuff du Croisé suivi sur ta cible", d1 == true and c1)
local d2, c2 = judgeOver({ target = "Ogre", dest = "Loup", over = true })
check("O60-2 Jugement sur un autre ennemi (nom différent) : recharge suivie, pas de debuff sur ta cible", d2 == false and c2)
local d3 = judgeOver({ target = "Ogre", dest = "Ogre", over = true, macro = true })
check("O60-3 Même nom, autre ennemi survolé et macro au survol créée : pas de debuff supposé", d3 == false)
local d4 = judgeOver({ target = "Ogre", dest = "Ogre", over = true })
check("O60-4 Souris posée ailleurs sans macro au survol : suivi normal", d4 == true)

section("Apprendre (0.6.0)")
fresh({ page = 2 })
LN = sns.Learn
local miss = {}
for key, d in pairs(LN.SPELLS) do
    if not sns.Spells.CATALOG[key] then miss[#miss + 1] = "hors catalogue " .. key end
    if not LN.chapterOf[key] then miss[#miss + 1] = "sans chapitre " .. key end
    for _, f in ipairs({ "what", "when", "hold", "combo", "mistake" }) do if not d[f] then miss[#miss + 1] = key .. "." .. f end end
end
for _, c in ipairs(LN.CHAPTERS) do for _, k in ipairs(c.spells or {}) do if not LN.SPELLS[k] then miss[#miss + 1] = "fiche " .. k end end end
for _, sit in ipairs(sns.Situations.LIST) do for _, k in ipairs(sit.slots) do if not LN.SPELLS[k] then miss[#miss + 1] = "situation " .. sit.id .. " : " .. k end end end
check("L60-1 Fiches complètes pour chaque sort des situations et des chapitres", #miss == 0, table.concat(miss, " ; "))
sns.UI.Show("learn")
local LT = sns.LearnTab
local function learnText() local o = {}; for i = 1, LT.view.used.text do o[#o + 1] = LT.view.pool.text[i].__text end; for i = 1, LT.view.used.head do o[#o + 1] = LT.view.pool.head[i]:GetText() end; return table.concat(o, "\n") end
check("L60-2 Ouverture sur le parcours, étape 1 dépliée, étape 2 repliée", learnText():find("Dix monstres normaux", 1, true) ~= nil and not learnText():find("Règle les touches", 1, true))
LT.view.pool.head[2]:Click()
check("L60-3 Clic sur l'étape 2 : elle s'ouvre", learnText():find("Règle les touches", 1, true) ~= nil)
for _, c in ipairs(LN.CHAPTERS) do LT.chapter = c.id; LT.SetAll(true); LT.SetAll(false); LT.SetAll(true) end
check("L60-4 Tous les chapitres s'ouvrent et se ferment sans erreur", sns.Diag.counters.errors == 0, sns.Diag.errors[1] and sns.Diag.errors[1].err)
sns.UI.Show("situations")
local sicon = sns.UI.guidePool.icon[1]
sicon:Click()
check("L60-5 Clic sur une icône de Situations : fiche du sort ouverte et affichée", sns.UI.Frame().tabs.current == "learn" and LT.open[sicon.key] and learnText():find(sns.Spells.Name(sicon.key), 1, true) ~= nil)
LT.OpenSpell("wrath")
local mb = LT.view.pool.button[1]
for i = 1, LT.view.used.button do if LT.view.pool.button[i].__point[3] and LT.anchors.wrath and -LT.view.pool.button[i].__point[3] > LT.anchors.wrath then mb = LT.view.pool.button[i]; break end end
mb:Click()
check("L60-6 « Voir ses macros » : onglet Macros filtré sur le sort", sns.UI.Frame().tabs.current == "macros" and sns.MacrosTab.spell == "wrath" and #sns.MacrosTab.Shown() == 1)
SlashCmdList.SHADSUNDIVINEFLOW("apprendre")
check("L60-7 /sdf apprendre et /sdf diag", sns.UI.Frame().tabs.current == "learn" and sns.Diag.Report():find("Touches de combat du jeu", 1, true) ~= nil)
check("L60-8 Aucune erreur interne", sns.Diag.counters.errors == 0, sns.Diag.errors[1] and sns.Diag.errors[1].err)

-- -----------------------------------------------------------------------------
-- 0.7.0 : macros allumées, Essential Cooldowns, encadré, prochaines étapes
-- -----------------------------------------------------------------------------
section("Macros allumées sur les barres du jeu (0.7.0)")
local function gameButton(name, slot)
    local b = CreateFrame("Button", name, UIParent)
    b.action = slot
    _G[name] = b
    return b
end
local function overlayColor(o) return o and o:IsShown() and o.__border and string.format("%.2f,%.2f,%.2f", o.__border[1], o.__border[2], o.__border[3]) or "éteint" end
local GREEN_, BLUE_ = "0.30,1.00,0.30", "0.35,0.65,1.00"
M.keepMacros = { general = {}, char = {} }
fresh({ page = 2 })
M.keepMacros = nil
local GB = sns.GameBars
local id = function(k) return sns.Spells.CATALOG[k].id end
for _, m in ipairs({ "judge", "strike" }) do sns.Macros.Ensure(sns.Macros.byId[m]) end
local b1, b2 = gameButton("ActionButton1", 1), gameButton("ActionButton2", 2)
M.actions = { [1] = { "macro", id("judgement"), "spell", "DF Jugement" }, [2] = { "macro", id("strike"), "spell", "DF Frappe" } }
GB.Scan()
check("G70-1 Macro qui renvoie le numéro du sort (vrai client Forever) : bouton reconnu", GB.map.strike and GB.map.strike[1] == b2)
check("G70-2 Macro à deux sorts : reconnue pour Jugement et pour Autorité (avec Maj)", GB.map.judgement and GB.map.judgement[1] == b1
    and GB.map.command and GB.map.command[1] == b1 and GB.mods[b1].command == "shift" and GB.mods[b1].judgement == nil)
GB.Paint({ judgement = { 0.35, 0.65, 1, 1, 3 }, command = { 0.30, 1, 0.30, 1, 4 } })
check("G70-3 Autorité maintenant, Jugement ensuite, même bouton : vert, avec « Maj »", overlayColor(GB.overlays[b1]) == GREEN_ and GB.overlays[b1].mod.__text == "Maj", overlayColor(GB.overlays[b1]))
GB.Paint({ judgement = { 0.30, 1, 0.30, 1, 4 } })
check("G70-4 Jugement maintenant : vert, sans « Maj »", overlayColor(GB.overlays[b1]) == GREEN_ and GB.overlays[b1].mod.__text == "")
setTarget({ hostile = true, hp = 9000, max = 9000 }); buff("Sceau d’autorité", { dur = 30, exp = M.time + 25 }); upd()
check("G70-5 En situation réelle : Jugement conseillé → le bouton de la macro s'allume en vert", nk() == "judgement" and overlayColor(GB.overlays[b1]) == GREEN_, tostring(nk()) .. " " .. overlayColor(GB.overlays[b1]))
M.actions[2] = { "macro", 121, nil, "Ancien" }
M.macros.char[1] = { name = "Ancien", icon = 1, body = "/cast [mod:ctrl] " .. sns.Spells.Name("exorcism") .. "; " .. sns.Spells.Name("wrath") }
GB.Scan()
check("G70-6 Ancien format (numéro de macro) : toujours reconnu", GB.map.wrath and GB.map.wrath[1] == b2 and GB.mods[b2].exorcism == "ctrl")
M.actions[2] = { "macro", id("strike"), "spell", "Ancien" }
GB.Scan()
check("G70-7 Nom en double, texte d'une autre macro : le sort montré par le jeu fait foi", GB.map.strike and GB.map.strike[1] == b2 and GB.map.wrath == nil)
M.actions[2] = { "macro", id("strike"), "spell", nil }
GB.Scan()
check("G70-8 Texte de la macro illisible : le sort montré suffit", GB.map.strike and GB.map.strike[1] == b2)
local pm = GB.ParseMacro("#showtooltip\n/cancelaura [mod:shift] " .. sns.Spells.Name("bubble") .. "\n/cast [nomod:shift] " .. sns.Spells.Name("bubble"))
check("G70-9 /cancelaura ignoré, [nomod] n'est pas « Maj »", #pm == 1 and pm[1].key == "bubble" and pm[1].mod == nil)
_G.ActionButton1, _G.ActionButton2, M.actions = nil, nil, nil

section("Essential Cooldowns (0.7.0)")
fresh({ page = 2 })
local ES = sns.Essential
check("E70-1 Gestionnaire absent du client : rien, sans erreur", not ES.Available() and pcall(ES.Paint, { judgement = { 0, 1, 0, 1, 4 } }) and ES.count == 0)
local icons = {}
for i = 1, 3 do icons[i] = CreateFrame("Frame", nil, UIParent); icons[i].cooldownID = 100 + i end
_G.C_CooldownViewer = { GetCooldownViewerCooldownInfo = function(c)
    if c == 101 then return { spellID = id("judgement") } end
    if c == 102 then return { spellID = 999999, linkedSpellIDs = { id("strike") } } end
    if c == 103 then return { spellID = 999998 } end
end }
_G.EssentialCooldownViewer = { itemFramePool = { EnumerateActive = function() local i = 0; return function() i = i + 1; return icons[i] end end } }
ES.Reset(); ES.Scan()
check("E70-2 Icônes reconnues par leur sort ou un sort lié ; sort inconnu ignoré", ES.count == 2 and ES.map.judgement[1] == icons[1] and ES.map.strike[1] == icons[2])
setTarget({ hostile = true, hp = 9000, max = 9000 }); buff("Sceau d’autorité", { dur = 30, exp = M.time + 25 }); M.time = M.time + 2; upd()
check("E70-3 Jugement maintenant : icône verte ; Frappe ensuite : icône bleue", overlayColor(ES.overlays[icons[1]]) == GREEN_ and overlayColor(ES.overlays[icons[2]]) == BLUE_,
    overlayColor(ES.overlays[icons[1]]) .. " " .. overlayColor(ES.overlays[icons[2]]))
local clean = true
for i = 1, 3 do for k in pairs({ glow = 1, sdf = 1, overlay = 1 }) do if rawget(icons[i], k) ~= nil then clean = false end end end
check("E70-4 Rien n'est écrit dans les icônes du jeu", clean and icons[1].cooldownID == 101)
icons[1].cooldownID, icons[2].cooldownID = 102, 101
M.time = M.time + 2; upd()
check("E70-5 Le jeu réutilise une icône pour un autre sort : la couleur suit", overlayColor(ES.overlays[icons[2]]) == GREEN_)
sns.db.essential = false; upd()
check("E70-6 Case décochée : tout s'éteint", overlayColor(ES.overlays[icons[1]]) == "éteint" and overlayColor(ES.overlays[icons[2]]) == "éteint")
check("E70-7 Aucune erreur interne", sns.Diag.counters.errors == 0, sns.Diag.errors[1] and sns.Diag.errors[1].err)
_G.C_CooldownViewer, _G.EssentialCooldownViewer = nil, nil

section("Encadré configurable et prochaines étapes (0.7.0)")
fresh({ page = 2, sv = { schema = 2, hud = true, windows = { hud = { x = 300, y = -200 } } } })
local H, GT = sns.Hud, sns.GuideTab
check("H70-1 Réglages d'avant gardés, nouveaux réglages ajoutés (modèle Complet)", sns.db.hud == true and sns.db.windows.hud.x == 300 and GT.Preset() == "full")
setTarget({ hostile = true, hp = 9000, max = 9000 }); buff("Sceau d’autorité", { dur = 30, exp = M.time + 28 }); upd()
local hf = H.frame
local function steps() local o = {}; for i, s in ipairs(hf.steps) do if s:IsShown() then o[#o + 1] = s.spellKey end end; return table.concat(o, " ") end
check("H70-2 Jugement maintenant, puis Frappe, puis le Jugement qui revient, avec son temps", nk() == "judgement" and steps():find("^strike") ~= nil
    and steps():find("judgement", 1, true) ~= nil and hf.steps[1].time.__text == "", steps())
local plan = sns.Engine.Plan(sns.Situations.Get(2), sns.Bar.last.st, sns.Bar.last.now, sns.Bar.last.next, 3)
local okOrder = true
for i = 2, #plan do if plan[i].wait < plan[i - 1].wait then okOrder = false end end
check("H70-3 Prévision : dans l'ordre du temps, 15 s au plus, jamais le Marteau de courroux sur une cible en forme", okOrder and #plan >= 1 and plan[#plan].wait <= 15 and not steps():find("wrath", 1, true))
local fullH = hf:GetHeight()
sns.UI.Show("hud")
GT.Apply("icon"); H.Layout(); upd()
check("H70-4 « Icône seule » : ni texte ni petite icône, encadré réduit", hf.icon:IsShown() and not hf.now:IsShown() and not hf.why:IsShown() and not hf.watch:IsShown() and steps() == ""
    and hf:GetWidth() <= 64 and hf:GetHeight() < fullH and GT.Preset() == "icon")
GT.checks.name:SetChecked(true); GT.checks.name:Click()
check("H70-5 Cocher « Nom du sort » : ajouté tout de suite, modèle « Icône + nom »", hf.now:IsShown() and GT.Preset() == "name")
GT.checks.icon:SetChecked(false); GT.checks.icon:Click()
check("H70-6 Sans icône : pas d'icône, le nom reste", not hf.icon:IsShown() and hf.now:IsShown() and hf.now.__text:find("Jugement", 1, true) ~= nil and GT.Preset() == "custom")
sns.db.hudOpts.steps, sns.db.hudOpts.stepMode, sns.db.hudOpts.icon = 3, "ready", true; H.Layout(); upd()
local okReady = steps() ~= "" and not steps():find("judgement", 1, true)
check("H70-7 « Déjà prêts » : seulement des sorts lançables, sans répéter le sort conseillé", okReady, steps())
GT.plus:Click()
check("H70-8 Bouton « + » : 110 %, la position à l'écran ne bouge pas", H.Scale() == 1.1 and math.abs(hf.__point[4] * 1.1 - 300) < 0.01 and sns.db.windows.hud.x == 300, tostring(hf.__point[4]))
for i = 1, 30 do GT.minus:Click() end
check("H70-9 Taille bornée à 50 %, « 100 % » la rétablit", H.Scale() == 0.5 and (GT.full:Click() or true) and H.Scale() == 1)
unit.target = { exists = false }; auras.player.HELPFUL = {}; GT.Apply("full"); sns.db.hudOpts.stepMode = "plan"; H.Layout(); upd()
check("H70-10 Réglages ouverts sans cible : exemple affiché", hf:IsShown() and steps() ~= "")
sns.UI.Frame():Hide(); upd()
check("H70-11 Réglages fermés sans cible : encadré masqué", not hf:IsShown())
-- Recharges cachées et tout en recharge / hidden or running cooldowns
setTarget({ hostile = true, hp = 9000, max = 9000 }); buff("Sceau d’autorité", { dur = 30, exp = M.time + 28 }); M.combat = true
hideCooldowns(); cast(20271); cast(679); upd()
check("H70-12 Recharges cachées, sorts lancés : la suite montre ce qui revient, avec un chiffre", steps() ~= "" and #sns.Diag.errors == 0
    and (function() for _, s in ipairs(hf.steps) do if s:IsShown() and (s.time.__text or "") ~= "" then return true end end end)() == true, steps())
M.combat = false
-- Toutes les situations, tous les modèles / every situation, every preset
for page = 1, 8 do
    fresh({ page = page, book = page > 4 and PROT_BOOK or nil, sv = { schema = 2, hud = true, spec = page > 4 and "prot" or "ret" } })
    setTarget({ hostile = true, hp = 500, max = 9000 }); upd()
    for _, p in ipairs(sns.GuideTab.PRESET_LIST) do for _, md in ipairs({ "plan", "ready" }) do
        sns.GuideTab.Apply(p[1]); sns.db.hudOpts.stepMode = md; sns.Hud.Layout(); upd()
    end end
    if sns.Diag.counters.errors > 0 then break end
end
check("H70-13 Les 8 situations avec chaque modèle : aucune erreur interne", sns.Diag.counters.errors == 0, sns.Diag.errors[1] and sns.Diag.errors[1].err)

-- Rapport / report
do
    local f = io.open(HERE .. "TEST_RESULTS.md", "w")
    if f then
        local np, nf, ns_ = 0, 0, 0
        for _, s in ipairs(SCEN) do if s.status == "PASS" then np = np + 1 elseif s.status == "FAIL" then nf = nf + 1 else ns_ = ns_ + 1 end end
        f:write("# Résultats des scénarios 0.5.0 (généré par tests/run_tests.lua)\n\n")
        f:write("Client simulé (tests/wowmock.lua), Lua 5.1. Ces résultats ne remplacent pas la validation en jeu.\n\n")
        f:write(string.format("PASS %d · FAIL %d · SKIPPED %d\n\n", np, nf, ns_))
        f:write("| ID | Scénario | État initial | Événements | Attendu | Obtenu | Statut |\n|---|---|---|---|---|---|---|\n")
        local function c(x) return (tostring(x):gsub("|", "/"):gsub("\n", " ")) end
        for _, s in ipairs(SCEN) do
            f:write(string.format("| %s | %s | %s | %s | %s | %s | %s |\n", s.id, c(s.name), c(s.init), c(s.events), c(s.expected), c(s.obtained), s.status))
        end
        f:close()
    end
end

for _, r in ipairs(results) do rprint(r) end
rprint(string.rep("-", 70))
rprint(string.format("Résultat : %d réussis, %d échecs", passed, failed))
os.exit(failed == 0 and 0 or 1)
