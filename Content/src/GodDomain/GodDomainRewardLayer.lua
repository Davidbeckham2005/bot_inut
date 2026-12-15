--[[
    文件名：GodDomainRewardLayer.lua
    描述：神域争霸奖励Layer
    创建人：yuechunlin
    创建时间：2017.01.09
-- ]]

local GodDomainRewardLayer = class("GodDomainRewardLayer", function(params)
    return require("Common.ModalColorLayer").new({
        bgImage         = "c_181.png",
        bgSize          = cc.size(773, 515),
        title           = TR("排名奖励"),
    })
end)

function GodDomainRewardLayer:ctor(params)
    -- 展示奖励
    self:showReward()
end

function GodDomainRewardLayer:showReward()
    -- 背景图
    local mountainSprite = cc.Sprite:create(getRandomSeasonImage())
    mountainSprite:setPosition(self.mBgSize.width / 2, self.mBgSize.height)
    self.mBgSprite:addChild(mountainSprite)

    local tmpSprite = cc.Sprite:create("c_20.png")
    tmpSprite:setPosition(self.mBgSize.width / 2, self.mBgSize.height - 40)
    self.mBgSprite:addChild(tmpSprite)
    
    -- 创建ListView列表
    local listView = ccui.ListView:create()
    listView:setDirection(ccui.ScrollViewDir.vertical)
    listView:setContentSize(cc.size(self.mBgSize.width * 0.95, 430))
    listView:setGravity(ccui.ListViewGravity.centerVertical)
    listView:setBounceEnabled(true)
    listView:setItemsMargin(5)
    listView:setPosition(cc.p(self.mBgSize.width * 0.025, 15))
    self.mBgSprite:addChild(listView)

    local itemCount = GoddomainPointrankRelation.items_count
    local minrank = 1
    for i = 1, itemCount do
        local _, tempV = next(GoddomainPointrankRelation.items[minrank])

        local config = {
            index       = i,
            resListStr  = tempV.reward,
            minrank     = minrank,
            maxrank     = tempV.rankMax
        }
        listView:pushBackCustomItem(self:createRewardView(config))
        minrank = tempV.rankMax + 1
    end
end

function GodDomainRewardLayer:createRewardView(config)
    local itemCount = config.index
    local resListStr = config.resListStr
    local minrank = config.minrank
    local maxrank = config.maxrank
    
    local custom_item = ccui.Layout:create()
    
    local cellSize = cc.size(self.mBgSize.width * 0.95, 150)
    custom_item:setContentSize(cellSize)

    local bgList = {"jd_9.png", "jd_10.png", "jd_11.png"}

    local cellBgSprite = ui.newScale9Sprite(bgList[itemCount] or "c_80.png")
    cellBgSprite:setPreferredSize(cellSize)
    cellBgSprite:setPosition(cc.p(cellSize.width / 2,cellSize.height / 2))
    custom_item:addChild(cellBgSprite)

    local rankBgSprite = ui.newSprite("c_60.png")
    rankBgSprite:setScale(0.7)
    rankBgSprite:setPosition(cc.p(100, cellSize.height / 2))
    custom_item:addChild(rankBgSprite)

    local formatStr = (minrank == maxrank) and TR("第%d名") or TR("%d~%d名")
    --下面排名
    local rankLabel = ui.newLabel({
        text        = string.format(formatStr, minrank, maxrank),
        color       = ColorList.ccGold,
        font        = _FONT_PANGWA,
        size        = 26,
        needOutLine = true,
    })
    rankLabel:setPosition(cc.p(85, cellSize.height / 2))
    custom_item:addChild(rankLabel)

    -- 奖励列表
    local listView = ccui.ListView:create()
    listView:setDirection(ccui.ScrollViewDir.horizontal)
    listView:setBounceEnabled(true)
    listView:setGravity(ccui.ListViewGravity.centerVertical)
    listView:setContentSize(cc.size(500, cellSize.height))
    listView:setChildrenActionType(ui.LISTVIEW_ACTION_NONE)
    listView:setAnchorPoint(cc.p(0, 0))
    listView:setPosition(180, 0)
    listView:setPropagateTouchEvents(true)
    custom_item:addChild(listView)

    for i,v in ipairs(AnalysisStrResList(resListStr)) do
        local item_layout = ccui.Layout:create()
        item_layout:setContentSize(120, cellSize.height)

        local tempCardNode = createCardNode({
            resourceTypeSub = v.resourcetypeSub,
            modelId         = v.modelId,
            num             = v.count,
            cardShowAttrs   = {CardShowAttr.eBorder, CardShowAttr.eName, CardShowAttr.eNum},
            isTouch         = true,
        })
        tempCardNode:setPosition(cc.p(120 / 2, cellSize.height * 0.62))
        item_layout:addChild(tempCardNode)

        listView:pushBackCustomItem(item_layout)
    end
    return custom_item
end

return GodDomainRewardLayer