local _, TrainerSpells = ...
local mountData = TrainerSpells.MountsData
if not mountData then return end

local classFrame = TrainerSpells.ClassFrame
local localeAliases = {enGB = "enUS", esMX = "esES"}
local questRequested = {}
local itemRequested = {}
local supersededBy = {
    [33388] = {33391, 34090, 34091, 90265},
    [33391] = {34090, 34091, 90265},
    [34090] = {34091, 90265},
    [34091] = {90265},
}

local function IsSpellDirectlyKnown(spellID)
    if not spellID then return false end
    local spellBank = Enum and Enum.SpellBookSpellBank and Enum.SpellBookSpellBank.Player
    if C_SpellBook and spellBank then
        if C_SpellBook.IsSpellInSpellBook and C_SpellBook.IsSpellInSpellBook(spellID, spellBank, false) then return true end
        if C_SpellBook.IsSpellKnown and C_SpellBook.IsSpellKnown(spellID) then return true end
    end

    return IsPlayerSpell and IsPlayerSpell(spellID) or false
end

local function IsRidingSpellKnown(spellID)
    if IsSpellDirectlyKnown(spellID) then return true end
    local higher = supersededBy[spellID]
    if higher then
        for _, higherID in ipairs(higher) do
            if IsSpellDirectlyKnown(higherID) then return true end
        end
    end

    return false
end

local function IsQuestCompleted(questID)
    if not questID then return false end
    if C_QuestLog and C_QuestLog.IsQuestFlaggedCompleted then return C_QuestLog.IsQuestFlaggedCompleted(questID) and true or false end
    if IsQuestFlaggedCompleted then return IsQuestFlaggedCompleted(questID) and true or false end
    return false
end

local function IsFreeQuestCompleted(quest)
    if not quest then return false end
    if IsQuestCompleted(quest.questID) then return true end
    for _, otherID in ipairs(quest.exclusive or {}) do
        if IsQuestCompleted(otherID) then return true end
    end

    return false
end

local function RequestRewardItem(itemID)
    if not itemID or itemRequested[itemID] then return end
    itemRequested[itemID] = true
    if C_Item and C_Item.RequestLoadItemDataByID then
        C_Item.RequestLoadItemDataByID(itemID)
    elseif GetItemInfo then
        GetItemInfo(itemID)
    end
end

local function GetRewardItemInfo(itemID)
    if not itemID then return "", 134400 end
    RequestRewardItem(itemID)
    local name
    if C_Item and C_Item.GetItemNameByID then name = C_Item.GetItemNameByID(itemID) end
    if not name or name == "" then
        local getItemInfo = (C_Item and C_Item.GetItemInfo) or GetItemInfo
        if getItemInfo then name = select(1, getItemInfo(itemID)) end
    end

    local icon = (C_Item and C_Item.GetItemIconByID and C_Item.GetItemIconByID(itemID)) or (GetItemIcon and GetItemIcon(itemID)) or 134400
    return (name and name ~= "" and name) or tostring(itemID), icon
end

local function GetQuestTitle(quest)
    if C_QuestLog and C_QuestLog.GetTitleForQuestID and quest.questID then
        local title = C_QuestLog.GetTitleForQuestID(quest.questID)
        if type(title) == "string" and title ~= "" then return title end
        if C_QuestLog.RequestLoadQuestByID and not questRequested[quest.questID] then
            questRequested[quest.questID] = true
            C_QuestLog.RequestLoadQuestByID(quest.questID)
        end
    end

    return quest.questName or tostring(quest.questID)
end

local function ResolveMapID(uiMapID, fallbackMapID)
    if C_Map and C_Map.GetMapInfo then
        if uiMapID and C_Map.GetMapInfo(uiMapID) then return uiMapID end
        if fallbackMapID and C_Map.GetMapInfo(fallbackMapID) then return fallbackMapID end
    end

    return uiMapID or fallbackMapID or 0
end

