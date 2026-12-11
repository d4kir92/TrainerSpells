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
    hexColors = {"ff8040", "ffff00", "40bf40", "808080"},
    classicDifficulties = {
        optimal = 1,
        medium = 2,
        easy = 3,
        trivial = 4,
    },
    trackHeight = 10,
    barHeight = 26,
    tooltipBarHeight = 36,
    rightPadding = 30,
    forms = {},
    hookedForms = {},
    hookedHosts = {},
    tooltipBars = {},
    tooltipAttached = {},
    evalCache = {},
}
TrainerSpells.SkillBar = SkillBar

function SkillBar.IsSecret(value)
    if value == nil then return false end
    if TrainerSpells.IsSecret then return TrainerSpells:IsSecret(value) end
    return issecretvalue ~= nil and issecretvalue(value) == true
end

function SkillBar.SafeNumber(value)
    if value == nil or SkillBar.IsSecret(value) or type(value) ~= "number" then return nil end
    return value
end

function SkillBar.SafePositive(value)
    local num = SkillBar.SafeNumber(value)
    if not num or num <= 0 then return nil end
    return num
end

function SkillBar.SafeToNumber(value)
    if value == nil or SkillBar.IsSecret(value) then return nil end
    return tonumber(value)
end

function SkillBar.SafeString(value)
    if value == nil or SkillBar.IsSecret(value) or type(value) ~= "string" then return nil end
    return value
end

function SkillBar.SetBarWidth(bar, width)
    local safeW = SkillBar.SafePositive(width)
    if not safeW then return nil end
    bar.targetWidth = safeW
    bar:SetWidth(safeW)
    return safeW
end

function SkillBar.IsListEnabled()
    local pricing = TrainerSpells.CraftPricing
    if pricing and pricing.IsListEnabled then return pricing.IsListEnabled() end
    return true
end

function SkillBar.IsDetailEnabled()
    local pricing = TrainerSpells.CraftPricing
    if pricing and pricing.IsDetailEnabled then return pricing.IsDetailEnabled() end
    return true
end

function SkillBar.Decode(spellID)
    local data = TrainerSpells.SkillColorData
    local id = SkillBar.SafeToNumber(spellID)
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
    if not bar or not bar.values then return end
    local shown = bar:IsShown()
    if SkillBar.IsSecret(shown) or not shown then return end
    local width = SkillBar.SafePositive(bar.track and bar.track:GetWidth()) or SkillBar.SafePositive(bar:GetWidth()) or SkillBar.SafePositive(bar.targetWidth)
    if not width then return end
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
        if (index < 4 and value == bar.values[index + 1]) or (lastX and x - lastX < 22) then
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
        local markerX = X(bar.skill)
        bar.marker:ClearAllPoints()
        bar.marker:SetPoint("CENTER", bar.track, "LEFT", markerX, 0)
        bar.marker:Show()
        bar.markerShade:Show()
        if bar.youLabel then
            bar.youLabel:SetText(TrainerSpells:Trans("LID_SKILLBAR_YOU"):format(bar.skill))
            local labelW = SkillBar.SafePositive(bar.youLabel:GetStringWidth()) or 40
            local halfW = math.ceil(labelW / 2)
            local clampedX = math.max(halfW, math.min(width - halfW, markerX))
            bar.youLabel:ClearAllPoints()
            bar.youLabel:SetPoint("TOP", bar.track, "BOTTOMLEFT", clampedX, -14)
            bar.youLabel:Show()
        end
    else
        bar.marker:Hide()
        bar.markerShade:Hide()
        if bar.youLabel then bar.youLabel:Hide() end
    end
end

function SkillBar.GetChance(orange, yellow, green, grey, skill)
    skill = SkillBar.SafeToNumber(skill)
    if not skill or not grey then return nil, nil end
    if skill >= grey or (orange and orange >= grey) then return 0, 4 end
    if skill < yellow then return 100, 1 end
    local span = grey - yellow
    if span <= 0 then return 0, 4 end
    local chance = math.max(1, math.min(100, math.floor((grey - skill) / span * 100 + 0.5)))
    return chance, skill < green and 2 or 3
end

function SkillBar.GetRecipeChance(spellID, skill, difficultyIndex)
    if difficultyIndex == 4 then return nil, nil end
    local orange, yellow, green, grey = SkillBar.Decode(spellID)
    if orange then
        local chance, colorIndex = SkillBar.GetChance(orange, yellow, green, grey, skill)
        if difficultyIndex == 1 then return 100, 1 end
        if chance and chance > 0 then return chance, difficultyIndex or colorIndex end
    elseif difficultyIndex == 1 then
        return 100, 1
    end

    return nil, nil
end

function SkillBar.FormatRangeChance(values, index)
    if index == 1 then return " (100%)" end
    if index == 4 then return " (0%)" end
    local high = SkillBar.GetChance(values[1], values[2], values[3], values[4], values[index])
    local low = SkillBar.GetChance(values[1], values[2], values[3], values[4], values[index + 1] - 1)
    if not high or not low then return "" end
    if high == low then return (" (%d%%)"):format(high) end
    return (" (%d%%-%d%%)"):format(high, low)
end

function SkillBar.GetModernDifficulty(relativeDifficulty)
    local difficultyEnum = Enum and Enum.TradeskillRelativeDifficulty
    if not difficultyEnum or relativeDifficulty == nil then return nil end
    if relativeDifficulty == difficultyEnum.Optimal then return 1 end
    if relativeDifficulty == difficultyEnum.Medium then return 2 end
    if relativeDifficulty == difficultyEnum.Easy then return 3 end
    if relativeDifficulty == difficultyEnum.Trivial then return 4 end
    return nil
end

function SkillBar.FormatProfitTag(profit, perSkill)
    local pricing = TrainerSpells.CraftPricing
    if not pricing or type(profit) ~= "number" then return "" end
    local key = perSkill and "LID_SKILLBAR_PROFIT_PERSKILL" or "LID_SKILLBAR_PROFIT_PERCRAFT"
    return (" (%s)"):format(TrainerSpells:Trans(key):format(pricing.FormatSignedColoredMoney(profit)))
end

