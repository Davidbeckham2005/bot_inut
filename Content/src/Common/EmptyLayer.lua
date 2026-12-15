--[[
文件名：EmptyLayer
描述： 空layer，屏蔽层的作用
创建人：黄涛（大）
创建时间：2014.07.29
-- ]]

local EmptyLayer= class("EmptyLayer", function(params)
return cc.Layer:create()
end)

function EmptyLayer:ctor()
    -- 处理触摸事件
    local tempListener = cc.EventListenerTouchOneByOne:create()
    tempListener:setSwallowTouches(true)
    tempListener:registerScriptHandler(function(touch, event)
    return true
end, cc.Handler.EVENT_TOUCH_BEGAN )
local eventDispatcher = self:getEventDispatcher()
eventDispatcher:addEventListenerWithSceneGraphPriority(tempListener, self)
end

return EmptyLayer