local function GetZoneName(areaID, uiMapID)
    if C_Map and C_Map.GetAreaInfo and areaID then
        local areaName = C_Map.GetAreaInfo(areaID)
        if type(areaName) == "string" and areaName ~= "" then return areaName end
    end

    if C_Map and C_Map.GetMapInfo and uiMapID and uiMapID > 0 then
        local mapInfo = C_Map.GetMapInfo(uiMapID)
        if mapInfo and mapInfo.name and mapInfo.name ~= "" then return mapInfo.name end
    end

    return tostring(areaID or uiMapID or "")
end

local function GetNpcName(npcID, names, fallback)
    local locations = TrainerSpells.TrainerLocations
    if locations and locations.GetCreatureInfo and npcID then
        local info = locations.GetCreatureInfo(npcID)
        if info and info.name then return info.name end
    end

    if names then
        local locale = localeAliases[GetLocale()] or GetLocale()
        if names[locale] then return names[locale] end
        if names.enUS then return names.enUS end
    end

    return fallback or tostring(npcID or "")
end

local function GetRaceName(race, playerRaceID, playerRaceFile, playerRaceName)
    if ((playerRaceID and race.raceID == playerRaceID) or (playerRaceFile and race.raceFile == playerRaceFile)) and type(playerRaceName) == "string" and playerRaceName ~= "" then
        return playerRaceName
    end

    if C_CreatureInfo and C_CreatureInfo.GetRaceInfo and race.raceID then
        local info = C_CreatureInfo.GetRaceInfo(race.raceID)
        if info and type(info.raceName) == "string" and info.raceName ~= "" then return info.raceName end
    end

    if race.fallbackName then return TrainerSpells:Trans(race.fallbackName) end
    return race.raceFile or tostring(race.raceID)
end

local function BuildTrainerLocations(trainerIDs)
    local result = {}
    for _, npcID in ipairs(trainerIDs or {}) do
        local trainer = mountData.trainers and mountData.trainers[npcID]
        if trainer then
            local uiMapID = ResolveMapID(trainer.uiMapID, trainer.fallbackMapID)
            table.insert(result, {
                npcID = npcID,
                npcName = GetNpcName(npcID, trainer.names),
                zoneName = GetZoneName(trainer.areaID, uiMapID),
                uiMapID = uiMapID,
                x = trainer.x,
                y = trainer.y,
                factionID = trainer.factionID,
            })
        end
    end

    return result
end

local function BuildCostInfo(skill, factionID)
    local baseCost = skill.cost or 0
    local cost = baseCost
    local discount = 0
    local factionName
    local standing
    if skill.discountable and factionID and TrainerSpells.Pricing then
        local name, reaction = TrainerSpells.Pricing.GetFaction(factionID)
        if name and type(reaction) == "number" then
            factionName = name
            standing = reaction
            discount = TrainerSpells.Pricing.GetDiscount(reaction)
            if discount > 0 then cost = math.floor(baseCost * (100 - discount) / 100 + 0.000001) end
        end
    end

    return baseCost, cost, discount, factionName, standing
end

local function EntryMatchesSearch(searchText, name, raceName, locations, rewards)
    if searchText == "" then return true end
    local text = (name or "") .. " " .. (raceName or "")
    for _, location in ipairs(locations or {}) do
        text = text .. " " .. (location.npcName or "") .. " " .. (location.zoneName or "")
    end

    for _, itemID in ipairs(rewards or {}) do
        local itemName = GetRewardItemInfo(itemID)
        text = text .. " " .. itemName
    end

    return text:lower():find(searchText, 1, true) ~= nil
end

local function GetStatusColor(known, level, selectedLevel)
    if known then return TrainerSpells.UIColors.KNOWN end
    if (level or 1) <= (selectedLevel or 1) then return TrainerSpells.UIColors.AVAILABLE end
    return TrainerSpells.UIColors.NOTYET
end

