--[[
-- 文件名：GiftBackLayer.lua
-- 描述：好礼回馈模块
-- 创建人：zhangwei
-- 创建时间：2014.07.31
--]]


local Ctrl = require("Common.Ctrl")


local GiftBackLayer = class("GiftBackLayer", function(params)
return ui.newSprite(params.background)
end)


function GiftBackLayer:ctor(params)
    self.params = params

    -- update handler
    self.handler = {}

    self.model = {
    -- 当前页面
    index = 1,
    --[1]= {}, --tab 1
    --[2]= {}, --tab 2
    --[3]= {}, --tab 3
    }
    --self:initUI()
    self:requestSync()
end


function GiftBackLayer:initUI()
    local parent = self
    local parentSize = parent:getContentSize()


    local model = self.model[self.model.index] or NULL


    -- 活动时间
    local timeSpot = ui.newSprite("jchd_4.png")

    local timeLabel = ui.newLabel({
    text= TR("活动结束倒计时："),
    --needShadow= true,
    needOutLine= true,
    --outlineColor= ColorList.ccOutline,
    font= _FONT_PANGWA,
    size= 24,
    })

    local timeSprite = ui.newScale9Sprite("jchd_5.png")
    timeSprite:setContentSize(cc.size(220, 36))
    local timeValue = ui.newLabel({
    text= formatTime(model.timeout or 0),
    font= _FONT_PANGWA,
    color= cc.c3b(255, 95, 85),
    size= 28,
    })
    timeValue:align(display.LEFT_BOTTOM, 10, 0)
    timeSprite:addChild(timeValue)

    local timeNode = Ctrl.linearLayout({
    nodes= {timeSpot, timeLabel, timeSprite},
    margin= 5, direction= "horizontal",
    })
    timeNode:align(display.LEFT_CENTER, 30, parentSize.height-110)
    parent:addChild(timeNode)
    self.handler.timeout = function(to, from)
    timeValue:setString(formatTime(to))
end


-- 当前
local topupSpot = ui.newSprite("jchd_4.png")

local topupLabel = ui.newLabel({
text= TR("当前已充值："),
--needShadow= true,
needOutLine= true,
--outlineColor= ColorList.ccOutline,
font= _FONT_PANGWA,
size= 24,
})

local topupSprite = ui.newSprite("jchd_5.png")
local topupValue = Ctrl.newCountNode({
type= ResourcetypeSub.eDiamond,
value= model.value or 0,
color= cc.c3b(90, 200, 210),
font= _FONT_PANGWA,
})
topupValue:align(display.LEFT_BOTTOM, 10, 0)
topupSprite:addChild(topupValue)

local topupNode = Ctrl.linearLayout({
nodes= {topupSpot, topupLabel, topupSprite},
margin= 5, direction= "horizontal", align= display.LEFT_CENTER,
})
topupNode:align(display.LEFT_CENTER, 560, parentSize.height-110)
parent:addChild(topupNode)
self.handler.index = function(to, from)
local tabData = self.model[self.model.index]
if not tabData then return end
    topupLabel:setString(tabData.desc)
    topupValue:setValue(tabData.value, false)
    self.handler.timeout(tabData.timeout, nil)
end
self.handler.value = function(to, from)
topupValue:setValue(to, false)
end


local topupButton = ui.newButton({
normalImage= "c_78.png",
text= TR("充值"),
clickAction= function()
self.params.rechargeHandler()
end
})
topupButton:setPosition(parentSize.width-120, parentSize.height-170)
parent:addChild(topupButton)


local tabview = self:newTabView()
tabview:align(display.LEFT_BOTTOM, 5, 10)
parent:addChild(tabview)

end


function GiftBackLayer:newTabView()
    local cellSize = cc.size(910, 340)

    local function cellHandler(parent, index)
    local model = self.model
    local handler = self.handler

    model.index = index
    handler.index(index, nil)

    local dataset = model[index] and model[index].list or nil
    local listview = self:newGiftView()

    listview:reloadData(dataset)
    listview:align(display.LEFT_BOTTOM, 20, 0)
    parent:addChild(listview)

    handler.list = function(to, from)
    listview:reloadData(to)
end
end

local item = nil
local tablist = {}
local xlist = {50, 220, 390}
for i=1, 3 do
    item = self.model[i]
    if item then
        table.insert(tablist, {text= item.name, x= xlist[i], y= cellSize.height})
    end
end

local tabconfig = {
default= self.model.index,
tabList= tablist,
fontSize = 24,
cellSize = cellSize,
cellHandler = cellHandler,
}

