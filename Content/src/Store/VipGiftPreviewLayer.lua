--[[
    文件名：VipGiftPreviewLayer.lua
	描述：vip礼包预览页面
	创建人：shuaixitao
	创建时间：2014.07.07
-- ]]

local VipGiftPreviewLayer = class("VipGiftPreviewLayer", function()
    return CCLayerExtend.extend(require("Common.ModalColorLayer").new({
        bgImage = "c_64.png",
        title  = TR("礼包预览")
    }))
end)

function VipGiftPreviewLayer:ctor(vipLv, vipModelId)
    self:registerScriptHandler(function(event)
        if "enter" == event then
        elseif "exit" == event then
        elseif "enterTransitionFinish" == event then
            self:onEnterTransitionFinish()
        elseif "exitTransitionStart" == event then
        end
    end)
    self.mParentLayer = self.mBgSprite
    self.width = self.mBgSprite:getContentSize().width
    self.height = self.mBgSprite:getContentSize().height
    self.mVipModelId = vipModelId
    self.mOutGoodsList = GoodsOutputRelation.items[self.mVipModelId] or {}


    -- Vip11~20以及以上显示为SVIP1~10
    local fmt
    if vipLv >= SUPER_VIP_LEVEL then
        fmt = TR("超级会员%d 尊贵礼包包含以下物品")
        vipLv = vipLv - SUPER_VIP_LEVEL + 1
    else
        fmt = TR("会员%d 尊贵礼包包含以下物品")
    end
    local titleLabel = ui.newLabel({
        text = string.format(fmt, vipLv),
        x = self.width * 0.5,
        y =  self.height * 0.812,
        font = _FONT_TITLE,
        size = 24,
        align = ui.TEXT_ALIGN_CENTER,
        valign = ui.TEXT_ALIGN_TOP,
        --dimensions = cc.size(300,240),
        color = ColorList.ccWhite,
        needOutLine = true,
        outlineColor = ColorList.ccOutline,
    })
    self.mParentLayer:addChild(titleLabel)

    self:createListView()
end

function VipGiftPreviewLayer:onEnterTransitionFinish()
    self:refreshListView()
end

function VipGiftPreviewLayer:createListView()
    print("createListView beg")
    self.mListView = ccui.ListView:create()
    self.mListView:setDirection(ccui.ScrollViewDir.vertical)
    self.mListView:setBounceEnabled(true)
    self.mListView:setContentSize(cc.size(500, 450))
    self.mListView:setPosition(cc.p(self.width * 0.119, self.height * 0.066))
    self.mParentLayer:addChild(self.mListView)
    self.mListView:setItemsMargin(2.5)
    print("createListView end")
end

function VipGiftPreviewLayer:refreshListView()

    print("refreshListView Beg")
    if not self.mListView then
        print("NOT ListView, return ")
        return
    end
    self.mListView:removeAllItems()

    print(#self.mOutGoodsList)
    for i = 1, table.maxn(self.mOutGoodsList) do
        local lvItem = ccui.Layout:create()
        lvItem:setContentSize(cc.size(500, 130))
        local item = self.mOutGoodsList[i]

        local separator = cc.Scale9Sprite:create("c_40.png")
        separator:setPreferredSize(cc.size(500, 4))
        separator:setPosition(cc.p(250, 3))
        lvItem:addChild(separator)

        local goodsCard = require("Common.CardNode").new({
            isBigCard = false,
            isTouchEnabled = false,
            nameOutlineColor = ColorList.ccOutline})
        goodsCard:setCardData({modelId = item.outputModelID, resourceTypeSub = item.outputTypeID, num = item.outputNum,
            cardShowAttrs = {CardShowAttr.eBorder, CardShowAttr.eNum, CardShowAttr.eName}})
        goodsCard:setPosition(75, 75)
        lvItem:addChild(goodsCard)
        local intro = self:getResourceIntro(item.outputTypeID, item.outputModelID, item.outputNum)
        --道具描述
        local goodsInfoLabel = ui.newLabel({
            text = intro,
            x = 280,
            y = 80,
            font = _FONT_DEFAULT,
            size = 19,
            align = ui.TEXT_ALIGN_LEFT,
            valign = ui.TEXT_ALIGN_TOP,
            dimensions = cc.size(300,95),
            color = ColorList.ccBlack,
            --outlineColor = ColorList.ccOutline,
        })
        lvItem:addChild(goodsInfoLabel)
        self.mListView:addChild(lvItem)
    end
    print("refreshListView End")
end


function VipGiftPreviewLayer:getResourceIntro(resourceTypeSub, modelID, num)
    local resourceTypeSub = tonumber(resourceTypeSub)
    local modelID = tonumber(modelID)

    local ret = ""
    if resourceTypeSub == ResourcetypeSub.eHero then    -- "学员"
        ret = HeroModel.items[modelID] and HeroModel.items[modelID].intro

    elseif ResourceSubIsEquip(resourceTypeSub) then     -- 装备
        ret = EquipModel.items[modelID] and EquipModel.items[modelID].intro
    elseif ResourceSubIsTreasure(resourceTypeSub) then  -- 宝物
        ret = TreasureModel.items[modelID] and TreasureModel.items[modelID].intro
    elseif ResourceSubIsGoods(resourceTypeSub, true) then     -- goods
        ret = GoodsModel.items[modelID] and GoodsModel.items[modelID].intro
    elseif ResourceSubIsTresureDebris(resourceTypeSub) then    -- "宝物碎片"
        ret = TreasureDebrisModel.items[modelID] and TreasureDebrisModel.items[modelID].intro
    elseif resourceTypeSub == ResourcetypeSub.eStarSign then    -- 星宿
        ret = StarsignModel.items[modelID] and StarsignModel.items[modelID].intro
    elseif resourceTypeSub == ResourcetypeSub.eNewWraith then
        ret = NewWraithModel.items[modelID] and NewWraithModel.items[modelID].intro
    else
        if (resourceTypeSub == ResourcetypeSub.eDiamond) then
            ret = string.format(TR("可获得钻石数量:%d"), num)
        elseif resourceTypeSub == ResourcetypeSub.eGold then
            ret = string.format(TR("可获得金币数量：%d"), num)
        end
    end

    return ret
end


return VipGiftPreviewLayer
