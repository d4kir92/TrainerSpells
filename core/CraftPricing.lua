local _, TrainerSpells = ...
local CraftPricing = {
    callerID = "TrainerSpells",
    goldIcon = "|TInterface\\MoneyFrame\\UI-GoldIcon:11:11:1:0|t",
    silverIcon = "|TInterface\\MoneyFrame\\UI-SilverIcon:11:11:1:0|t",
    copperIcon = "|TInterface\\MoneyFrame\\UI-CopperIcon:11:11:1:0|t",
    auctionatorHooked = false,
}
TrainerSpells.CraftPricing = CraftPricing

local function IsAddonLoaded(name)
    local check = C_AddOns and C_AddOns.IsAddOnLoaded or IsAddOnLoaded
    return check and check(name) and true or false
end

local function GetItemInfoCompat(item)
    if not item then return nil end
    local fn = C_Item and C_Item.GetItemInfo or GetItemInfo
    if not fn then return nil end
    return fn(item)
end

function CraftPricing.IsSkillUpForeverLoaded()
    return IsAddonLoaded("SkillUpForever")
end

function CraftPricing.IsListEnabled()
    if CraftPricing.IsSkillUpForeverLoaded() then return false end
    return not TrainerSpells_Character or TrainerSpells_Character.skillUpList ~= false
end

function CraftPricing.IsDetailEnabled()
    if CraftPricing.IsSkillUpForeverLoaded() then return false end
    return not TrainerSpells_Character or TrainerSpells_Character.skillUpDetail ~= false
end

function CraftPricing.GetPriceSourceMode()
    local mode = TrainerSpells_Character and TrainerSpells_Character.craftPriceSource
    if mode == "tsm" or mode == "auctionator" then return mode end
    return "auto"
end

function CraftPricing.IsTSMAvailable()
    local api = _G["TSM_API"]
    return type(api) == "table" and type(api.GetCustomPriceValue) == "function"
end

function CraftPricing.IsAuctionatorAvailable()
    local atr = _G["Auctionator"]
    return type(atr) == "table" and type(atr.API) == "table" and type(atr.API.v1) == "table" and type(atr.API.v1.GetAuctionPriceByItemID) == "function"
end

function CraftPricing.HasActivePriceAddon()
    local mode = CraftPricing.GetPriceSourceMode()
    if mode == "tsm" then return CraftPricing.IsTSMAvailable() end
    if mode == "auctionator" then return CraftPricing.IsAuctionatorAvailable() end
    return CraftPricing.IsTSMAvailable() or CraftPricing.IsAuctionatorAvailable()
end

local function ToTSMItemString(itemID, itemLink)
    local api = _G["TSM_API"]
    if itemLink and api and type(api.ToItemString) == "function" then
        local ok, str = pcall(api.ToItemString, itemLink)
        if ok and type(str) == "string" and str ~= "" then return str end
    end

    if itemID then return "i:" .. itemID end
    return nil
end

local function QueryTSM(priceKey, itemID, itemLink)
    if not CraftPricing.IsTSMAvailable() then return nil end
    local itemStr = ToTSMItemString(itemID, itemLink)
    if not itemStr then return nil end
    local ok, value = pcall(_G["TSM_API"].GetCustomPriceValue, priceKey, itemStr)
    if ok and type(value) == "number" and value > 0 then return value end
    return nil
end

local function QueryAuctionatorAuction(itemID)
    if not itemID or not CraftPricing.IsAuctionatorAvailable() then return nil end
    local ok, value = pcall(_G["Auctionator"].API.v1.GetAuctionPriceByItemID, CraftPricing.callerID, itemID)
    if ok and type(value) == "number" and value > 0 then return value end
    return nil
end

local function QueryAuctionatorVendor(itemID)
    if not itemID or not CraftPricing.IsAuctionatorAvailable() then return nil end
    local fn = _G["Auctionator"].API.v1.GetVendorPriceByItemID
    if type(fn) ~= "function" then return nil end
    local ok, value = pcall(fn, CraftPricing.callerID, itemID)
    if ok and type(value) == "number" and value > 0 then return value end
    return nil
end

