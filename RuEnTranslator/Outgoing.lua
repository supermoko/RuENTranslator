--[[
    RuEnTranslator - Outgoing.lua  (v1.1.0.0: traducir lo que TÚ escribes)

    Idea tomada de WoWChatTranslator ("teclado virtual"), rehecha con nuestro estilo:
    escribes en español en la caja de chat y pulsas un botón junto a ella:

        [RU] [EN]     clic izquierdo  = cambia el texto de la caja por la traducción
                                        (lo revisas y pulsas Intro para enviarlo)
                      clic derecho    = traduce y lo envía directamente
                      Mayús + clic    = deshace: vuelve a poner tu texto en español

    Funciona en cualquier canal (decir, grupo, banda, susurros, canales numerados...) porque
    el envío lo hace el propio juego (ChatEdit_OnEnterPressed), igual que al pulsar Intro.

    Cómo traduce (sin gramática, como el resto del addon):
      1. Protege enlaces, colores, iconos {rt1}, URLs y el comando inicial (/g, /w Nombre).
      2. Busca la frase más larga en: a) la tabla OVERRIDES de este archivo (lo más usado en
         chat de WoW, revisado a mano), b) el diccionario inverso (Dict.lua: rev).
      3. Lo que no conoce lo deja tal cual (nombres, números, palabras raras).

    API:  ns.Outgoing:Translate(texto, "ru"|"en") -> traducción|nil, aciertos, palabras
]]

local ADDON_NAME, ns = ...
local L = ns.L

local Outgoing = {}
ns.Outgoing = Outgoing

Outgoing.LANGS = { "ru", "en" }

------------------------------------------------------------------------
-- Traducciones fijas (claves en minúsculas y SIN tildes). Tienen prioridad sobre el
-- diccionario inverso. Traducción vacía = la palabra se omite (artículos en ruso).
------------------------------------------------------------------------
local OVERRIDES = { ru = {}, en = {} }

local function Load(lang, str)
    local t = OVERRIDES[lang]
    for line in str:gmatch("[^\r\n]+") do
        local src, dst = line:match("^%s*(.-)%s*=%s*(.-)%s*$")
        if src and src ~= "" and src:sub(1, 1) ~= "#" then t[src] = dst end
    end
end

Load("en", [[
hola = hi
buenas = hi
adios = bye
chao = bye
gracias = thanks
muchas gracias = thank you very much
por favor = please
de nada = np
si = yes
no = no
ok = ok
vale = ok
claro = sure
perdon = sorry
lo siento = sorry
busco = lf
buscamos = lf
busco grupo = lfg
busco gente = lfm
necesito = need
necesitamos = need
falta = need
faltan = need
uno mas = 1 more
dos mas = 2 more
tres mas = 3 more
tanque = tank
tanques = tanks
sanador = healer
sanadores = healers
curandero = healer
healer = healer
dps = dps
grupo = group
banda = raid
mazmorra = dungeon
mazmorras = dungeons
heroica = heroic
heroico = heroic
flexible = flex
ala = wing
jefe = boss
jefes = bosses
botin = loot
oro = gold
compro = wtb
vendo = wts
cambio = wtt
precio = price
invitame = inv me
invita = inv
invitar = invite
susurrame = pst
espera = wait
esperen = wait
un momento = 1 min
vuelvo enseguida = brb
ya vuelvo = brb
me tengo que ir = gtg
listo = ready
listos = ready
todos = all
cualquiera = any
alguien = anyone
ayuda = help
ayudame = help me
donde = where
cuando = when
quien = who
como = how
porque = because
por que = why
vamos = let's go
buena suerte = good luck
bien jugado = gg
entiendo = i understand
no entiendo = i don't understand
no hablo ingles = i don't speak english
hablo espanol = i speak spanish
conmigo = with me
nivel de objeto = ilvl
logro = achievement
montura = mount
jugadores = players
plaza = spot
plazas = spots
plazas libres = spots left
asedio = soo
asedio de orgrimmar = siege of orgrimmar
solio del trueno = throne of thunder
el = the
la = the
los = the
las = the
un = a
una = a
y = and
o = or
en = in
con = with
para = for
de = of
mi = my
tu = you
yo = i
nosotros = we
es = is
esta = is
estoy = i'm
soy = i'm
tengo = i have
tienes = do you have
quiero = i want
puedo = i can
puedes = can you
no puedo = i can't
no se = i don't know
hay = there is
aqui = here
ahora = now
despues = later
manana = tomorrow
hoy = today
ya = already
mas = more
menos = less
muy = very
bien = good
mal = bad
tengo que = i have to
hay que = we need to
que = that
cuantos = how many
cuanto = how much
voy = i'm going
vas = are you going
viene = is coming
vienes = are you coming
vender = sell
comprar = buy
me invitas = inv me pls
al = to the
a = to
tiene = has
no tiene = doesn't have
no hay = there is no
hermandad = guild
lider = leader
esperar = wait
rapido = fast
]])

