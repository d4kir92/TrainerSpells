local _, TrainerSpells = ...
local apprentice = {spellID = 33388, level = 20, cost = 40000, discountable = true}
local journeyman = {spellID = 33391, level = 40, cost = 500000, discountable = true}

TrainerSpells.MountsData = {
    trainers = {
        [4732] = {areaID = 12, uiMapID = 1429, x = 84.2, y = 65.0, factionID = 72, names = {enUS = "Randal Hunter"}},
        [4772] = {areaID = 1, uiMapID = 1426, x = 63.8, y = 50.2, factionID = 47, names = {enUS = "Ultham Ironhorn"}},
        [4753] = {areaID = 1657, uiMapID = 1457, x = 38.6, y = 15.8, factionID = 69, names = {enUS = "Jartsam"}},
        [7954] = {areaID = 1, uiMapID = 1426, x = 49.2, y = 48.0, factionID = 54, names = {enUS = "Binjy Featherwhistle"}},
        [20914] = {areaID = 3557, uiMapID = 1947, x = 81.6, y = 52.6, factionID = 930, names = {enUS = "Aalun"}},
        [4752] = {areaID = 1637, uiMapID = 1454, x = 69.0, y = 13.8, factionID = 76, names = {enUS = "Kildar"}},
        [4773] = {areaID = 85, uiMapID = 1420, x = 60.0, y = 52.4, factionID = 68, names = {enUS = "Velma Warnam"}},
        [3690] = {areaID = 215, uiMapID = 1412, x = 46.8, y = 61.8, factionID = 81, names = {enUS = "Kar Stormsinger"}},
        [7953] = {areaID = 14, uiMapID = 1411, x = 55.2, y = 75.4, factionID = 530, names = {enUS = "Xar'Ti"}},
        [16280] = {areaID = 3430, uiMapID = 1941, x = 61.4, y = 54.0, factionID = 911, names = {enUS = "Perascamin"}},
        [35100] = {areaID = 3483, uiMapID = 1944, x = 54.2, y = 57.8, names = {enUS = "Hargen Bronzewing"}},
        [35093] = {areaID = 3483, uiMapID = 1944, x = 56.6, y = 37.0, names = {enUS = "Wind Rider Jahubo"}},
        [20511] = {areaID = 3520, uiMapID = 1948, x = 37.2, y = 54.8, names = {enUS = "Ilsa Blusterbrew"}},
        [20500] = {areaID = 3520, uiMapID = 1948, x = 30.6, y = 30.8, names = {enUS = "Olrokk"}},
        [35133] = {areaID = 3537, uiMapID = 114, x = 58.9, y = 68.2, names = {enUS = "Maigra Keenfeather"}},
        [35135] = {areaID = 3537, uiMapID = 114, x = 42.2, y = 54.4, names = {enUS = "Wind Rider Sabamba"}},
        [31238] = {areaID = 4395, uiMapID = 125, x = 70.6, y = 38.4, names = {enUS = "Hira Snowdawn"}},
    },
    races = {
        {raceID = 1, raceFile = "Human", faction = "Alliance", factionID = 72, icon = 132261, trainerIDs = {4732}, skills = {apprentice, journeyman}},
        {raceID = 3, raceFile = "Dwarf", faction = "Alliance", factionID = 47, icon = 132248, trainerIDs = {4772}, skills = {apprentice, journeyman}},
        {raceID = 4, raceFile = "NightElf", faction = "Alliance", factionID = 69, icon = 132242, trainerIDs = {4753}, skills = {apprentice, journeyman}},
        {raceID = 7, raceFile = "Gnome", faction = "Alliance", factionID = 54, icon = 132247, trainerIDs = {7954}, skills = {apprentice, journeyman}},
        {raceID = 11, raceFile = "Draenei", faction = "Alliance", factionID = 930, icon = 132261, trainerIDs = {20914}, skills = {apprentice, journeyman}},
        {raceID = 2, raceFile = "Orc", faction = "Horde", factionID = 76, icon = 132226, trainerIDs = {4752}, skills = {apprentice, journeyman}},
        {raceID = 5, raceFile = "Scourge", faction = "Horde", factionID = 68, icon = 132264, trainerIDs = {4773}, skills = {apprentice, journeyman}},
        {raceID = 6, raceFile = "Tauren", faction = "Horde", factionID = 81, icon = 132243, trainerIDs = {3690}, skills = {apprentice, journeyman}},
        {raceID = 8, raceFile = "Troll", faction = "Horde", factionID = 530, icon = 132254, trainerIDs = {7953}, skills = {apprentice, journeyman}},
        {raceID = 10, raceFile = "BloodElf", faction = "Horde", factionID = 911, icon = 132261, trainerIDs = {16280}, skills = {apprentice, journeyman}},
    },
    flying = {
        {spellID = 34090, level = 60, cost = 2500000, discountable = true, trainers = {Alliance = {35100, 35133, 20511}, Horde = {35093, 35135, 20500}}},
        {spellID = 34091, level = 70, cost = 50000000, discountable = true, trainers = {Alliance = {35100, 35133, 20511}, Horde = {35093, 35135, 20500}}},
        {spellID = 54197, level = 77, cost = 10000000, discountable = false, trainers = {Alliance = {31238}, Horde = {31238}}},
    },
}
