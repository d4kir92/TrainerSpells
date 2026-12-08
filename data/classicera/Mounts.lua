local _, TrainerSpells = ...

TrainerSpells.MountsData = {
    trainers = {
        [4732] = {areaID = 12, uiMapID = 1429, x = 84.2, y = 65.0, factionID = 72, names = {enUS = "Randal Hunter"}},
        [4772] = {areaID = 1, uiMapID = 1426, x = 63.8, y = 50.2, factionID = 47, names = {enUS = "Ultham Ironhorn"}},
        [4753] = {areaID = 1657, uiMapID = 1457, x = 38.6, y = 15.8, factionID = 69, names = {enUS = "Jartsam"}},
        [7954] = {areaID = 1, uiMapID = 1426, x = 49.2, y = 48.0, factionID = 54, names = {enUS = "Binjy Featherwhistle"}},
        [4752] = {areaID = 1637, uiMapID = 1454, x = 69.0, y = 13.8, factionID = 76, names = {enUS = "Kildar"}},
        [4773] = {areaID = 85, uiMapID = 1420, x = 60.0, y = 52.4, factionID = 68, names = {enUS = "Velma Warnam"}},
        [3690] = {areaID = 215, uiMapID = 1412, x = 46.8, y = 61.8, factionID = 81, names = {enUS = "Kar Stormsinger"}},
        [7953] = {areaID = 14, uiMapID = 1411, x = 55.2, y = 75.4, factionID = 530, names = {enUS = "Xar'Ti"}},
    },
    races = {
        {raceID = 1, raceFile = "Human", faction = "Alliance", factionID = 72, icon = 132261, trainerIDs = {4732}, skills = {{spellID = 824, level = 40, cost = 200000, discountable = true}}},
        {raceID = 3, raceFile = "Dwarf", faction = "Alliance", factionID = 47, icon = 132248, trainerIDs = {4772}, skills = {{spellID = 826, level = 40, cost = 200000, discountable = true}}},
        {raceID = 4, raceFile = "NightElf", faction = "Alliance", factionID = 69, icon = 132242, trainerIDs = {4753}, skills = {{spellID = 828, level = 40, cost = 200000, discountable = true}}},
        {raceID = 7, raceFile = "Gnome", faction = "Alliance", factionID = 54, icon = 132247, trainerIDs = {7954}, skills = {{spellID = 10907, level = 40, cost = 200000, discountable = true}}},
        {raceID = 2, raceFile = "Orc", faction = "Horde", factionID = 76, icon = 132226, trainerIDs = {4752}, skills = {{spellID = 825, level = 40, cost = 200000, discountable = true}}},
        {raceID = 5, raceFile = "Scourge", faction = "Horde", factionID = 68, icon = 132264, trainerIDs = {4773}, skills = {{spellID = 10906, level = 40, cost = 200000, discountable = true}}},
        {raceID = 6, raceFile = "Tauren", faction = "Horde", factionID = 81, icon = 132243, trainerIDs = {3690}, skills = {{spellID = 18995, level = 40, cost = 200000, discountable = true}}},
        {raceID = 8, raceFile = "Troll", faction = "Horde", factionID = 530, icon = 132254, trainerIDs = {7953}, skills = {{spellID = 10861, level = 40, cost = 200000, discountable = true}}},
    },
}
