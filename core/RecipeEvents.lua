local _, TrainerSpells = ...
local RE = {
	active = nil,
	calendarReady = false,
	checkedAt = nil,
	recipeKeys = setmetatable({}, {__mode = "k"}),
	CACHE_SECONDS = 30,
	DARKMOON_MAP_ID = 407,
	holidays = {
		winterveil = {
			label = "LID_EVENT_WINTERVEIL",
			ids = {[141] = true},
			fixed = {startMonth = 12, startDay = 15, endMonth = 1, endDay = 2},
		},
		lunar = {
			label = "LID_EVENT_LUNARFESTIVAL",
			ids = {[327] = true},
		},
		darkmoon = {
			label = "LID_EVENT_DARKMOONFAIRE",
			ids = {[374] = true, [375] = true, [376] = true, [479] = true},
		},
	},
	order = {"winterveil", "lunar", "darkmoon"},
	npcs = {
		[13420] = "winterveil",
		[13429] = "winterveil",
		[13432] = "winterveil",
		[13433] = "winterveil",
		[13435] = "winterveil",
		[23010] = "winterveil",
		[23012] = "winterveil",
		[23064] = "winterveil",
		[216902] = "winterveil",
		[15909] = "lunar",
		[14828] = "darkmoon",
		[56069] = "darkmoon",
	},
	sourcePatterns = {
		{"winter veil", "winterveil"},
		{"lunar festival", "lunar"},
		{"darkmoon faire", "darkmoon"},
	},
	unreleasedForeverPhases = {
		mc = "LID_PHASE_MC",
		bwl = "LID_PHASE_BWL",
		zg = "LID_PHASE_ZG",
		aq = "LID_PHASE_AQ",
		naxx = "LID_PHASE_NAXX",
	},
	removedInCataSpecs = {
		[9787] = true,
		[9788] = true,
		[10656] = true,
		[10658] = true,
		[10660] = true,
		[17039] = true,
		[17040] = true,
		[17041] = true,
		[26797] = true,
		[26798] = true,
		[26801] = true,
	},
	factionFallbackNames = {
		[59] = "Thorium Brotherhood",
		[92] = "Gelkis Clan Centaur",
		[93] = "Magram Clan Centaur",
		[270] = "Zandalar Tribe",
		[529] = "Argent Dawn",
		[576] = "Timbermaw Hold",
		[609] = "Cenarion Circle",
		[2586] = "Azeroth Commerce Authority",
		[2587] = "Durotar Supply and Logistics",
		[2740] = "Kirin Tor",
		[2765] = "Guardians of Hyjal",
		[2787] = "Earthen Ring",
	},
}

function RE.GetLocationKey(loc)
	if type(loc) ~= "table" then return nil end
	local key = loc.npcID and RE.npcs[tonumber(loc.npcID)]
	if key then return key end
	if tonumber(loc.uiMapID) == RE.DARKMOON_MAP_ID or loc.zoneName == "Darkmoon Faire Island" then return "darkmoon" end

	return nil
end

function RE.GetSourceTextKey(source)
	if type(source) ~= "string" or source == "" then return nil end
	local text = source:lower()
	for _, pattern in ipairs(RE.sourcePatterns) do
		if text:find(pattern[1], 1, true) then return pattern[2] end
	end

	return nil
end

function RE.ComputeRecipeKey(data)
	local key
	local hasLocation = false
	if type(data.sourceLocations) == "table" then
		for _, loc in ipairs(data.sourceLocations) do
			if type(loc) == "table" and not loc.drop and not loc.worldDrop then
				hasLocation = true
				local locKey = RE.GetLocationKey(loc)
				if locKey == nil or (key ~= nil and key ~= locKey) then return false end
				key = locKey
			end
		end
	end

	if hasLocation then return key or false end

	return RE.GetSourceTextKey(data.source) or false
end

function RE.IsSecret(...)
	if issecretvalue == nil then return false end
	for i = 1, select("#", ...) do
		local value = select(i, ...)
		if value ~= nil then
			local ok, secret = pcall(issecretvalue, value)
			if not ok or secret == true then return true end
		end
	end

	return false
end

