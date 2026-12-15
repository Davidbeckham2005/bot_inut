--[[
-- 文件名：PageIndicator.lua
-- 描述：页面指示器
-- 创建人：zhangwei
-- 创建时间：2014.09.02
--]]


local Ctrl = require("Common.Ctrl")


local PageIndicator = class("PageIndicator", function()
return cc.Node:create()
end)


--[[
-- 页面指示器
--
-- @param params= {
-- 指示器图片
-- more= "", holder= "", cursor="",
--
-- 间隔
-- margin= 5,
--
-- 默认选中
-- default= 1,
--
-- 总数量
-- count= 0,
--
-- 最多显示
-- max= 0,
--
-- 最大宽度或者高度
-- maxSize = 0,
--
-- 指示器方向
-- direction= "horizontal"/"vertical",
-- }
--]]
function PageIndicator:ctor(params)
    if not params then params = NULL end

        local bundle = {
        more= params.more or "c_32.png",
        holder= params.holder or "c_70.png",
        cursor= params.cursor or "c_69.png",
        margin= params.margin or 5,
        default= params.default or 1,
        count= params.count or 1,
        max= params.max or 0,
        maxSize= params.maxSize or 0,
        direction = params.direction or "horizontal",
        }

        self._bundle = bundle
        self._scrollview = nil
        self._holders = {}
        self._cursor = nil

        self:initUI(bundle)
    end


    function PageIndicator:initUI(params)
        if params.count < 1 then return end
            local direction = params.direction or "horizontal"

            -- 使用 scrollview 作为容器
            local scrollview = self._scrollview
            if not scrollview then
                scrollview = ui.newScrollView({direction= direction})
                scrollview:setTouchEnabled(false)
                self:addChild(scrollview)
                self._scrollview = scrollview

                -- 处理滚动事件
                scrollview:addEventListener(function(sender, event)
                if self._left then
                    self._left:setVisible(event ~= ccui.ScrollviewEventType.scrollToTop and event ~= ccui.ScrollviewEventType.scrollToLeft)
                    self._right:setVisible(event ~= ccui.ScrollviewEventType.scrollToBottom and event ~= ccui.ScrollviewEventType.scrollToRight)
                end
            end)
        end
        local container = scrollview:getInnerContainer()

        -- 创建所有指示节点
        local holders = self._holders
        for i=1, params.count do
            local item = holders[i]
            if not item then
                item = cc.Sprite:create(params.holder)
                container:addChild(item)
                table.insert(holders, item)
            end
        end
        for i=#holders, params.count+1, -1 do
            holders[i]:removeFromParent()
            table.remove(holders)
        end
        Ctrl.linearLayout({parent= container, nodes= holders, margin= params.margin, direction= direction, layout= true})

        -- 控制最多显示数量
        if params.maxSize > 0 then
            local max, size = 1, 0
            local cellSize = Ctrl.getImageSize(params.holder)

            if params.direction == "horizontal" then
                size = cellSize.width + params.margin
            else
            size = cellSize.height + params.margin
        end

        while max * size < params.maxSize do
            max = max + 1
        end

        params.max = max - 1
    end

    if params.count < params.max then
        params.max = 0
    end


    if params.max > 0 then
        -- 显示左右指针
        local leftMore, rightMore = self._left, self._right

        if not leftMore then
            leftMore = cc.Sprite:create(params.more)
            leftMore:setScale(0.5)
            self:addChild(leftMore)
            self._left = leftMore

            rightMore = cc.Sprite:create(params.more)
            rightMore:setScale(0.5)
            self:addChild(rightMore)
            self._right = rightMore

            if params.direction == "horizontal" then
                leftMore:setFlippedX(true)
            else
            leftMore:setRotation(-90)
            rightMore:setRotation(90)
        end
    end

    leftMore:setVisible(params.default > params.max)
    rightMore:setVisible(params.default < (params.count-params.max))

    local viewSize
    local cellSize = Ctrl.getImageSize(params.holder)
    if params.direction == "horizontal" then
        viewSize = cc.size(cellSize.width * params.max + params.margin * (params.max-1), cellSize.height)
    else
    viewSize = cc.size(cellSize.width, cellSize.height * params.max + params.margin * (params.max - 1))
end

scrollview:setContentSize(viewSize)

Ctrl.linearLayout({
parent= self,
layout= true,
nodes= {leftMore, scrollview, rightMore},
direction= params.direction, margin= params.margin,
})
else
local viewSize = container:getContentSize()
scrollview:setContentSize(viewSize)
scrollview:align(display.LEFT_BOTTOM, 0, 0)
self:setContentSize(viewSize)

if self._left then self._left:setVisible(false) end
    if self._right then self._right:setVisible(false) end
    end


    -- 指示节点
    local cursor = self._cursor
    if not cursor then
        cursor = cc.Sprite:create(params.cursor)
        container:addChild(cursor, 7)
        self._cursor = cursor
    end

    -- 默认选中
    if params.default < 1 then
        params.default = 1
    elseif params.default > params.count then
    params.default = params.count
end
self:setIndex(params.default, false)

-- 保存状态
self._count = params.count
self._max = params.max
self._index = params.default
end


--[[
-- 设置指示位置
--]]
function PageIndicator:setIndex(index, animate)
    local holder = self._holders[index]
    if not holder then return end

        local duration = 0.2
        local cursor = self._cursor
        local scrollview = self._scrollview
        local container = scrollview:getInnerContainer()

        local viewSize = scrollview:getContentSize()
        local cellSize = cursor:getContentSize()
        local nodeSize = container:getContentSize()

        local direction = scrollview:getDirection()
        local fx, fy = cursor:getPosition()
        local tx, ty = holder:getPosition()
        local cx, cy = container:getPosition()

        cursor:stopAllActions()
        if animate == false then
            cursor:setPosition(tx, ty)
        else
        cursor:runAction(cc.MoveTo:create(duration, cc.p(tx, ty)))
    end

    local offset
    if direction == ccui.ScrollViewDir.horizontal then
        if (tx - viewSize.width) > 0 then
            offset = tx - viewSize.width
        elseif (tx + cx) < cellSize.width/2 then
        offset = tx - cellSize.width
    end

    if offset then
        local percent = (offset+cellSize.width/2) / (nodeSize.width-viewSize.width) * 100.0
        if animate == false then
            scrollview:jumpToPercentHorizontal(percent)
        else
        scrollview:scrollToPercentHorizontal(percent, duration, true)
    end
end
else
if (ty - viewSize.height) > 0 then
    offset = ty - viewSize.height
elseif (ty + cy) < cellSize.height/2 then
offset = ty - cellSize.height
end

if offset then
    local percent = (offset+cellSize.height/2) / (nodeSize.height-viewSize.height) * 100.0
    if animate == false then
        scrollview:jumpToPercentVertical(percent)
    else
    scrollview:scrollToPercentVertical(percent, duration, true)
end
end
end

self._index = index
end


--[[
-- 数量
--]]
function PageIndicator:setCount(count)
    if self._bundle.count == count then return end
        self._bundle.count = count
        self:initUI(self._bundle)
    end


    function PageIndicator:align(anchor, x, y)
        self:setAnchorPoint(display.ANCHOR_POINTS[anchor])
        if x and y then self:setPosition(x, y) end
            return self
        end


        return PageIndicator
