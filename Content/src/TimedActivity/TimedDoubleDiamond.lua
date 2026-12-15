--[[
-- 文件名：TimedAccumDays.lua
-- 描述：限时活动充值翻倍界面
-- 创建人：xiaoxiang
-- 创建时间：2015.03.25
--]]


local Ctrl = require("Common.Ctrl")


local TimedChargeDoubleLayer = class("TimedChargeDoubleLayer", function(params)
return Ctrl.newNode()
end)


function TimedChargeDoubleLayer:ctor(params)
    self.params = params

    -- update handler
    self.handler = {}

    self.model = {
    name= TR("单笔充值"), desc= TR("当前最大充值："), bubble= 0, timeout= 0, value= 0, list= nil, request= "DrawDoubleDiamondReward",
    }

    self:initUI()
    self:requestSync()
end


function TimedChargeDoubleLayer:initUI()
    local parent = self
    local parentSize = self.params.size
    parent:setContentSize(parentSize)


    local backSprite = ui.newSprite(self.params.background)
    backSprite:setPosition(parentSize.width/2, parentSize.height-120)
    parent:addChild(backSprite)

    --local titleSprite = ui.newSprite(self.params.title)
    --titleSprite:setPosition(parentSize.width-200, parentSize.height-80)
    --parent:addChild(titleSprite)


    local offsetY = 250
    local fontSize = 22

    -- 活动时间
    local timeSpot = ui.newSprite("jchd_4.png")
    timeSpot:align(display.LEFT_CENTER, 30, parentSize.height-offsetY)
    parent:addChild(timeSpot)

    local timeLabel = ui.newLabel({
    text= TR("活动倒计时："),
    needOutLine= true,
    font= _FONT_PANGWA,
    size= fontSize,
    })
    timeLabel:align(display.LEFT_CENTER, 54, parentSize.height-offsetY)
    parent:addChild(timeLabel)

    local timeSprite = ui.newScale9Sprite("jchd_5.png")
    timeSprite:setContentSize(cc.size(190, 36))
    timeSprite:align(display.LEFT_CENTER, 200, parentSize.height-offsetY)
    parent:addChild(timeSprite)

    local timeValue = ui.newLabel({
    text= formatTime(self.model.timeout),
    font= _FONT_PANGWA,
    color= cc.c3b(255, 95, 85),
    size= fontSize,
    })
    timeValue:align(display.LEFT_BOTTOM, 14, 4)
    timeSprite:addChild(timeValue)

    self.handler.timeout = function(to, from)
    timeValue:setString(formatTime(to))
end


local topupButton = ui.newButton({
normalImage= "c_77.png",
text= TR("立即充值"),
clickAction= function()
self.params.rechargeHandler()
end
})
topupButton:setPosition(parentSize.width-100, parentSize.height-170)
parent:addChild(topupButton)



local listview = self:newGiftView()
listview:reloadData(self.model.list)
listview:align(display.LEFT_BOTTOM, 0, 0)
parent:addChild(listview)

self.handler.list = function(to)
local index = 1
for i, v in ipairs(to) do
    if v["Status"] == 1 then
        index = i
        break
    end
end
listview:reloadData(to)
listview:jumpToIndex(index)
end
end


