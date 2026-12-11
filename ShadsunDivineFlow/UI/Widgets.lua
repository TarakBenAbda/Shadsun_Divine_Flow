-- =============================================================================
-- Shadsun Divine Flow — UI/Widgets.lua
-- Auteur : Tarak Ben Abda – décembre 2026
-- FR : Composants d'interface repris de Shadsun Gold Lens / Photo Mode (même style),
--      construits avec les gabarits du client moderne : BackdropTemplate,
--      UIPanelButtonTemplate, UICheckButtonTemplate, UIPanelCloseButton.
-- EN : Widgets adapted from Shadsun Gold Lens (same look).
-- =============================================================================
local _, ns = ...
local TR = ns.T
local W = {}
ns.W = W

W.BACKDROP = {
    bgFile = "Interface\\Buttons\\WHITE8X8",
    edgeFile = "Interface\\Tooltips\\UI-Tooltip-Border", edgeSize = 14,
    insets = { left = 3, right = 3, top = 3, bottom = 3 },
}
W.PANEL_BACKDROP = {
    bgFile = "Interface\\Buttons\\WHITE8X8", edgeFile = "Interface\\Buttons\\WHITE8X8", edgeSize = 1,
}
-- Palette commune aux add-ons Shadsun / shared Shadsun palette
W.GOLD = { 0.90, 0.75, 0.40 }
W.BORDER = { 0.30, 0.26, 0.18 }
W.FIELD_BG = { 0.02, 0.025, 0.035, 0.92 }

-- Les textes passés aux widgets sont en français et traduits à l'affichage.
-- Strings passed to widgets are French and translated at display time.
function W.Text(parent, template, text, justify, width)
    local fs = parent:CreateFontString(nil, "ARTWORK", template or "GameFontHighlight")
    fs:SetJustifyH(justify or "LEFT")
    if width then fs:SetWidth(width) end
    if text then fs:SetText(TR(text)) end
    return fs
end

function W.Panel(parent, w, h)
    local f = CreateFrame("Frame", nil, parent, "BackdropTemplate")
    if w and h then f:SetSize(w, h) end
    f:SetBackdrop(W.PANEL_BACKDROP)
    f:SetBackdropColor(0.04, 0.05, 0.07, 0.85)
    f:SetBackdropBorderColor(0.30, 0.26, 0.18, 0.9)
    return f
end

function W.ShowTip(owner, title, text)
    GameTooltip:SetOwner(owner, "ANCHOR_RIGHT")
    GameTooltip:SetText(TR(title), 1, 0.82, 0)
    if text then GameTooltip:AddLine(TR(text), 1, 1, 1, true) end
    GameTooltip:Show()
end

function W.Button(parent, text, w, h, onClick, tip)
    local b = CreateFrame("Button", nil, parent, "UIPanelButtonTemplate")
    b:SetSize(w or 100, h or 22)
    b:SetText(TR(text))
    if onClick then b:SetScript("OnClick", onClick) end
    if tip then
        b:SetScript("OnEnter", function(self) W.ShowTip(self, text, tip) end)
        b:SetScript("OnLeave", function() GameTooltip:Hide() end)
    end
    return b
end

function W.Check(parent, label, get, set, tooltip)
    local c = CreateFrame("CheckButton", nil, parent, "UICheckButtonTemplate")
    c:SetSize(24, 24)
    local fs = W.Text(parent, "GameFontHighlight", label)
    fs:SetPoint("LEFT", c, "RIGHT", 2, 1)
    c.label = fs
    c:SetScript("OnClick", function(self)
        set(self:GetChecked() and true or false)
        ns.Fire("SETTINGS_CHANGED")
    end)
    if tooltip then
        c:SetScript("OnEnter", function(self) W.ShowTip(self, label, tooltip) end)
        c:SetScript("OnLeave", function() GameTooltip:Hide() end)
    end
    function c:Refresh() self:SetChecked(get() and true or false) end
    c:Refresh()
    return c
end

-- Titre de section avec filet doré / section title with a gold rule
function W.Section(parent, text, width)
    local fs = W.Text(parent, "GameFontNormal", text)
    local line = parent:CreateTexture(nil, "ARTWORK")
    line:SetHeight(1)
    line:SetPoint("LEFT", fs, "RIGHT", 8, 0)
    line:SetWidth(math.max(10, (width or 300) - (fs:GetStringWidth() or 80) - 8))
    line:SetColorTexture(W.GOLD[1], W.GOLD[2], W.GOLD[3], 0.35)
    fs.line = line
    return fs