function SkillBar.AppendTooltipDetails(tooltip, values, skill, evalResult, addLeadingBlank)
    if not tooltip or not values then return end
    if addLeadingBlank then tooltip:AddLine(" ") end
    for index = 1, 3 do
        if values[index + 1] > values[index] then
            local color = SkillBar.colors[index]
            local line = TrainerSpells:Trans(SkillBar.labelKeys[index]):format(values[index], values[index + 1] - 1) .. SkillBar.FormatRangeChance(values, index)
            tooltip:AddLine(line, color[1], color[2], color[3])
        end
    end

    local grey = SkillBar.colors[4]
    tooltip:AddLine(TrainerSpells:Trans(SkillBar.labelKeys[4]):format(values[4]) .. SkillBar.FormatRangeChance(values, 4), grey[1], grey[2], grey[3])
    if skill then
        local text = TrainerSpells:Trans("LID_SKILLBAR_YOU"):format(skill)
        local chance, colorIndex = SkillBar.GetChance(values[1], values[2], values[3], values[4], skill)
        if chance and colorIndex then text = text .. (" (|cff%s%d%%|r)"):format(SkillBar.hexColors[colorIndex], chance) end
        tooltip:AddLine(text, 1, 1, 1)
    end

    local pricing = TrainerSpells.CraftPricing
    if not pricing or type(evalResult) ~= "table" then return end
    local hasPrices = evalResult.reagentTotal or evalResult.vendorSellTotal or evalResult.ahSellTotal or evalResult.soldPerDay
    if not hasPrices then return end
    tooltip:AddLine(" ")
    if evalResult.reagentTotal then tooltip:AddDoubleLine(TrainerSpells:Trans("LID_SKILLBAR_REAGENTS"), pricing.FormatMoney(evalResult.reagentTotal), 1, 0.82, 0, 1, 1, 1) end
    if evalResult.vendorSellTotal then
        local profit = evalResult.perSkill and evalResult.vendorProfitPerSkill or evalResult.vendorProfit
        local right = pricing.FormatMoney(evalResult.vendorSellTotal) .. SkillBar.FormatProfitTag(profit, evalResult.perSkill)
        tooltip:AddDoubleLine(TrainerSpells:Trans("LID_SKILLBAR_VENDOR_SELL"), right, 1, 0.82, 0, 1, 1, 1)
    end

    if evalResult.ahSellTotal then
        local profit = evalResult.perSkill and evalResult.ahProfitPerSkill or evalResult.ahProfit
        local right = pricing.FormatMoney(evalResult.ahSellTotal) .. SkillBar.FormatProfitTag(profit, evalResult.perSkill)
        tooltip:AddDoubleLine(TrainerSpells:Trans("LID_SKILLBAR_AH_PRICE"), right, 1, 0.82, 0, 1, 1, 1)
    end

    if evalResult.soldPerDay then
        tooltip:AddDoubleLine(TrainerSpells:Trans("LID_SKILLBAR_TSM_SOLD_PER_DAY"), ("%.2f"):format(evalResult.soldPerDay), 1, 0.82, 0, 1, 1, 1)
    end
end

function SkillBar.GetTooltipBar(tooltip)
    local bar = SkillBar.tooltipBars[tooltip]
    if bar then return bar end
    bar = SkillBar.Create(tooltip, true, true)
    local level = SkillBar.SafeNumber(tooltip.GetFrameLevel and tooltip:GetFrameLevel()) or 1
    bar:SetFrameLevel(level + 2)
    SkillBar.tooltipBars[tooltip] = bar
    local function ClearTooltipBar(self)
        SkillBar.tooltipAttached[self] = nil
        bar:Hide()
    end

    if tooltip:HasScript("OnTooltipCleared") then tooltip:HookScript("OnTooltipCleared", ClearTooltipBar) end
    tooltip:HookScript("OnHide", ClearTooltipBar)
    return bar
end

function SkillBar.FitTooltipBar(tooltip, bar)
    if not tooltip or not bar then return end
    if tooltip.IsForbidden and tooltip:IsForbidden() then return end
    local tipShown = tooltip:IsShown()
    local barShown = bar:IsShown()
    if SkillBar.IsSecret(tipShown) or not tipShown or SkillBar.IsSecret(barShown) or not barShown then return end
    local tooltipW = SkillBar.SafePositive(tooltip.GetWidth and tooltip:GetWidth())
    local width = tooltipW and math.max(160, math.floor(tooltipW - 24)) or bar.targetWidth or 236
    SkillBar.SetBarWidth(bar, width)
    SkillBar.Layout(bar)
end

function SkillBar.AttachTooltipBar(tooltip, spellID, skill, values, evalResult, reshow)
    if not tooltip or not values or SkillBar.tooltipAttached[tooltip] then return end
    if tooltip.IsForbidden and tooltip:IsForbidden() then return end
    SkillBar.tooltipAttached[tooltip] = true
    tooltip:AddLine(" ")
    local startLine = (SkillBar.SafeNumber(tooltip.NumLines and tooltip:NumLines()) or 0) + 1
    tooltip:AddLine(" ")
    tooltip:AddLine(" ")
    tooltip:AddLine(" ")
    local chance, colorIndex
    if skill then chance, colorIndex = SkillBar.GetChance(values[1], values[2], values[3], values[4], skill) end
    if chance and colorIndex then
        local color = SkillBar.colors[colorIndex]
        tooltip:AddLine(TrainerSpells:Trans("LID_SKILLBAR_CHANCE_LINE"):format(chance), color[1], color[2], color[3])
    end

    local pricing = TrainerSpells.CraftPricing
    if pricing and type(evalResult) == "table" then
        local hasPrices = evalResult.reagentTotal or evalResult.vendorSellTotal or evalResult.ahSellTotal or evalResult.soldPerDay
        if hasPrices then
            tooltip:AddLine(" ")
            if evalResult.reagentTotal then tooltip:AddDoubleLine(TrainerSpells:Trans("LID_SKILLBAR_REAGENTS"), pricing.FormatMoney(evalResult.reagentTotal), 1, 0.82, 0, 1, 1, 1) end
            if evalResult.vendorSellTotal then
                local profit = evalResult.perSkill and evalResult.vendorProfitPerSkill or evalResult.vendorProfit
                local right = pricing.FormatMoney(evalResult.vendorSellTotal) .. SkillBar.FormatProfitTag(profit, evalResult.perSkill)
                tooltip:AddDoubleLine(TrainerSpells:Trans("LID_SKILLBAR_VENDOR_SELL"), right, 1, 0.82, 0, 1, 1, 1)
            end

            if evalResult.ahSellTotal then
                local profit = evalResult.perSkill and evalResult.ahProfitPerSkill or evalResult.ahProfit
                local right = pricing.FormatMoney(evalResult.ahSellTotal) .. SkillBar.FormatProfitTag(profit, evalResult.perSkill)
                tooltip:AddDoubleLine(TrainerSpells:Trans("LID_SKILLBAR_AH_PRICE"), right, 1, 0.82, 0, 1, 1, 1)
            end

            if evalResult.soldPerDay then
                tooltip:AddDoubleLine(TrainerSpells:Trans("LID_SKILLBAR_TSM_SOLD_PER_DAY"), ("%.2f"):format(evalResult.soldPerDay), 1, 0.82, 0, 1, 1, 1)
            end
        end
    end

    if reshow and tooltip.Show then tooltip:Show() end
    local tipName = SkillBar.SafeString(tooltip.GetName and tooltip:GetName())
    local anchorLine = tipName and _G[tipName .. "TextLeft" .. startLine] or nil
    local bar = SkillBar.GetTooltipBar(tooltip)
    bar:ClearAllPoints()
    if anchorLine then
        bar:SetPoint("TOPLEFT", anchorLine, "TOPLEFT", 0, -2)
    else
        bar:SetPoint("BOTTOMLEFT", tooltip, "BOTTOMLEFT", 12, 26)
    end

    local tooltipW = SkillBar.SafePositive(tooltip.GetWidth and tooltip:GetWidth())
    SkillBar.SetBarWidth(bar, math.max(180, math.floor((tooltipW or 260) - 24)))
    SkillBar.SetRecipe(bar, spellID, skill)
    if C_Timer and C_Timer.After then C_Timer.After(0, function() SkillBar.FitTooltipBar(tooltip, bar) end) end
