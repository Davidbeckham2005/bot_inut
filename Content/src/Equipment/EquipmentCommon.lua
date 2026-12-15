--[[
-- 文件名：EquipmentCommon.lua
-- 描述：装备公共模块
-- 创建人：zhangwei
-- 创建时间：2014.07.31
--]]


local Ctrl = require("Common.Ctrl")

local Equipment = {}

local FightattrKey = {
    [Fightattr.eHP]   = "HP",
    [Fightattr.eAP]   = "AP",
    [Fightattr.eDEF]  = "DEF",
    [Fightattr.eSPD]  = "SPD",
    [Fightattr.eRP]   = "RP",
    [Fightattr.eHIT]  = "HIT",
    [Fightattr.eDOD]  = "DOD",
    [Fightattr.eCRI]  = "CRI",
    [Fightattr.eTEN]  = "TEN",
    [Fightattr.eBLO]  = "BLO",
    [Fightattr.eBOG]  = "BOG",
    [Fightattr.eCRID] = "CRID",
    [Fightattr.eTEND] = "TEND",
    [Fightattr.eDAM]  = "DAM",
    [Fightattr.eAPR]  = "APR",
    [Fightattr.eHPR]  = "HPR",
    [Fightattr.eDEFR] = "DEFR",
    [Fightattr.eCP]   = "CP",
    [Fightattr.eBCP]  = "BCP",
    [Fightattr.eCPR]  = "CPR",
    [Fightattr.eBCPR] = "BCPR",
    [Fightattr.eDAMADD]    = "DAMADD",
    [Fightattr.eDAMCUT]    = "DAMCUT",
    [Fightattr.eDAMADDR]   = "DAMADDR",
    [Fightattr.eDAMCUTR]   = "DAMCUTR",
    [Fightattr.eRADAMADDR] = "RADAMADDR",
    [Fightattr.eRADAMCUTR] = "RADAMCUTR",
    [Fightattr.eRBDAMADDR] = "RBDAMADDR",
    [Fightattr.eRBDAMCUTR] = "RBDAMCUTR",
    [Fightattr.eRCDAMADDR] = "RCDAMADDR",
    [Fightattr.eRCDAMCUTR] = "RCDAMCUTR",
    [Fightattr.eRDDAMADDR] = "RDDAMADDR",
    [Fightattr.eRDDAMCUTR] = "RDDAMCUTR",
    [Fightattr.eDebuff] = "Debuff",
    [Fightattr.eBanAct] = "BanAct",
    [Fightattr.eBanRA]  = "BanRA",
    [Fightattr.eBanNA]  = "BanNA",
    [Fightattr.eBanRP]  = "BanRP",
    [Fightattr.eBanHP]  = "BanHP",
    [Fightattr.eShield] = "Shield",
    [Fightattr.eHPDOT]  = "HPDOT",
    [Fightattr.eHPHOT]  = "HPHOT",
}
Equipment.FightattrKey = FightattrKey


--[[
-- @function 检查数字是否有效
--]]
function Equipment.checkNumber(num)
    if not num or num == INVALID_NUMBER then num = 0 end
    return num
end

---
--[[
-- @return slotUsed = {
-- [1] = {} -- baglist
-- [2] = {} -- heros
-- [3] = {} -- heros
-- ...
-- }
--]]
function Equipment.getSlotList()
    -- 所有的上阵信息
    local slotlist = NetworkResData:getFormationInfo().SlotInfos or {}

    local ret = {}
    local equipUsed = {}
    -- 整理上阵卡槽中的装备和学员信息
    for slotIndex, slotItem in ipairs(slotlist) do
        if IdIsValid(slotItem.HeroId) then
            local equipList = {}
            -- 处理卡槽上的装备
            for _, equipItem in ipairs({slotItem.Weapon, slotItem.Helmet, slotItem.Necklace, slotItem.Clothes}) do
                if IdIsValid(equipItem.Id) then
                    local item = Equipment.newEquipment(equipItem)
                    equipUsed[equipItem.Id] = item
                    table.insert(equipList, item)
                end
            end
            -- 处理卡槽上的宝物
            for _, treasureItem in ipairs({slotItem.Book, slotItem.Horse}) do
                if IdIsValid(treasureItem.Id) then
                    local item = Equipment.newTreasure(treasureItem)
                    equipUsed[treasureItem.Id] = item
                    table.insert(equipList, item)
                end
            end

            table.insert(ret, {
                slotId = slotItem.SlotId,
                entityId= slotItem.HeroId,
                modelId= slotItem.HeroModelId,
                property = slotItem.Property,
                dataset= equipList,
            })
        end
    end

    -- 整理装备背包中的信息
    local bagEquipList = {}
    -- 整理未上阵的装备信息
    for _, equipItem in ipairs(NetworkResData:getEquipList()) do
        if equipUsed[equipItem.Id] then
            table.merge(equipUsed[equipItem.Id], equipItem)
        else
            local tempItem = Equipment.newEquipment(equipItem)
            if tempItem then
                table.insert(bagEquipList, tempItem)
            end
        end
    end
    Equipment.sort(bagEquipList)
    -- 整理未上阵的宝物信息
    local treasureExps = {}
    local normalTreasures = {}
    for _, treasureItem in ipairs(NetworkResData:getTreasureList()) do
        if equipUsed[treasureItem.Id] then
            table.merge(equipUsed[treasureItem.Id], treasureItem)
        else
            -- 单独处理经验经验
            local tempItem = Equipment.newTreasure(treasureItem)
            if tempItem then
                if Equipment.isTreasureExp(tempItem) then
                    table.insert(treasureExps, tempItem)
                else
                    table.insert(normalTreasures, tempItem)
                end
            end
        end
    end
    Equipment.sort(normalTreasures)
    for _, treasureItem in ipairs(normalTreasures) do
        table.insert(bagEquipList, treasureItem)
    end
    table.insert(ret, {
        dataset = bagEquipList,
        explist = treasureExps,
    })

    -- 将包裹和宝物经验单独列出来
    ret.baglist = bagEquipList
    ret.explist = treasureExps

    return ret
