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

function K.Binding(id) return "CLICK " .. K.byId[id].button .. ":LeftButton" end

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
    if previous and previous ~= "" and previous ~= binding then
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