Load("ru", [[
hola = привет
buenas = привет
hola a todos = всем привет
adios = пока
chao = пока
gracias = спасибо
muchas gracias = большое спасибо
por favor = пожалуйста
de nada = не за что
si = да
no = нет
ok = ок
vale = ок
claro = конечно
perdon = извини
lo siento = извини
busco = ищу
buscamos = ищем
busco grupo = ищу пати
necesito = нужен
necesitamos = нужен
falta = нужен
faltan = нужны
uno mas = +1
dos mas = +2
tres mas = +3
tanque = танк
tanques = танки
sanador = хил
sanadores = хилы
curandero = хил
healer = хил
dps = дд
grupo = пати
banda = рейд
mazmorra = инст
mazmorras = инсты
heroica = героик
heroico = героик
flexible = флекс
ala = крыло
jefe = босс
jefes = боссы
botin = лут
oro = золото
compro = куплю
vendo = продам
cambio = меняю
precio = цена
invitame = пригласи
invita = инвайт
invitar = пригласить
susurrame = пиши в лс
espera = подожди
esperen = подождите
un momento = минуту
vuelvo enseguida = сейчас вернусь
ya vuelvo = сейчас вернусь
me tengo que ir = мне пора
listo = готов
listos = готовы
todos = все
cualquiera = любой
alguien = кто-нибудь
ayuda = помощь
ayudame = помоги
donde = где
cuando = когда
quien = кто
como = как
porque = потому что
por que = почему
vamos = го
buena suerte = удачи
bien jugado = гг
entiendo = понял
no entiendo = не понимаю
no hablo ruso = я не говорю по-русски
hablo espanol = я говорю по-испански
conmigo = со мной
nivel de objeto = илвл
logro = ачивка
montura = маунт
jugadores = игроки
plaza = место
plazas = места
plazas libres = свободные места
asedio = оо
asedio de orgrimmar = осада оргриммара
solio del trueno = престол гроз
el =
la =
los =
las =
un =
una =
de =
y = и
o = или
en = в
con = с
para = для
mi = мой
tu = ты
yo = я
nosotros = мы
es =
esta =
estoy = я
soy = я
tengo = у меня есть
tienes = у тебя есть
quiero = хочу
puedo = могу
puedes = можешь
no puedo = не могу
no se = не знаю
no tengo = у меня нет
hay = есть
aqui = здесь
ahora = сейчас
despues = потом
manana = завтра
hoy = сегодня
ya = уже
mas = ещё
menos = меньше
muy = очень
bien = хорошо
mal = плохо
tengo que = мне нужно
hay que = нужно
que = что
cuantos = сколько
cuanto = сколько
voy = иду
vas = идёшь
viene = идёт
vienes = идёшь
vender = продать
comprar = купить
me invitas = пригласи меня
al =
a =
tiene = есть
no tiene = нет
no hay = нет
hermandad = гильдия
lider = лидер
esperar = ждать
rapido = быстро
]])

-- Nº máximo de palabras de una clave de OVERRIDES (para la búsqueda de frases).
local overrideMax = 1
for _, t in pairs(OVERRIDES) do
    for k in pairs(t) do
        local n = 1
        for _ in k:gmatch(" ") do n = n + 1 end
        if n > overrideMax then overrideMax = n end
    end
