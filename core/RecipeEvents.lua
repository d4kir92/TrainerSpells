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

function RE.TimeValue(info)
	if type(info) ~= "table" then return nil end
	local year, month, day = tonumber(info.year), tonumber(info.month), tonumber(info.monthDay)
	if not year or not month or not day then return nil end

	return ((year * 100 + month) * 100 + day) * 10000 + (tonumber(info.hour) or 0) * 100 + (tonumber(info.minute) or 0)
end

function RE.MatchHoliday(event)
	local eventID = tonumber(event.eventID)
	local title = type(event.title) == "string" and event.title or nil
	for _, key in ipairs(RE.order) do
		local holiday = RE.holidays[key]
		if eventID and holiday.ids[eventID] then return key end
		if title then
			local name = TrainerSpells:Trans(holiday.label)
			if name and name ~= "" and title:find(name, 1, true) then return key end
		end
	end

	return nil
end

function RE.GetNow()
	if C_DateAndTime and C_DateAndTime.GetCurrentCalendarTime then
		local ok, now = pcall(C_DateAndTime.GetCurrentCalendarTime)
		if ok and type(now) == "table" and now.year then return now end
	end

	local stamp = date("*t")

	return {year = stamp.year, month = stamp.month, monthDay = stamp.day, hour = stamp.hour, minute = stamp.min}
end

function RE.ScanCalendar(now)
	if not (C_Calendar and C_Calendar.GetMonthInfo and C_Calendar.GetNumDayEvents and C_Calendar.GetDayEvent) then return nil end
	local okInfo, info = pcall(C_Calendar.GetMonthInfo, 0)
	if not okInfo or type(info) ~= "table" or not info.year or not info.month then return nil end
	local offset = (now.year - info.year) * 12 + (now.month - info.month)
	local okCount, count = pcall(C_Calendar.GetNumDayEvents, offset, now.monthDay)
	if not okCount or type(count) ~= "number" then return nil end
	if count == 0 and not RE.calendarReady then return nil end
	local active = {}
	for key in pairs(RE.holidays) do
		active[key] = false
	end

	local nowValue = RE.TimeValue(now)
	if not nowValue then return nil end
	for index = 1, count do
		local okEvent, event = pcall(C_Calendar.GetDayEvent, offset, now.monthDay, index)
		if okEvent and type(event) == "table" and event.calendarType == "HOLIDAY" then
			local key = RE.MatchHoliday(event)
			if key then
				local startValue, endValue = RE.TimeValue(event.startTime), RE.TimeValue(event.endTime)
				if (not startValue or nowValue >= startValue) and (not endValue or nowValue <= endValue) then active[key] = true end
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
