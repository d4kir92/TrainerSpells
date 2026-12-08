local _, TrainerSpells = ...
local apprentice = {spellID = 33388, level = 40, cost = 1000000, discountable = true}
local journeyman = {spellID = 33391, level = 60, cost = 10000000, discountable = true}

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
        [265756] = {areaID = 16593, uiMapID = 2521, x = 53.8, y = 81.3, names = {enUS = "Genn Fairweather"}},
    },
    races = {
        {raceID = 1, raceFile = "Human", faction = "Alliance", factionID = 72, icon = 132261, trainerIDs = {4732}, skills = {apprentice, journeyman}},
        {raceID = 3, raceFile = "Dwarf", faction = "Alliance", factionID = 47, icon = 132248, trainerIDs = {4772}, skills = {apprentice, journeyman}},
        {raceID = 4, raceFile = "NightElf", faction = "Alliance", factionID = 69, icon = 132242, trainerIDs = {4753}, skills = {apprentice, journeyman}},
        {raceID = 7, raceFile = "Gnome", faction = "Alliance", factionID = 54, icon = 132247, trainerIDs = {7954}, skills = {apprentice, journeyman}},
        {raceID = 95, raceFile = "Skyborne", faction = "Alliance", factionID = 2779, icon = 132259, fallbackName = "LID_RACE_SKYBORNE", trainerIDs = {265756}, skills = {apprentice, journeyman}},
        {raceID = 2, raceFile = "Orc", faction = "Horde", factionID = 76, icon = 132226, trainerIDs = {4752}, skills = {apprentice, journeyman}},
        {raceID = 5, raceFile = "Scourge", faction = "Horde", factionID = 68, icon = 132264, trainerIDs = {4773}, skills = {apprentice, journeyman}},
        {raceID = 6, raceFile = "Tauren", faction = "Horde", factionID = 81, icon = 132243, trainerIDs = {3690}, skills = {apprentice, journeyman}},
        {raceID = 8, raceFile = "Troll", faction = "Horde", factionID = 530, icon = 132254, trainerIDs = {7953}, skills = {apprentice, journeyman}},
        {raceID = 96, raceFile = "Skyborne", faction = "Horde", factionID = 2778, icon = 132259, fallbackName = "LID_RACE_SKYBORNE", trainerIDs = {265756}, skills = {apprentice, journeyman}},
    },
    freeQuests = {
        [1] = {
            {questID = 97045, questName = "Your First Horse", level = 40, icon = 132261, npcID = 384, npcName = "Katie Hunter", areaID = 12, uiMapID = 1429, x = 84.2, y = 65.0},
            {questID = 99213, questName = "An Epic Ride", level = 60, icon = 132261, npcID = 384, npcName = "Katie Hunter", areaID = 12, uiMapID = 1429, x = 84.2, y = 65.0},
        },
        [2] = {
            {questID = 96994, questName = "Your First Riding Wolf", level = 40, icon = 132226, npcID = 3362, npcName = "Ogunaro Wolfrunner", areaID = 1637, uiMapID = 1454, x = 69.0, y = 13.8},
            {questID = 99215, questName = "An Epic Ride", level = 60, icon = 132226, npcID = 3362, npcName = "Ogunaro Wolfrunner", areaID = 1637, uiMapID = 1454, x = 69.0, y = 13.8},
        },
        [3] = {
            {questID = 97017, questName = "Your First Riding Ram", level = 40, icon = 132248, npcID = 1261, npcName = "Veron Amberstill", areaID = 1, uiMapID = 1426, x = 63.8, y = 50.2},
            {questID = 99210, questName = "An Epic Ride", level = 60, icon = 132248, npcID = 1261, npcName = "Veron Amberstill", areaID = 1, uiMapID = 1426, x = 63.8, y = 50.2},
        },
        [4] = {
            {questID = 95511, questName = "Your First Feline Friend", level = 40, icon = 132242, npcID = 4730, npcName = "Lelanai", areaID = 1657, uiMapID = 1457, x = 38.4, y = 15.4},
            {questID = 99214, questName = "An Epic Ride", level = 60, icon = 132242, npcID = 4730, npcName = "Lelanai", areaID = 1657, uiMapID = 1457, x = 38.4, y = 15.4},
        },
        [5] = {
            {questID = 96997, questName = "A Steed in Death as They Were in Life", level = 40, icon = 132264, npcID = 4731, npcName = "Zachariah Post", areaID = 85, uiMapID = 1420, x = 59.8, y = 52.6},
            {questID = 99211, questName = "An Epic Ride", level = 60, icon = 132264, npcID = 4731, npcName = "Zachariah Post", areaID = 85, uiMapID = 1420, x = 59.8, y = 52.6},
        },
        [6] = {
            {questID = 96982, questName = "Your First Riding Kodo", level = 40, icon = 132243, npcID = 3685, npcName = "Harb Clawhoof", areaID = 215, uiMapID = 1412, x = 46.6, y = 62.0},
            {questID = 99217, questName = "An Epic Ride", level = 60, icon = 132243, npcID = 3685, npcName = "Harb Clawhoof", areaID = 215, uiMapID = 1412, x = 46.6, y = 62.0},
        },
        [7] = {
            {questID = 97046, questName = "Your First Mechanostrider", level = 40, icon = 132247, npcID = 7955, npcName = "Milli Featherwhistle", areaID = 1, uiMapID = 1426, x = 49.2, y = 48.0},
            {questID = 99212, questName = "An Epic Ride", level = 60, icon = 132247, npcID = 7955, npcName = "Milli Featherwhistle", areaID = 1, uiMapID = 1426, x = 49.2, y = 48.0},
        },
        [8] = {
            {questID = 96989, questName = "Your First Riding Raptor", level = 40, icon = 132254, npcID = 7952, npcName = "Zjolnir", areaID = 14, uiMapID = 1411, x = 55.6, y = 74.2},
            {questID = 99218, questName = "An Epic Ride", level = 60, icon = 132254, npcID = 7952, npcName = "Zjolnir", areaID = 14, uiMapID = 1411, x = 55.6, y = 74.2},
        },
        [95] = {
            {questID = 96996, questName = "Your First Riding Galestrider", level = 40, icon = 132259, npcID = 265756, npcName = "Genn Fairweather", areaID = 16593, uiMapID = 2521, x = 53.8, y = 81.3},
            {questID = 99216, questName = "An Epic Ride", level = 60, icon = 132259, npcID = 265756, npcName = "Genn Fairweather", areaID = 16593, uiMapID = 2521, x = 53.8, y = 81.3},
        },
        [96] = {
            {questID = 96996, questName = "Your First Riding Galestrider", level = 40, icon = 132259, npcID = 265756, npcName = "Genn Fairweather", areaID = 16593, uiMapID = 2521, x = 53.8, y = 81.3},
            {questID = 99216, questName = "An Epic Ride", level = 60, icon = 132259, npcID = 265756, npcName = "Genn Fairweather", areaID = 16593, uiMapID = 2521, x = 53.8, y = 81.3},
        },
    },
}
