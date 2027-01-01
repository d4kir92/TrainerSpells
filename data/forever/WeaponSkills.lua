local _, TrainerSpells = ...
local _, _, _, tocVersion = GetBuildInfo()
local interfaceVersion = tonumber(tocVersion) or 0
local isForever = interfaceVersion >= 16000 and interfaceVersion < 20000

local function ClassSet(...)
    local set = {}
    for i = 1, select("#", ...) do
        local token = select(i, ...)
        if token then set[token] = true end
    end
    return set
end

local proficiencies = {
    {spellID = 196, cost = 1000, classes = ClassSet("WARRIOR", "PALADIN", "HUNTER", "SHAMAN", (isForever or interfaceVersion >= 30000) and "ROGUE" or nil)},
    {spellID = 197, cost = 1000, classes = ClassSet("WARRIOR", "PALADIN", "HUNTER", (isForever or interfaceVersion >= 20000) and "SHAMAN" or nil)},
    {spellID = 198, cost = 1000, classes = ClassSet("WARRIOR", "PALADIN", "ROGUE", "PRIEST", "SHAMAN", "DRUID")},
    {spellID = 199, cost = 1000, classes = ClassSet("WARRIOR", "PALADIN", "DRUID", (isForever or interfaceVersion >= 20000) and "SHAMAN" or nil)},
    {spellID = 201, cost = 1000, classes = ClassSet("WARRIOR", "PALADIN", "HUNTER", "ROGUE", "MAGE", "WARLOCK")},
    {spellID = 202, cost = 1000, classes = ClassSet("WARRIOR", "PALADIN", "HUNTER")},
    {spellID = 1180, cost = 1000, classes = ClassSet("WARRIOR", "HUNTER", "ROGUE", "PRIEST", "SHAMAN", "DRUID", "WARLOCK", "MAGE")},
    {spellID = 15590, cost = 1000, classes = ClassSet("WARRIOR", "HUNTER", "ROGUE", "SHAMAN", "DRUID")},
    {spellID = 227, cost = 1000, classes = ClassSet("WARRIOR", "HUNTER", "PRIEST", "SHAMAN", "DRUID", "WARLOCK", "MAGE")},
    {spellID = 200, cost = 10000, level = 20, classes = ClassSet("WARRIOR", "PALADIN", "HUNTER", (isForever or interfaceVersion >= 30000) and "DRUID" or nil)},
    {spellID = 264, cost = 1000, classes = ClassSet("WARRIOR", "HUNTER", "ROGUE")},
    {spellID = 266, cost = 1000, classes = ClassSet("WARRIOR", "HUNTER", "ROGUE")},
    {spellID = 5011, cost = 1000, classes = ClassSet("WARRIOR", "HUNTER", "ROGUE")},
    {spellID = 2567, cost = 1000, classes = ClassSet("WARRIOR", "HUNTER", "ROGUE")},
}

TrainerSpells.WeaponSkills = {
    cities = {
        [1497] = {uiMapID = 1458, icon = 135766},
        [1519] = {uiMapID = 1453, icon = 135763},
        [1537] = {uiMapID = 1455, icon = 135757},
        [1637] = {uiMapID = 1454, icon = 135759},
        [1638] = {uiMapID = 1456, icon = 135765},
        [1657] = {uiMapID = 1457, icon = 135755},
    },
    masters = {
        {npcID = 2704, fallbackName = "Hanashi", faction = "Horde", areaID = 1637, x = 81.5, y = 19.6, teaches = {196, 197, 227, 264, 2567}},
        {npcID = 11865, fallbackName = "Buliwyf Stonehand", faction = "Alliance", areaID = 1537, x = 61.2, y = 89.5, teaches = {196, 197, 198, 199, 266, 15590}},
        {npcID = 11866, fallbackName = "Ilyenia Moonfire", faction = "Alliance", areaID = 1657, x = 57.6, y = 46.7, teaches = {227, 264, 1180, 2567, 15590}},
        {npcID = 11867, fallbackName = "Woo Ping", faction = "Alliance", areaID = 1519, x = 63.9, y = 69.1, teaches = {200, 201, 202, 227, 1180, 5011}},
        {npcID = 11868, fallbackName = "Sayoc", faction = "Horde", areaID = 1637, x = 81.7, y = 19.6, teaches = {1180, 15590}},
        {npcID = 11869, fallbackName = "Ansekhwa", faction = "Horde", areaID = 1638, x = 40.9, y = 62.7, teaches = {198, 199, 227, 266}},
        {npcID = 11870, fallbackName = "Archibald", faction = "Horde", areaID = 1497, x = 57.3, y = 32.8, teaches = {200, 201, 202, 1180, 5011}},
        {npcID = 13084, fallbackName = "Bixi Wobblebonk", faction = "Alliance", areaID = 1537, x = 62.2, y = 89.6, teaches = {1180, 2567, 5011}},
    },
    proficiencies = proficiencies,
}