end


--[[
-- 读取基础数据
--
"treasureObj" = {
    "TEN" = 3,
    "HIT" = 0,
    "AP" = 0,
    "HP" = 2000,
    "BOG" = 0,
    "TEND" = 0,
    "CRID" = 0,
    "BLO" = 0,
    "CRI" = 0,
    "DOD" = 0,
    "DEF" = 0,
    "prHeroModelIds" = {},
    "debrisModelIds" = {},
    "intro" = "拥有两条尾巴的神秘妖猫，爱与人类亲近，紧急情况下身体会变得巨大。",
    "getLvActiveRelation" = function: 0x21d1be50,
    "getLvRelation" = function: 0x21d1be30,
    "getStepRelation" = function: 0x21d1be70,
    "outputResource" = "1605,16050020,1",
    "EXP" = 900000,
    "baseExp" = 30000,
    "Step" = 0,
    "maxStep" = 10,
    "Lv" = 20,
    "maxLV" = 40,
    "name" = "叉尾猫",
    "pic" = "bw_21618",
    "ifBase" = false,
    "typeID" = 1402,
    "quality" = 16,
    "ID" = 14021618,
    "TreasureModelId" = 14021618,
    "Id" = "fe05ec06-aec9-400e-87f7-7170b2474c19",
}
--
--]]
local _equipMetaCache = {}
local _treasureMetaCache = {}

local function _equipGetStepRelation(self)
    require("Config.EquipStepRelation")
    return EquipStepRelation.items[self.EquipModelId]
end

local function _treasureGetLvActiveRelation(self)
    require("Config.TreasureLvActiveRelation")
    return TreasureLvActiveRelation.items[self.TreasureModelId]
end

function Equipment.newEquipment(equipItem, slotlist)
    if not equipItem or not equipItem.EquipModelId then
        return equipItem
    end
    require("Config.EquipModel")
    local model = EquipModel.items[equipItem.EquipModelId]
    local ret = {}
    for k, v in pairs(equipItem) do
        ret[k] = v
    end
    if model then
        local mt = _equipMetaCache[equipItem.EquipModelId]
        if not mt then
            mt = { __index = model }
            _equipMetaCache[equipItem.EquipModelId] = mt
        end
        setmetatable(ret, mt)
    end

    if not ret.Step then
        ret.Step = 0
    end

    -- 最高阶数
    if not ret.maxStep then
        ret.maxStep = (model and model.maxStep) or 10
    end

    -- 最高等级
    if not ret.maxLV then
        local player = NetworkResData:getPlayerInfo()
        ret.maxLV = ((player and player.Lv) or 1) * 2
    end

    -- 进阶信息
    ret.getStepRelation = _equipGetStepRelation

    return ret
end

function Equipment.newTreasure(treasureItem, slotlist)
    if not treasureItem or not treasureItem.TreasureModelId then
        return treasureItem
    end

    require("Config.TreasureModel")
    local model = TreasureModel.items[treasureItem.TreasureModelId]
    local ret = {}
    for k, v in pairs(treasureItem) do
        ret[k] = v
    end
    if model then
        local mt = _treasureMetaCache[treasureItem.TreasureModelId]
        if not mt then
            mt = { __index = model }
            _treasureMetaCache[treasureItem.TreasureModelId] = mt
        end
        setmetatable(ret, mt)
    end

    -- 最高阶数
    if not ret.maxStep then
        ret.maxStep = (model and model.maxStep) or 10
    end

    -- 最高等级
    local baseMaxLv = (model and model.maxLV) or 0
    local player = NetworkResData:getPlayerInfo()
    ret.maxLV = math.min(baseMaxLv, (player and player.Lv) or 1)

    -- 解锁信息
    ret.getLvActiveRelation = _treasureGetLvActiveRelation

    return ret
