-- ============================================================
-- LibForeverItemData-1.0
-- WoW Forever item sets from Wowhead (wowhead.com/forever): every set with
-- its bonuses. Names and bonus texts in English, German and Russian; bonuses
-- read into stats (the keys below) where the text allows it. Trinkets are in
-- LibForeverTrinketData-1.0.
--
-- Self-contained: needs only LibStub. Data files (Data\*.lua) are generated
-- by tools\forever-data (Node.js) and fill lib.Sets.
--
-- Stat keys: Strength Agility Stamina Intellect Spirit Armor Defense Dodge
-- Parry Block BlockValue AttackPower RangedAttackPower FeralAttackPower
-- SpellPower HealingPower <School>SpellPower Hit Crit Haste MP5 HP5
-- SpellPenetration AvoidanceReduction <School>Resist ArmorPenetration
-- (percent stats in percent, Hit = 1 is 1%).
--
-- API
--   lib:GetSet(setID)                        -> entry or nil
--   lib:GetSetName(setID [, locale])         -> name in the locale (or English)
--   lib:GetSetBonusStats(setID, pieces)      -> { stat = value } of all bonuses
--                                               active with that many pieces
--   lib:GetSetBonuses(setID)                 -> { { pieces, stats, text }, ... }
--   lib:GetText(textTable [, locale])        -> the text in the locale
--   lib.DATA_DATE, lib.LOCALES
--
-- An entry's texts are { enUS = ..., deDE = ..., ruRU = ... }.
-- ============================================================

local MAJOR, MINOR = "LibForeverItemData-1.0", 1
local lib = LibStub:NewLibrary(MAJOR, MINOR)
if not lib then return end

lib.Sets = lib.Sets or {}
lib.LOCALES = { "enUS", "deDE", "ruRU" }

local function ClientLocale()
    local l = (GetLocale and GetLocale()) or "enUS"
    if l == "enGB" then return "enUS" end
    return l
end

function lib:GetText(t, locale)
    if type(t) ~= "table" then return t end
    locale = locale or ClientLocale()
    return t[locale] or t.enUS
end

-- ------------------------------------------------------------
-- Sets
-- ------------------------------------------------------------
function lib:GetSet(setID)
    return self.Sets[tonumber(setID) or 0]
end

function lib:GetSetName(setID, locale)
    local s = self:GetSet(setID)
    return s and self:GetText(s.name, locale) or nil
end

function lib:GetSetBonuses(setID)
    local s = self:GetSet(setID)
    return s and s.bonuses or nil
end

local function AddStats(into, stats, factor)
    if not stats then return into end
    factor = factor or 1
    for k, v in pairs(stats) do
        if type(v) == "number" then into[k] = (into[k] or 0) + v * factor end
    end
    return into
end
lib.AddStats = AddStats

function lib:GetSetBonusStats(setID, pieces)
    local out = {}
    local s = self:GetSet(setID)
    if not (s and s.bonuses) then return out end
    pieces = tonumber(pieces) or 0
    for _, b in ipairs(s.bonuses) do
        if b.pieces <= pieces then AddStats(out, b.stats) end
    end
    return out
end