local tabview = require("Common.TabView").new(tabconfig)
self.tabview = tabview

return tabview
end


function GiftBackLayer:newGiftView()
    local nodeSize = cc.size(910, 334)
    local cellSize = cc.size(910, 150)

    local function cellHandler(parent, index, model)
    local parentSize = parent:getContentSize()

    -- 分割线
    local lineSprite = ui.newScale9Sprite("c_19.png")
    lineSprite:setContentSize(cc.size(parentSize.width-30, 8))
    lineSprite:align(display.CENTER_BOTTOM, parentSize.width/2, 0)
    parent:addChild(lineSprite)

    local tabData = self.model[self.model.index]

    -- 标题
    local title1Label = ui.newLabel({
    text= tabData.name,
    font= _FONT_PANGWA,
    size= 24,
    color= cc.c3b(255, 212, 95),
    --needShadow= true,
    needOutLine= true,
    --outlineColor= ColorList.ccOutline,
    })
    title1Label:align(display.LEFT_CENTER, 40, 108)
    parent:addChild(title1Label)

    local titleValue = Ctrl.newCountNode({
    type= ResourcetypeSub.eDiamond,
    value= model["Id"],
    font= _FONT_PANGWA,
    color= cc.c3b(90, 200, 210),
    outline= true,
    })
    titleValue:align(display.CENTER, 100, 75)
    parent:addChild(titleValue)

    local progressLabel = ui.newLabel({
    text= string.format("%d/%d", tabData.value, model["Id"]),
    font= _FONT_PANGWA,
    size= 24,
    color= model["Status"] == 0 and cc.c3b(250, 0, 0) or cc.c3b(0, 200, 60),
    --needShadow= true,
    needOutLine= true,
    --outlineColor= ColorList.ccOutline,
    })
    progressLabel:align(display.LEFT_CENTER, 40, 40)
    parent:addChild(progressLabel)



    -- 奖品
    local nodeSize = cc.size(540, 140)
    local cellSize = cc.size(120, 140)
    local dataset = model["ResourceList"]

    local function cellHandler(parent, index, model)
    local container = createCardNode({
    resourceTypeSub = model.ResourceTypeSub, modelId =model.ModelId, num = model.Count,
    cardShowAttrs = {CardShowAttr.eBorder, CardShowAttr.eName, CardShowAttr.eNum},
    isTouch = true
    })
    container:setPosition(65, 75)
    parent:addChild(container)
end

