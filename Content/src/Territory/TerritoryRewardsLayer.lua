--[[
-- 文件名：TerritoryRewardsLayer.lua
-- 描述：领地奖励预览页面
-- 创建人：杨科
-- 创建时间：2015.05.25
--]]

local TerritoryRewardsLayer = class("TerritoryRewardsLayer", function()
local layer = cc.Layer:create()
local function onNodeEvent(event)
if ("enterTransitionFinish" == event) and (layer.onEnterTransitionFinish) then
    layer:onEnterTransitionFinish()
end
end
layer:registerScriptHandler(onNodeEvent)

return layer
end)

--[[
<params>:
{
<size>:             页面尺寸
[data]:
{
<nodeID>:       节点ID
}
}
--]]
function TerritoryRewardsLayer:ctor(params)
    self.mSize = params.size
    self.mData = params.data
    self:setContentSize(params.size)

    self:createUI(params)
end


function TerritoryRewardsLayer:createUI(params)
    self.mListView = self:createListView(params.size)
    self.mListView:setAnchorPoint(cc.p(0, 0))
    self.mListView:setPosition(0, 0)
    self:addChild(self.mListView)
end

function TerritoryRewardsLayer:onEnterTransitionFinish()
    if not self.mOnEnterTransitionFinish then
        self.mOnEnterTransitionFinish = true

        if self.mData then
            -- 首通奖励内容
            self:createFirstRewardsItem(self.mData.nodeID)

            -- 巡逻奖励内容
            self:createMayorRewardsItem(self.mData.nodeID)
        end
    end
end

local itemImage = "ldzt_4.png"
local itemSize = ui.getImageSize(itemImage)

-- 创建首通奖励内容条目
function TerritoryRewardsLayer:createFirstRewardsItem(id)
    local dataHelper = require("Territory.TerritoryDataHelper")
    local rewards = dataHelper:getFirstRewards(id) or {}


    local status, isFire = dataHelper:getNodeStatus(id)
    if status == dataHelper.eBossHave then
        self:createRewardsItem(TR("首通\n奖励"), rewards)
    else
    --如果该领地已经占领,显示为固定奖励,完成奖励的人物碎片
    local rewards = {}
    for i, v in ipairs(dataHelper:getDropRelation(id) or {}) do
        for i, v in ipairs(v.dropResource) do
            --只显示人物碎片
            if v.resourcetypeSub == ResourcetypeSub.eHeroDebris then
                table.insert(rewards, v)
            end
        end
    end
    self:createRewardsItem(TR("固定\n奖励"), rewards)
end
end

-- 创建巡逻奖励内容条目
function TerritoryRewardsLayer:createMayorRewardsItem(id)
    local dataHelper = require("Territory.TerritoryDataHelper")
    local rewards = {}
    for i, v in ipairs(dataHelper:getDropRelation(id) or {}) do

        local status, isFire = dataHelper:getNodeStatus(id)
        if status == dataHelper.eBossHave then
            for i, v in ipairs(v.dropResource) do
                table.insert(rewards, v)
            end
        else
        --如果该领地已经占领,不显示人物碎片的奖励
        for i, v in ipairs(v.dropResource) do
            if v.resourcetypeSub ~= ResourcetypeSub.eHeroDebris then
                table.insert(rewards, v)
            end
        end
    end
end

self:createRewardsItem(TR("完成\n奖励"), rewards)
end

function TerritoryRewardsLayer:createRewardsItem(text, rewards)
    local item = ccui.Widget:create()
    item:setContentSize(itemSize)
    self.mListView:pushBackCustomItem(item)

    local bgnSprite = cc.Sprite:create(itemImage)
    bgnSprite:setAnchorPoint(cc.p(0, 0))
    item:addChild(bgnSprite)

    local tmpLabel = ui.newLabel{
    text        = text,
    color       = ColorList.ccGold,
    font        = _FONT_PANGWA,
    size        = 32,
    x           = 65,
    y           = itemSize.height / 2 + 5,
    needOutLine = true,
    }
    item:addChild(tmpLabel)

    local rewardsList = self:createRewardsList(cc.size(itemSize.width - 150, itemSize.height), rewards)
    rewardsList:setAnchorPoint(cc.p(1, 0))
    rewardsList:setPosition(itemSize.width - 15, 0)
    item:addChild(rewardsList)
end

-- 创建奖励列表
function TerritoryRewardsLayer:createRewardsList(size, rewards)
    local listView = ccui.ListView:create()
    listView:setContentSize(size)
    listView:setDirection(ccui.ScrollViewDir.horizontal)

    for i, v in ipairs(rewards) do
        local cellSize = cc.size(110, 150)
        local cell = ccui.Layout:create()
        cell:setContentSize(cellSize)

        local v = clone(v)

        v.cardShowAttrs = {
        CardShowAttr.eBorder,
        CardShowAttr.eName,
        CardShowAttr.eDebris,
        CardShowAttr.eNum,
        }
        v.num = v.count
        v.isTouch = true
        v.resourceTypeSub = v.resourcetypeSub or v.resourceTypeSub
        local card = createCardNode(v)
        cell:addChild(card)
        card:setPosition(cc.p(cellSize.width / 2, cellSize.height / 2 + 15))

        listView:pushBackCustomItem(cell)
    end

    listView:setBounceEnabled(#rewards >= 4 and true or false)

    return listView
end

function TerritoryRewardsLayer:createListView(viewSize)
    local list = ccui.ListView:create()
    list:setTouchEnabled(false)
    list:setContentSize(viewSize)
    list:setItemsMargin(10)

    return list
end

return TerritoryRewardsLayer
