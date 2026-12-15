--[[
-- 文件名：TimedEquipRankLayer.lua
-- 描述：限时神兵->排名奖励
-- 创建人：杨科
-- 创建时间：2015.06.4
--]]

local TimedEquipRankLayer = class("TimedEquipRankLayer",function(params)
params = params or {}

return require("Common.ModalColorLayer").new{
bgImage         = "xshd_56.png",
closeBtnPos     = cc.p(500, 430),
onCloseCallback = function(self)
if self.onCloseCallback then
    self.onCloseCallback(self)
else
self:removeFromParent()
end
end,
isEnterAction   = true,
enterActionFunc = function (self )
if self.onEnterTransitionFinish then
    self:onEnterTransitionFinish()
end
end
}
end)

--[[
params:
{
myRank:我的排名
myIntegral:我的积分
rankList:排名列表
{
{
rank,
name,
score,
rewards,
}
}
}
--]]
function TimedEquipRankLayer:ctor(params)
    self.mParams = params

    local bgSize = self.mBgSize

    local itemSize = ui.getImageSize("xshd_53.png")

    self.mListView = ccui.ListView:create()
    self.mListView:setBounceEnabled(true)
    self.mListView:setDirection(ccui.ScrollViewDir.vertical)
    self.mListView:setContentSize(itemSize.width, bgSize.height - 70)
    self.mListView:setAnchorPoint(cc.p(0.5, 0))
    self.mListView:setPosition(bgSize.width / 2, 60)
    self.mListView:setItemsMargin(5)
    self.mBgSprite:addChild(self.mListView)

    local myRankLabel = ui.newLabel{
    text = TR("我的排名:") .. (params.myRank == 0 and TR("无") or tostring(params.myRank)),
    font = _FONT_PANGWA,
    needOutLine = true,
    x = 15,
    y = 35,
    }
    myRankLabel:setScaleX(0.9)
    myRankLabel:setAnchorPoint(cc.p(0, 0.5))
    self.mBgSprite:addChild(myRankLabel)

    local myScoreLabel = ui.newLabel{
    text = TR("我的积分:") .. tostring(params.myIntegral),
    font = _FONT_PANGWA,
    needOutLine = true,
    x = 250,
    y = 35,
    }
    myScoreLabel:setScaleX(0.9)
    myScoreLabel:setAnchorPoint(cc.p(0, 0.5))
    self.mBgSprite:addChild(myScoreLabel)
end

function TimedEquipRankLayer:onEnterTransitionFinish()
    if not self.mOnEnterTransitionFinished then
        self.mOnEnterTransitionFinished = true

        table.sort(self.mParams.rankList, function(a, b)
        return a.rank < b.rank
    end)

    for i, v in ipairs(self.mParams.rankList) do
        local item = self:createRewardsItem(v.rank, v.name, v.score, v.rewards or {})
        self.mListView:pushBackCustomItem(item)
    end
    -- 置于顶端
    self.mListView:forceDoLayout()
    self.mListView:jumpToTop()
end
end

-- 创建一个排名对应的奖励列表
function TimedEquipRankLayer:createRewardsItem(rank, name, score, rewards)
    local rankImg = {
    [1] = "xshd_55.png",
    [2] = "xshd_54.png",
    [3] = "xshd_53.png",
    }

    local bgImage = rankImg[rank] or "xshd_52.png"

    local itemSize = ui.getImageSize(bgImage)
    itemSize = cc.size(itemSize.width, itemSize.height + 5)
    local item = ccui.Widget:create()
    item:setContentSize(itemSize)

    local bgnSprite = cc.Sprite:create(bgImage)
    bgnSprite:setAnchorPoint(cc.p(0.5, 0))
    bgnSprite:setPosition(itemSize.width / 2, 0)
    item:addChild(bgnSprite)

    -- 花纹
    local icon = cc.Sprite:create("dwdh_16.png")
    icon:setPosition(40, itemSize.height / 2 + 5)
    item:addChild(icon, 1)

    -- 玩家名
    local nameLabel = ui.newLabel{
    text = name,
    x = 70,
    y = itemSize.height / 2 + 20,
    needShadow = true,
    }
    nameLabel:setAnchorPoint(cc.p(0, 0.5))
    item:addChild(nameLabel, 2)

    -- 积分
    local scoreLabel = ui.newLabel{
    text = TR("积分:") .. tostring(score),
    x = 70,
    y = itemSize.height / 2 - 15,
    needShadow = true,
    }
    scoreLabel:setAnchorPoint(cc.p(0, 0.5))
    item:addChild(scoreLabel, 2)

    local rankLabel = ui.newLabel{
    text  = tostring(rank),
    font  = _FONT_PANGWA,
    color = ColorList.ccGold,
    size  = 26,
    x     = 40,
    y     = itemSize.height / 2,
    needOutLine = true,
    }
    item:addChild(rankLabel, 1)

    -- 奖励
    local list = ccui.ListView:create()
    list:setBounceEnabled(true)
    list:setDirection(ccui.ScrollViewDir.horizontal)
    list:setContentSize(cc.size(253, itemSize.height))
    list:setAnchorPoint(cc.p(0, 0.5))
    list:setPosition(200, itemSize.height / 2)
    list:setItemsMargin(5)
    item:addChild(list, 1)

    for _, v in ipairs(rewards) do
        local card = self:createCardNode(v)
        list:pushBackCustomItem(card)
    end

    return item
end

-- 创建卡牌
function TimedEquipRankLayer:createCardNode(v)
    local cellSize = cc.size(90, 120)
    local cell = ccui.Widget:create()
    cell:setContentSize(cellSize)

    local v = clone(v)

    v.cardShowAttrs = {
    CardShowAttr.eBorder,
    CardShowAttr.eName,
    CardShowAttr.eLevel,
    CardShowAttr.eDebris,
    CardShowAttr.eNum,
    }
    v.num = v.count
    v.isTouch = true
    v.resourceTypeSub = v.resourcetypeSub or v.resourceTypeSub

    local card = createCardNode(v)
    card:setScale(0.8)
    cell:addChild(card)
    card:setPosition(cc.p(cellSize.width / 2, cellSize.height / 2 + 12))

    return cell
end

return TimedEquipRankLayer
