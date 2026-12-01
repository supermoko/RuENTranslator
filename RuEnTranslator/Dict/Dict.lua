--[[
    RuEnTranslator - Dict\Dict.lua  (FASE 3: motor de diccionarios)

    Guarda los diccionarios por idioma de origen:
        ns.Dict.data[lang] = { words = {}, stems = {}, count = N }

      words : clave normalizada (palabra o frase de hasta 4 palabras) -> traducción
      stems : raíces (para ruso, que tiene muchas declinaciones) -> traducción

    FORMATO de las listas de texto (Dict:LoadString):
        # comentario
        origen = traducción            palabra o frase exacta
        raíz* = traducción             el asterisco final = raíz (stem): coincide con
                                       el inicio de la palabra (hasta 3 letras de más)
        origen =                       traducción vacía = la palabra se elimina

    Normalización de claves: minúsculas (incluye cirílico y letras con tilde: Ã -> ã),
    "ё" -> "е", espacios colapsados. Así "Привет", "ПРИВЕТ" y "привет" son la misma clave.

    v1.1.0.0: idioma "pt" (portugués) y diccionario INVERSO (español -> idioma) que usa
    Outgoing.lua para traducir lo que escribes. El inverso se arma al cargar: para cada
    traducción gana la PRIMERA entrada que la produce (por eso en ru.lua / en.lua la forma
    más habitual va primero: "привет = hola" antes que "приветик = hola").

    Para ampliar:
      - editar Dict\ru.lua / Dict\en.lua / Dict\pt.lua / Dict\Custom.lua (una línea por entrada), o
      - en el juego:  /ret add ru привет = hola
]]

local ADDON_NAME, ns = ...

-- firstWords / maxPhrase aceleran la búsqueda de frases: solo se prueban las posiciones
-- cuya primera palabra abre alguna frase, y nunca más palabras que la frase más larga.
-- rev / revMax: diccionario inverso (español sin tildes -> palabra original) y nº máximo
-- de palabras de una clave inversa.
local function NewLang()
    return { words = {}, stems = {}, count = 0, firstWords = {}, maxPhrase = 1, rev = {}, revMax = 1 }
end

local Dict = {
    data = { ru = NewLang(), en = NewLang(), pt = NewLang() },
}
ns.Dict = Dict

------------------------------------------------------------------------
-- Normalización (string.lower no entiende UTF-8, así que el cirílico se
-- convierte a mano: А-П = D0 90-9F -> D0 B0-BF ; Р-Я = D0 A0-AF -> D1 80-8F)
------------------------------------------------------------------------
-- Minúsculas ASCII con una tabla fija. string.lower() y las clases %u/%w dependen de la
-- configuración regional del proceso: con una regional Latin-1 convertirían los bytes UTF-8
-- del cirílico (0xD0 -> 0xF0) y "Ищу" dejaría de coincidir con "ищу".
local ASCII_LOWER = {}
for b = 65, 90 do ASCII_LOWER[string.char(b)] = string.char(b + 32) end

local function Lower(s)
    s = s:gsub("[A-Z]", ASCII_LOWER)
    s = s:gsub("\226\128\153", "'")                      -- apóstrofo tipográfico
    s = s:gsub("\208([\144-\159])", function(c) return "\208" .. string.char(c:byte() + 32) end)
    s = s:gsub("\208([\160-\175])", function(c) return "\209" .. string.char(c:byte() - 32) end)
    s = s:gsub("\208\129", "\209\145")                   -- Ё -> ё
    s = s:gsub("\209\145", "\208\181")                   -- ё -> е
    -- Latinas con tilde (portugués/español): À-Þ = C3 80-9E -> C3 A0-BE (salvo × = C3 97)
    s = s:gsub("\195([\128-\158])", function(c)
        local b = c:byte()
        if b == 151 then return "\195" .. c end
        return "\195" .. string.char(b + 32)
    end)
    return s
end

-- Quita tildes y cedilla (á->a, ã->a, ç->c, ñ->n...). Espera texto ya en minúsculas.
local UNACCENT = {}
for b, plain in pairs({ [160]="a",[161]="a",[162]="a",[163]="a",[164]="a",[167]="c",
        [168]="e",[169]="e",[170]="e",[171]="e",[172]="i",[173]="i",[174]="i",[175]="i",
        [177]="n",[178]="o",[179]="o",[180]="o",[181]="o",[182]="o",
        [185]="u",[186]="u",[187]="u",[188]="u" }) do
    UNACCENT["\195" .. string.char(b)] = plain