end

function SkillBar.AppendRecipeItemTooltip(tooltip, spellID, skill)
    if not SkillBar.IsDetailEnabled() or not tooltip or not spellID then return end
    local orange, yellow, green, grey = SkillBar.Decode(spellID)
    if not orange then return end
    SkillBar.AttachTooltipBar(tooltip, spellID, SkillBar.SafeToNumber(skill), {orange, yellow, green, grey}, nil, false)
end

function SkillBar.AttachOutputTooltip(tooltip, recipeID, reshow)
    if not SkillBar.IsDetailEnabled() or not tooltip or SkillBar.tooltipAttached[tooltip] then return end
    if tooltip.IsForbidden and tooltip:IsForbidden() then return end
    local bar
    if not recipeID then
        local owner = tooltip.GetOwner and tooltip:GetOwner()
        if owner and not SkillBar.IsSecret(owner) then
            for form, formBar in pairs(SkillBar.forms) do
                if form.OutputIcon == owner and formBar and formBar.values then
                    bar = formBar
                    recipeID = formBar.recipeContext and formBar.recipeContext.recipeID or nil
                    break
                end
            end

            if not bar and owner == _G["TradeSkillSkillIcon"] and SkillBar.classicBar and SkillBar.classicBar.values then
                bar = SkillBar.classicBar
                recipeID = bar.recipeContext and bar.recipeContext.recipeID or nil
            end
        end
    end

    if not recipeID then return end
    local orange, yellow, green, grey = SkillBar.Decode(recipeID)
    if not orange then return end
    local values = {orange, yellow, green, grey}
    local skill = bar and bar.skill or SkillBar.GetModernSkill() or (GetTradeSkillLine and select(2, GetTradeSkillLine()) or nil)
    local chance = skill and SkillBar.GetChance(orange, yellow, green, grey, skill) or nil
    local context = bar and bar.recipeContext or {recipeID = recipeID, skill = skill, isClassic = false}
    local _, evalResult = SkillBar.EvaluateContext(context, chance)
    SkillBar.AttachTooltipBar(tooltip, recipeID, skill, values, evalResult, reshow)
end

function SkillBar.HookGameTooltip()
    if SkillBar.gameTooltipHooked or not GameTooltip then return end
    SkillBar.gameTooltipHooked = true
    if type(GameTooltip.SetRecipeResultItem) == "function" then
        hooksecurefunc(GameTooltip, "SetRecipeResultItem", function(tooltip, recipeID)
            SkillBar.AttachOutputTooltip(tooltip, SkillBar.SafeToNumber(recipeID), true)
        end)
    end

    if type(GameTooltip.SetRecipeResultItemForOrder) == "function" then
        hooksecurefunc(GameTooltip, "SetRecipeResultItemForOrder", function(tooltip, recipeID)
            SkillBar.AttachOutputTooltip(tooltip, SkillBar.SafeToNumber(recipeID), true)
        end)
    end

    if type(GameTooltip.SetTradeSkillItem) == "function" then
        hooksecurefunc(GameTooltip, "SetTradeSkillItem", function(tooltip, skillIndex, reagentIndex)
            if reagentIndex ~= nil then return end
            SkillBar.AttachOutputTooltip(tooltip, SkillBar.GetClassicSpellID(skillIndex), true)
        end)
    end

    if TooltipDataProcessor and TooltipDataProcessor.AddTooltipPostCall and Enum and Enum.TooltipDataType then
        TooltipDataProcessor.AddTooltipPostCall(Enum.TooltipDataType.Item, function(tooltip)
            if tooltip == GameTooltip then SkillBar.AttachOutputTooltip(tooltip, nil, false) end
        end)
    elseif GameTooltip:HasScript("OnTooltipSetItem") then
        GameTooltip:HookScript("OnTooltipSetItem", function(tooltip)
            SkillBar.AttachOutputTooltip(tooltip, nil, false)
        end)
    end
end

function SkillBar.EvaluateContext(context, chance)
    local pricing = TrainerSpells.CraftPricing
    if not pricing or type(context) ~= "table" then return nil, nil end
    local recipeData = context.recipeData
    if not recipeData then
        if context.isClassic then
            recipeData = pricing.GetClassicRecipeData(context.skillIndex, context.recipeID)
        elseif context.recipeID then
            recipeData = pricing.GetModernRecipeData(context.recipeID, context.recipeInfo)
        end
    end

    if not recipeData then return nil, nil end
    return recipeData, pricing.Evaluate(recipeData, chance)
end

function SkillBar.GetCachedRowEval(cacheKey, context, chance)
    local pricing = TrainerSpells.CraftPricing
    if not pricing or not pricing.HasActivePriceAddon() then return nil end
    if cacheKey and SkillBar.evalCache[cacheKey] ~= nil then return SkillBar.evalCache[cacheKey] or nil end
    local _, evalResult = SkillBar.EvaluateContext(context, chance)
    if cacheKey then SkillBar.evalCache[cacheKey] = evalResult or false end
    return evalResult
end