local listview = ui.newListView({
direction= "horizontal",
viewSize= nodeSize,
itemSize= cellSize,
cellHandler= cellHandler,
})
listview:reloadData(dataset)
listview:setTouchEnabled(#dataset > 4)
listview:align(display.LEFT_CENTER, 200, parentSize.height/2+10)
parent:addChild(listview)


-- 领取
local obtainButton = ui.newButton({
normalImage= model["Status"] == 1 and "c_76.png" or "c_134.png",
text= model["Status"] == 2 and TR("已领取") or TR("领取"),
clickAction= function(sender, event)
local status = model["Status"]
if status == 0 then
    ui.showFlashView(TR("不能领取"))
elseif status == 1 then
if not checkBagSpace() then return end
    self:requestObtain(model["Id"])
    self.handler.obtain = function()
    model["Status"] = 2
    sender:setTitleText(TR("已领取"))
    sender:loadTextureNormal("c_134.png")

    sender.title1Label:setString(TR("已经领取"))
    sender.title1Label:setColor(ColorList.ccWhite)
end
elseif status == 2 then
ui.showFlashView(TR("已经领取"))
end
end,
})
obtainButton.title1Label = title1Label
obtainButton:setPosition(parentSize.width-100, parentSize.height/2)
parent:addChild(obtainButton)
end

local listview = ui.newListView({
direction= "vertical",
viewSize= nodeSize,
itemSize= cellSize,
cellHandler= cellHandler,
})

return listview
end


function GiftBackLayer:updateBubble()
    local model = self.model
    local tabview = self.tabview

    local item, value, empty = nil, 0, true

    for i=1, 3 do
        item = model[i]
        if item then
            if item.bubble > 0 then
                empty = false
                value = 0
            else
            value = -1
        end
        tabview:setBubbleNumber(i,  value)
    end
end

if empty then self.params.bubbleHandler() end
end


function GiftBackLayer:onTimer(delta)
    local item = nil
    local model = self.model
    local current = model[model.index]
    local saved = current and current.timeout or -1

    for i=1, 3 do
        item = model[i]
        if item then
            if item.timeout > delta then
                item.timeout = item.timeout - delta
            else
            item.timeout = 0
        end
    end
end

if current then
    item = current.timeout
    if item ~= saved then
        self.handler.timeout(item, saved)
    end
end
end


function GiftBackLayer:requestSync()
    self.params.parent:newRequest({
    module= "TimedInfo",
    method= "GetTimeLimitInfo",
    callback= self.handleSync,
    context= self,
    })
end


function GiftBackLayer:handleSync(ok, content)
    if not ok then return end

        local dataset = nil
        local saved = nil
        local model = self.model
        local handler = self.handler
        local index = model.index

        local tablist = {
        -- 累计充值
        ChargeTotalReward = {
        name= TR("累计充值"), desc= TR("当前已充值："), bubble= 0, timeout= 0, value= 0, list= nil, request= "DrawChargeTotalReward",
        },
        -- 累计消费
        UseTotalReward = {
        name= TR("累计消费"), desc= TR("当前已消费："), bubble= 0, timeout= 0, value= 0, list= nil, request= "DrawUseTotalReward",
        },
        -- 单笔充值
        ChargeSingleReward = {
        name= TR("单笔充值"), desc= TR("当前最大充值："), bubble= 0, timeout= 0, value= 0, list= nil, request= "DrawSingleChargeReward",
        },
        }

        local now = NetworkResData:getCurrentTime()
        local totalTime = content["HLHKTotalRecharge"]
        local consumeTime = content["HLHKUse"]
        local singleTime = content["HLHKSingleRecharge"]

        -- 旧接口公用一个字段
        if not totalTime then
            totalTime = content["HLHKRecharge"]
            singleTime = content["HLHKRecharge"]
        end

        -- 累计充值
        if totalTime and now < totalTime then
            tablist.ChargeTotalReward.timeout = totalTime - now
        end
        tablist.ChargeTotalReward.value = content["ChargeTotalReward"]
        tablist.ChargeTotalReward.list = content["ChargeTotalDrawNums"]

        -- 气泡
        local rechargeBubble = 0
        for i, v in ipairs(tablist.ChargeTotalReward.list) do
            if v["Status"] == 1 then rechargeBubble = rechargeBubble + 1 end
            end
            tablist.ChargeTotalReward.bubble = rechargeBubble


            -- 累计消费
            if consumeTime and now < consumeTime then
                tablist.UseTotalReward.timeout = consumeTime - now
            end
            tablist.UseTotalReward.value = content["UseTotalReward"]
            tablist.UseTotalReward.list = content["UseTotalDrawNums"]

            -- 气泡
            local useBubble = 0
            for i, v in ipairs(tablist.UseTotalReward.list) do
                if v["Status"] == 1 then useBubble = useBubble + 1 end
                end
                tablist.UseTotalReward.bubble = useBubble


                -- 单笔充值
                if singleTime and now < singleTime then
                    tablist.ChargeSingleReward.timeout = singleTime - now
                end
                tablist.ChargeSingleReward.value = content["ChargeMaxSingleReward"]
                tablist.ChargeSingleReward.list = content["ChargeSingleDrawNums"]

                -- 气泡
                local singleBubble = 0
                for i, v in ipairs(tablist.ChargeSingleReward.list) do
                    if v["Status"] == 1 then singleBubble = singleBubble + 1 end
                    end
                    tablist.ChargeSingleReward.bubble = singleBubble


                    -- 添加标签页
                    for i, v in ipairs(content["TabCode"]) do
                        model[i] = tablist[v]
                    end
                    --model[1] = tablist.ChargeTotalReward
                    --model[2] = tablist.UseTotalReward
                    --model[3] = tablist.ChargeSingleReward

                    -- 初始化
                    self:initUI()

                    -- 更新数据
                    --handler.timeout(model[index].timeout, saved)
                    --handler.value(model[index].value, saved)
                    --handler.list(model[index].list, saved)

                    self:updateBubble()
                end


                function GiftBackLayer:requestObtain(id)
                    self.params.parent:newRequest({
                    module= "TimedInfo",
                    method= self.model[self.model.index].request,
                    data= {id},
                    callback= self.handleObtain,
                    context= self,
                    })
                end


                function GiftBackLayer:handleObtain(ok, content)
                    if not ok then return end

                        self.handler.obtain()
                        self.params.updateHandler()
                        Ctrl.showRewardList(content)

                        local model = self.model
                        model = model[model.index]
                        model.bubble = model.bubble - 1
                        self:updateBubble()

                        --ui.showFlashView(TR("领取成功"))
                    end


                    return GiftBackLayer
