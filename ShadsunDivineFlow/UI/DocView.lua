-- =============================================================================
-- Shadsun Divine Flow — UI/DocView.lua
-- Auteur : Tarak Ben Abda – décembre 2026
-- FR : Zone de lecture qui défile à la molette, partagée par les onglets
--      « Macros » et « Apprendre » : textes, titres à ouvrir ou fermer, icônes
--      et petits boutons, empilés de haut en bas et réutilisés à chaque
--      affichage (aucun nouveau cadre créé à chaque clic).
-- EN : Mouse-wheel scrolling reading area shared by the Macros and Learn tabs:
--      pooled texts, foldable headings, icons and small buttons.
-- =============================================================================
local _, ns = ...
local TR = ns.T
local W = ns.W

function W.DocView(page, x, y, w, h)
    local holder = W.Panel(page, w, h)
    holder:SetPoint("TOPLEFT", x, y)
    local scroll = CreateFrame("ScrollFrame", nil, holder)
    scroll:SetPoint("TOPLEFT", 10, -8)
    scroll:SetPoint("BOTTOMRIGHT", -16, 8)
    local content = CreateFrame("Frame", nil, scroll)
    content:SetSize(w - 36, 10)
    scroll:SetScrollChild(content)
    scroll:EnableMouseWheel(true)
    local track = holder:CreateTexture(nil, "ARTWORK")
    track:SetWidth(4)
    track:SetPoint("TOPRIGHT", -6, -8)
    track:SetPoint("BOTTOMRIGHT", -6, 8)
    track:SetColorTexture(0, 0, 0, 0.5)
    local thumb = holder:CreateTexture(nil, "OVERLAY")
    thumb:SetWidth(4)
    thumb:SetColorTexture(W.GOLD[1], W.GOLD[2], W.GOLD[3], 0.8)

    local viewH = h - 16
    local V = { holder = holder, scroll = scroll, content = content, width = w - 40, y = 0, maxV = 0,
        pool = { text = {}, head = {}, icon = {}, button = {} }, used = { text = 0, head = 0, icon = 0, button = 0 } }

    local function take(kind, make)
        V.used[kind] = V.used[kind] + 1
        local o = V.pool[kind][V.used[kind]]
        if not o then o = make(); V.pool[kind][V.used[kind]] = o end
        o:ClearAllPoints()
        o:Show()
        return o
    end

    function V:UpdateThumb()
        local total = math.max(self.y, viewH)
        local th = math.max(20, viewH * viewH / total)
        local frac = self.maxV > 0 and scroll:GetVerticalScroll() / self.maxV or 0
        thumb:SetHeight(th)
        thumb:ClearAllPoints()
        thumb:SetPoint("TOPRIGHT", holder, "TOPRIGHT", -6, -8 - frac * (viewH - th))
        thumb:SetShown(self.maxV > 0)
    end
    function V:ScrollTo(v)
        scroll:SetVerticalScroll(math.min(math.max(v or 0, 0), self.maxV))
        self:UpdateThumb()
    end
    scroll:SetScript("OnMouseWheel", function(_, delta) V:ScrollTo(scroll:GetVerticalScroll() - delta * 48) end)

    -- Début et fin d'une mise en page / start and end of a layout
    function V:Begin()
        for k in pairs(self.used) do self.used[k] = 0 end
        self.y = 0
    end
    function V:Finish()
        for kind, list in pairs(self.pool) do
            for i = self.used[kind] + 1, #list do list[i]:Hide() end
        end
        content:SetHeight(math.max(self.y, 10))
        self.maxV = math.max(0, self.y - viewH)
        self:ScrollTo(scroll:GetVerticalScroll())
    end
    function V:Space(n) self.y = self.y + n end

    -- Texte déjà traduit, à la ligne automatiquement / already translated text
    function V:Text(str, indent, font, gap, width)
        indent = indent or 0
        local fs = take("text", function()
            local t = content:CreateFontString(nil, "ARTWORK", "GameFontHighlight")
            t:SetJustifyH("LEFT")
            t:SetJustifyV("TOP")
            t:SetWordWrap(true)
            t:SetSpacing(2)
            return t
        end)
        fs:SetFontObject(font or "GameFontHighlight")
        fs:SetWidth(width or (self.width - indent))
        fs:SetText(str)
        fs:SetPoint("TOPLEFT", indent, -self.y)
        self.y = self.y + (fs:GetStringHeight() or 14) + (gap or 8)
        return fs
    end

    -- Titre à ouvrir ou fermer, avec icône facultative / foldable heading
    function V:Head(title, open, onClick, texture, known)
        local left = 0
        if texture then
            local ic = self:Icon(texture, 0, 24, known)
            ic.spellKey, ic.onEnter, ic.onClick, ic.onDrag = nil, nil, onClick, nil
            left = 30
        end
        local b = take("head", function()
            local f = W.FlatButton(content, 100, 24, "GameFontNormal")
            local arrow = f:CreateTexture(nil, "ARTWORK")
            arrow:SetSize(12, 12)
            arrow:SetPoint("LEFT", 8, 0)
            arrow:SetVertexColor(W.GOLD[1], W.GOLD[2], W.GOLD[3])
            f.arrow = arrow
            f.label:SetPoint("LEFT", 26, 0)
            f:SetScript("OnClick", function(self) if self.onClick then self.onClick() end end)
            return f
        end)
        b.onClick, b.open = onClick, open and true or false
        b:SetWidth(self.width - left)
        W.SetArrow(b.arrow, open and "down" or "right")
        b:SetText(title)
        b:SetPoint("TOPLEFT", left, -self.y)
        self.y = self.y + 32
        return b
    end

    -- Icône posée à la hauteur courante (ne fait pas descendre le texte)
    -- Icon at the current height (does not move the text cursor)
    function V:Icon(texture, indent, size, known)
        local b = take("icon", function()
            local f = CreateFrame("Button", nil, content, "BackdropTemplate")
            f:SetBackdrop(W.PANEL_BACKDROP)
            f:SetBackdropColor(0, 0, 0, 0.7)
            f:SetBackdropBorderColor(W.BORDER[1], W.BORDER[2], W.BORDER[3], 1)
            local t = f:CreateTexture(nil, "ARTWORK")
            t:SetPoint("TOPLEFT", 2, -2)
            t:SetPoint("BOTTOMRIGHT", -2, 2)
            t:SetTexCoord(0.08, 0.92, 0.08, 0.92)
            f.tex = t
            f:RegisterForDrag("LeftButton")
            f:SetScript("OnDragStart", function(self) if self.onDrag then self.onDrag(self) end end)
            f:SetScript("OnClick", function(self) if self.onClick then self.onClick(self) end end)
            f:SetScript("OnEnter", function(self) if self.onEnter then self.onEnter(self) end end)
            f:SetScript("OnLeave", function() GameTooltip:Hide() end)
            return f
        end)
        b.onDrag, b.onClick, b.onEnter = nil, nil, nil
        b:SetSize(size, size)
        b:SetBackdropBorderColor(W.BORDER[1], W.BORDER[2], W.BORDER[3], 1)
        b.tex:SetTexture(texture)
        b.tex:SetDesaturated(known == false)
        b:SetPoint("TOPLEFT", indent or 0, -self.y)
        return b
    end

    -- Petit bouton plat / small flat button
    function V:Button(text, indent, w2, onClick, gap)
        local b = take("button", function()
            local f = W.FlatButton(content, 100, 22, "GameFontNormalSmall")
            f:SetScript("OnClick", function(self) if self.onClick then self.onClick(self) end end)
            return f
        end)
        b.onClick = onClick
        b:SetWidth(w2)
        b:SetText(text)
        b:SetPoint("TOPLEFT", indent or 0, -self.y)
        self.y = self.y + 22 + (gap or 8)
        return b
    end
    return V
end

-- Ligne « Libellé : texte » avec libellé doré / "Label: text" with a gold label
function W.Labelled(label, text) return "|cffffd100" .. TR(label) .. "|r " .. text end