end


--[[
-- @function 排序函数
--]]
function Equipment.sort(list)
    table.sort(list, function(_a, _b)
        local order = false
        local _aId = _a.EquipModelId or _a.TreasureModelId or 0
        local _bId = _b.EquipModelId or _b.TreasureModelId or 0
        local _aQ = _a.quality or 0
        local _bQ = _b.quality or 0
        local _aS = _a.Step or 0
        local _bS = _b.Step or 0
        local _aL = _a.Lv or 0
        local _bL = _b.Lv or 0

        if _aQ ~= _bQ then
            order = _aQ > _bQ
        elseif _aS ~= _bS then
            order = _aS > _bS
        elseif _aId == _bId then
            order = _aL > _bL
        else
            order = _aId > _bId
        end

        if sortOrder then order = not order end
        return order
    end)

    return list
end


function Equipment.isTreasureExp(model)
    local flag = false

    if model and model.TreasureModelId then
        if model.maxLV then
            flag = model.maxLV == 0
        else
            local list = {
                14010803, 14011304,
                14020803, 14021304,
            }
            for i, v in ipairs(list) do
                if model.TreasureModelId == v then
                    flag = true
                    break
                end
            end
        end
    end

    return flag
end

--[[
-- @param params = {
-- typelist = {type},  -- 可用类型
-- excludelist = {id},  -- 排除ID
-- basis = true,  -- 基础资质
-- }
--]]
function Equipment.filter(params)
    if not params.typelist then params.typelist = NULL end
    if not params.excludelist then params.excludelist = NULL end

    return function(item)
        local enabled = false
        -- 选择类型
        for i, v in ipairs(params.typelist) do
            if item.typeID == v then
                enabled = true
            end
        end

        if enabled then
            -- 排除列表
            for i, v in ipairs(params.excludelist) do
                local typename = type(v)
                if typename == "string" then
                    if item.Id == v then
                        enabled = false
                    end
                elseif typename == "number" then
                    local modelId = item.TreasureModelId or item.EquipModelId
                    if modelId == v then
                        enabled = false
                    end
                end
            end

            -- 资质颜色
            if params.basis and enabled then
                local starLv, colorLV = Equipment.getQualityLevel(item.quality)
                enabled = colorLV < 4
            end
        end

        return enabled
    end
end


--[[
-- @function
--]]
function Equipment.canEquipExtra(equip)
    local enabled = false
    local openLevel = 0

    if equip.EquipModelId then
        require("Config.EquipStepRelation")
        local dataset = EquipStepRelation.items[equip.EquipModelId]
        if dataset then
            openLevel = dataset[0].needLV
            enabled = true
            --enabled = equip.Lv >= openLevel
        end
    elseif equip.TreasureModelId then
        enabled = equip.maxStep > 0
    end

    return enabled, openLevel
end


--[[
-- @function
--]]
function Equipment.getQualityLevel(quality)
    require("Config.QualityModel")
    local qualityList = QualityModel.items
    local v = qualityList and quality and qualityList[quality]
    if v then
        return v.starLV or 0, v.colorLV or 0
    end
    return 0, 0
end


--[[
-- 格式化装备属性
-- @param key = "HIT" or Fightattr.eHIT
-- @param value = 100
-- @param plus = true/false
-- @return name, value
--]]
function Equipment.formatFightAttr(key, value, plus)
    local typename = type(key)
    local keylist1, keylist2, name
    local function tfind(array, value)
        for i, v in ipairs(array) do
            if value == v then return true end
        end
        return false
    end

    if typename == "number" then
        keylist1 = {
--            Fightattr.eHIT, Fightattr.eDOD, Fightattr.eCRI,
--            Fightattr.eTEN, Fightattr.eBOG,
--            Fightattr.eCRID, Fightattr.eTEND
        }
        keylist2 = {
            Fightattr.eAPR, Fightattr.eHPR, Fightattr.eDEFR, Fightattr.eCPR,
            Fightattr.eBCPR, Fightattr.eDAMADDR, Fightattr.eDAMCUTR,
        }
        name = FightattrName[key]
    elseif typename == "string" then
        local k = Fightattr["e"..key]
        local textlist = {FSP= TR("先手"), HPRHero= TR("血量"), APRHero= TR("攻击"), DEFRHero= TR("防御")}
        if k then
            name = FightattrName[k]
        else
            name = textlist[key]
        end
        keylist1 = {"HIT", "DOD", "CRI", "TEN", "BLO", "BOG", "CRID", "TEND"}
        keylist2 = {"APR", "HPR", "DEFR", "CPR", "BCPR", "DAMADDR", "DAMCUTR", "HPRHero", "APRHero", "DEFRHero"}
    else
        if plus then
            value = "+"..value
        else
            value = tostring(value)
        end
        return name, value
    end

    if tfind(keylist1, key) then
        value = string.format("+%s%%", value)
    elseif tfind(keylist2, key) then
        value = string.format("+%s%%", value / 100)
    else
        value = math.round(value)
        if plus and value >= 0 then
            value = "+"..value
        else
            value = tostring(value)
        end
    end

    return name, value
