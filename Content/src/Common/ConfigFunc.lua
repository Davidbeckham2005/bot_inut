--[[
    文件名：ConfigFunc
	描述：获取配置文件中某些属性的函数，其目的是为了避免配置表字段修改后可以在这些函数中统一修改。
	创建人：liaoyuangang
	创建时间：2014.06.09
-- ]]

require("Config.Enums")

ConfigFunc = {}

--- 注意：大家在添加函数的时候务必遵循以下几点
--- 1、先查看是否已有相关的函数，避免添加功能重复的函数
--- 2、添加到该文件的函数务必要规范、整洁
--- 3、添加函数时务必添加到对应代码区域内
--- 4、如果添加的函数没有相应的代码区域，需要自己在文件尾部添加相应的代码区域开始标识
--- 5、代码区域以标识 “-- ======== 配置文件名 (简短注释) ==========” 开始，遇到下一个该标识结束。标识中务必写上配置文件名

-- ================ HeroModel.lua ( 获取学员模型配置表属性的接口 )============================
--- 根据学员模型Id获取学员的名字，如果没有找到该学员，则返回空
function ConfigFunc:getHeroName(heroModelId)
    require("Config.HeroModel")
    if not heroModelId then
        return ""
    end
    local tempItem = HeroModel.items[heroModelId]
    if not tempItem then
        return ""
    end
    return tempItem.name
end

--- 根据学员模型Id获取学员的描述，如果没有找到该学员，则返回空
function ConfigFunc:getHeroIntro(heroModelId)
    require("Config.HeroModel")
    if not heroModelId then
        return ""
    end
    local tempItem = HeroModel.items[heroModelId]
    if not tempItem then
        return ""
    end
    return tempItem.intro
end

--- 根据学员模型Id获取学员的资质，如果没有找到该学员，则返回 0
function ConfigFunc:getHeroQuality(heroModelId)
    require("Config.HeroModel")
    if not heroModelId then
        return 0
    end
    local tempItem = HeroModel.items[heroModelId]
    if not tempItem then
        return 0
    end
    return tempItem.quality
end

--- 根据学员模型Id获取学员的小图片，如果没有找到该学员，则返回空
function ConfigFunc:getHeroSmallPic(heroModelId)
    require("Config.HeroModel")
    if not heroModelId then
        return ""
    end
    local tempItem = HeroModel.items[heroModelId]
    if not tempItem then
        return ""
    end
    return tempItem.smallPic
end

--- 根据学员模型Id获取学员的大图片，如果没有找到该学员，则返回空
function ConfigFunc:getHeroLargePic(heroModelId)
    require("Config.HeroModel")
    if not heroModelId then
        return ""
    end
    local tempItem = HeroModel.items[heroModelId]
    if not tempItem then
        return ""
    end
    return tempItem.largePic
end

--- 修改主角学员的名字
function ConfigFunc:modifyMainHeroName(newName)
    require("Config.HeroModel")
    if not newName then
        newName = NetworkResData:getPlayerInfo().PlayerName
    end
    for _, item in pairs(HeroModel.items) do
        if item.specialType == 255 then  -- 255 表示的是主角
            item.name = newName
        end
    end
end

-- ================ HeroLvRelation.lua (获取学员等级关系表属性的接口) =========================
-- 等级属性= 基础属性 + 成长属性*(等级-1);  (注:人物初始为1级)
--- 根据学员 heroModelID 和 LV 获取 学员升级2级属性
--[[
-- 返回值：
    {
        HP = 0,  -- 血量
        AP = 0,   -- 攻击
        DEF = 0,  -- 防御
    }
 ]]
local function getEffectiveHeroLv(lv)
    local n = math.max(1, tonumber(lv) or 1)
    if n <= 120 then
        return n
    end
    return 120 + 10 * math.sqrt(n - 120)
end

function ConfigFunc:getHeroLvAttr(heroModelId, heroLv)
    local ret = {HP = 0, AP = 0, DEF = 0,}
    local heroItem = HeroModel.items[heroModelId]
    if not heroItem then
        return ret
    end
    local effLv = getEffectiveHeroLv(heroLv)
    ret.HP = math.floor(heroItem.HPBase + heroItem.HPUp * (effLv - 1))
    ret.AP = math.floor(heroItem.APBase + heroItem.APUp * (effLv - 1))
    ret.DEF = math.floor(heroItem.DEFBase + heroItem.DEFUp * (effLv - 1))
    return ret
end

--- 根据学员 heroModelID 和 LV 获取学员的经验总值 EXPTotal
function ConfigFunc:getHeroEXPTotal(heroModelId, heroLv)
    local heroItem = HeroModel.items[heroModelId]
    if not heroItem then
        return 0
    end
    heroLv = math.max(1, math.floor(tonumber(heroLv) or 1))
    local valLv = heroItem.valueLv or 3
    local heroLvItem = HeroLvRelation.items[valLv * 1000 + heroLv]
    if heroLvItem then
        return heroLvItem.EXPTotal or 0
    end
    -- Unlimited hero level extrapolation beyond Lv.120 (matches backend get_hero_exp_total)
    if heroLv > 120 then
        local base120 = HeroLvRelation.items[valLv * 1000 + 120]
        local base119 = HeroLvRelation.items[valLv * 1000 + 119]
        local exp120 = base120 and (base120.EXPTotal or 0) or 6034415
        local baseDelta = (base120 and base119)
            and math.max(10000, exp120 - (base119.EXPTotal or 0))
            or 200000
        return math.min(9000000000000000, exp120 + (heroLv - 120) * baseDelta)
    end
    return 0
end

--- 根据学员 heroModelID 获取最大等级 (Unlimited hero level)
function ConfigFunc:getHeroMaxLv(heroModelId)
    return 999999
end

-- =============== HeroStepRelation.lua (获取学员进阶关系表属性的接口) ========================
-- 进阶属性=b_hero_step_r.AttrUpR * 基础属性;
--- 根据学员 heroModelID 和 step 获取学员进阶属性
--[[
-- 返回值：
    {
        needLV = 0, -- 需要人物升级的等级
        stepUpUse = "", -- 进阶消耗
        FSP = 0, -- 先手值
        HP = 0,  -- 血量
        AP = 0,   -- 攻击
        DEF = 0,  -- 防御
    }
 ]]
function ConfigFunc:getHeroStepAttr(heroModelId, heroStep)
    local heroItem = HeroModel.items[heroModelId]
    if not heroItem then
        return
    end
    heroStep = heroStep or 0
    local heroStepItem = HeroStepRelation.items[heroItem.stepUpClassID * 1000 + heroStep]
    if not heroStepItem then
        return
    end
    local ret = {}

    ret.needLV = heroStepItem.needLv
    ret.stepUpUse = heroStepItem.upUse
    ret.FSP = heroStepItem.FSP
    ret.HP = math.floor(heroStepItem.attrUpR * heroItem.HPBase)
    ret.AP = math.floor(heroStepItem.attrUpR * heroItem.APBase)
    ret.DEF = math.floor(heroStepItem.attrUpR * heroItem.DEFBase)

    -- 进阶消耗同名卡
    if heroStepItem.useNum and heroStepItem.useNum > 0 then
        local tempStr = string.format("1201,%d,%d", heroModelId, heroStepItem.useNum)
        if ret.stepUpUse and ret.stepUpUse ~= "" then
            ret.stepUpUse = ret.stepUpUse .. "||".. tempStr
        else
            ret.stepUpUse = tempStr
        end
    end

    return ret
end
--- 获取学员的最大进阶阶数
function ConfigFunc:getHeroStepMax(heroModelId)
    local heroItem = HeroModel.items[heroModelId]
    if not heroItem then
        return 0
    end
    for index = 1, 100 do
        local heroStepItem = HeroStepRelation.items[heroItem.stepUpClassID * 1000 + index]
        if not heroStepItem then
            return index - 1
        end
    end
    return 100
end

--获取学员妖化后的属性加成
function ConfigFunc:getHeroDemonAttr( heroModelId, heroDemon )
    local ret = {}

    local tempValueLv = HeroModel.items[heroModelId].valueLv
    if not DemonModel.items[tempValueLv] then
        return ret
    end

    local tempDemonModel = DemonModel.items[tempValueLv][heroDemon]
    if not tempDemonModel then
        return ret
    end

    local tempAddAttr = AnalysisStrAttrList(tempDemonModel.addAttrStr)
    for _, v in ipairs(tempAddAttr) do
        ret[self:getFightNameByEnum(v.fightattr)] = v.value
    end
    return ret
