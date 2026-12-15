--[[
    文件名：HeroPrDetailsLayer
	描述：学员羁绊详情页面
	创建人：liaoyuangang
	创建时间：2015.01.15
-- ]]

--[[
-- 参数params中个字段为：
    onCloseCallback：关闭该窗体时通知调用者的回调函数
    heroModelId: 学员模型Id
    slotId: 该学员在整容中的上阵卡槽Id，如果传入的值不是有效的上阵卡槽Id，则不会判断是否已达成羁绊
 ]]
local HeroPrDetailsLayer = class("HeroPrDetailsLayer", function(params)
    return require("Common.ModalColorLayer").new({
        bgImage = "c_36.png",
        title = TR("羁绊详情"),
        closeBtnImage = "c_15.png",
        onCloseCallback = function(self)
            if self.onCloseCallback then
                self.onCloseCallback(self)
            else
                self:removeFromParent()
            end
        end
    })
end)

--[[
-- 参数params中个字段为：
    onCloseCallback：关闭该窗体时通知调用者的回调函数
    heroModelId: 学员模型Id
    slotId: 该学员在整容中的上阵卡槽Id，如果传入的值不是有效的上阵卡槽Id，则不会判断是否已达成羁绊
 ]]
function HeroPrDetailsLayer:ctor(params)
    self.onCloseCallback = params.onCloseCallback  -- 关闭该窗体时通知调用者的回调函数
    self.mHeroModelId = params.heroModelId --
    self.mSlotId = params.slotId

    -- 重新设置基类中控件的位置
    if self.mTitleLabel then
        --
        local tempSprite = cc.Sprite:create("c_20.png")
        tempSprite:setPosition(cc.p(self.mBgSize.width / 2, self.mBgSize.height * 0.84))
        self.mBgSprite:addChild(tempSprite)

        --
        tempSprite = cc.Sprite:create("c_72.png")
        tempSprite:setPosition(cc.p(self.mBgSize.width / 2, self.mBgSize.height * 0.9))
        self.mBgSprite:addChild(tempSprite)
    end

    -- 列表中每个Cell的大小
    self.mCellSize = ui.getImageSize("c_82.png")

    self.mViewDataList = ConfigFunc:getHeroPrInfos(self.mHeroModelId)

    -- 创建显示等级礼包的列表
    self:createListView()
end

-- 列表的tableview
function HeroPrDetailsLayer:createListView()
    self.mListView = ccui.ListView:create()
    self.mListView:setDirection(ccui.ScrollViewDir.vertical)
    self.mListView:setBounceEnabled(true)
    self.mListView:setContentSize(cc.size(self.mCellSize.width, self.mBgSize.height * 0.73))
    self.mListView:setPosition(cc.p((self.mBgSize.width - self.mCellSize.width) / 2, 45))
    self.mBgSprite:addChild(self.mListView)

    --
    self:refreshList()
end

-- 重新刷新列表数据显示
function HeroPrDetailsLayer:refreshList()
    self.mListView:removeAllItems()
    self.mFirstAbleOpenIndex = nil
    for index = 1, #self.mViewDataList do
        local lvItem = ccui.Layout:create()
        lvItem:setContentSize(self.mCellSize)
        self.mListView:pushBackCustomItem(lvItem)
        --
        self:refreshListItem(index)
    end
end

