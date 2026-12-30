-- =============================================================================
-- Shadsun Divine Flow — UI/Essential.lua
-- Auteur : Tarak Ben Abda – décembre 2026
-- FR : Mêmes couleurs que tes barres sur le gestionnaire de recharges du jeu
--      (« Essential Cooldowns » et « Utility Cooldowns »). Un cadre à nous est
--      posé par-dessus l'icône ; rien n'est écrit dans les icônes du jeu.
--      Seuls les sorts que tu as mis dans ces barres peuvent s'allumer.
-- EN : Same colours on the game's Cooldown Manager. Our own frame is laid over
--      each icon; nothing is ever written into the game's frames.
-- =============================================================================
local _, ns = ...
local U = ns.U
local ES = {}
ns.Essential = ES

ES.VIEWERS = { "EssentialCooldownViewer", "UtilityCooldownViewer" }
ES.map = {}        -- clé de sort → { icônes } / spell key → { icons }
ES.overlays = {}
ES.count = 0
local EVERY = 1    -- relevé des icônes au plus une fois par seconde / rescan interval
local infoKeys = {}   -- cooldownID → clé du catalogue ou false

function ES.Available() return C_CooldownViewer ~= nil and _G[ES.VIEWERS[1]] ~= nil end

local function keyOfIcon(icon)
    local id = U.Plain(icon.cooldownID)
    if type(id) ~= "number" then return nil end
    if infoKeys[id] ~= nil then return infoKeys[id] or nil end
    local key
    local ok, info = pcall(C_CooldownViewer.GetCooldownViewerCooldownInfo, id)
    if not ok or type(info) ~= "table" then return nil end
    local ids = { U.Plain(info.overrideSpellID), U.Plain(info.spellID) }
    local list = { ids[1] or false, ids[2] or false }
    if type(info.linkedSpellIDs) == "table" then
        for _, v in ipairs(info.linkedSpellIDs) do list[#list + 1] = U.Plain(v) or false end
    end
    for _, sid in ipairs(list) do
        if sid and not key then key = ns.Tracker.KeyOfSpell(sid) end
    end
    infoKeys[id] = key or false
    return key
end

-- Icônes actives d'une barre / active icons of a viewer
local function eachIcon(viewer, fn)
    local pool = viewer.itemFramePool
    if type(pool) == "table" and type(pool.EnumerateActive) == "function" then
        for icon in pool:EnumerateActive() do fn(icon) end
        return
    end
    if type(viewer.GetChildren) == "function" then
        for _, icon in ipairs({ viewer:GetChildren() }) do fn(icon) end
    end
end

function ES.Scan()
    wipe(ES.map)
    ES.count = 0
    if not (C_CooldownViewer and C_CooldownViewer.GetCooldownViewerCooldownInfo) then return end
    for _, name in ipairs(ES.VIEWERS) do
        local viewer = _G[name]
        if type(viewer) == "table" then
            pcall(eachIcon, viewer, function(icon)
                local ok, key = pcall(keyOfIcon, icon)
                if ok and key then
                    ES.map[key] = ES.map[key] or {}
                    table.insert(ES.map[key], icon)
                    ES.count = ES.count + 1
                end
            end)
        end
    end
end

local function overlayFor(icon)
    local o = ES.overlays[icon]
    if o then return o end
    o = CreateFrame("Frame", nil, UIParent, "BackdropTemplate")
    o:SetBackdrop({ edgeFile = "Interface\\Buttons\\WHITE8X8", edgeSize = 3 })
    o:SetPoint("TOPLEFT", icon, "TOPLEFT", -2, 2)
    o:SetPoint("BOTTOMRIGHT", icon, "BOTTOMRIGHT", 2, -2)
    o:SetFrameStrata("HIGH")
    o:EnableMouse(false)
    o:Hide()
    ES.overlays[icon] = o
    return o
end

-- Même format de couleurs que GameBars.Paint / same colour format
function ES.Paint(colors)
    local shown = {}
    if ns.db and ns.db.essential and colors then
        local now = GetTime()
        if not ES.scannedAt or now - ES.scannedAt >= EVERY or now < ES.scannedAt then
            ES.scannedAt = now
            ES.Scan()
        end
        for key, c in pairs(colors) do
            for _, icon in ipairs(ES.map[key] or {}) do
                local okV, vis = pcall(icon.IsVisible, icon)
                if okV and U.Plain(vis) then
                    local o = overlayFor(icon)
                    o:SetBackdropBorderColor(c[1], c[2], c[3], c[4] or 1)
                    o:Show()
                    shown[o] = true
                end
            end
        end
    end
    for _, o in pairs(ES.overlays) do
        if not shown[o] then o:Hide() end
    end
end

-- Sorts appris ou barres modifiées : on relit tout / spells or layout changed
function ES.Reset()
    wipe(infoKeys)
    ES.scannedAt = nil
end
ns.RegisterEvent("SPELLS_CHANGED", ES.Reset)
