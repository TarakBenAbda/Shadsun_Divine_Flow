-- =============================================================================
-- Shadsun Divine Flow — UI/Commands.lua
-- Auteur : Tarak Ben Abda – décembre 2026
-- FR : Commandes /sdf et /divineflow, avec aide.
-- EN : /sdf and /divineflow commands, with help.
-- =============================================================================
local _, ns = ...
local TR = ns.T
local U = ns.U

local function help()
    U.Print(TR("commandes :"))
    print(TR("  /sdf : afficher / masquer la barre"))
    print(TR("  /sdf config : fenêtre de réglages"))
    print(TR("  /sdf ret | prot | auto : spécialisation des barres"))
    print(TR("  /sdf lock : verrouiller / déverrouiller la barre"))
    print(TR("  /sdf reset : replacer la barre (taille d'origine)"))
    print(TR("  /sdf diag : rapport de diagnostic à copier"))
    print(TR("  /sdf minimap on|off : bouton de la minicarte"))
    print(TR("  /sdf lang auto|fr|en : langue de l'add-on (après rechargement)"))
end

SLASH_SHADSUNDIVINEFLOW1 = "/sdf"
SLASH_SHADSUNDIVINEFLOW2 = "/divineflow"
SlashCmdList.SHADSUNDIVINEFLOW = function(msg)
    msg = (msg or ""):gsub("^%s+", ""):gsub("%s+$", "")
    local cmd, rest = msg:match("^(%S*)%s*(.-)$")
    cmd = (cmd or ""):lower()
    rest = (rest or ""):lower()
    if cmd == "" or cmd == "toggle" then
        ns.Minimap.ToggleBar()
    elseif cmd == "config" or cmd == "options" then
        ns.UI.Show()
    elseif cmd == "ret" or cmd == "prot" or cmd == "auto" then
        ns.db.spec = cmd
        if not ns.Bar.Apply() then U.Print(TR("La barre changera à la fin du combat.")) end
        ns.Fire("SETTINGS_CHANGED")
    elseif cmd == "lock" then
        ns.db.locked = not ns.db.locked
        U.Print(ns.db.locked and TR("barre verrouillée.") or TR("barre déverrouillée : tire-la pour la déplacer."))
        ns.Fire("SETTINGS_CHANGED")
    elseif cmd == "reset" then
        if ns.Bar.ResetPosition() then U.Print(TR("Barre replacée en bas au centre, taille d'origine.")) else U.Print(TR("Impossible en combat.")) end
    elseif cmd == "diag" or cmd == "status" then
        ns.UI.ShowReport()
    elseif cmd == "minimap" then
        if rest == "on" then ns.db.minimap.hide = false elseif rest == "off" then ns.db.minimap.hide = true end
        ns.Minimap.Apply()
        ns.Fire("SETTINGS_CHANGED")
        U.Print(TR("bouton de la minicarte : %s", ns.db.minimap.hide and "off" or "on"))
    elseif cmd == "lang" then
        if rest == "auto" or rest == "fr" or rest == "en" then
            ns.db.lang = rest
            U.Print(TR("langue : %s (tapez /reload pour appliquer)", rest))
        else
            U.Print(TR("langue : %s", ns.db.lang))
        end
    else
        help()
    end
end
