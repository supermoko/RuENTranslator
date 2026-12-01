--[[
    RuEnTranslator - Options.lua  (interfaz visual)

    - Ventana propia con pestañas (General / Canales / Apariencia / Escribir / Ayuda)
      y vista previa en vivo. v1.1.0.0: pestañas "Escribir" (traducir lo que escribes,
      con prueba en vivo) y "Ayuda" (cuadros explicativos y todos los comandos).
    - Botón del minimapa:  clic izq. = ventana,  clic der. = activar/desactivar,
      arrastrar = mover.   (/ret minimap para ocultarlo)
    - Panel de "Opciones de Interfaz" reducido a un acceso directo a la ventana

    Abrir:  /ret ui   (o /ret config)

    Todo se aplica al instante sobre ns.db. Sin librerías externas: solo API de 5.4.8
    (SetBackdrop con WHITE8X8, OptionsSliderTemplate, ColorPickerFrame, Minimap).

    Tamaño de fuente: WoW no permite un tamaño distinto por mensaje de chat, así que la
    opción cambia el tamaño de TODAS las ventanas de chat (y es opcional).
]]

local ADDON_NAME, ns = ...
local L = ns.L

local win, previewFS, statsFS, minimapBtn, launcher
local widgets = {}                 -- controles de la ventana con refresh()

------------------------------------------------------------------------
-- Estilo
------------------------------------------------------------------------
local FLAT = {
    bgFile = "Interface\\Buttons\\WHITE8X8",
    edgeFile = "Interface\\Buttons\\WHITE8X8",
    edgeSize = 1,
    insets = { left = 1, right = 1, top = 1, bottom = 1 },
}
local C = {
    bg     = { 0.07, 0.08, 0.10, 0.97 },
    panel  = { 0.11, 0.13, 0.16, 1 },
    line   = { 0.27, 0.30, 0.36, 1 },
    on     = { 0.11, 0.25, 0.20, 1 },       -- opción activada: verde discreto
    onLine = { 0.24, 0.62, 0.40, 1 },       -- borde fino de una opción activada
    master = { 0.14, 0.42, 0.26, 1 },       -- verde fuerte: SOLO el interruptor general
    off    = { 0.16, 0.17, 0.21, 1 },
    accent = { 0.40, 0.80, 1.00, 1 },
}
local PRESET_COLORS = { "66CCFF", "66FF99", "FFD966", "FFA64D", "FF80BF", "B380FF", "FFFFFF", "AAAAAA" }

local function Paint(frame, bg, border)
    frame:SetBackdropColor(bg[1], bg[2], bg[3], bg[4])
    frame:SetBackdropBorderColor(border[1], border[2], border[3], border[4])
end

-- Estilo compartido (los botones RU/EN de Outgoing.lua usan el mismo aspecto).
ns.UI = { FLAT = FLAT, C = C, Paint = function(f, bg, border) Paint(f, bg, border) end }

local function Box(parent, w, h, bg, border)
    local f = CreateFrame("Frame", nil, parent)
    f:SetWidth(w); f:SetHeight(h)
    f:SetBackdrop(FLAT)
    Paint(f, bg, border)
    return f
end

local function Text(parent, str, x, y, font, r, g, b)
    local fs = parent:CreateFontString(nil, "OVERLAY", font or "GameFontNormal")
    fs:SetPoint("TOPLEFT", parent, "TOPLEFT", x, y)
    fs:SetJustifyH("LEFT")
    fs:SetText(str)
    if r then fs:SetTextColor(r, g, b) end
    return fs
end

local function Tip(frame, title, body)
    GameTooltip:SetOwner(frame, "ANCHOR_RIGHT")
    GameTooltip:SetText(title, 1, 1, 1)
    if body then GameTooltip:AddLine(body, 0.8, 0.8, 0.8, true) end
    GameTooltip:Show()
end

-- Cuadro explicativo: panel con barra de color a la izquierda y texto que se ajusta solo.
-- Devuelve el cuadro; su alto se adapta al texto (box.fit()).
local function InfoBox(parent, x, y, w, text, title)
    local box = Box(parent, w, 40, C.panel, C.line)
    box:SetPoint("TOPLEFT", parent, "TOPLEFT", x, y)
    local bar = box:CreateTexture(nil, "ARTWORK")
    bar:SetWidth(3)
    bar:SetPoint("TOPLEFT", box, "TOPLEFT", 1, -1)
    bar:SetPoint("BOTTOMLEFT", box, "BOTTOMLEFT", 1, 1)
    bar:SetTexture(C.accent[1], C.accent[2], C.accent[3], 1)

    local top = -8
    if title then
        local t = box:CreateFontString(nil, "OVERLAY", "GameFontNormal")
        t:SetPoint("TOPLEFT", box, "TOPLEFT", 12, -8)
        t:SetText(title)
        t:SetTextColor(C.accent[1], C.accent[2], C.accent[3])
        top = -26
    end
    local fs = box:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
    fs:SetPoint("TOPLEFT", box, "TOPLEFT", 12, top)
    fs:SetWidth(w - 22)
    fs:SetJustifyH("LEFT")
    fs:SetJustifyV("TOP")
    if fs.SetSpacing then fs:SetSpacing(2) end
    fs:SetText(text)
    fs:SetTextColor(0.82, 0.84, 0.88)
    box.text = fs
    box.fit = function()
        box:SetHeight(math.floor(fs:GetStringHeight() + 0.5) - top + 9)
        return box:GetHeight()
    end
    box.fit()
    return box
end

local function HexToRGB(hex)
    return tonumber(hex:sub(1, 2), 16) / 255, tonumber(hex:sub(3, 4), 16) / 255, tonumber(hex:sub(5, 6), 16) / 255
end

------------------------------------------------------------------------
-- Acciones con efecto fuera de la ventana
------------------------------------------------------------------------
-- Cambia el tamaño de fuente de todas las ventanas de chat (si la opción está activa).
function ns:ApplyFontSize()
    local db = ns.db
    if not db or not db.applyFontSize then return end
    if not FCF_SetChatWindowFontSize then return end
    for i = 1, NUM_CHAT_WINDOWS or 10 do
        local cf = _G["ChatFrame" .. i]
        if cf then FCF_SetChatWindowFontSize(nil, cf, db.fontSize) end
    end