end


function Equipment.newAttr(name, value, plus, dim)
    local fontSize = 20
    local cellSize = cc.size(200, 36)
    local dimColor = cc.c3b(0x90, 0x90, 0x90)
    local node = Ctrl.newNode()
    node:setContentSize(cellSize)

    local name = ui.newLabel({
        text= name.."：",
        color= dim and dimColor or ColorList.ccWhite,
        --font= _FONT_PANGWA,
        needOutLine= true,
        size= fontSize,
    })
    name:align(display.LEFT_CENTER, 0, cellSize.height/2)
    node:addChild(name)
    node.__name = name

    local sprite = ui.newScale9Sprite("dz_4.png")
    sprite:setContentSize(cc.size(128, 27))
    sprite:align(display.LEFT_CENTER, 60, cellSize.height/2)
    node:addChild(sprite)
    node.__sprite = sprite

    local valueColor = ColorList.ccWhite
    if dim then
        valueColor = dimColor
    elseif plus == true then
        valueColor = ColorList.ccGreen
    end

    local value = ui.newLabel({
        text= value,
        color= valueColor,
        --font= _FONT_PANGWA,
        needOutLine= true,
        size= fontSize,
    })
    value:align(display.LEFT_CENTER, 6, 14)
    sprite:addChild(value)
    node.__value = value

    function node:setPlus(plus)
        if self.__plus then
            self.__plus:removeFromParent()
            self.__plus = nil
        end
        if plus then
            local plusValue = ui.newLabel({
                text= plus,
                color= ColorList.ccGreen,
                size= fontSize,
                needOutLine= true,
                --font= _FONT_PANGWA,
            })
            local plusIcon = ui.newSprite("c_91.png")

            local plusNode = Ctrl.linearLayout({nodes= {plusValue, plusIcon}, direction= "horizontal"})
            plusNode:setCascadeOpacityEnabled(true)
            plusNode:align(display.LEFT_CENTER, self.__value:getContentSize().width+10, 14)
            self.__sprite:addChild(plusNode)

            local blinkAction = cc.RepeatForever:create(cc.Sequence:create({
                cc.FadeTo:create(0.6, 80), cc.FadeTo:create(0.6, 255)
            }))
            plusNode:runAction(blinkAction)
            self.__plus = plusNode
        end
    end

    if type(plus) == "string" then node:setPlus(plus) end

    return node
end


function Equipment.formatEnhanceValues(object, enhance)
    local attrlist = {Fightattr.eAP, Fightattr.eHP, Fightattr.eDEF}
    local textlist = {}

    for _, v in ipairs(attrlist) do
        local key = FightattrKey[v]
        local name, curr, next, up = nil, object[key], 0, object[key.."UP"]
        curr = curr + up * object.Lv
        next = curr + up * (object.Lv + enhance)
        if curr > 0 then
            name, curr = Equipment.formatFightAttr(v, next - curr)
            table.insert(textlist, string.format("%s +%s", name, curr))
        end
    end

    return textlist
end


function Equipment.formatEnhanceAttrs(object)
    local attrlist = {Fightattr.eAP, Fightattr.eHP, Fightattr.eDEF}

    local bundle = {}

    --table.insert(bundle, {TR("等级"), string.format("%s/%s", object.Lv, object.maxLV), string.format("%s/%s", object.Lv+1, object.maxLV)})

    for _, v in ipairs(attrlist) do
        local key = FightattrKey[v]
        local name, curr, next, up = nil, object[key], 0, object[key.."UP"]
        curr = curr + up * object.Lv
        next = curr + up
        if curr > 0 then
            name, curr = Equipment.formatFightAttr(v, curr)
            name, next = Equipment.formatFightAttr(v, next)
            table.insert(bundle, {name, curr, next})
        end
    end

    return bundle
end


function Equipment.getEnhanceCost(object, enhance)
    local totalMaxLV = math.max(200, (object and object.maxLV) or 200)
    local level = (object and object.Lv) or 0
    if level < totalMaxLV then
        require("Config.QualityModel")
        require("Config.EquipLvUpuseRelation")

        local quality = object.quality
        local colorLV = (QualityModel.items[quality] and QualityModel.items[quality].colorLV) or object.colorLV or 7
        local dataset = EquipLvUpuseRelation.items[colorLV] or EquipLvUpuseRelation.items[7]
        if not dataset then return 0 end
        local cost = 0

        if not enhance then enhance = 1 end
        local steps = math.min(math.max(1, enhance), totalMaxLV - level)
        local fallbackRow = dataset[200] or dataset[199] or dataset[120]

        for i = 0, steps - 1 do
            local row = dataset[level + i] or fallbackRow
            if not row then break end
            cost = cost + (row.lvUpUseNum or 0)
        end

        return cost
    else
        return 0
    end
