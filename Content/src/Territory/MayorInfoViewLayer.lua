--[[
-- 文件名：MayorInfoViewLayer.lua
-- 描述：领地奖励预览页面
-- 创建人：杨科
-- 创建时间：2015.05.25
--]]

local MayorInfoViewLayer = class("MayorInfoViewLayer", function()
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
@刷新界面
MayorInfoViewLayer:refreshView(events)
--]]

--[[
<params>:
{
<size>:  页面尺寸
[data]:
{
NodeId:节点ID
HeroModelId:学员模型Id
EndDate:巡逻结束时间
EventInfo:事件列表
[
Crdate:创建时间
NodeId:节点Id
Type:事件类型(0:未掉落1:起火2:掉落10:其他玩家灭火11:主将碎片掉落)
EventId:事件Id
SerialNumber:描述序号Id
IsFire:是否是着火状态
Reward:奖励字符串
OutFireTime:灭火时间
OutFirePlayerId:灭火玩家Id
Name:灭火玩家名称
]
}
}
--]]
function MayorInfoViewLayer:ctor(params)
    self:setContentSize(params.size)
    self.mData = params.data

    self:createUI(params)
end

function MayorInfoViewLayer:createUI(params)
    -- 背景图1
    local bgnSprite = cc.Sprite:create("ldzt_2.png")
    bgnSprite:setAnchorPoint(cc.p(0.5, 1))
    bgnSprite:setPosition(params.size.width / 2, params.size.height)
    self:addChild(bgnSprite)

    local ldzt_2_size = ui.getImageSize("ldzt_2.png")
    local tmpLabel = ui.newLabel{
    text        = TR("镇守笔记"),
    font        = _FONT_PANGWA,
    size        = 26,
    color       = ColorList.ccGold,
    x           = ldzt_2_size.width / 2,
    y           = ldzt_2_size.height + 10,
    needOutLine = true,
    }
    bgnSprite:addChild(tmpLabel, 1)

    self.mEventsListView = self:createListView(cc.size(ldzt_2_size.width - 20, ldzt_2_size.height - 4))
    self.mEventsListView:setAnchorPoint(cc.p(0, 0))
    self.mEventsListView:setPosition(12, 2)
    bgnSprite:addChild(self.mEventsListView)

    -- 背景图2
    local bgnSprite = cc.Sprite:create("ldzt_3.png")
    bgnSprite:setAnchorPoint(cc.p(0.5, 0))
    bgnSprite:setPosition(params.size.width / 2, 0)
    self:addChild(bgnSprite)

    local ldzt_3_size = ui.getImageSize("ldzt_3.png")
    local tmpLabel = ui.newLabel{
    text        = TR("当前镇守累计奖励"),
    color       = ColorList.ccGold,
    font        = _FONT_PANGWA,
    size        = 26,
    x           = ldzt_3_size.width / 2,
    y           = ldzt_3_size.height + 10,
    needOutLine = true,
    }
    bgnSprite:addChild(tmpLabel, 2)

    self.mRewardsListView = self:createListView(cc.size(ldzt_3_size.width - 10, ldzt_3_size.height - 4))
    self.mRewardsListView:setAnchorPoint(cc.p(0, 0))
    self.mRewardsListView:setPosition(5, 2)
    self.mRewardsListView:setDirection(ccui.ScrollViewDir.horizontal)
    bgnSprite:addChild(self.mRewardsListView)
end

function MayorInfoViewLayer:onEnterTransitionFinish()
    if not self.mOnEnterTransitionFinish then
        self.mOnEnterTransitionFinish = true

        if self.mData then
            self:refreshView(self.mData)
        end
    end
end

function MayorInfoViewLayer:createListView(viewSize)
    local list = ccui.ListView:create()
    list:setBounceEnabled(true)
    list:setContentSize(viewSize)
    list:setItemsMargin(10)

    return list
end

-- @刷新界面
function MayorInfoViewLayer:refreshView(events)
    self.mEventsListView:removeAllChildren(true)
    pcall(require, "Config.CrusadeNodeDropDesRelation")

    local allRewards = {}
    for _, v in ipairs(events) do
        -- 时间
        local happentString = ""
        local happentDate = os.date("*t", v.Crdate)
        local severDate = NetworkResData:getServerData()

        if happentDate.year < severDate.year then
            happentString = string.format(TR("%s年前"), severDate.year - happentDate.year)
        elseif happentDate.month < severDate.month then
        happentString = string.format(TR("%s月前"), severDate.month - happentDate.month)
    elseif severDate.day - happentDate.day > 1 then
    happentString = string.format(TR("%s天前"), severDate.day - happentDate.day)
