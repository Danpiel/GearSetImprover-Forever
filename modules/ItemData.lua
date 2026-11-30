-- ============================================================
-- GearSetImprover - ItemData.lua (WoW Forever)
-- One place that knows whether the client has an item's data.
--
-- The client loads item data on demand: an item in the bank, in an Equipment
-- Set or in a catalog list may have none yet. Scoring such an item reads empty
-- stats, and a sum that includes it (a setup, a set, the gear worn) comes out
-- too low; kept in a cache, that wrong number made every item for the slot
-- look like an upgrade. So every score asks IsReady first: an item without
-- data is requested and remembered, nothing built from it is cached, and once
-- its data arrives GSI's caches are reset and open tooltips drawn anew.
-- ============================================================

GSI_ItemData = GSI_ItemData or {}
local D = GSI_ItemData

local GetItemInfo = (C_Item and C_Item.GetItemInfo) or _G.GetItemInfo or function() return nil end

local pending = {}      -- itemID -> true while the client loads it
local pendingCount = 0

local function ItemID(linkOrID)
    if type(linkOrID) == "number" then return linkOrID end
    if type(linkOrID) == "string" then return tonumber(linkOrID:match("item:(%d+)")) end
    return nil
end

-- true when the client has the item's data; else asks for it and returns false
function D:IsReady(linkOrID)
    if not linkOrID then return false end
    if GetItemInfo(linkOrID) then return true end
    local id = ItemID(linkOrID)
    if id and not pending[id] then
        pending[id] = true
        pendingCount = pendingCount + 1
        if C_Item and C_Item.RequestLoadItemDataByID then pcall(C_Item.RequestLoadItemDataByID, id) end
    end
    return false
end

-- true while some item GSI asked for has not arrived: results are not to be cached
function D:HasPending()
    return pendingCount > 0
end

-- Data arrived: everything built without it is computed again (once for a burst of arrivals)
local resetQueued = false
local function ResetScores()
    resetQueued = false
    if GSI_OptimizationEngine and GSI_OptimizationEngine.ResetCache then
        pcall(GSI_OptimizationEngine.ResetCache, GSI_OptimizationEngine) -- resets CompareEngine too
    end
    if GSI_TooltipCache and GSI_TooltipCache.Invalidate then pcall(GSI_TooltipCache.Invalidate, GSI_TooltipCache) end
    if GSI_TooltipHook and GSI_TooltipHook.RefreshShownTooltips then
        pcall(GSI_TooltipHook.RefreshShownTooltips, GSI_TooltipHook)
    end
    -- a Best Available scan may have judged the bags without it
    if GSI_UI and GSI_UI.lastScanned and GSI_UI.MarkScanStale then pcall(GSI_UI.MarkScanStale, GSI_UI) end
end

local ev = CreateFrame("Frame")
ev:RegisterEvent("GET_ITEM_INFO_RECEIVED")
ev:SetScript("OnEvent", function(_, _, itemID)
    itemID = tonumber(itemID)
    if not itemID or not pending[itemID] then return end
    pending[itemID] = nil
    pendingCount = math.max(0, pendingCount - 1)
    if not resetQueued then
        resetQueued = true
        C_Timer.After(0.25, ResetScores)
    end
end)