end


function Equipment.formatExtraAttrs(object, step)
    local attrlist = {Fightattr.eAP, Fightattr.eHP, Fightattr.eDEF, Fightattr.eAPR, Fightattr.eHPR, Fightattr.eDEFR}

    local preview, bundle, nextlist = nil, {}, nil
    local dataset, previnfo, stepinfo, nextinfo

    if step then
        preview = false
    else
        preview = true
        step = object.Step
    end

    dataset = object:getStepRelation()
    if not dataset then return bundle, nextlist end
    stepinfo = dataset[step]
    if not stepinfo then return bundle, nextlist end
    if preview then
        nextlist = {}
        nextinfo = dataset[step+1]
    elseif step > 0 then
        previnfo = dataset[step-1]
    end

    if preview and nextinfo then
        local curr = ConfigFunc:getEquipItemLv(object.EquipModelId, step)
        local next = ConfigFunc:getEquipItemLv(object.EquipModelId, step + 1) - curr

        table.insert(nextlist, string.format("%s +%s", TR("品级"), next))
        table.insert(bundle, {TR("品级"), curr, next})
    elseif previnfo then

    end

    for _, v in ipairs(attrlist) do
        local key = FightattrKey[v]
        local name, prev, curr, next = nil, nil, stepinfo[key] or 0, nil

        if preview and nextinfo then
            next = nextinfo[key]
        elseif previnfo then
            prev = previnfo[key]
        end

        if (curr and curr > 0) or (next and next > 0) then
            if next and (next-curr) > 0 then
                name, next = Equipment.formatFightAttr(v, next-curr, true)
                table.insert(nextlist, string.format("%s %s", name, next))
            else
                next = nil
            end
            if not prev then prev = 0 end
            name, curr = Equipment.formatFightAttr(v, curr-prev, not preview)
            table.insert(bundle, {name, curr, next})
        end
    end

    return bundle, nextlist
end


function Equipment.getExtraCost(object)
    local dataset = object:getStepRelation()
    local stepinfo = dataset and dataset[object.Step]
    return (stepinfo and stepinfo.stepUpUseNum) or 0
end


function Equipment.formatEquipAttrs(object)
    local typelist = {}
    local attrlist = {}

    local extralist = {
        Fightattr.eAP, Fightattr.eHP, Fightattr.eDEF,
        Fightattr.eAPR, Fightattr.eHPR, Fightattr.eDEFR,
        Fightattr.eHIT,
        Fightattr.eDOD,
        Fightattr.eCRI,
        Fightattr.eTEN,
        Fightattr.eBLO,
        Fightattr.eBOG,
        Fightattr.eCRID,
        Fightattr.eTEND,
    }



    local dataset = object:getStepRelation()
    local stepinfo = dataset and dataset[object.Step] or NULL

    for _, v in ipairs(extralist) do
        local key = FightattrKey[v]
        local name, value, flag = nil, 0, false
        local enhance = object[key]
        local extra = stepinfo[key]
        local up = object[key.."UP"]

        if up then
            enhance = enhance + object[key.."UP"] * object.Lv
        elseif not enhance then
            enhance = 0
        end

        if (extra and extra > 0) then
            flag = true
        else
            extra = 0
        end

        value = enhance+extra
        if value > 0 then
            name, value = Equipment.formatFightAttr(v, value)
            table.insert(attrlist, {name, value})
            table.insert(typelist, flag)
        end
    end

    return attrlist, typelist
end

function Equipment.getLeadRelation(object)
    pcall(require, "Config.EquipColorLeadRelation")
    if not EquipColorLeadRelation or not EquipColorLeadRelation.items or not object then
        return nil
    end
    local dataset = {}

    for i, v in ipairs(EquipColorLeadRelation.items) do
        dataset[v.equipModelId] = v
    end

    return dataset[object.EquipModelId]
end