elseif severDate.day - happentDate.day == 1 then
happentString = string.format(TR("昨天%02d:%02d:%02d"), happentDate.hour, happentDate.min, happentDate.sec)
else
happentString = string.format("%02d:%02d:%02d", happentDate.hour, happentDate.min, happentDate.sec)
end
-- 创建Label
local text = string.format("{8A0604}[%s]%s", happentString, ColorList.black)

-- 事件
pcall(require, "Config.CrusadeNodeDropDesRelation")
local dropDesString = ""
local eventTypeMode = CrusadeNodeDropDesRelation and CrusadeNodeDropDesRelation.items and CrusadeNodeDropDesRelation.items[v.Type]
if eventTypeMode and eventTypeMode[v.SerialNumber] then
    dropDesString = eventTypeMode[v.SerialNumber].dropDes or ""
end
if dropDesString == "" then
    dump(v, "not dropDesString")
    if v.Type == 0 then
        dropDesString = TR("发生了什么事？")
    elseif v.Type == 1 then
    dropDesString = TR("有人纵火,期间收益减少:{00FF33}")
elseif v.Type == 2 and v.Reward and v.Reward ~= "" then
dropDesString = TR("发生了什么？居然获得:{00FF33}")
elseif v.Type == 10 then
dropDesString = string.format(TR("{00FF33}[%s]{000000}前来救火,好人啊!"), v.Name)
elseif v.Type == 11 then
dropDesString = TR("获得:")
end
end
text = text .. dropDesString
-- (0:未掉落 1:起火 2:掉落 10:其他玩家灭火 11:主将碎片掉落)
if v.Type == 0 then
    -- 未掉落
elseif v.Type == 1 then
-- 起火
pcall(require, "Config.CrusadeModel")
local earnDebuff = (CrusadeModel and CrusadeModel.items and CrusadeModel.items[1] and CrusadeModel.items[1].earnDebuffSC) or 0
text = string.format("%s%s%%", text, 100 - earnDebuff)
elseif v.Type == 2 and v.Reward and v.Reward ~= "" then
-- 掉落
if v.Reward and v.Reward ~= "" then
    local rewardsString = {}
    local Ctrl = require("Common.Ctrl")
    for i, v in ipairs(AnalysisStrResList(v.Reward)) do
        -- 尝试获取小图标
        local icon = Ctrl.getItemImage({type = v.resourcetypeSub, id = v.modelId,}, "icon")
        if icon and icon ~= "" then
            table.insert(rewardsString, string.format("{%s}%s", icon, v.count))
        else
        local name = GetResourceName(v.resourcetypeSub, v.modelId)
        name = name .. "x" .. tostring(v.count)
        table.insert(rewardsString, name)
    end

    table.insert(allRewards, v)
end
text = text .. table.concat(rewardsString, ",")
end
elseif v.Type == 10 then
-- 其他玩家灭火
elseif v.Type == 11 then
-- 主将碎片掉落
require("Config.GoodsModel")
if v.Reward and v.Reward ~= "" then
    local rewardsString = {}
    for i, v in ipairs(AnalysisStrResList(v.Reward)) do
        local name = GetResourceName(v.resourcetypeSub, v.modelId)
        name = name .. "x" .. tostring(v.count)
        table.insert(rewardsString, GetColorByQuality(GoodsModel.items[v.modelId].quality, 2,true) .. name)

        table.insert(allRewards, 1, v)
    end
    text = text .. table.concat(rewardsString, ",")
end
end
self:insertMsg(text)
end

-- 已获得的所有奖励
self.mRewardsListView:removeAllChildren(true)
for i, v in ipairs(allRewards) do
    self:appendReward(v)
end
end

function MayorInfoViewLayer:insertMsg(text)
    local bgSize = self.mEventsListView:getContentSize()
    local itemSize = cc.size(bgSize.width, 60)
    local item = ccui.Widget:create()

    local label = ui.newLabel{
    text    = text,
    size    = 25,
    x       = itemSize.width / 2,
    y       = itemSize.height / 2,
    align   = ui.TEXT_ALIGN_LEFT,
    valign  = ui.TEXT_VALIGN_TOP,
    color   = ColorList.ccBlack,
    dimensions = cc.size(itemSize.width, 0),
    }
    local tmpSize = label:getContentSize()
    itemSize.height = tmpSize.height
    item:setContentSize(tmpSize)

    label:setPosition(itemSize.width / 2, itemSize.height / 2)
    label:setAnchorPoint(cc.p(0.5, 0))
    item:addChild(label)

    -- item加入listview中
    self.mEventsListView:insertCustomItem(item, 0)
end

function MayorInfoViewLayer:appendReward(v)
    local cellSize = cc.size(120, 150)
    local cell = ccui.Widget:create()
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

    self.mRewardsListView:pushBackCustomItem(cell)
end

return MayorInfoViewLayer