end

-- ================ EquipModel.lua ( 获取装备模型配置表属性的接口 )============================
--- 根据装备模型Id获取装备的名字，如果没有找到该装备，则返回空
function ConfigFunc:getEquipName(equipModelId)
    require("Config.EquipModel")
    if not equipModelId then
        return ""
    end
    local tempItem = EquipModel.items[equipModelId]
    if not tempItem then
        return ""
    end
    return tempItem.name
end

--- 根据装备模型Id获取装备的描述，如果没有找到该装备，则返回空
function ConfigFunc:getEquipIntro(equipModelId)
    require("Config.EquipModel")
    if not equipModelId then
        return ""
    end
    local tempItem = EquipModel.items[equipModelId]
    if not tempItem then
        return ""
    end
    return tempItem.intro
end

--- 根据装备模型Id获取装备的资质，如果没有找到该装备，则返回 0
function ConfigFunc:getEquipQuality(equipModelId)
    require("Config.EquipModel")
    if not equipModelId then
        return 0
    end
    local tempItem = EquipModel.items[equipModelId]
    if not tempItem then
        return 0
    end
    return tempItem.quality
end

--- 根据装备模型Id获取装备的图片，如果没有找到该装备，则返回空
function ConfigFunc:getEquipPic(equipModelId)
    require("Config.EquipModel")
    if not equipModelId then
        return ""
    end
    local tempItem = EquipModel.items[equipModelId]
    if not tempItem then
        return ""
    end
    return tempItem.pic
end

-- 根据装备ID和阶数获取品级
function ConfigFunc:getEquipItemLv(equipModelId, step)
    require("Config.EquipStepRelation")
    require("Config.EquipModel")
    if not equipModelId or not step then
        return 0
    end


    -- 品级等于模型表加进阶表
    local itemLv = 0

    -- 模型表
    local model = EquipModel.items[equipModelId]
    if model then
        itemLv = model.itemLv
    end

    -- 进阶表
    local tempItem = EquipStepRelation.items[equipModelId]
    if tempItem then
        itemLv = itemLv + (tempItem[step] and tempItem[step].itemLv or 0)
    end
    return itemLv
end



--- 获取装备的进阶属性显示
--[[
-- 参数
     equipModelId: 装备的模型Id
     equipStep: 装备进阶等级
-- 返回值：
    {
        {
            name: 名称
            value: 值的字符串形式
        },

        {
            name: 名称
            value: 值的字符串形式
        }
        ...
    }
 ]]
function ConfigFunc:getEquipStepViewItem(equipModelId, equipStep)
    equipStep = equipStep or 0
    local tempStep = EquipStepRelation.items[equipModelId] and EquipStepRelation.items[equipModelId][equipStep]
    if not tempStep then
        return {}
    end

    local ret = {}

    if (tempStep.AP and tempStep.AP > 0) then-- 攻击
    table.insert(ret, {name = TR("攻击"), value = string.format("%d", tempStep.AP)})
    end
    if (tempStep.DEF and tempStep.DEF > 0) then -- 防御
    table.insert(ret, {name = TR("防御"), value = string.format("%d", tempStep.DEF)})
    end
    if (tempStep.HP and tempStep.HP > 0) then  -- 血量
    table.insert(ret, {name = TR("血量"), value = string.format("%d", tempStep.HP)})
    end
    if (tempStep.APR and tempStep.APR > 0) then  -- 攻击
    table.insert(ret, {name = TR("攻击"), value = string.format("+%s%%", string.floatToStr(tempStep.APR / 100))})
    end
    if (tempStep.DEFR and tempStep.DEFR > 0) then-- 防御
    table.insert(ret, {name = TR("防御"), value = string.format("+%s%%", string.floatToStr(tempStep.DEFR / 100))})
    end
    if (tempStep.HPR and tempStep.HPR > 0) then -- 血量
    table.insert(ret, {name = TR("血量"), value = string.format("+%s%%", string.floatToStr(tempStep.HPR / 100))})
    end

    return ret
end

--- 根据装备套装Id获取套装成员列表
--[[
-- 参数
    groupId: 装备套装Id
-- 返回值：
    {
        [ResourcetypeSub] = {EquipModelId, ...}, -- ResourcetypeSub 取值为：eWeapon、eHelmet、eClothes、eNecklace
        ...
    }
 ]]
function ConfigFunc:getEquipGroupList(groupId)
    if not groupId then
        return {}
    end
    if not self.mEquipGroup then
        self.mEquipGroup = {}
        require("Config.EquipModel")
        for modelId, item in pairs(EquipModel.items) do
            local tempGroupId = item.equipGroupID
            if tempGroupId > 0 then
                if not self.mEquipGroup[tempGroupId] then
                    self.mEquipGroup[tempGroupId] = {}
                end
                local typeID = item.typeID
                if not self.mEquipGroup[tempGroupId][typeID] then
                    self.mEquipGroup[tempGroupId][typeID] = {}
                end
                table.insert(self.mEquipGroup[tempGroupId][typeID], modelId)
            end
        end
    end
    local ret = clone(self.mEquipGroup[groupId] or {})
    return ret
end

-- ================ EquipGroupActiveRelation.lua(获取装备套装配置表属性的接口) ======================
--- 获取装备套装描述
--[[
-- 参数
    equipGroupID: 套装Id
    attrEndStr: 属性表述需要添加的后缀，默认为空
-- 返回值
    {
        {
            needNum: 激活需要数量
            introList = {  -- 属性描述列表
                "血量＋1000",
                "攻击＋1000",
                ...
            }
        },
        ...
    }
 ]]
function ConfigFunc:getEquipGroupIntro(equipGroupID, attrEndStr)
    require("Config.EquipGroupActiveRelation")
    local tempGrpAct = EquipGroupActiveRelation.items[equipGroupID or 0]
    if not tempGrpAct then
        return {}
    end
    local attrNameList = {
        "AP", -- "攻击值",
        "DEF", -- "防御值",
        "HP", -- "生命值",
        "APR", -- = "生命加成%",
        "HPR", -- = "攻击加成%",
        "DEFR", -- = "防御加成%",
        "RP", -- = "怒气",
        "FSP", -- = "速度",
        "DAMADD", -- = "伤害",
        "DAMCUT", -- = "免伤",
        "HIT", -- = "命中",
        "DOD", -- = "闪避",
        "CRI", -- = "暴击",
        "TEN", -- = "抗暴",
        "BLO", -- = "格挡",
        "BOG", -- = "破击",
        "CRID", -- = "必杀",
        "TEND", -- = "守护"
    }
    local ret = {}
    for index = 1, 4 do
        local tempActItem = tempGrpAct[index]
        if tempActItem then
            local retItem = {}
            retItem.needNum = index
            retItem.introList = {}
            table.insert(ret, retItem)
            for _, key in ipairs(attrNameList) do
--            for key, item in pairs(tempActItem) do
                local item = tempActItem[key]
                local fightAttrEnum = ConfigFunc:getFightAttrEnumByName(key)
                if fightAttrEnum > 0 and type(item) == "number" and item ~= 0 then
                    if ConfigFunc:fightAttrIsPercent(key) then
                        local tempStr = string.format("%s:%+d%%%s", FightattrName[fightAttrEnum], item / 100, attrEndStr or "")
                        table.insert(retItem.introList, tempStr)
                    elseif ConfigFunc:fightAttrIsThirdAttr(key) then
                        local tempStr = string.format("%s:%+d%s", FightattrName[fightAttrEnum], item, attrEndStr or "")
                        table.insert(retItem.introList, tempStr)
                    else
                        local tempStr = string.format("%s:%+d%s", FightattrName[fightAttrEnum], item, attrEndStr or "")
                        table.insert(retItem.introList, tempStr)
                    end
                end
            end
        end
    end

    return ret
end

-- ================ TreasureModel.lua ( 获取宝物模型配置表属性的接口 ) ============================
--- 根据宝物模型Id获取宝物的名字，如果没有找到该宝物，则返回空
function ConfigFunc:getTreasureName(TreasureModelId)
    require("Config.TreasureModel")
    if not TreasureModelId then
        return ""
    end
    local tempItem = TreasureModel.items[TreasureModelId]
    if not tempItem then
        return ""
    end
    return tempItem.name