--[[
-- @function 宝物-解锁属性
--]]
function Equipment.newUnlockNode(treasureObj, flag)
    local nodelist = {}
    local attrlist = {
        Fightattr.eAPR, Fightattr.eHPR, Fightattr.eDAMADDR, Fightattr.eDAMCUTR,
        Fightattr.eHIT, Fightattr.eDOD, Fightattr.eCRI, Fightattr.eTEN,
        Fightattr.eBLO, Fightattr.eBOG, Fightattr.eCRID, Fightattr.eTEND,
    }

    -- 获取宝物解锁信息
    local activelist = treasureObj:getLvActiveRelation()
    if not activelist then return nodelist end

    for level, item in pairs(activelist) do
        local key, name, value, text, label

        for _, v in ipairs(attrlist) do
            key = FightattrKey[v]
            value = item[key]
            if value and value ~= 0 then
                name, value = Equipment.formatFightAttr(v, value)
                if treasureObj.Lv >= item.needLV then
                    if flag then
                        label = Ctrl.newLiteral({
                            text = string.format(TR("%s：%s    (%d级已解锁)"), name, value, item.needLV),
                            color= ColorList.ccBlack,
                            size= 22,
                        })
                    else
                        local label1 = Equipment.newAttr(name, value)

                        local label2 = ui.newLabel({
                            text = string.format(TR("(%d级已解锁)"), item.needLV),
                            size = 20,
                            color= cc.c3b(0x28, 0x85, 0x28),
                            needOutLine= true,
                            --font= _FONT_PANGWA,
                        })
                        label2:align(display.LEFT_BOTTOM, 140, 5)
                        label1:addChild(label2)

                        label = label1
                    end
                else
                    if flag then
                        label = Ctrl.newLiteral({
                            text = string.format(TR("%s：%s    (%d级解锁)"), name, value, item.needLV),
                            color= ColorList.ccBlack,
                            size= 22,
                        })
                    else
                        local label1 = Equipment.newAttr(name, value, nil, true)

                        local label2 = ui.newLabel({
                            text = string.format(TR("(%d级解锁)"), item.needLV),
                            size = 20,
                            color= cc.c3b(0x90, 0x90, 0x90),
                            needOutLine= true,
                            --font= _FONT_PANGWA,
                        })
                        label2:align(display.LEFT_BOTTOM, 140, 5)
                        label1:addChild(label2)

                        label = label1
                    end
                end

                label.level = level
                table.insert(nodelist, label)
            end
        end
    end

    table.sort(nodelist, function(a, b)
        return a.level < b.level
    end)

    return nodelist
end


--[[
-- @function 宝物-精炼图标
-- @param params = {
-- step, max
-- }
-- @return node
--]]
function Equipment.newRefineNode(params)
    local step    = params.step or 0
    local max     = params.max or 10

    local container = cc.Node:create()
    local stepScale = 0.9 -- 显示宝物进阶的图缩放比例
    local stepSize  = Ctrl.getImageSize("dz_8.png")
    stepSize.width  = stepSize.width * stepScale
    stepSize.height = stepSize.height * stepScale

    -- 宝石行数
    local rowCnt  = math.ceil(max / 10)
    -- 计算总高度
    local cWidth  = (stepSize.width + 3) * 10
    local cHeight = math.min(rowCnt, 2) * (stepSize.height + 3)
    -- 设置大小
    container:setContentSize(cc.size(cWidth, cHeight))
    container:setAnchorPoint(0.5, 0.5)

    local xPos, xOffset = stepSize.width / 2, stepSize.width + 3
    local yPos, yOffset = cHeight - stepSize.height / 2, stepSize.height + 3

    local bgBatchNode = cc.SpriteBatchNode:create("dz_8.png", max)
    container:addChild(bgBatchNode)
    local stepBatchNode_1 = cc.SpriteBatchNode:create("db_50020.png", math.min(step, 20))
    container:addChild(stepBatchNode_1)
    local stepBatchNode_2 = cc.SpriteBatchNode:create("db_50116.png", math.max(step - 20, 0))
    container:addChild(stepBatchNode_2)

    local tempStep = 1
    for row = 1, rowCnt do
        if row <= 2 then
            for col = 1, math.min(max - (row - 1) * 10, 10) do
                local tempX = xPos + (col - 1) * xOffset
                local tempY = yPos - (row - 1) * yOffset

                -- step背景
                local stepBgSprite = cc.Sprite:createWithTexture(bgBatchNode:getTexture())
                stepBgSprite:setPosition(cc.p(tempX, tempY))
                bgBatchNode:addChild(stepBgSprite)
                stepBgSprite:setScale(stepScale)

                -- step
                if (step >= tempStep) then
                    local stepSprite = cc.Sprite:createWithTexture(stepBatchNode_1:getTexture())
                    stepSprite:setPosition(cc.p(tempX, tempY))
                    stepBatchNode_1:addChild(stepSprite)
                    stepSprite:setScale(stepScale)
                end
                tempStep = tempStep + 1
            end
        else
            -- 20级以后重叠在上面显示
            for col = 1, math.min(max - (row - 1) * 10, 10) do
                local tempX = xPos + (col - 1) * xOffset
                local tempY = yPos - (row - 3) * yOffset

                -- step
                if (step >= tempStep) and stepBatchNode_2 then
                    local stepSprite = cc.Sprite:createWithTexture(stepBatchNode_2:getTexture())
                    stepSprite:setPosition(cc.p(tempX, tempY))
                    stepBatchNode_2:addChild(stepSprite)
                    stepSprite:setScale(stepScale)
                end
                tempStep = tempStep + 1
            end
        end
    end

    return container
end


