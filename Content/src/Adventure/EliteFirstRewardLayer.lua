--[[
    文件名：EliteFirstRewardLayer.lua
	描述：精英战役首通奖励
	创建人：shuaixitao
	创建时间：2014.04.11
-- ]]

local CardNode = require("Common.CardNode")

local EliteFirstRewardLayer = class("EliteFirstRewardLayer", function()
    return require("Common.ModalColorLayer").new({
        bgImage = "c_43.png",
        title = TR("首通奖励"),
        useBgAsParent = true,
    })
end)

function EliteFirstRewardLayer:ctor(firstReward)
    self.mParentLayer = self.mBgSprite
    self.mParentSize = self.mBgSprite:getContentSize()
    self.mRewardList = firstReward

    local labelTitle = ui.newLabel({
        text = TR("首次通过可领取以下奖励"),
        size = (26),
        x = self.mParentSize.width / 2,
        y = self.mParentSize.height * 0.7,
        font = _FONT_TITLE,
        color = ColorList.ccBlack,
        --outlineColor = ColorList.ccBlack,
        align = ui.TEXT_ALIGN_CENTER,
    })
    self.mParentLayer:addChild(labelTitle)

    self.mBtnGetReward = ui.newButton({
        normalImage = "c_7.png",
        text = TR("确定"),
        fontSize = 23,
        position = cc.p(self.mParentSize.width / 2, self.mParentSize.height * 0.2),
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
function EliteFirstRewardLayer:createCardsView()

    self.mListView = ccui.ListView:create()
    self.mListView:setDirection(ccui.ScrollViewDir.horizontal)
    self.mListView:setBounceEnabled(true)
    self.mListView:setContentSize(cc.size(440, 160))
    self.mListView:setPosition(cc.p(65, 200))
    self.mParentLayer:addChild(self.mListView)

    local itemCount = table.maxn(self.mRewardList or {})
    local totalW = math.min(440, itemCount * 100 + math.max(0, itemCount - 1) * 6)
    self.mListView:setContentSize(cc.size(totalW, 160))
    self.mListView:setPosition(cc.p((self.mParentSize.width - totalW) * 0.5, 200))
    for i = 1, itemCount do
        local data = self.mRewardList[i]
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

return  EliteFirstRewardLayer