function RE.CanAccessTable(tbl)
	if type(tbl) ~= "table" or RE.IsSecret(tbl) then return false end
	if canaccesstable ~= nil then
		local ok, accessible = pcall(canaccesstable, tbl)
		if not ok or accessible ~= true then return false end
	elseif issecrettable ~= nil then
		local ok, secret = pcall(issecrettable, tbl)
		if not ok or secret == true then return false end
	end

	return true
end

function RE.TimeValue(info)
	if not RE.CanAccessTable(info) then return nil end
	local rawYear, rawMonth, rawDay = info.year, info.month, info.monthDay
	if RE.IsSecret(rawYear, rawMonth, rawDay) then return nil end
	local year, month, day = tonumber(rawYear), tonumber(rawMonth), tonumber(rawDay)
	if not year or not month or not day then return nil end
	local rawHour, rawMinute = info.hour, info.minute
	local hour = not RE.IsSecret(rawHour) and tonumber(rawHour) or 0
	local minute = not RE.IsSecret(rawMinute) and tonumber(rawMinute) or 0

	return ((year * 100 + month) * 100 + day) * 10000 + hour * 100 + minute
end

function RE.MatchHoliday(event)
	if not RE.CanAccessTable(event) then return nil, event ~= nil end
	local rawEventID = event.eventID
	local eventIDSecret = RE.IsSecret(rawEventID)
	local eventID = not eventIDSecret and tonumber(rawEventID) or nil
	local rawTitle = event.title
	local titleSecret = RE.IsSecret(rawTitle)
	local title = not titleSecret and type(rawTitle) == "string" and rawTitle or nil
	for _, key in ipairs(RE.order) do
		local holiday = RE.holidays[key]
		if eventID and holiday.ids[eventID] then return key, false end
		if title then
			local name = TrainerSpells:Trans(holiday.label)
			if name and name ~= "" and title:find(name, 1, true) then return key, false end
		end
	end

	return nil, eventIDSecret or titleSecret
end

function RE.GetNow()
	if C_DateAndTime and C_DateAndTime.GetCurrentCalendarTime then
		local ok, now = pcall(C_DateAndTime.GetCurrentCalendarTime)
		if ok and RE.CanAccessTable(now) and not RE.IsSecret(now.year, now.month, now.monthDay) and type(now.year) == "number" and type(now.month) == "number" and type(now.monthDay) == "number" then
			return {
				year = now.year,
				month = now.month,
				monthDay = now.monthDay,
				hour = not RE.IsSecret(now.hour) and type(now.hour) == "number" and now.hour or 0,
				minute = not RE.IsSecret(now.minute) and type(now.minute) == "number" and now.minute or 0,
			}
		end
	end

	local stamp = date("*t")

	return {year = stamp.year, month = stamp.month, monthDay = stamp.day, hour = stamp.hour, minute = stamp.min}
end

function RE.InspectCalendarEvent(event, nowValue, active)
	if not RE.CanAccessTable(event) then return event ~= nil end
	local calType = event.calendarType
	if RE.IsSecret(calType) then return true end
	if calType ~= "HOLIDAY" then return false end
	local key, restricted = RE.MatchHoliday(event)
	if not key then return restricted end
	local startValue, endValue = RE.TimeValue(event.startTime), RE.TimeValue(event.endTime)
	if (not startValue or nowValue >= startValue) and (not endValue or nowValue <= endValue) then active[key] = true end

	return false
end

