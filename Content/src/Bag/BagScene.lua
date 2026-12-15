--[[
    文件名：BagScene
    描述： 背包界面
    创建人：杨科
    创建时间：2014.09.02
-- ]]

local Ctrl = require("Common.Ctrl")
local BattleDataCache = require("Adventure.BattleDataCache")
local EquipmentCommon = require("Equipment.EquipmentCommon")

require("Config.BagModel")
require("Config.HeroModel")
require("Config.GoodsModel")
require("Config.GemModel")
require("Config.TreasureModel")
require("Data.EnumType")

local NetworkResData = NetworkResData
local localTableSort = table.sort
local CardShowAttr = CardShowAttr
local ipairs = ipairs

local BagScene = class("BagScene", function()
    return ui.newScene("BagScene")
end)

-- TabCtrl标签tag
BagSceneTab = {
    eProps          = 1, -- 道具
    eEquipment      = 2, -- 装备
    eHero           = 3, -- 人物
    eHeroDebris     = 4, -- 人物碎片
    eGem            = 5, -- 妖灵
    eWarfareSpirit  = 6, -- 战灵
    eWarfareArms    = 7, -- 战纹
    eZhenJue        = 8, -- 阵决
    eZhenJueDebris  = 9, -- 阵决碎片
}
local BagSceneTab = BagSceneTab

local BagTabInfo = {
    [BagSceneTab.eProps]     = require("Bag.BagExProps"),
    [BagSceneTab.eEquipment] = require("Bag.BagExEquipTreasure"),
    [BagSceneTab.eHero]      = require("Bag.BagExHero"),
    [BagSceneTab.eHeroDebris]= require("Bag.BagExHeroDebris"),
    --[BagSceneTab.eWarfareSpirit] = require("Bag.BagExWarfareSpirit"),
    --[BagSceneTab.eWarfareArms] = require("Bag.BagExWarfareArms"),
}

-- 右边操作按钮标识
local OptionBtnTag = {
    eSell          = 1,     -- 出售
    eLvUp          = 2,     -- 强化
    eExtra         = 3,     -- 进阶
    eUse           = 4,     -- 使用
    eFuse          = 5,     -- 合成
    eDetails       = 6,     -- 查看详情
    eStepUp        = 7,     -- 精炼   (宝物时有)
    eLeadUp        = 8,     -- 主角装备升品
    eNewWraithLvUp = 9,     -- 妖灵升级
    eHeroLvUp      = 10,    -- 人物升级
    eHeroBreakup   = 11,    -- 人物突破
    eDisassemble   = 12,    -- 炼化
    eQuickFuse     = 13,    -- 一键合成
}

local cntOfRow  = 4     -- 行
local cntOfCol  = 4     -- 列

-- 属性显示的红色
local colorRedWine = "{8A0604}"

--[[
-- [params]:
--  {
--      [selectedTab]           默认选中页
--      [closeCallBack]         关闭按钮回调
--  }
--]]
function BagScene:ctor(params)
    params = params or {}
    params.selectedTab = params.selectedTab or BagSceneTab.eProps
    params.closeCallBack = params.closeCallBack or function()
        game.replaceRootScene(require("Home.HomeScene").new(), "CCtransitionCrossFade", 0.3)
    end
    self.mParams = params

    self.mTabCtrlNewSprite = {}

    self.mGoodsData = {}

    -- 判断宝石功能是否开启
    if NetworkResData:modulePlayerIsOpen(ModuleSub.eGem) then
        BagTabInfo[BagSceneTab.eGem] = BagTabInfo[BagSceneTab.eGem] or require("Bag.BagExGem")
    end

    -- 判断阵决是否开启
    if NetworkResData:modulePlayerIsOpen(ModuleSub.eZhenjue) then
        BagTabInfo[BagSceneTab.eZhenJue] = BagTabInfo[BagSceneTab.eZhenJue] or require("Bag.BagExZhenJue")
    end

    -- 判断阵决碎片是否开启
    if NetworkResData:modulePlayerIsOpen(ModuleSub.eBagZhenjueDebris) then
        BagTabInfo[BagSceneTab.eZhenJueDebris] = BagTabInfo[BagSceneTab.eZhenJueDebris] or require("Bag.BagExZhenJueDebris")
    end

    self.mBagData = NetworkResData:getAllBagInfo()
    localTableSort(self.mBagData, function(a, b)
        return a["BagModelId"] < b["BagModelId"]
    end)

    -- UI
    self:createUI(params)
end

function BagScene:onEnterTransitionFinish()
    if not self.mOnEnterTransitionFinished then
        self.mOnEnterTransitionFinished = true

        self:loadData(BagSceneTab.eHeroDebris)

        self:refreshView()

        self:runAction(cc.Sequence:create(
            cc.DelayTime:create(0.05),
            cc.CallFunc:create(function()
                -- 选中第一页第一个
                self:setSelectedCursel(self.mCurrTab, 1, 1)
            end)
        ))
    end
end

function BagScene:loadData(tag)
    self.mGoodsData = self.mGoodsData or {}

    local config = {
        [BagSceneTab.eProps]            = self.loadPropsData,
        [BagSceneTab.eEquipment]        = self.loadEquipmentData,
        [BagSceneTab.eHero]             = self.loadHeroData,
        [BagSceneTab.eHeroDebris]       = self.loadHeroDebrisData,
        [BagSceneTab.eGem]              = self.loadGemData,
        [BagSceneTab.eWarfareSpirit]    = self.loadeWarfareSpiritData,
        [BagSceneTab.eWarfareArms]      = self.loadWarfareArms,
        [BagSceneTab.eZhenJue]          = self.loadZhenJueData,
        [BagSceneTab.eZhenJueDebris]    = self.loadZhenJueDebris,
    }

    if tag then
        self.mGoodsData[tag] = (config[tag] and config[tag](self))
    else
        for k in pairs(self.mGoodsData) do
            self.mGoodsData[k] = (config[k] and config[k](self))
        end
    end
end

