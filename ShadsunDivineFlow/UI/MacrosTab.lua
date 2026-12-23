-- =============================================================================
-- Shadsun Divine Flow — UI/MacrosTab.lua
-- Auteur : Tarak Ben Abda – décembre 2026
-- FR : Onglet « Macros » : une fiche par macro (icône à tirer sur la barre, ce
--      qu'elle fait, quand l'utiliser, quand l'éviter, son texte).
-- EN : "Macros" tab: one card per macro (drag the icon onto your bar).
-- =============================================================================
local _, ns = ...
local TR = ns.T
local U = ns.U
local W = ns.W
local MC = ns.Macros
local MT = {}
ns.MacrosTab = MT

local STATE = {
    absent = { "Pas encore créée", U.colors.dim },
    ok = { "Créée", U.colors.on },
    edited = { "Créée, modifiée par toi", U.colors.gold },
}

-- Choix de la liste : groupes, toutes, et le sort demandé depuis une fiche
-- Filter options: groups, all, and the spell requested from a spell sheet
function MT.Options()
    local o = {}
    for _, g in ipairs(MC.GROUPS) do o[#o + 1] = { g[1], g[2] } end
    o[#o + 1] = { "all", "Toutes les macros" }
    if MT.spell then o[#o + 1] = { "spell", TR("Avec le sort : %s", ns.Spells.Name(MT.spell)) } end
    return o
end

function MT.Shown()
    if MT.filter == "spell" and MT.spell then return MC.ForSpell(MT.spell) end
    local out = {}
    for _, m in ipairs(MC.LIST) do
        if MT.filter == "all" or m.group == MT.filter then out[#out + 1] = m end
    end
    return out
end

function MT.Take(m)
    local ok, err, created = MC.Pickup(m)
    if ok then
        MT.ctx.setStatus(TR(created and "Macro « %s » créée : pose-la sur ta barre." or "Macro « %s » : pose-la sur ta barre.", m.name), U.colors.on)
    else
        MT.ctx.setStatus(err, U.colors.off)
    end
    MT.Layout()
end

function MT.Layout()
    local V = MT.view
    if not V then return end
    V:Begin()
    for _, m in ipairs(MT.Shown()) do
        local usable = MC.Usable(m)
        local state = MC.State(m)
        local top = V.y
        local ic = V:Icon(MC.Icon(m), 2, 40, usable)
        ic.macro = m
        if usable then ic:SetBackdropBorderColor(W.GOLD[1], W.GOLD[2], W.GOLD[3], 1) end
        ic.onDrag = function() MT.Take(m) end
        ic.onClick = function() MT.Take(m) end
        ic.onEnter = function(self)
            W.ShowTip(self, m.title, usable and "Tire cette icône jusqu'à un bouton de ta barre. Ou clique, puis clique sur le bouton de ta barre. Hors combat seulement."
                or "Tu n'as pas encore ce sort : la macro sera disponible quand tu l'auras.")
        end
        local st = usable and STATE[state] or { "Sort pas encore appris", "ffff8050" }
        V:Text(U.Color("ffffd100", TR(m.title)) .. "   " .. U.Color(st[2], TR(st[1])), 52, "GameFontNormal", 4)
        V:Text(TR(m.what), 52, nil, 6)
        V.y = math.max(V.y, top + 48)
        V:Text(W.Labelled("Quand :", TR(m.when)), 52, nil, 4)
        V:Text(W.Labelled("À éviter :", TR(m.avoid)), 52, nil, 6)
        V:Text(U.Color(U.colors.dim, TR("Texte de la macro « %s » :", m.name) .. "\n" .. MC.Body(m)), 52, "GameFontHighlightSmall", 8)
        if usable and state == "edited" then
            V:Button(TR("Remettre le texte d'origine"), 52, 200, function()
                if MC.Restore(m) then MT.ctx.setStatus(TR("Texte d'origine remis."), U.colors.on)
                else MT.ctx.setStatus(TR("Impossible en combat."), U.colors.off) end
                MT.Layout()
            end)
        end
        V:Space(14)
    end
    V:Finish()
end

-- Ouvre l'onglet sur les macros d'un sort / opens the tab on a spell's macros
function MT.OpenSpell(key)
    MT.spell, MT.filter = key, "spell"
    ns.UI.Show("macros")
    MT.view:ScrollTo(0)
end

function MT.Build(page, ctx)
    MT.ctx = ctx
    MT.filter = MT.filter or (ns.Bar.spec == "prot" and "prot" or "ret")
    local inner = ctx.WIDTH - 32
    local sel = W.Select(page, 300, "Macros : ", MT.Options, function() return MT.filter end, function(v)
        MT.filter = v
        MT.Layout()
        MT.view:ScrollTo(0)
    end, "Choisis le groupe de macros à lire.")
    sel:SetPoint("TOPLEFT", 16, -76)
    local tip = W.Text(page, "GameFontHighlightSmall", "Tire l'icône dorée jusqu'à ta barre d'action (hors combat).", "LEFT", inner - 316)
    tip:SetPoint("TOPLEFT", 328, -81)
    tip:SetWordWrap(false)
    MT.view = W.DocView(page, 16, -106, inner, ctx.HEIGHT - 150)
    local hint = W.Text(page, "GameFontDisableSmall", "« Au survol » : le sort part sur l'ennemi ou l'allié sous ta souris, sans changer ta cible.", "LEFT", inner)
    hint:SetPoint("TOPLEFT", MT.view.holder, "BOTTOMLEFT", 2, -4)
    MT.sel = sel
    ctx.onRefresh(function() sel:Refresh(); if page:IsShown() then MT.Layout() end end)
end

ns.RegisterEvent("UPDATE_MACROS", function()
    if MT.view and MT.view.holder:IsVisible() then MT.Layout() end
end)