end

-- Fenêtre déplaçable avec mémorisation de position / movable window
-- Médaillon de la fenêtre principale (taille, décalage) / main-window medallion
W.MEDALLION_SIZE, W.MEDALLION_X, W.MEDALLION_Y = 92, -28, 50

function W.Window(globalName, w, h, titleText, posKey)
    local f = CreateFrame("Frame", globalName, UIParent, "BackdropTemplate")
    f:SetSize(w, h)
    f:SetFrameStrata("HIGH")
    f:SetToplevel(true)
    f:SetClampedToScreen(true)
    f:SetMovable(true)
    f:EnableMouse(true)
    f:RegisterForDrag("LeftButton")
    f:SetBackdrop(W.BACKDROP)
    f:SetBackdropColor(0.06, 0.07, 0.10, 0.97)
    f:SetBackdropBorderColor(0.72, 0.58, 0.32, 1)
    f:SetScript("OnDragStart", function(self) self:StartMoving() end)
    f:SetScript("OnDragStop", function(self)
        self:StopMovingOrSizing()
        local point, _, relPoint, x, y = self:GetPoint(1)
        ns.db.windows[posKey] = { point = point, relPoint = relPoint, x = x, y = y }
    end)
    function f:RestorePosition()
        self:ClearAllPoints()
        local p = ns.db.windows[posKey]
        if p and p.point then
            self:SetPoint(p.point, UIParent, p.relPoint or p.point, p.x or 0, p.y or 0)
        else
            self:SetPoint("CENTER")
        end
    end
    f:RestorePosition()
    -- Fenêtre principale : grand médaillon posé sur le coin supérieur gauche,
    -- qui déborde du cadre (comme Gold Lens) ; autres fenêtres : icône.
    -- Main window: large medallion overlapping the top-left corner (as in
    -- Gold Lens); other windows: small icon.
    local logo = f:CreateTexture(nil, "OVERLAY", nil, 7)
    local titleX = 40
    if posKey == "main" then
        local sz, mx, my = W.MEDALLION_SIZE, W.MEDALLION_X, W.MEDALLION_Y
        logo:SetSize(sz, sz)
        logo:SetPoint("TOPLEFT", mx, my)
        logo:SetTexture(ns.medallion)
        if f.SetClampRectInsets then f:SetClampRectInsets(mx, 0, my, 0) end
        titleX = mx + sz + 8
    else
        logo:SetSize(24, 24)
        logo:SetPoint("TOPLEFT", 10, -6)
        logo:SetTexture(ns.icon)
    end
    f.logo = logo
    local title = W.Text(f, "GameFontNormalLarge", titleText)
    title:SetPoint("TOPLEFT", titleX, -11)
    f.title = title
    local rule = f:CreateTexture(nil, "ARTWORK")
    rule:SetHeight(1)
    rule:SetPoint("TOPLEFT", 10, -34)
    rule:SetPoint("TOPRIGHT", -10, -34)
    rule:SetColorTexture(W.GOLD[1], W.GOLD[2], W.GOLD[3], 0.30)
    local close = CreateFrame("Button", nil, f, "UIPanelCloseButton")
    close:SetPoint("TOPRIGHT", -4, -4)
    if globalName then tinsert(UISpecialFrames, globalName) end
    f:Hide()
    return f
end

-- Zone de texte multiligne copiable / copyable multi-line text box
function W.CopyBox(parent, w, h)
    local holder = W.Panel(parent, w, h)
    local scroll = CreateFrame("ScrollFrame", nil, holder)
    scroll:SetPoint("TOPLEFT", 6, -6)
    scroll:SetPoint("BOTTOMRIGHT", -6, 6)
    local edit = CreateFrame("EditBox", nil, scroll)
    edit:SetMultiLine(true)
    edit:SetAutoFocus(false)
    edit:SetFontObject("GameFontHighlightSmall")
    edit:SetWidth(w - 16)
    edit:SetHeight(h - 12)
    edit:SetScript("OnEscapePressed", function(self) self:ClearFocus() end)
    scroll:SetScrollChild(edit)
    scroll:EnableMouseWheel(true)
    scroll:SetScript("OnMouseWheel", function(self, delta)
        local cur, maxV = self:GetVerticalScroll(), self:GetVerticalScrollRange()
        self:SetVerticalScroll(math.min(math.max(cur - delta * 40, 0), maxV))
    end)
    holder.edit, holder.scroll = edit, scroll
    edit:SetMaxLetters(0)
    function holder:SetText(t)
        -- « | » est un caractère de contrôle du jeu : doublé pour s'afficher tel quel.
        -- "|" is a game escape character: doubled to display literally.
        t = tostring(t or ""):gsub("|", "||")
        edit:SetText(t)
        edit:SetCursorPosition(0)
        scroll:SetVerticalScroll(0)
    end
    function holder:SelectAll()
        edit:SetFocus()
        edit:HighlightText()
    end
    return holder