function CraftPricing.GetAuctionPrice(itemID, itemLink)
    if not itemID then return nil, nil end
    local mode = CraftPricing.GetPriceSourceMode()
    if mode ~= "auctionator" and CraftPricing.IsTSMAvailable() then
        local price = QueryTSM("dbminbuyout", itemID, itemLink) or QueryTSM("dbmarket", itemID, itemLink)
        if price then return price, "TradeSkillMaster" end
    end

    if mode ~= "tsm" and CraftPricing.IsAuctionatorAvailable() then
        local price = QueryAuctionatorAuction(itemID)
        if price then return price, "Auctionator" end
    end

    return nil, nil
end

function CraftPricing.GetReagentPrice(itemID, itemLink)
    if not itemID then return nil, nil end
    local mode = CraftPricing.GetPriceSourceMode()
    local vendorBuy
    if mode ~= "auctionator" and CraftPricing.IsTSMAvailable() then vendorBuy = QueryTSM("vendorbuy", itemID, itemLink) end
    if not vendorBuy and mode ~= "tsm" and CraftPricing.IsAuctionatorAvailable() then vendorBuy = QueryAuctionatorVendor(itemID) end
    local ahPrice, ahSource = CraftPricing.GetAuctionPrice(itemID, itemLink)
    if vendorBuy and (not ahPrice or vendorBuy <= ahPrice) then return vendorBuy, TrainerSpells:Trans("LID_SOURCETYPE_VENDOR") end
    return ahPrice, ahSource
end

function CraftPricing.GetTSMSoldPerDay(itemID, itemLink)
    if not itemID or CraftPricing.GetPriceSourceMode() == "auctionator" or not CraftPricing.IsTSMAvailable() then return nil end
    return QueryTSM("DBRegionSoldPerDay", itemID, itemLink)
end

function CraftPricing.GetItemVendorSell(itemID, itemLink)
    local _, _, _, _, _, _, _, _, _, _, sellPrice = GetItemInfoCompat(itemLink or itemID)
    if type(sellPrice) == "number" and sellPrice > 0 then return sellPrice end
    return nil
end

function CraftPricing.GetItemQuality(itemID, itemLink, spellID)
    local _, _, quality = GetItemInfoCompat(itemLink or itemID)
    if type(quality) == "number" then return quality end
    local data = TrainerSpells.RecipeQualityData
    if data and spellID and type(data[spellID]) == "number" then return data[spellID] end
    return nil
end

local function GetItemDisplayName(itemID, itemLink)
    local name = GetItemInfoCompat(itemLink or itemID)
    if type(name) == "string" and name ~= "" then return name end
    if itemID and C_Item and C_Item.GetItemNameByID then
        name = C_Item.GetItemNameByID(itemID)
        if type(name) == "string" and name ~= "" then return name end
    end

    if type(itemLink) == "string" then
        name = itemLink:match("%[(.-)%]")
        if name and name ~= "" then return name end
    end

    return itemID and ("#" .. itemID) or "?"
end

local function GetSpellDescriptionCompat(spellID)
    if not spellID then return nil end
    if C_Spell and C_Spell.GetSpellDescription then
        local ok, desc = pcall(C_Spell.GetSpellDescription, spellID)
        if ok and type(desc) == "string" and desc ~= "" then return desc end
    end

    if GetSpellDescription then
        local ok, desc = pcall(GetSpellDescription, spellID)
        if ok and type(desc) == "string" and desc ~= "" then return desc end
    end

    return nil
end

