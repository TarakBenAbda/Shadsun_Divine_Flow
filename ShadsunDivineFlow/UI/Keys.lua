-- =============================================================================
-- Shadsun Divine Flow — UI/Keys.lua
-- Auteur : Tarak Ben Abda – décembre 2026
-- FR : Raccourcis de la barre (touches CLICK de Bindings.xml) : libellés dans
--      la liste du jeu, lecture, attribution et retrait depuis la fenêtre
--      (modèle Shadsun Photo Mode). Impossible en combat (règle du jeu).
-- EN : Bar keybindings (CLICK bindings): labels, read, set, clear.
-- =============================================================================
local _, ns = ...
local TR = ns.T
local K = {}
ns.Keys = K

-- { identifiant, bouton, libellé (français, traduit à l'affichage) }
K.LIST = {}
for i = 1, 8 do K.LIST[#K.LIST + 1] = { id = "SLOT" .. i, button = "ShadsunDivineFlowSlot" .. i, label = "Bouton " .. i, group = "main", n = i } end
for i = 1, 8 do K.LIST[#K.LIST + 1] = { id = "UTIL" .. i, button = "ShadsunDivineFlowUtil" .. i, label = "Utilitaire " .. i, group = "util", n = i } end
K.LIST[#K.LIST + 1] = { id = "PREV", button = "ShadsunDivineFlowPrev", label = "Situation précédente", short = "Situation <", group = "main" }
K.LIST[#K.LIST + 1] = { id = "NEXT", button = "ShadsunDivineFlowNext", label = "Situation suivante", short = "Situation >", group = "util" }
K.LIST[#K.LIST + 1] = { id = "TOGGLE", button = "ShadsunDivineFlowToggle", label = "Afficher / masquer la barre", short = "Afficher / masquer", group = "main" }
K.byId = {}
for _, k in ipairs(K.LIST) do K.byId[k.id] = k end

-- Touches de combat du JEU (ciblage…), réglables depuis la fenêtre (0.6.0).
-- command = action du jeu ; suggest = touche proposée si elle est libre.
-- GAME combat keys (targeting…), set from the window. suggest = proposed key.
K.COMBAT = {
    { id = "NEXTENEMY", command = "TARGETNEARESTENEMY", suggest = "TAB", label = "Ennemi suivant",
        desc = "Passe d'un ennemi à l'autre, devant toi. La touche la plus utile en combat." },
    { id = "PREVENEMY", command = "TARGETPREVIOUSENEMY", suggest = "SHIFT-TAB", label = "Ennemi précédent",
        desc = "Revient en arrière si tu as passé l'ennemi que tu voulais." },
    { id = "HOVERTARGET", command = "TARGETMOUSEOVER", suggest = "BUTTON5", label = "Cibler sous la souris",
        desc = "Prend l'ennemi sous ta souris, même sur sa barre de vie : pratique pour choisir le plus faible." },
    { id = "LASTTARGET", command = "TARGETLASTTARGET", suggest = "BUTTON3", label = "Cible d'avant",
        desc = "Reprend la cible que tu avais juste avant, par exemple après un soin." },
    { id = "ASSIST", command = "ASSISTTARGET", suggest = "F", label = "Cible de ton allié",
        desc = "Prend l'ennemi que ton allié ciblé (le tank) est en train de frapper." },
    { id = "PLATES", command = "NAMEPLATES", suggest = "CTRL-TAB", label = "Barres de vie des ennemis",
        desc = "Affiche ou masque la barre de vie au-dessus des ennemis : c'est là que tu vois qui est presque mort." },
    { id = "ATTACK", command = "STARTATTACK", suggest = "BUTTON4", label = "Lancer l'attaque auto",
        desc = "Commence à frapper ta cible sans jamais arrêter l'attaque par erreur." },
}
for _, k in ipairs(K.COMBAT) do K.byId[k.id] = k end

function K.Binding(id)
    local k = K.byId[id]
    return k.command or ("CLICK " .. k.button .. ":LeftButton")
end

-- L'action existe-t-elle sur ce client ? (true si la liste est illisible)
-- Does the action exist on this client? (true when the list is unreadable)
local commands
function K.Exists(id)
    local cmd = K.byId[id].command
    if not cmd or not (GetNumBindings and GetBinding) then return true end
    if not commands then
        local ok, n = pcall(GetNumBindings)
        n = ok and tonumber(n) or 0
        if n == 0 then return true end
        commands = {}
        for i = 1, n do
            local okB, c = pcall(GetBinding, i)
            if okB and type(c) == "string" then commands[c] = true end
        end
    end
    return commands[cmd] == true
end

-- Action qui occupe une touche, ou nil / action using a key, or nil
function K.UsedBy(combo)
    local a = GetBindingAction(combo)
    if type(a) ~= "string" or a == "" or a == "NONE" then return nil end
    return a, (GetBindingName and GetBindingName(a)) or a
end

-- Touches conseillées : seulement pour les actions sans touche, et seulement
-- si la touche proposée est libre. Rien n'est remplacé.
-- Suggested keys: only for actions without a key, only when the key is free.
function K.ApplySuggested()
    if InCombatLockdown() then return nil end
    local done, taken = {}, {}
    for _, k in ipairs(K.COMBAT) do
        if K.Exists(k.id) and #K.Keys(k.id) == 0 then
            if K.UsedBy(k.suggest) then taken[#taken + 1] = k.id
            elseif K.SetKey(k.id, k.suggest) then done[#done + 1] = k.id
            else taken[#taken + 1] = k.id end
        end
    end
    return done, taken
end

-- Libellé d'un raccourci : « Bouton 3 » (le sort varie selon la situation).
function K.Label(id)
    local k = K.byId[id]
    if k.label:find("^Bouton ") then return TR("Bouton %d", k.n) end
    if k.label:find("^Utilitaire ") then return TR("Utilitaire %d", k.n) end
    return TR(k.label)
end

-- Libellé court pour la fenêtre / short label for the window
function K.Short(id)
    local k = K.byId[id]
    if k.short then return TR(k.short) end
    return K.Label(id)
end

function K.Keys(id) return { GetBindingKey(K.Binding(id)) } end

function K.KeyText(id)
    local keys = K.Keys(id)
    if #keys == 0 then return TR("aucune") end
    local out = {}
    for i, key in ipairs(keys) do out[i] = (GetBindingText and GetBindingText(key, "KEY_")) or key end
    return table.concat(out, ", ")
end

-- Attribue une touche (remplace les précédentes). Renvoie ok, action remplacée, erreur.
function K.SetKey(id, combo)
    if InCombatLockdown() then return false, nil, TR("impossible en combat.") end
    if type(combo) ~= "string" or combo == "" then return false end
    local binding = K.Binding(id)
    local previous = GetBindingAction(combo)
    for _, old in ipairs(K.Keys(id)) do SetBinding(old) end
    local ok = SetBinding(combo, binding)
    if ok == false then return false, nil, TR("le jeu a refusé cette touche.") end
    if SaveBindings and GetCurrentBindingSet then SaveBindings(GetCurrentBindingSet()) end
    ns.Fire("BINDING_CHANGED")
    if previous and previous ~= "" and previous ~= "NONE" and previous ~= binding then
        local label = (GetBindingName and GetBindingName(previous)) or previous
        return true, label
    end
    return true
end

function K.ClearKey(id)
    if InCombatLockdown() then return false end
    for _, old in ipairs(K.Keys(id)) do SetBinding(old) end
    if SaveBindings and GetCurrentBindingSet then SaveBindings(GetCurrentBindingSet()) end
    ns.Fire("BINDING_CHANGED")
    return true
end

-- Libellés de la liste des raccourcis du jeu / game keybinding list labels
BINDING_HEADER_SHADSUNDIVINEFLOW = "Shadsun Divine Flow"
local function setBindingLabels()
    for _, k in ipairs(K.LIST) do
        _G["BINDING_NAME_" .. K.Binding(k.id)] = K.Label(k.id)
    end
end
setBindingLabels()
ns.OnInit(setBindingLabels)
