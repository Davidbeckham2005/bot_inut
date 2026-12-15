--[[
-- 文件名：DinnerLayer.lua
-- 描述：每日分享模块
-- 创建人：zhangwei
-- 创建时间：2014.07.31
--]]

require("Config.VitConfig")
local Ctrl = require("Common.Ctrl")


local DinnerLayer = class("DinnerLayer", function(params)
    return ui.newSprite(params.background)
end)


function DinnerLayer:ctor(params)
    self.params = params

    local bubble = NetworkResData:getRedDotInfoById(ModuleSub.eExtraActivityDinner)

    -- update handler
    self.handler = {}
    self.model = {state= (bubble ~= 0)}

    self:initUI()
    self:requestDinnerInfo()
end


function DinnerLayer:initUI()
    local parent = self
    local parentSize = parent:getContentSize()

    -- 可领取体力到提示 (jchd_18.jpg 974x567: top-left parchment box spans x=19..252, y=379..552)
    local tempLabel = ui.newLabel({
        text = TR("12点到14点\n18点到20点\n21点到23点\n可领取体力耐力"),
        size = 19,
        color = cc.c3b(0x50, 0x20, 0x10),
        font = _FONT_DEFAULT,
        align = ui.TEXT_ALIGN_CENTER,
        valign = ui.TEXT_VALIGN_CENTER,
        dimensions = cc.size(210, 0),
    })
    tempLabel:setAnchorPoint(cc.p(0.5, 0.5))
    tempLabel:setPosition(cc.p(135, parentSize.height - 101))
    parent:addChild(tempLabel)

    local obtainButton = ui.newButton({
        normalImage= "jchd_19.png",
        clickAction= function()
            if self:isLocalActive() then
                if self.model.state then
                    self:requestObtain()
                else
                    ui.showFlashView("Đã nhận tiệc khung giờ này rồi!")
                end
            else
                if self.model.state then
                    self.model.state = false
                    self.handler.state(false)
                end
                ui.showFlashView("Chưa đến giờ nhận (12:00-14:00, 18:00-20:00, 21:00-23:00)")
            end
        end,
    })
    obtainButton:setPosition(350, 240)
    parent:addChild(obtainButton)

    self.handler.state = function(to, from)
        local image
        obtainButton:stopAllActions()
        obtainButton:setPosition(350, 240)

        if to then
            image = "jchd_20.png"
            obtainButton:runAction(cc.RepeatForever:create(cc.Sequence:create({
                cc.MoveBy:create(0.5, cc.p(0, 30)), cc.MoveBy:create(0.5, cc.p(0, -30))
            })))
        else
            image = "jchd_19.png"
        end

        obtainButton:loadTextureNormal(image)
        obtainButton:loadTexturePressed(image)
    end

    self.handler.state(self.model.state)
end


function DinnerLayer:isLocalActive()
    local config = VitConfig.items[1]
    local now = math.floor(tonumber(NetworkResData:getCurrentTime()) or os.time())
    local base = 24 * 60 * 60
    -- Tính đúng múi giờ Việt Nam (UTC+7 = +25200s), không dùng UTC+8 cũ
    local vnOffset = (now + 7 * 3600) % base

    local from1 = math.round((config and config.firstReceiveBeginTime or 0.5) * base)
    local to1   = math.round((config and config.firstReceiveEndTime or (14 / 24)) * base)
    local from2 = math.round((config and config.secondReceiveBeginTime or 0.75) * base)
    local to2   = math.round((config and config.secondReceiveEndTime or (20 / 24)) * base)
    local from3 = math.round((config and config.dinnerBeginTime or 0.875) * base)
    local to3   = math.round((config and config.dinnerEndTime or (23 / 24)) * base)

    if vnOffset >= from1 and vnOffset < to1 then
        return true
    elseif vnOffset >= from2 and vnOffset < to2 then
        return true
    elseif vnOffset >= from3 and vnOffset < to3 then
        return true
    end
    return false
end

function DinnerLayer:requestDinnerInfo()
    HttpRequest("PlayerVIT", "GetInfo", nil, function(ret)
        if tolua.isnull(self) then return end
        if ret and ret.Status == 0 and type(ret.Value) == "table" then
            local canDraw = ret.Value.CanDraw == true
            self.model.state = canDraw
            self.handler.state(canDraw)
            if self.params and self.params.bubbleHandler then
                self.params.bubbleHandler()
            end
        end
    end)
end


function DinnerLayer:onTimer(delta)
    local bubble = NetworkResData:getRedDotInfoById(ModuleSub.eExtraActivityDinner)
    local state = (bubble ~= 0)

    if self.model.state ~= state then
        self.model.state = state
        self.handler.state(state)
        self.params.bubbleHandler()
    end
end


function DinnerLayer:requestObtain()
    self.params.parent:newRequest({
        module= "PlayerVIT",
        method= "ReceiveVIT",
        callback= self.handleObtain,
        context= self,
    })
end


function DinnerLayer:handleObtain(ok, content)
    if not ok then return end

    local model = self.model
    local handler = self.handler

    model.state = false
    handler.state(false)

    local running = display.getRunningScene()
    if running and type(running.refreshPlayerAttrs) == "function" then
        pcall(function() running:refreshPlayerAttrs() end)
    end
    if self.params and self.params.bubbleHandler then
        self.params.bubbleHandler()
    end

    local dinnerList = AnalysisStrResList(VitConfig.items[1] and VitConfig.items[1].dinnerSubstance or "")
    local tempStrList = {}
    for _, item in pairs(dinnerList) do
        local tempStr = GetResourceName(item.resourcetypeSub, item.modelId)
        if tempStr and tempStr ~= "" then
            table.insert(tempStrList, string.format("%s{FBFE00}x%s{FFFFFF}", tempStr, item.count))
        end
    end

    ui.showFlashView(TR("获得:") .. table.concat(tempStrList, "; "))
end

return DinnerLayer