local function FindRaceFreeQuests(playerRaceID, playerRaceFile, faction)
    if not mountData.freeQuests then return nil end
    if playerRaceID and mountData.freeQuests[playerRaceID] then return mountData.freeQuests[playerRaceID] end
    if playerRaceFile then
        for _, race in ipairs(mountData.races or {}) do
            if race.raceFile == playerRaceFile and (not faction or race.faction == faction) and mountData.freeQuests[race.raceID] then
                return mountData.freeQuests[race.raceID]
            end
        end
    end

    return nil
end

function TrainerSpells:AddMountTooltip(tooltip, entry)
    if not tooltip or not entry then return end
    if entry.isQuest then
        tooltip:SetText(entry.name)
        tooltip:AddLine(TrainerSpells:Trans("LID_LVL") .. " " .. (entry.level or 1), 1, 1, 1)
        tooltip:AddLine(TrainerSpells:Trans("LID_COSTS") .. ": |cff00ff00" .. TrainerSpells:Trans("LID_MOUNT_FREE") .. "|r", 1, 1, 1)
        tooltip:AddLine(TrainerSpells:Trans("LID_MOUNT_FREEQUEST_DESC"), 0.85, 0.85, 0.85, true)
        if entry.extraChoice then
            tooltip:AddLine(TrainerSpells:Trans("LID_MOUNT_EXTRA_CHOICE"), 0.2, 1, 0.2, true)
        end

        if entry.rewards and #entry.rewards > 0 then
            tooltip:AddLine(" ")
            tooltip:AddLine(TrainerSpells:Trans("LID_MOUNT_REWARDS") .. " (" .. #entry.rewards .. "):", 1, 0.82, 0)
            for _, itemID in ipairs(entry.rewards) do
                local itemName, itemIcon = GetRewardItemInfo(itemID)
                local iconMarkup = itemIcon and ("|T" .. itemIcon .. ":14:14:0:0:64:64:4:60:4:60|t ") or ""
                tooltip:AddLine(iconMarkup .. itemName, 1, 1, 1)
            end
        end

        if entry.known then
            tooltip:AddLine(TrainerSpells:Trans("LID_MOUNT_COMPLETED"), 0.6, 0.6, 0.6)
        elseif entry.level and entry.level <= (UnitLevel("player") or 1) then
            tooltip:AddLine(TrainerSpells:Trans("LID_AVAILABLENOW"), 0.2, 1, 0.2)
        else
            tooltip:AddLine(TrainerSpells:Trans("LID_NOTYETAVAILABLE"), 1, 0.25, 0.25)
        end
    else
        tooltip:AddLine(TrainerSpells:Trans("LID_LVL") .. " " .. (entry.level or 1), 1, 1, 1)
        local money = GetMoney() or 0
        if entry.baseCost and entry.baseCost > 0 then
            local baseColor = money >= entry.baseCost and "|cffffffff" or "|cffff3333"
            if entry.discount and entry.discount > 0 and entry.cost and entry.cost ~= entry.baseCost then
                local discColor = money >= entry.cost and "|cffffffff" or "|cffff3333"
                tooltip:AddLine(TrainerSpells:Trans("LID_PRICE_BASE") .. ": " .. baseColor .. GetMoneyString(entry.baseCost, true) .. "|r", 1, 1, 1)
                local label = entry.standing and _G["FACTION_STANDING_LABEL" .. entry.standing]
                local factionText = entry.factionName and (" (" .. entry.factionName .. (label and (", " .. label) or "") .. ")") or ""
                tooltip:AddLine(TrainerSpells:Trans("LID_PRICE_BEST") .. ": " .. discColor .. GetMoneyString(entry.cost, true) .. "|r" .. factionText, 1, 1, 1)
            else
                tooltip:AddLine(TrainerSpells:Trans("LID_COSTS") .. ": " .. baseColor .. GetMoneyString(entry.baseCost, true) .. "|r", 1, 1, 1)
            end

            tooltip:AddLine(TrainerSpells:Trans("LID_OWNGOLD") .. ": " .. GetMoneyString(money, true), 1, 1, 1)
        end

        if entry.known then tooltip:AddLine(TrainerSpells:Trans("LID_ALREADYLEARNED"), 0.6, 0.6, 0.6) end
        if entry.otherRace then tooltip:AddLine(TrainerSpells:Trans("LID_MOUNT_EXALTED_NOTE"), 1, 0.82, 0, true) end
    end

    for _, location in ipairs(entry.locations or {}) do
        tooltip:AddLine(location.npcName .. " - " .. location.zoneName .. (" (%.1f, %.1f)"):format(location.x, location.y), 0.9, 0.9, 0.9, true)
    end

    if entry.locations and #entry.locations > 0 then
        tooltip:AddLine(TrainerSpells:Trans("LID_LEFTCLICK_SETWAYPOINT"), 0.2, 1, 0.2)
    end
end

local function ShouldHideLearned()
    return not TrainerSpells_Character or TrainerSpells_Character.hideLearnedMounts ~= false
end

local function ShouldShowOwnRaceOnly()
    return not TrainerSpells_Character or TrainerSpells_Character.mountsOwnRaceOnly ~= false
end

function TrainerSpells:BuildMountItems(items, searchText, selectedLevel)
    local faction = UnitFactionGroup("player")
    local playerRaceName, playerRaceFile, playerRaceID = UnitRace("player")
    local hideLearned = ShouldHideLearned()
    local ownRaceOnly = ShouldShowOwnRaceOnly()

    local freeQuests = FindRaceFreeQuests(playerRaceID, playerRaceFile, faction)
    if freeQuests and #freeQuests > 0 then
        local questEntries = {}
        for index, quest in ipairs(freeQuests) do
            local completed = IsFreeQuestCompleted(quest)
            if not (hideLearned and completed) then
                for _, itemID in ipairs(quest.rewards or {}) do
                    RequestRewardItem(itemID)
                end

                local title = GetQuestTitle(quest)
                local uiMapID = ResolveMapID(quest.uiMapID, quest.fallbackMapID)
                local zoneName = GetZoneName(quest.areaID, uiMapID)
                local location = {
                    questID = quest.questID,
                    questName = title,
                    npcID = quest.npcID,
                    npcName = GetNpcName(quest.npcID, nil, quest.npcName),
                    zoneName = zoneName,
                    uiMapID = uiMapID,
                    x = quest.x,
                    y = quest.y,
                }

                if EntryMatchesSearch(searchText, title, playerRaceName, {location}, quest.rewards) then
                    table.insert(questEntries, {
                        isQuest = true,
                        questID = quest.questID,
                        name = title,
                        zoneName = zoneName,
                        icon = quest.icon or 132261,
                        level = quest.level or 40,
                        known = completed,
                        extraChoice = quest.extraChoice and true or false,
                        rewards = quest.rewards,
                        order = index,
                        locations = {location},
                    })
                end
            end
        end

        table.sort(questEntries, function(a, b)
            if (a.level or 40) ~= (b.level or 40) then return (a.level or 40) < (b.level or 40) end
            local aRewards = a.rewards and #a.rewards or 0
            local bRewards = b.rewards and #b.rewards or 0
            if aRewards ~= bRewards then return aRewards > bRewards end
            if a.extraChoice ~= b.extraChoice then return a.extraChoice end
            return (a.order or 0) < (b.order or 0)
        end)

        if #questEntries > 0 then
            local groupKey = "mounts_free_quests"
            TrainerSpells:AddHeaderItem(items, TrainerSpells:Trans("LID_MOUNT_FREEQUEST"), "|cffffd100", nil, groupKey, nil, #questEntries, 0)
            if not TrainerSpells:IsGroupCollapsed(groupKey) then
                for _, entry in ipairs(questEntries) do
                    table.insert(items, {
                        isMount = true,
                        entry = entry,
                        color = GetStatusColor(entry.known, entry.level, selectedLevel),
                        rowDepth = 0,
                    })
                end
            end
        end
    end

    local factionRaces = {}
    for _, race in ipairs(mountData.races or {}) do
        if not faction or race.faction == faction then
            local isOwn = (playerRaceID and race.raceID == playerRaceID) or (playerRaceFile and race.raceFile == playerRaceFile)
            if not ownRaceOnly or isOwn then
                table.insert(factionRaces, {
                    race = race,
                    isOwn = isOwn and true or false,
                    name = GetRaceName(race, playerRaceID, playerRaceFile, playerRaceName),
                })
            end
        end
    end

    table.sort(factionRaces, function(a, b)
        if a.isOwn ~= b.isOwn then return a.isOwn end
        return a.name < b.name
    end)

    for _, raceInfo in ipairs(factionRaces) do
        local race = raceInfo.race
        local locations = BuildTrainerLocations(race.trainerIDs)
        local skillEntries = {}
        for _, skill in ipairs(race.skills or {}) do
            local known = IsRidingSpellKnown(skill.spellID)
            if not (hideLearned and known) then
                local spellName, _, spellIcon = TrainerSpells:GetSpellInfo(skill.spellID)
                local displayName = spellName or (TrainerSpells:Trans("LID_MOUNT_RIDING") .. " (" .. (skill.level or 1) .. ")")
                if EntryMatchesSearch(searchText, displayName, raceInfo.name, locations) then
                    local baseCost, cost, discount, factionName, standing = BuildCostInfo(skill, race.factionID)
                    table.insert(skillEntries, {
                        spellID = skill.spellID,
                        name = displayName,
                        icon = spellIcon or race.icon or 132261,
                        level = skill.level or 1,
                        baseCost = baseCost,
                        cost = cost,
                        discount = discount,
                        factionName = factionName,
                        standing = standing,
                        known = known,
                        otherRace = not raceInfo.isOwn,
                        locations = locations,
                    })
                end
            end
        end

        if #skillEntries > 0 then
            local groupKey = "mounts_race_" .. race.raceID
            local headerColor = raceInfo.isOwn and "|cffffd100" or "|cffffffff"
            TrainerSpells:AddHeaderItem(items, raceInfo.name, headerColor, nil, groupKey, nil, #skillEntries, 0, "skill")
            if not TrainerSpells:IsGroupCollapsed(groupKey) then
                for _, entry in ipairs(skillEntries) do
                    table.insert(items, {
                        isMount = true,
                        entry = entry,
                        color = GetStatusColor(entry.known, entry.level, selectedLevel),
                        rowDepth = 0,
                    })
                end
            end
        end
    end

    if mountData.flying and #mountData.flying > 0 then
        local flyingEntries = {}
        local flyingLabel = TrainerSpells:Trans("LID_MOUNT_FLYING")
        for _, skill in ipairs(mountData.flying) do
            local known = IsRidingSpellKnown(skill.spellID)
            if not (hideLearned and known) then
                local trainerIDs = skill.trainers and faction and skill.trainers[faction] or {}
                local locations = BuildTrainerLocations(trainerIDs)
                local spellName, _, spellIcon = TrainerSpells:GetSpellInfo(skill.spellID)
                local displayName = spellName or (flyingLabel .. " (" .. (skill.level or 1) .. ")")
                if EntryMatchesSearch(searchText, displayName, flyingLabel, locations) then
                    local factionID = locations[1] and locations[1].factionID
                    local baseCost, cost, discount, factionName, standing = BuildCostInfo(skill, factionID)
                    table.insert(flyingEntries, {
                        spellID = skill.spellID,
                        name = displayName,
                        icon = spellIcon or 132259,
                        level = skill.level or 60,
                        baseCost = baseCost,
                        cost = cost,
                        discount = discount,
                        factionName = factionName,
                        standing = standing,
                        known = known,
                        otherRace = false,
                        locations = locations,
                    })
                end
            end
        end

        if #flyingEntries > 0 then
            local groupKey = "mounts_flying"
            TrainerSpells:AddHeaderItem(items, flyingLabel, "|cff66ccff", nil, groupKey, nil, #flyingEntries, 0, "skill")
            if not TrainerSpells:IsGroupCollapsed(groupKey) then
                for _, entry in ipairs(flyingEntries) do
                    table.insert(items, {
                        isMount = true,
                        entry = entry,
                        color = GetStatusColor(entry.known, entry.level, selectedLevel),
                        rowDepth = 0,
                    })
                end
            end
        end
    end
end

function TrainerSpells.CreateMountControls(addon, parent)
    local controls = CreateFrame("Frame", nil, parent)
    controls:SetHeight(28)
    controls:Hide()

    local hideLearned = CreateFrame("CheckButton", nil, controls, "UICheckButtonTemplate")
    hideLearned:SetPoint("LEFT")
    hideLearned:SetSize(24, 24)
    hideLearned:SetChecked(ShouldHideLearned())
    local hideLearnedText = controls:CreateFontString(nil, "ARTWORK", "GameFontHighlight")
    hideLearnedText:SetPoint("LEFT", hideLearned, "RIGHT", 2, 0)
    hideLearnedText:SetText(TrainerSpells:Trans("LID_HIDELEARNED"))
    hideLearned:SetScript("OnClick", function(self)
        TrainerSpells_Character.hideLearnedMounts = self:GetChecked() and true or false
        if TrainerSpells_Refresh then TrainerSpells_Refresh() end
    end)

    local ownRace = CreateFrame("CheckButton", nil, controls, "UICheckButtonTemplate")
    ownRace:SetPoint("LEFT", hideLearnedText, "RIGHT", 14, 0)
    ownRace:SetSize(24, 24)
    ownRace:SetChecked(ShouldShowOwnRaceOnly())
    local ownRaceText = controls:CreateFontString(nil, "ARTWORK", "GameFontHighlight")
    ownRaceText:SetPoint("LEFT", ownRace, "RIGHT", 2, 0)
    ownRaceText:SetText(TrainerSpells:Trans("LID_MOUNT_OWNRACEONLY"))
    ownRace:SetScript("OnClick", function(self)
        TrainerSpells_Character.mountsOwnRaceOnly = self:GetChecked() and true or false
        if TrainerSpells_Refresh then TrainerSpells_Refresh() end
    end)

    controls:SetScript("OnShow", function()
        hideLearned:SetChecked(ShouldHideLearned())
        ownRace:SetChecked(ShouldShowOwnRaceOnly())
    end)

    return controls
end

local mountEvents = CreateFrame("Frame")
if mountEvents.RegisterEvent then
    pcall(mountEvents.RegisterEvent, mountEvents, "QUEST_DATA_LOAD_RESULT")
    pcall(mountEvents.RegisterEvent, mountEvents, "QUEST_TURNED_IN")
    pcall(mountEvents.RegisterEvent, mountEvents, "ITEM_DATA_LOAD_RESULT")
    pcall(mountEvents.RegisterEvent, mountEvents, "GET_ITEM_INFO_RECEIVED")
    mountEvents:SetScript("OnEvent", function(_, event, arg1)
        if (event == "ITEM_DATA_LOAD_RESULT" or event == "GET_ITEM_INFO_RECEIVED") and not itemRequested[arg1] then return end
        if (TrainerSpells.IsClassViewVisible and TrainerSpells:IsClassViewVisible("mounts") or TrainerSpells.ClassView == "mounts") and TrainerSpells_Refresh then
            if TrainerSpells.ScheduleClassRefresh then
                TrainerSpells:ScheduleClassRefresh()
            else
                TrainerSpells_Refresh()
            end
        end
    end)
end

if TrainerSpells.TrainerLocations and TrainerSpells.TrainerLocations.AddResolveListener then
    TrainerSpells.TrainerLocations.AddResolveListener(function()
        if (TrainerSpells.IsClassViewVisible and TrainerSpells:IsClassViewVisible("mounts") or TrainerSpells.ClassView == "mounts") and TrainerSpells_Refresh then
            if TrainerSpells.ScheduleClassRefresh then
                TrainerSpells:ScheduleClassRefresh()
            else
                TrainerSpells_Refresh()
            end
        end
    end)
end

TrainerSpells.MountControls = TrainerSpells:CreateMountControls(classFrame)
