--[[
文件名：BattleDanMuLayer
描述：  关卡弹幕
创建人：yangke (大)
创建时间：2015.01.22
-- ]]

local Ctrl = require("Common.Ctrl")
local scheduler = cc.Director:getInstance():getScheduler()
local ColorList = ColorList

local saveUsePropCount = 1
local propId = 16050022

local BattleDanMuLayer = class("BattleDanMuLayer", function(params)
local bgSize = Ctrl.getImageSize("dm_10.png")
return CCLayerExtend.extend(require("Common.ModalColorLayer").new{
color4B        = cc.c4b(0, 0, 0, 125),
bgImage        = "dm_10.png",
title          = TR("弹幕在战斗时展示"),
needDealMargin = false,
closeBtnPos    = cc.p(bgSize.width - 30, bgSize.height - 30),
isEnterAction  = true,
returnAction   = function(self)
self:removeFromParent()
end
})
end)

function BattleDanMuLayer:ctor()
    Ctrl.setNodeEventEnabled(self, true)

    local listener = cc.EventListenerTouchOneByOne:create()
    listener:setSwallowTouches(true)
    local function touchHandler()
    return true
end
listener:registerScriptHandler(touchHandler, cc.Handler.EVENT_TOUCH_BEGAN )
listener:registerScriptHandler(touchHandler, cc.Handler.EVENT_TOUCH_MOVED )
listener:registerScriptHandler(touchHandler, cc.Handler.EVENT_TOUCH_ENDED )

self:getEventDispatcher():addEventListenerWithSceneGraphPriority(listener, self)

self:createUI()

self:requestDanMuInfo()
end


function BattleDanMuLayer:onExit()
    Ctrl.setNodeEventEnabled(self, false)
    self:killTimer()
end

function BattleDanMuLayer:createUI()
    -- 调整标题位置
    if self.mTitleLabel then
        self.mTitleLabel:setAnchorPoint(cc.p(0.5, 0.5))
        self.mTitleLabel:setPosition(cc.p(self.mBgSize.width / 2, self.mBgSize.height))
        self.mTitleLabel:setColor(ColorList.ccWhite)
    end

    -- 编辑框
    local size = Ctrl.getImageSize("dm_11.png")
    local editBox = ui.newEditBox{
    image   = "dm_11.png",
    size    = size,
    x       = self.mBgSize.width / 2 - 80,
    y       = size.height,
    fontSize= 24,
    listener= nil,
    }
    editBox:setMaxLength(10)
    editBox:setFontColor(ColorList.ccWhite)
    editBox:setPlaceHolder(TR("点击输入弹幕内容"))
    self.mBgSprite:addChild(editBox)
    self.mEditBox = editBox

    -- 消耗
    local sprite = ui.newSprite("dm_5.png")
    local label  = ui.newLabel{
    text	= string.format("%s/%s", Ctrl.getItemCount({type = ResourcetypeSub.eFunctionProps, id = propId}), saveUsePropCount),
    size 	= 24,
    font 	= _FONT_PANGWA,
    needOutLine = true,
    }
    label:setAnchorPoint(cc.p(0, 0.5))
    self.mPropCountLabel = label    -- 保存，购买后刷新界面
    local useCountNode = Ctrl.linearLayout({
    nodes= {sprite, label}, direction= "horizontal", align= display.LEFT_CENTER,
    })
    useCountNode:setAnchorPoint(cc.p(0, 0.5))
    useCountNode:setPosition(30, size.height)
    self.mBgSprite:addChild(useCountNode)

    local btnSave = ui.newButton{
    text		= TR("发送"),
    normalImage = "c_7.png",
    position 	= cc.p(self.mBgSize.width - 180, size.height),
    clickAction = function()
    local newText = editBox:getText()
    if string.asciilen(newText) < 1 then
        return ui.showFlashView{parent = self, text = TR("请输入内容")}
    end

    if Ctrl.isItemEnough({
        type = ResourcetypeSub.eFunctionProps,
        id = propId,
        count = saveUsePropCount,
        notice = true}) then
        self:requestModifyDanMu(newText)
    else
    self:onBuyBtnClicked()
end
end
}
self.mBgSprite:addChild(btnSave)
end

function BattleDanMuLayer:refreshView()
    local count = Ctrl.getItemCount{type = ResourcetypeSub.eFunctionProps, id = propId }
    self.mPropCountLabel:setString(string.format("%s/%s", count, saveUsePropCount))
end