end

--- 根据宝物模型Id获取宝物的描述，如果没有找到该宝物，则返回空
function ConfigFunc:getTreasureIntro(TreasureModelId)
    require("Config.TreasureModel")
    if not TreasureModelId then
        return ""
    end
    local tempItem = TreasureModel.items[TreasureModelId]
    if not tempItem then
        return ""
    end
    return tempItem.intro
end

--- 根据宝物模型Id获取宝物的资质，如果没有找到该宝物，则返回 0
function ConfigFunc:getTreasureQuality(TreasureModelId)
    require("Config.TreasureModel")
    if not TreasureModelId then
        return 0
    end
    local tempItem = TreasureModel.items[TreasureModelId]
    if not tempItem then
        return 0
    end
    return tempItem.quality
end

--- 根据宝物模型Id获取宝物的图片，如果没有找到该宝物，则返回空
function ConfigFunc:getTreasurePic(TreasureModelId)
    require("Config.TreasureModel")
    if not TreasureModelId then
        return ""
    end
    local tempItem = TreasureModel.items[TreasureModelId]
    if not tempItem then
        return ""
    end
    return tempItem.pic
end

--- 获取宝物的基础属性
function ConfigFunc:getTreasureBaseAttr(treasureModelId, treasureLv)
    -- local ret = {}
    -- local tempModel = TreasureModel.items[treasureModelId]
    -- ret.HP = tempModel.HP
    -- ret.AP = tempModel.AP
    -- ret.DEF = tempModel.DEF
    -- return ret
    -- =========================以上是老表结构逻辑===============================

    local tempModel = TreasureModel.items[treasureModelId]
    if not tempModel then
        return {}
    end
    treasureLv = treasureLv or 0
    local ret = {
        AP = tempModel.APBase * (treasureLv * tempModel.upR  + 1),
        HP = tempModel.HPBase * (treasureLv * tempModel.upR  + 1),
    }
    return ret
end

--- 获取宝物的额外属性
function ConfigFunc:getTreasureExtraAttr(treasureModelId)
    -- local ret = {}
    -- local tempModel = TreasureModel.items[treasureModelId]
    -- ret.HIT = tempModel.HIT
    -- ret.DOD = tempModel.DOD
    -- ret.CRI = tempModel.CRI
    -- ret.TEN = tempModel.TEN
    -- ret.BLO = tempModel.BLO
    -- ret.BOG = tempModel.BOG
    -- ret.CRID = tempModel.CRID
    -- ret.TEND = tempModel.TEND
    -- return ret
    -- =========================以上是老表结构逻辑===============================

    local tempModel = TreasureModel.items[treasureModelId]
    if not tempModel then
        return {}
    end
    local ret = {}
    local extraAttrStr = splitStrBySep(tempModel.extraAttrStr, ",")
    for _, item in pairs(extraAttrStr) do
        local tempList = splitStrBySep(item, "|")
        if #tempList == 2 then
            local name = ConfigFunc:getFightNameByEnum(tonumber(tempList[1]))
            ret[name] = tonumber(tempList[2])
        end
    end
    return ret
end

--- 获取宝物的基础属性显示
--[[
-- 参数
     treasureModelId: 宝物的模型Id
     treasureLv：宝物当前的等级
-- 返回值：
    {
        {
            name: 名称
            value: 值的字符串形式
        },

        {
            name: 名称
            value: 值的字符串形式
        }
        ...
    }
 ]]
function ConfigFunc:getTreasureBaseViewItem(treasureModelId, treasureLv)
    local baseAttr = ConfigFunc:getTreasureBaseAttr(treasureModelId, treasureLv)
    local extraAttr = ConfigFunc:getTreasureExtraAttr(treasureModelId)

    local ret = {}
    local attrNameList = {"AP", "DEF", "HP", "HIT", "DOD", "CRI", "TEN", "BLO", "BOG", "CRID", "TEND" }
    for index = 1, #attrNameList do
        local tempName = attrNameList[index]
        local tempValue = extraAttr[tempName] or 0
        -- 累加宝物升级的属性，目前只有 {"AP", "HP" }
        if baseAttr[tempName] then
            tempValue = tempValue + baseAttr[tempName]
        end
        if tempValue > 0 then
            local tempItem = {}
            tempItem.name = FightattrName[ConfigFunc:getFightAttrEnumByName(tempName)]
            tempItem.value = getAttrViewStr(tempName, tempValue)
            table.insert(ret, tempItem)
        end
    end

    return ret
end

-- ================ TreasureDebrisModel.lua ( 获取宝物碎片模型配置表属性的接口 )============================
--- 根据宝物碎片模型Id获取宝物碎片的名字，如果没有找到该宝物碎片，则返回空
function ConfigFunc:getTreasureDebrisName(TreasureDebrisModelId)
    require("Config.TreasureDebrisModel")
    if not TreasureDebrisModelId then
        return ""
    end
    local tempItem = TreasureDebrisModel.items[TreasureDebrisModelId]
    if not tempItem then
        return ""
    end
    return tempItem.name
end

--- 根据宝物碎片模型Id获取宝物碎片的资源类型Id，如果没有找到该宝物碎片，则返 0
function ConfigFunc:getTreasureDebrisTypeID(TreasureDebrisModelId)
    require("Config.TreasureDebrisModel")
    if not TreasureDebrisModelId then
        return ""
    end
    local tempItem = TreasureDebrisModel.items[TreasureDebrisModelId]
    if not tempItem then
        return ""
    end
    return tempItem.typeID
end

--- 根据宝物碎片模型Id获取宝物碎片的对应宝物的模型Id，如果没有找到该宝物碎片，则返回 0
function ConfigFunc:getTreasureDebrisTreasureModelID(TreasureDebrisModelId)
    require("Config.TreasureDebrisModel")
    if not TreasureDebrisModelId then
        return 0
    end
    local tempItem = TreasureDebrisModel.items[TreasureDebrisModelId]
    if not tempItem then
        return 0
    end
    return tempItem.treasureModelID
end


-- ================ TreasureLvRelation.lua (宝物等级关系表相关接口) =======================================
-- 根据宝物 treasureModelID 和 LV 获取相关属性
--[[
-- 返回值
    {
        AP = 0,         -- 攻击
        HP = 0,         -- 血量
        EXPTotal = 0,   -- 经验总值
    }
 ]]
function ConfigFunc:getTreasureLvItem(treasureModelID, lv)
    local ret = {AP = 0, HP = 0,  EXPTotal = 0}
    local treasureItem = TreasureModel.items[treasureModelID]
    if not treasureItem then
        return ret
    end
    lv = lv or 0
    local tempLvItem = TreasureLvRelation.items[lv]
    local baseExp = tempLvItem and tempLvItem.baseExpTotal or 0
    ret.AP = treasureItem.APBase * (lv * treasureItem.upR + 1)
    ret.HP = treasureItem.HPBase * (lv * treasureItem.upR + 1)
    ret.EXPTotal = treasureItem.expR * baseExp

    return ret
end

--- 根据宝物碎片模型Id获取宝物碎片的图片，如果没有找到该宝物碎片，则返回空
function ConfigFunc:getTreasureDebrisPic(TreasureDebrisModelId)
    require("Config.TreasureDebrisModel")
    if not TreasureDebrisModelId then
        return ""
    end
    local tempItem = TreasureDebrisModel.items[TreasureDebrisModelId]
    if not tempItem then
        return ""
    end
    return tempItem.pic
end

-- ================ TreasureLvActiveRelation.lua (宝物解锁属性配置表相关借口) ==============================
--- 获取距离宝物当前等级最靠近的解锁属性（一条以解锁的，一条未解锁的）
--[[
-- 参数
     treasureModelId: 宝物的模型Id
     treasureLv：宝物当前的等级
-- 返回值
     {
        item1, -- 数据为 TreasureLvActiveRelation.items 中单个条目的内容
        ...
     }
 ]]