end

-- Bouton plat à fond sombre (modèle Gold Lens) / flat dark button (Gold Lens)
local function flatButton(parent, w, h, font)
    local b = CreateFrame("Button", nil, parent, "BackdropTemplate")
    b:SetSize(w, h)
    b:SetBackdrop(W.PANEL_BACKDROP)
    b:SetBackdropColor(W.FIELD_BG[1], W.FIELD_BG[2], W.FIELD_BG[3], W.FIELD_BG[4])
    b:SetBackdropBorderColor(W.BORDER[1], W.BORDER[2], W.BORDER[3], 1)
    local fs = b:CreateFontString(nil, "ARTWORK", font or "GameFontNormalSmall")
    fs:SetPoint("LEFT", 8, 0)
    fs:SetPoint("RIGHT", -8, 0)
    fs:SetJustifyH("LEFT")
    fs:SetWordWrap(false)
    b:SetFontString(fs)
    b.label = fs
    local hl = b:CreateTexture(nil, "HIGHLIGHT")
    hl:SetPoint("TOPLEFT", 1, -1)
    hl:SetPoint("BOTTOMRIGHT", -1, 1)
    hl:SetColorTexture(W.GOLD[1], W.GOLD[2], W.GOLD[3], 0.10)
    return b
end
W.FlatButton = flatButton

-- Onglets plats avec repère doré (modèle Gold Lens W.Segmented)
-- Flat tabs with a gold marker. options = { {value, label, tip}, ... }
function W.Segmented(parent, options, get, set, w, h, font)
    local holder = CreateFrame("Frame", nil, parent)
    h = h or 22
    holder.buttons = {}
    local x = 0
    for i, o in ipairs(options) do
        local bw = (type(w) == "table" and w[i]) or w or 110
        local b = flatButton(holder, bw, h, font or "GameFontNormalSmall")
        b.label:SetJustifyH("CENTER")
        b:SetPoint("TOPLEFT", x, 0)
        x = x + bw - 1
        b:SetText(TR(o[2]))
        b.value = o[1]
        b.bar = b:CreateTexture(nil, "OVERLAY")
        b.bar:SetHeight(2)
        b.bar:SetPoint("BOTTOMLEFT", 1, 1)
        b.bar:SetPoint("BOTTOMRIGHT", -1, 1)
        b.bar:SetColorTexture(W.GOLD[1], W.GOLD[2], W.GOLD[3], 1)
        b:SetScript("OnClick", function()
            set(o[1])
            holder:Refresh()
        end)
        if o[3] then
            b:SetScript("OnEnter", function(self) W.ShowTip(self, o[2], o[3]) end)
            b:SetScript("OnLeave", function() GameTooltip:Hide() end)
        end
        holder.buttons[i] = b
    end
    holder:SetSize(x + 1, h)
    function holder:Refresh()
        local cur = get()
        for _, b in ipairs(self.buttons) do
            local on = (b.value == cur)
            b.bar:SetShown(on)
            if on then
                b:SetBackdropColor(W.GOLD[1] * 0.28, W.GOLD[2] * 0.28, W.GOLD[3] * 0.28, 0.95)
                b:SetBackdropBorderColor(W.GOLD[1], W.GOLD[2], W.GOLD[3], 1)
                b.label:SetTextColor(1, 1, 1)
                b:LockHighlight()
            else
                b:SetBackdropColor(W.FIELD_BG[1], W.FIELD_BG[2], W.FIELD_BG[3], W.FIELD_BG[4])
                b:SetBackdropBorderColor(W.BORDER[1], W.BORDER[2], W.BORDER[3], 1)
                b.label:SetTextColor(W.GOLD[1], W.GOLD[2], W.GOLD[3])
                b:UnlockHighlight()
            end
        end
    end
    holder:Refresh()
    return holder
end