-- 刷新列表中的一条记录
function HeroPrDetailsLayer:refreshListItem(index)
    if index < 1 then
        return
    end
    local lvItem = self.mListView:getItem(index - 1)
    if not lvItem then
        lvItem = ccui.Layout:create()
        lvItem:setContentSize(self.mCellSize)
        self.mListView:insertCustomItem(lvItem, index - 1)
    end
    lvItem:removeAllChildren()

    -- cell 的背景
    local cellBgSprite = cc.Sprite:create("c_82.png")
    cellBgSprite:setPosition(cc.p(self.mCellSize.width / 2, self.mCellSize.height / 2))
    lvItem:addChild(cellBgSprite)

    -- 当前cell需要显示的数据
    local tempData = self.mViewDataList[index]

    local havePr = NetworkResData:slotHavePrMember(self.mSlotId, tempData)
    local PrColor = cc.c3b(0x6C, 0x01, 0x01)        -- 羁绊点亮时的颜色
    local NotPrColor = ColorList.ccBlack -- cc.c3b(0x58, 0x50, 0x45)     -- 羁绊未点亮的颜色

    -- 羁绊的名称
    local prNameLabel = ui.newLabel({
        text = string.format("【%s】", tempData.name),
        size = 26,
        color = havePr and PrColor or NotPrColor,
        font = _FONT_DEFAULT,
        align = ui.TEXT_ALIGN_CENTER,
        valign = ui.TEXT_VALIGN_CENTER,
        x = self.mCellSize.width * 0.16,
        y = self.mCellSize.height * 0.8,
    })
    cellBgSprite:addChild(prNameLabel)

    -- 和搭配的描述
    local prIntroLabel = ui.newLabel({
        text = tempData.intro,
        size = 24,
        color = havePr and  PrColor or NotPrColor,
        font = _FONT_DEFAULT,
        align = ui.TEXT_ALIGN_CENTER,
        valign = ui.TEXT_VALIGN_CENTER,
        x = self.mCellSize.width * 0.16,
        y = self.mCellSize.height * 0.4,
    })
    prIntroLabel:setMaxLineWidth(self.mCellSize.width * 0.27)
    cellBgSprite:addChild(prIntroLabel)

    local function createLabel(str, cardNode)
        local cardSize = cardNode:getContentSize()
        local tempLabel = ui.newLabel({
            text = str,
            size = 20,
            color = ColorList.ccBlack,
            font = _FONT_DEFAULT,
            align = ui.TEXT_ALIGN_CENTER,
            valign = ui.TEXT_VALIGN_CENTER,
            x = cardSize.width / 2,
            y = -5,
        })
        tempLabel:setAnchorPoint(cc.p(0.5, 1))
        cardNode:addChild(tempLabel, CardShowAttr.eName)
    end

    -- 创建已拥有标签
    local function createPlayerHaveSprite(cardNode)
        local tempSize = cardNode:getContentSize()

        local tempSprite = ui.newSprite("dw_16.png")
        tempSprite:setAnchorPoint(cc.p(0.65, 0.65))
        tempSprite:setPosition(cc.p(tempSize.width, tempSize.height))
        cardNode:addChild(tempSprite, 100)
    end

    -- 羁绊的成员
    if (tempData.typeID == ResourcetypeSub.eHero) then     -- 学员搭配是用“,”分隔的一组模型id
        local prMemberList = ConfigFunc:getPrMember(tempData)
        local startPosX = self.mCellSize.width * 0.6 - 110 * ((#prMemberList - 1) / 2)
        for i, item in pairs(prMemberList) do
            local tempModel = item[1]
            local playerHave = false
            for _, modelId in pairs(item) do
                if NetworkResData:findHeroByModelId(modelId) then
                    tempModel = modelId
                    playerHave = true
                    break
                end
            end

            local tempCard = require("Common.CardNode").new({
                isBigCard = false,
                isTouchEnabled = true,
                onClickCallback = function(cardNode, data)
                    local tempLayer = require("Hero.HeroInforLayer").new({modelId = tempModel})
                    self:addChild(tempLayer)
                end,
            })
            tempCard:setPosition(cc.p(startPosX + (i - 1) * 110, self.mCellSize.height * 0.6))
            lvItem:addChild(tempCard)
            tempCard:setHero({HeroModelId = tempModel}, {CardShowAttr.eBorder, CardShowAttr.eName})
            if playerHave then
                -- 已达成的需要溜边
                createPlayerHaveSprite(tempCard)
            end
        end
    else    -- 装备和宝物，只有一个装备或宝物的模型Id
        local prMemberList = ConfigFunc:getPrMember(tempData)
        local memberList = prMemberList[1]

        if ResourceSubIsEquip(tempData.typeID) then
            local tempModel = memberList[1]
            local playerHave = false
            for _, item in pairs(memberList) do
                if NetworkResData:findEquipByModelId(item) then
                    tempModel = item
                    playerHave = true
                    break
                end
            end
            local tempCard = require("Common.CardNode").new({
                isBigCard = false,
                isTouchEnabled = true,
                onClickCallback = function(cardNode, data)
                    local tempLayer = require("Equipment.EquipmentInfoLayer").new({type= Resourcetype.eEquipment, modelId = tempModel})
                    self:addChild(tempLayer)
                end,
            })
            tempCard:setPosition(cc.p(self.mCellSize.width * 0.6, self.mCellSize.height * 0.6))
            lvItem:addChild(tempCard)
            tempCard:setEquipment({EquipModelId = tempModel}, {CardShowAttr.eBorder, CardShowAttr.eName})

            if playerHave then
                createPlayerHaveSprite(tempCard)
            end
        elseif ResourceSubIsTreasure(tempData.typeID) then
            local tempModel = memberList[1]
            local playerHave = false
            for _, item in pairs(memberList) do
                if NetworkResData:findTreasureByModelId(item) then
                    tempModel = item
                    playerHave = true
                    break
                end
            end
            local tempCard = require("Common.CardNode").new({
                isBigCard = false,
                isTouchEnabled = true,
                onClickCallback = function(cardNode, data)
                    local tempLayer = require("Equipment.EquipmentInfoLayer").new({type= Resourcetype.eTreasure, modelId = tempModel})
                    self:addChild(tempLayer)
                end,
            })
            tempCard:setPosition(cc.p(self.mCellSize.width * 0.6, self.mCellSize.height * 0.6))
            lvItem:addChild(tempCard)
            tempCard:setTreasure({TreasureModelId = tempModel}, {CardShowAttr.eBorder, CardShowAttr.eName})

            if playerHave then
                createPlayerHaveSprite(tempCard)
            end
        end
    end
end


return HeroPrDetailsLayer