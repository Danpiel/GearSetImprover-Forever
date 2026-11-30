-- ============================================================
-- LibForeverItemData-1.0
-- WoW Forever item data from Wowhead (wowhead.com/forever): item sets with
-- their bonuses, and trinkets with their Equip / Use / Chance-on-hit
-- effects. Names and effect texts in English, German and Russian; effects
-- read into stats (the keys below) where the text allows it.
--
-- Self-contained: needs only LibStub. Data files (Data\*.lua) are generated
-- by tools\forever-data (Node.js) and fill lib.Sets and lib.Trinkets.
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
--   lib:GetTrinket(itemID)                   -> entry or nil
--   lib:GetTrinketStats(itemID [, opts])     -> { stat = value }: Equip stats
--                                               plus Use and proc effects as
--                                               their average over time
--   lib:GetText(textTable [, locale])        -> the text in the locale
--   lib.DATA_DATE, lib.LOCALES
--
-- An entry's texts are { enUS = ..., deDE = ..., ruRU = ... }.
-- Trinket effects: { kind = "equip"|"use"|"proc", stats = {...},
--   duration = sec, cooldown = sec, chance = %, ppm = n, text = {...} }
-- ============================================================

local MAJOR, MINOR = "LibForeverItemData-1.0", 1
local lib = LibStub:NewLibrary(MAJOR, MINOR)
if not lib then return end

lib.Sets = lib.Sets or {}
lib.Trinkets = lib.Trinkets or {}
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

-- ------------------------------------------------------------
-- Trinkets
-- ------------------------------------------------------------
function lib:GetTrinket(itemID)
    return self.Trinkets[tonumber(itemID) or 0]
end

-- Defaults for averaging; a caller can pass its own in opts.
lib.DEFAULTS = {
    -- uptime factor applied on top of duration / cooldown for Use effects
    -- (the player does not always press it on cooldown)
    useEfficiency = 0.9,
    -- events per minute that can trigger "chance on hit / on spellcast /
    -- when struck" effects without a PPM
    hitsPerMinute = 30,
    castsPerMinute = 20,
    struckPerMinute = 30,
    -- a proc without a duration (an instant effect) counts this many seconds
    instantSeconds = 1,
}

-- Average share of time an effect is up, 0..1
function lib:Uptime(effect, opts)
    opts = opts or {}
    local d = self.DEFAULTS
    local duration = effect.duration or opts.instantSeconds or d.instantSeconds
    if effect.kind == "use" then
        local cd = effect.cooldown
        if not cd or cd <= 0 then return 0 end
        return math.min(1, duration / cd) * (opts.useEfficiency or d.useEfficiency)
    end
    if effect.kind == "proc" then
        local perMin
        if effect.ppm then
            perMin = effect.ppm
        else
            local rate = (effect.trigger == "cast" and (opts.castsPerMinute or d.castsPerMinute))
                or (effect.trigger == "struck" and (opts.struckPerMinute or d.struckPerMinute))
                or (opts.hitsPerMinute or d.hitsPerMinute)
            perMin = rate * (effect.chance or 0) / 100
        end
        if perMin <= 0 then return 0 end
        -- with an internal cooldown at most one proc per (duration + icd)
        local interval = 60 / perMin
        if effect.icd and effect.icd > interval then interval = effect.icd end
        return math.min(1, duration / (interval + duration))
    end
    return 1
end

function lib:GetTrinketStats(itemID, opts)
    local out = {}
    local t = self:GetTrinket(itemID)
    if not (t and t.effects) then return out end
    for _, e in ipairs(t.effects) do
        if e.stats then
            if e.kind == "equip" then
                AddStats(out, e.stats)
            else
                AddStats(out, e.stats, self:Uptime(e, opts))
            end
        end
    end
    return out
end