-- Onglets de fenêtre : barre Segmented sur toute la largeur + filet doré.
-- Window tabs: full-width Segmented bar + gold rule.
function W.Tabs(parent, options, onSelect, width)
    local tabs = { current = options[1][1] }
    local n = #options
    local tabW = math.floor((width - 32) / n) + 1
    local bar = W.Segmented(parent, options, function() return tabs.current end,
        function(v) tabs:Select(v) end, tabW, 26, "GameFontNormal")
    bar:SetPoint("TOPLEFT", 16, -40)
    local rule = parent:CreateTexture(nil, "ARTWORK")
    rule:SetHeight(1)
    rule:SetPoint("TOPLEFT", bar, "BOTTOMLEFT", 0, 0)
    rule:SetPoint("RIGHT", parent, "RIGHT", -16, 0)
    rule:SetColorTexture(W.GOLD[1], W.GOLD[2], W.GOLD[3], 0.5)
    tabs.bar, tabs.buttons = bar, bar.buttons
    function tabs:Select(key)
        self.current = key
        bar:Refresh()
        onSelect(key)
    end
    return tabs
end

-- Petit bouton icône à bordure (dorée au repos, verte quand actif)
-- Small bordered icon button (gold at rest, green when active)
function W.IconButton(parent, texture, title, tip, onClick, size)
    size = size or 24
    local b = CreateFrame("Button", nil, parent, "BackdropTemplate")
    b:SetSize(size, size)
    b:SetBackdrop(W.PANEL_BACKDROP)
    b:SetBackdropColor(0, 0, 0, 0.6)
    b:SetBackdropBorderColor(W.GOLD[1], W.GOLD[2], W.GOLD[3], 1)
    local icon = b:CreateTexture(nil, "ARTWORK")
    icon:SetPoint("TOPLEFT", 2, -2)
    icon:SetPoint("BOTTOMRIGHT", -2, 2)
    icon:SetTexture(texture)
    icon:SetTexCoord(0.08, 0.92, 0.08, 0.92)
    b.icon = icon
    local hl = b:CreateTexture(nil, "HIGHLIGHT")
    hl:SetAllPoints(icon)
    hl:SetColorTexture(1, 1, 1, 0.15)
    b:SetScript("OnClick", onClick)
    b:SetScript("OnEnter", function(self) W.ShowTip(self, title, tip) end)
    b:SetScript("OnLeave", function() GameTooltip:Hide() end)
    function b:SetActive(on)
        self.active = on and true or false
        if on then self:SetBackdropBorderColor(0.25, 1, 0.25, 1)
        else self:SetBackdropBorderColor(W.GOLD[1], W.GOLD[2], W.GOLD[3], 1) end
    end
    return b
end

-- Taille de la fenêtre : « - » / « + » (pas de 10 %), « 100 % », mémorisée
-- dans ns.db.scale[key] (modèle Gold Lens). / Window scale buttons.
W.MIN_SCALE, W.MAX_SCALE = 0.7, 1.5
function W.ScaleButtons(f, key)
    ns.db.scale = type(ns.db.scale) == "table" and ns.db.scale or {}
    local function apply()
        local s = tonumber(ns.db.scale[key]) or 1
        s = math.min(W.MAX_SCALE, math.max(W.MIN_SCALE, s))
        ns.db.scale[key] = s
        f:SetScale(s)
    end
    local function step(d)
        ns.db.scale[key] = math.floor(((ns.db.scale[key] or 1) + d) * 10 + 0.5) / 10
        apply()
    end
    local reset = W.Button(f, "100 %", 52, 20, function() ns.db.scale[key] = 1; apply() end)
    reset:SetPoint("TOPRIGHT", -36, -10)
    local plus = W.Button(f, "+", 24, 20, function() step(0.1) end)
    plus:SetPoint("RIGHT", reset, "LEFT", -4, 0)
    local minus = W.Button(f, "-", 24, 20, function() step(-0.1) end)
    minus:SetPoint("RIGHT", plus, "LEFT", -4, 0)
    local lbl = W.Text(f, "GameFontDisableSmall", "Taille")
    lbl:SetPoint("RIGHT", minus, "LEFT", -6, 0)
    f.scaleButtons = { minus = minus, plus = plus, reset = reset, label = lbl }
    f.ApplyScale = apply
    apply()
end

