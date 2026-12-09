local _, TrainerSpells = ...
local SkillBar = {
    colors = {
        {1, 0.5, 0.25},
        {1, 1, 0},
        {0.25, 0.75, 0.25},
        {0.5, 0.5, 0.5},
    },
    fills = {
        {0.95, 0.42, 0.12},
        {0.95, 0.82, 0.08},
        {0.22, 0.72, 0.22},
        {0.42, 0.42, 0.42},
    },
    labelKeys = {"LID_SKILLBAR_ORANGE", "LID_SKILLBAR_YELLOW", "LID_SKILLBAR_GREEN", "LID_SKILLBAR_GREY"},
    trackHeight = 12,
    rightPadding = 30,
    forms = {},
    hookedForms = {},
}
TrainerSpells.SkillBar = SkillBar

function SkillBar.Decode(spellID)
    local data = TrainerSpells.SkillColorData
    local id = tonumber(spellID)
    local packed = data and id and data[id]
    if type(packed) ~= "number" then return nil end
    local grey = packed % 1000
    packed = (packed - grey) / 1000
    local green = packed % 1000
    packed = (packed - green) / 1000
    local yellow = packed % 1000
    local orange = (packed - yellow) / 1000
    return orange, yellow, green, grey
end

function SkillBar.GetBounds(bar)
    local values = bar.values
    local tail = math.max(3, math.ceil((values[4] - values[1]) * 0.12))
    return values[1], values[4] + tail
end

function SkillBar.Layout(bar)
    if not bar.values or not bar:IsShown() then return end
    local width = bar.track:GetWidth()
    if not width or width <= 0 then return end
    local low, high = SkillBar.GetBounds(bar)
    local span = math.max(1, high - low)
    local function X(value) return (math.max(low, math.min(high, value)) - low) / span * width end
    local bounds = {bar.values[1], bar.values[2], bar.values[3], bar.values[4], high}
    for index, segment in ipairs(bar.segments) do
        local left, right = X(bounds[index]), X(bounds[index + 1])
        if right - left > 0.5 then
            segment:ClearAllPoints()
            segment:SetPoint("TOPLEFT", bar.track, "TOPLEFT", left, 0)
            segment:SetSize(right - left, SkillBar.trackHeight)
            segment:Show()
        else
            segment:Hide()
        end
    end

    for index, separator in ipairs(bar.separators) do
        local x = X(bar.values[index + 1])
        if x > 0.5 and x < width - 0.5 and bar.values[index + 1] > bar.values[index] then
            separator:ClearAllPoints()
            separator:SetPoint("TOP", bar.track, "TOPLEFT", x, 0)
            separator:Show()
        else
            separator:Hide()
        end
    end

    local lastX
    for index, label in ipairs(bar.labels) do
        local value = bar.values[index]
        local x = X(value)
        if (index < 4 and value == bar.values[index + 1]) or (lastX and x - lastX < 20) then
            label:Hide()
        else
            label:ClearAllPoints()
            label:SetPoint("TOP", bar.track, "BOTTOMLEFT", x, -2)
            label:SetText(value)
            label:Show()
            lastX = x
        end
    end

    if bar.skill then
        bar.marker:ClearAllPoints()
        bar.marker:SetPoint("CENTER", bar.track, "LEFT", X(bar.skill), 0)
        bar.marker:Show()
        bar.markerShade:Show()
    else
        bar.marker:Hide()
        bar.markerShade:Hide()
    end
end

function SkillBar.ShowTooltip(bar)
    if not bar.values then return end
    local values = bar.values
    GameTooltip:SetOwner(bar, "ANCHOR_RIGHT")
    GameTooltip:SetText(TrainerSpells:Trans("LID_SKILLBAR_TITLE"))
    for index = 1, 3 do
        if values[index + 1] > values[index] then
            local color = SkillBar.colors[index]
            GameTooltip:AddLine(TrainerSpells:Trans(SkillBar.labelKeys[index]):format(values[index], values[index + 1] - 1), color[1], color[2], color[3])
        end
    end

    local grey = SkillBar.colors[4]
    GameTooltip:AddLine(TrainerSpells:Trans(SkillBar.labelKeys[4]):format(values[4]), grey[1], grey[2], grey[3])
    if bar.skill then GameTooltip:AddLine(TrainerSpells:Trans("LID_SKILLBAR_YOU"):format(bar.skill), 1, 1, 1) end
    GameTooltip:Show()
end

function SkillBar.ApplyGradient(texture, color)
    local r, g, b = color[1], color[2], color[3]
    texture:SetColorTexture(1, 1, 1, 1)
    if CreateColor and pcall(texture.SetGradient, texture, "VERTICAL", CreateColor(r * 0.55, g * 0.55, b * 0.55, 1), CreateColor(r, g, b, 1)) then return end
    if pcall(texture.SetGradient, texture, "VERTICAL", r * 0.55, g * 0.55, b * 0.55, r, g, b) then return end
    texture:SetVertexColor(r, g, b)