function SkillBar.ShowTooltip(bar)
    if not bar.values then return end
    local chance = bar.skill and SkillBar.GetChance(bar.values[1], bar.values[2], bar.values[3], bar.values[4], bar.skill) or nil
    local _, evalResult = SkillBar.EvaluateContext(bar.recipeContext, chance)
    GameTooltip:SetOwner(bar, "ANCHOR_RIGHT")
    GameTooltip:SetText(TrainerSpells:Trans("LID_SKILLBAR_TITLE"))
    SkillBar.AppendTooltipDetails(GameTooltip, bar.values, bar.skill, evalResult, false)
    GameTooltip:Show()
end

function SkillBar.ApplyGradient(texture, color)
    local r, g, b = color[1], color[2], color[3]
    texture:SetColorTexture(1, 1, 1, 1)
    if CreateColor and pcall(texture.SetGradient, texture, "VERTICAL", CreateColor(r * 0.55, g * 0.55, b * 0.55, 1), CreateColor(r, g, b, 1)) then return end
    if pcall(texture.SetGradient, texture, "VERTICAL", r * 0.55, g * 0.55, b * 0.55, r, g, b) then return end
    texture:SetVertexColor(r, g, b)
end

function SkillBar.Create(parent, nonInteractive, showYou)
    local bar = CreateFrame("Frame", nil, parent)
    bar:SetHeight(showYou and SkillBar.tooltipBarHeight or SkillBar.barHeight)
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
    bar.marker:SetSize(2, SkillBar.trackHeight + 4)
    bar.markerShade:SetPoint("TOPLEFT", bar.marker, "TOPLEFT", -1, 1)
    bar.markerShade:SetPoint("BOTTOMRIGHT", bar.marker, "BOTTOMRIGHT", 1, -1)
    if showYou then
        bar.youLabel = bar:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
        bar.youLabel:SetTextColor(0.85, 0.85, 0.85)
        bar.youLabel:Hide()
    end
    if not nonInteractive then
        bar:EnableMouse(true)
        bar:SetScript("OnEnter", SkillBar.ShowTooltip)
        bar:SetScript("OnLeave", GameTooltip_Hide)
    end

    bar:SetScript("OnSizeChanged", SkillBar.Layout)
    bar:SetScript("OnShow", SkillBar.Layout)
    bar:Hide()
    return bar
end

function SkillBar.SetRecipe(bar, spellID, skill, recipeContext)
    local orange, yellow, green, grey = SkillBar.Decode(spellID)
    if not orange then
        bar.values = nil
        bar.recipeContext = nil
        bar:Hide()
        return false
    end

    bar.values = {orange, yellow, green, grey}
    bar.skill = SkillBar.SafeToNumber(skill)
    bar.recipeContext = recipeContext
    bar:Show()
    SkillBar.Layout(bar)
    return true
end

function SkillBar.GetRecipeTooltip()
    if SkillBar.recipeTooltip then return SkillBar.recipeTooltip end
    local template = BackdropTemplateMixin and "BackdropTemplate" or nil
    local tip = CreateFrame("Frame", "TrainerSpellsRecipeTooltip", UIParent, template)
    tip:SetFrameStrata("TOOLTIP")
    tip:SetClampedToScreen(true)
    if tip.SetBackdrop then
        tip:SetBackdrop({
            bgFile = "Interface\\Tooltips\\UI-Tooltip-Background",
            edgeFile = "Interface\\Tooltips\\UI-Tooltip-Border",
            tile = true,
            tileSize = 16,
            edgeSize = 14,
            insets = {left = 3, right = 3, top = 3, bottom = 3},
        })
        tip:SetBackdropColor(0.05, 0.05, 0.08, 0.95)
        tip:SetBackdropBorderColor(0.55, 0.52, 0.45, 0.95)
    else
        local bg = tip:CreateTexture(nil, "BACKGROUND")
        bg:SetAllPoints(tip)
        bg:SetColorTexture(0.05, 0.05, 0.08, 0.95)
    end

    tip.title = tip:CreateFontString(nil, "OVERLAY", "GameFontNormalLarge")
    tip.title:SetJustifyH("LEFT")
    tip.subtitle = tip:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
    tip.subtitle:SetJustifyH("LEFT")
    tip.subtitle:SetTextColor(0.75, 0.75, 0.75)
    tip.bar = SkillBar.Create(tip, true, true)
    tip.chanceLine = tip:CreateFontString(nil, "OVERLAY", "GameFontHighlight")
    tip.chanceLine:SetJustifyH("LEFT")
    tip.descLine = tip:CreateFontString(nil, "OVERLAY", "GameFontNormalSmall")
    tip.descLine:SetJustifyH("LEFT")
    tip.descLine:SetTextColor(0.1, 1, 0.1)
    tip.descLine:SetWordWrap(true)
    tip.divider = tip:CreateTexture(nil, "ARTWORK")
    tip.divider:SetHeight(1)
    tip.divider:SetColorTexture(1, 1, 1, 0.15)
    tip.rows = {}
    tip.footerNote = tip:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
    tip.footerNote:SetJustifyH("LEFT")
    tip.footerNote:SetTextColor(0.6, 0.6, 0.6)
    tip.footerNote:SetWordWrap(true)
    tip:Hide()
    SkillBar.recipeTooltip = tip
    return tip
end

function SkillBar.GetTooltipRow(tip, index)
    local row = tip.rows[index]
    if row then return row end
    row = CreateFrame("Frame", nil, tip)
    row:SetHeight(15)
    row.left = row:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
    row.left:SetJustifyH("LEFT")
    row.left:SetPoint("LEFT", row, "LEFT", 0, 0)
    row.right = row:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
    row.right:SetJustifyH("RIGHT")
    row.right:SetPoint("RIGHT", row, "RIGHT", 0, 0)
    tip.rows[index] = row
    return row
end

function SkillBar.HideRecipeTooltip(owner)
    local tip = SkillBar.recipeTooltip
    if not tip then return end
    if owner and tip.owner ~= owner then return end
    tip.owner = nil
    tip:Hide()
end

function SkillBar.GetQualityColor(quality)
    local colors = _G["ITEM_QUALITY_COLORS"]
    if type(quality) == "number" and colors and colors[quality] then return colors[quality].r, colors[quality].g, colors[quality].b end
    return 1, 1, 1
end

