--[[
    RuEnTranslator - Detect.lua  (FASE 2: detección de idioma)

    ns.Detect:Guess(texto) -> "ru" | "en" | "pt" | "es" | nil

    Método (rápido, sin librerías):
      1. Limpia el texto: colores, enlaces de objetos/hechizos, iconos {rt1}, URLs.
      2. Cuenta letras cirílicas (UTF-8: bytes iniciales 0xD0-0xD2 = \208-\210)
         y letras latinas.
      3. Si hay cirílico suficiente -> ruso.
      4. Si es latino, puntúa palabras vacías (stopwords) de inglés, español y portugués,
         más un bonus por letras propias de cada idioma (ñ ¿ ¡ = español; ã õ ç ê ô = portugués).
         El inglés exige evidencia positiva (palabra vacía inglesa o palabra del diccionario
         inglés); sin ella devuelve nil. Los empates favorecen al español (no se traduce).
      5. (v1.1.0.0) Texto con caracteres asiáticos (chino/japonés/coreano) -> nil.
]]

local ADDON_NAME, ns = ...

local Detect = {}
ns.Detect = Detect

-- Proporción mínima: el ruso gana si cirílicas >= latinas * CYR_RATIO.
-- (0.5 permite mensajes mixtos tipo "need tank для рейда").
local CYR_RATIO = 0.5

------------------------------------------------------------------------
-- Palabras vacías (en minúsculas, solo ASCII). Evitar jerga ambigua
-- (lfm, dps, tank...) porque la usan ambos idiomas.
------------------------------------------------------------------------
local EN_WORDS, ES_WORDS = {}, {}

local function Fill(set, str)
    for w in str:gmatch("%S+") do set[w] = true end
end

Fill(EN_WORDS, [[
    the and you your for with are is was were it this that these those have has had
    not what when where who why how need can could just please thanks thank pls plz
    i im ive id dont cant wont didnt we they he she will would do does did my to of
    in on at up go come wait ready sorry yes hello hi bye good nice want
    anyone someone everyone who're from about but or if so then there here
    now got get let lets let's gonna wanna
]])

Fill(ES_WORDS, [[
    el la los las un una unos unas de del que y en es por para con se lo le les su
    mi tu yo vos nos me te si pero como mas muy bien hola gracias vamos esperen espera
    listo lista ya esta estoy estamos tengo hay aqui donde cuando quiero necesito
    alguien todos todo nada quien porque pq q xq al soy eres somos son voy vas
    ayuda favor buenas buenos dale ahora sin sobre tambien
]])

-- Español con jerga de WoW: evita traducir como "inglés" mensajes como "tanq para celestiales"
Fill(ES_WORDS, [[
    busco necesito necesitamos falta faltan banda hermandad mazmorra tanque tanq sanador
    sanadores dps gracias saludos quien quiere quieres puedo puedes pueden vengan vamos
    entra entren espero esperen aviso avisen invita invitar invitame susurra
    cuanto cuesta vendo compro cambio oro precio listos listo hacer hacemos
    hoy manana noche tarde dia jefe jefes cae caen botin tirada
    cele celestiales celestial anote anota apuntame inviten
    apunta pasa lider lideres bienvenid bienvenido bienvenida
]])

-- Español y portugués que llegaban como "inglés" (tomado de mensajes reales del canal World)
Fill(ES_WORDS, [[
    ese doy ola alo plis porfa grax weno wenas holaaa suena uno vienes estas va toy quiten
    esta poco aca oscuro eso brujo portas estan nadie solo tiene asedio esperando pene verde
    perdon tres reglas maldad otra bueno para levantate quedan liberar casa avisa reinicio
    causa buscamos esperamos tankea dice ser armar mascotas estaba doma nomas pon puede uso
    nombre curen parar esa maestro mago negocio inicio gente digo alguno rol habia infectado
    sagrado maten pegar traigo volvi llegar medio usen mis farmando apunta denle paren existe
    mucho guardo caidos salio comiendo mandaron boludo lider dimos del algun regalas cuidado
    sigan tengo dime tirarron monje anda pasa isla grande arma regalan tiraron alguien haber
    colores tomo este repe rapido manda mano arme dos ahi vez ponen obvio mil enlace probare
    piensalo loco vende tesoro ver vegano rio acepta expliquenle continuamos hachas estoy
    ustedes muver calma habian asi tranqilo tranqi tranquilo nop lanzen armen lanzan calla
    muchos corra mecanicas aspecto druida pues tonces matan encerioq haganla tontin sigues
    imbecil maldito chamanes wola oigan
]])

-- Palabras españolas que también existen en el diccionario portugués (evita que "que lindo"
-- se tome por portugués).
Fill(ES_WORDS, [[
    lindo legal pega saque nunca vida tonto cinco amigos foco fase mano gente
]])