end

function SkillBar.Create(parent)
    local bar = CreateFrame("Frame", nil, parent)
    bar:SetHeight(SkillBar.trackHeight + 16)
    bar.track = CreateFrame("Frame", nil, bar)
    bar.track:SetPoint("TOPLEFT", bar, "TOPLEFT", 0, 0)
    bar.track:SetPoint("TOPRIGHT", bar, "TOPRIGHT", 0, 0)
    bar.track:SetHeight(SkillBar.trackHeight)
    bar.border = bar.track:CreateTexture(nil, "BACKGROUND", nil, 0)
    bar.border:SetPoint("TOPLEFT", bar.track, "TOPLEFT", -1, 1)
    bar.border:SetPoint("BOTTOMRIGHT", bar.track, "BOTTOMRIGHT", 1, -1)
    bar.border:SetColorTexture(0, 0, 0, 1)
    bar.background = bar.track:CreateTexture(nil, "BACKGROUND", nil, 1)
    bar.background:SetAllPoints(bar.track)
    bar.background:SetColorTexture(0.08, 0.08, 0.08, 1)
    bar.segments = {}
    bar.labels = {}
    for index, color in ipairs(SkillBar.colors) do
        local segment = bar.track:CreateTexture(nil, "ARTWORK", nil, 0)
        SkillBar.ApplyGradient(segment, SkillBar.fills[index])
        bar.segments[index] = segment
        local label = bar:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
        label:SetTextColor(color[1], color[2], color[3])
        bar.labels[index] = label
    end

    bar.gloss = bar.track:CreateTexture(nil, "ARTWORK", nil, 2)
    bar.gloss:SetPoint("TOPLEFT", bar.track, "TOPLEFT", 0, 0)
    bar.gloss:SetPoint("TOPRIGHT", bar.track, "TOPRIGHT", 0, 0)
    bar.gloss:SetHeight(math.floor(SkillBar.trackHeight / 2))
    bar.gloss:SetColorTexture(1, 1, 1, 0.12)
    bar.separators = {}
    for index = 1, 3 do
        local separator = bar.track:CreateTexture(nil, "ARTWORK", nil, 3)
        separator:SetColorTexture(0, 0, 0, 0.85)
        separator:SetSize(1, SkillBar.trackHeight)
        bar.separators[index] = separator
    end

    bar.markerShade = bar.track:CreateTexture(nil, "OVERLAY", nil, 1)
    bar.markerShade:SetColorTexture(0, 0, 0, 1)
    bar.marker = bar.track:CreateTexture(nil, "OVERLAY", nil, 2)
    bar.marker:SetColorTexture(1, 1, 1, 1)
    bar.marker:SetSize(2, SkillBar.trackHeight + 6)
    bar.markerShade:SetPoint("TOPLEFT", bar.marker, "TOPLEFT", -1, 1)
    bar.markerShade:SetPoint("BOTTOMRIGHT", bar.marker, "BOTTOMRIGHT", 1, -1)
    bar:EnableMouse(true)
    bar:SetScript("OnEnter", SkillBar.ShowTooltip)
    bar:SetScript("OnLeave", GameTooltip_Hide)
    bar:SetScript("OnSizeChanged", SkillBar.Layout)
    bar:SetScript("OnShow", SkillBar.Layout)
    bar:Hide()
    return bar
end

function SkillBar.SetRecipe(bar, spellID, skill)
    local orange, yellow, green, grey = SkillBar.Decode(spellID)
    if not orange then
        bar.values = nil
        bar:Hide()
        return false
    end

    bar.values = {orange, yellow, green, grey}
    bar.skill = tonumber(skill)
    bar:Show()
    SkillBar.Layout(bar)
    return true
end

function SkillBar.GetModernSkill()
    local info = ProfessionsFrame and (ProfessionsFrame.GetProfessionInfo and ProfessionsFrame:GetProfessionInfo() or ProfessionsFrame.professionInfo)
    return type(info) == "table" and tonumber(info.skillLevel) or nil
end

function SkillBar.GetSchematicWidth(form)
    local formWidth = form:GetWidth()
    local formLeft = form:GetLeft()
    local textLeft = form.OutputText:GetLeft()
    if not formWidth or formWidth <= 0 or not formLeft or not textLeft then return nil end
    local offset = textLeft - formLeft
    local width = formWidth - offset - SkillBar.rightPadding
    if offset <= 0 or width < 120 then return nil end
    return math.floor(width)
end

function SkillBar.FitSchematic(form)
    local bar = SkillBar.forms[form]
    if not bar then return end
    bar:SetWidth(SkillBar.GetSchematicWidth(form) or bar.fallbackWidth)
    SkillBar.Layout(bar)
end

function SkillBar.FitSchematicLater(form)
    SkillBar.FitSchematic(form)
    if C_Timer and C_Timer.After then C_Timer.After(0, function() SkillBar.FitSchematic(form) end) end