function SkillBar.ShowRecipeTooltip(button)
    if not SkillBar.IsListEnabled() or not button or not button.tsRecipeContext then return end
    local context = button.tsRecipeContext
    local pricing = TrainerSpells.CraftPricing
    local orange, yellow, green, grey = SkillBar.Decode(context.recipeID)
    local chance, colorIndex
    if orange then
        chance, colorIndex = SkillBar.GetChance(orange, yellow, green, grey, context.skill)
    elseif context.diff == 1 then
        chance, colorIndex = 100, 1
    elseif context.diff == 4 then
        chance, colorIndex = 0, 4
    end

    local recipeData, evalResult = SkillBar.EvaluateContext(context, chance)
    local hasPricing = evalResult and (#evalResult.reagents > 0 or evalResult.vendorSellTotal or evalResult.ahSellTotal or evalResult.soldPerDay)
    if not orange and not hasPricing and not (recipeData and recipeData.description) then
        SkillBar.HideRecipeTooltip()
        return
    end

    local tip = SkillBar.GetRecipeTooltip()
    tip.owner = button
    local pad = 12
    local contentW = 320
    local titleText = (recipeData and recipeData.name and recipeData.name ~= "") and recipeData.name or (context.name or "")
    local quality = pricing and pricing.GetItemQuality(recipeData and recipeData.outputItemID, recipeData and recipeData.outputLink, context.recipeID) or nil
    local qr, qg, qb = SkillBar.GetQualityColor(quality)
    tip.title:SetText(titleText)
    tip.title:SetTextColor(qr, qg, qb)
    contentW = math.max(contentW, math.ceil(SkillBar.SafeNumber(tip.title:GetStringWidth()) or 0))
    local rowSpecs = {}
    if evalResult and pricing then
        for _, reagent in ipairs(evalResult.reagents) do
            local left = reagent.quantity > 1 and ("%s x%d"):format(reagent.name, reagent.quantity) or reagent.name
            local right
            if reagent.totalPrice then
                right = pricing.FormatMoney(reagent.totalPrice)
                if reagent.source then right = right .. " |cff999999(" .. reagent.source .. ")|r" end
            else
                right = "|cff888888?|r"
            end

            table.insert(rowSpecs, {left = left, right = right, lr = 1, lg = 1, lb = 1})
        end

        if evalResult.reagentTotal then
            table.insert(rowSpecs, {left = TrainerSpells:Trans("LID_SKILLBAR_REAGENTS"), right = pricing.FormatMoney(evalResult.reagentTotal), lr = 1, lg = 0.82, lb = 0})
        end

        if evalResult.vendorSellTotal then
            local profit = evalResult.perSkill and evalResult.vendorProfitPerSkill or evalResult.vendorProfit
            local right = pricing.FormatMoney(evalResult.vendorSellTotal) .. SkillBar.FormatProfitTag(profit, evalResult.perSkill)
            table.insert(rowSpecs, {left = TrainerSpells:Trans("LID_SKILLBAR_VENDOR_SELL"), right = right, lr = 1, lg = 0.82, lb = 0})
        end

        if evalResult.ahSellTotal then
            local profit = evalResult.perSkill and evalResult.ahProfitPerSkill or evalResult.ahProfit
            local right = pricing.FormatMoney(evalResult.ahSellTotal) .. SkillBar.FormatProfitTag(profit, evalResult.perSkill)
            table.insert(rowSpecs, {left = TrainerSpells:Trans("LID_SKILLBAR_AH_PRICE"), right = right, lr = 1, lg = 0.82, lb = 0})
        end

        if evalResult.soldPerDay then
            table.insert(rowSpecs, {left = TrainerSpells:Trans("LID_SKILLBAR_TSM_SOLD_PER_DAY"), right = ("%.2f"):format(evalResult.soldPerDay), lr = 1, lg = 0.82, lb = 0})
        end
    end

    for index, spec in ipairs(rowSpecs) do
        local row = SkillBar.GetTooltipRow(tip, index)
        row.left:SetText(spec.left)
        row.left:SetTextColor(spec.lr, spec.lg, spec.lb)
        row.right:SetText(spec.right)
        row.right:SetTextColor(1, 1, 1)
        local rowW = math.ceil((SkillBar.SafeNumber(row.left:GetStringWidth()) or 0) + (SkillBar.SafeNumber(row.right:GetStringWidth()) or 0) + 18)
        contentW = math.max(contentW, rowW)
    end

    contentW = math.min(440, contentW)
    local y = -pad
    tip.title:ClearAllPoints()
    tip.title:SetPoint("TOPLEFT", tip, "TOPLEFT", pad, y)
    tip.title:SetWidth(contentW)
    y = y - math.ceil(SkillBar.SafeNumber(tip.title:GetStringHeight()) or 18) - 2
    if orange then
        tip.subtitle:SetText(TrainerSpells:Trans("LID_SKILLBAR_RANGE_START"):format(orange))
        tip.subtitle:ClearAllPoints()
        tip.subtitle:SetPoint("TOPLEFT", tip, "TOPLEFT", pad, y)
        tip.subtitle:SetWidth(contentW)
        tip.subtitle:Show()
        y = y - math.ceil(SkillBar.SafeNumber(tip.subtitle:GetStringHeight()) or 12) - 6
        tip.bar:ClearAllPoints()
        tip.bar:SetPoint("TOPLEFT", tip, "TOPLEFT", pad, y)
        SkillBar.SetBarWidth(tip.bar, contentW)
        SkillBar.SetRecipe(tip.bar, context.recipeID, context.skill, context)
        y = y - SkillBar.tooltipBarHeight - 4
    else
        tip.subtitle:Hide()
        tip.bar:Hide()
    end

    if chance and colorIndex then
        local color = SkillBar.colors[colorIndex]
        tip.chanceLine:SetText(TrainerSpells:Trans("LID_SKILLBAR_CHANCE_LINE"):format(chance))
        tip.chanceLine:SetTextColor(color[1], color[2], color[3])
        tip.chanceLine:ClearAllPoints()
        tip.chanceLine:SetPoint("TOPLEFT", tip, "TOPLEFT", pad, y)
        tip.chanceLine:SetWidth(contentW)
        tip.chanceLine:Show()
        y = y - math.ceil(SkillBar.SafeNumber(tip.chanceLine:GetStringHeight()) or 14) - 4
    else
        tip.chanceLine:Hide()
    end

    local desc = recipeData and recipeData.description
    if type(desc) == "string" and desc ~= "" then
        tip.descLine:SetWidth(contentW)
        tip.descLine:SetText(desc)
        tip.descLine:ClearAllPoints()
        tip.descLine:SetPoint("TOPLEFT", tip, "TOPLEFT", pad, y)
        tip.descLine:Show()
        y = y - math.ceil(SkillBar.SafeNumber(tip.descLine:GetStringHeight()) or 14) - 6
    else
        tip.descLine:Hide()
    end

    if #rowSpecs > 0 then
        tip.divider:ClearAllPoints()
        tip.divider:SetPoint("TOPLEFT", tip, "TOPLEFT", pad, y)
        tip.divider:SetWidth(contentW)
        tip.divider:Show()
        y = y - 7
    else
        tip.divider:Hide()
    end

    for index, row in ipairs(tip.rows) do
        if index <= #rowSpecs then
            row:ClearAllPoints()
            row:SetPoint("TOPLEFT", tip, "TOPLEFT", pad, y)
            row:SetWidth(contentW)
            row:Show()
            y = y - 16
        else
            row:Hide()
        end
    end

    if evalResult and evalResult.soldPerDay then
        tip.footerNote:SetWidth(contentW)
        tip.footerNote:SetText(TrainerSpells:Trans("LID_SKILLBAR_TSM_SOLD_PER_DAY_DESC"))
        tip.footerNote:ClearAllPoints()
        tip.footerNote:SetPoint("TOPLEFT", tip, "TOPLEFT", pad, y - 2)
        tip.footerNote:Show()
        y = y - math.ceil(SkillBar.SafeNumber(tip.footerNote:GetStringHeight()) or 14) - 4
    else
        tip.footerNote:Hide()
    end

    local totalW = contentW + pad * 2
    local totalH = math.abs(y) + pad
    tip:SetSize(totalW, totalH)
    local host = context.isClassic and _G["TradeSkillFrame"] or ProfessionsFrame
    tip:ClearAllPoints()
    if host and host:IsShown() then
        local screenW = SkillBar.SafePositive(UIParent and UIParent:GetWidth()) or 1920
        local hostRight = SkillBar.SafeNumber(host:GetRight()) or 0
        if hostRight + totalW + 12 <= screenW then
            tip:SetPoint("TOPLEFT", host, "TOPRIGHT", 6, -4)
        else
            tip:SetPoint("TOPRIGHT", host, "TOPLEFT", -6, -4)
        end
    else
        tip:SetPoint("TOPLEFT", button, "TOPRIGHT", 12, 0)
    end

    tip:Show()
end

function SkillBar.HookRowHover(button)
    if not button or button.tsHoverHooked then return end
    button.tsHoverHooked = true
    button:HookScript("OnEnter", function(sel) SkillBar.ShowRecipeTooltip(sel) end)
    button:HookScript("OnLeave", function(sel) SkillBar.HideRecipeTooltip(sel) end)
end

function SkillBar.HookHostHide(host)
    if not host or SkillBar.hookedHosts[host] then return end
    SkillBar.hookedHosts[host] = true
    host:HookScript("OnHide", function() SkillBar.HideRecipeTooltip() end)
end

function SkillBar.GetModernSkill()
    local info = ProfessionsFrame and (ProfessionsFrame.GetProfessionInfo and ProfessionsFrame:GetProfessionInfo() or ProfessionsFrame.professionInfo)
    if type(info) == "table" and tonumber(info.skillLevel) then return tonumber(info.skillLevel) end
    if C_TradeSkillUI and C_TradeSkillUI.GetChildProfessionInfo then
        info = C_TradeSkillUI.GetChildProfessionInfo()
        if type(info) == "table" and tonumber(info.skillLevel) and info.skillLevel > 0 then return tonumber(info.skillLevel) end
    end

    if C_TradeSkillUI and C_TradeSkillUI.GetBaseProfessionInfo then
        info = C_TradeSkillUI.GetBaseProfessionInfo()
        if type(info) == "table" and tonumber(info.skillLevel) then return tonumber(info.skillLevel) end
    end

    return nil
end

function SkillBar.SetRowOverlay(button, chance, colorIndex, profit)
    local label = button.tsSkillChance
    local pricing = TrainerSpells.CraftPricing
    local chanceText = (chance and chance > 0 and colorIndex) and ("|cff%s%d%%|r"):format(SkillBar.hexColors[colorIndex], chance) or nil
    local profitText = (pricing and type(profit) == "number") and pricing.FormatCompactProfit(profit) or nil
    if not chanceText and not profitText then
        if label then label:Hide() end
        return nil
    end

    if not label then
        label = button:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
        label:SetJustifyH("RIGHT")
        label:SetPoint("RIGHT", button, "RIGHT", -6, 0)
        button.tsSkillChance = label
    end

    local text
    if chanceText and profitText then
        text = chanceText .. " |cff888888·|r " .. profitText
    else
        text = chanceText or profitText
    end

    label:SetTextColor(1, 1, 1)
    label:SetText(text)
    label:Show()
    return label
end

function SkillBar.CanShowModernSkillUps()
    if not C_TradeSkillUI then return true end
    if C_TradeSkillUI.IsTradeSkillGuild and C_TradeSkillUI.IsTradeSkillGuild() then return false end
    if C_TradeSkillUI.IsNPCCrafting and C_TradeSkillUI.IsNPCCrafting() then return false end
    if C_TradeSkillUI.IsRuneforging and C_TradeSkillUI.IsRuneforging() then return false end
    return true
end

function SkillBar.UpdateModernRow(button, node)
    if not button then return end
    SkillBar.HookRowHover(button)
    SkillBar.HookHostHide(ProfessionsFrame)
    if not SkillBar.IsListEnabled() then
        button.tsRecipeContext = nil
        SkillBar.SetRowOverlay(button, nil, nil, nil)
        return
    end

    local treeNode = node or (button.GetElementData and button:GetElementData())
    local elementData = treeNode and (treeNode.GetData and treeNode:GetData() or treeNode.data)
    local rawInfo = type(elementData) == "table" and elementData.recipeInfo or nil
    if type(rawInfo) ~= "table" then
        button.tsRecipeContext = nil
        SkillBar.SetRowOverlay(button, nil, nil, nil)
        return
    end

    local recipeInfo = (Professions and Professions.GetHighestLearnedRecipe and Professions.GetHighestLearnedRecipe(rawInfo)) or rawInfo
    if recipeInfo.disabled or not SkillBar.CanShowModernSkillUps() then
        button.tsRecipeContext = nil
        SkillBar.SetRowOverlay(button, nil, nil, nil)
        return
    end

    local skill = SkillBar.GetModernSkill()
    local diff = SkillBar.GetModernDifficulty(recipeInfo.relativeDifficulty)
    local chance, colorIndex
    if recipeInfo.canSkillUp then chance, colorIndex = SkillBar.GetRecipeChance(recipeInfo.recipeID, skill, diff) end
    local context = {
        recipeID = recipeInfo.recipeID,
        recipeInfo = recipeInfo,
        name = recipeInfo.name,
        skill = skill,
        diff = diff,
        isClassic = false,
    }
    button.tsRecipeContext = context
    local cacheKey = ("m:%s:%s"):format(tostring(recipeInfo.recipeID), tostring(chance or 0))
    local evalResult = SkillBar.GetCachedRowEval(cacheKey, context, chance)
    local label = SkillBar.SetRowOverlay(button, chance, colorIndex, evalResult and evalResult.listProfit or nil)
    if label and button.Label then
        local overlayWidth = math.ceil(SkillBar.SafeNumber(label:GetStringWidth()) or 0) + 10
        local countShown = button.Count and button.Count:IsShown()
        local countWidth = (countShown and not SkillBar.IsSecret(countShown)) and math.ceil(SkillBar.SafeNumber(button.Count:GetStringWidth()) or 0) or 0
        local skillUpsWidth = button.SkillUps and (SkillBar.SafeNumber(button.SkillUps:GetWidth()) or 0) or 0
        local buttonWidth = SkillBar.SafePositive(button:GetWidth())
        local labelWidth = SkillBar.SafePositive(button.Label:GetWidth())
        local maxWidth = buttonWidth and (buttonWidth - (overlayWidth + countWidth + 10 + skillUpsWidth)) or 0
        if maxWidth > 20 and labelWidth and labelWidth > maxWidth then button.Label:SetWidth(maxWidth) end
    end
end

function SkillBar.HookModernList()
    if SkillBar.modernListHooked or not ProfessionsRecipeListRecipeMixin or type(ProfessionsRecipeListRecipeMixin.Init) ~= "function" then return end
    SkillBar.modernListHooked = true
    hooksecurefunc(ProfessionsRecipeListRecipeMixin, "Init", SkillBar.UpdateModernRow)
end

function SkillBar.RefreshModernList()
    local recipeList = ProfessionsFrame and ProfessionsFrame.CraftingPage and ProfessionsFrame.CraftingPage.RecipeList
    local scrollBox = recipeList and recipeList.ScrollBox
    if scrollBox and scrollBox.ForEachFrame then scrollBox:ForEachFrame(function(button) SkillBar.UpdateModernRow(button) end) end
end

function SkillBar.GetSchematicWidth(form)
    local formWidth = SkillBar.SafePositive(form:GetWidth())
    local formLeft = SkillBar.SafeNumber(form:GetLeft())
    local textLeft = SkillBar.SafeNumber(form.OutputText:GetLeft())
    if not formWidth or not formLeft or not textLeft then return nil end
    local offset = textLeft - formLeft
    local width = formWidth - offset - SkillBar.rightPadding
    if offset <= 0 or width < 120 then return nil end
    return math.floor(width)
end

function SkillBar.FitSchematic(form)
    local bar = SkillBar.forms[form]
    if not bar then return end
    SkillBar.SetBarWidth(bar, SkillBar.GetSchematicWidth(form) or bar.fallbackWidth)
    SkillBar.Layout(bar)
end

function SkillBar.FitSchematicLater(form)
    SkillBar.FitSchematic(form)
    if C_Timer and C_Timer.After then C_Timer.After(0, function() SkillBar.FitSchematic(form) end) end
end

function SkillBar.RestoreSchematicTools(form, bar)
    local anchor = bar and bar.origToolsAnchor
    if anchor and form and form.RequiredTools then
        form.RequiredTools:ClearAllPoints()
        form.RequiredTools:SetPoint(anchor.point, anchor.relativeTo, anchor.relativePoint, anchor.x, anchor.y)
    end
end

function SkillBar.UpdateSchematic(form)
    local bar = SkillBar.forms[form]
    SkillBar.HookGameTooltip()
    if not SkillBar.IsDetailEnabled() then
        if bar then
            bar:Hide()
            SkillBar.RestoreSchematicTools(form, bar)
        end
        return
    end

    local info = form.GetRecipeInfo and form:GetRecipeInfo()
    local recipeID = type(info) == "table" and info.recipeID or nil
    if recipeID and not form.isInspection and form.OutputText then
        if not bar then
            bar = SkillBar.Create(form)
            bar:SetPoint("TOPLEFT", form.OutputText, "BOTTOMLEFT", 0, -4)
            bar.fallbackWidth = 300
            SkillBar.SetBarWidth(bar, bar.fallbackWidth)
            SkillBar.forms[form] = bar
            form:HookScript("OnShow", SkillBar.FitSchematicLater)
            form:HookScript("OnSizeChanged", SkillBar.FitSchematicLater)
        end

        if form.RequiredTools then
            local pt, rel, relPt, x, y = form.RequiredTools:GetPoint(1)
            if pt and not SkillBar.IsSecret(rel) and rel ~= bar then bar.origToolsAnchor = {point = pt, relativeTo = rel, relativePoint = relPt, x = x or 0, y = y or 0} end
        end

        local skill = SkillBar.GetModernSkill()
        local context = {
            recipeID = recipeID,
            recipeInfo = info,
            name = info.name,
            skill = skill,
            isClassic = false,
        }
        if SkillBar.SetRecipe(bar, recipeID, skill, context) then
            SkillBar.FitSchematicLater(form)
            if form.RequiredTools and form.RequiredTools:IsShown() then
                form.RequiredTools:ClearAllPoints()
                form.RequiredTools:SetPoint("TOPLEFT", bar, "BOTTOMLEFT", 0, -2)
            end
            return
        end
    end

    if bar then
        bar:Hide()
        SkillBar.RestoreSchematicTools(form, bar)
    end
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
    SkillBar.HookGameTooltip()
    local bar = SkillBar.classicBar
    if not SkillBar.IsDetailEnabled() then
        if bar then
            bar:Hide()
            local anchor = SkillBar.classicAnchor
            if anchor then
                label:ClearAllPoints()
                label:SetPoint(anchor.point, anchor.relativeTo or parent, anchor.relativePoint, anchor.x, anchor.y)
            end
        end
        return
    end

    if not bar then
        bar = SkillBar.Create(parent)
        SkillBar.SetBarWidth(bar, 270)
        SkillBar.classicBar = bar
    end

    local point, relativeTo, relativePoint, x, y = label:GetPoint(1)
    if point and not SkillBar.IsSecret(relativeTo) and relativeTo ~= bar then SkillBar.classicAnchor = {point = point, relativeTo = relativeTo, relativePoint = relativePoint, x = x or 0, y = y or 0} end
    local anchor = SkillBar.classicAnchor
    local rank = GetTradeSkillLine and select(2, GetTradeSkillLine()) or nil
    local spellID = SkillBar.GetClassicSpellID(index)
    local context = {
        recipeID = spellID,
        skillIndex = index,
        skill = rank,
        isClassic = true,
    }
    if anchor and SkillBar.SetRecipe(bar, spellID, rank, context) then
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

function SkillBar.UpdateClassicList()
    if not GetTradeSkillInfo then return end
    SkillBar.HookHostHide(_G["TradeSkillFrame"])
    local enabled = SkillBar.IsListEnabled()
    local rank = GetTradeSkillLine and select(2, GetTradeSkillLine()) or nil
    local offset = (FauxScrollFrame_GetOffset and _G["TradeSkillListScrollFrame"]) and FauxScrollFrame_GetOffset(_G["TradeSkillListScrollFrame"]) or 0
    local count = _G["TRADE_SKILLS_DISPLAYED"] or 8
    for index = 1, count do
        local button = _G["TradeSkillSkill" .. index]
        if button then
            SkillBar.HookRowHover(button)
            if enabled and button:IsShown() then
                local skillIndex = button:GetID()
                if not skillIndex or skillIndex <= 0 then skillIndex = index + offset end
                local skillName, skillType = GetTradeSkillInfo(skillIndex)
                local diff = skillType and SkillBar.classicDifficulties[skillType] or nil
                if diff then
                    local spellID = SkillBar.GetClassicSpellID(skillIndex)
                    local chance, colorIndex
                    if diff < 4 then chance, colorIndex = SkillBar.GetRecipeChance(spellID, rank, diff) end
                    local context = {
                        recipeID = spellID,
                        skillIndex = skillIndex,
                        name = skillName,
                        skill = rank,
                        diff = diff,
                        isClassic = true,
                    }
                    button.tsRecipeContext = context
                    local cacheKey = ("c:%s:%s:%s"):format(tostring(skillIndex), tostring(spellID or 0), tostring(chance or 0))
                    local evalResult = SkillBar.GetCachedRowEval(cacheKey, context, chance)
                    SkillBar.SetRowOverlay(button, chance, colorIndex, evalResult and evalResult.listProfit or nil)
                else
                    button.tsRecipeContext = nil
                    SkillBar.SetRowOverlay(button, nil, nil, nil)
                end
            else
                button.tsRecipeContext = nil
                SkillBar.SetRowOverlay(button, nil, nil, nil)
            end
        end
    end
end

function SkillBar.HookClassic()
    if not SkillBar.classicHooked and type(_G["TradeSkillFrame_SetSelection"]) == "function" then
        SkillBar.classicHooked = true
        hooksecurefunc("TradeSkillFrame_SetSelection", SkillBar.UpdateClassic)
    end

    if not SkillBar.classicListHooked and type(_G["TradeSkillFrame_Update"]) == "function" then
        SkillBar.classicListHooked = true
        hooksecurefunc("TradeSkillFrame_Update", SkillBar.UpdateClassicList)
    end
end

function SkillBar.IsProfessionOpen()
    return (ProfessionsFrame and ProfessionsFrame:IsShown()) or (_G["TradeSkillFrame"] and _G["TradeSkillFrame"]:IsShown()) or false
end

function SkillBar.Refresh()
    SkillBar.evalCache = {}
    for form in pairs(SkillBar.forms) do
        SkillBar.UpdateSchematic(form)
    end

    SkillBar.RefreshModernList()
    if GetTradeSkillSelectionIndex and (_G["TradeSkillFrame"] and _G["TradeSkillFrame"]:IsShown()) then SkillBar.UpdateClassic(GetTradeSkillSelectionIndex()) end
    if _G["TradeSkillFrame"] and _G["TradeSkillFrame"]:IsShown() then SkillBar.UpdateClassicList() end
    if SkillBar.recipeTooltip and SkillBar.recipeTooltip:IsShown() then
        if SkillBar.IsListEnabled() and SkillBar.recipeTooltip.owner then
            SkillBar.ShowRecipeTooltip(SkillBar.recipeTooltip.owner)
        else
            SkillBar.HideRecipeTooltip()
        end
    end
end

function SkillBar.ScheduleRefresh()
    if SkillBar.refreshPending then return end
    if C_Timer and C_Timer.After then
        SkillBar.refreshPending = true
        C_Timer.After(0.15, function()
            SkillBar.refreshPending = false
            if SkillBar.IsProfessionOpen() then SkillBar.Refresh() end
        end)
    elseif SkillBar.IsProfessionOpen() then
        SkillBar.Refresh()
    end
end

local frame = CreateFrame("Frame")
for _, event in ipairs({"ADDON_LOADED", "PLAYER_LOGIN", "SKILL_LINES_CHANGED", "TRADE_SKILL_SHOW", "TRADE_SKILL_UPDATE", "TRADE_SKILL_LIST_UPDATE", "GET_ITEM_INFO_RECEIVED"}) do
    pcall(frame.RegisterEvent, frame, event)
end

frame:SetScript("OnEvent", function(_, event)
    if event == "GET_ITEM_INFO_RECEIVED" then
        if SkillBar.IsProfessionOpen() then SkillBar.ScheduleRefresh() end
        return
    end

    if TrainerSpells.CraftPricing then TrainerSpells.CraftPricing.RegisterPriceCallbacks(SkillBar.ScheduleRefresh) end
    SkillBar.HookSchematicForms()
    SkillBar.HookModernList()
    SkillBar.HookClassic()
    if event == "ADDON_LOADED" or event == "PLAYER_LOGIN" then
        if TrainerSpells.SettingsWindow and TrainerSpells.SettingsWindow.UpdateDependencies then TrainerSpells.SettingsWindow:UpdateDependencies() end
        if SkillBar.IsProfessionOpen() then SkillBar.Refresh() end
    else
        SkillBar.Refresh()
    end
end)

if TrainerSpells.CraftPricing then TrainerSpells.CraftPricing.RegisterPriceCallbacks(SkillBar.ScheduleRefresh) end
SkillBar.HookGameTooltip()
SkillBar.HookSchematicForms()
SkillBar.HookModernList()
SkillBar.HookClassic()
