--[[
    文件名：GodIndiaHelper.lua
    描述： 神纹辅助函数
    创建人：yejiyun
    创建时间：2017.9.14
-- ]]

GodIndiaHelper = {
    GodIndiaType = {
        eSmall = 1,
        eBig = 2, 
    }
}

--获得卡槽条目信息
function GodIndiaHelper.getSlotItemInfo(slotId)
    local formInfo = NetworkResData:getFormationInfo(true)
    local slotInfo = formInfo and formInfo.SlotInfos or {}
    local slotItemInfo = slotInfo[slotId]

    return slotItemInfo
end

--获得可装备神纹的装备部位名
function GodIndiaHelper.getEquipmentPartsOfCanEquipGodIndiaSmall()
    local equipmentParts =
    {   
      "Weapon", --武器
      "Clothes", --衣服
      "Necklace", --项链
      "Helmet", --头盔
    }

    return equipmentParts
end

--获得部位名称
function GodIndiaHelper.getEquipmentPartName(part)
    local equipmentPartNames =
    {   
      ["Weapon"] = TR("武器"), 
      ["Clothes"] = TR("衣服"),
      ["Necklace"] = TR("项链"),
      ["Helmet"] = TR("头盔"), 
    }

    return equipmentPartNames[part]
end

--获得部位资源子类型
function GodIndiaHelper.getEquipmentPartResTypeSub(part)
    local equipmentResTypeSubInfo =
    {   
      ["Weapon"] = ResourcetypeSub.eWeapon, 
      ["Clothes"] = ResourcetypeSub.eClothes,
      ["Necklace"] = ResourcetypeSub.eNecklace,
      ["Helmet"] = ResourcetypeSub.eHelmet, 
    }

    return equipmentResTypeSubInfo[part]
end

--获得有角色的卡槽信息
function GodIndiaHelper.getSlotInfoOfHaveHero()
    local formInfo = NetworkResData:getFormationInfo(true)
    local slotInfo = formInfo and formInfo.SlotInfos or {}
    local slotInfoOfHaveHero = {}
    --卡槽ID列表
    for i, slotItemInfo in ipairs(slotInfo) do
        if type(slotItemInfo) == "table" and IdIsValid(slotItemInfo.HeroId) then 
            table.insert(slotInfoOfHaveHero, slotItemInfo)
        end
    end

    return slotInfoOfHaveHero
end

--获得某个卡槽装备积分
function GodIndiaHelper.getEquipmentScoreOfSlotItem(slotId)
    local equipmentScore, godIndiaSmallScore = GodIndiaHelper.getEquipmentAndGodIndiaSmallScoreOfSlotItem(slotId)

    return equipmentScore
end

--获得某个卡槽神纹积分
function GodIndiaHelper.getGodIndiaSmallScoreOfSlotItem(slotId)
    local equipmentScore, godIndiaSmallScore = GodIndiaHelper.getEquipmentAndGodIndiaSmallScoreOfSlotItem(slotId)

    return godIndiaSmallScore
end

--获得某个卡槽的装备和神纹积分
function GodIndiaHelper.getEquipmentAndGodIndiaSmallScoreOfSlotItem(slotId)
    local godIndiaSmallScore = 0
    local equipmentScore = 0
    local slotItemInfo = GodIndiaHelper.getSlotItemInfo(slotId)
    if type(slotItemInfo) ~= "table" then
        return 0, 0
    end
    local equipmentParts = GodIndiaHelper.getEquipmentPartsOfCanEquipGodIndiaSmall()
    for _, equipmentPart in ipairs(equipmentParts) do
        local equipmentItemInfo = slotItemInfo[equipmentPart]
        if type(equipmentItemInfo) == "table" and IdIsValid(equipmentItemInfo.Id) and (tonumber(equipmentItemInfo.EquipModelId) or 0) > 0 then 
            local eqRel = GodindiaEquipRelation and GodindiaEquipRelation.items and GodindiaEquipRelation.items[equipmentItemInfo.EquipModelId]
            equipmentScore = equipmentScore + ((eqRel and eqRel.score) or 0)
            local godIndiaSmallInfo = equipmentItemInfo.GodindiaSmall
            if type(godIndiaSmallInfo) == "table" and IdIsValid(godIndiaSmallInfo.Id) and (tonumber(godIndiaSmallInfo.ModelId) or 0) > 0 then
               local smCfg = GodindiaSmallModel and GodindiaSmallModel.items and GodindiaSmallModel.items[godIndiaSmallInfo.ModelId]
               godIndiaSmallScore = godIndiaSmallScore + ((smCfg and smCfg.score) or 0)
            end
        end
    end

    return equipmentScore, godIndiaSmallScore
end

--获得部位未装备的神纹
function GodIndiaHelper.getGodIndiaSmallUnEquippedListOfPart(part, noClone)
    local unEquippedListOfPart = {}
    local resTypeSub = GodIndiaHelper.getEquipmentPartResTypeSub(part)
    local unEquippedList = GodIndiaHelper.getGodIndiaSmallUnEquippedList(true)
    for i, unEquippedItem in ipairs(unEquippedList) do
        local m = GodindiaSmallModel.items[unEquippedItem.ModelId]
        if m and m.equipType == resTypeSub then
            table.insert(unEquippedListOfPart, noClone and unEquippedItem or clone(unEquippedItem))
        end
    end

    return unEquippedListOfPart