-- 加载妖灵数据
function BagScene:loadGemData()
    -- 未上阵宝石（noClone避免重复深拷贝，下面逐堆生成独立copy表）
    local rawGems = NetworkResData:getGemList({unbattle = true, noClone = true}) or {}
    local totalCount = 0
    local gemData = {}
    local gemStacks = {}
    for _, v in ipairs(rawGems) do
        local qty = math.max(1, tonumber(v.Num) or 1)
        totalCount = totalCount + qty
        local key = string.format("%d_%d", tonumber(v.ModelId) or 0, tonumber(v.Lv) or 0)
        local existing = gemStacks[key]
        if existing then
            existing.Num = (existing.Num or 1) + qty
            existing._stackCount = (existing._stackCount or 1) + qty
            if v.Id then
                existing._stackIds[#existing._stackIds + 1] = v.Id
            end
        else
            local copy = {}
            for k, val in pairs(v) do
                copy[k] = val
            end
            copy.Num = qty
            copy._stackCount = qty
            copy._stackIds = v.Id and { v.Id } or {}
            gemStacks[key] = copy
            gemData[#gemData + 1] = copy
        end
    end
    self.mGemTotalCount = totalCount

    -- 排序宝石
    require("Config.GemModel")
    localTableSort(gemData, function(a, b)
        local model1 = GemModel.items[a.ModelId]
        local model2 = GemModel.items[b.ModelId]

        if not model1 or not model2 then
            return model1 ~= nil
        end

        local t1 = model1.gemType or model1.wraithType or 0
        local t2 = model2.gemType or model2.wraithType or 0
        if t1 ~= t2 then
            return t1 < t2
        end

        if (model1.quality or 0) ~= (model2.quality or 0) then
            return (model1.quality or 0) > (model2.quality or 0)
        end

        return (a.Lv or model1.LV or 0) > (b.Lv or model2.LV or 0)
    end)

    return gemData
end

-- 加载装备页数据
function BagScene:loadEquipmentData()
    local rawEquips = NetworkResData:getUnequipList(true)
    local rawTreasures = NetworkResData:getUnequipTreasureList(true)
    local totalEqTrCount = 0

    local newEquipCache = {}
    for _, v in ipairs(rawEquips) do
        newEquipCache[v.Id] = NetworkResData:equipInNewEquipIdList(v.Id)
    end
    for _, v in ipairs(rawTreasures) do
        newEquipCache[v.Id] = NetworkResData:treasureInNewEquipIdList(v.Id)
    end

    -- Gộp các trang bị giống hệt nhau (cùng ModelId, Lv, Step, Gold, chỉ số phụ) thành 1 ô + hiện số lượng
    local equipmentData = {}
    local equipStacks = {}
    for _, v in ipairs(rawEquips) do
        local qty = math.max(1, tonumber(v.Num) or 1)
        totalEqTrCount = totalEqTrCount + qty
        local key = string.format("%d_%d_%d_%d_%d_%d_%d",
            tonumber(v.EquipModelId) or 0,
            tonumber(v.Lv) or 0,
            tonumber(v.Step) or 0,
            tonumber(v.Gold) or 0,
            tonumber(v.APExtra) or 0,
            tonumber(v.HPExtra) or 0,
            tonumber(v.DEFExtra) or 0)
        local isNew = newEquipCache[v.Id] or false
        local existing = equipStacks[key]
        if existing then
            existing.Num = (existing.Num or 1) + qty
            existing._stackCount = (existing._stackCount or 1) + qty
            existing._stackIds[#existing._stackIds + 1] = v.Id
            if isNew then
                existing._hasNew = true
                newEquipCache[existing.Id] = true
            end
        else
            local copy = {}
            for k, val in pairs(v) do
                copy[k] = val
            end
            copy.Num = qty
            copy._stackCount = qty
            copy._stackIds = { v.Id }
            copy._hasNew = isNew
            equipStacks[key] = copy
            equipmentData[#equipmentData + 1] = copy
        end
    end

    require("Config.TreasureModel")
    local treasureStacks = {}
    for _, v in ipairs(rawTreasures) do
        local tModel = TreasureModel and TreasureModel.items and TreasureModel.items[v.TreasureModelId]
        local isExpTreasure = tModel and (tonumber(tModel.maxLV) or 0) <= 0
        local isNew = newEquipCache[v.Id] or false
        if not isExpTreasure then
            local qty = math.max(1, tonumber(v.Num) or 1)
            totalEqTrCount = totalEqTrCount + qty
            local key = string.format("%d_%d_%d_%d",
                tonumber(v.TreasureModelId) or 0,
                tonumber(v.Lv) or 0,
                tonumber(v.Step) or 0,
                tonumber(v.EXP) or 0)
            local existing = treasureStacks[key]
            if existing then
                existing.Num = (existing.Num or 1) + qty
                existing._stackCount = (existing._stackCount or 1) + qty
                existing._stackIds[#existing._stackIds + 1] = v.Id
                if isNew then
                    existing._hasNew = true
                    newEquipCache[existing.Id] = true
                end
            else
                local copy = {}
                for k, val in pairs(v) do
                    copy[k] = val
                end
                copy.Num = qty
                copy._stackCount = qty
                copy._stackIds = { v.Id }
                copy._hasNew = isNew
                treasureStacks[key] = copy
                equipmentData[#equipmentData + 1] = copy
            end
        else
            totalEqTrCount = totalEqTrCount + 1
            v._hasNew = isNew
            equipmentData[#equipmentData + 1] = v
        end
    end
    self.mEquipTotalCount = totalEqTrCount

    -- 排序装备页
    require("Config.EquipModel")
    local function sortEquip(a, b)
        local isNew1 = newEquipCache[a.Id] or false
        local isNew2 = newEquipCache[b.Id] or false

        if isNew1 ~= isNew2 then
            return isNew1
        end

        local equip1 = EquipModel.items[a.EquipModelId]
        local equip2 = EquipModel.items[b.EquipModelId]

        if not equip1 or not equip2 then
            return false
        end

        if (equip1.quality == equip2.quality) then
            if a.Lv == b.Lv then
                if a.EquipModelId ~= b.EquipModelId then
                    return a.EquipModelId < b.EquipModelId
                else
                    return (a.Step ~= nil and b.Step ~= nil) and (a.Step > b.Step)
                end
            end
            return a.Lv > b.Lv
        else
            return equip1.quality > equip2.quality
        end
    end
    -- 排序宝物
    require("Common.ConfigFunc")
    local function sortTreasure(a, b)
        local isNew1 = newEquipCache[a.Id] or false
        local isNew2 = newEquipCache[b.Id] or false

        if isNew1 ~= isNew2 then
            return isNew1
        end

        local quality1 = ConfigFunc:getTreasureQuality(a.TreasureModelId)
        local quality2 = ConfigFunc:getTreasureQuality(b.TreasureModelId)

        if quality1 == quality2 then
            if a.Lv == b.Lv then
                return a.TreasureModelId < b.TreasureModelId
            end
            return a.Lv > b.Lv
        else
            return quality1 > quality2
        end
    end
    -- 已上阵 > 资质 > 等级
    localTableSort(equipmentData, function(a, b)
        if a.EquipModelId and b.EquipModelId then
            return sortEquip(a, b)          -- 都是装备则对比排序
        elseif a.TreasureModelId and b.TreasureModelId then
            return sortTreasure(a, b)       -- 都是宝物则对比排序
        else
            return a.EquipModelId ~= nil    -- 装备排在宝物前面
        end
    end)

    return equipmentData
end

-- 加载道具数据
function BagScene:loadPropsData()
    local goodsData = {}
    local goodsList = NetworkResData:getGoodsList(false)
    --道具表里面派出战纹
    for _, v in pairs((goodsList and goodsList["Props"]) or {}) do
        local gmid = tonumber(v.GoodsModelId) or 0
        if gmid > 0 and math.floor(gmid / 10000) ~= ResourcetypeSub.eWarfareArms then
            local hasModel = (GoodsModel and GoodsModel.items and GoodsModel.items[gmid])
                or (GoodsDjqModel and GoodsDjqModel.items and GoodsDjqModel.items[gmid])
            if hasModel then
                table.insert(goodsData, v)
            end
        end
    end

    -- 神将时装列表
    local tempList = NetworkResData:getDemonFashionDebrisList() or {}
    for _, v in ipairs(tempList) do
        table.insert(goodsData, v)
    end

    -- 排序道具
    -- typeID > modelID
    -- 箱包类
    local boxType = {
        [ResourcetypeSub.eBoxFixed] = 1601,     -- "固定箱包类"
        [ResourcetypeSub.eBoxOdds]  = 1602,     -- "概率箱包类"
        [ResourcetypeSub.eBoxChoice]= 1606,     -- "可选择礼包"
    }
    -- 特殊处理的道具,放在箱包类后面其他物品之前
    local specialGoods = {
        [16030006] = 1,     -- 体力丸
        [16030007] = 2,     -- 小体力丸
        [16030008] = 3,     -- 耐力丸
        [16030009] = 4,     -- 小耐力丸
    }
    -- 特殊类型,反正特殊道具之后其他物品之前
    local specialType = {
        [ResourcetypeSub.ePropsDebris] = 1607,  -- "道具碎片"
    }

    -- 排序同等优先级的道具
    local function sortSameLevel(a, b)
        if a.typeID == b.typeID then
            return a.ID > b.ID
        else
            return a.typeID > b.typeID
        end
    end

    local newGoodsCache = {}
    for _, v in ipairs(goodsData) do
        newGoodsCache[v.Id] = NetworkResData:goodsInNewGoodsIdList(v.Id)
    end

    localTableSort(goodsData, function(a, b)
        local isNew1 = newGoodsCache[a.Id] or false
        local isNew2 = newGoodsCache[b.Id] or false

        if isNew1 ~= isNew2 then
            return isNew1
        end

        local good1 = GoodsModel.items[a.GoodsModelId]
        local good2 = GoodsModel.items[b.GoodsModelId]

        if ResourceSubIsCharge(math.floor(a.GoodsModelId / 10000)) then
            good1 = GoodsDjqModel.items[a.GoodsModelId]
        end

        if ResourceSubIsCharge(math.floor(b.GoodsModelId / 10000)) then
            good2 = GoodsDjqModel.items[b.GoodsModelId]
        end

        if not good1 or not good2 then
            return false
        end

        if good1.orderNum ~= good2.orderNum then
            return good1.orderNum < good2.orderNum
        end

        local special1 = specialGoods[a.GoodsModelId]
        local special2 = specialGoods[b.GoodsModelId]

        if boxType[good1.typeID] ~= boxType[good2.typeID] then
            if boxType[good1.typeID] and boxType[good2.typeID] then
                -- 都为特殊类型
                return sortSameLevel(good1, good2)
            else
                -- 其中一个为特殊类型
                return boxType[good1.typeID] ~= nil
            end
        elseif special1 ~= special2 then  -- 存在特殊处理的道具
            if special1 and special2 then
                -- 都为特殊
                return sortSameLevel(good1, good2)
            else
                -- 其中一个为特殊
                return special1 ~= nil
            end
        elseif specialType[good1.typeID] ~= specialType[good2.typeID] then
            if specialType[good1.typeID] and specialType[good2.typeID] then
                -- 都为特殊
                return sortSameLevel(good1, good2)
            else
                -- 其中一个为特殊
                return specialType[good1.typeID] ~= nil
            end
        else
            return sortSameLevel(good1, good2)
        end
    end)

    return goodsData
end

-- 加载人物数据
function BagScene:loadHeroData()
    local heroData = NetworkResData:getHeroList(false)
    local rawUnbattle = {}
    for _, v in ipairs(heroData) do
        local inFormation, inPartner = NetworkResData:heroInFormation(v.Id)
        -- 未上阵或者小伙伴需要显示
        if (not inFormation) or (inFormation and inPartner) then
            table.insert(rawUnbattle, v)
        end
    end

    local newHeroSet = {}
    for _, id in pairs(NetworkResData:getNewHeroIdList() or {}) do
        newHeroSet[id] = true
    end

    local unbattleHeroList, totalCount = groupCleanHeroes(rawUnbattle, { newHeroSet = newHeroSet })
    self.mHeroTotalCount = totalCount

    local heroModelItems = HeroModel.items
    local heroPartnerCache = {}
    for _, h in ipairs(unbattleHeroList) do
        local _, inPartner = NetworkResData:heroInFormation(h.Id)
        heroPartnerCache[h.Id] = inPartner or false
    end
    -- 按资质和等级排序
    table.sort(unbattleHeroList, function(h1, h2)
        -- 是否新获得
        local isNew1 = h1._hasNew or false
        local isNew2 = h2._hasNew or false

        if isNew1 ~= isNew2 then
            return isNew1
        end

        -- 是否小伙伴
        local inPartner1 = heroPartnerCache[h1.Id] or false
        local inPartner2 = heroPartnerCache[h2.Id] or false

        if inPartner1 ~= inPartner2 then
            return inPartner1
        end

        local model1 = heroModelItems[h1.HeroModelId]
        local model2 = heroModelItems[h2.HeroModelId]
        if not model1 or not model2 then
            return model1 ~= nil
        end
        if model1.quality == model2.quality then
            if h1.Lv ~= h2.Lv then
                return h1.Lv > h2.Lv
            end
            if (h1.Step or 0) ~= (h2.Step or 0) then
                return (h1.Step or 0) > (h2.Step or 0)
            end
            return (h1.HeroModelId or 0) > (h2.HeroModelId or 0)
        else
            return model1.quality > model2.quality
        end
    end)

    return unbattleHeroList
end

-- 加载人物碎片数据
function BagScene:loadHeroDebrisData()
    local goodsData = NetworkResData:getGoodsList()
    local heroDebrisData = clone(goodsData["HeroDebris"])
    local debrisNewCache = {}
    local debrisFuseCache = {}
    for _, v in ipairs(heroDebrisData) do
        debrisNewCache[v.Id] = NetworkResData:goodsInNewGoodsIdList(v.Id)
        debrisFuseCache[v.Id] = self:isDebrisCanFuse(v) or false
    end
    localTableSort(heroDebrisData, function(a, b)
        -- 是否新获得
        local isNew1 = debrisNewCache[a.Id] or false
        local isNew2 = debrisNewCache[b.Id] or false

        if isNew1 ~= isNew2 then
            return isNew1
        end

        -- 是否可合成
        local isCanFuse1 = debrisFuseCache[a.Id] or false
        local isCanFuse2 = debrisFuseCache[b.Id] or false
        if isCanFuse1 ~= isCanFuse2 then
            return isCanFuse1
        end

        local model1 = GoodsModel.items[a.GoodsModelId]
        local model2 = GoodsModel.items[b.GoodsModelId]
        if not model1 or not model2 then
            return model1 ~= nil
        end

        if model1.quality ~= model2.quality then
            return model1.quality > model2.quality
        elseif a.Num ~= b.Num then
            return a.Num > b.Num
        else
            return a.GoodsModelId > b.GoodsModelId
        end
    end)

    return heroDebrisData
end

-- 加载战灵数据
function BagScene:loadeWarfareSpiritData()
    --获取所有战灵
    local WarfareSpirit = NetworkResData:getWarfarespiritInfo(true)

    local unBattleWarfareSprite = {}
    for i, v in pairs(WarfareSpirit) do
        if not NetworkResData:getWarfarespiritSlot(v.Id) then
            table.insert(unBattleWarfareSprite, v)
        end
    end

    local Warfarespirit_items = WarfarespiritModel.items
    localTableSort(unBattleWarfareSprite, function(a, b)
        local model1 = Warfarespirit_items[a.ModelId]
        local model2 = Warfarespirit_items[b.ModelId]

        if not model1 or not model2 then
            return model1 ~= nil
        end

        if model1.typeID ~= model2.typeID then
            return model1.typeID < model2.typeID
        end

        if model1.colorLV ~= model2.colorLV then
            return model1.colorLV > model2.colorLV
        end

        if a.Lv ~= b.Lv then
            return a.Lv > b.Lv
        end

        return model1.ID > model2.ID
    end)
    return unBattleWarfareSprite
end

-- 加载战纹数据
function BagScene:loadWarfareArms()
    local goodsData = {}
    local goodsList = NetworkResData:getGoodsList(false)

    --道具表里面派出战纹
    for _, v in pairs((goodsList and goodsList["Props"]) or {}) do
        local gmid = tonumber(v.GoodsModelId) or 0
        if gmid > 0 and math.floor(gmid / 10000) == ResourcetypeSub.eWarfareArms then
            table.insert(goodsData, v)
        end
    end

    localTableSort(goodsData, function(a, b)
        return (tonumber(a.GoodsModelId) or 0) < (tonumber(b.GoodsModelId) or 0)
    end)

    return goodsData
end

-- 加载阵决数据
function BagScene:loadZhenJueData( ... )
    local rawList = NetworkResData:getZhenJueList(true, true) or {}
    local totalCount = 0
    local goodsData = {}
    local zjStacks = {}

    local function buildZhenJueKey(v)
        local upParts = {}
        if type(v.UpAttrData) == "table" then
            for fk, fv in pairs(v.UpAttrData) do
                upParts[#upParts + 1] = tostring(fk) .. "=" .. tostring(fv)
            end
            table.sort(upParts)
        end
        return string.format("%d_%d_%s",
            tonumber(v.ModelId) or 0,
            tonumber(v.Step) or 0,
            table.concat(upParts, ","))
    end

    for _, v in ipairs(rawList) do
        local qty = math.max(1, tonumber(v.Num) or 1)
        totalCount = totalCount + qty
        local key = buildZhenJueKey(v)
        local existing = zjStacks[key]
        if existing then
            existing.Num = (existing.Num or 1) + qty
            existing._stackCount = (existing._stackCount or 1) + qty
            if v.Id then
                existing._stackIds[#existing._stackIds + 1] = v.Id
            end
        else
            local copy = {}
            for k, val in pairs(v) do
                copy[k] = val
            end
            copy.Num = qty
            copy._stackCount = qty
            copy._stackIds = v.Id and { v.Id } or {}
            zjStacks[key] = copy
            goodsData[#goodsData + 1] = copy
        end
    end
    self.mZhenJueTotalCount = totalCount

    localTableSort(goodsData, function ( l, r )
        if l.ModelId ~= r.ModelId then
            return l.ModelId > r.ModelId
        end
        return (l.Step or 0) > (r.Step or 0)
    end)

    return goodsData
end

-- 加载阵决碎片数据
function BagScene:loadZhenJueDebris( ... )
    local rawList = NetworkResData:getZhenJueDebrisList(true) or {}
    local totalCount = 0
    local goodsData = {}
    local debrisStacks = {}
    for _, v in ipairs(rawList) do
        local qty = math.max(1, tonumber(v.Num) or 1)
        totalCount = totalCount + qty
        local mid = tonumber(v.GoodsModelId) or 0
        local existing = mid > 0 and debrisStacks[mid] or nil
        if existing then
            existing.Num = (existing.Num or 1) + qty
            existing._stackCount = (existing._stackCount or 1) + qty
            if v.Id then
                existing._stackIds[#existing._stackIds + 1] = v.Id
            end
        else
            local copy = {}
            for k, val in pairs(v) do
                copy[k] = val
            end
            copy.Num = qty
            copy._stackCount = qty
            copy._stackIds = v.Id and { v.Id } or {}
            if mid > 0 then
                debrisStacks[mid] = copy
            end
            goodsData[#goodsData + 1] = copy
        end
    end
    self.mZhenJueDebrisTotalCount = totalCount

    localTableSort(goodsData, function ( l, r )
        return l.GoodsModelId > r.GoodsModelId
    end)

    return goodsData
end

function BagScene:createUI(params)
    self.mBgLayer = require("Common.CommonBgLayer").new({
        title           = "bb_1.png",
        bgSprite        = "c_25.jpg",
        closeBtnImage   = "c_15.png",
        showPlayerAttrs = { ResourcetypeSub.eDiamond, ResourcetypeSub.eGold, },
        useBgAsParent   = true,
        returnAction    = function()
            NetworkResData:clearGoodsId()
            NetworkResData:clearEquipId()
            NetworkResData:clearTreasureId()

            params.closeCallBack()
        end,
    })
    self.mBgLayer:setPosition(0, 0)
    self:addChild(self.mBgLayer)

    -- 背景图
    self.mBgSprite = self.mBgLayer.mBgSprite
    -- 背景图大小
    local bgSize = self.mBgLayer.mBgSize

    local bgImageInfo = {
        {
            img = "c_85.jpg",
            anchorPoint = cc.p(0.5, 0),
            position = cc.p(bgSize.width / 2, 20),
        },
        {
            img = "bb_2.png",
            anchorPoint = cc.p(1, 0),
            position = cc.p(bgSize.width - 38, 29),
        },
    }
    for _, v in ipairs(bgImageInfo) do
        local bg = cc.Sprite:create(v.img)
        bg:setAnchorPoint(v.anchorPoint or cc.p(0.5, 0.5))
        bg:setPosition(v.position)
        self.mBgSprite:addChild(bg)
    end

    -- "扩充"
    self.mBtnExpandBag = ui.newButton{
        normalImage  = "dwdh_20.png",
        --text         = TR("扩充"),
        position     = cc.p(1096, 540),
        clickAction  = handler(self, self.onBtnExpandBagClicked)
    }
    self.mBgSprite:addChild(self.mBtnExpandBag)

    -- "背包数量 n/m"
    self.mBagCapacityLabel = ui.newLabel{
        text        = "",
        color       = ColorList.ccBlack,
        size        = 19,
        x           = 1068,
        y           = 540,
        font        = _FONT_PANGWA,
    }
    self.mBagCapacityLabel:setAnchorPoint(cc.p(1, 0.5))
    self.mBgSprite:addChild(self.mBagCapacityLabel)

    -- 右边物品信息展示
    self.mGoodsInfoViewSize = cc.size(650, 416)
    self.mGoodsInfoList = self:createGoodsInfoList(self.mGoodsInfoViewSize)
    self.mGoodsInfoViewSize.width = 600
    self.mGoodsInfoList:setAnchorPoint(cc.p(1, 0))
    self.mGoodsInfoList:setPosition(bgSize.width - 40, 90)
    self.mBgSprite:addChild(self.mGoodsInfoList, 1)

    -- 创建底部物品操作按钮
    self:createOptionButtons()

    -- 物品列表
    self.mCurrTab = params.selectedTab

    self.mTabCtrl = self:createTabView(cc.size(460, 503))
    self.mTabCtrl:setPosition(18, 15)
    self.mBgSprite:addChild(self.mTabCtrl)

    -- 分割线
    local tmpSprite = cc.Sprite:create("c_19.png")
    tmpSprite:setAnchorPoint(cc.p(0, 0.5))
    tmpSprite:setPosition(10, 516)
    tmpSprite:setScaleX(1.6)
    self.mBgSprite:addChild(tmpSprite, 1)
end

-- 创建ListView显示物品信息
function BagScene:createGoodsInfoList(size)
    local list = ccui.ListView:create()
    list:setBounceEnabled(true)
    list:setContentSize(size)

    return list
end

-- 创建操作按钮
function BagScene:createOptionButtons()
    self.mOptionButtons = {}

    local btnInfo = {
        [OptionBtnTag.eSell] = {
            text = TR("出售"),
            clickAction = handler(self, self.onBtnSellClicked),
        },
        [OptionBtnTag.eLvUp] = {
            text = TR("强化"),
            clickAction = handler(self, self.onBtnLvUpClicked),
        },
        [OptionBtnTag.eExtra] = {
            text = TR("进阶"),
            clickAction = handler(self, self.onBtnExtraClicked),
        },
        [OptionBtnTag.eUse] = {
            text = TR("使用"),
            clickAction = handler(self, self.onBtnUseGoodsClicked)
        },
        [OptionBtnTag.eFuse] = {
            text = TR("合成"),
            clickAction = handler(self, self.onBtnFuseClicked)
        },
        [OptionBtnTag.eDetails] = {
            text = TR("查看详情"),
            clickAction = handler(self, self.onBtnDetailsClicked)
        },
        [OptionBtnTag.eStepUp] = {
            text = TR("进阶"),
            clickAction = handler(self, self.onBtnStepUpBtnClicked)
        },
        [OptionBtnTag.eLeadUp] = {
            text = TR("升品"),
            clickAction = handler(self, self.onBtnLeadUpClicked),
        },
        [OptionBtnTag.eNewWraithLvUp] = {
            text = TR("升级"),
            clickAction = handler(self, self.onBtnLvUpClicked),
        },
        [OptionBtnTag.eHeroLvUp] = {
            text = TR("升级"),
            clickAction = handler(self, self.onBtnLvUpClicked),
        },
        [OptionBtnTag.eHeroBreakup] = {
            text = TR("突破"),
            clickAction = handler(self, self.onBtnExtraClicked),
        },
        [OptionBtnTag.eDisassemble] = {
            text = TR("转化"),
            clickAction = handler(self, self.onBtnDisassmble),
        },
        [OptionBtnTag.eQuickFuse] = {
            text = TR("H.Thành Nhanh"),
            normalImage = "c_7.png",
            fontSize = 20,
            clickAction = handler(self, self.onBtnQuickFuseClicked),
        },
    }

    for i, v in ipairs(btnInfo) do
        v.normalImage   = v.normalImage or "c_76.png"
        v.textColor     = ColorList.ccWhite
        v.outlineColor  = ColorList.ccOutline
        -- v.fontSize      = 32
        self.mOptionButtons[i] = ui.newButton(v)
        self.mOptionButtons[i]:setVisible(false)
        self.mBgSprite:addChild(self.mOptionButtons[i])
    end
end

-- 创建背包标签页
function BagScene:createTabView(viewSize)
    local function tabCellHandler(parent, idx)
        self:loadData(idx)

        self.mCurTab = idx
        local pageSize = cc.size(viewSize.width, viewSize.height - 30)

        -- 保存pageView信息
        self.mPageView = {
            view = nil,
            size = nil,
            pageContext = {}
        }
        local pageView = require("Common.PageView").new{
            pageSize = pageSize,
            pageCount = self:calcPageCnt(idx),
            numberHandler = function()
                return self:calcPageCnt(idx)
            end,
            cellHandler = function(parent, pageIdx)
                self.mPageView.size = cc.size(viewSize.width, viewSize.height - 40)

                -- 创建page页内容(16个格子)
                local pageContext = self:createPageContext(self.mPageView.size, idx, pageIdx)
                parent:addChild(pageContext)

                self.mPageView.pageContext[pageIdx] = pageContext
            end,
            changedHandler = function(to, from)
                self.mPageView.curPage = to

                if self.mCurTab == BagSceneTab.eProps then               -- 道具页
                    if NetworkResData:newGoodsIdListIsEmpty() then
                        return
                    end
                elseif self.mCurTab == BagSceneTab.eEquipment then       -- 装备页
                    if NetworkResData:newEquipIdListIsEmpty() and NetworkResData:newTreasureIdListIsEmpty() then
                        return
                    end
                elseif self.mCurTab == BagSceneTab.eHero then
                    if NetworkResData:newHeroIdListIsEmpty() then
                        return
                    end
                else-- 装备碎片
                    return
                end

                local cardItems = self.mPageView.pageContext[to]
                if cardItems ~= nil then
                    for i = 1, cntOfRow * cntOfCol do
                        local card = cardItems:getCardItem(i)
                        if card and card.data then
                            local data = card.data
                            if data.GoodsModelId then
                                NetworkResData:clearGoodsId(data.Id)
                            elseif data.EquipModelId then
                                NetworkResData:clearEquipId(data.Id)
                            elseif data.TreasureModelId then
                                NetworkResData:clearTreasureId(data.Id)
                            elseif data.HeroModelId then
                                NetworkResData:clearNewHeroId(data._stackIds or data.Id)
                                data._hasNew = false
                            end
                        end
                    end
                    self:refreshNewTagOnTabCtrl()
                end
            end,
        }
        pageView:setAnchorPoint(cc.p(0, 0))
        pageView:setPosition(-5, 10)
        parent:addChild(pageView)

        self.mPageView.view = pageView

        self:setSelectedCursel(idx, 1, 1)
    end

    -- 切换标签后切换背包容量显示
    local function tabChangedHandler(toIdx, fromIdx)
        if self.mStaleTabs and self.mStaleTabs[toIdx] then
            self.mStaleTabs[toIdx] = nil
            self:loadData(toIdx)
        elseif not self.mGoodsData[toIdx] then
            self:loadData(toIdx)
        end
        local bagModelID = self:getBagModelID(toIdx)
        if bagModelID then
            self.mBtnExpandBag:setVisible(true)
            self.mBagCapacityLabel:setVisible(true)
            local usedCount = (toIdx == BagSceneTab.eHero and self.mHeroTotalCount)
                or (toIdx == BagSceneTab.eEquipment and self.mEquipTotalCount)
                or (toIdx == BagSceneTab.eGem and self.mGemTotalCount)
                or (toIdx == BagSceneTab.eZhenJue and self.mZhenJueTotalCount)
                or (toIdx == BagSceneTab.eZhenJueDebris and self.mZhenJueDebrisTotalCount)
                or #(self.mGoodsData[toIdx] or {})
            self:setBagCapacity(usedCount, self.mBagData[bagModelID].Size)
        else
            self.mBtnExpandBag:setVisible(false)
            self.mBagCapacityLabel:setVisible(false)
        end
    end

    local tabInfo = {}
    for i = 1, table.maxn(BagTabInfo) do
        local tempData = BagTabInfo[i] 
        if tempData then
            table.insert(tabInfo, {tag = i, text = tempData.name})
        end
    end

    local tabCtrl = require("Common.TabView").new({
        selectedImage  = "c_9.png",
        normalImage    = "c_10.png",
        cellSize       = viewSize,
        tabMargin      = 0,
        tabAlign       = 4,            -- 按钮左对齐
        default        = self.mCurrTab,-- 默认选中页
        fontSize       = 20,
        itemScaleY     = 0.78,
        itemScaleX     = 0.66,
        cellHandler    = tabCellHandler,
        changedHandler = tabChangedHandler,
        tabList        = tabInfo,
        checkChangePageHandler = function(tag)
            if tag == BagSceneTab.eGem then
                local isOpen, retInfo = NetworkResData:modulePlayerIsOpen(ModuleSub.eGem)

                if not isOpen then
                    return ui.showFlashView({parent = self, text = retInfo.openMessage,})
                end
                return isOpen
            end
            return true
        end,
    })

    return tabCtrl
end

-- 获取道具/装备/碎片总数量
function BagScene:getGoodsTotalCnt(tabTag)
    local totalCnt = 0
    local bagModelID = self:getBagModelID(tabTag)
    local itemCnt = #(self.mGoodsData[tabTag] or {})
    local pageSlots = cntOfCol * cntOfRow
    local rawSize = (bagModelID and self.mBagData and self.mBagData[bagModelID]) and self.mBagData[bagModelID].Size or 0

    if bagModelID and rawSize > 320 then
        -- Unlimited Mode (Size = 9999): avoid spawning 625 empty pages/dots; keep all items + 1 spare page
        totalCnt = math.max(pageSlots * 2, (math.ceil(itemCnt / pageSlots) + 1) * pageSlots)
    elseif bagModelID then
        totalCnt = math.max(rawSize, itemCnt)
    else
        totalCnt = itemCnt
        if totalCnt < pageSlots then
            totalCnt = pageSlots
        end
    end
    return totalCnt
end

-- 计算页数
function BagScene:calcPageCnt(tabTag)
    return math.ceil(self:getGoodsTotalCnt(tabTag) / (cntOfCol * cntOfRow))
end

-- 计算当前页格子数量
function BagScene:calcNumOfNodeInPage(tabTag, pageIdx)
    local totalCnt = self:getGoodsTotalCnt(tabTag)

    local maxCnt = (cntOfCol * cntOfRow)            -- 单页最大数量
    local cnt = totalCnt - (pageIdx - 1) * maxCnt   -- 总数减去(前面页数*单页数量)得到剩余数量
    if cnt < 0 or pageIdx < 1 then
        return 0
    end
    return cnt > maxCnt and maxCnt or cnt   -- 剩余数量大于maxCnt时返回maxCnt
end

-- 获取tab页对应的背包ID
function BagScene:getBagModelID(tabTag)
    return BagTabInfo[tabTag].bagType
end

-- 创建page内容
function BagScene:createPageContext(size, tabTag, pageIdx)
    local pageNode = ccui.Widget:create()
    pageNode:setAnchorPoint(cc.p(0, 0))
    pageNode:setContentSize(size)

    self:do_createPageContext(pageNode, size, tabTag, pageIdx)

    return pageNode
end

-- 创建page内容
function BagScene:do_createPageContext(pageNode, size, tabTag, pageIdx)
    local cardSize = cc.size(90, 90)

    -- 横向间隔
    local xSpace = (size.width - cardSize.width * cntOfCol) / (cntOfCol + 1)
    local xPos = xSpace + cardSize.width/2 - 5
    -- 纵向间隔
    local ySpace = (size.height - cardSize.height * cntOfRow) / (cntOfRow + 1)
    local yPos = size.height - ySpace - cardSize.height/2

    -- 计算位置
    function pageNode:getItemPos(index)
        local idxFromZero = index - 1
        return cc.p(xPos + (xSpace + cardSize.width) * (idxFromZero % cntOfCol),
            yPos - (ySpace + cardSize.height) * math.floor(idxFromZero / cntOfCol))
    end

    -- 保存cardnode
    local cardNodes = {}

    local baseIdx = (pageIdx - 1) * cntOfCol * cntOfRow
    local numOfNodeInThisPage = self:calcNumOfNodeInPage(tabTag, pageIdx)
    for i = 1, numOfNodeInThisPage do
        local node = self:createGoodsItem(tabTag, self.mGoodsData[tabTag][baseIdx + i], function(card)
            -- 每个格子点击回调函数
            if not tolua.isnull(card.mIsNewSprite) then
                -- 移除new标识
                card.mIsNewSprite:removeFromParent(true)
                card.mIsNewSprite = nil

                if card.data and card.data.HeroModelId then
                    NetworkResData:clearNewHeroId(card.data._stackIds or card.data.Id)
                    card.data._hasNew = false
                end

                -- 刷新TabCtrl上的new标识
                self:refreshNewTagOnTabCtrl()
            end
            self:setSelectedCursel(tabTag, pageIdx, i) -- 显示选中高亮光标
        end)
        node:setPosition(pageNode:getItemPos(i))
        pageNode:addChild(node)

        -- 记录数据
        node.data = self.mGoodsData[tabTag][baseIdx + i]
        cardNodes[i] = node
    end

    -- 获取cardNode
    function pageNode:getCardItem(index)
        return cardNodes[index]
    end
end

-- 创建物品节点
function BagScene:createGoodsItem(tabTag, data, onClickCallback, showAttr)
    local card = require("Common.CardNode").new({
        isBigCard = false,
        isTouchEnabled = onClickCallback ~= nil,
        onClickCallback = onClickCallback,
    })

    local isNew = false -- 是否新获得的物品
    if data then
        if BagTabInfo[tabTag].createItemFunc then
            local setCardData, defaultShowAttr, isNewTag, isPartner = BagTabInfo[tabTag].createItemFunc(self, data)
            card[setCardData](card, data, show or defaultShowAttr)
            isNew = isNewTag

            -- Yêu Hồn tab: lift score label above stack-count pill so they never overlap
            if tabTag == BagSceneTab.eZhenJue and card.mShowAttrControl then
                local scoreCtrl = card.mShowAttrControl[CardShowAttr.eScore]
                local numCtrl = card.mShowAttrControl[CardShowAttr.eNum]
                if scoreCtrl and scoreCtrl.label and not tolua.isnull(scoreCtrl.label)
                    and numCtrl and numCtrl.sprite and not tolua.isnull(numCtrl.sprite) then
                    scoreCtrl.label:setPosition(cc.p(card:getContentSize().width * 0.5, 34))
                end
            end

            -- 是否需要创建new标识
            if isNew then
                card.mIsNewSprite = ui.createNewSprite{ pos = cc.p(15, 80), }
                card:addChild(card.mIsNewSprite, 1)
            end

            -- 是否需要小伙伴标识
            if isPartner then
                local partnerTag = ui.newSprite("c_194.png")
                partnerTag:setPosition(70, 80)
                card:addChild(partnerTag, 1)
            end
        end
    else
        -- 创建空格子
        card:setEmpty({}, "c_92.png")
    end

    card:setAnchorPoint(cc.p(0.5, 0.5))
    return card
end

-- 展示物品信息
function BagScene:showGoodsInfo(tabTag, data)
    if self.mSelectedGoodData == data then
        return
    end
    self.mGoodsInfoList:removeAllChildren(true)
    self.mGoodsInfoList:forceDoLayout()
    self.mSelectedGoodData = data

    if data then
        if BagTabInfo[tabTag].createInfoFunc then
            local nodes = BagTabInfo[tabTag].createInfoFunc(self, data)

            for _, node in ipairs(nodes) do
                self.mGoodsInfoList:pushBackCustomItem(node)
            end
        end
    end

    self:refreshOptionButtons(tabTag, data)
end

function BagScene:createInfoItem(height, hideLine)
    local item = ccui.Widget:create()
    item:setContentSize(cc.size(self.mGoodsInfoViewSize.width, height))

    --[[
        self.mGoodsInfoViewSize.width宽度增加了50，现在listView比bb_2.png底图宽,
        这样可以使人物形象的骨骼动画可以超出底图范围显示
        为了不一一调整位置,这里增加一个baseNode放在cc.p(50, 0)
        覆写item:addChilde，使字节点添加在baseNode上
    ]]
    local baseNode = ccui.Widget:create()
    baseNode:setPosition(50, 0)
    baseNode:setAnchorPoint(0, 0)
    baseNode:setContentSize(cc.size(self.mGoodsInfoViewSize.width - 50, height))
    item:addChild(baseNode)

    local __addChild = item.addChild

    function item:addChild(...)
        baseNode:addChild(...)
    end

    if not hideLine then
        local lineSprite = cc.Sprite:create("c_40.png")
        lineSprite:setScaleX(2.5)
        lineSprite:setPosition(self.mGoodsInfoViewSize.width / 2, 1)
        item:addChild(lineSprite)
    end

    return item
end

-- 创建物品名称
function BagScene:createNameLabel(name, quality, height, params)
    local default = {
        text         = name,
        size         = 27,
        font         = _FONT_PANGWA,
        color        = GetColorByQuality(quality, 1),
        x            = 120,
        y            = height or 90,
        needOutLine  = true,
        outlineColor = ColorList.ccOutline,
    }
    for k, v in pairs(params or {}) do
        default[k] = v
    end

    local nameLabel = ui.newLabel(default)
    nameLabel:setAnchorPoint(cc.p(0, 0.5))

    return nameLabel
end

-- 创建星星
function BagScene:createStars(cntStar, scale)
    local node = cc.Node:create()
    local starScale = scale or 0.6
    local starWidth = Ctrl.getImageSize("c_30.png").width * starScale
    local starHeight = Ctrl.getImageSize("c_30.png").height * starScale
    local xOffset = starWidth
    local xPos = starWidth / 2

    local batchNode = cc.SpriteBatchNode:create("c_30.png", cntStar)
    node:addChild(batchNode)
    for i = 1, cntStar do
        local starSprite = cc.Sprite:createWithTexture(batchNode:getTexture())
        starSprite:setScale(starScale)
        starSprite:setPosition(xPos, 0)
        batchNode:addChild(starSprite)
        xPos = xPos + xOffset
    end

    node:setAnchorPoint(0, 0)
    node:setContentSize(cc.size(starWidth * cntStar, starHeight))

    return node, starWidth
end

-- 创建属性节点
function BagScene:createAttrNodes(attr, plus)
    local labelNodes = {}
    for i, v in ipairs(attr) do
        if v.value > 0 then
            local name , var = EquipmentCommon.formatFightAttr(v.name, v.value, plus == nil and true or false)
            local text = string.format("%s:%s%s", name, colorRedWine, var)
            local label = ui.newLabel{
                text = text,
                size = 24,
                color = ColorList.ccBlack,
            }
            label:setAnchorPoint(cc.p(0, 1))
            table.insert(labelNodes, label)
        end
    end

    return labelNodes
end

-- 创建简介信息
function BagScene:createIntroduceItem(str, hideLine)
    local tmp = self:createInfoItem(120, hideLine)

    local introLabel = ui.newLabel{
        text = "　　" .. str,     -- 简介内容
        size = 24,
        color = ColorList.ccBlack,
        align = ui.TEXT_ALIGN_LEFT,
        vAlign = ui.TEXT_VALIGN_TOP,
        dimensions = cc.size(tmp:getContentSize().width - 50, 0),
    }
    introLabel:setAnchorPoint(cc.p(0.5, 1))
    local totalHeight = introLabel:getContentSize().height + 35
    local item = self:createInfoItem(totalHeight, hideLine)

    local label = ui.newLabel{
        text = TR("简介:"),
        size = 24,
        color = ColorList.ccBlack,
        x = 15,
        y = totalHeight - 5,
    }
    label:setAnchorPoint(cc.p(0, 1))
    item:addChild(label)

    introLabel:setPosition(tmp:getContentSize().width / 2, totalHeight - 30)
    item:addChild(introLabel)

    item:addChild(tmp)
    tmp:removeFromParent()

    return item
end

-- 创建出售信息
function BagScene:createPriceItem(priceType, sellNum, haveNum)
    local item = self:createInfoItem(100, true)
    local cntLabel = ui.newLabel{
        text = string.format(TR("道具数量:%d"), haveNum),
        size = 25,
        color = ColorList.ccBlack,
        x = 15,
        y = 70,
    }
    cntLabel:setAnchorPoint(cc.p(0, 0.5))
    item:addChild(cntLabel)

    local priceLabel = ui.newLabel{
        text = TR("出售价格:"),
        size = 25,
        color = ColorList.ccBlack,
        x = 15,
        y = 30,
    }
    priceLabel:setAnchorPoint(cc.p(0, 0.5))
    item:addChild(priceLabel)

    -- 获取价格类型对应图标或名字
    local imgStr = GetPlayerAttrImage(priceType)
    local nameStr = ResourcetypeSubName[priceType]

    local typeString, format = "", ""
    if (strIsImageFilename(imgStr)) then
        typeString = imgStr
        format = "{%s}%s"
    else
        typeString = nameStr
        format = "%s%s"
    end
    local priceNode = ui.newLabel{
        text    = string.format("{%s}%s", typeString, tostring(sellNum)),
        size    = 25,
        color   = ColorList.ccBlack,
        font    = _FONT_DEFAULT,
    }
    priceNode:setPosition(170, 30)
    item:addChild(priceNode)

    return item
end

-- 获取属性
function BagScene:getAttrs(model, base)
    local baseAttrs = base or {}
    if model then
        if (model.HP and model.HP > 0) then
            table.insert(baseAttrs, {name = Fightattr.eHP, value = model.HP})
        end
        if (model.AP and model.AP > 0) then
            table.insert(baseAttrs, {name = Fightattr.eAP, value = model.AP})
        end
        if (model.DEF and model.DEF > 0) then
            table.insert(baseAttrs, {name = Fightattr.eDEF, value = model.DEF})
        end
        if (model.HIT and model.HIT > 0) then
            table.insert(baseAttrs, {name = Fightattr.eHIT, value = model.HIT})
        end
        if (model.DOD and model.DOD > 0) then
            table.insert(baseAttrs, {name = Fightattr.eDOD, value = model.DOD})
        end
        if (model.CRI and model.CRI > 0) then
            table.insert(baseAttrs, {name = Fightattr.eCRI, value = model.CRI})
        end
        if (model.TEN and model.TEN > 0) then
            table.insert(baseAttrs, {name = Fightattr.eTEN, value = model.TEN})
        end
        if (model.BLO and model.BLO > 0) then
            table.insert(baseAttrs, {name = Fightattr.eBLO, value = model.BLO})
        end
        if (model.BOG and model.BOG > 0) then
            table.insert(baseAttrs, {name = Fightattr.eBOG, value = model.BOG})
        end
        if (model.CRID and model.CRID > 0) then
            table.insert(baseAttrs, {name = Fightattr.eCRID, value = model.CRID})
        end
        if (model.TEND and model.TEND > 0) then
            table.insert(baseAttrs, {name = Fightattr.eTEND, value = model.TEND})
        end
        if (model.HPR and model.HPR > 0) then -- 生命加成
            table.insert(baseAttrs, {name = Fightattr.eHPR, value = model.HPR})
        end
        if (model.APR and model.APR > 0) then -- 攻击加成
            table.insert(baseAttrs, {name = Fightattr.eAPR, value = model.APR})
        end
    end

    return baseAttrs
end

-- 根据选中物品属性显示操作按钮
function BagScene:refreshOptionButtons(tabTag, data)
    for _, btn in ipairs(self.mOptionButtons) do
        btn:setVisible(false)
    end

    if not data then
        return
    end

    -- 获取显示哪些按钮
    local enableBtns = BagTabInfo[tabTag].getOptBtnFunc(self, data, OptionBtnTag)

    -- 摆放按钮
    if #enableBtns >= 3 then
        local midPosX = 792
        local btnSpace = (#enableBtns >= 4) and 16 or 28
        local widths = {}
        local totalWidth = 0
        for idx, v in ipairs(enableBtns) do
            local w = (v == OptionBtnTag.eQuickFuse) and 157 or 124
            widths[idx] = w
            totalWidth = totalWidth + w
        end
        totalWidth = totalWidth + (#enableBtns - 1) * btnSpace
        local curLeft = midPosX - totalWidth / 2
        for idx, v in ipairs(enableBtns) do
            local w = widths[idx]
            self.mOptionButtons[v]:setPosition(curLeft + w / 2, 61)
            self.mOptionButtons[v]:setVisible(true)
            curLeft = curLeft + w + btnSpace
        end
    else
        local btnSize = cc.size(163, 60)
        local midPosX, btnSpace = 795, 30
        local xPos = midPosX + btnSize.width/2 - ((#enableBtns) * (btnSize.width + btnSpace) - btnSpace)/2
        for _, v in ipairs(enableBtns) do
            self.mOptionButtons[v]:setPosition(xPos, 61)
            self.mOptionButtons[v]:setVisible(true)
            xPos = xPos + (btnSize.width + btnSpace)
        end
    end
end

-- 显示背包容量
function BagScene:setBagCapacity(used, total)
    local fmt = TR("容量:%d/%d"):gsub("%%d", "%%s")
    local limit = (total and total >= 999999) and "Vô hạn" or string.format("%.0f", tonumber(total) or 0)
    self.mBagCapacityLabel:setString(string.format(fmt, string.format("%.0f", tonumber(used) or 0), limit))
end

-- 重新加载数据
function BagScene:reloadPageViewData()
    self.mPageView.view:reloadData()
    self:setSelectedCursel()
end

-- 选中某件物品
-- 1.setSelectedCursel(tabTag, pageIndex, goodIndex(1-16) )     -- 根据页数和位置选中物品
-- 2.setSelectedCursel(tabTag, entityId, nil)       -- 根据实体ID选中物品
-- 3.2.setSelectedCursel()          -- 选中上一次的位置
function BagScene:setSelectedCursel(tabTag, entityId, index, needRefresh)
    if self.mSetCurselRunning ~= true then
        self.mSetCurselRunning = true
    else
        return
    end

    tabTag = tabTag or self.mCurTab

    if not tolua.isnull(self.mSelectSprite) then
        -- 删除旧的选中框
        self.mSelectSprite:removeFromParent(true)
    end

    if tabTag ~= self.mCurTab then
        self.mCurTab = tabTag
        self.mTabCtrl:switchPage(tabTag)
    elseif needRefresh == true then
        self:reloadPageViewData()
    end

    local pageIdx, goodIndexInPage = 1, 1
    if not entityId and not index then
        -- 选中上次的位置
        self.mSetCurselRunning = false
        self.mLastSelectedInfo = self.mLastSelectedInfo or {
            tab = BagSceneTab.eProps,
            page = 1,
            index = 1,
        }
        return self:setSelectedCursel(self.mLastSelectedInfo.tab, self.mLastSelectedInfo.page, self.mLastSelectedInfo.index)
    elseif index then
        -- index不为空，选中指定页指定位置
        pageIdx = entityId
        goodIndexInPage = index
    else
        --  查找entityId对应物品位置
        for i, v in ipairs(self.mGoodsData[tabTag] or {}) do
            if v.Id == entityId then
                pageIdx = math.ceil(i / (cntOfRow * cntOfCol))
                goodIndexInPage = i % (cntOfRow * cntOfCol)
                if goodIndexInPage == 0 then
                    goodIndexInPage = 16
                end
                break
            end
        end
    end

    -- 切换到指定页
    self.mPageView.view:scrollToPage(pageIdx, false)

    local cardItem = self.mPageView.pageContext[pageIdx]

    -- 装备碎片页可能没有cardItem
    if cardItem ~= nil then
        local card = cardItem:getCardItem(goodIndexInPage)
        if not tolua.isnull(card) then
            -- 创建新的选中框
            self.mSelectSprite = cc.Sprite:create("c_34.png")
            self.mSelectSprite:setPosition(cc.p(card:getContentSize().width / 2, card:getContentSize().height / 2 ))
            card:addChild(self.mSelectSprite)
        end
    end
    local baseIdx = (pageIdx - 1) * cntOfCol * cntOfRow
    self:showGoodsInfo(tabTag, self.mGoodsData[tabTag][baseIdx + goodIndexInPage])    -- clickAction

    -- 保存信息
    self.mLastSelectedInfo = {
        tab = tabTag,
        page = pageIdx,
        index = goodIndexInPage,
    }

    self.mSetCurselRunning = false
end

-- 判断碎片是否可合成
function BagScene:isDebrisCanFuse(data)
    local goodsModel = GoodsModel.items[data.GoodsModelId]

    if goodsModel and goodsModel.maxNum <= data.Num then
        return true
    end

    return false
end

-- 刷新TabCtrl按钮上的new标识
function BagScene:refreshNewTagOnTabCtrl()
    -- 新道具new标识
    if tolua.isnull(self.mTabCtrlNewSprite[BagSceneTab.eProps]) then
        self.mTabCtrlNewSprite[BagSceneTab.eProps] = ui.createNewSprite{
            parent  = self.mTabCtrl,
            pos     = cc.p(30, 550),
        }
    end
    -- 新装备/宝物new标识
    if tolua.isnull(self.mTabCtrlNewSprite[BagSceneTab.eEquipment]) then
        self.mTabCtrlNewSprite[BagSceneTab.eEquipment] = ui.createNewSprite{
            parent  = self.mTabCtrl,
            pos     = cc.p(175, 550),
        }
    end
    -- 新人物new标识
    if tolua.isnull(self.mTabCtrlNewSprite[BagSceneTab.eHero]) then
        self.mTabCtrlNewSprite[BagSceneTab.eHero] = ui.createNewSprite{
            parent  = self.mTabCtrl,
            pos     = cc.p(320, 550),
        }
    end

    -- 是否显示道具new标识
    self.mTabCtrlNewSprite[BagSceneTab.eProps]:setVisible(not NetworkResData:newGoodsIdListIsEmpty())

    -- 是否显示装备/宝物new标识
    local isHide = NetworkResData:newEquipIdListIsEmpty() and NetworkResData:newTreasureIdListIsEmpty()
    self.mTabCtrlNewSprite[BagSceneTab.eEquipment]:setVisible(not isHide)

    -- 是否显示人物new标识
    self.mTabCtrlNewSprite[BagSceneTab.eHero]:setVisible(not NetworkResData:newHeroIdListIsEmpty())
end

-- 刷新TabCtrl按钮上的小红点
function BagScene:refreshBubble()
    local canFuseCnt = -1
    for _, v in ipairs(self.mGoodsData[BagSceneTab.eHeroDebris] or {}) do
        if self:isDebrisCanFuse(v) then
            canFuseCnt = 0
            break
        end
    end
    self.mTabCtrl:setBubbleNumber(BagSceneTab.eHeroDebris, canFuseCnt)
end

-- 刷新界面
function BagScene:refreshView()
    -- 刷新背包容量
    local curBagId = self:getBagModelID(self.mCurTab)
    if curBagId and self.mBagData and self.mBagData[curBagId] then
        local usedCount = (self.mCurTab == BagSceneTab.eHero and self.mHeroTotalCount)
            or (self.mCurTab == BagSceneTab.eEquipment and self.mEquipTotalCount)
            or (self.mCurTab == BagSceneTab.eGem and self.mGemTotalCount)
            or (self.mCurTab == BagSceneTab.eZhenJue and self.mZhenJueTotalCount)
            or (self.mCurTab == BagSceneTab.eZhenJueDebris and self.mZhenJueDebrisTotalCount)
            or #(self.mGoodsData[self.mCurTab] or {})
        self:setBagCapacity(usedCount, self.mBagData[curBagId].Size)
    end
    -- 刷新TabCtrl按钮上的new标识
    self:refreshNewTagOnTabCtrl()
    -- 刷新TabCtrl上小红点
    self:refreshBubble()
    -- 刷新PageView
    self:reloadPageViewData()
    -- 刷新钻石金币
    self.mBgLayer:refreshPlayerAttrs({ResourcetypeSub.eDiamond, ResourcetypeSub.eGold})
end

--[[ 事件 ]]--

--  点击出售按钮
function BagScene:onBtnSellClicked()
    local good = self.mSelectedGoodData
    --获得物品表
    local goodTable
    local isWarfareSpirit = false
    if good.GoodsModelId then
        if ResourceSubIsCharge(math.floor(good.GoodsModelId / 10000)) then
            goodTable = GoodsDjqModel.items[good.GoodsModelId]
        else
            goodTable = GoodsModel.items[good.GoodsModelId]
        end
    elseif math.floor(good.ModelId /10000) == ResourcetypeSub.eWarfareSpirit  then
        goodTable = WarfarespiritModel.items[good.ModelId]
        isWarfareSpirit = true
    end

    if not goodTable then
        return
    end

    local sellCnt = 0   -- 出售数量

    local function checkQuality()
        local cancel = false

        --判断物品的品级
        require("Config.QualityModel")
        local star = QualityModel.items[goodTable.quality].starLV
        if star >= 4 then
            local messageBox = require("Common.MessageBoxLayer").new({
                bgImage          = "c_43.png",
                closeBtnImage    = "c_15.png",
                title            = TR("出售物品"),
                rightBtnTitle    = TR("确定"),
                leftBtnTitle     = TR("取消"),
                leftBtnCallback  = function(box)
                    box:removeFromParent()
                end,
                rightBtnCallback = function(target)
                    self:requestSellGood(good, sellCnt, isWarfareSpirit)
                    target:removeFromParent(true)
                end,
                DIYUiCallback    = function(target, BgSprite, bgSize)
                    local label = ui.newLabel{
                        text       = string.format(TR("%s%s%s为珍惜道具，确定要出售？"),
                            GetColorByQuality(goodTable.quality, 2), goodTable.name, ColorList.black),
                        size       = 30,
                        color      = ColorList.ccBlack,
                        x          = bgSize.width / 2,
                        y          = bgSize.height / 2 + 50,
                        dimensions = cc.size(bgSize.width - 200, bgSize.height - 200),
                    }
                    BgSprite:addChild(label)
                end,
            })
            self:addChild(messageBox)
        else
            self:requestSellGood(good, sellCnt, isWarfareSpirit)
        end
    end

    if not good.Num or good.Num == 1 then
        sellCnt = 1
        checkQuality()
    else
        -- 选择售卖的数量
        local layer = require("Bag.GoodsCountInputLayer").new{
            title = TR("出售物品"),
            goodsData = good,
            maxCount = good.Num,
            show = {
                price = {},
                intro = {},
            },
            callback = function(status, num)
                if status == 0 and num > 0 then
                    sellCnt = num
                    checkQuality()
                end
            end
        }
        self:addChild(layer)
    end
end

-- 点击强化按钮
function BagScene:onBtnLvUpClicked()
    local data = self.mSelectedGoodData
    if data.EquipModelId or data.TreasureModelId then
        if data.EquipModelId then
            -- 装备升级
            local isOpen, retInfo = NetworkResData:modulePlayerIsOpen(ModuleSub.eEquipLvUp)
            if not isOpen then
                return ui.showFlashView({parent = self, text = retInfo.openMessage,})
            end
            require("Config.EquipModel")
            local equipModel = EquipModel.items[data.EquipModelId]
            if not equipModel or not ((equipModel.HPUP and equipModel.HPUP > 0)
                    or (equipModel.APUP and equipModel.APUP > 0)
                    or (equipModel.DEFUP and equipModel.DEFUP > 0)) then
                return ui.showFlashView{parent = self, text = TR("该装备不能强化"), }
            end
        elseif data.TreasureModelId then
            -- 宝物升级
            local isOpen, retInfo = NetworkResData:modulePlayerIsOpen(ModuleSub.eTreasureLvUp)
            if not isOpen then
                return ui.showFlashView({parent = self, text = retInfo.openMessage,})
            end

            require("Config.TreasureModel")
            local model = TreasureModel.items[data.TreasureModelId]
            if model.maxLV == 0 then
                return ui.showFlashView{parent = self, text = TR("该宝物不能强化"), }
            end
            if data.Lv >= model.maxLV then
                return ui.showFlashView{parent = self, text = TR("已强化到顶级"), }
            end
        end

        cc.Director:getInstance():pushScene(require("Equipment.EquipmentScene").new{
            currLayerFlag   = EquipPageFlag.eEnhancePage,
            entityId        = data.Id,
            returnCallback  = function()
                self:loadData(BagSceneTab.eEquipment)     -- 因为装备和宝物数据使用的克隆方式，所以需要重新加载数据
                self:setSelectedCursel(nil, data.Id, nil, true)
                -- 刷新钻石
                self.mBgLayer:refreshPlayerAttrs({ResourcetypeSub.eDiamond, ResourcetypeSub.eGold})
                cc.Director:getInstance():popScene()
            end
        })
    elseif data.NewWraithModelId then
        -- 妖灵升级
        self:addChild(require("NewWraith.NewWraithUpdateLayer").new(
            data,
            function(layer)
                --self:loadWraithData()     -- 加载妖灵数据
                self:loadData(BagSceneTab.eProps)       -- 重新加载道具数据(消耗道具什么的)
                self:loadData(BagSceneTab.eEquipment)   -- 重新加载装备和宝物数据(消耗宝物什么的)
                self:refreshView()        -- 刷新界面
                layer:removeFromParent(true)
            end
        ))
    elseif data.HeroModelId then
        -- 人物升级
        local isOpen, retInfo = NetworkResData:modulePlayerIsOpen(ModuleSub.eHeroLvUp)
        if not isOpen then
            return ui.showFlashView({parent = self, text = retInfo.openMessage,})
        end

        local HeroUpdateScene = require("Hero.HeroUpdateScene")
        local rawHero = (NetworkResData.getHero and NetworkResData:getHero(data.Id)) or clone(data)
        cc.Director:getInstance():pushScene(
            HeroUpdateScene.new(
                HeroEnhance.eUpdate, rawHero, function()
                    self:loadData(BagSceneTab.eProps)       -- 重新加载道具数据(消耗突破石什么的)
                    self:loadData(BagSceneTab.eEquipment)   -- 重新加载装备和宝物数据(消耗宝物什么的)
                    self:loadData(BagSceneTab.eHero)        -- 重新加载人物数据

                    self:refreshView()
                    self:setSelectedCursel(nil, data.Id, nil, true)
                    cc.Director:getInstance():popScene()
                end
            ))
    end
end

-- 点击装备进阶/人物突破
function BagScene:onBtnExtraClicked()
    local data = self.mSelectedGoodData

    if data.HeroModelId then
        -- 人物突破
        local isOpen, retInfo = NetworkResData:modulePlayerIsOpen(ModuleSub.eHeroStepUp)
        if not isOpen then
            return ui.showFlashView({parent = self, text = retInfo.openMessage,})
        end

        local HeroUpdateScene = require("Hero.HeroUpdateScene")
        local rawHero = (NetworkResData.getHero and NetworkResData:getHero(data.Id)) or clone(data)
        cc.Director:getInstance():pushScene(
            HeroUpdateScene.new(
                HeroEnhance.eBreakthrough, rawHero, function()
                    self:loadData(BagSceneTab.eProps)       -- 重新加载道具数据(消耗突破石什么的)
                    self:loadData(BagSceneTab.eEquipment)   -- 重新加载装备和宝物数据(消耗宝物什么的)
                    self:loadData(BagSceneTab.eHero)        -- 重新加载人物数据
                    self:refreshView()
                    dump("重新加载数据")
                    self:setSelectedCursel(nil, data.Id, nil, true)
                    cc.Director:getInstance():popScene()
                end
            ))
    else
        local isOpen, retInfo = NetworkResData:modulePlayerIsOpen(ModuleSub.eEquipStepUp)
        if not isOpen then
            return ui.showFlashView({parent = self, text = retInfo.openMessage,})
        end

        local isEnabled, openLevel = EquipmentCommon.canEquipExtra(data)

        if isEnabled == true then
            cc.Director:getInstance():pushScene(require("Equipment.EquipmentScene").new{
                currLayerFlag   = EquipPageFlag.eExtraPage,
                entityId        = data.Id,
                returnCallback  = function()
                    self:loadData(BagSceneTab.eEquipment)     -- 因为装备和宝物数据使用的克隆方式，所以需要重新加载数据
                    self:loadData(BagSceneTab.eProps)
                    self:refreshView()
                    self:setSelectedCursel(nil, self.mSelectedGoodData.Id, nil, true)
                    -- 刷新钻石
                    self.mBgLayer:refreshPlayerAttrs({ResourcetypeSub.eDiamond, ResourcetypeSub.eGold})
                    cc.Director:getInstance():popScene()
                end
            })
        elseif openLevel > 0 then
            ui.showFlashView{
                parent = self,
                text = string.format(TR("强化到%d级才能进阶"), openLevel),
            }
        else
            ui.showFlashView{
                parent = self,
                text = TR("该装备不能进阶"),
            }
        end
    end
end

function BagScene:onBtnDisassmble( ... )
    local scene = require("Disassemble.DisassembleNewScene").new({
        selectType      = 3,
        funcTionType    = 1,
        onCloseCallback = function()
            local scene = require("Bag.BagScene").new({
                selectedTab = BagSceneTab.eZhenJue,
            })
            game.replaceScene(scene)
        end,
    })
    game.replaceScene(scene)
end

-- 点击使用
function BagScene:onBtnUseGoodsClicked()
    require("Config.GoodsModel")

    local goods = self.mSelectedGoodData
    if not goods or not goods.GoodsModelId then
        return
    end
    local goodModel

    if ResourceSubIsCharge(math.floor(goods.GoodsModelId / 10000)) then
        goodModel = GoodsDjqModel.items[goods.GoodsModelId]
    else
        goodModel = GoodsModel.items[goods.GoodsModelId]
    end
    if not goodModel then
        return
    end
    -- 奖状特殊处理
    if goodModel.typeID == ResourcetypeSub.eDiploma then
        local isOpen, retInfo = NetworkResData:modulePlayerIsOpen(ModuleSub.ePracticeShrine)
        if not isOpen then
            return ui.showFlashView({parent = self, text = retInfo.openMessage})
        end
        local scene = require("Practice.ShrineScene").new(function()
            local selectId = self.mSelectedGoodData.Id
            self:loadData() 
            self:refreshView()
            self:setSelectedCursel(nil, selectId, nil, true)
            cc.Director:getInstance():popScene()
        end)
        cc.Director:getInstance():pushScene(scene)
        return
    elseif goodModel.ID == 16050017 or goodModel.ID == 16050018 then
        -- 公会玄石
        local isOpen, retInfo = NetworkResData:modulePlayerIsOpen(ModuleSub.eGuild)
        if not isOpen then
            ui.showFlashView({parent = self, text = retInfo.openMessage,})
            return
        end
        if NetworkResData:getPlayerInfo().GuildId == EMPTY_ENTITY_ID then
            ui.showFlashView{parent = self, text = TR("请先加入一个公会")}
            return
        end
        game.replaceScene(require("Guild.GuildHomeScene").new({showSubModule = "contribute"}), "CCTransitionShrinkGrow", 0.2)
        return
    elseif goodModel.ID == 16050112 then  --公会改名卡
        self:onGuildChangeNameCardUse()
        return
    elseif goodModel.typeID == ResourcetypeSub.eBoxChoice then
        -- 可选择礼包特殊处理
        return self:_onChoiceBoxClicked(goods)
    elseif goodModel.typeID == ResourcetypeSub.eFashionChoice then
        return self:_onFashionBoxClicked(goods)
    elseif 16050056 == goods.GoodsModelId then -- 十连抽道具
        LoadingWait:begin()
        HttpRequest(
            "HeroRecruit",
            "Recruit",
            {40, 0},
            function(res)
                LoadingWait:ends()
                if res and res.Status == 0 then
                    self:loadData()     -- 加载数据(因为可能使用道具开出其他装备/人物等,所以重新加载所有数据)
                    self:refreshView()  -- 刷新界面
                    self:setSelectedCursel(nil, goods.Id, nil, true)
                    local resultLayer = require("Store.RecruitResultLayer").new(
                        res.Value.BaseGetGameResourceList,
                        nil,
                        nil,
                        function()
                            self:refreshView()
                        end)
                    self:addChild(resultLayer)
                end
            end)

        return
    elseif goodModel.typeID == ResourcetypeSub.eBaseVoucher or goodModel.typeID == ResourcetypeSub.eAdvancedVoucher or goodModel.typeID == ResourcetypeSub.eEnjoyableVoucher then --代金劵
        if goods.Status and goods.Status ~= 0 then --不可以直接使用
            self:onMoneyChargeClicked(goods)
            return
        end
    end

    local maxUseCount
    -- 检查是否依赖其他资源
    if goodModel.useResource and goodModel.useResource ~= "" and goodModel.useResource ~= "0" then
        local useResource = AnalysisStrResList(goodModel.useResource)

        for _, v in ipairs(useResource) do
            -- 依赖资源名字
            local name = GetResourceName(v.resourcetypeSub, v.modelId)
            -- 依赖资源拥有数量
            local haveCount
            if v.modelId > 0 then
                haveCount = NetworkResData:getGoodsCountByModelId(v.modelId)
            else
                haveCount = NetworkResData:getPlayerAttr(v.resourcetypeSub)
            end

            -- 检查依赖资源数量是否足够
            if haveCount < v.count then
                return self:onResourceNotEnough(v)
            end

            -- 依赖资源最多可使用次数
            if not maxUseCount then
                maxUseCount = math.floor(haveCount / v.count)
            else
                maxUseCount = math.min(maxUseCount, math.floor(haveCount / v.count) )
            end
        end
    end

    if goodModel.typeID == ResourcetypeSub.eBoxFixed
        or goodModel.typeID == ResourcetypeSub.eBoxOdds then

        local params = self.mParams
        local isHaveSpace, fullBag
        isHaveSpace, fullBag = checkBagSpace{
            switchType = 1,
            expantCallback = function()
                -- 加载背包数据
                self.mBagData = NetworkResData:getAllBagInfo()
                self:refreshView()
            end,
            callback = function()
                if fullBag[1] then
                    if fullBag[1] == BagType.eProps or fullBag[1] == BagType.eHeroDebris then
                        -- 学员碎片或者装备碎片背包不足时是跳转到BagScene,即“当前场景”
                        params.closeCallBack()
                        return
                    end
                end

                -- 其他情况跳转到炼化界面,关闭时应该跳回本界面
                cc.Director:getInstance():replaceScene(require("Bag.BagScene").new(params))
            end
        }
        if not isHaveSpace then
            return
        end
    end

    if goods.Num == 1 then
        self:requestUseGoods(goods, 1)
    elseif maxUseCount and maxUseCount == 1 then
        self:requestUseGoods(goods, 1)
    else
        -- 可使用多次
        -- 选择使用数量
        local layer = require("Bag.GoodsCountInputLayer").new{
            title = TR("使用物品"),
            goodsData = goods,
            maxCount = math.min(goods.Num, maxUseCount or goods.Num),
            show = {
                intro = {},
            },
            callback = function(status, num)
                if status == 0 and num > 0 then
                    self:requestUseGoods(goods, num)
                end
            end
        }
        self:addChild(layer)
    end
end

function BagScene:_onChoiceBoxClicked(data)
    require("Config.GoodsModel")

    local goods = data
    local goodModel = GoodsModel.items[goods.GoodsModelId]

    local prHeros = NetworkResData:getInFormationPrHeroModel(13)
    local outGoods = ConfigFunc:getGoodsOutData(goodModel.goodsOutputOddsCode) or {}
    for _, model in ipairs(outGoods) do
        -- 判断是否有羁绊
        if model.resourceTypeSub == ResourcetypeSub.eHero and prHeros[model.modelId] then -- 主将
            model.suggest = 1
        elseif model.resourceTypeSub == ResourcetypeSub.eHeroDebris then -- 主将碎片
            local heroID = GoodsModel.items[model.modelId].outputModelID
            if prHeros[heroID] then
                model.suggest = 1
            end
        end
        model.suggest = model.suggest or 0
    end

    table.sort(outGoods, function(a, b)
        return a.suggest > b.suggest
    end)

    local selectedCard  -- 选择的物品
    local useCount = 1
    -- 可选礼包特殊处理
    local messageBox = require("Common.MessageBoxLayer").new({
        bgImage         = "c_43.png",
        closeBtnImage   = "c_15.png",
        title           = goodModel.name,
        middleBtnTitle  = TR("确 定"),
        middleBtnCallback = function(target)
            if not selectedCard then
                return ui.showFlashView{parent = self, text = TR("请选择一个物品")}
            end
            self:requestUseChoiceBox(goods, useCount, selectedCard.data.modelId, function ()
                target:removeFromParent(true)
            end)
        end,
        DIYUiCallback   = function(target, bgSprite, bgSize)
            -- 调整按钮位置
            target.mBbtnInfoList[1].button:setPosition(bgSize.width / 2, 110)

            local tipsLabel = ui.newLabel{
                text    = TR("您可以选择其中一个物品作为奖励"),
                size    = 24,
                color   = ColorList.ccBlack,
                x       = bgSize.width / 2,
                y       = bgSize.height - 137,
            }
            bgSprite:addChild(tipsLabel)

            -- 分页数量
            local pageCnt = math.ceil(#outGoods / 8.0)

            -- 创建分页内容的函数
            local createPageContext = function(parent, pageIdx)
                for row = 1, 2 do
                    for col = 1, 4 do
                        local cardData = outGoods[(pageIdx - 1) * 8 + (row - 1) * 4 + col]
                        if cardData then
                            cardData.cardShowAttrs = {
                                CardShowAttr.eNum,
                                CardShowAttr.eName,
                                CardShowAttr.eBorder,
                                CardShowAttr.eHeroRace,
                                CardShowAttr.eZhenJueType,
                                CardShowAttr.eDebris,
                            }
                            cardData.isTouch = true
                            cardData.callFunc = function (cardNode)
                                if selectedCard and selectedCard == cardNode then
                                    Ctrl.showItemInfo(cardNode.data)
                                elseif selectedCard and selectedCard.selectedCurl and not tolua.isnull(selectedCard.selectedCurl) then
                                    selectedCard.selectedCurl:setVisible(false)
                                end
                                if not cardNode.selectedCurl or tolua.isnull(cardNode.selectedCurl) then
                                    cardNode.selectedCurl = cc.Sprite:create("c_34.png")
                                    cardNode.selectedCurl:setPosition(cc.p(cardNode:getContentSize().width / 2 , cardNode:getContentSize().height / 2))
                                    cardNode:addChild(cardNode.selectedCurl)
                                end
                                cardNode.selectedCurl:setVisible(true)

                                selectedCard = cardNode -- 设置选中的卡牌
                            end
                            local cardNode, cardInfo = createCardNode(cardData)
                            cardNode.data = cardData
                            cardNode:setPosition(65 + 115 * (col - 1), 75 + 120 * (2 - row))
                            parent:addChild(cardNode)

                            -- 显示推荐
                            if cardData.suggest == 1 then
                                local tempSprite = cc.Sprite:create("smsd_7.png")
                                tempSprite:setPosition(82, 82)
                                cardNode:addChild(tempSprite, 2)
                            end
                        end
                    end
                end
            end

            local pageView
            if pageCnt == 1 then
                pageView = cc.Node:create()
                pageView:setContentSize(cc.size(bgSize.width - 100, 300))
                pageView:setPosition(bgSize.width / 2, 165)

                if #outGoods <= 4 then
                    local xPos = (4 - #outGoods) * 115 / 2
                    pageView:setPosition(bgSize.width / 2 + xPos, 120)
                end
                createPageContext(pageView, 1)
            else
                pageView = require("Common.PageView").new{
                    pageSize       = cc.size(bgSize.width - 100, 300),
                    pageCount      = pageCnt,
                    cellHandler    = createPageContext,
                    changedHandler = function(to, from)
                    end,
                }
                pageView:setPosition(bgSize.width / 2, 140)
            end
            pageView:setAnchorPoint(cc.p(0.5, 0))
            bgSprite:addChild(pageView)

            local outModel = outGoods[1]
            local resType = outModel and outModel.resourceTypeSub and math.floor(outModel.resourceTypeSub / 100) or 0
            -- 如果打开的是碎片或者转生材料,则增加数量显示
            if outModel and goods.Num > 1 and (
                goodModel.typeID == Resourcetype.eBoxFixed
                or goodModel.typeID == Resourcetype.eBoxOdds
                or goodModel.typeID == Resourcetype.eBoxAttrCoin 
                or goodModel.typeID == ResourcetypeSub.eBoxChoice
                or goodModel.typeID == ResourcetypeSub.eFashionChoice 
                or resType == Resourcetype.eDebris 
                or resType == Resourcetype.eRebornGoods) then

                -- 获取该礼包数量
                local maxCnt = goods.Num
                useCount = 1

                -- 数量
                local height = 200

                if #outGoods > 4 then
                    -- 数量太多界面放不下，将文字隐藏后位置上移
                    tipsLabel:setVisible(false)
                    local posY = pageView:getPositionY()
                    pageView:setPositionY(posY + 30)

                    height = 165
                end

                local numberLabel = ui.newCountEditBox({
                    image     = "sc_3.png",
                    size      = cc.size(160, pageCnt > 1 and 34 or 45),
                    x         = bgSize.width / 2,
                    y         = pageCnt > 1 and height - 10 or height,
                    fontName  = _FONT_PANGWA,
                    fontSize  = 24,
                    fontColor = ColorList.ccLabelText,
                    value     = useCount,
                    minValue  = 1,
                    maxValue  = maxCnt,
                    onChange  = function(val)
                        useCount = val
                    end,
                })
                bgSprite:addChild(numberLabel)

                local function addNumber(addon)
                    useCount = useCount + addon
                    if useCount < 1 then
                        useCount = 1
                    elseif useCount > maxCnt then
                        useCount = maxCnt
                    end

                    numberLabel:setString(string.format("%.0f", math.floor(useCount)))
                end

                -- 按钮
                local btnInfo = {
                    [1] = {
                        text = "+ 10",
                        position = cc.p(bgSize.width / 2 + 125, height),
                        action = function()
                            addNumber(10)
                        end,
                    },
                    [2] = {
                        text = "- 10",
                        position = cc.p(bgSize.width / 2 - 125, height),
                        action = function()
                            addNumber(-10)
                        end,
                    },
                    [3] = {
                        text = TR("最大"),
                        position = cc.p(bgSize.width / 2 + 215, height),
                        action = function()
                            addNumber(maxCnt - useCount)
                        end,
                    },
                    [4] = {
                        text = TR("最小"),
                        position = cc.p(bgSize.width / 2 - 215, height),
                        action = function()
                            addNumber(1 - useCount)
                        end,
                    },
                }
                for _, v in ipairs(btnInfo) do
                    local btn = ui.newButton({
                        normalImage = "dwdh_14.png",
                        text        = v.text,
                        position    = v.position,
                        textColor   = ColorList.ccGold,-- cc.c3b(0xF5, 0xC5, 0x35),
                        fontName    = _FONT_PANGWA,
                        fontSize    = 28,
                        needOutLine = true,
                        clickAction = v.action,
                    })
                    bgSprite:addChild(btn, 1)
                end
            end
        end,
    })
    self:addChild(messageBox)
    return
end


function BagScene:_onFashionBoxClicked(data)
    local function useit(num)
        local layer = require("Bag.FashionChoiceLayer").new({
            outid = data.GoodsModelId,
            selectedCallback = function(layer, selectedID)
                if not selectedID then
                    return layer:removeFromParent(true)
                end
                self:requestUseChoiceBox(data, num, selectedID, function()
                    layer:removeFromParent(true)
                end)
            end,
        })
        self:addChild(layer)
    end

    local goodsModel = GoodsModel.items[data.GoodsModelId]
    local outGoods = ConfigFunc:getGoodsOutData(goodsModel.goodsOutputOddsCode) or {}

    local outModel = outGoods[1]
    if outModel
        and outModel.resourceTypeSub == ResourcetypeSub.eFashionDebris
        and data.Num > 1
      then
        local layer = require("Bag.GoodsCountInputLayer").new{
            title     = TR("使用物品"),
            goodsData = data,
            maxCount  = math.min(data.Num, maxUseCount or data.Num),
            show      = {
                intro = {},
            },
            callback = function(status, num)
                if status == 0 and num > 0 then
                    useit(num)
                end
            end
        }
        self:addChild(layer)
    else
        useit(1);
    end
end

--代金劵点击框
function BagScene:onMoneyChargeClicked(data)
    local posX
    local posY
    --时间已过期
    if data.Status == 3 then 
        ui.showFlashView({text = TR("使用时间已过期")})
        return
    end
    if data.Status == 1 or data.Status == 2 then 
        local messageBox
        messageBox = require("Common.MessageBoxLayer").new({
        bgImage = "c_43.png",
        closeBtnImage = "c_15.png",
        title = TR("提示"),
        leftBtnTitle = TR("去充值"),
        rightBtnTitle = TR("出售"),
        leftBtnCallback = function()
            game.replaceScene(require("Store.RechargeScene").new(function()
            game.replaceScene(require("Bag.BagScene").new({selectedTab = BagSceneTab.eProps}), "CCtransitionCrossFade", 0.3)
            end), "CCtransitionCrossFade", 0.3)
        end,
        rightBtnCallback = function(target)
            target:removeFromParent()
            self:onBtnSellClicked()
        end,
        returnAction = function(target)
            self:loadData(BagSceneTab.eProps)          -- 加载数据
            self:refreshView()  -- 刷新界面
            self:setSelectedCursel(nil, data.Id, nil, true)
            target:removeFromParent()
        end,
        DIYUiCallback = function(target, BgSprite, mBgSize)
            local goodsModel
            if ResourceSubIsCharge(math.floor(data.GoodsModelId / 10000)) then
                goodsModel = GoodsDjqModel.items[data.GoodsModelId]
            else
                goodsModel = GoodsModel.items[data.GoodsModelId]
            end
            --计算开始时间和结束时间
            local beginTime, endTime = getMoneyChargeTime(data)
            --持续时间
            local lastTime = endTime - NetworkResData:getCurrentTime()
            --永久可用
            local isEverUse = (endTime - beginTime) / 3600 / 24 > 100 and true or false
            local curTime = NetworkResData:getCurrentTime()
            --未到使用开始时间
            if data.Status == 2 then 
                --开始时间
                local beginTimeLabel = ui.newLabel({
                    text = string.format(TR("开始时间:%s%s"), ColorList.green, formatTimeFull(beginTime)),
                    color = ColorList.ccLabelText,
                    size = 20,
                    align = ui.TEXT_ALIGN_CENTER,
                    vAlign = ui.TEXT_VALIGN_CENTER,
                    needOutLine = true,
                })
                beginTimeLabel:align(display.CENTER, mBgSize.width / 2, mBgSize.height * 0.74)
                BgSprite:addChild(beginTimeLabel)
                --结束时间
                local endTimeLabel = ui.newLabel({
                text =  isEverUse and TR("结束时间:永久可用") or string.format(TR("结束时间:%s%s"), ColorList.green, formatTimeFull(endTime)),
                color = ColorList.ccLabelText,
                size = 20,
                align = ui.TEXT_ALIGN_CENTER,
                vAlign = ui.TEXT_VALIGN_CENTER,
                needOutLine = true,
                })
                endTimeLabel:align(display.CENTER, mBgSize.width / 2, mBgSize.height * 0.68)
                BgSprite:addChild(endTimeLabel)
                --所需充值金额
                local needChargeLabel = ui.newLabel({
                text = data.GoodsVoucherConfig.UseVoucherLimit > 0 and string.format(TR("单日充值金额达到%s%d%s可使用"), ColorList.green, data.GoodsVoucherConfig.UseVoucherLimit, ColorList.white) or TR("无需充值即可直接使用"),
                color = ColorList.ccLabelText,
                size = 20,
                align = ui.TEXT_ALIGN_CENTER,
                vAlign = ui.TEXT_VALIGN_CENTER,
                needOutLine = true,
                })
                needChargeLabel:align(display.CENTER, mBgSize.width / 2, mBgSize.height * 0.62)
                BgSprite:addChild(needChargeLabel)
                 --使用可获得提示
                local tipLabel = ui.newLabel({
                text = goodsModel.intro,
                color = ColorList.ccLabelText,
                size = 20,
                align = ui.TEXT_ALIGN_CENTER,
                vAlign = ui.TEXT_VALIGN_TOP,
                needOutLine = true,
                dimensions = cc.size(400, 0)
                })
                tipLabel:align(display.CENTER_TOP, mBgSize.width * 0.5, mBgSize.height * 0.58)
                BgSprite:addChild(tipLabel)
                --获得物品列表
                posX, posY = tipLabel:getPosition()
                posY = posY - tipLabel:getContentSize().height + mBgSize.height * 0.02
                local rewards = GoodsOutputRelation.items[goodsModel.goodsOutputOddsCode]
                local list = ccui.ListView:create()
                list:setBounceEnabled(true)
                list:setTouchEnabled(true)
                list:setContentSize(math.min(#rewards * 120, 240), 150)
                list:setAnchorPoint(cc.p(0.5, 1))
                list:setPosition(mBgSize.width / 2, posY)
                list:setDirection(ccui.ListViewDirection.horizontal)
                for k, v in pairs(rewards) do
                    local item = ccui.Widget:create()
                    item:setContentSize(cc.size(120, 130))
                    local node = require("Common.CardNode").new()
                    node:setCardData({
                        resourceTypeSub = v.outputTypeID,
                        modelId         = v.outputModelID,
                        num             = v.outputNum,
                        cardShowAttrs   = {CardShowAttr.eNum, CardShowAttr.eBorder},
                    })
                    node:setPosition(60, 68)
                    item:addChild(node)
                    list:pushBackCustomItem(item)
                end
                BgSprite:addChild(list)
            elseif data.Status == 1 then  --到了使用时间但需充值
                local lastTimeLabel = ui.newLabel({
                    text = isEverUse and TR("永久可用") or string.format(TR("过期倒计时:%s%s"), ColorList.green, formatTime(lastTime)),
                    color = ColorList.ccLabelText,
                    size = 20,
                    align = ui.TEXT_ALIGN_CENTER,
                    vAlign = ui.TEXT_VALIGN_CENTER,
                    needOutLine = true,
                })
                lastTimeLabel:align(display.CENTER, mBgSize.width / 2, mBgSize.height * 0.74)
                if lastTime > 0 and not isEverUse then 
                    schedule(lastTimeLabel, function()
                        if lastTimeLabel then 
                            if lastTime <= 0 then 
                                lastTimeLabel:setString(TR("使用时间已过期"))
                                lastTimeLabel:stopAllActions()
                            else
                                lastTime = lastTime - 1
                                lastTimeLabel:setString(string.format(TR("过期倒计时:%s%s"), ColorList.green, formatTime(lastTime)))
                            end
                        end
                    end, 1)
                end
                BgSprite:addChild(lastTimeLabel)
                --还需要充值的额度
                local needChargeLabel = ui.newLabel({
                text = "{FFFFFF}",
                color = ColorList.ccLabelText,
                size = 20,
                align = ui.TEXT_ALIGN_CENTER,
                vAlign = ui.TEXT_VALIGN_TOP,
                needOutLine = true,
                dimensions = cc.size(400, 0)
                })
                needChargeLabel:align(display.CENTER_TOP, mBgSize.width / 2, mBgSize.height * 0.7)
                if data.GoodsVoucherConfig.UseVoucherLimit > 0 then 
                    if data.GoodsVoucherConfig.UseVoucherLimit > NetworkResData:getTodayChargeMoney() then 
                        needChargeLabel:setString(string.format(TR("单日充值达到%d可使用，今日还需充值%s%d%s"), data.GoodsVoucherConfig.UseVoucherLimit, ColorList.green, data.GoodsVoucherConfig.UseVoucherLimit - NetworkResData:getTodayChargeMoney(), ColorList.white))
                    else 
                        needChargeLabel:setString(TR("当前充值金额已足够"))
                    end
                end
                BgSprite:addChild(needChargeLabel)
                --使用可获得提示
                posX, posY = needChargeLabel:getPosition()
                posY = posY - needChargeLabel:getContentSize().height - mBgSize.height * 0.02
                local tipLabel = ui.newLabel({
                text = goodsModel.intro,
                color = ColorList.ccLabelText,
                size = 20,
                align = ui.TEXT_ALIGN_CENTER,
                vAlign = ui.TEXT_VALIGN_TOP,
                needOutLine = true,
                dimensions = cc.size(400, 0)
                })
                tipLabel:align(display.CENTER_TOP, mBgSize.width * 0.5, posY)
                BgSprite:addChild(tipLabel)
                --获得物品列表
                posX, posY = tipLabel:getPosition()
                posY = posY - tipLabel:getContentSize().height + mBgSize.height * 0.02
                local rewards = GoodsOutputRelation.items[goodsModel.goodsOutputOddsCode]
                local list = ccui.ListView:create()
                list:setBounceEnabled(true)
                list:setTouchEnabled(true)
                list:setContentSize(math.min(#rewards * 120, 240), 150)
                list:setAnchorPoint(cc.p(0.5, 1))
                list:setPosition(mBgSize.width / 2, posY)
                list:setDirection(ccui.ListViewDirection.horizontal)
                for k, v in pairs(rewards) do
                    local item = ccui.Widget:create()
                    item:setContentSize(cc.size(120, 130))
                    local node = require("Common.CardNode").new()
                    node:setCardData({
                        resourceTypeSub = v.outputTypeID,
                        modelId         = v.outputModelID,
                        num             = v.outputNum,
                        cardShowAttrs   = {CardShowAttr.eNum, CardShowAttr.eBorder},
                    })
                    node:setPosition(60, 68)
                    item:addChild(node)
                    list:pushBackCustomItem(item)
                end
                BgSprite:addChild(list)
            end 
        end})
        self:addChild(messageBox)
    end
end

--公会改名卡使用
function BagScene:onGuildChangeNameCardUse()
    local nameMaxLength = PlayerConfig.items[1].playerNameMaxLength
    local nameMinLength = PlayerConfig.items[1].playerNameMinLength
    local messageBox = require("Common.MessageBoxLayer").new({
        bgImage          = "c_43.png",
        closeBtnImage    = "c_15.png",
        title            = TR("更改公会名称"),
        middleBtnTitle    = TR("确定"),
        middleBtnCallback  = function(target)
            local guildName = target.guildNameEditBox:getText()
            if string.asciilen(guildName) > PlayerConfig.items[1].playerNameMaxLength then
                ui.showFlashView{
                    parent = self,
                    text = string.format(TR("最多输入%d个字符"), nameMaxLength),
                }
                return 
            elseif string.asciilen(guildName) < PlayerConfig.items[1].playerNameMinLength then
                ui.showFlashView{
                    parent = self,
                    text = string.format(TR("至少输入%d个字符"), nameMinLength),
                }
                return
            end
            LoadingWait:begin(self)
            HttpRequest("Guild", "UpdateName", {guildName}, function(result)
                LoadingWait:ends()
                if result and result.Status == 0 then
                    ui.showFlashView{parent = self, text = TR("公会名称修改成功"),}
                    self:loadData()         
                    self:refreshView()
                    self:setSelectedCursel(nil, id, nil, true)
                end
                target:removeFromParent()
            end)
        end,
        DIYUiCallback  = function (target, bgSprite, bgSize)
            target.guildNameEditBox = ui.newEditBox{
                image   = "gh_91.png",
                size    = Ctrl.getImageSize("gh_91.png"),
                x       = bgSize.width / 2,
                y       = bgSize.height - 250,
                listener = function(event, editbox)
                    if event == "began" then -- 开始输入
                    elseif event == "changed" then  -- 输入框内容发生变化
                        local _text = editbox:getText()
                        local _trimed = string.trim(_text)
                        if _trimed ~= _text then
                            editbox:setText(_trimed)
                        end
                    elseif event == "ended" then -- 输入结束
                    elseif event == "return" then -- 从输入框返回
                    end
                end,
                fontSize = 30,
            }
            target.guildNameEditBox:setFontColor(ColorList.ccBlack)
            target.guildNameEditBox:setAnchorPoint(cc.p(0.5, 0.5))
            target.guildNameEditBox:setPlaceHolder(TR("请输入新公会名称"))
            bgSprite:addChild(target.guildNameEditBox)
        end
    })
    self:addChild(messageBox)
end

-- 点击合成
function BagScene:onBtnFuseClicked()
    local data = self.mSelectedGoodData

    if data.EquipModelId then
        local isOpen, retInfo = NetworkResData:modulePlayerIsOpen(ModuleSub.eEquipCompare)
        if not isOpen then
            return ui.showFlashView({parent = self, text = retInfo.openMessage,})
        end

        local params = self.mParams
        cc.Director:getInstance():replaceScene(require("Equipment.EquipmentScene").new{
            currLayerFlag   = EquipPageFlag.eComposePage,
            entityId        = data.Id,
            returnCallback  = function()
                params.selectedTab = BagSceneTab.eEquipment
                cc.Director:getInstance():replaceScene(
                    require("Bag.BagScene").new(params))
            end
        })
    elseif data.GoodsModelId then
        local model = GoodsModel.items[data.GoodsModelId]
        if model and (
                model.typeID == ResourcetypeSub.ePropsDebris            -- 道具碎片
                or model.typeID == ResourcetypeSub.eHeroDebris          -- 人物碎片
                or model.typeID == ResourcetypeSub.eNewZhenJueDebris    -- 妖魂碎片
                or model.typeID == ResourcetypeSub.eDemonFashionDebris) -- 神将时装碎片 
        then
            local count = GetResourceCount(model.typeID, data.GoodsModelId)
            if count >= model.maxNum then
                -- 请求合成
                self:requestUseGoods(data, model.maxNum, TR("合成"))
            else
                return ui.showFlashView{parent = self, text = string.format(TR("需要%s个%s"), model.maxNum, model.name)}
            end
        end
    elseif data.GemType then
        local isOpen, retInfo = NetworkResData:modulePlayerIsOpen(ModuleSub.eEquipCompare)
        if not isOpen then
            return ui.showFlashView({parent = self, text = retInfo.openMessage,})
        end

        local params = self.mParams
        cc.Director:getInstance():replaceScene(require("Equipment.EquipmentScene").new{
            currLayerFlag   = EquipPageFlag.eComposePage,
            entityId        = data.Id,
            returnCallback  = function()
                params.selectedTab = BagSceneTab.eGem
                cc.Director:getInstance():replaceScene(
                    require("Bag.BagScene").new(params))
            end
        })
    end
end

-- 点击一键合成（批量合成所有可合成的人物碎片）
function BagScene:onBtnQuickFuseClicked()
    local debrisList = self.mGoodsData[BagSceneTab.eHeroDebris] or {}
    local hasCanFuse = false
    for _, v in ipairs(debrisList) do
        local model = v and v.GoodsModelId and GoodsModel.items[v.GoodsModelId]
        if model and model.maxNum and model.maxNum > 0 and (v.Num or 0) >= model.maxNum then
            hasCanFuse = true
            break
        end
    end
    if not hasCanFuse then
        return ui.showFlashView({parent = self, text = TR("Không có mảnh tướng nào đủ điều kiện hợp thành!")})
    end

    local bagInfo = NetworkResData:getAllBagInfo()
    local heroBag = bagInfo and bagInfo[BagType.eHero]
    if heroBag and heroBag.Size and heroBag.Size > 0 then
        local params = self.mParams
        local isHaveSpace = checkBagSpace{
            checkBag = {BagType.eHero},
            switchType = 1,
            expantCallback = function()
                self.mBagData = NetworkResData:getAllBagInfo()
                self:refreshView()
            end,
            callback = function()
                cc.Director:getInstance():replaceScene(require("Bag.BagScene").new(params))
            end
        }
        if not isHaveSpace then
            return
        end
    end

    self:requestBatchCompoundHero()
end

-- 点击查看详情
function BagScene:onBtnDetailsClicked()
    local function cacheOK()
        local layer = require("Bag.GoodsOutViewerLayer").new{
            goodsData = clone(self.mSelectedGoodData),
            chapterList = self.mChapterList,
            battleInfo = self.mBattleInfo,
            fromScene = "BagScene"
        }
        self:addChild(layer)
    end
    self:requestBattleData(cacheOK)
end

-- 点击精炼
function BagScene:onBtnStepUpBtnClicked()
    local isOpen, retInfo = NetworkResData:modulePlayerIsOpen(ModuleSub.eTreasureStepUp)
    if not isOpen then
        return ui.showFlashView({parent = self, text = retInfo.openMessage,})
    end

    local data = self.mSelectedGoodData
    if data.TreasureModelId then
        -- 获取宝物表
        require("Config.TreasureModel")
        local model = TreasureModel.items[data.TreasureModelId]
        if model.maxStep == 0 then
            return ui.showFlashView{parent = self, text = TR("该宝物不能进阶"), }
        end
        if data.Step >= model.maxStep then
            return ui.showFlashView{parent = self, text = TR("已进阶到顶级"), }
        end
        -- 获取精炼表
        require("Config.TreasureStepRelation")
        local model = ConfigFunc:getTreasureStepItem(data.TreasureModelId, data.Step + 1)
        if model.needLV > 0 and data.Lv < model.needLV then
            return ui.showFlashView{parent = self,
                text = string.format(TR("该宝物强化到%d级才能进阶"), model.needLV) }
        end
    end
    cc.Director:getInstance():pushScene(require("Equipment.EquipmentScene").new{
        currLayerFlag   = EquipPageFlag.eExtraPage,
        entityId        = data.Id,
        returnCallback  = function()
            self:loadData(BagSceneTab.eProps)       -- 重新加载道具数据(说不定精炼消耗了道具呢)
            self:loadData(BagSceneTab.eEquipment)   -- 重新加载装备和宝物数据
            self:setSelectedCursel(nil, self.mSelectedGoodData.Id, nil, true)
            -- 刷新钻石
            self.mBgLayer:refreshPlayerAttrs({ResourcetypeSub.eDiamond, ResourcetypeSub.eGold})
            cc.Director:getInstance():popScene()
        end
    })
end

-- 升品
function BagScene:onBtnLeadUpClicked()
    local isOpen, retInfo = NetworkResData:modulePlayerIsOpen(ModuleSub.eEquipLeadUp)
    if not isOpen then
        return ui.showFlashView({parent = self, text = retInfo.openMessage,})
    end

    local data = self.mSelectedGoodData
    cc.Director:getInstance():pushScene(require("Equipment.EquipmentScene").new{
        currLayerFlag   = EquipPageFlag.eExtraPage,
        entityId        = data.Id,
        returnCallback  = function()
            self:loadData(BagSceneTab.eProps)       -- 重新加载道具数据(说不定精炼消耗了道具呢)
            self:loadData(BagSceneTab.eEquipment)   -- 重新加载装备和宝物数据
            self:setSelectedCursel(nil, self.mSelectedGoodData.Id, nil, true)
            -- 刷新钻石
            self.mBgLayer:refreshPlayerAttrs({ResourcetypeSub.eDiamond, ResourcetypeSub.eGold})
            cc.Director:getInstance():popScene()
        end
    })
end

-- 扩充背包
function BagScene:onBtnExpandBagClicked(_, btnExpandBag)
    local layer = require("Bag.BagExpandTipLayer").new{
        bagModelID = self:getBagModelID(self.mCurTab),
        successCallback = function()
            -- 加载背包数据
            self.mBagData = NetworkResData:getAllBagInfo()
            -- 刷新界面显示
            self:refreshView()

            ui.showFlashView {parent = self, text = TR("扩展背包完成") }
        end}
    self:addChild(layer)
end

-- 购买某项道具(宝箱、钥匙)
function BagScene:onResourceNotEnough(v)
    local specialBox = {
        [16020001] = 1,     -- 黄金宝箱
        [16020002] = 1,     -- 黄金钥匙
        [16020003] = 1,     -- 白银宝箱
        [16020004] = 1,     -- 白银钥匙
        [16020005] = 1,     -- 青铜宝箱
        [16020006] = 1,     -- 青铜钥匙
    }

    local function tipItNotEnough()
        -- 依赖资源名字
        local name = GetResourceName(v.resourcetypeSub, v.modelId)
        -- 数量不足，函数返回
        return ui.showFlashView{
            parent = self,
            text   = string.format(TR("%s数量不足,需%d个%s"), name, v.count, name),
        }
    end

    -- 获取VIP购买限制
    local function getNeedVipLv(goodsId)
        local needVip = -1
        local vipList = {}
        require("Config.VipBuyLimitModel")
        for _, typeList in pairs(VipBuyLimitModel.items) do
            for _, resList in pairs(typeList) do
                local goods = resList[goodsId]
                if goods then
                    table.insert(vipList, goods)
                end
            end
        end
        if table.maxn(vipList) > 0 then
            localTableSort(vipList, function(a, b) return a.LV < b.LV end)
            needVip = vipList[1].LV
        end

        return needVip
    end

    local function isResourceEnough(sellTypeId, currPrice, count)
        local number = count or 1

        local player = NetworkResData:getPlayerInfo()
        if sellTypeId == ResourcetypeSub.eDiamond then
            if  (currPrice * number) > player.Diamond then
                return false
            end
        elseif sellTypeId == ResourcetypeSub.eGold then
            if  (currPrice * number) > player.Gold then
                return false
            end
        end
        return true
    end

    -- 是否提示购买
    if specialBox[v.modelId] then
        local function onResponse(goodsList)
            for _, prop in ipairs(goodsList) do
                if prop.GoodsModelId == v.modelId then
                    require("Config.GoodsModel")
                    local goodsModel = GoodsModel.items[prop.GoodsModelId]
                    prop.GoodsModel = goodsModel

                    local castCount
                    if  prop.MaxNum < 0 then
                        castCount = -1
                    else
                        castCount = prop.MaxNum - prop.Num
                    end

                    -- 判断是否有VIP购买限制
                    local vip = getNeedVipLv(prop.GoodsModelId)
                    if vip >= 0 then
                        local palyer = NetworkResData:getPlayerInfo()
                        if palyer.Vip < vip  then
                            break
                        end
                    end

                    -- 是否可以购买
                    if castCount ~= 0 then
                        self:addChild(require("Store.GoodsPurchaseLayer").new(prop, function(count)
                            if not isResourceEnough(prop.SellTypeId, prop.CurrPrice, count) then
                                return
                            end
                            LoadingWait:begin(self)
                            HttpRequest("ShopGoods", "BuyGoods",{prop.GoodsModelId, count}, function(ret)
                                LoadingWait:ends()
                                if ret.Status == 0 then
                                    self:refreshView()
                                end
                            end)
                        end))
                    end
                    break
                end -- if prop.GoodsModelId == v.modelId then
            end -- for _, prop in ipairs(goodsList) do
        end -- onResponse
        -- 请求商品列表
        self:requestStoreGoodsList(onResponse)
    end
    tipItNotEnough()
end

--[[ 网络 ]]--

-- 使用/合成物品
function BagScene:requestUseGoods(data, count, title)
    LoadingWait:begin(self)
    HttpRequest("Goods", "GoodsUse",
        {data.Id, data.GoodsModelId, count},
        function(result)
            self:responseUseGood(result, data.Id, title)
        end)
end

-- 请求使用可选礼包
function BagScene:requestUseChoiceBox( data, cnt, selectedModelId, closeCallBack)
    LoadingWait:begin(self)
    HttpRequest("Goods", "GoodsUseForBoxChoice", {data.Id, data.GoodsModelId, selectedModelId, cnt}, function(result)
        if closeCallBack then closeCallBack() end
        self:responseUseGood(result, data.Id, nil)
    end)
end

--
function BagScene:responseUseGood(result, id, title)
    LoadingWait:ends()
    if result and result.Status == 0 then
        -- Chỉ reload tab đang xem ngay lập tức; giữ bảng cũ cho các tab khác (tránh nil ở refreshBubble) và đánh dấu stale để lazy-load khi chuyển tab
        if self.mGoodsData and self.mCurTab then
            self.mStaleTabs = self.mStaleTabs or {}
            for k in pairs(self.mGoodsData) do
                if k ~= self.mCurTab then
                    self.mStaleTabs[k] = true
                end
            end
            self.mStaleTabs[self.mCurTab] = nil
            self:loadData(self.mCurTab)
        else
            self:loadData()
        end
        self:refreshView()              -- 刷新界面
        self:setSelectedCursel(nil, id, nil, true)

        result.Value.BaseGetGameResourceList = result.Value.BaseGetGameResourceList or {{} }
        -- 删除体力和耐力
        for _, v in ipairs(result.Value.BaseGetGameResourceList or {}) do
            if v.PlayerAttr then
                local function remove()
                    for k, attr in pairs(v.PlayerAttr) do
                        if attr.ResourceTypeSub == ResourcetypeSub.eVIT
                            or attr.ResourceTypeSub == ResourcetypeSub.eSTA then

                            table.remove(v.PlayerAttr, k)
                            return true
                        end
                    end
                    return false
                end

                while remove() == true do

                end

                if table.nums(v.PlayerAttr) == 0 then
                    v.PlayerAttr = nil
                end
            end
        end

        if table.nums(result.Value.BaseGetGameResourceList[1] or {}) > 0 then
            -- 显示
            local messageBoxLayer = require("Common.MessageBoxLayer").new({
                bgImage         = "c_43.png",
                closeBtnImage   = "c_15.png",
                title           = title or TR("奖励"),
                middleBtnTitle  = TR("确定"),
            })
            self:addChild(messageBoxLayer)
            
            messageBoxLayer:showGetGameResoureList(result.Value.BaseGetGameResourceList)
        else
            ui.showFlashView{parent = self, text = TR("使用成功"),}
        end
        local value = type(result) == "table" and result.Value
        local resourceList = type(value) == "table" and value.BaseGetGameResourceList
        if type(resourceList) == "table" then
            local hasPetShard = false
            for _, group in pairs(resourceList) do
                if type(group) == "table" and type(group.Goods) == "table" then
                    for _, good in pairs(group.Goods) do
                        if type(good) == "table" then
                            local modelId = good.GoodsModelId or good.ModelId
                            if type(modelId) == "string" then
                                modelId = tonumber(modelId)
                            end
                            if type(modelId) == "number" and math.floor(modelId / 10000) == 1507 then
                                hasPetShard = true
                                break
                            end
                        end
                    end
                end
                if hasPetShard then
                    break
                end
            end
            if hasPetShard then
                ui.showFlashView{parent = self, text = "Mảnh Sủng Vật đã vào Túi Sủng Vật > Mảnh Sủng Vật"}
            end
        end
        if result.Value.UsedCount and result.Value.RequestedCount and result.Value.UsedCount < result.Value.RequestedCount then
            ui.showFlashView({
                parent = self,
                text = string.format("Tối đa mở %d rương/lần (đã mở %d, số dư giữ nguyên trong túi)", result.Value.UsedCount, result.Value.UsedCount),
            })
        end
    end
end

-- 批量合成所有可合成的人物碎片
function BagScene:requestBatchCompoundHero()
    if self.mBatchCompounding then
        return
    end
    self.mBatchCompounding = true
    LoadingWait:begin(self)
    HttpRequest("Goods", "GoodsBatchCompoundHero", {}, function(result)
        self.mBatchCompounding = false
        self:responseBatchCompoundHero(result)
    end)
end

function BagScene:responseBatchCompoundHero(result)
    LoadingWait:ends()
    if result and result.Status == 0 then
        self:loadData()
        self.mLastSelectedInfo = {
            tab = BagSceneTab.eHeroDebris,
            page = 1,
            index = 1,
        }
        self:refreshView()

        local val = result.Value or {}
        local rewardList = val.BaseGetGameResourceList or {{}}
        local compoundCount = tonumber(val.CompoundCount) or 0
        local typeCount = tonumber(val.TypeCount) or 0
        local stoppedByBagFull = val.StoppedByBagFull == true

        local summaryText
        if compoundCount > 0 then
            if stoppedByBagFull then
                summaryText = string.format(TR("Đã hợp thành %d tướng (tạm dừng do Túi Tướng đã đầy)!"), compoundCount)
            elseif typeCount > 0 then
                summaryText = string.format(TR("Hợp thành nhanh thành công %d tướng (%d loại)!"), compoundCount, typeCount)
            else
                summaryText = string.format(TR("Hợp thành nhanh thành công %d tướng!"), compoundCount)
            end
        else
            summaryText = TR("Hợp thành thành công!")
        end

        if type(rewardList[1]) == "table" and table.nums(rewardList[1]) > 0 then
            local messageBoxLayer = require("Common.MessageBoxLayer").new({
                bgImage         = "c_43.png",
                closeBtnImage   = "c_15.png",
                title           = TR("H.Thành Nhanh"),
                middleBtnTitle  = TR("确定"),
            })
            self:addChild(messageBoxLayer)
            messageBoxLayer:showGetGameResoureList(rewardList, summaryText)
        end

        ui.showFlashView({parent = self, text = summaryText})
    end
end

-- 请求商品列表
function BagScene:requestStoreGoodsList(response)
    LoadingWait:begin(self)
    HttpRequest("ShopGoods", "ShopGoodsList", nil, function(ret)
        LoadingWait:ends()
        if ret.Status == 0 then
            response(ret.Value)
        end
    end)
end

-- 出售物品
function BagScene:requestSellGood(data, count, isWarfareSpirit)
    LoadingWait:begin(self)

    if isWarfareSpirit then
        local sellCount = math.max(1, tonumber(count) or 1)
        HttpRequest("Warfarespirit", "SpiritSell",
            {{data.Id}, sellCount},
            function(result)
                -- Universal Stack: HttpClient already merged Avatar.WarfarespiritInfo (partial decrement / Num<=0 delete)
                self:responseSellGood(result, data.Id)
            end)
    else
        HttpRequest("Goods",  "GoodsSell",
            {data.Id, data.GoodsModelId, count},
            function(result)
                self:responseSellGood(result, data.Id)
            end)
    end
end

function BagScene:responseSellGood(result, id)
    LoadingWait:ends()
    if result and result.Status == 0 then
        result.Value = result.Value or {}
        result.Value.BaseGetGameResourceList = result.Value.BaseGetGameResourceList or {{}}
        if table.nums(result.Value.BaseGetGameResourceList[1] or {}) > 0 then
            ShowRewardGoods(result.Value.BaseGetGameResourceList)
        end
        self:loadData(BagSceneTab.eProps)          -- 加载数据
        self:loadData(BagSceneTab.eHeroDebris)     -- 加载数据
        self:loadData(BagSceneTab.eGem)
        self:loadData(BagSceneTab.eWarfareSpirit)
        self:loadData(BagSceneTab.eWarfareArms)
        self:loadData(BagSceneTab.eZhenJue)
        self:loadData(BagSceneTab.eZhenJueDebris)
        self:refreshView()  -- 刷新界面

        self:setSelectedCursel(nil, id, nil, true)
    end
end

-- 请求战役信息
function BagScene:requestBattleData(callBack)
    local inited = BattleDataCache:init()
    if inited then
        local charpterList = BattleDataCache:readChapterList()
        if charpterList then
            self.mChapterList = clone(charpterList)
            self.mBattleInfo = BattleDataCache:readBattleInfo()
            -- 调用callBack函数
            return callBack and callBack()
        end
    end
    LoadingWait:begin(self)
    HttpRequest("Battle", "GetBattleInfo", {1, 1}, function(result)
        self:responseBattleData(result, callBack)
    end)
end

function BagScene:responseBattleData(result, callBack)
    LoadingWait:ends()
    if result and result.Status == 0 and type(result.Value) == "table" then
        local battleInfo = type(result.Value.BattleInfo) == "table" and result.Value.BattleInfo or {}
        local chapterList = type(result.Value.ChapterList) == "table" and result.Value.ChapterList or {}
        -- 缓存数据
        BattleDataCache:writeBattleInfo(battleInfo)
        BattleDataCache:writeChapterList(chapterList)

        self.mBattleInfo = clone(battleInfo)
        self.mChapterList = clone(chapterList)

        -- 调用callBac函数
        return callBack and callBack()
    end
end

return BagScene
