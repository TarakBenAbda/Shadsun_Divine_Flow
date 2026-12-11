-- =============================================================================
-- Shadsun Divine Flow — Core/Util.lua
-- Auteur : Tarak Ben Abda – décembre 2026
-- FR : Utilitaires : couleurs, messages dans la discussion, bornes.
-- EN : Utilities: colours, chat messages, clamping.
-- =============================================================================
local _, ns = ...
local U = {}
ns.U = U

U.colors = {
    title = "ffe6c066",
    on = "ff40ff40",
    off = "ffff6060",
    dim = "ff9a9a9a",
    gold = "ffe6c066",
    white = "ffffffff",
}

function U.Color(hex, text)
    return "|c" .. hex .. tostring(text) .. "|r"
end

function U.Print(msg)
    print("|c" .. U.colors.title .. ns.title .. "|r · " .. tostring(msg))
end

function U.Clamp(v, lo, hi)
    v = tonumber(v) or lo
    if v < lo then return lo end
    if v > hi then return hi end
    return v
end

-- Normalise un nom de sort pour comparer (casse, apostrophe typographique).
-- Normalises a spell name for comparison (case, typographic apostrophe).
function U.Norm(s)
    if type(s) ~= "string" then return nil end
    s = s:gsub("\226\128\153", "'"):gsub("%s+", " ")
    return s:lower()
end

-- Texte court d'une touche pour l'afficher sur un bouton (« Maj-1 » → « M1 »).
-- Short key text shown on a button.
function U.ShortKey(key)
    if not key or key == "" then return "" end
    local s = key
    s = s:gsub("SHIFT%-", "M"):gsub("CTRL%-", "C"):gsub("ALT%-", "A")
    s = s:gsub("MOUSEWHEELUP", "MwH"):gsub("MOUSEWHEELDOWN", "MwB")
    s = s:gsub("BUTTON", "S"):gsub("NUMPAD", "N")
    s = s:gsub("SPACE", "Esp")
    return s
end

-- Valeur utilisable ou nil : le client renvoie parfois des « valeurs secrètes »
-- (vie, auras de la cible…) sur lesquelles aucun calcul ni comparaison n'est permis.
-- Usable value or nil: the client may return "secret values" (health, target
-- auras…) that cannot be compared or used in arithmetic.
function U.Plain(v)
    if v == nil then return nil end
    if issecretvalue then
        local ok, secret = pcall(issecretvalue, v)
        if not ok or secret then return nil end
    end
    return v
end