end

------------------------------------------------------------------------
-- Controles
------------------------------------------------------------------------
-- Interruptor tipo botón: punto verde + fondo verde cuando está activo.
local function NewToggle(parent, label, x, y, w, h, get, set, tipTitle, tipBody)
    local b = CreateFrame("Button", nil, parent)
    b:SetWidth(w); b:SetHeight(h)
    b:SetPoint("TOPLEFT", parent, "TOPLEFT", x, y)
    b:SetBackdrop(FLAT)

    local dot = b:CreateTexture(nil, "ARTWORK")
    dot:SetWidth(10); dot:SetHeight(10)
    dot:SetPoint("LEFT", b, "LEFT", 10, 0)
    dot:SetTexture(1, 1, 1)

    local fs = b:CreateFontString(nil, "OVERLAY", "GameFontHighlight")
    fs:SetPoint("LEFT", b, "LEFT", 28, 0)
    fs:SetPoint("RIGHT", b, "RIGHT", -6, 0)
    fs:SetJustifyH("LEFT")
    fs:SetText(label)

    local hover = false
    local function Repaint()
        local on = get() and true or false
        Paint(b, on and C.on or C.off, hover and C.accent or (on and C.onLine or C.line))
        if on then
            dot:SetTexture(0.35, 1, 0.55)
            fs:SetTextColor(1, 1, 1)
        else
            dot:SetTexture(0.45, 0.45, 0.50)
            fs:SetTextColor(0.70, 0.72, 0.78)          -- desactivado: texto atenuado
        end
    end

    b:SetScript("OnClick", function() set(not get()); ns:RefreshOptions() end)
    b:SetScript("OnEnter", function(self)
        hover = true; Repaint()
        if tipTitle then Tip(self, tipTitle, tipBody) end
    end)
    b:SetScript("OnLeave", function() hover = false; Repaint(); GameTooltip:Hide() end)
    b.refresh = Repaint
    widgets[#widgets + 1] = b
    return b
end

local function NewButton(parent, label, x, y, w, h, onclick)
    local b = CreateFrame("Button", nil, parent)
    b:SetWidth(w); b:SetHeight(h)
    b:SetPoint("TOPLEFT", parent, "TOPLEFT", x, y)
    b:SetBackdrop(FLAT)
    Paint(b, C.off, C.line)
    local fs = b:CreateFontString(nil, "OVERLAY", "GameFontHighlight")
    fs:SetPoint("CENTER")
    fs:SetText(label)
    b:SetScript("OnEnter", function() Paint(b, C.panel, C.accent) end)
    b:SetScript("OnLeave", function() Paint(b, C.off, C.line) end)
    b:SetScript("OnClick", onclick)
    return b
end

-- Tarjeta de selección (disposición): borde azul cuando está elegida.
local function NewCard(parent, key, title, sample, x, y, w, h)
    local b = CreateFrame("Button", nil, parent)
    b:SetWidth(w); b:SetHeight(h)
    b:SetPoint("TOPLEFT", parent, "TOPLEFT", x, y)
    b:SetBackdrop(FLAT)
    local t = b:CreateFontString(nil, "OVERLAY", "GameFontNormal")
    t:SetPoint("TOPLEFT", b, "TOPLEFT", 10, -8)
    t:SetText(title)
    local s = b:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
    s:SetPoint("TOPLEFT", b, "TOPLEFT", 10, -28)
    s:SetPoint("RIGHT", b, "RIGHT", -8, 0)
    s:SetJustifyH("LEFT")
    s:SetText(sample)
    b:SetScript("OnClick", function() ns.db.layout = key; ns:RefreshOptions() end)
    b.refresh = function()
        local sel = ns.db.layout == key
        Paint(b, sel and C.panel or C.off, sel and C.accent or C.line)
    end
    widgets[#widgets + 1] = b
    return b
end

local function NewSlider(parent, name, text, minV, maxV, step, fmt, x, y, w, get, set)
    local sname = "RuEnUI" .. name
    local s = CreateFrame("Slider", sname, parent, "OptionsSliderTemplate")
    s:SetPoint("TOPLEFT", parent, "TOPLEFT", x, y)
    s:SetWidth(w)
    s:SetMinMaxValues(minV, maxV)
    s:SetValueStep(step)
    _G[sname .. "Low"]:SetText(minV)
    _G[sname .. "High"]:SetText(maxV)

    local function UpdateText(v) _G[sname .. "Text"]:SetText(text .. ": " .. fmt:format(v)) end

    s:SetScript("OnValueChanged", function(self, v)
        v = math.floor(v / step + 0.5) * step
        UpdateText(v)
        if not self.updating then set(v); ns:RefreshPreview() end
    end)
    s.refresh = function()
        s.updating = true
        local v = get()
        s:SetValue(v)
        UpdateText(v)
        s.updating = false
    end
    widgets[#widgets + 1] = s
    return s
end

------------------------------------------------------------------------
-- Vista previa y estadísticas
------------------------------------------------------------------------
local PREVIEW_ORIGINAL = "|cffffd100[Ledii]:|r Ищу танка и хила в рейд"
local PREVIEW_TRANSLATION = "[RU>ES] busco tanque y sanador en banda"

function ns:RefreshPreview()
    if not previewFS or not ns.db then return end
    local db = ns.db
    local c = db.color
    local hex = string.format("|cff%02x%02x%02x",
        math.floor(c.r * 255 + 0.5), math.floor(c.g * 255 + 0.5), math.floor(c.b * 255 + 0.5))
    local tr = hex .. PREVIEW_TRANSLATION .. "|r"

    local text
    if not db.showOriginal then
        text = "|cffffd100[Ledii]:|r " .. tr
    elseif db.layout == "inline" then
        text = PREVIEW_ORIGINAL .. " " .. tr
    else
        text = PREVIEW_ORIGINAL .. "\n" .. tr
    end

    local path, _, flags = ChatFontNormal:GetFont()
    previewFS:SetFont(path, (db.applyFontSize and db.fontSize) or 14, flags)
    previewFS:SetText(text)
end

local function RefreshStats()
    if not statsFS or not ns.Dict then return end
    local D = ns.Dict.data
    statsFS:SetText(L["UI_STATS"]:format(D.ru.count, D.en.count, D.pt.count,
        ns.Translator and ns.Translator:CacheSize() or 0))
end

------------------------------------------------------------------------
-- Botón del minimapa
------------------------------------------------------------------------
-- Modo anillo: el botón gira alrededor del minimapa (hijo de Minimap).
-- Modo libre (minimap.free): el botón va en cualquier parte de la pantalla (hijo de
-- UIParent) y se guarda su posición (minimap.x / minimap.y desde la esquina inferior izquierda).
local function PlaceMinimapButton()
    local mm = ns.db.minimap
    local btn = minimapBtn
    btn:ClearAllPoints()
    if mm.free and mm.x and mm.y then
        if btn:GetParent() ~= UIParent then btn:SetParent(UIParent) end
        local k = UIParent:GetEffectiveScale() / btn:GetEffectiveScale()
        btn:SetPoint("BOTTOMLEFT", UIParent, "BOTTOMLEFT", mm.x * k, mm.y * k)
    else
        if btn:GetParent() ~= Minimap then btn:SetParent(Minimap) end
        local a = math.rad(mm.angle or 215)
        btn:SetPoint("CENTER", Minimap, "CENTER", math.cos(a) * 80, math.sin(a) * 80)
    end
end

-- Guarda la posición actual del botón en pantalla (para el modo libre).
local function SaveFreePosition()
    local btn = minimapBtn
    if not btn then return end
    local left, bottom = btn:GetLeft(), btn:GetBottom()
    if not left or not bottom then return end
    local k = btn:GetEffectiveScale() / UIParent:GetEffectiveScale()
    ns.db.minimap.x, ns.db.minimap.y = left * k, bottom * k
end

local function RefreshMinimapButton()
    if not minimapBtn or not ns.db then return end
    if ns.db.minimap.hide then minimapBtn:Hide() else minimapBtn:Show() end
    PlaceMinimapButton()
    minimapBtn.icon:SetDesaturated(not ns.db.enabled)
end

local function BuildMinimapButton()
    local btn = CreateFrame("Button", "RuEnMinimapButton", Minimap)
    minimapBtn = btn
    btn:SetWidth(31); btn:SetHeight(31)
    btn:SetFrameStrata("MEDIUM"); btn:SetFrameLevel(8)
    btn:SetHighlightTexture("Interface\\Minimap\\UI-Minimap-ZoomButton-Highlight")

    local bg = btn:CreateTexture(nil, "BACKGROUND")
    bg:SetWidth(20); bg:SetHeight(20)
    bg:SetPoint("TOPLEFT", btn, "TOPLEFT", 7, -5)
    bg:SetTexture("Interface\\Minimap\\UI-Minimap-Background")

    local icon = btn:CreateTexture(nil, "ARTWORK")
    icon:SetWidth(18); icon:SetHeight(18)
    icon:SetPoint("TOPLEFT", btn, "TOPLEFT", 8, -6)
    icon:SetTexture("Interface\\Icons\\INV_Misc_Note_01")
    icon:SetTexCoord(0.08, 0.92, 0.08, 0.92)
    btn.icon = icon

    local border = btn:CreateTexture(nil, "OVERLAY")
    border:SetWidth(53); border:SetHeight(53)
    border:SetPoint("TOPLEFT", btn, "TOPLEFT", 0, 0)
    border:SetTexture("Interface\\Minimap\\MiniMap-TrackingBorder")

    btn:RegisterForClicks("LeftButtonUp", "RightButtonUp")
    btn:RegisterForDrag("LeftButton")
    btn:SetMovable(true)
    btn:SetClampedToScreen(true)

    btn:SetScript("OnClick", function(_, mouse)
        if mouse == "RightButton" then
            ns:SetEnabled(not ns.db.enabled)
            ns:RefreshOptions()
        else
            ns:ToggleWindow()
        end
    end)
    btn:SetScript("OnDragStart", function(self)
        if ns.db.minimap.locked then return end      -- posición bloqueada desde Apariencia
        if ns.db.minimap.free then
            self.dragging = true
            self:StartMoving()                       -- movimiento libre por la pantalla
            return
        end
        self:SetScript("OnUpdate", function()
            local mx, my = Minimap:GetCenter()
            local px, py = GetCursorPosition()
            local s = Minimap:GetEffectiveScale()
            ns.db.minimap.angle = math.deg(math.atan2(py / s - my, px / s - mx))
            PlaceMinimapButton()
        end)
    end)
    btn:SetScript("OnDragStop", function(self)
        self:SetScript("OnUpdate", nil)
        if self.dragging then
            self.dragging = false
            self:StopMovingOrSizing()
            SaveFreePosition()
            PlaceMinimapButton()
        end
    end)

    btn:SetScript("OnEnter", function(self)
        GameTooltip:SetOwner(self, "ANCHOR_LEFT")
        GameTooltip:SetText("RuEn Translator", 0.4, 0.8, 1)
        GameTooltip:AddLine(ns.db.enabled and L["ENABLED"] or L["DISABLED"])
        GameTooltip:AddLine(L["UI_TIP_LEFT"], 0.8, 0.8, 0.8)
        GameTooltip:AddLine(L["UI_TIP_RIGHT"], 0.8, 0.8, 0.8)
        if not ns.db.minimap.locked then
            GameTooltip:AddLine(L["UI_TIP_DRAG"], 0.8, 0.8, 0.8)
        end
        GameTooltip:Show()
    end)
    btn:SetScript("OnLeave", function() GameTooltip:Hide() end)

    RefreshMinimapButton()
end

------------------------------------------------------------------------
-- Ventana de exportación: palabras desconocidas + mensajes guardados con /ret learn,
-- en un cuadro de texto listo para copiar (Ctrl+A, Ctrl+C) sin buscar archivos.
-- Los mensajes salen con el formato "[00:00:00] [x]: texto" para poder analizarlos
-- directamente con tools/analyze_log.py.
------------------------------------------------------------------------
local exportFrame

local function BuildExportText()
    local db = ns.db
    local lines = { "RuEnTranslator - exportacion " .. date("%Y-%m-%d %H:%M"), "", "== Palabras desconocidas (frecuencia) ==" }
    local words = 0
    for _, lg in ipairs(ns.LANG_ORDER) do
        local list = {}
        for w, c in pairs(db.unknown[lg] or {}) do list[#list + 1] = { w, c } end
        table.sort(list, function(a, b) return a[2] > b[2] end)
        for _, e in ipairs(list) do
            lines[#lines + 1] = ("[%s] %s x%d"):format(lg, e[1], e[2])
            words = words + 1
        end
    end
    lines[#lines + 1] = ""
    lines[#lines + 1] = "== Mensajes recientes =="
    local msgs = 0
    for _, s in ipairs(db.samples or {}) do
        local text = s:match("^%a%a|(.*)$")
        if text then
            lines[#lines + 1] = "[00:00:00] [x]: " .. text
            msgs = msgs + 1
        end
    end
    if words == 0 and msgs == 0 then lines[#lines + 1] = L["EXPORT_EMPTY"] end
    return table.concat(lines, "\n")
end

function ns:ShowExport()
    if not exportFrame then
        local f = CreateFrame("Frame", "RuEnTranslatorExport", UIParent)
        exportFrame = f
        f:SetWidth(540); f:SetHeight(440)
        f:SetPoint("CENTER")
        f:SetFrameStrata("DIALOG")
        f:SetMovable(true); f:EnableMouse(true); f:SetClampedToScreen(true)
        f:RegisterForDrag("LeftButton")
        f:SetScript("OnDragStart", function(self) self:StartMoving() end)
        f:SetScript("OnDragStop", function(self) self:StopMovingOrSizing() end)
        f:SetBackdrop(FLAT)
        Paint(f, C.bg, C.line)
        f:Hide()
        tinsert(UISpecialFrames, "RuEnTranslatorExport")

        Text(f, L["EXPORT_TITLE"], 14, -12, "GameFontNormalLarge", C.accent[1], C.accent[2], C.accent[3])
        Text(f, L["EXPORT_HINT"], 14, -36, "GameFontHighlightSmall", 0.6, 0.62, 0.68)
        local close = CreateFrame("Button", nil, f, "UIPanelCloseButton")
        close:SetPoint("TOPRIGHT", f, "TOPRIGHT", -2, -2)

        local sf = CreateFrame("ScrollFrame", "RuEnExportScroll", f, "UIPanelScrollFrameTemplate")
        sf:SetPoint("TOPLEFT", f, "TOPLEFT", 14, -58)
        sf:SetPoint("BOTTOMRIGHT", f, "BOTTOMRIGHT", -34, 14)

        local eb = CreateFrame("EditBox", nil, sf)
        eb:SetMultiLine(true)
        eb:SetAutoFocus(false)
        eb:SetFontObject(ChatFontNormal)
        eb:SetWidth(480)
        eb:SetHeight(380)
        eb:SetMaxLetters(200000)
        eb:SetScript("OnEscapePressed", function() f:Hide() end)
        if ScrollingEdit_OnTextChanged then
            eb:SetScript("OnTextChanged", function(self) ScrollingEdit_OnTextChanged(self, self:GetParent()) end)
        end
        if ScrollingEdit_OnCursorChanged then
            eb:SetScript("OnCursorChanged", ScrollingEdit_OnCursorChanged)
        end
        sf:SetScrollChild(eb)
        f.editBox = eb
    end

    exportFrame.editBox:SetText(BuildExportText())
    exportFrame:Show()
    exportFrame.editBox:SetFocus()
    exportFrame.editBox:HighlightText()      -- ya seleccionado: solo falta Ctrl+C
end

------------------------------------------------------------------------
-- Ventana principal
------------------------------------------------------------------------
local function BuildWindow()
    win = CreateFrame("Frame", "RuEnTranslatorWindow", UIParent)
    win:SetWidth(460); win:SetHeight(548)
    win:SetPoint("CENTER")
    win:SetFrameStrata("HIGH")                 -- por debajo del selector de color (DIALOG)
    win:SetMovable(true); win:EnableMouse(true); win:SetClampedToScreen(true)
    win:RegisterForDrag("LeftButton")
    win:SetScript("OnDragStart", function(self) self:StartMoving() end)
    win:SetScript("OnDragStop", function(self) self:StopMovingOrSizing() end)
    win:SetBackdrop(FLAT)
    Paint(win, C.bg, C.line)
    win:Hide()
    tinsert(UISpecialFrames, "RuEnTranslatorWindow")   -- se cierra con ESC

    -- Cabecera ---------------------------------------------------------
    Text(win, "RuEn Translator", 16, -12, "GameFontNormalLarge", C.accent[1], C.accent[2], C.accent[3])
    Text(win, "v" .. ns.version .. "  -  " .. L["UI_SUBTITLE"], 16, -34, "GameFontHighlightSmall", 0.6, 0.62, 0.68)

    local line = win:CreateTexture(nil, "ARTWORK")
    line:SetHeight(2)
    line:SetPoint("TOPLEFT", win, "TOPLEFT", 1, -54)
    line:SetPoint("TOPRIGHT", win, "TOPRIGHT", -1, -54)
    line:SetTexture(C.accent[1], C.accent[2], C.accent[3], 0.9)

    local close = CreateFrame("Button", nil, win, "UIPanelCloseButton")
    close:SetPoint("TOPRIGHT", win, "TOPRIGHT", -2, -2)

    -- Interruptor general
    local master = CreateFrame("Button", nil, win)
    master:SetWidth(120); master:SetHeight(26)
    master:SetPoint("TOPRIGHT", win, "TOPRIGHT", -40, -14)
    master:SetBackdrop(FLAT)
    local mfs = master:CreateFontString(nil, "OVERLAY", "GameFontHighlight")
    mfs:SetPoint("CENTER")
    master:SetScript("OnClick", function() ns:SetEnabled(not ns.db.enabled, true); ns:RefreshOptions() end)
    master.refresh = function()
        local on = ns.db.enabled
        Paint(master, on and C.master or { 0.45, 0.14, 0.14, 1 }, C.line)
        mfs:SetText(on and L["UI_ON"] or L["UI_OFF"])
    end
    widgets[#widgets + 1] = master

    -- Pestañas -----------------------------------------------------------
    local tabNames = { L["UI_TAB_GENERAL"], L["UI_TAB_CHANNELS"], L["UI_TAB_LOOK"], L["UI_TAB_WRITE"], L["UI_TAB_HELP"] }
    local tabButtons, contents = {}, {}

    local function SelectTab(index)
        for i, content in ipairs(contents) do
            if i == index then content:Show() else content:Hide() end
            local sel = (i == index)
            Paint(tabButtons[i], sel and C.panel or C.off, sel and C.accent or C.line)
            if sel then tabButtons[i].label:SetTextColor(1, 1, 1) else tabButtons[i].label:SetTextColor(0.62, 0.64, 0.70) end
            if sel then tabButtons[i].bar:Show() else tabButtons[i].bar:Hide() end
        end
        win.activeTab = index
        local c = contents[index]
        if c and c.onShow then c.onShow() end
    end

    for i, name in ipairs(tabNames) do
        local tb = CreateFrame("Button", nil, win)
        tb:SetWidth(82); tb:SetHeight(26)
        tb:SetPoint("TOPLEFT", win, "TOPLEFT", 12 + (i - 1) * 88.5, -64)
        tb:SetBackdrop(FLAT)
        local fs = tb:CreateFontString(nil, "OVERLAY", "GameFontNormal")
        fs:SetPoint("CENTER")
        fs:SetText(name)
        tb.label = fs
        local bar = tb:CreateTexture(nil, "OVERLAY")           -- subrayado de la pestaña activa
        bar:SetHeight(2)
        bar:SetPoint("BOTTOMLEFT", tb, "BOTTOMLEFT", 1, 1)
        bar:SetPoint("BOTTOMRIGHT", tb, "BOTTOMRIGHT", -1, 1)
        bar:SetTexture(C.accent[1], C.accent[2], C.accent[3], 1)
        tb.bar = bar
        tb:SetScript("OnClick", function() SelectTab(i) end)
        tabButtons[i] = tb

        local content = CreateFrame("Frame", nil, win)
        content:SetPoint("TOPLEFT", win, "TOPLEFT", 12, -98)
        content:SetWidth(436); content:SetHeight(290)
        contents[i] = content
    end

    -- Pestaña 1: General -------------------------------------------------
    local g = contents[1]
    NewToggle(g, L["OPT_SHOW_ORIGINAL"], 0, -4, 436, 30,
        function() return ns.db.showOriginal end,
        function(v) ns.db.showOriginal = v end,
        L["OPT_SHOW_ORIGINAL"], L["OPT_SHOW_ORIGINAL_TIP"])

    Text(g, L["UI_LAYOUT"], 2, -40, "GameFontNormal")
    NewCard(g, "below", L["UI_CARD_BELOW"], L["UI_CARD_BELOW_SAMPLE"], 0, -58, 214, 64)
    NewCard(g, "inline", L["UI_CARD_INLINE"], L["UI_CARD_INLINE_SAMPLE"], 222, -58, 214, 64)

    Text(g, L["OPT_LANGS"], 2, -132, "GameFontNormal")
    for i, key in ipairs(ns.LANG_ORDER) do
        NewToggle(g, L["LANG_" .. key], (i - 1) * 148, -150, 140, 30,
            function() return ns.db.languages[key] end,
            function(v) ns.db.languages[key] = v end)
    end

    -- [Enlaces]: nombre oficial del juego (solo cliente esES/esMX), diccionario de respaldo
    local spanishClient = ns.GameDB and ns.GameDB:IsSpanishClient()
    local gameDBTip = L["OPT_GAMEDB_TIP"]
    if not spanishClient then gameDBTip = gameDBTip .. "\n\n" .. L["GAMEDB_NOCLIENT"]:format(GetLocale()) end
    local gameDBToggle = NewToggle(g, L["OPT_GAMEDB"], 0, -188, 436, 26,
        function() return ns.db.useGameDB end,
        function(v)
            ns.db.useGameDB = v
            if ns.GameDB then ns.GameDB:ClearSession() end
            if ns.Translator then ns.Translator:ClearCache() end
        end,
        L["OPT_GAMEDB"], gameDBTip)
    local baseRefresh = gameDBToggle.refresh
    gameDBToggle.refresh = function()
        baseRefresh()
        gameDBToggle:SetAlpha(spanishClient and 1 or 0.5)   -- sigue activable (usa los nombres aprendidos)
    end

    NewSlider(g, "Coverage", L["OPT_COVERAGE"], 10, 100, 5, "%d%%", 12, -240, 410,
        function() return math.floor(ns.db.minCoverage * 100 + 0.5) end,
        function(v)
            ns.db.minCoverage = v / 100
            if ns.Translator then ns.Translator:ClearCache() end
        end)
    Text(g, L["UI_COVERAGE_HINT"], 2, -268, "GameFontHighlightSmall", 0.6, 0.62, 0.68)

    -- Pestaña 2: Canales ---------------------------------------------------
    local ch = contents[2]
    Text(ch, L["OPT_CHANNELS"], 2, -4, "GameFontNormal")
    for i, key in ipairs(ns.CHANNEL_ORDER) do
        local col = (i - 1) % 3
        local row = math.floor((i - 1) / 3)
        NewToggle(ch, L["CHAN_" .. key], col * 148, -26 - row * 40, 140, 32,
            function() return ns.db.channels[key] end,
            function(v) ns.db.channels[key] = v end)
    end

    local function SetAllChannels(fn)
        for _, key in ipairs(ns.CHANNEL_ORDER) do ns.db.channels[key] = fn(key) end
        ns:RefreshOptions()
    end
    NewButton(ch, L["UI_ALL"], 0, -156, 100, 24, function() SetAllChannels(function() return true end) end)
    NewButton(ch, L["UI_NONE"], 108, -156, 100, 24, function() SetAllChannels(function() return false end) end)
    NewButton(ch, L["UI_RECOMMENDED"], 216, -156, 140, 24,
        function() SetAllChannels(function(k) return ns.defaults.channels[k] end) end)
    Text(ch, L["UI_CHANNELS_HINT"], 2, -194, "GameFontHighlightSmall", 0.6, 0.62, 0.68)
    InfoBox(ch, 0, -218, 436, L["UI_CHANNELS_INFO"])

    -- Pestaña 3: Apariencia --------------------------------------------------
    local lk = contents[3]
    Text(lk, L["OPT_COLOR"], 2, -4, "GameFontNormal")

    local sw = CreateFrame("Button", nil, lk)
    sw:SetWidth(30); sw:SetHeight(30)
    sw:SetPoint("TOPLEFT", lk, "TOPLEFT", 0, -26)
    sw:SetBackdrop(FLAT)

    local function SetColor(r, g2, b)
        ns.db.color.r, ns.db.color.g, ns.db.color.b = r, g2, b
        ns:RefreshOptions()
    end

    sw:SetScript("OnClick", function()
        local c = ns.db.color
        ColorPickerFrame.hasOpacity = false
        ColorPickerFrame.previousValues = { r = c.r, g = c.g, b = c.b }
        ColorPickerFrame.func = function() SetColor(ColorPickerFrame:GetColorRGB()) end
        ColorPickerFrame.cancelFunc = function(prev) SetColor(prev.r, prev.g, prev.b) end
        ColorPickerFrame:SetColorRGB(c.r, c.g, c.b)
        ColorPickerFrame:Hide()   -- Hide+Show fuerza que el selector lea los valores nuevos
        ColorPickerFrame:Show()
    end)
    sw:SetScript("OnEnter", function(self) Tip(self, L["UI_COLOR_CUSTOM"], L["UI_COLOR_HINT"]) end)
    sw:SetScript("OnLeave", function() GameTooltip:Hide() end)
    sw.refresh = function()
        local c = ns.db.color
        sw:SetBackdropColor(c.r, c.g, c.b, 1)
        sw:SetBackdropBorderColor(1, 1, 1, 1)
    end
    widgets[#widgets + 1] = sw

    for i, hex in ipairs(PRESET_COLORS) do
        local p = CreateFrame("Button", nil, lk)
        p:SetWidth(24); p:SetHeight(24)
        p:SetPoint("TOPLEFT", lk, "TOPLEFT", 44 + (i - 1) * 30, -29)
        p:SetBackdrop(FLAT)
        local r, g2, b = HexToRGB(hex)
        p:SetBackdropColor(r, g2, b, 1)
        p:SetBackdropBorderColor(C.line[1], C.line[2], C.line[3], 1)
        p:SetScript("OnClick", function() SetColor(r, g2, b) end)
        p:SetScript("OnEnter", function(self) self:SetBackdropBorderColor(1, 1, 1, 1) end)
        p:SetScript("OnLeave", function(self) self:SetBackdropBorderColor(C.line[1], C.line[2], C.line[3], 1) end)
    end
    Text(lk, L["UI_COLOR_HINT"], 2, -64, "GameFontHighlightSmall", 0.6, 0.62, 0.68)

    NewToggle(lk, L["OPT_APPLY_FONT"], 0, -96, 436, 30,
        function() return ns.db.applyFontSize end,
        function(v) ns.db.applyFontSize = v; ns:ApplyFontSize() end,
        L["OPT_APPLY_FONT"], L["OPT_APPLY_FONT_TIP"])
    NewSlider(lk, "Font", L["OPT_FONT"], 8, 24, 1, "%d", 12, -156, 410,
        function() return ns.db.fontSize end,
        function(v) ns.db.fontSize = v; ns:ApplyFontSize() end)
    Text(lk, L["UI_FONT_HINT"], 2, -184, "GameFontHighlightSmall", 0.6, 0.62, 0.68)

    -- Botón del minimapa: mostrar/ocultar y permitir/bloquear su movimiento
    NewToggle(lk, L["OPT_MINIMAP_SHOW"], 0, -204, 436, 26,
        function() return not ns.db.minimap.hide end,
        function(v) ns.db.minimap.hide = not v end,
        L["OPT_MINIMAP_SHOW"], L["OPT_MINIMAP_SHOW_TIP"])

    -- Atenúa e inhabilita un check cuando su condición previa no se cumple.
    local function Dependent(toggle, isEnabled)
        local base = toggle.refresh
        toggle.refresh = function()
            base()
            local ok = isEnabled()
            toggle:SetAlpha(ok and 1 or 0.4)
            if ok then toggle:Enable() else toggle:Disable() end
        end
    end

    local moveToggle = NewToggle(lk, L["OPT_MINIMAP_MOVE"], 0, -232, 436, 26,
        function() return not ns.db.minimap.locked end,
        function(v) ns.db.minimap.locked = not v end,
        L["OPT_MINIMAP_MOVE"], L["OPT_MINIMAP_MOVE_TIP"])
    Dependent(moveToggle, function() return not ns.db.minimap.hide end)

    local freeToggle = NewToggle(lk, L["OPT_MINIMAP_FREE"], 0, -260, 436, 26,
        function() return ns.db.minimap.free end,
        function(v)
            local mm = ns.db.minimap
            if v and not (mm.x and mm.y) then SaveFreePosition() end   -- parte de donde está ahora
            mm.free = v
        end,
        L["OPT_MINIMAP_FREE"], L["OPT_MINIMAP_FREE_TIP"])
    Dependent(freeToggle, function() return not ns.db.minimap.hide and not ns.db.minimap.locked end)

    -- Pestaña 4: Escribir (traducir lo que escribes) -----------------------------------
    local wr = contents[4]
    local info = InfoBox(wr, 0, -2, 436, L["UI_WRITE_INFO"])
    local y = -2 - info:GetHeight() - 8

    local function OutChanged()
        if ns.Outgoing then ns.Outgoing:Refresh() end
    end
    NewToggle(wr, L["OPT_OUT_BUTTONS"], 0, y, 436, 28,
        function() return ns.db.outgoing.buttons end,
        function(v) ns.db.outgoing.buttons = v; OutChanged() end,
        L["OPT_OUT_BUTTONS"], L["OPT_OUT_BUTTONS_TIP"])
    y = y - 34
    for i, lang in ipairs({ "ru", "en" }) do
        local t = NewToggle(wr, L["OPT_OUT_BTN_" .. lang], (i - 1) * 222, y, 214, 26,
            function() return ns.db.outgoing[lang] end,
            function(v) ns.db.outgoing[lang] = v; OutChanged() end)
        local base = t.refresh
        t.refresh = function()
            base()
            local ok = ns.db.outgoing.buttons
            t:SetAlpha(ok and 1 or 0.4)
            if ok then t:Enable() else t:Disable() end
        end
    end
    y = y - 36

    Text(wr, L["UI_WRITE_TEST"], 2, y, "GameFontNormal")
    y = y - 18
    local eb = CreateFrame("EditBox", "RuEnWriteTest", wr)
    eb:SetWidth(436); eb:SetHeight(24)
    eb:SetPoint("TOPLEFT", wr, "TOPLEFT", 0, y)
    eb:SetBackdrop(FLAT)
    Paint(eb, C.off, C.line)
    eb:SetFontObject(ChatFontNormal)
    eb:SetTextInsets(8, 8, 0, 0)
    eb:SetAutoFocus(false)
    eb:SetMaxLetters(255)
    eb:SetScript("OnEscapePressed", function(self) self:ClearFocus() end)
    eb:SetScript("OnEnterPressed", function(self) self:ClearFocus() end)
    eb:SetScript("OnEditFocusGained", function(self) Paint(self, C.off, C.accent) end)
    eb:SetScript("OnEditFocusLost", function(self) Paint(self, C.off, C.line) end)
    y = y - 30

    local out = Box(wr, 436, math.max(56, 290 + y - 2), C.panel, C.line)
    out:SetPoint("TOPLEFT", wr, "TOPLEFT", 0, y)
    local outRU = out:CreateFontString(nil, "OVERLAY", "ChatFontNormal")
    outRU:SetPoint("TOPLEFT", out, "TOPLEFT", 10, -8)
    outRU:SetWidth(416); outRU:SetJustifyH("LEFT")
    local outEN = out:CreateFontString(nil, "OVERLAY", "ChatFontNormal")
    outEN:SetPoint("TOPLEFT", outRU, "BOTTOMLEFT", 0, -6)
    outEN:SetWidth(416); outEN:SetJustifyH("LEFT")

    local function UpdateTest()
        local text = eb:GetText()
        local function line(lang)
            local tag = "|cff66ccff[ES>" .. lang:upper() .. "]|r "
            if text == "" then return tag .. "|cff888888" .. L["UI_WRITE_EMPTY"] .. "|r" end
            local r, hits, words = ns.Outgoing:Translate(text, lang)
            if not r then return tag .. "|cffff8800" .. L["OUT_NONE"] .. "|r" end
            return tag .. r .. "  |cff888888(" .. hits .. "/" .. words .. ")|r"
        end
        outRU:SetText(line("ru"))
        outEN:SetText(line("en"))
    end
    eb:SetScript("OnTextChanged", UpdateTest)
    wr.onShow = UpdateTest

    -- Pestaña 5: Ayuda (cuadros explicativos con desplazamiento) ---------------------------
    local hp = contents[5]
    local sf = CreateFrame("ScrollFrame", "RuEnHelpScroll", hp, "UIPanelScrollFrameTemplate")
    sf:SetPoint("TOPLEFT", hp, "TOPLEFT", 0, -2)
    sf:SetPoint("BOTTOMRIGHT", hp, "BOTTOMRIGHT", -24, 0)
    local child = CreateFrame("Frame", nil, sf)
    child:SetWidth(410); child:SetHeight(10)
    sf:SetScrollChild(child)

    local cmdLines = {}
    for _, key in ipairs(ns.HELP_KEYS) do
        local cmd, desc = L[key]:match("^(.-) %- (.*)$")
        if cmd then
            cmdLines[#cmdLines + 1] = "|cffffd100" .. cmd .. "|r\n   " .. desc
        else
            cmdLines[#cmdLines + 1] = L[key]
        end
    end

    local cards = {
        { L["HELP_CARD_WHAT_T"],    L["HELP_CARD_WHAT"] },
        { L["HELP_CARD_READ_T"],    L["HELP_CARD_READ"] },
        { L["HELP_CARD_WRITE_T"],   L["HELP_CARD_WRITE"] },
        { L["HELP_CARD_LINKS_T"],   L["HELP_CARD_LINKS"] },
        { L["HELP_CARD_MINIMAP_T"], L["HELP_CARD_MINIMAP"] },
        { L["HELP_CARD_CMDS_T"],    table.concat(cmdLines, "\n") },
        { L["HELP_CARD_DICT_T"],    L["HELP_CARD_DICT"] },
        { L["HELP_CARD_FIX_T"],     L["HELP_CARD_FIX"] },
    }
    local boxes = {}
    for i, c in ipairs(cards) do boxes[i] = InfoBox(child, 0, 0, 410, c[2], c[1]) end

    local function LayoutHelp()
        local yy = 0
        for _, b in ipairs(boxes) do
            b:ClearAllPoints()
            b:SetPoint("TOPLEFT", child, "TOPLEFT", 0, -yy)
            yy = yy + b.fit() + 8
        end
        child:SetHeight(yy)
        if sf.UpdateScrollChildRect then sf:UpdateScrollChildRect() end
    end
    LayoutHelp()
    hp.onShow = LayoutHelp

    -- Vista previa (visible en todas las pestañas) ---------------------------------
    Text(win, L["UI_PREVIEW"], 14, -402, "GameFontNormalSmall", 0.6, 0.62, 0.68)
    local box = Box(win, 436, 80, C.panel, C.line)
    box:SetPoint("TOPLEFT", win, "TOPLEFT", 12, -418)
    previewFS = box:CreateFontString(nil, "OVERLAY", "ChatFontNormal")
    previewFS:SetPoint("TOPLEFT", box, "TOPLEFT", 10, -10)
    previewFS:SetWidth(416)
    previewFS:SetJustifyH("LEFT")
    previewFS:SetJustifyV("TOP")

    -- Pie ------------------------------------------------------------------------------
    NewButton(win, L["OPT_RESET"], 12, -516, 150, 24, function()
        ns:ResetDB()
        ns:RefreshOptions()
        ns:ApplyFontSize()
        ns:Print(L["RESET_DONE"])
    end)
    NewButton(win, L["UI_EXPORT"], 170, -516, 170, 24, function() ns:ShowExport() end)
    -- En la fila de "VISTA PREVIA", a la derecha: en el pie lo tapaba el botón "Exportar palabras".
    statsFS = win:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
    statsFS:SetPoint("TOPRIGHT", win, "TOPRIGHT", -16, -402)
    statsFS:SetJustifyH("RIGHT")
    statsFS:SetTextColor(0.6, 0.62, 0.68)

    win:SetScript("OnShow", function() ns:RefreshOptions() end)
    win.selectTab = SelectTab
    SelectTab(1)
end

------------------------------------------------------------------------
-- Panel de Opciones de Interfaz (acceso directo)
------------------------------------------------------------------------
local function BuildLauncher()
    launcher = CreateFrame("Frame", "RuEnTranslatorOptions", UIParent)
    launcher.name = "RuEn Translator"
    ns.optionsPanel = launcher

    local title = launcher:CreateFontString(nil, "ARTWORK", "GameFontNormalLarge")
    title:SetPoint("TOPLEFT", launcher, "TOPLEFT", 16, -16)
    title:SetText("RuEn Translator")
    local desc = launcher:CreateFontString(nil, "ARTWORK", "GameFontHighlight")
    desc:SetPoint("TOPLEFT", launcher, "TOPLEFT", 16, -44)
    desc:SetText(L["UI_LAUNCHER_DESC"])

    local btn = CreateFrame("Button", "RuEnOptOpen", launcher, "UIPanelButtonTemplate")
    btn:SetPoint("TOPLEFT", launcher, "TOPLEFT", 16, -76)
    btn:SetWidth(220); btn:SetHeight(26)
    btn:SetText(L["UI_OPEN"])
    btn:SetScript("OnClick", function()
        if InterfaceOptionsFrame then InterfaceOptionsFrame:Hide() end
        if HideUIPanel and GameMenuFrame then HideUIPanel(GameMenuFrame) end
        ns:ShowWindow()
    end)

    -- v1.1.0.2: créditos
    local credits = launcher:CreateFontString(nil, "ARTWORK", "GameFontHighlightSmall")
    credits:SetPoint("TOPLEFT", launcher, "TOPLEFT", 16, -118)
    credits:SetWidth(560); credits:SetJustifyH("LEFT")
    credits:SetText(L["UI_CREDITS"])

    launcher.refresh, launcher.okay, launcher.cancel, launcher.default = function() end, function() end, function() end, function() end
    InterfaceOptions_AddCategory(launcher)
end

------------------------------------------------------------------------
-- API pública
------------------------------------------------------------------------
function ns:RefreshOptions()
    if not ns.db then return end
    for _, w in ipairs(widgets) do w.refresh() end
    ns:RefreshPreview()
    RefreshStats()
    RefreshMinimapButton()
    if ns.Outgoing then ns.Outgoing:Refresh() end
end

-- Abre la ventana directamente en una pestaña (1-5).
function ns:ShowTab(index)
    if not win then return end
    win:Show(); win:Raise()
    if win.selectTab then win.selectTab(index) end
end

function ns:ShowWindow()
    if win then win:Show(); win:Raise() end
end

function ns:ToggleWindow()
    if not win then return end
    if win:IsShown() then win:Hide() else win:Show(); win:Raise() end
end

ns.OpenOptions = ns.ShowWindow

-- Construye todo; cada pieza va protegida para que un fallo no tumbe a las demás.
function ns:BuildOptions()
    if win then return end
    ns:SafeCall("Ventana",    BuildWindow)
    ns:SafeCall("Minimapa",   BuildMinimapButton)
    ns:SafeCall("Opciones UI", BuildLauncher)
    ns:RefreshOptions()
end

------------------------------------------------------------------------
-- Comandos
------------------------------------------------------------------------
local commands = ns.commands

function commands.ui() ns:ToggleWindow() end
-- /ret help ui  (o /ret ayuda) -> abre la pestaña Ayuda
function commands.ayuda() ns:ShowTab(5) end
commands.guide = commands.ayuda
function commands.export() ns:ShowExport() end
commands.config  = commands.ui
commands.options = commands.ui

-- /ret minimap  -> muestra/oculta el botón del minimapa
function commands.minimap(args)
    local first = args:match("^(%S+)")
    if first and first:lower() == "reset" then          -- /ret minimap reset: vuelve al anillo
        local mm = ns.db.minimap
        mm.free, mm.x, mm.y, mm.angle = false, nil, nil, 215
        ns:RefreshOptions()
        ns:Print(L["MINIMAP_RESET"])
        return
    end
    local state = ns.ParseBool(first)
    if state == nil then state = ns.db.minimap.hide end   -- alterna
    ns.db.minimap.hide = not state
    ns:RefreshOptions()
    ns:Print(L["MINIMAP_SET"]:format(ns.YesNo(state)))
end

-- /ret color RRGGBB
function commands.color(args)
    local hex = args:match("^#?(%x%x%x%x%x%x)")
    if not hex then ns:Print(L["COLOR_USAGE"]); return end
    local c = ns.db.color
    c.r, c.g, c.b = HexToRGB(hex)
    ns:RefreshOptions()
    ns:Print(L["COLOR_SET"]:format(hex:upper(), hex:upper()))   -- color + texto del código
end

-- /ret fontsize <8-24 | off>
function commands.fontsize(args)
    local arg = args:match("^(%S+)")
    if arg and arg:lower() == "off" then
        ns.db.applyFontSize = false
        ns:RefreshOptions()
        ns:Print(L["FONT_OFF"])
        return
    end
    local n = tonumber(arg)
    if not n or n < 8 or n > 24 then ns:Print(L["FONT_USAGE"]); return end
    ns.db.fontSize = math.floor(n)
    ns.db.applyFontSize = true
    ns:ApplyFontSize()
    ns:RefreshOptions()
    ns:Print(L["FONT_SET"]:format(ns.db.fontSize))
end
