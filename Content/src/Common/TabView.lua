--[[
-- 文件名：TabView.lua
-- 描述：创建标签页
-- 创建人：zhangwei
-- 创建时间：2014.09.02
--]]


--require("Cocos2d")
--require("Cocos2dConstants")
local Ctrl = require("Common.Ctrl")


local TabView = class("TabView", function()
    return cc.Node:create()
end)


TabView.eTop = 1
TabView.eRight = 2
TabView.eBottom = 3
TabView.eLeft = 4
TabView.eCenter = 5

local newSpriteTag = 100


--[[
-- 创建标签页，用 x, y 定位置 或者 用 tabPosition 和 tabAlign 定位置
--
-- @param params = {
-- 标签按钮图片
-- normalImage, selectedImage, disabledImage,
-- normalColor, selectedColor, disabledColor,
--
-- 默认显示页面
-- default= 1,
--
-- 标签按钮，text 内容
-- tabList= {{text, tag, x, y}, {}, {}},
--
-- 控制定位
-- tabMargin= 5, tabPosition= TabView.eTop, tabAlign= TabView.eRight,
--
-- 控制标题
-- titlePosRateX = 0.5, titlePosRateY = 0.42,
--
-- 字体大小
-- fontSize = 28
--
-- 检验是否可以切换页面的回调，在切换页面按钮的点击事件中调用
-- checkChangePageHandler = function(index)

-- 控制标签页
-- cellSize= cc.size(0, 0),
-- cellHandler= function(parent, index),
--
-- 标签页切换
-- changedHandler= function(toIndex, fromIndex),
--
-- debug = true/false,
-- }
--]]
function TabView:ctor(params)
    if not params then params = NULL end

    local bundle = {
        -- 按钮图片
        normalImage= params.normalImage or "c_10.png",
        selectedImage= params.selectedImage or "c_9.png",
        disabledImage= params.disabledImage,

        -- 按钮文字颜色
        normalColor= params.normalColor,
        selectedColor= params.selectedColor,
        disabledColor= params.disabledColor,

        -- 标题位置
        titlePosRateX = params.titlePosRateX or 0.5,
        titlePosRateY = params.titlePosRateY or 0.5,

        -- 字体大小
        fontSize = params.fontSize,
        itemScaleY = params.itemScaleY,
        itemScaleX = params.itemScaleX,
        default= params.default or 1,
        cellSize= params.cellSize,
        tabList = params.tabList,
        tabMargin= params.tabMargin or 5,
        tabPosition= params.tabPosition or TabView.eTop,
        tabAlign= params.tabAlign or TabView.eRight,

        debug = params.debug,
    }

    if not bundle.normalColor then
        if bundle.normalImage == "c_10.png" then
            --bundle.normalColor = cc.c3b(0x6A, 0x81, 0x93)
        end
    end

    if not bundle.selectedColor then
        if bundle.selectedImage == "c_9.png" then
            --bundle.selectedColor = cc.c3b(0xEB, 0xF8, 0xFF)
        end
    end

    self._cellHandler = params.cellHandler
    self._changedHandler = params.changedHandler
    self._checkChangePageHandler = params.checkChangePageHandler

    self:initUI(bundle)
end