-- -----------------------------------------------------------------------------
-- Menus déroulants (modèle Gold Lens) / popup menus (Gold Lens template)
-- items = { { text, value, checked, disabled }, … }
-- -----------------------------------------------------------------------------
W.ARROW = "Interface\\ChatFrame\\ChatFrameExpandArrow"
local ROT = { right = 0, up = math.pi / 2, left = math.pi, down = -math.pi / 2 }
function W.SetArrow(tex, dir)
    tex:SetTexture(W.ARROW)
    if tex.SetRotation then tex:SetRotation(ROT[dir] or 0) end
end

local Menu = { ROW_H = 18, MAX_ROWS = 30 }
W.Menu = Menu

local function menuFrame()
    if Menu.frame then return Menu.frame end
    local f = CreateFrame("Frame", "ShadsunDivineFlowMenu", UIParent, "BackdropTemplate")
    f:SetFrameStrata("FULLSCREEN_DIALOG")
    f:SetClampedToScreen(true)
    f:EnableMouse(true)
    f:SetBackdrop(W.BACKDROP)
    f:SetBackdropColor(0.05, 0.06, 0.08, 0.98)
    f:SetBackdropBorderColor(W.GOLD[1], W.GOLD[2], W.GOLD[3], 1)
    f.buttons = {}
    f:Hide()
    tinsert(UISpecialFrames, "ShadsunDivineFlowMenu")
    Menu.frame = f
    return f
end

local function menuRow(f, i)
    local b = f.buttons[i]
    if b then return b end
    b = CreateFrame("Button", nil, f)
    b:SetHeight(Menu.ROW_H)
    b:SetPoint("TOPLEFT", 6, -6 - (i - 1) * Menu.ROW_H)
    b:SetPoint("RIGHT", f, "RIGHT", -6, 0)
    local hl = b:CreateTexture(nil, "HIGHLIGHT")
    hl:SetAllPoints()
    hl:SetColorTexture(W.GOLD[1], W.GOLD[2], W.GOLD[3], 0.18)
    b.check = b:CreateTexture(nil, "ARTWORK")
    b.check:SetSize(14, 14)
    b.check:SetPoint("LEFT", 0, 0)
    b.check:SetTexture("Interface\\Buttons\\UI-CheckBox-Check")
    local fs = b:CreateFontString(nil, "ARTWORK", "GameFontHighlightSmall")
    fs:SetPoint("LEFT", 18, 0)
    fs:SetPoint("RIGHT", -6, 0)
    fs:SetJustifyH("LEFT")
    fs:SetWordWrap(false)
    b:SetFontString(fs)
    b:SetScript("OnClick", function(self)
        local it = self.item
        if not it or it.disabled then return end
        local cb = f.onSelect
        Menu.CloseAll()
        if cb then cb(it.value, it) end
    end)
    f.buttons[i] = b
    return b
end

