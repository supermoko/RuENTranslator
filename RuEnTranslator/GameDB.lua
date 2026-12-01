--[[
    RuEnTranslator - GameDB.lua  (v1.0.0.4: nombres oficiales del cliente del juego)

    Los enlaces [Nombre] llevan dentro el ID del objeto, hechizo, logro, mazmorra...
    El cliente del juego conoce el nombre oficial de ese ID en SU idioma. Si el cliente
    está en español (esES o esMX) se usa ese nombre: es exacto y no depende del diccionario.

    Orden de búsqueda para cada enlace:
      1. API específica del tipo (GetItemInfo, GetSpellInfo, GetAchievementInfo,
         GetCurrencyInfo, Diario de encuentros, mascotas de duelo...).
      2. Tooltip oculto con SetHyperlink (misiones, bloqueos de banda, talentos, glifos...).
      3. Diccionario (respaldo, lo hace Translator.lua).

    Además, cada nombre resuelto se recuerda (original -> español) en ns.db.linkNames,
    para traducir también los corchetes ESCRITOS A MANO, sin enlace, por ejemplo
    "LFM [Siege of Orgrimmar]" después de haber visto ese enlace una vez.
]]

local ADDON_NAME, ns = ...
local L = ns.L

local GameDB = {}
ns.GameDB = GameDB

local SPANISH_CLIENT = { esES = true, esMX = true }
local LEARN_LIMIT    = 2000   -- nombres aprendidos guardados como máximo
local RESOLVED_LIMIT = 1000   -- caché en memoria de enlaces ya resueltos

local resolved, resolvedSize = {}, 0   -- datos del enlace -> nombre oficial
local tries = {}                           -- datos del enlace -> intentos fallidos (ver MAX_TRIES)
local MAX_TRIES = 3                        -- tras estos intentos un dato pendiente se da por perdido
local learnedCount                     -- nº de entradas en ns.db.linkNames (se calcula al usarlo)

------------------------------------------------------------------------
-- Estado
------------------------------------------------------------------------
function GameDB:IsSpanishClient()
    return SPANISH_CLIENT[GetLocale()] and true or false
end

-- ¿Se consulta la base de datos del juego? (cliente en español + opción activa)
function GameDB:IsEnabled()
    return self:IsSpanishClient() and ns.db and ns.db.useGameDB and true or false
end

local function Normalize(s) return ns.Dict.Normalize(s) end