end

function SkillBar.UpdateSchematic(form)
    local bar = SkillBar.forms[form]
    local info = form.GetRecipeInfo and form:GetRecipeInfo()
    local recipeID = type(info) == "table" and info.recipeID or nil
    if recipeID and not form.isInspection and form.OutputText then
        if not bar then
            bar = SkillBar.Create(form)
            bar:SetPoint("TOPLEFT", form.OutputText, "BOTTOMLEFT", 0, -6)
            bar.fallbackWidth = 300
            bar:SetWidth(bar.fallbackWidth)
            SkillBar.forms[form] = bar
            form:HookScript("OnShow", SkillBar.FitSchematicLater)
            form:HookScript("OnSizeChanged", SkillBar.FitSchematicLater)
        end

        if SkillBar.SetRecipe(bar, recipeID, SkillBar.GetModernSkill()) then
            SkillBar.FitSchematicLater(form)
            if form.RequiredTools and form.RequiredTools:IsShown() then
                form.RequiredTools:ClearAllPoints()
                form.RequiredTools:SetPoint("TOPLEFT", bar, "BOTTOMLEFT", 0, -3)
            end
            return
        end
    end

    if bar then bar:Hide() end
end

function SkillBar.HookSchematicForms()
    local page = ProfessionsFrame and ProfessionsFrame.CraftingPage
    local form = page and page.SchematicForm
    if not form or SkillBar.hookedForms[form] or type(form.Init) ~= "function" then return end
    SkillBar.hookedForms[form] = true
    hooksecurefunc(form, "Init", SkillBar.UpdateSchematic)
end

function SkillBar.GetClassicSpellID(index)
    if not index or not GetTradeSkillRecipeLink then return nil end
    local link = GetTradeSkillRecipeLink(index)
    if type(link) ~= "string" then return nil end
    return tonumber(link:match("enchant:(%d+)") or link:match("spell:(%d+)"))
end

function SkillBar.UpdateClassic(index)
    local label = _G["TradeSkillReagentLabel"]
    local parent = _G["TradeSkillDetailScrollChildFrame"]
    if not label or not parent then return end
    local bar = SkillBar.classicBar
    if not bar then
        bar = SkillBar.Create(parent)
        bar:SetWidth(270)
        SkillBar.classicBar = bar
    end

    local point, relativeTo, relativePoint, x, y = label:GetPoint(1)
    if point and relativeTo ~= bar then SkillBar.classicAnchor = {point = point, relativeTo = relativeTo, relativePoint = relativePoint, x = x or 0, y = y or 0} end
    local anchor = SkillBar.classicAnchor
    local rank = GetTradeSkillLine and select(2, GetTradeSkillLine()) or nil
    if anchor and SkillBar.SetRecipe(bar, SkillBar.GetClassicSpellID(index), rank) then
        bar:ClearAllPoints()
        bar:SetPoint("TOPLEFT", anchor.relativeTo or parent, anchor.relativePoint, anchor.x, anchor.y - 2)
        label:ClearAllPoints()
        label:SetPoint("TOPLEFT", bar, "BOTTOMLEFT", 0, -6)
    else
        bar:Hide()
        if anchor and relativeTo == bar then
            label:ClearAllPoints()
            label:SetPoint(anchor.point, anchor.relativeTo or parent, anchor.relativePoint, anchor.x, anchor.y)
        end
    end

    local scroll = _G["TradeSkillDetailScrollFrame"]
    if scroll and scroll.UpdateScrollChildRect then scroll:UpdateScrollChildRect() end
end

function SkillBar.HookClassic()
    if SkillBar.classicHooked or type(_G["TradeSkillFrame_SetSelection"]) ~= "function" then return end
    SkillBar.classicHooked = true
    hooksecurefunc("TradeSkillFrame_SetSelection", SkillBar.UpdateClassic)
end

function SkillBar.Refresh()
    for form, bar in pairs(SkillBar.forms) do
        if bar:IsShown() then SkillBar.UpdateSchematic(form) end
    end

    if SkillBar.classicBar and SkillBar.classicBar:IsShown() and GetTradeSkillSelectionIndex then SkillBar.UpdateClassic(GetTradeSkillSelectionIndex()) end
end

local frame = CreateFrame("Frame")
for _, event in ipairs({"ADDON_LOADED", "PLAYER_LOGIN", "SKILL_LINES_CHANGED", "TRADE_SKILL_UPDATE", "TRADE_SKILL_LIST_UPDATE"}) do
    pcall(frame.RegisterEvent, frame, event)
end

frame:SetScript("OnEvent", function(_, event)
    if event == "ADDON_LOADED" or event == "PLAYER_LOGIN" then
        SkillBar.HookSchematicForms()
        SkillBar.HookClassic()
    else
        SkillBar.Refresh()
    end
end)

SkillBar.HookSchematicForms()
SkillBar.HookClassic()