function TabView:initUI(params)
    local normalImage = params.normalImage
    local selectedImage = params.selectedImage
    local disabledImage = params.disabledImage

    local tabList = params.tabList
    local tabMargin = params.tabMargin
    local tabPosition = params.tabPosition
    local tabAlign = params.tabAlign

    --按钮的Y缩放
    local itemScaleY = params.itemScaleY
    --按钮的X缩放
    local itemScaleX = params.itemScaleX

    local pageSize = params.cellSize
    local buttonSize = Ctrl.getImageSize(normalImage)
    local index = params.default
    local fontSize = params.fontSize or 22
    local fontColor = cc.c3b(255, 255, 255)
    local outlineColor = cc.c4b(0, 0, 0, 255)
    local autoLayout = true

    -- 图片
    self._normalImage = normalImage
    self._selectedImage = selectedImage
    self._disabledImage = disabledImage

    -- 颜色
    self._normalColor = params.normalColor
    self._selectedColor = params.selectedColor
    self._disabledColor = params.disabledColor

    local function clickhandler(sender, event)
        local tempIndex = sender:getTag()
        if self._checkChangePageHandler and not self._checkChangePageHandler(tempIndex) then
            print("clickhandler not allow change page, so return")
            return
        end
        self:switchPage(tempIndex)
    end

    local nodes = {}
    for i, v in ipairs(tabList) do
        local tag = v.tag or i

        local item = ui.newButton({
            normalImage= normalImage, lightedImage= selectedImage, disabledImage= disabledImage,
            text= v.text, fontSize= fontSize, textColor= fontColor, outlineColor= outlineColor,
            titlePosRateX= params.titlePosRateX, titlePosRateY= params.titlePosRateY,
            clickAction= clickhandler,
        })

        if itemScaleY then
            item:setScaleY(itemScaleY)
        end
        if itemScaleX then
            item:setScaleX(itemScaleX)
        end

        item:setTag(tag)

        if v.x and v.y then
            item:align(display.LEFT_BOTTOM, v.x, v.y)
            self:addChild(item)
            autoLayout = false
        end

        if v.default then
            index = tag
        end
        table.insert(nodes, item)
    end


    local pagex, pagey, totalSize = 0, 0, pageSize
    if autoLayout then
        -- top, right, bottom, left
        local direction
        local nodeSize
        local align = 0
        local x, y = 0, 0
        local tabx, taby = 0, 0

        if tabPosition == TabView.eTop or tabPosition == TabView.eBottom then
            direction = "horizontal"
            nodeSize = cc.size(pageSize.width, buttonSize.height)
            totalSize = cc.size(pageSize.width, pageSize.height+buttonSize.height)
            align = tabPosition == TabView.eTop and display.CENTER_BOTTOM or display.CENTER_TOP

            if tabPosition == TabView.eTop then
                tabx, taby = 0, pageSize.height
                pagex, pagey = 0, 0
            else
                tabx, taby = 0, 0
                pagex, pagey = 0, buttonSize.height
            end

            if tabAlign == TabView.eLeft then
                tabAlign = display.LEFT_BOTTOM
                x, y = 0, 0
            elseif tabAlign == TabView.eCenter then
                tabAlign = display.CENTER_BOTTOM
                x, y = nodeSize.width/2, 0
            else
                tabAlign = display.RIGHT_BOTTOM
                x, y = nodeSize.width, 0
            end
        else
            direction = "vertical"
            nodeSize = cc.size(buttonSize.width, pageSize.height)
            totalSize = cc.size(pageSize.width+buttonSize.width, pageSize.height)
            align = tabPosition == TabView.eLeft and display.RIGHT_CENTER or display.LEFT_CENTER

            if tabPosition == TabView.eLeft then
                tabx, taby = 0, 0
                pagex, pagey = buttonSize.width, 0
            else
                tabx, taby = pageSize.width, 0
                pagex, pagey = 0, 0
            end

            if tabAlign == TabView.eTop then
                tabAlign = display.TOP_LEFT
                x, y = 0, nodeSize.height
            elseif tabAlign == TabView.eCenter then
                tabAlign = display.CENTER_LEFT
                x, y = 0, nodeSize.height/2
            else
                tabAlign = display.BOTTOM_LEFT
                x, y = 0, 0
            end
        end

        local container = cc.Node:create()
        container:setContentSize(nodeSize)
        container:setPosition(tabx, taby)
        self:addChild(container)

        local tabNode = Ctrl.linearLayout({
            direction= direction, nodes= nodes, margin= params.tabMargin, align= align,
        })
        tabNode:setAnchorPoint(display.ANCHOR_POINTS[tabAlign])
        tabNode:setPosition(x, y)
        container:addChild(tabNode)
    end

    local pageNode = Ctrl.newNode(params.debug)
    pageNode:setContentSize(pageSize)
    pageNode:setPosition(pagex, pagey)
    self:addChild(pageNode)
    self._page = pageNode

    self:setContentSize(totalSize)

    self._tabs = nodes
    for i, v in pairs(self._tabs) do
        local position = {}
        position.x ,position.y = v:getPosition()
        v.orignPos = cc.p(position.x, position.y)
        v.tempPos = cc.p(position.x, position.y)
    end
    self:switchPage(index)
end


