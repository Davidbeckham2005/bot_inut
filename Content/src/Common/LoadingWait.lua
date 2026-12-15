--[[
文件名: LoadingWait.lua
描述：网络请求时的UI屏蔽等待页面
创建人：shuaixitao
创建时间：2014.03.05
-- ]]

local sharedDirector = cc.Director:getInstance()
local scheduler = sharedDirector:getScheduler()

local WaitingLayer = class("WaitingLayer", function()
return cc.LayerColor:create(cc.c4b(0, 0, 0, 128))
end)

function WaitingLayer:ctor(params)
    local effect = ui.newEffect({
    parent = self,
    effectName = "effect_ui_loading",
    position = Adapter.AutoPos(1136/2, 290),
    loop = true,
    endRelease = true
    })
    effect:setScale(Adapter.MinScale)

    local spriteText = cc.Sprite:create("c_141.png")
    spriteText:setPosition(Adapter.AutoPos(520, 240))
    spriteText:setScale(Adapter.MinScale)
    self:addChild(spriteText)

    self:createDotSprite(3, 0.3)

    -- 处理触摸事件
    local tempListener = cc.EventListenerTouchOneByOne:create()
    tempListener:setSwallowTouches(true)
    tempListener:registerScriptHandler(function(touch, event)
    return true
end, cc.Handler.EVENT_TOUCH_BEGAN )
local eventDispatcher = self:getEventDispatcher()
eventDispatcher:addEventListenerWithSceneGraphPriority(tempListener, self)
end

--参数: @count:显示的点点数
--     @rate: 显示速率
function WaitingLayer:createDotSprite(count, rate)
    local dotCount = count or 3 --需要显示点点数量
    local rates = rate or 0.5   --显示速率

    for i = 1, dotCount do
        local sprite = cc.Sprite:create("c_142.png")
        sprite:setPosition(Adapter.AutoPos(590 + (i-1) * 25, 240))
        self:addChild(sprite)
        sprite:setScale(Adapter.MinScale)
        sprite:setOpacity(0)
        local sequence = cc.Sequence:create(
        cc.DelayTime:create(rates * i), cc.FadeTo:create(0.01, 255),
        cc.DelayTime:create(rates * dotCount - ((i - 1)* rates)), cc.FadeTo:create(0.01, 0))
        sprite:runAction(cc.RepeatForever:create(sequence))
    end
end

local waitLayer = nil
local waitParent = nil

-- 应用层直接调用实现屏蔽界面
LoadingWait = {}

function LoadingWait:begin(scene)
    LoadingWait:ends()
    if not cc.Director:getInstance():getNotificationNode() then
        cc.Director:getInstance():setNotificationNode(cc.Scene:create())
    end
    local runningScene = cc.Director:getInstance():getRunningScene()
    if not runningScene then
        return
    end
    release_print("LoadingWait:begin()")
    local layer = WaitingLayer.new()
    waitLayer = layer
    runningScene:addChild(layer, 100000)
    -- Watchdog: never allow LoadingWait to permanently deadlock the UI if a callback/network path stalls
    layer:runAction(cc.Sequence:create(
        cc.DelayTime:create(35),
        cc.CallFunc:create(function()
            if waitLayer == layer then
                release_print("LoadingWait:watchdog auto-dismiss after 35s")
                LoadingWait:ends()
            end
        end)
    ))
end

function LoadingWait:ends()
    if waitLayer then
        if not tolua.isnull(waitLayer) then
            release_print("LoadingWait:ends()")
            waitLayer:removeFromParent()
        end
        waitLayer = nil
    end
end

function LoadingWait:haveWaitLayer()
    return waitLayer ~= nil and not tolua.isnull(waitLayer)
end