function ConfigFunc:getTreasureLvActiveItem(treasureModelId, treasureLv)
      local modelItem = TreasureModel.items[treasureModelId]
        if not modelItem or modelItem.activeAttrEnumID == 0 or modelItem.activeAttrEnumID == "" then
            return {}
        end
        treasureLv = treasureLv or 0

        local activeAttrEnumID = tonumber(modelItem.activeAttrEnumID)
        local activeAttrEnumName = ConfigFunc:getFightNameByEnum(activeAttrEnumID)

        local tempInt = modelItem.typeID * 1000000 + modelItem.valueLv * 1000
        -- 获取解锁的条目
        local function getUnLockItem()
            for lv = treasureLv, 0, -1 do
                local tempItem = TreasureLvActiveRelation.items[tempInt + lv]
                if tempItem then
                    return tempItem
                end
            end
        end
        -- 获取未解锁的条目
        local function getLockItem()
            for lv = treasureLv + 1, 100 do
                local tempItem = TreasureLvActiveRelation.items[tempInt + lv]
                if tempItem then
                    return tempItem
                end
            end
        end
        -- 根据 TreasureLvActiveRelation item 获取相应属性
        local function getActiveAttrItem(activeItem)
            local tempRet = {}
            tempRet.treasureModelID = activeItem.ID
            tempRet.needLV = activeItem.Lv
            tempRet[activeAttrEnumName] = activeItem.totalAttrUpVal

            return tempRet
        end

        local unlockItem = getUnLockItem()
        local lockItem = getLockItem()

        local ret = {}
        if unlockItem then
            table.insert(ret, getActiveAttrItem(unlockItem))
        end
        if lockItem then
            table.insert(ret, getActiveAttrItem(lockItem))
        end
        return ret
end

--- 获取宝物解锁属性的显示形式
--[[
-- 参数
     treasureLvActiveItem: TreasureLvActiveRelation.items 中单个条目的内容
-- 返回值：
    {
        {
            name: 名称
            value: 值的字符串形式
        },

        {
            name: 名称
            value: 值的字符串形式
        }
        ...
    }
 ]]
function ConfigFunc:getTreasureLvActiveViewItem(treasureLvActiveItem)
    if not treasureLvActiveItem or type(treasureLvActiveItem) ~= 'table' then
        return {}
    end
    local ret = {}
    for key, value in pairs(treasureLvActiveItem) do
        if type(value) == "number" and value > 0 then
            local tempValue = getAttrViewStr(key, value)
            if tempValue and tempValue ~= "" then
                local tempItem = {}
                tempItem.name = FightattrName[ConfigFunc:getFightAttrEnumByName(key)]
                tempItem.value = tempValue
                table.insert(ret, tempItem)
            end
        end
    end
    return ret
end

-- ================ TreasureStepRelation.lua (宝物进阶属性配置表相关借口) ==================================

-- 根据宝物 treasureModelID 和 step 获取相关属性
--[[
--  返回值
    {
        needLV = 0,
        HP = 0,
        AP = 0,
        DAMADDR = 0,
        DAMCUTR = 0,
        stepUpUse = "1112,0,50000||1605,16050020,1",
        stepUpUseSub = "1112,0,50000||1402,14021109,1"
    }
    -- 特别说明,属性表取的是当前step+1,消耗表取当前step。
 ]]