function CraftPricing.GetModernRecipeData(recipeID, recipeInfo)
    recipeID = tonumber(recipeID)
    if not recipeID or not C_TradeSkillUI or not C_TradeSkillUI.GetRecipeSchematic then return nil end
    local ok, schematic = pcall(C_TradeSkillUI.GetRecipeSchematic, recipeID, false)
    if not ok or type(schematic) ~= "table" then return nil end
    local outputItemID = tonumber(schematic.outputItemID)
    local outputLink
    if C_TradeSkillUI.GetRecipeItemLink then
        local linkOk, link = pcall(C_TradeSkillUI.GetRecipeItemLink, recipeID)
        if linkOk and type(link) == "string" then outputLink = link end
    end

    if not outputItemID and type(outputLink) == "string" then outputItemID = tonumber(outputLink:match("item:(%d+)")) end
    local minQty = tonumber(schematic.quantityMin) or 1
    local maxQty = tonumber(schematic.quantityMax) or minQty
    local yield = math.max(1, (minQty + maxQty) / 2)
    local basicType = Enum and Enum.CraftingReagentType and Enum.CraftingReagentType.Basic or nil
    local reagents = {}
    for _, slot in ipairs(schematic.reagentSlotSchematics or {}) do
        local isBasic = slot.required ~= false and (not basicType or slot.reagentType == nil or slot.reagentType == basicType)
        local qty = tonumber(slot.quantityRequired) or 0
        if isBasic and qty > 0 and type(slot.reagents) == "table" then
            local reagentItemID
            for _, candidate in ipairs(slot.reagents) do
                if candidate and tonumber(candidate.itemID) then
                    reagentItemID = tonumber(candidate.itemID)
                    break
                end
            end

            if reagentItemID then
                table.insert(reagents, {
                    itemID = reagentItemID,
                    name = GetItemDisplayName(reagentItemID),
                    quantity = qty,
                })
            end
        end
    end

    local description
    if C_TradeSkillUI.GetRecipeDescription then
        local descOk, desc = pcall(C_TradeSkillUI.GetRecipeDescription, recipeID)
        if descOk and type(desc) == "string" and desc ~= "" then description = desc end
    end

    if not description then description = GetSpellDescriptionCompat(recipeID) end
    local name = (recipeInfo and recipeInfo.name) or schematic.name or (outputItemID and GetItemDisplayName(outputItemID, outputLink)) or ""
    return {
        recipeID = recipeID,
        name = name,
        outputItemID = outputItemID,
        outputLink = outputLink,
        yield = yield,
        reagents = reagents,
        description = description,
    }
end

function CraftPricing.GetClassicRecipeData(skillIndex, spellID)
    if not skillIndex or not GetTradeSkillInfo then return nil end
    local name = GetTradeSkillInfo(skillIndex)
    if type(name) ~= "string" then return nil end
    local outputLink = GetTradeSkillItemLink and GetTradeSkillItemLink(skillIndex) or nil
    local outputItemID = type(outputLink) == "string" and tonumber(outputLink:match("item:(%d+)")) or nil
    local minMade, maxMade = 1, 1
    if GetTradeSkillNumMade then
        local mn, mx = GetTradeSkillNumMade(skillIndex)
        minMade = tonumber(mn) or 1
        maxMade = tonumber(mx) or minMade
    end

    local yield = math.max(1, (minMade + maxMade) / 2)
    local reagents = {}
    local numReagents = GetTradeSkillNumReagents and GetTradeSkillNumReagents(skillIndex) or 0
    for i = 1, numReagents do
        local reagentName, _, reagentCount = GetTradeSkillReagentInfo(skillIndex, i)
        local reagentLink = GetTradeSkillReagentItemLink and GetTradeSkillReagentItemLink(skillIndex, i) or nil
        local reagentItemID = type(reagentLink) == "string" and tonumber(reagentLink:match("item:(%d+)")) or nil
        local qty = tonumber(reagentCount) or 0
        if qty > 0 then
            table.insert(reagents, {
                itemID = reagentItemID,
                link = reagentLink,
                name = reagentName or GetItemDisplayName(reagentItemID, reagentLink),
                quantity = qty,
            })
        end
    end

    local description = GetTradeSkillDescription and GetTradeSkillDescription(skillIndex) or nil
    if type(description) ~= "string" or description == "" then description = GetSpellDescriptionCompat(spellID) end
    return {
        recipeID = tonumber(spellID),
        name = name,
        outputItemID = outputItemID,
        outputLink = outputLink,
        yield = yield,
        reagents = reagents,
        description = description,
    }
end