------------------------------------------------------------------------
-- Resolución por tipo de enlace
------------------------------------------------------------------------
-- "item:1234:0:0..." -> { "item", "1234", "0", "0", ... }
local function Split(data)
    local t = {}
    for v in (data .. ":"):gmatch("([^:]*):") do t[#t + 1] = v end
    return t
end

local function SpellName(id)
    id = tonumber(id)
    if id then return (GetSpellInfo(id)) end
end

-- Cada función recibe los campos del enlace y devuelve nombre[, pendiente].
-- "pendiente" = el dato existe pero el cliente aún no lo tiene en caché.
local resolvers = {
    item = function(a)
        local id = tonumber(a[2])
        if not id then return nil end
        local name = GetItemInfo(id)
        if name then return name end
        return nil, true
    end,
    spell   = function(a) return SpellName(a[2]) end,
    enchant = function(a) return SpellName(a[2]) end,
    trade   = function(a) return SpellName(a[3]) end,      -- trade:GUID:hechizo:habilidad
    achievement = function(a)
        local id = tonumber(a[2])
        if not id or not GetAchievementInfo then return nil end
        local _, name = GetAchievementInfo(id)
        return name
    end,
    currency = function(a)
        local id = tonumber(a[2])
        if not id or not GetCurrencyInfo then return nil end
        return (GetCurrencyInfo(id))
    end,
    battlepet = function(a)
        local id = tonumber(a[2])
        if id and C_PetJournal and C_PetJournal.GetPetInfoBySpeciesID then
            return (C_PetJournal.GetPetInfoBySpeciesID(id))
        end
    end,
    battlePetAbil = function(a)
        local id = tonumber(a[2])
        if id and C_PetBattles and C_PetBattles.GetAbilityInfoByID then
            local _, name = C_PetBattles.GetAbilityInfoByID(id)
            return name
        end
    end,
    journal = function(a)                                   -- journal:tipo:id:dificultad
        local kind, id = tonumber(a[2]), tonumber(a[3])
        if not id then return nil end
        if kind == 0 and EJ_GetInstanceInfo  then return (EJ_GetInstanceInfo(id))  end
        if kind == 1 and EJ_GetEncounterInfo then return (EJ_GetEncounterInfo(id)) end
        if kind == 2 and EJ_GetSectionInfo   then return (EJ_GetSectionInfo(id))   end
    end,
}

-- Tipos que el tooltip estándar no sabe mostrar.
local NO_TOOLTIP = { battlepet = true, battlePetAbil = true, journal = true }
-- Tipos cuyo nombre puede no estar en caché todavía (el servidor lo envía después).
local MAY_BE_PENDING = { item = true, quest = true }

-- Tooltip oculto: la primera línea es el nombre oficial en el idioma del cliente.
local tip
local function TooltipName(data)
    if not tip then
        tip = CreateFrame("GameTooltip", "RuEnTranslatorScanTip", UIParent, "GameTooltipTemplate")
    end
    tip:SetOwner(UIParent, "ANCHOR_NONE")
    tip:ClearLines()
    local text
    if pcall(tip.SetHyperlink, tip, data) then
        local fs = _G["RuEnTranslatorScanTipTextLeft1"]
        text = fs and fs:GetText()
    end
    tip:Hide()
    if not text or text == "" or text == RETRIEVING_ITEM_INFO then return nil end
    return text
end

------------------------------------------------------------------------
-- API pública
------------------------------------------------------------------------
-- data: parte interna del enlace (lo que va entre |H y |h), p. ej. "item:12345:0:0..."
-- shownName: el texto visible original (para aprender original -> español).
-- Devuelve nombre oficial | nil, pendiente.
function GameDB:Resolve(data, shownName)
    if not self:IsEnabled() or type(data) ~= "string" then return nil end

    local cached = resolved[data]
    if cached then return cached end

    local a = Split(data)
    local ltype = a[1]
    local name, pending

    local fn = resolvers[ltype]
    if fn then
        local ok, n, p = pcall(fn, a)
        if ok then name, pending = n, p end
    end
    if not name and not NO_TOOLTIP[ltype] then
        name = TooltipName(data)     -- de paso, pide el dato al servidor si faltaba
        if not name and MAY_BE_PENDING[ltype] then pending = true end

        -- Un enlace con un ID inexistente (o que el servidor nunca devuelve) quedaría
        -- "pendiente" para siempre: nunca se cachearía y cada repetición del spam repetiría todo.
        if pending then
            local n = (tries[data] or 0) + 1
            if n >= MAX_TRIES then
                pending = nil
                tries[data] = nil
            else
                tries[data] = n
            end
        end
    end

    if type(name) == "string" and name ~= "" then
        if resolvedSize >= RESOLVED_LIMIT then resolved, resolvedSize = {}, 0 end
        resolved[data] = name
        resolvedSize = resolvedSize + 1
        self:Learn(shownName, name)
        return name
    end
    return nil, pending
end

local function CountLearned()
    if learnedCount then return learnedCount end
    local n = 0
    for _ in pairs(ns.db.linkNames or {}) do n = n + 1 end
    learnedCount = n
    return n
end

function GameDB:LearnedCount()
    if not ns.db then return 0 end
    return CountLearned()
end

-- Recuerda original -> nombre oficial (para corchetes escritos a mano).
function GameDB:Learn(original, localized)
    local t = ns.db and ns.db.linkNames
    if type(t) ~= "table" or type(original) ~= "string" or original == "" then return end
    local key = Normalize(original)
    if key == "" or key == Normalize(localized) then return end   -- ya estaba en español
    if t[key] == nil then
        if CountLearned() >= LEARN_LIMIT then return end
        learnedCount = learnedCount + 1
    end
    t[key] = localized
end

-- Nombre oficial aprendido para un texto entre corchetes sin enlace, o nil.
function GameDB:LookupLearned(name)
    local db = ns.db
    if not db or not db.useGameDB or type(db.linkNames) ~= "table" then return nil end
    return db.linkNames[Normalize(name)]
end

function GameDB:Clear()
    resolved, resolvedSize = {}, 0
    if ns.db then ns.db.linkNames = {} end
    learnedCount = 0
end

function GameDB:ClearSession()
    resolved, resolvedSize = {}, 0
end

------------------------------------------------------------------------
-- Comando: /ret gamedb <on|off|clear>
------------------------------------------------------------------------
local commands = ns.commands

function commands.gamedb(args)
    local first = args:match("^(%S+)")
    first = first and first:lower()

    if first == "clear" then
        GameDB:Clear()
        if ns.Translator then ns.Translator:ClearCache() end
        ns:Print(L["GAMEDB_CLEARED"])
        return
    end

    local state = ns.ParseBool(first)
    if state == nil then state = not ns.db.useGameDB end
    ns.db.useGameDB = state
    GameDB:ClearSession()
    if ns.Translator then ns.Translator:ClearCache() end
    if ns.RefreshOptions then ns:RefreshOptions() end
    ns:Print(L["GAMEDB_SET"]:format(ns.YesNo(state)))
    if state and not GameDB:IsSpanishClient() then
        ns:Print(L["GAMEDB_NOCLIENT"]:format(GetLocale()))
    end
end