function Equipment.newMarkLabel(text)
    local label = ui.newLabel({
        text = text,
        size = 19,
        color = ColorList.ccRed,
        font =  _FONT_TITLE,
        needOutLine = true,
    })
    label:setRotation(30)

    local array = {
        cc.Spawn:create({
            cc.ScaleTo:create(1, 1.2),
            cc.FadeTo:create(1, 255)
        }),
        cc.Spawn:create({
            cc.ScaleTo:create(1, 1),
            cc.FadeTo:create(1, 100)
        }),
    }
    label:runAction(cc.RepeatForever:create(cc.Sequence:create(array)))

    return label
end


function Equipment.jumpToDisassemble()
    local scene = require("Disassemble.DisassembleNewScene").new({
        selectType = 3,
        funcTionType = 2,
        onCloseCallback = function()
            local scene = require("Equipment.EquipmentScene").new({
                restore= true,
            })
            game.replaceScene(scene, "CCtransitionCrossFade", 0.3)
        end,
    })
    game.replaceScene(scene, "CCtransitionCrossFade", 0.3)

    --[[
    local scene = require("Disassemble.DisassembleNewScene").new({
        selectType = 3,
        funcTionType = 2,
        onCloseCallback = function()
            cc.Director:getInstance():popScene()
            return callback and callback()
        end,
    })
    cc.Director:getInstance():pushScene(scene)
    --]]
end


function Equipment.newPickCard(params)
    local object = params.object
    local materials = object:getMaterialList()

    local item = require("Common.CardNode").new({
        isBigCard = false,
        isTouchEnabled = #materials > 0,
        onClickCallback = function()
            local choiceLayer = require("Equipment.ChoiceEquipmentLayer").new(params)
            display.getRunningScene():addChild(choiceLayer)
        end,
    })

    item:setEmpty()


    if #materials > 0 then
        local actionTo1 = cc.Spawn:create({cc.ScaleTo:create(1, 1.2), cc.FadeTo:create(1, 200)})
        local actionTo2 = cc.Spawn:create({cc.ScaleTo:create(1, 1), cc.FadeTo:create(1, 100)})

        local plusSprite = ui.newSprite("c_58.png")
        plusSprite:setPosition(45, 45)
        plusSprite:setOpacity(100)
        plusSprite:runAction(cc.RepeatForever:create(cc.Sequence:create({
            actionTo1, actionTo2
        })))
        item:addChild(plusSprite)
        item.plusSprite = plusSprite
    else
        local text = ui.newLabel({
            text= TR("材料\n不足"),
            size= 20,
            color= cc.c3b(200, 200, 200)
        })
        text:setPosition(45, 45)
        text:setOpacity(200)
        item:addChild(text)
        item.plusSprite = text
    end

    function item:setModel(model)
        if self.markLabel and not tolua.isnull(self.markLabel) then
            self.markLabel:stopAllActions()
            self.markLabel:removeFromParent()
            self.markLabel = nil
        end
        if model then
            local showAttrs = {CardShowAttr.eBorder, CardShowAttr.eLevel, CardShowAttr.eStep}
            if model.TreasureModelId then
                self:setTreasure(model, showAttrs)
            elseif model.EquipModelId then
                self:setEquipment(model, showAttrs)
                if (model.Step or 0) > 0 then
                    local markLabel = Equipment.newMarkLabel(TR("需重生"))
                    markLabel:setPosition(70, 70)
                    self:addChild(markLabel)
                    self.markLabel = markLabel
                end
            end
            self.plusSprite:setVisible(false)
            self.model = model
        else
            self:setEmpty()
            self.plusSprite:setVisible(true)
            self.model = nil
        end
    end

    function item:align(anchor, x, y)
        self:setAnchorPoint(display.ANCHOR_POINTS[anchor])
        if x and y then self:setPosition(x, y) end
        return self
    end

    return item
end


--[[
-- 显示宝物时，添加夺宝按钮
--]]
function Equipment.showItemInfo(model)
    if ResourceSubIsTreasure(model.resourcetypeSub) then
        local layer = require("Equipment.EquipmentInfoLayer").new({
            type= model.resourcetypeSub,
            modelId = model.modelId,
            entityId= model.Id,
            callback= function()
                local function closeCallback()
                    local scene = require("Equipment.EquipmentScene").new({
                        --currLayerFlag = EquipPageFlag.eExtraPage,
                        restore= true,
                    })
                    game.replaceScene(scene, "CCtransitionCrossFade", 0.3)
                end

                local scene = require("Grab.GrabTreasureScene").new({
                    selectType = model.resourcetypeSub == ResourcetypeSub.eHorse and 1 or 2,
                    treasureId = model.modelId,
                    onCloseCallback = closeCallback,
                })

                game.replaceScene(scene, "CCtransitionCrossFade", 0.3)
            end,
        })

        cc.Director:getInstance():getRunningScene():addChild(layer)
    else
        Ctrl.showItemInfo(model)
    end