end

--获得部位可装备的神纹
function GodIndiaHelper.getGodIndiaSmallUnEquippedListOfPartCanEquip(part, equipmentQuality)
    local unEquippedListOfPartCanEquip = {}
    local resTypeSub = GodIndiaHelper.getEquipmentPartResTypeSub(part)
    local unEquippedList = GodIndiaHelper.getGodIndiaSmallUnEquippedList(true)
    for i, unEquippedItem in ipairs(unEquippedList) do
        local m = GodindiaSmallModel.items[unEquippedItem.ModelId]
        if m and m.equipType == resTypeSub and m.quality <= equipmentQuality then
            table.insert(unEquippedListOfPartCanEquip, clone(unEquippedItem))
        end
    end

    return unEquippedListOfPartCanEquip
end

--获得未装备的神纹列表
function GodIndiaHelper.getGodIndiaSmallUnEquippedList(noClone)
    local unEquippedList = {}
    local godIndiaSmalllist = NetworkResData:getGodindiaSmallList(false)
    local equippedIds = NetworkResData:getGodindiaSmallEquippedIds()
    for i, godIndiaSmallItem in ipairs(godIndiaSmalllist or {}) do
        if not equippedIds[godIndiaSmallItem.Id] then
            table.insert(unEquippedList, noClone and godIndiaSmallItem or clone(godIndiaSmallItem))
        end
    end

    return unEquippedList
end

--神纹是否已装备
function GodIndiaHelper.isGodIndiaSmallEquipped(id)
    return NetworkResData:getGodindiaSmallEquippedIds()[id]
end

--获得神纹属性列表
function GodIndiaHelper.getGodIndiaSmallAttr(info)
    local model   = info and GodindiaSmallModel and GodindiaSmallModel.items and GodindiaSmallModel.items[info.ModelId]
    if not model or not model.maxAttr then
        return {}
    end
    local maxattr = AnalysisStrAttrList(model.maxAttr)
    local upAttrR = tonumber(info.UpAttrR) or 10000
    local attr    = {}

    for k, v in ipairs(maxattr) do
        local item = {}
        item.fightattr = v.fightattr
        item.value     = math.floor(v.value * upAttrR / 10000)

        table.insert(attr, item)
    end

    return attr
end

--通过经验获得铭刻等级
function GodIndiaHelper.getGodIndiaBigLvByExp(modelId, exp)
    for lv, _ in ipairs(GodindiaBigLvRelation.items) do
        if exp < GodIndiaHelper.getGodIndiaBigLvTotalExp(modelId, lv) then 
            return lv - 1
        end
    end

    return GodindiaBigLvRelation.items_count
end

--获得铭刻可升级的当前最大等级
function GodIndiaHelper.getGodIndiaBigCurMaxLv(slotId)
    local equipmentScore, godIndiaSmallScore = GodIndiaHelper.getEquipmentAndGodIndiaSmallScoreOfSlotItem(slotId)
    local totalScore = equipmentScore + godIndiaSmallScore
    for i, lvItem in ipairs(GodindiaBigLvRelation.items) do 
        if totalScore < lvItem.needScore then 
            return i - 1
        end
    end
    
    return GodindiaBigLvRelation.items_count
end

--获得铭刻升级经验
function GodIndiaHelper.getGodIndiaBigLvUpNeedExp(godIndiaBigInfo)
    local nextLvTotalExp = GodIndiaHelper.getGodIndiaBigLvTotalExp(godIndiaBigInfo.ModelId, godIndiaBigInfo.Lv + 1)
    local curLvTotalExp = GodIndiaHelper.getGodIndiaBigLvTotalExp(godIndiaBigInfo.ModelId, godIndiaBigInfo.Lv)

    return nextLvTotalExp - curLvTotalExp
end

--获得铭刻总经验超过当前等级的经验
function GodIndiaHelper.getGodIndiaBigExceedCurLvExp(godIndiaBigInfo)
    return godIndiaBigInfo.Exp - GodIndiaHelper.getGodIndiaBigLvTotalExp(godIndiaBigInfo.ModelId, godIndiaBigInfo.Lv)
end

--获得用于天赋重置的铭刻
function GodIndiaHelper.getGodIndiaBigListOfUseToTalReset(modelId)
    local listOfUseToTalReset = {}
    local godIndiaBigList = NetworkResData:getGodindiaBigList()
    local equippedIds = NetworkResData:getGodindiaBigEquippedIds()
    for i, godIndiaBigItem in ipairs(godIndiaBigList) do
        if not equippedIds[godIndiaBigItem.Id] and godIndiaBigItem.Lv < 2 and godIndiaBigItem.ModelId == modelId then 
            table.insert(listOfUseToTalReset, clone(godIndiaBigItem))
        end
    end

    return listOfUseToTalReset
end