function RE.ScanCalendar(now)
	if not (C_Calendar and C_Calendar.GetMonthInfo and C_Calendar.GetNumDayEvents and C_Calendar.GetDayEvent) then return nil end
	if not RE.CanAccessTable(now) or RE.IsSecret(now.year, now.month, now.monthDay) or type(now.year) ~= "number" or type(now.month) ~= "number" or type(now.monthDay) ~= "number" then return nil end
	local okInfo, info = pcall(C_Calendar.GetMonthInfo, 0)
	if not okInfo or not RE.CanAccessTable(info) or RE.IsSecret(info.year, info.month) or type(info.year) ~= "number" or type(info.month) ~= "number" then return nil end
	local offset = (now.year - info.year) * 12 + (now.month - info.month)
	local okCount, count = pcall(C_Calendar.GetNumDayEvents, offset, now.monthDay)
	if not okCount or RE.IsSecret(count) or type(count) ~= "number" then return nil end
	if count == 0 and not RE.calendarReady then return nil end
	local active = {}
	for key in pairs(RE.holidays) do
		active[key] = false
	end

	local nowValue = RE.TimeValue(now)
	if not nowValue then return nil end
	local sawRestricted = false
	for index = 1, count do
		local okEvent, event = pcall(C_Calendar.GetDayEvent, offset, now.monthDay, index)
		if okEvent and RE.InspectCalendarEvent(event, nowValue, active) then sawRestricted = true end
	end

	if sawRestricted then
		for key, holiday in pairs(RE.holidays) do
			if not active[key] then
				if holiday.fixed then
					active[key] = RE.IsInFixedWindow(holiday.fixed, now)
				else
					active[key] = "unknown"
				end
			end
		end
	end

	return active
end

function RE.IsInFixedWindow(fixed, now)
	local value = now.month * 100 + now.monthDay
	local startValue = fixed.startMonth * 100 + fixed.startDay
	local endValue = fixed.endMonth * 100 + fixed.endDay
	if startValue <= endValue then return value >= startValue and value <= endValue end

	return value >= startValue or value <= endValue
end

function RE.Evaluate()
	local now = RE.GetNow()
	local active = RE.ScanCalendar(now)
	if active == nil then
		active = {}
		for key, holiday in pairs(RE.holidays) do
			if holiday.fixed then
				active[key] = RE.IsInFixedWindow(holiday.fixed, now)
			else
				active[key] = "unknown"
			end
		end
	end

	return active
end

function RE.GetActive()
	local stamp = GetTime and GetTime() or 0
	if RE.active == nil or RE.checkedAt == nil or stamp - RE.checkedAt >= RE.CACHE_SECONDS then
		RE.active = RE.Evaluate()
		RE.checkedAt = stamp
	end

	return RE.active
end

function RE.StatesDiffer(a, b)
	for key in pairs(RE.holidays) do
		if (a and a[key]) ~= (b and b[key]) then return true end
	end

	return false
end

function RE.Refresh()
	local previous = RE.active
	RE.active = RE.Evaluate()
	RE.checkedAt = GetTime and GetTime() or 0
	if not RE.StatesDiffer(previous, RE.active) then return end
	if TrainerSpells.RefreshRecipeMapPins then TrainerSpells:RefreshRecipeMapPins() end
	if TrainerSpells.RefreshRecipeNameplates then TrainerSpells:RefreshRecipeNameplates() end
	if TrainerSpells_ProfessionRefresh then TrainerSpells_ProfessionRefresh() end
end

function TrainerSpells:GetRecipeEventKey(data)
	if type(data) ~= "table" then return nil end
	local key = RE.recipeKeys[data]
	if key == nil then
		key = RE.ComputeRecipeKey(data)
		RE.recipeKeys[data] = key
	end

	return key or nil
end

function TrainerSpells:GetLocationEventKey(loc)
	return RE.GetLocationKey(loc)
end

function TrainerSpells:IsRecipeEventActive(key)
	if key == nil or RE.holidays[key] == nil then return true end

	return RE.GetActive()[key] ~= false
end

function TrainerSpells:IsRecipeEventKnownActive(key)
	return key ~= nil and RE.holidays[key] ~= nil and RE.GetActive()[key] == true
end

function TrainerSpells:GetRecipeEventName(key)
	local holiday = key and RE.holidays[key]
	if holiday == nil then return nil end

	return self:Trans(holiday.label)
end

function TrainerSpells:GetRecipeEventHint(key)
	local name = self:GetRecipeEventName(key)
	if name == nil then return nil end
	if self:IsRecipeEventKnownActive(key) then return "|cff40ff40" .. string.format(self:Trans("LID_EVENT_REQUIRED_ACTIVE"), name) .. "|r" end

	return "|cffff8040" .. string.format(self:Trans("LID_EVENT_REQUIRED_INACTIVE"), name) .. "|r"
end

function TrainerSpells:ShouldHideInactiveEventRecipes()
	return not TrainerSpells_Character or TrainerSpells_Character.hideInactiveEventRecipes ~= false
end

