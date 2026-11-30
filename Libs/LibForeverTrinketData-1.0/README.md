# LibForeverTrinketData-1.0

Every WoW Forever trinket with its Equip, Use and proc effects, as a
standalone library. Mechanics and stat values (durations, cooldowns, proc
chance, PPM, internal cooldowns) come from wowsims/forever (MIT); names and
effect texts in English, German and Russian from Wowhead (wowhead.com/forever).
Effects the sim does not model as stats are read from the text where possible.
Percent, class and pet effects whose text gives no number carry hand-set
estimates from `tools/forever-data/manual.js`, keyed by item ID. All data is
keyed by item ID, so it reads the same in every client language.

## Use in another addon

```
Libs\LibStub\LibStub.lua
Libs\LibForeverTrinketData-1.0\LibForeverTrinketData-1.0.xml
```

```lua
local LFTD = LibStub("LibForeverTrinketData-1.0")
local name  = LFTD:GetTrinketName(itemID)           -- client language, else English
local stats = LFTD:GetTrinketStats(itemID)          -- Equip + averaged Use/procs
local t     = LFTD:GetTrinket(itemID)               -- raw entry with every effect
local rates = LFTD:GetTrinketEffectRates(itemID)    -- damage, heal, mana ... per second
-- averaging assumptions can be overridden per call; class = "MAGE" drops the
-- Use/proc part of other classes' class trinkets:
LFTD:GetTrinketStats(itemID, { hitsPerMinute = 40, useEfficiency = 1, class = "MAGE" })
```

API and data layout: see the header of `LibForeverTrinketData-1.0.lua`.

## Updating the data

In the addon's `tools/forever-data`:

```
node fetch.js items trinket-ids.txt
node build.js --report
```

`wowsims-trinkets.json` is the trinket part of wowsims/forever's
`assets/database/db.json`; refresh it from a newer checkout when the sim
updates.