--获得未装备的铭刻
function GodIndiaHelper.getGodIndiaBigUnEquippedList(noClone)
    local unEquippedList = {}
    local godIndiaBigList = NetworkResData:getGodindiaBigList(false)
    local equippedIds = NetworkResData:getGodindiaBigEquippedIds()
    for i, godIndiaBigItem in ipairs(godIndiaBigList or {}) do
        if not equippedIds[godIndiaBigItem.Id] then
            table.insert(unEquippedList, noClone and godIndiaBigItem or clone(godIndiaBigItem))
        end
    end

    return unEquippedList
end

--获得铭刻等级总经验
function GodIndiaHelper.getGodIndiaBigLvTotalExp(modelId, lv)
    local bigCfg = GodindiaBigModel and GodindiaBigModel.items and GodindiaBigModel.items[modelId]
    local expRatio = (bigCfg and bigCfg.expR) or 1
    local maxLv = (GodindiaBigLvRelation and GodindiaBigLvRelation.items_count) or 1
    local clampedLv = math.max(1, math.min(maxLv, tonumber(lv) or 1))
    local lvCfg = GodindiaBigLvRelation and GodindiaBigLvRelation.items and GodindiaBigLvRelation.items[clampedLv]
    local originalNeedExp = (lvCfg and lvCfg.expTotal) or 0
    local realNeedExp = originalNeedExp * expRatio

    return realNeedExp
end

--铭刻是否已装备
function GodIndiaHelper.isGodIndiaBigEquipped(id)
    return NetworkResData:getGodindiaBigEquippedIds()[id]
end

--获得铭刻下一级属性
function GodIndiaHelper.getGodIndiaBigNextLvAttr(godIndiaBigInfo)
    local tempGodIndiaBigInfo = clone(godIndiaBigInfo)
    tempGodIndiaBigInfo.Lv = tempGodIndiaBigInfo.Lv + 1 

    return GodIndiaHelper.getGodIndiaBigAttr(tempGodIndiaBigInfo)
end 


--获得铭刻初始属性列表
function GodIndiaHelper.getGodIndiaBigInitAttr(info)
    local model = info and GodindiaBigModel and GodindiaBigModel.items and GodindiaBigModel.items[info.ModelId]
    if not model or not model.lvAtrrr then
        return {}
    end
    local lvattr = AnalysisStrAttrList(model.lvAtrrr)
    
    return lvattr
end 

--获得铭刻当前属性列表
function GodIndiaHelper.getGodIndiaBigAttr(info)
    if not info then return {} end
    local initAttr = GodIndiaHelper.getGodIndiaBigInitAttr(info)
    local lv = tonumber(info.Lv) or 1
    local attr = {} 
    for k, v in ipairs(initAttr) do
        local item = {}
        item.fightattr = v.fightattr
        item.value     = v.value * lv

        table.insert(attr, item)
    end

    return attr
end

--获得铭刻经验条当前值和最大值
function GodIndiaHelper.getGodIndiaBigExpProgressBarCurAndMaxValue(godIndiaBigInfo)
    local curValue, maxValue = 0, 1
    if not godIndiaBigInfo then
        return curValue, maxValue
    end
    local maxLv = GodindiaBigLvRelation.items_count
    local isMaxLv = (tonumber(godIndiaBigInfo.Lv) or 1) >= maxLv
    if isMaxLv then 
        curValue = GodIndiaHelper.getGodIndiaBigBigSmallLvExpOffest(godIndiaBigInfo.ModelId, maxLv, maxLv - 1)
        maxValue = curValue
    else
        local lv = GodIndiaHelper.getGodIndiaBigLvByExp(godIndiaBigInfo.ModelId, tonumber(godIndiaBigInfo.Exp) or 0)
        if lv >= maxLv then
            curValue = GodIndiaHelper.getGodIndiaBigBigSmallLvExpOffest(godIndiaBigInfo.ModelId, maxLv, maxLv - 1)
            maxValue = curValue
        else
            local tempGodIndiaBigInfo = clone(godIndiaBigInfo)
            tempGodIndiaBigInfo.Lv = math.max(1, lv)
            curValue = GodIndiaHelper.getGodIndiaBigExceedCurLvExp(tempGodIndiaBigInfo)
            maxValue = GodIndiaHelper.getGodIndiaBigLvUpNeedExp(tempGodIndiaBigInfo)
        end
    end

    return curValue, maxValue
end

--获得铭刻是否已是最大等级
function GodIndiaHelper.getGodIndiaBigIsMaxLv(godIndiaBigInfo)
    local maxLv = GodindiaBigLvRelation.items_count
    local isMaxLv = godIndiaBigInfo.Lv >= maxLv

    return isMaxLv
end

--获得铭刻大小等级的经验差
function GodIndiaHelper.getGodIndiaBigBigSmallLvExpOffest(modelId, bigLv, smallLv)
    local bigLvExp = GodIndiaHelper.getGodIndiaBigLvTotalExp(modelId, bigLv)
    local smallLvExp = GodIndiaHelper.getGodIndiaBigLvTotalExp(modelId, smallLv)

    return bigLvExp - smallLvExp
end
