# LibForeverItemData-1.0

WoW Forever item data from Wowhead (wowhead.com/forever), as a standalone
library: every item set with its bonuses, and every trinket with its Equip,
Use and Chance-on-hit effects. Names and effect texts in English, German and
Russian; effects are also read into stat tables where the text allows it.

## Use in another addon

Copy `Libs/LibStub` and `Libs/LibForeverItemData-1.0` into the addon and list
in its TOC (or include the XML):

```
Libs\LibStub\LibStub.lua
Libs\LibForeverItemData-1.0\LibForeverItemData-1.0.xml
```

```lua
local LFID = LibStub("LibForeverItemData-1.0")
local setID = select(16, C_Item.GetItemInfo(link))
local name  = LFID:GetSetName(setID)               -- client language, else English
local stats = LFID:GetSetBonusStats(setID, 4)       -- bonuses active at 4 pieces
local tstat = LFID:GetTrinketStats(itemID)          -- Equip + averaged Use/procs
```

API and data layout: see the header of `LibForeverItemData-1.0.lua`.

## Updating the data

Generated, not edited by hand. With Node.js, in the addon's
`tools/forever-data`:

```
node fetch.js sets  set-ids.txt
node fetch.js items trinket-ids.txt
node build.js --report
```

`fetch.js` asks Wowhead's tooltip service one request at a time and keeps a
cache; `build.js` writes `Data/Sets.lua` and `Data/Trinkets.lua`, and
`--report` lists the effect texts it could not read into stats.