function CraftPricing.Evaluate(recipeData, chance)
    if type(recipeData) ~= "table" then return nil end
    local reagents = {}
    local reagentTotal = 0
    local missingReagent = #recipeData.reagents == 0
    for _, entry in ipairs(recipeData.reagents) do
        local unitPrice, source = CraftPricing.GetReagentPrice(entry.itemID, entry.link)
        local totalPrice = unitPrice and math.floor(unitPrice * entry.quantity + 0.5) or nil
        if totalPrice then
            reagentTotal = reagentTotal + totalPrice
        else
            missingReagent = true
        end

        table.insert(reagents, {
            itemID = entry.itemID,
            name = entry.name,
            quantity = entry.quantity,
            unitPrice = unitPrice,
            totalPrice = totalPrice,
            source = source,
        })
    end

    if missingReagent then reagentTotal = nil end
    local yield = recipeData.yield or 1
    local vendorUnit = recipeData.outputItemID and CraftPricing.GetItemVendorSell(recipeData.outputItemID, recipeData.outputLink) or nil
    local vendorSellTotal = vendorUnit and math.floor(vendorUnit * yield + 0.5) or nil
    local ahUnit, ahSource = CraftPricing.GetAuctionPrice(recipeData.outputItemID, recipeData.outputLink)
    local ahSellTotal = ahUnit and math.floor(ahUnit * yield + 0.5) or nil
    local vendorProfit = (vendorSellTotal and reagentTotal) and (vendorSellTotal - reagentTotal) or nil
    local ahProfit = (ahSellTotal and reagentTotal) and (ahSellTotal - reagentTotal) or nil
    local bestProfit
    if ahProfit and vendorProfit then
        bestProfit = math.max(ahProfit, vendorProfit)
    else
        bestProfit = ahProfit or vendorProfit
    end

    local expectedCrafts = (type(chance) == "number" and chance > 0) and (100 / chance) or nil
    local vendorProfitPerSkill = (vendorProfit and expectedCrafts) and math.floor(vendorProfit * expectedCrafts + 0.5) or nil
    local ahProfitPerSkill = (ahProfit and expectedCrafts) and math.floor(ahProfit * expectedCrafts + 0.5) or nil
    local listProfit
    if bestProfit then listProfit = expectedCrafts and math.floor(bestProfit * expectedCrafts + 0.5) or math.floor(bestProfit + 0.5) end
    local soldPerDay = recipeData.outputItemID and CraftPricing.GetTSMSoldPerDay(recipeData.outputItemID, recipeData.outputLink) or nil
    return {
        reagents = reagents,
        reagentTotal = reagentTotal,
        vendorSellTotal = vendorSellTotal,
        ahSellTotal = ahSellTotal,
        ahSource = ahSource,
        vendorProfit = vendorProfit,
        ahProfit = ahProfit,
        vendorProfitPerSkill = vendorProfitPerSkill,
        ahProfitPerSkill = ahProfitPerSkill,
        bestProfit = bestProfit,
        listProfit = listProfit,
        soldPerDay = soldPerDay,
        perSkill = expectedCrafts ~= nil,
    }
end

function CraftPricing.FormatMoney(copper, signed)
    if type(copper) ~= "number" then return "" end
    local rounded = math.floor(math.abs(copper) + 0.5)
    local prefix = ""
    if copper < 0 and rounded > 0 then
        prefix = "-"
    elseif signed and copper > 0 and rounded > 0 then
        prefix = "+"
    end

    local gold = math.floor(rounded / 10000)
    local silver = math.floor((rounded % 10000) / 100)
    local cop = rounded % 100
    local parts = {}
    if gold > 0 then table.insert(parts, gold .. CraftPricing.goldIcon) end
    if silver > 0 or (gold > 0 and cop > 0) then table.insert(parts, silver .. CraftPricing.silverIcon) end
    if cop > 0 or #parts == 0 then table.insert(parts, cop .. CraftPricing.copperIcon) end
    return prefix .. table.concat(parts, " ")
end

function CraftPricing.FormatSignedColoredMoney(copper)
    if type(copper) ~= "number" then return "" end
    local color = copper < 0 and "|cffff4040" or "|cff40ff40"
    return color .. CraftPricing.FormatMoney(copper, true) .. "|r"
end

function CraftPricing.FormatCompactProfit(copper)
    if type(copper) ~= "number" then return nil end
    local abs = math.abs(copper)
    local color = copper < 0 and "|cffff4040" or "|cff40ff40"
    local sign = copper < 0 and "-" or (copper > 0 and "+" or "")
    local text
    if abs >= 10000 then
        text = math.floor(abs / 10000 + 0.5) .. CraftPricing.goldIcon
    elseif abs >= 100 then
        text = math.floor(abs / 100 + 0.5) .. CraftPricing.silverIcon
    else
        text = math.floor(abs + 0.5) .. CraftPricing.copperIcon
    end

    return color .. sign .. text .. "|r"
end

function CraftPricing.RegisterPriceCallbacks(callback)
    if CraftPricing.auctionatorHooked or type(callback) ~= "function" then return end
    if CraftPricing.IsAuctionatorAvailable() and type(_G["Auctionator"].API.v1.RegisterForDBUpdate) == "function" then
        CraftPricing.auctionatorHooked = true
        pcall(_G["Auctionator"].API.v1.RegisterForDBUpdate, CraftPricing.callerID, callback)
    end
end