--[[
-- 切换页面
--]]
function TabView:switchPage(tag)
    if tag == self._index then return end

    local tabs = self._tabs
    local page = self._page

    for i, v in ipairs(tabs) do
        if v:getTag() == tag then
            v:loadTextureNormal(self._selectedImage)
            v:loadTexturePressed(self._selectedImage)
            v:setTitleColor(self._selectedColor or ColorList.ccWhite)
        else
            v:loadTextureNormal(self._normalImage)
            --v:loadTexturePressed(self._selectedImage)
            v:setTitleColor(self._normalColor or ColorList.ccWhite)
        end
    end

    page:removeAllChildren()
    self._index = tag
    if self._cellHandler then self._cellHandler(page, tag) end
    if self._changedHandler then self._changedHandler(tag, self._index) end
end


--[[
-- 重新加载当前页
--]]
function TabView:reloadPage()
    local page = self._page
    page:removeAllChildren()
    if self._cellHandler then self._cellHandler(page, self._index) end
end


--[[
-- 定位
--]]
function TabView:align(anchor, x, y)
    self:setAnchorPoint(display.ANCHOR_POINTS[anchor])
    if x and y then self:setPosition(x, y) end
    return self
end


--[[
-- 获取标签按钮的数组
--]]
function TabView:getTabs()
    return self._tabs
end


--[[
-- 获取当前页的tag
--]]
function TabView:getIndex()
    return self._index
end


--[[
-- 获取 parent
--]]
function TabView:getPage()
    return self._page
end


--[[
-- 控制标签按钮
--]]
function TabView:setTabEnabled(tag, enabled)
    for i, v in ipairs(self._tabs) do
        if v:getTag() == tag then
            v:setTouchEnabled(enabled)
            if enabled then
                v:setTitleColor(self._normalColor or ColorList.ccWhite)
            else
                v:setTitleColor(self._disabledColor or ColorList.ccWhite)
            end
            break
        end
    end
end

--[[
-- 控制标签按钮(是否显示)
--]]
function TabView:setTabVisibled(tag, enabled)
    for i, v in ipairs(self._tabs) do
        if v:getTag() == tag then
            v:setVisible(enabled)
            break
        end
    end

    local k = 0
    for i = 1,#self._tabs do
        local item = self._tabs[i]
        if not item:isVisible() then
            k = k + 1
        else
            item:setPosition(self._tabs[i - k].tempPos)
            local btnPosX,btnPosY = item:getPosition()
            self._tabs[i].orignPos = cc.p(btnPosX,btnPosY)
        end
    end
end

--[[
--设置按钮文字
-- ]]
function TabView:setTitle(tag,text)
    for i, v in ipairs(self._tabs) do
        if v:getTag() == tag then
            v:setTitleText(text)
            break
        end
    end

end


--[[
-- 气泡
--  value ->  小于0不显示气泡   等于0只显示气泡不显示数量   大于0显示气泡和数量
--]]
function TabView:setBubbleNumber(tag, value)
    local old = 0

    for i, v in ipairs(self._tabs) do
        if v:getTag() == tag then
            if not v._bubble then
                local bubble = Ctrl.newBubble()
                local size = v:getContentSize()
                bubble:setPosition(size.width - 10, size.height - 5)
                v:addChild(bubble)
                v._bubble = bubble
            end
            old = v._bubble:getValue()
            v._bubble:setValue(value)
            break
        end
    end

    return old
end


--[[
-- 气泡
--]]
function TabView:getBubbleNumber(tag)
    local value = 0
    for i, v in ipairs(self._tabs) do
        if v:getTag() == tag then
            if v._bubble then value = v._bubble:getValue() end
            break
        end
    end
    return value
end

--[[
--new标志
-- ]]
function TabView:setNewSprite(tag)
    local old = 0
    for i, v in ipairs(self._tabs) do
        if v:getTag() == tag then
            if not v._bubble then
                local new = ui.createNewSprite()
                local size = v:getContentSize()
                new:setPosition(size.width - 10, size.height - 5)
                v:addChild(new)
                new:setTag(newSpriteTag)
            end
            break
        end
    end

    return old
end

--[[
--移除new标志
-- ]]

function TabView:moveNewSprite()
    local old = 0
    for i, v in ipairs(self._tabs) do
            if v:getChildByTag(newSpriteTag) then
                v:getChildByTag(newSpriteTag):removeFromParent()
--            if not v._bubble then
--                local new = ui.createNewSprite()
--                local size = v:getContentSize()
--                new:setPosition(size.width - 10, size.height - 5)
--                v:addChild(new)
--                new:setTag(100)
--            end
            end
    end

    return old
end



return TabView