function Menu.Open(anchor, items, onSelect)
    local f = menuFrame()
    f.onSelect, f.anchor = onSelect, anchor
    local n = math.min(#items, Menu.MAX_ROWS)
    local width = math.max(140, anchor:GetWidth() or 0)
    for i = 1, n do
        local it = items[i]
        local b = menuRow(f, i)
        b.item = it
        b:SetText(it.text or "?")
        b.check:SetShown(it.checked and true or false)
        b:Show()
        local fsw = b:GetFontString():GetStringWidth() or 0
        width = math.max(width, fsw + 34)
    end
    for i = n + 1, #f.buttons do f.buttons[i]:Hide(); f.buttons[i].item = nil end
    f:SetSize(math.min(width, 360), n * Menu.ROW_H + 12)
    f:ClearAllPoints()
    f:SetPoint("TOPLEFT", anchor, "BOTTOMLEFT", 0, -2)
    f:Show()
    return f
end

function Menu.CloseAll() if Menu.frame then Menu.frame:Hide() end end
function Menu.IsOpenFor(anchor) return Menu.frame and Menu.frame:IsShown() and Menu.frame.anchor == anchor end
function Menu.Find(text)
    local f = Menu.frame
    if not f or not f:IsShown() then return nil end
    for _, b in ipairs(f.buttons) do
        if b:IsShown() and b.item and b.item.text == text then return b end
    end
end

-- Clic en dehors : fermeture / click outside closes the menu
ns.RegisterEvent("GLOBAL_MOUSE_DOWN", function()
    local f = Menu.frame
    if not f or not f:IsShown() then return end
    if f:IsMouseOver() or (f.anchor and f.anchor:IsMouseOver()) then return end
    Menu.CloseAll()
end)

-- Liste déroulante à choix fixes : « Préfixe : valeur ▼ »
-- options() = { { value, "libellé" }, … } (textes français, traduits à l'affichage)
-- Fixed-choice dropdown. Choices are always picked from a list, never cycled.
function W.Select(parent, w, prefix, options, get, set, tipText, tipTitle)
    local b = flatButton(parent, w, 22, "GameFontNormalSmall")
    b.label:SetPoint("RIGHT", -22, 0)
    local arrow = b:CreateTexture(nil, "ARTWORK")
    arrow:SetSize(12, 12)
    arrow:SetPoint("RIGHT", -6, 0)
    W.SetArrow(arrow, "down")
    arrow:SetVertexColor(W.GOLD[1], W.GOLD[2], W.GOLD[3])
    local function opts() return type(options) == "function" and options() or options end
    local function labelOf(v)
        for _, o in ipairs(opts()) do if o[1] == v then return TR(o[2]) end end
        if v == nil then return "-" end
        return tostring(v)
    end
    function b:Refresh()
        self:SetText(TR(prefix) .. "|cffffffff" .. labelOf(get()) .. "|r")
    end
    b:SetScript("OnClick", function(self)
        if Menu.IsOpenFor(self) then Menu.CloseAll() return end
        local cur, items = get(), {}
        for _, o in ipairs(opts()) do
            items[#items + 1] = { text = TR(o[2]), value = o[1], checked = (o[1] == cur) }
        end
        Menu.Open(self, items, function(v) set(v); self:Refresh(); ns.Fire("SETTINGS_CHANGED") end)
    end)
    b:SetScript("OnEnter", function(self)
        self:SetBackdropBorderColor(W.GOLD[1], W.GOLD[2], W.GOLD[3], 1)
        if tipText then
            local title = (TR(prefix):gsub("%s*:%s*$", ""))
            if title == "" then title = tipTitle or "" end
            W.ShowTip(self, title, tipText)
        end
    end)
    b:SetScript("OnLeave", function(self)
        self:SetBackdropBorderColor(W.BORDER[1], W.BORDER[2], W.BORDER[3], 1)
        GameTooltip:Hide()
    end)
    b:SetScript("OnHide", function(self) if Menu.IsOpenFor(self) then Menu.CloseAll() end end)
    b:Refresh()
    return b
end


-- Curseur horizontal doré avec libellé « Préfixe : 85 % » (valeur continue).
-- Gold horizontal slider with a "Prefix: 85 %" label (continuous value).
function W.Slider(parent, w, prefix, minV, maxV, stepV, get, set, tipText)
    local holder = CreateFrame("Frame", nil, parent)
    holder:SetSize(w, 36)
    local label = W.Text(holder, "GameFontHighlight", nil, "LEFT", w)
    label:SetPoint("TOPLEFT", 0, 0)
    label:SetWordWrap(false)
    local sl = CreateFrame("Slider", nil, holder, "BackdropTemplate")
    sl:SetOrientation("HORIZONTAL")
    sl:SetSize(w, 12)
    sl:SetPoint("TOPLEFT", 0, -20)
    sl:SetBackdrop(W.PANEL_BACKDROP)
    sl:SetBackdropColor(W.FIELD_BG[1], W.FIELD_BG[2], W.FIELD_BG[3], W.FIELD_BG[4])
    sl:SetBackdropBorderColor(W.BORDER[1], W.BORDER[2], W.BORDER[3], 1)
    sl:SetThumbTexture("Interface\\Buttons\\UI-SliderBar-Button-Horizontal")
    sl:SetMinMaxValues(minV, maxV)
    sl:SetValueStep(stepV)
    sl:SetObeyStepOnDrag(true)
    holder.slider, holder.label = sl, label
    local function show(v) label:SetText(TR(prefix) .. "|cffffffff" .. math.floor(v + 0.5) .. " %|r") end
    sl:SetScript("OnValueChanged", function(_, v)
        v = math.floor(v / stepV + 0.5) * stepV
        show(v)
        if not holder.refreshing then set(v) end
    end)
    if tipText then
        sl:SetScript("OnEnter", function(self) W.ShowTip(self, (TR(prefix):gsub("%s*:%s*$", "")), tipText) end)
        sl:SetScript("OnLeave", function() GameTooltip:Hide() end)
    end
    function holder:Refresh()
        self.refreshing = true
        sl:SetValue(get())
        show(get())
        self.refreshing = nil
    end
    holder:Refresh()
    return holder
end
