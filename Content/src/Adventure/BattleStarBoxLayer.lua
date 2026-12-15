--[[
    文件名：BattleStarBoxLayer.lua
	描述：宝箱奖励预览页面
	创建人：shuaixitao
	创建时间：2014.04.11
-- ]]

local CardNode = require("Common.CardNode")

local BattleStarBoxLayer = class("BattleStarBoxLayer", function()
    return require("Common.ModalColorLayer").new({
        bgImage = "c_43.png",
        title = TR("宝  箱")
    })
end)

function BattleStarBoxLayer:ctor(aBoxData, cbDrawBox, isRoadBox, roadBoxResource, isNightmare)
    self.mBoxRewardList = {}
    self.mParentLayer = self.mBgSprite
    self.mDrawBoxCallback = cbDrawBox
    self.mIsNightmare = isNightmare
    self.width = self.mBgSprite:getContentSize().width
    self.height = self.mBgSprite:getContentSize().height
    
    if not isRoadBox then 
        self:initBoxPropsData(aBoxData.boxId)
    else
        self.mBoxRewardList = roadBoxResource
    end
    
    local hintStr = TR("通关可领取以下奖励")
    if not isRoadBox then 
        hintStr = string.format(TR("达到%d{%s}可以领取"), aBoxData.needStar, "c_30.png")
    end
    local labelTitle = ui.newLabel({
        text = hintStr,
        size = (26),
        x = 1,
        y =1,
        font = _FONT_TITLE,
        color = ColorList.ccBlack,
        align = ui.TEXT_ALIGN_CENTER,
    })
    labelTitle:setPosition(cc.p(self.width * 0.5, self.height * 0.681))
    self.mParentLayer:addChild(labelTitle)

    local btnText = TR("立即领取")
    local btnImage = "c_7.png"
    if isRoadBox then

    else 
        if aBoxData.isDrawBox == true then
            btnText = TR("已经领取")
            btnImage = "c_7.png"
        end
    end
    self.mBtnGetReward = ui.newButton({
        normalImage = "c_7.png",
        text = TR("关闭"),
        fontSize = 23,
        position = cc.p(self.width * 0.5, self.height * 0.244),
        textColor = ColorList.ccWhite,
        outlineColor = ColorList.ccOutline,
        clickAction = function()
            self:removeFromParent()
        end
    })

    self.mParentLayer:addChild(self.mBtnGetReward)

    self:createCardsView()
end
 
--- 创建宝箱卡牌奖励的列表
function BattleStarBoxLayer:createCardsView()

    self.mListView = ccui.ListView:create()
    -- set list view ex direction horizontal
    self.mListView:setDirection(ccui.ScrollViewDir.horizontal)
    self.mListView:setBounceEnabled(true)
    self.mListView:setContentSize(cc.size(400, 150))
    self.mListView:setPosition(cc.p(85, 195))
    self.mParentLayer:addChild(self.mListView)

    local itemCount = table.maxn(self.mBoxRewardList or {})
    local totalW = math.min(400, itemCount * 100 + math.max(0, itemCount - 1) * 6)
    self.mListView:setContentSize(cc.size(totalW, 150))
    self.mListView:setPosition(cc.p((self.width - totalW) * 0.5, 195))
    for i = 1, itemCount do
        local data = self.mBoxRewardList[i]
        local lvItem = ccui.Layout:create()
        lvItem:setContentSize(cc.size(100, 115))
        -- 创建卡牌
        local tempCard = CardNode.new({isBigCard = false, isChartlet = true, isTouchEnabled = false,nameOutlineColor = ColorList.ccOutline})
        tempCard:setCardData({modelId = data.modelId, resourceTypeSub = data.resourcetypeSub, num = data.count,
            cardShowAttrs = {CardShowAttr.eNum, CardShowAttr.eName, CardShowAttr.eBorder}})
        tempCard:setPosition(cc.p(50, 57.5))
        lvItem:addChild(tempCard)

        self.mListView:pushBackCustomItem(lvItem)
    end
    self.mListView:setItemsMargin(6)
end

function BattleStarBoxLayer:initBoxPropsData(boxId)
    local outputResource = self.mIsNightmare and NightmareChapterBoxRelation.items[boxId].outputResource or BattleChapterBoxRelation.items[boxId].outputResource

    self.mBoxRewardList = AnalysisStrResList(outputResource)
end

return  BattleStarBoxLayer