end
local function StripAccents(s)
    return (s:gsub("\195[\160-\188]", UNACCENT))
end

local function Normalize(s)
    s = Lower(s)
    s = s:gsub("%s+", " ")
    s = s:gsub("^ ", "")
    s = s:gsub(" $", "")
    return s
end

-- Clave del diccionario inverso: minúsculas, sin tildes, sin signos ni paréntesis.
-- "¿Busco más jugadores (LFM)?" -> "busco mas jugadores"
local function RevKey(s)
    s = Lower(s)
    s = s:gsub("%b()", " ")
    s = s:gsub("\194[\161\191]", " ")                   -- ¡ ¿
    s = StripAccents(s)
    s = s:gsub("[%.,;:!%?\"]", " ")
    s = s:gsub("%s+", " ")
    return (s:match("^%s*(.-)%s*$"))
end

Dict.Lower        = Lower
Dict.Normalize    = Normalize
Dict.StripAccents = StripAccents
Dict.RevKey       = RevKey

-- Registra "traducción -> origen" en el inverso (gana la primera). Varias traducciones
-- separadas por "/" ("estás engañando / mienten") se registran por separado.
local function AddReverse(d, key, dst)
    if not dst or dst == "" then return end
    for alt in dst:gmatch("[^/]+") do
        local rk = RevKey(alt)
        if rk ~= "" and d.rev[rk] == nil then
            local n = 1
            for _ in rk:gmatch(" ") do n = n + 1 end
            if n <= 6 then
                d.rev[rk] = key
                if n > d.revMax then d.revMax = n end
            end
        end
    end
end

------------------------------------------------------------------------
-- Altas y bajas
------------------------------------------------------------------------
local function InvalidateCache()
    if ns.Translator and ns.Translator.ClearCache then ns.Translator:ClearCache() end
end

-- Añade (o sobrescribe) una entrada. Devuelve true si se guardó.
function Dict:Add(lang, src, dst)
    local d = self.data[lang]
    if not d or type(src) ~= "string" then return false end

    local isStem = src:sub(-1) == "*"
    if isStem then src = src:sub(1, -2) end

    local key = Normalize(src)
    if key == "" then return false end

    local tbl = isStem and d.stems or d.words
    if tbl[key] == nil then d.count = d.count + 1 end
    tbl[key] = dst or ""

    if not isStem and key:find(" ", 1, true) then       -- frase de varias palabras
        local n = 0
        for _ in key:gmatch("%S+") do n = n + 1 end
        if n > d.maxPhrase then d.maxPhrase = n end
        d.firstWords[key:match("^%S+")] = true
    end

    if not isStem then AddReverse(d, key, dst) end

    InvalidateCache()
    return true
end

-- Elimina una entrada del diccionario en memoria. Devuelve true si existía.
function Dict:Remove(lang, src)
    local d = self.data[lang]
    if not d or type(src) ~= "string" then return false end

    local isStem = src:sub(-1) == "*"
    if isStem then src = src:sub(1, -2) end

    local key = Normalize(src)
    local tbl = isStem and d.stems or d.words
    if tbl[key] == nil then return false end

    tbl[key] = nil
    d.count = d.count - 1
    InvalidateCache()
    return true
end

-- Carga un bloque de texto con líneas "origen = traducción".
function Dict:LoadString(lang, str)
    for line in str:gmatch("[^\r\n]+") do
        line = line:match("^%s*(.-)%s*$")
        if line ~= "" and line:sub(1, 1) ~= "#" then
            local src, dst = line:match("^(.-)%s*=%s*(.-)$")
            if src and src ~= "" then self:Add(lang, src, dst) end
        end
    end
end

-- Entradas del usuario guardadas en SavedVariables (ns.db.userDict). Se cargan
-- después de las incluidas, por lo que tienen prioridad sobre ellas.
function Dict:LoadUser()
    local u = ns.db and ns.db.userDict
    if type(u) ~= "table" then return end
    for lang, entries in pairs(u) do
        if type(entries) == "table" then
            for src, dst in pairs(entries) do
                self:Add(lang, src, dst)
            end
        end
    end
end
