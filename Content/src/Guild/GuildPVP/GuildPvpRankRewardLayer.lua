--[[
    文件名: GuildPvpRankRewardLayer.lua
    描述：公会跨服战排名奖励预览
    创建人：yuechunlin
    创建时间：2017.04.21
-- ]]

local GuildPvpRankRewardLayer = class("GuildPvpRankRewardLayer", function ( ... )
    local layer = require("Common.ModalColorLayer").new({
        bgImage         = "c_43.png",
        closeBtnImage   = "c_15.png",
        title           = TR("排名奖励"),
        onCloseCallback = function ( layer )
            layer:runAction(cc.FadeTo:create(0.1, 0))
            layer:runAction(cc.Sequence:create(cc.ScaleTo:create(0.1, 1.2), cc.RemoveSelf:create()))
        end
    })
    layer:setOpacity(0)
    layer:setScale(1.2)
    layer:setLocalZOrder(10)

    layer:runAction(cc.Spawn:create(cc.ScaleTo:create(0.1, 1.0), cc.FadeTo:create(0.1, 180)))
    return layer
end)

function GuildPvpRankRewardLayer:ctor( ... )
    local listViewSize = cc.size(self.mBgSize.width * 0.78,self.mBgSize.height * 0.6)
    local cellSize = cc.size(listViewSize.width,120)
    local rewardListView = ccui.ListView:create()
    rewardListView:setDirection(ccui.ScrollViewDir.vertical)
    rewardListView:setBounceEnabled(true)
    rewardListView:setItemsMargin(5)
    rewardListView:setContentSize(listViewSize)
    rewardListView:setPosition(cc.p(self.mBgSize.width * 0.11,self.mBgSize.height * 0.15))
    self.mBgSprite:addChild(rewardListView)

    local function cellForList( data )
        local layout = ccui.Layout:create()
        layout:setBackGroundImage("c_42.png")
        layout:setBackGroundImageScale9Enabled(true)
        layout:setContentSize(cellSize)

        local rankBgSprite = ui.newSprite("c_60.png")
        rankBgSprite:setScale(0.7)
        rankBgSprite:setPosition(cc.p(90, 60))
        layout:addChild(rankBgSprite)

        local tempStr =  (data.rankMax == data.rankMin and string.format(TR("第%d名"), data.rankMax) 
            or (data.rankMin .. "~" .. data.rankMax .. TR("名")))

        local rankLabel = ui.newLabel({
            text        = tempStr,
            size        = 24,
            font        = _FONT_BUTTON,
            color       = ColorList.ccGold,
            outlineColor = ColorList.ccOutline,
            outlineSize = 2,
            needOutLine = true,
        })
        rankLabel:setPosition(cc.p(75,60))
        layout:addChild(rankLabel)

        local tempListview = ccui.ListView:create()
        tempListview:setDirection(ccui.ScrollViewDir.horizontal)
        tempListview:setBounceEnabled(true)
        tempListview:setItemsMargin(5)
        tempListview:setContentSize(cc.size(285,120))
        tempListview:setPosition(cc.p(125,10))
        tempListview:setPropagateTouchEvents(true)
        layout:addChild(tempListview)

        for i,v in ipairs(AnalysisStrResList(data.reward)) do
            local tempCard = createCardNode({
                isBigCard       = false,
                isTouch         = true,
                resourceTypeSub = v.resourcetypeSub,
                modelId         = v.modelId,
                num             = v.count,
                cardShowAttrs   = {CardShowAttr.eName, CardShowAttr.eNum, CardShowAttr.eBorder}
            })
            tempCard:setScale(0.8)
            tempListview:pushBackCustomItem(tempCard)
         end
         return layout
    end

    local tempTable = {}
    for k, v in pairs(GuildWarfareRankRelation.items) do
        local _,tempV = next(v)
        table.insert(tempTable, tempV)
    end
    table.sort(tempTable, function ( l, r )
        return l.rankMin < r.rankMin
    end)

    for _, v in ipairs(tempTable) do
        local tempItem = cellForList(v)
        if not tolua.isnull(tempItem) then
            rewardListView:pushBackCustomItem(tempItem)
        end
    end
end

return GuildPvpRankRewardLayer