function TrainerSpells:IsRecipeEventHidden(key)
	return key ~= nil and self:ShouldHideInactiveEventRecipes() and not self:IsRecipeEventActive(key)
end

function TrainerSpells:IsRecipePhaseUnreleased(phase)
	if phase == nil or RE.unreleasedForeverPhases[phase] == nil then return false end
	return self.Pricing ~= nil and self.Pricing.IsForever ~= nil and self.Pricing.IsForever()
end

function TrainerSpells:ShouldHideUnreleasedPhaseRecipes()
	return not TrainerSpells_Character or TrainerSpells_Character.hideUnreleasedPhaseRecipes ~= false
end

function TrainerSpells:IsRecipePhaseHidden(phase)
	return phase ~= nil and self:ShouldHideUnreleasedPhaseRecipes() and self:IsRecipePhaseUnreleased(phase)
end

function TrainerSpells:GetRecipePhaseName(phase)
	local label = phase and RE.unreleasedForeverPhases[phase]
	if label == nil then return nil end

	return self:Trans(label)
end

function TrainerSpells:GetRecipePhaseHint(phase)
	if not self:IsRecipePhaseUnreleased(phase) then return nil end
	local name = self:GetRecipePhaseName(phase)
	if name == nil then return nil end

	return "|cffff8040" .. string.format(self:Trans("LID_PHASE_UNRELEASED_HINT"), name) .. "|r"
end

function TrainerSpells:ShouldHideUnmetRepRecipes()
	return not TrainerSpells_Character or TrainerSpells_Character.hideUnmetRepRecipes ~= false
end

function TrainerSpells:GetStandingLabel(standing)
	if type(standing) ~= "number" then return nil end
	local isFemale = UnitSex and UnitSex("player") == 3
	if isFemale then
		local female = _G["FACTION_STANDING_LABEL" .. standing .. "_FEMALE"]
		if type(female) == "string" and female ~= "" then return female end
	end

	local label = _G["FACTION_STANDING_LABEL" .. standing]
	if type(label) == "string" and label ~= "" then return label end

	return tostring(standing)
end

function TrainerSpells:GetPlayerFactionInfo(factionID)
	if type(factionID) ~= "number" or factionID <= 0 then return nil, nil end
	if C_Reputation and C_Reputation.GetFactionDataByID then
		local ok, data = pcall(C_Reputation.GetFactionDataByID, factionID)
		if ok and RE.CanAccessTable(data) then
			local name = not RE.IsSecret(data.name) and type(data.name) == "string" and data.name or nil
			local reaction = not RE.IsSecret(data.reaction) and type(data.reaction) == "number" and data.reaction or nil
			return name, reaction
		end
	elseif GetFactionInfoByID then
		local ok, name, _, standing = pcall(GetFactionInfoByID, factionID)
		if ok then
			local safeName = not RE.IsSecret(name) and type(name) == "string" and name or nil
			local safeStanding = not RE.IsSecret(standing) and type(standing) == "number" and standing or nil
			return safeName, safeStanding
		end
	end

	return nil, nil
end

function TrainerSpells:MeetsRecipeReputation(factionID, standing)
	if type(factionID) ~= "number" or factionID <= 0 or type(standing) ~= "number" or standing <= 0 then return true end
	local _, reaction = self:GetPlayerFactionInfo(factionID)

	return type(reaction) == "number" and reaction >= standing
end

function TrainerSpells:IsRecipeReputationHidden(factionID, standing)
	if type(factionID) ~= "number" or factionID <= 0 or type(standing) ~= "number" or standing <= 0 then return false end

	return self:ShouldHideUnmetRepRecipes() and not self:MeetsRecipeReputation(factionID, standing)
end

function TrainerSpells:GetRecipeReputationHint(factionID, standing)
	if type(factionID) ~= "number" or factionID <= 0 or type(standing) ~= "number" or standing <= 0 then return nil end
	local name, reaction = self:GetPlayerFactionInfo(factionID)
	name = (name and name ~= "") and name or RE.factionFallbackNames[factionID] or ("#" .. tostring(factionID))
	local standingLabel = self:GetStandingLabel(standing) or tostring(standing)
	local met = type(reaction) == "number" and reaction >= standing
	local color = met and "|cff40ff40" or "|cffff3333"

	return color .. string.format(self:Trans("LID_RECIPE_REQUIRES_REP"), name, standingLabel) .. "|r"
