-- =============================================================================
-- Shadsun Divine Flow — UI/Minimap.lua
-- Auteur : Tarak Ben Abda – décembre 2026
-- FR : Bouton de minicarte (LibDataBroker + LibDBIcon, comme les autres
--      add-ons Shadsun) et entrée du compartiment d'add-ons.
--      Clic gauche : réglages · Clic droit : afficher / masquer la barre.
-- EN : Minimap button + addon compartment.
--      Left click: settings · Right click: show / hide the bar.
-- =============================================================================
local _, ns = ...
local TR = ns.T
local U = ns.U
local MM = {}
ns.Minimap = MM

local function toggleBar()
    if not ns.Bar.frame then U.Print(TR("Barre réservée au paladin.")) return end
    if not ns.Bar.SetShown(not ns.db.show) then U.Print(TR("La barre changera à la fin du combat.")) end
    ns.Fire("SETTINGS_CHANGED")
end
MM.ToggleBar = toggleBar

local function onClick(button)
    if button == "RightButton" then toggleBar() else ns.UI.Toggle() end
end

local function tooltip(tt)
    tt:AddLine(U.Color(U.colors.title, ns.title) .. " " .. U.Color(U.colors.dim, ns.version))
    local s = ns.Situations.Get(ns.Bar.page)
    if s then tt:AddLine(TR("Situation : %s", TR(ns.Situations.SPEC_LABEL[s.spec]) .. " · " .. TR(s.label)), 1, 1, 1) end
    tt:AddLine(TR("Clic gauche : réglages"), 1, 1, 1)
    tt:AddLine(TR("Clic droit : afficher / masquer la barre"), 1, 1, 1)
    tt:AddLine(TR("Glisser : déplacer autour de la minicarte"), 0.7, 0.7, 0.7)
    tt:AddLine(TR(ns.signature), 0.55, 0.55, 0.55)
end

function MM.Apply()
    local icon = LibStub and LibStub("LibDBIcon-1.0", true)
    if not icon or not icon:IsRegistered("ShadsunDivineFlow") then return end
    icon:Refresh("ShadsunDivineFlow", ns.db.minimap)
    if ns.db.minimap.hide then icon:Hide("ShadsunDivineFlow") else icon:Show("ShadsunDivineFlow") end
end

ns.OnLogin(function()
    local ldb = LibStub and LibStub("LibDataBroker-1.1", true)
    local icon = LibStub and LibStub("LibDBIcon-1.0", true)
    if not (ldb and icon) then
        ns.Diag.Log("LibDataBroker/LibDBIcon indisponibles : pas de bouton de minicarte.")
        return
    end
    local obj = ldb:NewDataObject("ShadsunDivineFlow", {
        type = "launcher", text = ns.title, icon = ns.icon,
        OnClick = function(_, button)
            local ok, err = pcall(onClick, button)
            if not ok then ns.Diag.Error("minimap", err) end
        end,
        OnTooltipShow = function(tt) pcall(tooltip, tt) end,
    })
    if obj and not icon:IsRegistered("ShadsunDivineFlow") then
        icon:Register("ShadsunDivineFlow", obj, ns.db.minimap)
    end
    MM.Apply()
end)

-- Compartiment d'add-ons (déclaré dans le .toc) / addon compartment (.toc)
function ShadsunDivineFlow_OnAddonCompartmentClick(_, buttonName)
    local button = type(buttonName) == "table" and buttonName.buttonName or buttonName
    onClick(button)
end
function ShadsunDivineFlow_OnAddonCompartmentEnter(_, frame)
    GameTooltip:SetOwner(frame or UIParent, "ANCHOR_LEFT")
    tooltip(GameTooltip)
    GameTooltip:Show()
end
function ShadsunDivineFlow_OnAddonCompartmentLeave()
    GameTooltip:Hide()
end