function ConfigFunc:getTreasureStepItem(treasureModelID, step)
    local ret = {needLV = 100, HP = 0, AP = 0, DAMADDR = 0, DAMCUTR = 0, stepUpUse = {}, stepUpUseSub = {}}
    local modelItem = TreasureModel.items[treasureModelID]
    if not modelItem then
        return ret
    end
    
    local tempId = modelItem.typeID * 100000 + modelItem.valueLv * 1000 + step  -- ID = "#ID=(价等*1000+阶数)",
    local tempStepModel = TreasureStepAttrRelation.items[tempId]

    if not tempStepModel then
        return ret
    end
    -- 解析进阶属性
    local stepUpAttrStr = splitStrBySep(tempStepModel.totalAtrrStr, ",")
    for _, item in pairs(stepUpAttrStr) do
        local tempList = splitStrBySep(item, "|")
        if #tempList == 2 then
            local name = ConfigFunc:getFightNameByEnum(tonumber(tempList[1]))
            ret[name] = tonumber(tempList[2])
        end
    end

    -- 解析进阶消耗和需要的强化等级
    local tempId = modelItem.valueLv * 1000 + step - 1
    local stepItem = TreasureStepRelation.items[tempId]

    if stepItem then
        ret.needLV = stepItem.needLv
        local alwaysUse = AnalysisStrResList(stepItem.upUseExtraStr)

        ret.stepUpUse = clone(alwaysUse)
        ret.stepUpUseSub = clone(alwaysUse)
        -- 进阶消耗(精华石)
        local tempList = AnalysisStrResList(stepItem.upUseBaseSubStr)
        for _, item in pairs(tempList) do
            table.insert(ret.stepUpUse, item)
        end
        -- 进阶消耗替代品(同名卡）
        table.insert(ret.stepUpUseSub, {resourcetypeSub = modelItem.typeID, modelId = modelItem.ID, count = stepItem.upUseBaseCardNum})
        return ret
    end
end
--- 获取宝物的进阶属性的显示形式
--[[
-- 参数
     treasureModelId: 宝物的模型Id
     treasureStep：宝物当前的进阶数
-- 返回值：
    {
        {
            attrName: 属性名称
            name: 名称
            value: 值的字符串形式
        },

        {
            attrName: 属性名称
            name: 名称
            value: 值的字符串形式
        }
        ...
    }
 ]]
function ConfigFunc:getTreasureStepViewItem(treasureModelId, treasureStep)
    local tempStepModel = ConfigFunc:getTreasureStepItem(treasureModelId, treasureStep)
    if not tempStepModel then
        return {}
    end
    local ret = {}
    local attrNameList = {"AP", "HP", "DAMADDR", "DAMCUTR"}
    for index = 1, #attrNameList do
        local tempName = attrNameList[index]
        local tempValue = tempStepModel[tempName] or 0
        if tempValue > 0 then
            local tempItem = {}
            tempItem.attrName = tempName
            tempItem.name = FightattrName[ConfigFunc:getFightAttrEnumByName(tempName)]
            tempItem.value = getAttrViewStr(tempName, tempValue)
            table.insert(ret, tempItem)
        end
    end

    return ret
end




-- ================ PrModel.lua ( 获取羁绊模型配置表属性的接口 )============================
--- 根据羁绊模型Id获取羁绊的名字，如果没有找到该羁绊，则返回空
function ConfigFunc:getPrName(prModelId)
    if not prModelId then
        return ""
    end

    require("Config.PrModel")

    local tempItem = PrModel.items[prModelId]
    if not tempItem then
        return ""
    end
    return tempItem.name
end

--- 根据羁绊模型Id获取羁绊的描述，如果没有找到该羁绊，则返回空
--[[
-- 参数
    params 中的各项为：
    {
        heroId:当前人物的实体ID
        prModelId: PrModel配置表中条目的唯一标识Id
        introColor: 显示描述的颜色
        prColor: 有某物品的颜色
        notPrColor: 没有某物品的颜色
        slotId: 如果该参数为有效值，表示获取阵容中某羁绊的描述，否则是获取未上阵学员的羁绊信息，默认为nil
        isMateSlot: 是否是小伙伴卡槽， slotId无效时，该参数也无效，默认为不是小伙伴
        formationInfo：阵容信息，如果slotId为nil，那么该参数无意义；如果 sloltId 为有效值，那么该参数默认值为玩家自己的阵容信息。
    }
 ]]
function ConfigFunc:getPrIntro(params)
    if not params or not params.prModelId then
        return ""
    end
    require("Config.PrModel")
    local tempItem = PrModel.items[params.prModelId]
    if not tempItem then
        return ""
    end

    -- 找到某装备
    local function foundEquip(equipModelId)
        if not params.slotId or not params.isMateSlot and (params.slotId < 1 or params.slotId >= MAX_HERO_SLOT_COUNT)  then -- 没有上阵学员的羁绊
            return NetworkResData:findEquipByModelId(equipModelId)
        else
            if params.isMateSlot then
                return false
            end

            local formation = params.formationInfo or NetworkResData:getFormationInfo()
            local slotInfo = formation and formation.SlotInfos and formation.SlotInfos[params.slotId]
            if not slotInfo then
                return false
            end
            if slotInfo.Weapon and slotInfo.Weapon.EquipModelId == equipModelId then
                return true
            end
            if slotInfo.Helmet and slotInfo.Helmet.EquipModelId == equipModelId then
                return true
            end
            if slotInfo.Clothes and slotInfo.Clothes.EquipModelId == equipModelId then
                return true
            end
            if slotInfo.Necklace and slotInfo.Necklace.EquipModelId == equipModelId then
                return true
            end

            return false
        end
    end
    -- 找到某宝物
    local function foundTreasure(treasureModelId)
        if not params.slotId or not params.isMateSlot and (params.slotId < 1 or params.slotId >= MAX_HERO_SLOT_COUNT)  then -- 没有上阵学员的羁绊
            return NetworkResData:findTreasureByModelId(treasureModelId)
        else
            if params.isMateSlot then
                return false
            end

            local formation = params.formationInfo or NetworkResData:getFormationInfo()
            local slotInfo = formation and formation.SlotInfos and formation.SlotInfos[params.slotId]
            if not slotInfo then
                return false
            end
            if slotInfo.Book and slotInfo.Book.TreasureModelId == treasureModelId then
                return true
            end
            if slotInfo.Horse and slotInfo.Horse.TreasureModelId == treasureModelId then
                return true
            end

            return false
        end
    end
    -- 找到某学员
    local function foundHero(heroModelId)
        if not params.slotId or params.slotId < 1 or params.slotId >= MAX_HERO_SLOT_COUNT  then -- 没有上阵学员的羁绊
            return NetworkResData:findHeroByModelId(heroModelId)
        else
            local formation = params.formationInfo or NetworkResData:getFormationInfo()
            if formation and formation.SlotInfos then
                for index, item in pairs(formation.SlotInfos) do
                    if item.HeroModelId == heroModelId then
                        return true
                    end
                end
            end
            if formation and formation.MateInfos then
                for index, item in pairs(formation.MateInfos) do
                    if item.HeroModelId == heroModelId then
                        return true
                    end
                end
            end

            return false
        end
    end

    local prType = self:getPrTypeID(params.prModelId)
    local prMember = self:getPrMemberById(params.prModelId)

    -- 获取成员名称字符串和是否用户所有成员
    local function getMemberInfo()
        local prColor = params.prColor or "{1F9200}"
        local notPrColor = params.notPrColor or params.introColor or "{585045}"

        local haveAll = true
        local memberStrList = {}
        require("Common.CommonFunc")
        require("Data.NetworkResData")
        for _, item in pairs(prMember) do
            local tempModelId = item[1]
            if ResourceSubIsEquip(prType) then  -- 装备
                local found = false
                for _, modelId in pairs(item) do
                    if foundEquip(modelId) then  -- 玩家拥有该装备
                        tempModelId = modelId
                        found = true
                        break
                    end
                end
                local tempName = EquipModel.items[tempModelId].name
                if found then  -- 玩家拥有该装备
                    table.insert(memberStrList, prColor .. tempName)
                else
                    table.insert(memberStrList, notPrColor .. tempName)
                    haveAll = false
                end
            elseif ResourceSubIsTreasure(prType) then -- 宝物
                local found = false
                for _, modelId in pairs(item) do
                    if foundTreasure(modelId) then  -- 玩家拥有该宝物
                        tempModelId = modelId
                        found = true
                        break
                    end
                end
                local tempName = TreasureModel.items[tempModelId].name
                if found then -- 玩家拥有该宝物
                    table.insert(memberStrList, prColor .. tempName)
                else
                    table.insert(memberStrList, notPrColor .. tempName)
                    haveAll = false
                end
            elseif prType == ResourcetypeSub.eHero then -- 学员
                local found = false
                for _, modelId in pairs(item) do
                    if foundHero(modelId) then  -- 玩家拥有该学员
                        tempModelId = modelId
                        found = true
                        break
                    end
                end
                local tempName = HeroModel.items[tempModelId].name
                if found then -- 玩家拥有该学员
                    table.insert(memberStrList, prColor .. tempName)
                else
                    table.insert(memberStrList, notPrColor .. tempName)
                    haveAll = false
                end
            end
        end
        return table.concat(memberStrList, ","), haveAll
    end

    local memberStr, haveAll = getMemberInfo()
    local introColor = params.introColor or haveAll and "{1F9200}" or "{585045}"
    local retList = {}

    if prType == ResourcetypeSub.eHero  then
        table.insert(retList, string.format(TR("%s与%s%s同时上阵"), introColor, memberStr, introColor))
    else
        table.insert(retList, string.format(TR("%s装备%s%s"), introColor, memberStr, introColor))
    end

    --计算转生大师带来的属性变化
    local tempInfo = clone(NetworkResData:getRebornAttr())

    --自身转生的等级属性
    if params.heroId then
        local rebornId = 0
        local hero = NetworkResData:getHero(params.heroId)
        if hero and hero.RebornId then
            rebornId = math.floor(hero.RebornId / 10) * 10
            --指定人物的加成信息
            if RebornPrtypeRelation.items[rebornId] then
                tempInfo.AP = tempInfo.AP + RebornPrtypeRelation.items[rebornId].APR
                tempInfo.DEF = tempInfo.DEF + RebornPrtypeRelation.items[rebornId].DEFR
                tempInfo.HP = tempInfo.HP + RebornPrtypeRelation.items[rebornId].HPR
            end

        end
    end

    if tempItem.APR and tempItem.APR > 0 then
        local tempString = string.format("%s%+d%%", FightattrName[Fightattr.eAPR], tempItem.APR / 100)
        tempString = tempString..string.format("(+%d%%)",tempItem.APR/100 * tempInfo.AP)
        table.insert(retList, tempString)
    end
    if tempItem.HPR and tempItem.HPR > 0 then
        local tempString = string.format("%s%+d%%", FightattrName[Fightattr.eHPR], tempItem.HPR / 100)
        tempString = tempString..string.format("(+%d%%)", tempItem.HPR/100 *  tempInfo.HP)
        table.insert(retList, tempString)
    end
    if tempItem.DEFR and tempItem.DEFR > 0 then
        local tempString = string.format("%s%+d%%", FightattrName[Fightattr.eDEFR], tempItem.DEFR / 100)
        tempString = tempString..string.format("(+%d%%)", tempItem.DEFR/100 * tempInfo.DEF)
        table.insert(retList, tempString)
    end

    local tempStr = table.concat(retList, ",")
    return tempStr
end

--- 根据羁绊模型Id获取羁绊的类型ID，如果没有找到该羁绊，则返回0
function ConfigFunc:getPrTypeID(prModelId)
    if not prModelId then
        return 0
    end

    require("Config.PrModel")

    local tempItem = PrModel.items[prModelId]
    if not tempItem then
        return 0
    end
    return tempItem.typeID
end

--- 根据羁绊模型Id获取羁绊的成员，如果没有找到该羁绊，则返回{}
--[[
-- 参数
    prModelid: 羁绊模型Id
-- 返回值：
    { -- 达成羁绊需要该表的每项中至少有一个元素都存在
        { --
            modelId: 模型Id
            ...
        },

        ....
    }
 ]]
function ConfigFunc:getPrMemberById(prModelId)
    if not prModelId then
        return {}
    end

    require("Config.PrModel")
    local tempItem = PrModel.items[prModelId]
    return self:getPrMember(tempItem)
end

--- 根据羁绊模型Item获取羁绊的成员
--[[
-- 参数
    prModelItem: 羁绊模型表 PrModel 中的条目
-- 返回值：
    { -- 达成羁绊需要该表的每项中至少有一个元素都存在
        { --
            modelId: 模型Id
            ...
        },

        ....
    }
 ]]
function ConfigFunc:getPrMember(prModelItem)
    if not prModelItem or not prModelItem.member then
        return {}
    end

    local ret = {}
    local tempList = splitStrBySep(prModelItem.member, ",")
    for _, item in pairs(tempList) do
        local tempItem = {}
        local memberList = splitStrBySep(item, "|")
        for _, memberId in pairs(memberList) do
            table.insert(tempItem, tonumber(memberId))
        end
        if #tempItem > 0 then
            table.insert(ret, tempItem)
        end
    end
    return ret
end

-- ================ HeroPrRelation.lua ( 获取学员羁绊模型配置表属性的接口 )============================
--- 根据学员模型Id获取学员的羁绊信息
--[[
-- 参数：
    heroModelId：主将模型Id
-- 返回值列表中每个条目为：
    {
        ID = "#ID",
        name = "名称",
        intro = "简介",
        member = "羁绊成员",
        typeID = "成员资源类型ID",
        APR = "攻击加成%",
        HPR = "生命加成%",
        DEFR = "防御加成%"
    }
]]
function ConfigFunc:getHeroPrInfos(heroModelId)
    require("Config.PrModel")
    require("Config.HeroPrRelation")

    local ret = {}
    if (HeroPrRelation.items[heroModelId]) then
        for index, item in pairs(HeroPrRelation.items[heroModelId]) do
            if PrModel.items[item.PRModelId] then
                table.insert(ret, clone(PrModel.items[item.PRModelId]))
            end
        end
    end
    table.sort(ret, function(item1, item2)
        return item1.ID < item2.ID
    end)
    return ret
end

-- ================ GoodsModel.lua ( 获取物品模型配置表属性的接口 )============================
--- 根据物品模型Id获取物品的名字，如果没有找到该物品，则返回空
function ConfigFunc:getGoodsName(GoodsModelId)
    require("Config.GoodsModel")
    if not GoodsModelId then
        return ""
    end
    local tempItem = GoodsModel.items[GoodsModelId]
    if not tempItem then
        return ""
    end
    return tempItem.name
end

--- 根据物品模型Id获取物品的描述，如果没有找到该物品，则返回空
function ConfigFunc:getGoodsIntro(GoodsModelId)
    require("Config.GoodsModel")
    if not GoodsModelId then
        return ""
    end
    local tempItem = GoodsModel.items[GoodsModelId]
    if not tempItem then
        return ""
    end
    return tempItem.intro
end

--- 根据物品模型Id获取物品的资质，如果没有找到该物品，则返回 0
function ConfigFunc:getGoodsQuality(GoodsModelId)
    require("Config.GoodsModel")
    if not GoodsModelId then
        return 0
    end
    local tempItem = GoodsModel.items[GoodsModelId]
    if not tempItem then
        return 0
    end
    return tempItem.quality
end

--- 根据物品模型Id获取物品的图片，如果没有找到该物品，则返回空
function ConfigFunc:getGoodsPic(GoodsModelId)
    require("Config.GoodsModel")
    if not GoodsModelId then
        return ""
    end
    local tempItem = GoodsModel.items[GoodsModelId]
    if not tempItem then
        return ""
    end
    return tempItem.pic
end

-- ================ PlayerLvRelation.lua ( 玩家等级属性的接口 )============================
--- 判断玩家是否为最大等级 (Unlimited player level)
function ConfigFunc:playerIsMaxLv()
    return false
end

-- ================ Enums.lua ( 配置目录枚举文件相关的接口 )============================
--- 根据FightAttr的英文名称获取其枚举值
function ConfigFunc:getFightAttrEnumByName(fightAttrName)
    if not fightAttrName then
        return 0
    end

    local tempStr = "e"..fightAttrName
    if Fightattr[tempStr] then
        return Fightattr[tempStr]
    end
    return 0
end

--- 根据FightAttr的英文名称判断FightAttr是不是百分比
function ConfigFunc:fightAttrIsPercent(fightAttrName)
    if type(fightAttrName) ~= "string" then
        return false
    end
    return string.sub(fightAttrName, -1) == "R"
end

--- 根据FightAttr是否是三级属性
function ConfigFunc:fightAttrIsThirdAttr(fightAttrName)
    if fightAttrName == "HIT"
            or fightAttrName == "DOD"
            or fightAttrName == "CRI"
            or fightAttrName == "TEN"
            or fightAttrName == "BLO"
            or fightAttrName == "BOG"
            or fightAttrName == "CRID"
            or fightAttrName == "TEND" then
        return true
    end
    return false
end

--- 根据 Fightattr 枚举值名字 获取 Fightattr 的英文名，如：“eHP” －－> "HP"
--[[
-- 参数：
    fightEnumName: 枚举名字
-- 返回值：
   Fightattr 的英文名
 ]]
function ConfigFunc:getFightNameByEnum(fightEnumName)
    for key, value in pairs(Fightattr) do
        if value == fightEnumName then
            local strLen = string.len(key)
            return string.sub(key, 2, strLen)
        end
    end
end

-- ============ GuideRelation.lua ( 新手引导配置文件相关的接口 ) ====================
-- 引导Id的意义：
--[[
    1:  主引导
    .....
    .....

    70: 进入战斗场景中战斗前、战斗后的对话
    71: 点击战斗节点后并且在进入战斗场景前的对话
    72: 进入新的章节的对话
 ]]

-- 获取战斗节点的对白
--[[
-- 参数：
    fightNodeId: 战斗节点Id
-- 返回值：
    {
        [1] = {   -- 该节点第一场的对白
            beforeChat = nil,   -- 战斗前对白
            afterChat = nil,    -- 战斗后对白
            extraChat = nil,    -- 战斗中额外的对白
        }
        [2] = {   -- 该节点第二场的对白
            beforeChat = nil,   -- 战斗前对白
            afterChat = nil,    -- 战斗后对白
            extraChat = nil,    -- 战斗中额外的对白
        }
        [3] = {   -- 该节点第三场的对白
            beforeChat = nil,   -- 战斗前对白
            afterChat = nil,    -- 战斗后对白
            extraChat = nil,    -- 战斗中额外的对白
        }
    }
 ]]
function ConfigFunc:getBattleNodeChat(fightNodeId)
    require("Config.GuideRelation")
    local ret = {{}, {}, {}}
    -- 战斗节点对白引导
    local fightChatGuide = GuideRelation.items[70]
    if fightChatGuide then
        local function analyTriggerConfig(configStr)
            local tempList = splitStrBySep(configStr, ",")
            if #tempList == 2 then
                local tempConfig = {}
                tempConfig.fightNodeId = tonumber(tempList[1])
                tempConfig.index = tonumber(tempList[2])
                return tempConfig
            end
        end

        require("Data.NetworkResData")
        require("Data.EnumType")
        local playerId = NetworkResData:getPlayerInfo().PlayerId
        for _, item in pairs(fightChatGuide) do
            local tempConfig = analyTriggerConfig(item.triggerConfig)
            if tempConfig and (fightNodeId == tempConfig.fightNodeId) and tempConfig.index then
                if tempConfig.index == 1 then
                    if item.triggerTypeEnum == GuideTriggerType.eBattleNodeOrdinalStar then
                        if not LocalData:getBattleNodeDlg(fightNodeId, BattleNodeDlgType.eFirstBefore, playerId) then
                            ret[tempConfig.index].beforeChat = item.eventID
                            ret[tempConfig.index].beforeChatCB = function()
                                LocalData:setBattleNodeDlg(fightNodeId, {BattleNodeDlgType.eFirstBefore}, playerId)
                            end
                        end
                    elseif item.triggerTypeEnum == GuideTriggerType.eBattleNodeOrdinalEnd then
                        if not LocalData:getBattleNodeDlg(fightNodeId, BattleNodeDlgType.eFirstAfter, playerId) then
                            ret[tempConfig.index].afterChat = item.eventID
                            ret[tempConfig.index].afterChatCB = function()
                                LocalData:setBattleNodeDlg(fightNodeId, {BattleNodeDlgType.eFirstAfter}, playerId)
                            end
                        end
                    end
                elseif tempConfig.index == 2 then
                    if item.triggerTypeEnum == GuideTriggerType.eBattleNodeOrdinalStar then
                        if not LocalData:getBattleNodeDlg(fightNodeId, BattleNodeDlgType.eSecondBefore, playerId) then
                            ret[tempConfig.index].beforeChat = item.eventID
                            ret[tempConfig.index].beforeChatCB = function()
                                LocalData:setBattleNodeDlg(fightNodeId, {BattleNodeDlgType.eSecondBefore}, playerId)
                            end
                        end
                    elseif item.triggerTypeEnum == GuideTriggerType.eBattleNodeOrdinalEnd then
                        if not LocalData:getBattleNodeDlg(fightNodeId, BattleNodeDlgType.eSecondAfter, playerId) then
                            ret[tempConfig.index].afterChat = item.eventID
                            ret[tempConfig.index].afterChatCB = function()
                                LocalData:setBattleNodeDlg(fightNodeId, {BattleNodeDlgType.eSecondAfter}, playerId)
                            end
                        end
                    end
                elseif tempConfig.index == 3 then
                    if item.triggerTypeEnum == GuideTriggerType.eBattleNodeOrdinalStar then
                        if not LocalData:getBattleNodeDlg(fightNodeId, BattleNodeDlgType.eThirdBefore, playerId) then
                            ret[tempConfig.index].beforeChat = item.eventID
                            ret[tempConfig.index].beforeChatCB = function()
                                LocalData:setBattleNodeDlg(fightNodeId, {BattleNodeDlgType.eThirdBefore}, playerId)
                            end
                        end
                    elseif item.triggerTypeEnum == GuideTriggerType.eBattleNodeOrdinalEnd then
                        if not LocalData:getBattleNodeDlg(fightNodeId, BattleNodeDlgType.eThirdAfter, playerId) then
                            ret[tempConfig.index].afterChat = item.eventID
                            ret[tempConfig.index].afterChatCB = function()
                                LocalData:setBattleNodeDlg(fightNodeId, {BattleNodeDlgType.eThirdAfter}, playerId)
                            end
                        end
                    end
                end
            end
        end
    end

    print_X(ret, "ConfigFunc:getBattleNodeChat")
    return ret
end

-- 获取进入某节点对应战役前的对白的eventId
function ConfigFunc:getBeforeBattleEventId(fightNodeId)
    require("Config.GuideRelation")
    local fightChatGuide = GuideRelation.items[71]
    if fightChatGuide then
        for _, item in pairs(fightChatGuide) do
            if item.triggerTypeEnum == GuideTriggerType.eNodeButton and tonumber(item.triggerConfig) == fightNodeId then
                return item.eventID
            end
        end
    end
end

-- ============ BattleNodeBgRelation.lua (战役背景图配置文件相关的接口 ) ====================
-- 获取战斗节点对应的战役背景图
--[[
-- 参数
    fightNodeId = nil, -- 战斗节点Id
-- 返回值
    {
        第一场背景图,
        第二场背景图
        ...
    }
 ]]
function ConfigFunc:getBattleNodeBgList(fightNodeId)
    if not fightNodeId then
        -- fightNodeId 为nil，则在预选列表中随机选择一个
        local primary = {
            "langyawangshandong",
            "douyawangzhimu",
            "xiagu",
            "senlin_yewan",
            "gusi",
            "nfjlql",
            "dixiazhongrudong",
            "dixiamuxue",
            "shinei",
            "nailuochengbao_caochang",
        }
        return primary[Random(10)]
    end

    require("Config.BattleNodeBgRelation")

    local tempItem = BattleNodeBgRelation.items[fightNodeId]
    if tempItem then
        --for index, item in pairs(tempItem) do
        --    ret[item.nodeOrder] = string.format("%s", item.bgPic)
        --end
        return tempItem[1].bgPic
    end
    --return ret
end

-- ================== GiftLvRelation.lua (等级礼包配置文件相关接口) ===================
-- 获取领取等级礼包的最大等级
function ConfigFunc:getMaxGiftLv()
    require("Config.GiftLvRelation")
    local ret = 1
    for index, item in pairs(GiftLvRelation.items) do
        if index > ret then
            ret = index
        end
    end
    return ret
end

-- ================== PvpRankFirstRewardRelation.lua (决斗最高排名奖励配置文件相关接口) ================
-- 获取玩家从某排名提升到另外一个排名可获得的奖励
function ConfigFunc:getUpgradeRankReward(oldRank, oldStep, newRank)
    if not oldRank or not oldStep or not newRank or oldRank < newRank then
        return {}
    end

    -- 获取某排名的钻石PvpRankRewardRelation
    local function getRankReward(step, rank)
        if not rank then
            return {}
        end
        local tempReward = PvpRankFirstRewardRelation.items[step][rank]
        if not tempReward then
            if step > 1 then
                tempReward = PvpRankFirstRewardRelation.items[step - 1][1]
            end
            if not tempReward then
                return {}
            end
        end
        return AnalysisStrResList(tempReward.firstReward)
    end

    local newReward = getRankReward(oldStep, newRank)
    local oldReward = getRankReward(oldStep, oldRank)
    local ret = {}
    for _, item in pairs(newReward) do
        local insertItem = clone(item)
        for _, otherItem in pairs(oldReward) do
            if item.resourcetypeSub == otherItem.resourcetypeSub and item.modelId == otherItem.modelId then
                insertItem.count = insertItem.count - otherItem.count
                break
            end
        end
        if insertItem.count > 0 then
            table.insert(ret, insertItem)
        end
    end
    return ret
end

-- ================== EquipGroupModel.lua (装备套装列表配置文件相关接口) ==================
-- 根据装备模型Id和实例Id获取套装中的其他模型Id，
--[[
    参数：
        equipModelId： 装备模型Id
        equipId: 装备实例Id，如果为nil则不判断该装备是否已上阵
        slotEquipModels: 如果该装备已上阵，该参数为该卡槽上的所有装备模型Id，如果为nil，则获取玩家自己阵容该卡槽的装备模型Id列表
    返回值：模型Id列表
    {
        modelId ,  -- modelId 为模型id
        ...
    }
--]]
function ConfigFunc:getGroupModelIds(equipModelId, equipId, slotEquipModels)
    if not equipModelId then
        print("ConfigFunc:getGroupModelIds param equipModelId is nil, so return empty")
        return {}
    end

    require("Config.EquipModel")
    local tempModelItem = EquipModel.items[equipModelId]
    if not tempModelItem or not tempModelItem.equipGroupID or tempModelItem.equipGroupID < 1  then
        print("ConfigFunc:getGroupModelIds invalid equipModelId or this equip groupId < 1, so return empty ")
        return {}
    end
    local groupModelList = ConfigFunc:getEquipGroupList(tempModelItem.equipGroupID)
    if not groupModelList then
        print("ConfigFunc:getGroupModelIds , not found EquipGroupModel item, so return empty")
        return {}
    end

    local typeIdList = {ResourcetypeSub.eWeapon, ResourcetypeSub.eHelmet, ResourcetypeSub.eClothes, ResourcetypeSub.eNecklace }
    local ret = {}
    for index = 1, #typeIdList do
        local tempModels = groupModelList[typeIdList[index]]
        if typeIdList[index] == tempModelItem.typeID then  -- 与传入模型Id 的装备相同时，使用传入的模型Id
            table.insert(ret, equipModelId)
        elseif tempModels and #tempModels > 0 then
            if #tempModels == 1 then   -- 如果套装列表中某类型装备只有一个ModelId可供选择，则直接使用这个即可
                table.insert(ret, tempModels[1])
            elseif #tempModels > 1 then -- 如果套装列表中某类型装备有多个，则需要找出最合适的一个。
                require("Common.CommonFunc")
                if IdIsValid(equipId) then -- 如果传入的装备实例id是无效值，则取该类型装备备选列表中的第一个
                    require("Data.NetworkResData")
                    local information, slotId = slotEquipModels ~= nil, nil
                    if not information then
                        information, slotId = NetworkResData:equipInFormation(equipId)
                        slotEquipModels = NetworkResData:getFormationEquipModel(slotId)
                    end
                    if information then
                        local found = false
                        for _, groupModelId in pairs(tempModels) do
                            if slotEquipModels[groupModelId] then
                                found = true
                                table.insert(ret, groupModelId)  --
                                break
                            end
                        end
                        if not found then  -- 如果该卡槽上上阵的装备不是套装中的任何一个，则使用套装列表中该类型列表的第一个
                            table.insert(ret, tempModels[1])
                        end
                    else  -- 未上阵也使用套装列表中该类型列表的第一个
                        table.insert(ret, tempModels[1])
                    end
                else
                    for _, w in ipairs(tempModels) do
                        local item = EquipModel.items[w]
                        if item.colorLV == tempModelItem.colorLV then
                            table.insert(ret, w)
                            break
                        end
                    end
                    --table.insert(ret, tempModels[1])
                end
            end
        end
    end
    return ret
end

-- ================== NewWraithModel.lua (新妖灵模型配置文件相关接口)
--- 获取新妖灵的显示属性
--[[
-- 参数
    newWraithModelId: 新妖灵的模型Id
    newWraithLv: 新妖灵的等级
-- 返回值
    {
        {
            name: 名称
            value: 值的字符串形式
        },

        {
            name: 名称
            value: 值的字符串形式
        }
        ...
    }
 ]]
function ConfigFunc:getNewWraithAttrInfo(newWraithModelId, newWraithLv)
    local ret = {}
    local tempModel = NewWraithModel.items[newWraithModelId]
    if not tempModel then
        return ret
    end

    if tempModel.attrBaseVal > 0 or tempModel.attrUpVal > 0 then
        local tempItem = {}
        tempItem.name = FightattrName[tempModel.attrEnum] or ""

        if newWraithLv > 0 then
            tempItem.value = getAttrViewStr(tempModel.attrEnum, tempModel.attrBaseVal + tempModel.attrUpVal * (newWraithLv - 1))
        else
            tempItem.value = getAttrViewStr(tempModel.attrEnum, tempModel.attrBaseVal)
        end
        table.insert(ret, tempItem)
    end
    if tempModel.attrBaseVal2 > 0 or tempModel.attrUpVal2 > 0 then
        local tempItem = {}
        tempItem.name = FightattrName[tempModel.attrEnum2] or ""

        if newWraithLv > 0 then
            tempItem.value = getAttrViewStr(tempModel.attrEnum2, tempModel.attrBaseVal2 + tempModel.attrUpVal2 * (newWraithLv - 1))
        else
            tempItem.value = getAttrViewStr(tempModel.attrEnum2, tempModel.attrBaseVal2)
        end
        table.insert(ret, tempItem)
    end

    if tempModel.wraithType == 10 then -- 经验妖灵
        local tempItem = {}
        tempItem.name = TR("经验")
        tempItem.value = tostring(tempModel.baseExp)
        table.insert(ret, tempItem)
    end

    return ret
end

--- 判断新妖灵是否是可以叠加的妖灵（目前只有绿色妖灵经验可以叠加）
--[[
-- 参数
   newWraithModelId：新妖灵的模型Id
-- 返回值
   true:
   false:
 ]]
function ConfigFunc:newWraithHaveNum(newWraithModelId)
    local tempModel = NewWraithModel.items[newWraithModelId]
    if not tempModel then
        return false
    end
    if tempModel.wraithType == 10 then -- 经验妖灵
        local colorLv = getColorLvByQuality(tempModel.quality)
        if colorLv == 2 then -- 绿色妖灵经验
            return true
        end
    end
    return false
end

--- 判断新妖灵是否为经验妖灵
function ConfigFunc:newWraithIsEXPWraith(newWraithModelId)
    local tempModel = NewWraithModel.items[newWraithModelId or 0]
    if not tempModel then
        return false
    end
    return tempModel.wraithType == 10
end


--- 判断宝石是否是可以叠加的
--[[
params:
   modelId
retVal:
   true:
   false:
 ]]
 function ConfigFunc:gemIsStack(modelId)
    return false
end

--- 将goodsOutputOddsCode转换为对应cardData
function ConfigFunc:getGoodsOutData(outOddsCode)
    require("Config.GoodsOutputRelation")

    local goodsOutputRelation = GoodsOutputRelation.items[outOddsCode]
    if not goodsOutputRelation then
        return nil
    end

    local out = {}
    for i, v in ipairs(goodsOutputRelation) do
        table.insert(out, {
            resourceTypeSub = v.outputTypeID,
            modelId         = v.outputModelID,
            num             = v.outputNum,
        })
    end

    return out
end

-- 宠物操作相关
-- function ConfigFunc:getPlayerInfor(petModelId, Lv)
--     local petModel = PetModel.items[petModelId]
--     local attrString = splitStrBySep(petModel.baseAttrStr, ",")
--     local temp = {}
--     for i,v in pairs(attrString) do
--         local tempattr = splitStrBySep(v,"|")
--         temp[tonumber(tempattr[1])] = tonumber(tempattr[2])
--     end
--     local pet = {}
--     for i,v in pairs(temp) do
--         if i == Fightattr.ePetAPQua then
--             local va = self:calcPetAttrValue(petModel.petGrow, Fightattr.ePetAP, v, Lv )
--             pet.PetAP = va
--             pet.PetAPQua = v
--         elseif i == Fightattr.ePetHPQua then
--             local va = self:calcPetAttrValue(petModel.petGrow, Fightattr.ePetHP, v, Lv )
--             pet.PetHP = va
--             pet.PetHPQua = v
--         elseif i == Fightattr.ePetDEFQua then
--             local va = self:calcPetAttrValue(petModel.petGrow, Fightattr.ePetDEF, v, Lv )
--             pet.PetDEF = va
--             pet.PetDEFQua = v
--         elseif i == Fightattr.ePetSPDQua then
--             local va = self:calcPetAttrValue(petModel.petGrow, Fightattr.ePetSPD, v, Lv )
--             pet.PetFSP = va
--             pet.PetFSPQua = v
--         end
--     end

--     pet.SkillIds = {
--         ["3"] = {
--             [1] = {
--                 SkillId = petModel.baseSkillID,
--                 SkillIndex = 1,
--                 SkillExp = 0,
--             },
--         }
--     }

--     return pet
-- end
-- -- 计算宠物具体属性值
-- function ConfigFunc:calcPetAttrValue( growR,attr,value,Lv )
--     local attrR
--     if attr == Fightattr.ePetAP then
--         attrR = PetConfig.items[1].petAPR
--     elseif attr == Fightattr.ePetHP then
--         attrR = PetConfig.items[1].petHPR
--     elseif attr == Fightattr.ePetDEF then
--         attrR = PetConfig.items[1].petDEFR
--     elseif attr == Fightattr.ePetSPD then
--         attrR = PetConfig.items[1].petSPDR
--     end
--     return  math.floor(growR / 10000 * value * attrR * Lv)
-- end

-- -- 获取宠物的属性名字
-- function ConfigFunc:getPetAttrName( attrId,needColon )
--     local str = ""
--     if attrId == Fightattr.ePetAP then
--         str = TR("攻击")
--     elseif attrId == Fightattr.ePetHP then
--         str = TR("生命")
--     elseif attrId == Fightattr.ePetDEF then
--         str = TR("防御")
--     elseif attrId == Fightattr.ePetSPD then
--         str = TR("先手")
--     end
--     return needColon and str..":" or str
-- end

-- -- 根据技能列表整合排序主动技能
-- function ConfigFunc:mergeAndSortActiveSkill( skillIdList )
--     --1,3 为主动,
--     local ret = clone(skillIdList["1"] or {})
--     for k,v in pairs(skillIdList["3"] or {}) do
--         table.insert(ret,v)
--     end

--     -- 根据技能的释放顺序排序
--     table.sort(ret,function ( left,right )
--         return left.SkillIndex < right.SkillIndex
--     end)

--     return ret
-- end

-- 是否是神将
function ConfigFunc:isSuperHero( modelId )
    local tempModel = HeroModel.items[modelId]
    if not tempModel then
        return false
    end

    -- 18资质为神将
    return tempModel.quality == 18
end

-- 获取天空之城的精灵的模型缩放值
function ConfigFunc:getGodDomainMountScale( lv )
    local tempModel = GoddomainMountLvRelation.items[lv]
    if not tempModel then
        return 1
    end
    return tempModel.body / 10000
end

-- 获取天空之城精灵技能buff的名字
function ConfigFunc:getChipBuffName( buffId )
    local tempTable = {
        [GoddomainChipbuff.eOccupyTime] = TR("占领时间"),
        [GoddomainChipbuff.eResurrectionTime] = TR("复活时间"),
        [GoddomainChipbuff.eSpeed] = TR("速度"),
        [GoddomainChipbuff.eSpeedR] = TR("速度%"),
        [GoddomainChipbuff.eVertigo] = TR("眩晕"),
        [GoddomainChipbuff.eInvisible] = TR("隐身"),
        [GoddomainChipbuff.eFlash] = TR("闪现"),
        [GoddomainChipbuff.eDelivery] = TR("传送"),
        [GoddomainChipbuff.eTrap] = TR("陷阱"),
        [GoddomainChipbuff.eMagicImmunity] = TR("魔免"),
        [GoddomainChipbuff.eDispel] = TR("驱散"),
    }
    return tempTable[buffId] or ""
end