end

function TrainerSpells:GetRecipeReputationHints(entry, loc)
	if type(loc) == "table" then
		local fid = loc.repFactionID or (type(entry) == "table" and entry.repFactionID)
		local st = loc.repStanding or (type(entry) == "table" and entry.repStanding)
		local hint = self:GetRecipeReputationHint(fid, st)
		return hint and {hint} or nil
	end
	if type(entry) ~= "table" then return nil end
	if entry.repFactionID and entry.repStanding then
		local hint = self:GetRecipeReputationHint(entry.repFactionID, entry.repStanding)
		return hint and {hint} or nil
	end
	if type(entry.sourceLocations) ~= "table" then return nil end
	local hints, seen = {}, {}
	for _, location in ipairs(entry.sourceLocations) do
		if type(location) == "table" and location.repFactionID and location.repStanding then
			local key = tostring(location.repFactionID) .. ":" .. tostring(location.repStanding)
			if not seen[key] then
				seen[key] = true
				local hint = self:GetRecipeReputationHint(location.repFactionID, location.repStanding)
				if hint then table.insert(hints, hint) end
			end
		end
	end

	return #hints > 0 and hints or nil
end

function RE.IsSpecRemovedInClient(spellID)
	if not RE.removedInCataSpecs[spellID] then return false end
	local _, _, _, tocVersion = GetBuildInfo()

	return (tonumber(tocVersion) or 0) >= 40000
end

function TrainerSpells:IsRequirementSpellKnown(spellID)
	if type(spellID) ~= "number" then return true end
	if RE.IsSpecRemovedInClient(spellID) then return true end
	if IsPlayerSpell then
		local ok, known = pcall(IsPlayerSpell, spellID)
		if ok and known then return true end
	end
	if C_SpellBook and C_SpellBook.IsSpellKnown then
		local ok, known = pcall(C_SpellBook.IsSpellKnown, spellID)
		if ok and known then return true end
	end
	if IsSpellKnown then
		local ok, known = pcall(IsSpellKnown, spellID)
		if ok and known then return true end
	end

	return false
end

function TrainerSpells:MeetsRecipeRequirements(requires)
	if type(requires) ~= "table" or #requires == 0 then return true end
	for _, reqSpellID in ipairs(requires) do
		if not self:IsRequirementSpellKnown(reqSpellID) then return false end
	end

	return true
end

function TrainerSpells:GetRecipeRequirementHints(requires)
	if type(requires) ~= "table" or #requires == 0 then return nil end
	local hints, seen = {}, {}
	for _, reqSpellID in ipairs(requires) do
		if not RE.IsSpecRemovedInClient(reqSpellID) and not seen[reqSpellID] then
			seen[reqSpellID] = true
			local name = self.GetSpellInfo and self:GetSpellInfo(reqSpellID) or ("#" .. tostring(reqSpellID))
			local met = self:IsRequirementSpellKnown(reqSpellID)
			local color = met and "|cff40ff40" or "|cffff3333"
			table.insert(hints, color .. self:Trans("LID_REQUIRES") .. ": " .. name .. "|r")
		end
	end

	return #hints > 0 and hints or nil
end

function TrainerSpells:HasGossipLocation(entry, loc)
	if type(loc) == "table" then return loc.gossip == true end
	if type(entry) ~= "table" or type(entry.sourceLocations) ~= "table" then return false end
	for _, location in ipairs(entry.sourceLocations) do
		if type(location) == "table" and location.gossip == true then return true end
	end

	return false
end

local frame = CreateFrame("Frame")
for _, event in ipairs({"PLAYER_LOGIN", "CALENDAR_UPDATE_EVENT_LIST"}) do
	pcall(frame.RegisterEvent, frame, event)
end

frame:SetScript("OnEvent", function(_, event)
	if event == "PLAYER_LOGIN" then
		if C_Calendar and C_Calendar.OpenCalendar then pcall(C_Calendar.OpenCalendar) end
	else
		RE.calendarReady = true
	end

	RE.Refresh()
end)
