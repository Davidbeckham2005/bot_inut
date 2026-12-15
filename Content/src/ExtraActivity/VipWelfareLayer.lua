--[[
-- 文件名：VipWelfareLayer.lua
-- 描述：VIP福利模块
-- 创建人：zhangwei
-- 创建时间：2014.07.31
--]]


local Ctrl = require("Common.Ctrl")


local VipWelfareLayer = class("VipWelfareLayer", function(params)
    return ui.newSprite(params.background)
end)


function VipWelfareLayer:ctor(params)
    self.params = params

    -- update handler
    self.handler = {}

    self.model = {state= false, list= nil}
    self:initUI()
    self:requestSync()
end


function VipWelfareLayer:initUI()
    local parent = self
    local parentSize = parent:getContentSize()


    local title = ui.newLabel({
        text        = TR("会员福利来了！"),
        font        = _FONT_PANGWA,
        color       = cc.c3b(250, 250, 80), size= 40,
        needOutLine = true,
    })
    title:setPosition(parentSize.width/2, 400)
    parent:addChild(title)


    local spotSprite = ui.newSprite("jchd_4.png")
    spotSprite:setPosition(340, 345)
    parent:addChild(spotSprite)

    local descLabel1 = ui.newLabel({
        text        = TR("每天登录，都可以根据当前"),
        font        = _FONT_PANGWA,
        size        = 26,
        needOutLine = true,
    })
    descLabel1:align(display.LEFT_CENTER, 350, 345)
    parent:addChild(descLabel1)


    local spotSprite = ui.newSprite("jchd_4.png")
    spotSprite:setPosition(410, 305)
    parent:addChild(spotSprite)

    local descLabel2 = ui.newLabel({
        text        = TR("会员等级领取对应奖励！"),
        font        = _FONT_PANGWA,
        size        = 26,
        needOutLine = true,
    })
    descLabel2:align(display.LEFT_CENTER, 420, 305)
    parent:addChild(descLabel2)


    local checkButton = ui.newButton({
        normalImage = "c_7.png",
        text        = TR("会员特权"),
        clickAction = self.params.vipPrivilegeHandler,
    })
    checkButton:setPosition(parentSize.width-110, 360)
    parent:addChild(checkButton)

    -- Vip11~20以及以上显示为SVIP1~10
    local text
    if self.params.player.Vip >= SUPER_VIP_LEVEL then
        text = string.format(TR("超级会员%d {FFFFFF}每日福利"), self.params.player.Vip - SUPER_VIP_LEVEL + 1)
    else
        text = string.format(TR("会员%d {FFFFFF}每日福利"), self.params.player.Vip)
    end
    local titleLabel = ui.newLabel({
        text        = text,
        needOutLine = true,
        color       = cc.c3b(247, 243, 93),
        font        = _FONT_PANGWA,
        size        = 32,
    })
    titleLabel:setPosition(parentSize.width/2, 230)
    parent:addChild(titleLabel)


    local dataset = self.model.list or NULL
    local listview = self:newGiftView()
    listview:reloadData(dataset)
    listview:setTouchEnabled(#dataset > 5)
    listview:align(display.LEFT_BOTTOM, 85, 50)
    parent:addChild(listview)
    self.handler.list = function(to, from)
        listview:reloadData(to)
        listview:setTouchEnabled(#to > 5)
    end


    local obtainButton = ui.newButton({
        normalImage= self.model.state and "c_76.png" or "c_134.png",
        text= self.model.state and TR("领取") or TR("已领取"),
        clickAction= function()
            if self.model.state then
                if checkBagSpace() then
                    self:requestObtain()
                end
            else
                ui.showFlashView(TR("已领取"))
            end
        end,
    })
    obtainButton:setPosition(parentSize.width-140, 120)
    parent:addChild(obtainButton)
    self.handler.state = function(to, from)
        if to then
            obtainButton:setTitleText(TR("领取"))
            obtainButton:loadTextureNormal("c_76.png")
        else
            obtainButton:setTitleText(TR("已领取"))
            obtainButton:loadTextureNormal("c_134.png")
        end
    end
end


function VipWelfareLayer:newGiftView()
    local nodeSize = cc.size(635, 160)
    local cellSize = cc.size(120, 160)

    local function cellHandler(parent, index, model)
        local container = createCardNode({
            resourceTypeSub = model.ResourceTypeSub, modelId =model.ModelId, num = model.Count,
            cardShowAttrs = {CardShowAttr.eBorder, CardShowAttr.eName, CardShowAttr.eNum},
            isTouch = true
        })
        container:setPosition(65, 90)
        parent:addChild(container)
    end

    local listview = ui.newListView({
        direction= "horizontal",
        viewSize= nodeSize,
        itemSize= cellSize,
        cellHandler= cellHandler,
    })

    return listview
end


function VipWelfareLayer:requestSync()
    self.params.parent:newRequest({
        module= "VipWelfare",
        method= "GetVipWelfare",
        callback= self.handleSync,
        context= self,
    })
end


function VipWelfareLayer:handleSync(ok, content)
    if not ok then return end

    local saved = nil
    local model = self.model
    local handler = self.handler

    if not Ctrl.isEqual(model.state, content["CanDraw"]) then
        saved = model.state
        model.state = content["CanDraw"]
        handler.state(model.state, saved)
    end

    if not Ctrl.isEqual(model.list, content["ResourceList"]) then
        saved = model.list
        model.list = content["ResourceList"]
        handler.list(model.list, saved)
    end
end


function VipWelfareLayer:requestObtain()
    self.params.parent:newRequest({
        module= "VipWelfare",
        method= "DrawVipWelfare",
        callback= self.handleObtain,
        context= self,
    })
end


function VipWelfareLayer:handleObtain(ok, content)
    if not ok then return end

    local saved = nil
    local model = self.model
    local handler = self.handler

    saved = model.state
    model.state = false
    handler.state(model.state, saved)

    self.params.updateHandler()
    self.params.bubbleHandler()
    Ctrl.showRewardList(content)
end


return VipWelfareLayer
