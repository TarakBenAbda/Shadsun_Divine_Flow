-- =============================================================================
-- Shadsun Divine Flow — UI/LearnTab.lua
-- Auteur : Tarak Ben Abda – décembre 2026
-- FR : Onglet « Apprendre » : parcours par étapes, comparatif des sceaux,
--      ciblage et une fiche détaillée par sort (contenu : Core/Learn.lua).
-- EN : "Learn" tab: step-by-step path, seal comparison, targeting and one
--      detailed sheet per spell (content: Core/Learn.lua).
-- =============================================================================
local _, ns = ...
local TR = ns.T
local U = ns.U
local W = ns.W
local S = ns.Spells
local LN = ns.Learn
local LT = { chapter = "path", open = {} }
ns.LearnTab = LT

local FIELDS = {
    { "what", "Ce qu'il fait :" },
    { "when", "Quand l'utiliser :" },
    { "hold", "Quand le garder :" },
    { "combo", "Avec quoi :" },
    { "mistake", "Erreur classique :" },
    { "example", "Exemple :" },
}

local function toggle(id)
    return function()
        LT.open[id] = not LT.open[id]
        LT.Layout()
    end
end

local function spellTip(key)
    return function(self)
        GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
        local id = ns.UI.SpellId(key)
        if not (id and pcall(GameTooltip.SetSpellByID, GameTooltip, id)) then GameTooltip:SetText(S.Name(key), 1, 0.82, 0) end
        GameTooltip:Show()
    end
end

local function drawSpell(V, key)
    local d = LN.SPELLS[key]
    local known = S.Known(key)
    local open = LT.open[key]
    LT.anchors[key] = V.y
    local title = S.Name(key) .. (known and "" or ("  " .. U.Color("ffff8050", TR("(pas encore appris)"))))
    V:Head(title, open, toggle(key), S.Icon(key), known)
    -- L'icône du titre montre l'info-bulle du jeu / heading icon: game tooltip
    V.pool.icon[V.used.icon].onEnter = spellTip(key)
    if not open then return end
    for _, f in ipairs(FIELDS) do
        if d[f[1]] then V:Text(W.Labelled(f[2], TR(d[f[1]])), 30, nil, 6) end
    end
    local bound = known and ns.GameBars and ns.GameBars.KeyOf(key)
    if bound then V:Text(W.Labelled("Ta touche :", bound), 30, nil, 6) end
    local n = #ns.Macros.ForSpell(key)
    if n > 0 then
        V:Button(TR("Voir ses macros (%d)", n), 30, 180, function() ns.MacrosTab.OpenSpell(key) end)
    end
    V:Space(8)
end

function LT.Layout()
    local V = LT.view
    if not V then return end
    local ch = LN.byId[LT.chapter] or LN.CHAPTERS[1]
    V:Begin()
    LT.anchors = {}
    V:Text(TR(ch.intro), 0, nil, 12)
    if ch.steps then
        for i, s in ipairs(ch.steps) do
            local id = ch.id .. i
            V:Head(TR("Étape %d", i) .. " · " .. TR(s.title), LT.open[id], toggle(id))
            if LT.open[id] then
                V:Text(W.Labelled("Ce que tu apprends :", TR(s.learn)), 8, nil, 6)
                for j, key in ipairs(s.spells or {}) do
                    local ic = V:Icon(S.Icon(key), 8 + (j - 1) * 34, 28, S.Known(key))
                    ic.onEnter = spellTip(key)
                    ic.onClick = function() LT.OpenSpell(key) end
                end
                if s.spells then V:Space(36) end
                V:Text(W.Labelled("Exercice :", TR(s.drill)), 8, nil, 6)
                V:Text(W.Labelled("Passe à la suite quand :", TR(s.done)), 8, nil, 14)
            end
        end
    elseif ch.table then
        for _, r in ipairs(ch.table) do
            local ic = V:Icon(S.Icon(r.key), 0, 36, S.Known(r.key))
            ic.onEnter = spellTip(r.key)
            ic.onClick = function() LT.OpenSpell(r.key) end
            local top = V.y
            V:Text(U.Color("ffffd100", S.Name(r.key)), 46, "GameFontNormal", 4)
            V:Text(W.Labelled("À chaque coup :", TR(r.hit)), 46, nil, 3)
            V:Text(W.Labelled("Son Jugement :", TR(r.judge)), 46, nil, 3)
            V:Text(W.Labelled("Prends-le :", TR(r.pick)), 46, nil, 3)
            V.y = math.max(V.y, top + 40) + 12
        end
    elseif ch.parts then
        for i, p in ipairs(ch.parts) do
            local id = ch.id .. i
            V:Head(TR(p[1]), LT.open[id], toggle(id))
            if LT.open[id] then
                for j = 2, #p do V:Text(TR(p[j]), 8, nil, 8) end
                V:Space(6)
            end
        end
    else
        for _, key in ipairs(ch.spells) do drawSpell(V, key) end
    end
    V:Finish()
end

-- Ouvre la fiche d'un sort (depuis Situations, le parcours…) / opens a sheet
function LT.OpenSpell(key)
    local ch = LN.chapterOf[key]
    if not ch then return false end
    LT.chapter = ch
    LT.open[key] = true
    ns.UI.Show("learn")
    LT.Layout()
    LT.view:ScrollTo(LT.anchors[key])
    return true
end

function LT.Options()
    local o = {}
    for _, c in ipairs(LN.CHAPTERS) do o[#o + 1] = { c.id, c.title } end
    return o
end

function LT.Build(page, ctx)
    local inner = ctx.WIDTH - 32
    -- Première étape, première partie et premières fiches ouvertes d'avance
    -- First step, first part and first sheets open by default
    for _, c in ipairs(LN.CHAPTERS) do
        if c.steps or c.parts then LT.open[c.id .. 1] = true elseif c.spells then LT.open[c.spells[1]] = true end
    end
    local sel = W.Select(page, 330, "Chapitre : ", LT.Options, function() return LT.chapter end, function(v)
        LT.chapter = v
        LT.Layout()
        LT.view:ScrollTo(0)
    end, "Choisis ce que tu veux apprendre.")
    sel:SetPoint("TOPLEFT", 16, -76)
    local all = W.Button(page, "Tout ouvrir", 110, 22, function() LT.SetAll(true) end)
    local none = W.Button(page, "Tout fermer", 110, 22, function() LT.SetAll(false) end)
    none:SetPoint("TOPRIGHT", page, "TOPRIGHT", -16, -76)
    all:SetPoint("RIGHT", none, "LEFT", -4, 0)
    LT.view = W.DocView(page, 16, -106, inner, ctx.HEIGHT - 150)
    local hint = W.Text(page, "GameFontDisableSmall", "Molette : faire défiler · clic sur un titre : ouvrir ou fermer · survol d'une icône : texte exact du jeu", "LEFT", inner)
    hint:SetPoint("TOPLEFT", LT.view.holder, "BOTTOMLEFT", 2, -4)
    LT.sel, LT.allButton, LT.noneButton = sel, all, none
    ctx.onRefresh(function() sel:Refresh(); if page:IsShown() then LT.Layout() end end)
end

function LT.SetAll(on)
    local ch = LN.byId[LT.chapter]
    for i = 1, #(ch.steps or ch.parts or {}) do LT.open[ch.id .. i] = on end
    for _, key in ipairs(ch.spells or {}) do LT.open[key] = on end
    LT.Layout()
end