end

------------------------------------------------------------------------
-- Utilidades
------------------------------------------------------------------------
local WORD_START = "^[A-Za-z\195][A-Za-z'\195\128-\191]*"
local SEP_NEXT   = "[A-Za-z\195]"

-- Sustituye por "\1" lo que no se traduce (y lo guarda en `saved`).
local function Protect(text, saved)
    local function save(s) saved[#saved + 1] = s; return "\1" end
    if text:find("|", 1, true) then
        text = text:gsub("|c%x%x%x%x%x%x%x%x|H.-|h.-|h|r", save)   -- enlaces con color
        text = text:gsub("|H.-|h.-|h", save)
        text = text:gsub("|c%x%x%x%x%x%x%x%x", save)
        text = text:gsub("|r", save)
    end
    text = text:gsub("{[%a%d]+}", save)
    text = text:gsub("[Hh][Tt][Tt][Pp][Ss]?://%S+", save)
    text = text:gsub("[Ww][Ww][Ww]%.%S+", save)
    return text
end

-- Comandos de susurro: además del comando se conserva el nombre del destinatario.
local WHISPER_CMDS = { ["/w"] = true, ["/whisper"] = true, ["/t"] = true, ["/tell"] = true,
    ["/susurrar"] = true, ["/su"] = true, ["/msg"] = true, ["/send"] = true }

-- Separa "/g ", "/w Nombre " o "/1 " del resto del mensaje.
local function SplitCommand(text)
    local cmd, rest = text:match("^(/%S+)%s*(.*)$")
    if not cmd then return "", text end
    if WHISPER_CMDS[cmd:lower()] then
        local target, msg = rest:match("^(%S+)%s*(.*)$")
        if target then return cmd .. " " .. target .. " ", msg end
    end
    return cmd .. " ", rest
end

local function Tokenize(text)
    local parts, pos, len = {}, 1, #text
    while pos <= len do
        local s, e = text:find(WORD_START, pos)
        if s == pos then
            local w = text:sub(pos, e)
            parts[#parts + 1] = { w, true, ns.Dict.RevKey(w) }
            pos = e + 1
        else
            local nxt = text:find(SEP_NEXT, pos + 1) or (len + 1)
            parts[#parts + 1] = { text:sub(pos, nxt - 1), false }
            pos = nxt
        end
    end
    return parts
end

local NEGATION = { ru = "не", en = "not" }

local function Lookup(lang, key)
    local t = OVERRIDES[lang][key]
    if t ~= nil then return t end
    local d = ns.Dict.data[lang]
    return d and d.rev[key]
end

------------------------------------------------------------------------
-- Traducción
------------------------------------------------------------------------
function Outgoing:Translate(text, lang)
    if type(text) ~= "string" or text == "" or not OVERRIDES[lang] then return nil, 0, 0 end

    local prefix, body = SplitCommand(text)
    local saved = {}
    body = Protect(body, saved)

    local parts = Tokenize(body)
    local nparts = #parts
    local d = ns.Dict.data[lang]
    local maxN = math.min(6, math.max(overrideMax, d and d.revMax or 1))

    local out, hits, words = {}, 0, 0
    local skipSpace = false
    local i = 1
    while i <= nparts do
        local p = parts[i]
        if not p[2] then
            if not (skipSpace and p[1]:find("^%s+$")) then out[#out + 1] = p[1] end
            skipSpace = false
            i = i + 1
        else
            -- frase más larga primero (solo espacios entre las palabras)
            local trans, used
            for n = maxN, 1, -1 do
                if i + 2 * (n - 1) <= nparts then
                    local keys, ok = {}, true
                    for k = 0, n - 1 do
                        local w = parts[i + 2 * k]
                        if not w[2] then ok = false; break end
                        keys[#keys + 1] = w[3]
                        if k < n - 1 then
                            local sep = parts[i + 2 * k + 1]
                            if sep[2] or not sep[1]:find("^%s+$") then ok = false; break end
                        end
                    end
                    if ok then
                        trans = Lookup(lang, table.concat(keys, " "))
                        if trans ~= nil then used = n; break end
                    end
                end
            end

            -- "no" delante de otra palabra es negación (no tiene -> не имеет / not have);
            -- suelto ("¿vienes? no") es la respuesta (нет / no).
            if used == 1 and p[3] == "no" and NEGATION[lang] then
                local sep, nxt = parts[i + 1], parts[i + 2]
                if sep and nxt and nxt[2] and sep[1]:find("^%s+$") then trans = NEGATION[lang] end
            end

            if trans ~= nil then
                hits = hits + used
                words = words + used
                if trans == "" then
                    skipSpace = true
                    -- quita el espacio anterior si la palabra omitida iba al final
                else
                    out[#out + 1] = trans
                    skipSpace = false
                end
                i = i + 2 * used - 1
            else
                words = words + 1
                out[#out + 1] = p[1]
                skipSpace = false
                i = i + 1
            end
        end
    end

    if hits == 0 then return nil, 0, words end

    local result = table.concat(out)
    local idx = 0
    result = result:gsub("\1", function() idx = idx + 1; return saved[idx] end)
    result = result:gsub("  +", " "):match("^%s*(.-)%s*$")
    return prefix .. result, hits, words
end

------------------------------------------------------------------------
-- Botones junto a la caja de chat
------------------------------------------------------------------------
local container, buttons, activeEditBox = nil, {}, nil

local function EditBoxOf()
    local eb = ChatEdit_GetActiveWindow and ChatEdit_GetActiveWindow()
    if eb and eb:IsShown() then return eb end
    if activeEditBox and activeEditBox:IsShown() then return activeEditBox end
    return nil
end

-- Envío estándar de la caja de chat del juego: como pulsar Intro (el juego decide canal,
-- destinatario, historial...).
local function SendChatEditBox(eb)
    if ChatEdit_OnEnterPressed then
        ChatEdit_OnEnterPressed(eb)
    else
        ChatEdit_SendText(eb, 1)
        ChatEdit_DeactivateChat(eb)
    end
end

-- Lógica común de un clic en RU/EN sobre CUALQUIER caja de texto (la del chat del juego,
-- la de WIM...). send(eb) envía el contenido de la caja.
--   clic izq.: traduce dentro de la caja · clic der.: traduce y envía · Mayús+clic: deshace
function Outgoing:HandleClick(eb, lang, mouse, send)
    if not eb then return end

    if IsShiftKeyDown() then
        -- solo si la caja sigue con nuestra traducción (no pisa algo nuevo que hayas escrito)
        if eb.ruenOriginal and eb:GetText() == eb.ruenTranslated then
            eb:SetText(eb.ruenOriginal)
        end
        eb.ruenOriginal, eb.ruenTranslated = nil, nil
        eb:SetFocus()
        return
    end

    local text = eb:GetText()
    if not text or text:match("^%s*$") then
        ns:Print(L["OUT_EMPTY"]); eb:SetFocus(); return
    end

    local result = Outgoing:Translate(text, lang)
    if not result then
        ns:Print(L["OUT_NONE"]); eb:SetFocus(); return
    end

    eb.ruenOriginal, eb.ruenTranslated = text, result
    eb:SetText(result)
    if mouse == "RightButton" and send then
        send(eb)
        eb.ruenOriginal = nil
    else
        eb:SetFocus()
        eb:SetCursorPosition(#result)
    end
end

-- Colores de los botones RU/EN: borde y texto blancos sobre fondo oscuro opaco, para que
-- se distingan bien encima de cualquier chat. Al pasar el ratón: borde y texto celestes.
local BTN_BG       = { 0.05, 0.06, 0.08, 1 }
local BTN_BG_HOVER = { 0.10, 0.20, 0.28, 1 }
local BTN_BORDER   = { 1, 1, 1, 1 }
local ACCENT       = { 0.40, 0.80, 1.00, 1 }
local FLAT = {
    bgFile = "Interface\\Buttons\\WHITE8X8",
    edgeFile = "Interface\\Buttons\\WHITE8X8",
    edgeSize = 1,
    insets = { left = 1, right = 1, top = 1, bottom = 1 },
}

local function Paint(f, bg, border)
    f:SetBackdropColor(bg[1], bg[2], bg[3], bg[4])
    f:SetBackdropBorderColor(border[1], border[2], border[3], border[4])
end

-- Aplica el estilo de los botones (borde blanco) a un botón ya creado. `label` es el texto
-- ("RU"); si es nil se espera que el botón lleve su propio icono.
function Outgoing:StyleButton(b, label, tipFunc)
    b:SetBackdrop(FLAT)
    Paint(b, BTN_BG, BTN_BORDER)
    if label then
        local fs = b.label or b:CreateFontString(nil, "OVERLAY", "GameFontHighlight")
        fs:SetPoint("CENTER", b, "CENTER", 0, 0)
        fs:SetText(label)
        fs:SetTextColor(1, 1, 1)
        b.label = fs
    end
    b:SetScript("OnEnter", function(self)
        Paint(self, BTN_BG_HOVER, ACCENT)
        if self.label then self.label:SetTextColor(ACCENT[1], ACCENT[2], ACCENT[3]) end
        if tipFunc then tipFunc(self) end
    end)
    b:SetScript("OnLeave", function(self)
        Paint(self, BTN_BG, BTN_BORDER)
        if self.label then self.label:SetTextColor(1, 1, 1) end
        GameTooltip:Hide()
    end)
end

function Outgoing:ShowTooltip(owner, lang)
    GameTooltip:SetOwner(owner, "ANCHOR_TOP")
    GameTooltip:SetText(L["OUT_TIP_TITLE_" .. lang], 0.4, 0.8, 1)
    GameTooltip:AddLine(L["OUT_TIP_LEFT"], 0.9, 0.9, 0.9)
    GameTooltip:AddLine(L["OUT_TIP_RIGHT"], 0.9, 0.9, 0.9)
    GameTooltip:AddLine(L["OUT_TIP_SHIFT"], 0.9, 0.9, 0.9)
    GameTooltip:AddLine(L["OUT_TIP_NOTE"], 0.6, 0.62, 0.68, true)
    GameTooltip:Show()
end

-- Crea un botón RU/EN para la caja que devuelva getEditBox(); send(eb) envía.
function Outgoing:CreateButton(parent, lang, getEditBox, send)
    local b = CreateFrame("Button", nil, parent)
    b:SetWidth(34); b:SetHeight(22)
    b.lang = lang
    b:RegisterForClicks("LeftButtonUp", "RightButtonUp")
    self:StyleButton(b, lang:upper(), function(btn) Outgoing:ShowTooltip(btn, lang) end)
    b:SetScript("OnClick", function(btn, mouse)
        Outgoing:HandleClick(getEditBox(btn), lang, mouse, send)
    end)
    return b
end

local function BuildButtons()
    container = CreateFrame("Frame", "RuEnOutgoingButtons", UIParent)
    container:SetHeight(22)
    container:SetFrameStrata("DIALOG")
    container:Hide()
    for _, lang in ipairs(Outgoing.LANGS) do
        buttons[lang] = Outgoing:CreateButton(container, lang, EditBoxOf, SendChatEditBox)
    end
end

-- Coloca los botones visibles a la derecha de la caja de chat (o encima, si no caben).
local function Layout(eb)
    local o = ns.db.outgoing
    local x, shown = 0, 0
    for _, lang in ipairs(Outgoing.LANGS) do
        local b = buttons[lang]
        b:ClearAllPoints()
        if o[lang] then
            b:SetPoint("LEFT", container, "LEFT", x, 0)
            b:Show()
            x = x + 38
            shown = shown + 1
        else
            b:Hide()
        end
    end
    if shown == 0 then container:Hide(); return end
    container:SetWidth(x - 4)

    container:ClearAllPoints()
    local right, screen = eb:GetRight(), UIParent:GetRight()
    if right and screen and (right * eb:GetEffectiveScale() / UIParent:GetEffectiveScale()) + x + 8 > screen then
        container:SetPoint("BOTTOMRIGHT", eb, "TOPRIGHT", -4, 2)    -- no cabe a la derecha
    else
        container:SetPoint("LEFT", eb, "RIGHT", 4, 0)
    end
    container:Show()
end

function Outgoing:Attach(eb)
    if not ns.db or not ns.db.enabled or not ns.db.outgoing.buttons or not eb then
        if container then container:Hide() end
        return
    end
    if not container then BuildButtons() end
    activeEditBox = eb
    Layout(eb)
end

local callbacks = {}

function Outgoing:Refresh()
    local eb = EditBoxOf()
    if eb then self:Attach(eb) elseif container then container:Hide() end
    for _, fn in ipairs(callbacks) do pcall(fn) end      -- otros addons (WIM) se actualizan
end

local hooked = false
function Outgoing:Hook()
    if hooked then return end
    hooked = true
    hooksecurefunc("ChatEdit_ActivateChat", function(eb) Outgoing:Attach(eb) end)
    hooksecurefunc("ChatEdit_DeactivateChat", function(eb)
        if container and (eb == activeEditBox or not EditBoxOf()) then container:Hide() end
        if eb then eb.ruenOriginal = nil end
    end)
end

------------------------------------------------------------------------
-- Comandos
------------------------------------------------------------------------
local commands = ns.commands

-- /ret out <ru|en> <texto>  -> muestra (solo a ti) cómo quedaría la traducción
function commands.out(args)
    local lang, text = args:match("^(%S+)%s+(.+)$")
    lang = lang and lang:lower()
    if not lang or not OVERRIDES[lang] then ns:Print(L["OUT_USAGE"]); return end
    local result, hits, words = Outgoing:Translate(text, lang)
    if not result then ns:Print(L["OUT_NONE"]); return end
    ns:Print(("[ES>%s] %s"):format(lang:upper(), result))
    ns:Print(L["OUT_COVERAGE"]:format(hits, words))
end

-- /ret buttons [on|off]  -> botones RU/EN junto a la caja de chat
function commands.buttons(args)
    local state = ns.ParseBool(args:match("^(%S+)"))
    if state == nil then state = not ns.db.outgoing.buttons end
    ns.db.outgoing.buttons = state
    Outgoing:Refresh()
    if ns.RefreshOptions then ns:RefreshOptions() end
    ns:Print(L["OUT_BUTTONS_SET"]:format(ns.YesNo(state)))
end

------------------------------------------------------------------------
-- API pública (v1.1.0.1) para otros addons, p. ej. WIM: botones RU/EN en sus ventanas.
--   local api = RuEnTranslatorAPI
--   api.CreateButton(parent, "ru", function() return miCaja end, function(eb) enviar(eb) end)
--   api.ButtonShown("ru")       -> ¿el usuario quiere ver ese botón? (pestaña Escribir)
--   api.RegisterCallback(fn)    -> fn() cuando cambian esos ajustes
--   api.StyleButton(b, texto, tooltipFunc) -> mismo aspecto (borde blanco) para otros botones
------------------------------------------------------------------------
RuEnTranslatorAPI = {
    version = ns.version,
    LANGS = Outgoing.LANGS,
    Translate = function(text, lang) return Outgoing:Translate(text, lang) end,
    HandleClick = function(eb, lang, mouse, send) return Outgoing:HandleClick(eb, lang, mouse, send) end,
    CreateButton = function(parent, lang, getEditBox, send) return Outgoing:CreateButton(parent, lang, getEditBox, send) end,
    StyleButton = function(b, label, tipFunc) return Outgoing:StyleButton(b, label, tipFunc) end,
    ButtonShown = function(lang)
        local db = ns.db
        return db and db.enabled and db.outgoing.buttons and db.outgoing[lang] and true or false
    end,
    RegisterCallback = function(fn) if type(fn) == "function" then callbacks[#callbacks + 1] = fn end end,
    Print = function(msg) ns:Print(msg) end,
}