-- SetTimer
function BattleDanMuLayer:setTimer()
    if not self.mTimerHandler then
        -- 创建Timer
        self.mTimeCount = 20
        self.mTimerHandler = scheduler:scheduleScriptFunc(function()
        if self.mTimeCount == 0 then
            self:requestDanMuList()
        end
        self.mTimeCount = self.mTimeCount - 1
    end, 1.0, false)
end
end

-- KillTimer
function BattleDanMuLayer:killTimer()
    if self.mTimerHandler then
        scheduler:unscheduleScriptEntry(self.mTimerHandler)
        self.mTimerHandler = nil
    end
end

-- 添加弹幕
function BattleDanMuLayer:addNewDanMu(text)
    if not self.danmuNode then
        self:createDanmuPreviewLayer(text)
    else
    self.danmuNode:setNewDanmuContent(text)
end
end

function BattleDanMuLayer:onBuyBtnClicked()
    LoadingWait:begin(self)
    HttpRequest("ShopGoods", "GetShopGoodsInfo", {propId}, function(res)
    LoadingWait:ends()
    if res and res.Status == 0 then
        local price = res.Value[1]["CurrPrice"]
        local currentNUm = res.Value[1]["Num"]
        local maxCount = res.Value[1]["MaxNum"] - currentNUm
        if maxCount < 0 then
            maxCount = 9999
        end

        -- 选择购买的数量
        local layer = require("Bag.GoodsCountInputLayer").new{
        title = TR("购买") .. ConfigFunc:getGoodsName(propId),
        goodsData = {
        GoodsModelId = propId,
        },
        maxCount = maxCount,
        show = {
        price = {
        type  = ResourcetypeSub.eDiamond,
        price = price
        },
        intro = {},
        },
        callback = function(status, num)
        if status == 0 and num > 0 then
            LoadingWait:begin(self)
            HttpRequest("ShopGoods", "BuyGoods", {propId, num}, function(res)
            LoadingWait:ends()
            if res and res.Status == 0 then
                ui.showFlashView{parent = self, text = TR("购买成功") }
                self:refreshView()
            end
        end)
    end
end
}
self:addChild(layer)
end
end)
end

function BattleDanMuLayer:requestDanMuInfo()
    LoadingWait:begin(self)
    HttpRequest("BarragePve", "GetLast", nil, function(res)
    LoadingWait:ends()
    if res and res.Status == 0 then
        self.mOldText = res.Value["Content"]
        self.mEditBox:setText(res.Value["Content"])

        self:requestDanMuList()
    end
end)
end

function BattleDanMuLayer:requestModifyDanMu(text)
    LoadingWait:begin(self)
    HttpRequest("BarragePve", "Send", {text}, function(res)
    LoadingWait:ends()
    if res and res.Status == 0 then
        ui.showFlashView{text = TR("发送成功") }
        self.mEditBox:setText("")
        self:refreshView()

        local playerInfo = NetworkResData:getPlayerInfo()
        dump(playerInfo)
        self:addNewDanMu({
        [1] = {
        PlayerId    = playerInfo.PlayerId,
        PlayerName  = playerInfo.PlayerName,
        Content     = text,
        Vip         = playerInfo.Vip}
        })
    end
end)
end

function BattleDanMuLayer:requestDanMuList()
    HttpRequest("Battle", "GetSays", nil, function(res)
    self.mTimeCount = 20
    self:setTimer()
    if res and res.Status == 0 then
        self:addNewDanMu(res.Value)
    end
end)
end

-- 添加弹幕预览界面
function BattleDanMuLayer:createDanmuPreviewLayer(content)
    local clippingNode = cc.ClippingNode:create()
    -- clippingNode:setAlphaThreshold(0.5)
    clippingNode:setPosition(-30, 0)
    self.mBgSprite:addChild(clippingNode)

    local scentilLayer = cc.LayerColor:create(cc.c4b(255, 255, 255, 255))
    scentilLayer:setScaleX(0.94)

    scentilLayer:setPosition(0, 0)
    clippingNode:setStencil(scentilLayer)


    -- 背景流光
    local battleCanvas = require("ComBattle.BattleCanvas")
    local skillBgNode = battleCanvas:moveCircleSkillBg(clippingNode, 100, 460)


    -- 弹幕预览界面

    self.danmuNode = battleCanvas:addDanmuEffect(clippingNode, content, 1.1, 100, 460)

    return clippingNode
end

return BattleDanMuLayer