function TimedChargeDoubleLayer:newGiftView()
    local nodeSize = cc.size(785, 270)
    local cellSize = cc.size(785, 120)

    local function cellHandler(parent, index, model)
    local parentSize = parent:getContentSize()

    -- 分割线
    local lineSprite = ui.newScale9Sprite("c_19.png")
    lineSprite:setContentSize(cc.size(parentSize.width-30, 8))
    lineSprite:align(display.CENTER_BOTTOM, parentSize.width/2, 0)
    parent:addChild(lineSprite)

    local tabData = self.model
    local offsetY = parentSize.height/2

    --标题钻石图标
    local diamondBg = ui.newSprite("sc_9.png")
    parent:addChild(diamondBg)
    diamondBg:align(display.LEFT_CENTER, 30, offsetY)

    --奖励详细描述 单笔充值
    local desLable1 = ui.newLabel{
    text= TR("单笔充值"),
    needOutLine= true,
    font= _FONT_PANGWA,
    size= 30,
    color= cc.c3b(255, 212, 95),
    }
    parent:addChild(desLable1)
    desLable1:align(display.LEFT_CENTER, 150, offsetY)

    local desLable2 = ui.newLabel{
    text= TR("送"),
    needOutLine= true,
    font= _FONT_PANGWA,
    size= 40,
    color= cc.c3b(251, 254, 0),
    }
    parent:addChild(desLable2)
    desLable2:align(display.LEFT_CENTER, 440, offsetY)


    local cpToKc = { [6] = 600, [30] = 1800, [98] = 4000, [198] = 9000, [328] = 25000, [648] = 60000 }
    local kcVal = tonumber(model["GamePoint"]) or cpToKc[tonumber(model["Id"])] or tonumber(model["Id"]) or 0

    local d1 = Ctrl.newCountNode({
    type= ResourcetypeSub.eDiamond,
    value= kcVal,
    font= _FONT_PANGWA,
    color= cc.c3b(90, 200, 210),
    outline= true,
    })
    d1:setScale(1.2)
    d1:align(display.CENTER, 350, offsetY)
    parent:addChild(d1)

    local d2 = Ctrl.newCountNode({
    type= ResourcetypeSub.eDiamond,
    value= kcVal,
    font= _FONT_PANGWA,
    color= cc.c3b(90, 200, 210),
    outline= true,
    })
    d2:setScale(1.2)
    d2:align(display.CENTER, 550, offsetY)
    parent:addChild(d2)

    -- 领取
    local obtainButton = ui.newButton({
    normalImage = model["Status"] == 1 and "c_8.png" or "c_183.png",
    text        = model["Status"] == 2 and TR("已领取") or TR("领取"),
    clickAction= function(sender, event)
    if self.model.timeout > 0 then
        local status = model["Status"]
        if status == 0 then
            ui.showFlashView(TR("不能领取"))
        elseif status == 1 then
        if not checkBagSpace() then return end
            self:requestObtain(model["Id"])
            self.handler.obtain = function()
            model["Status"] = 2
            sender:setTitleText(TR("已领取"))
            sender:loadTextureNormal("c_183.png")

            --sender.title1Label:setString(TR("已经领取"))
            --sender.title1Label:setColor(ColorList.ccWhite)
        end
    elseif status == 2 then
    ui.showFlashView(TR("已经领取"))
end
else
ui.showFlashView(TR("活动已过期"))
end
end,
})
obtainButton.title1Label = title1Label
obtainButton:setPosition(parentSize.width-70, parentSize.height/2)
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


function TimedChargeDoubleLayer:onTimer(delta)
    if self.model.timeout > delta then
        self.model.timeout = self.model.timeout - delta
    else
    self.model.timeout = 0
end

self.handler.timeout(self.model.timeout)
end


function TimedChargeDoubleLayer:requestSync()
    self.params.parent:newRequest({
    module= "TimedInfo",
    method= "GetDoubleDiamondInfo",
    callback= self.handleSync,
    context= self,
    })
end


function TimedChargeDoubleLayer:handleSync(ok, content)
    if not ok then return end
        --dump(content, "TimedChargeDoubleLayer")

        local now = NetworkResData:getCurrentTime()
        local singleTime = content["EndTime"]

        if singleTime and now < singleTime then
            self.model.timeout = singleTime - now
            self.handler.timeout(self.model.timeout)
        end

        self.model.value = content["ChargeMaxMoney"]
        self.model.list = content["ChargeDoubleDiamonDrawNums"]


        -- 气泡
        local bubble = 0
        for i, v in ipairs(self.model.list) do
            if v["Status"] == 1 then bubble = bubble + 1 end
            end
            self.model.bubble = bubble


            --self.handler.value(self.model.value)
            self.handler.list(self.model.list)
        end


        function TimedChargeDoubleLayer:requestObtain(id)
            self.params.parent:newRequest({
            module= "TimedInfo",
            method= self.model.request,
            data= {id},
            callback= self.handleObtain,
            context= self,
            })
        end


        function TimedChargeDoubleLayer:handleObtain(ok, content)
            if not ok then return end

                self.handler.obtain()
                self.params.updateHandler()
                Ctrl.showRewardList(content)

                local model = self.model
                model.bubble = model.bubble - 1
                self.params.bubbleHandler()
            end


            return TimedChargeDoubleLayer