------------------------------------------------------------------------
-- Portugués (v1.1.0.0). Sin tildes: se comparan con la palabra ya sin tildes.
-- Solo palabras que NO existen en español, para no confundir los dos idiomas.
------------------------------------------------------------------------
local PT_WORDS = {}
Fill(PT_WORDS, [[
    nao voce voces vc vcs eu ele ela eles elas meu minha teu tua seu sua nosso nossa
    tem tenho temos estou estao sou somos sao foi vou vai vao pra uma umas
    sim obrigado obrigada obg valeu vlw blz beleza tmj oi bora alguem ninguem quem fala falou
    galera muito muita tambem tbm agora isso esse essa coisa raios pediu hein boa bom
    voltei olha fora irmao jogo jogar ajuda preciso precisa precisamos procuro procurando
    quero entao onde quando mais bem tudo vagas cade obrigadao pfv rs rsrs
    vamo bora indo fazendo tirar pegar dropou upar
]])

-- ¿Contiene chino/japonés/coreano? (UTF-8 de 3 bytes con inicial E4-E9)
local function HasCJK(text)
    return text:find("[\228-\233][\128-\191][\128-\191]") ~= nil
end
Detect.HasCJK = HasCJK

------------------------------------------------------------------------
-- Limpieza del texto
------------------------------------------------------------------------
local function Clean(text)
    text = text:gsub("|c%x%x%x%x%x%x%x%x", "")      -- códigos de color
    text = text:gsub("|r", "")
    -- Enlaces (objetos, hechizos...): se conserva el texto visible [Nombre] para poder
    -- detectar el idioma, y se descarta el código interno del enlace.
    text = text:gsub("|H.-|h(.-)|h", "%1")
    text = text:gsub("{[%a%d]+}", "")               -- iconos de banda {rt1}, {skull}
    text = text:gsub("[Hh][Tt][Tt][Pp][Ss]?://%S+", "")
    text = text:gsub("[Ww][Ww][Ww]%.%S+", "")
    return text
end
Detect.Clean = Clean

local function Count(text, pattern)
    local _, n = text:gsub(pattern, "")
    return n
end

------------------------------------------------------------------------
-- API pública
------------------------------------------------------------------------
-- Devuelve idioma, cirílicas, latinas (los dos últimos útiles para /ret detect).
function Detect:Guess(text)
    if type(text) ~= "string" or text == "" then return nil, 0, 0 end

    if HasCJK(text) then return nil, 0, 0 end
    text = Clean(text)
    local cyr   = Count(text, "[\208-\210][\128-\191]")
    local latin = Count(text, "[A-Za-z]")

    -- Ruso
    if cyr > 0 and cyr >= latin * CYR_RATIO then
        return "ru", cyr, latin
    end

    -- Sin letras suficientes (solo números, símbolos, "k", "x"...)
    if latin < 2 then return nil, cyr, latin end

    -- Inglés / español / portugués. El inglés necesita EVIDENCIA POSITIVA: una palabra vacía
    -- inglesa o una palabra del diccionario inglés (jerga: lfm, flex, wts...). Sin ella el
    -- mensaje no es traducible de todos modos, así que se descarta en vez de suponer "inglés".
    local Lower  = ns.Dict and ns.Dict.Lower or string.lower
    local Strip  = ns.Dict and ns.Dict.StripAccents or function(x) return x end
    local low = Lower(text):gsub("\194[\161\191]", " ")          -- ¡ ¿ fuera
    local enDict = ns.Dict and ns.Dict.data.en.words
    local ptDict = ns.Dict and ns.Dict.data.pt and ns.Dict.data.pt.words
    local en, es, pt = 0, 0, 0
    for w in low:gmatch("[a-z'\195\128-\191]+") do
        local plain = Strip(w)
        if ES_WORDS[plain] then
            es = es + 1
        elseif EN_WORDS[w] then
            en = en + 1
        elseif PT_WORDS[plain] then
            pt = pt + 2
        else
            if enDict and enDict[w] ~= nil then en = en + 1 end
            -- Diccionario portugués: solo cuenta si la traducción es distinta de la palabra
            -- (las iguales, "amigos = amigos", también son español).
            local t = ptDict and ptDict[w]
            if t and t ~= "" and Strip(Lower(t)) ~= plain then pt = pt + 1 end
        end
    end
    -- Letras propias: ñ ¿ ¡ => español ; ã õ ç ê ô â à => portugués ; á é í ó ú => ambos
    es = es + 3 * Count(low, "\195\177") + 3 * Count(text, "\194[\161\191]")
    pt = pt + 3 * Count(low, "\195[\160\162\163\167\170\180\181]")
    local shared = Count(low, "\195[\161\169\173\179\186]")
    es, pt = es + 2 * shared, pt + shared
    -- Risas: jaja (español), kkk / rsrs (portugués)
    if low:find("jaj", 1, true) then es = es + 2 end
    if low:find("kkk", 1, true) then pt = pt + 2 end
    -- "10j" / "25j" = jogadores
    if low:find("%f[%w]%d+j%f[%W]") then pt = pt + 1 end

    local best = math.max(en, es, pt)
    if best == 0 then return nil, cyr, latin end
    if es == best and es > en then return "es", cyr, latin end
    if pt == best and pt > en then return "pt", cyr, latin end
    if en > 0 then return "en", cyr, latin end
    return nil, cyr, latin
end