end


--[[
-- 飘窗显示增强属性
--]]
function Equipment.showEnhanceView(object, n, callback)
    local container = Ctrl.newNode()
    container:setScale(Adapter.MinScale)

    local nodes = {}
    local textlist = {}

    if type(n) == "table" then
        textlist = n
    elseif object.EquipModelId then
        local attrlist = {Fightattr.eAP, Fightattr.eHP, Fightattr.eDEF}

        for _, v in ipairs(attrlist) do
            local key = FightattrKey[v]
            local name, value, up = nil, 0, object[key.."UP"]
            if up > 0 then
                name, value = Equipment.formatFightAttr(v, up * n)
                table.insert(textlist, string.format("%s +%s", name, value))
            end
        end

        local textSprite
        if n > 9 then
            textSprite = ui.newLabel({
                text = string.format("C.Hóa +%d cấp", n),
                size = 34,
                color = cc.c3b(255, 224, 64),
                font = _FONT_PANGWA,
                needOutLine = true,
            })
        else
            local countLabel = cc.LabelAtlas:_create(tostring(n), "dz_20.png", 42, 44, 49)

            if n > 1 then
                textSprite = ui.newSprite("dz_18.png")
                countLabel:setPosition(280, 2)
            else
                textSprite = ui.newSprite("dz_19.png")
                countLabel:setPosition(275, 2)
            end
            textSprite:addChild(countLabel)
        end

        textSprite:setVisible(false)
        container:addChild(textSprite)
        table.insert(nodes, textSprite)

    elseif object.TreasureModelId then
        local currinfo = ConfigFunc:getTreasureLvItem(object.TreasureModelId, object.Lv)
        local nextinfo = ConfigFunc:getTreasureLvItem(object.TreasureModelId, object.Lv+n) or NULL


        local attrlist = {
            Fightattr.eHP, Fightattr.eAP, Fightattr.eDEF,
            Fightattr.eHIT, Fightattr.eDOD, Fightattr.eCRI,
            Fightattr.eTEN, Fightattr.eBLO, Fightattr.eBOG,
            Fightattr.eCRID, Fightattr.eTEND,
            Fightattr.eAPR, Fightattr.eHPR, Fightattr.eDAMADDR, Fightattr.eDAMCUTR,
        }

        -- 等级属性
        for _, v in ipairs(attrlist) do
            local key = FightattrKey[v]
            local name, value = nil, nextinfo[key]
            if value and value > 0 then
                value = value - currinfo[key]
                name, value = Equipment.formatFightAttr(v, value, true)
                table.insert(textlist, string.format("%s %s", name, value))
            end
        end

        -- 解锁属性
        local activelist = object:getLvActiveRelation() or NULL
        local activeinfo = nil
        for i=object.Lv+1, object.Lv+n do
            activeinfo = activelist[i]
            if activeinfo then
                break
            end
        end
        if activeinfo then
            for _, v in ipairs(attrlist) do
                local key = FightattrKey[v]
                local name, value = nil, activeinfo[key]
                if value and value > 0 then
                    name, value = Equipment.formatFightAttr(v, value)
                    local label = Ctrl.newLiteral({
                        text= string.format(TR("%s %s {06FF00}解锁"), name, value),
                        font= _FONT_PANGWA,
                        color= ColorList.ccGold,
                        needOutLine= true,
                        --needShadow= true,
                        size= 36,
                    })
                    label:setVisible(false)
                    container:addChild(label)
                    table.insert(nodes, label)
                end
            end
        end
    end


    for i, v in ipairs(textlist) do
        local label = ui.newLabel({
            text= v,
            font= _FONT_PANGWA,
            color= ColorList.ccGreen,
            needOutLine= true,
            --needShadow= true,
            size= 36,
        })
        label:setVisible(false)
        container:addChild(label)
        table.insert(nodes, label)
    end


    Ctrl.foreach(nodes, function(i, v, nextcall)
        local array = {}

        -- delay
        if i == 1 then
            table.insert(array, cc.DelayTime:create(0.3))
        end

        -- action
        table.insert(array, cc.Show:create())
        table.insert(array, cc.ScaleTo:create(0.1, 1.5))
        table.insert(array, cc.ScaleTo:create(0.1, 1.0))
        table.insert(array, cc.Spawn:create({
            cc.MoveBy:create(0.8, cc.p(0, 60)),
            cc.FadeTo:create(0.8, 0),
            cc.Sequence:create({cc.DelayTime:create(0.3), cc.CallFunc:create(nextcall)}),
        }))
        table.insert(array, cc.Hide:create())

        v:runAction(cc.Sequence:create(array))
    end,
    function()
        container:removeFromParent()
        if callback then callback() end
    end)

    container:setPosition(display.cx, display.cy)
    display.getRunningScene():addChild(container)
end


return Equipment

