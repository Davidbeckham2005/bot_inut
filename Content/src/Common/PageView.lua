--[[
-- 文件名：PageView.lua
-- 描述：分页显示
-- 创建人：zhangwei
-- 创建时间：2014.09.02
--]]


local Ctrl = require("Common.Ctrl")


local PageView = class("PageView", function()
    return cc.Node:create()
end)


--[[
-- 分页显示，传 pageCount 或者 dataset 或者 numberHandler 控制分页显示
-- 参数都是可选的
--
-- @param params= {
-- 页面大小
-- pageSize= cc.size(),
--
-- 默认页面
-- default= 1,
--
-- 分页数量
-- pageCount= 1,
--
-- 数据源
-- dataset= {},
--
-- 分页数量
-- numberHandler = function(pageview),
--
-- 创建页面
-- cellHandler= function(parent, index, model),
--
-- 页面切换
-- changedHandler= function(toIndex, fromIndex).
--
-- indicator = "page"/"cursor",
-- }
--]]
function PageView:ctor(params)
    if not params then params = NULL end

    local bundle = {
        default        = params.default or 1,
        pageSize       = params.pageSize,
        pageCount      = params.pageCount or 0,
        dataset        = params.dataset,
        numberHandler  = params.numberHandler,
        cellHandler    = params.cellHandler,
        changedHandler = params.changedHandler,
        indicator      = params.indicator,
    }

    -- 参数
    self._bundle = bundle
    -- 内部控件
    self._pageview = nil

    -- 指示控件
    self._leftIndicator = nil
    self._indicator = nil
    self._rightIndicator = nil

    -- 当前索引
    self._index = 0
    -- 页面数量
    self._count = 0
    -- 页面容器
    self._pages = {}

    self:initUI(bundle)
end

--------------------------------------------------------------------------------
-- public method
--------------------------------------------------------------------------------

--[[
-- @function 是否可以触摸
--]]
function PageView:setTouchEnabled(enabled)
    self._pageview:setTouchEnabled(enabled)
end

--[[
-- 切换到指定页
-- @index = pageIndex,
-- @animate = scrollAnimate,
--]]
function PageView:scrollToPage(index, animate)
    if index < 1 or index > self._count then return end

    self:loadCurrentPages(index)
    self._pageview:scrollToPage(index - 1, animate)
    -- Axmol 2.x PageView:setCurrentPageIndex (when animate == false) does not fire PageViewEventType.turning
    if animate == false and self._index ~= index then
        self:_applyPageChanged(index)
    end
end

--[[
-- @function 当前页面索引
--]]
function PageView:getCurPageIndex()
    return self._index
end

--[[
-- @function 获取某一页的容器
-- @param index 索引，从1开始
--]]
function PageView:getPage(index)
    return self._pages[index]
end

--[[
-- @function 设置滑动翻页距离
-- ]]
function PageView:setCustomScrollThreshold(number)
    self._pageview:setCustomScrollThreshold(number)
end

--[[
-- @function 刷新数据
-- @param data = pageCount or dataset
-- @param retain
--]]
function PageView:reloadData(data, retain)
    local typename = type(data)
    local bundle = self._bundle

    if typename == "number" then
        bundle.pageCount = data
    elseif typename == "table" then
        bundle.dataset = data
    end

    -- restore page index
    if retain then
        bundle.default = self._index
    else
        bundle.default = 0
    end
    self._index = 0

    self:initUI(bundle)
end

--[[
-- @function 定位
--]]
function PageView:align(anchor, x, y)
    self:setAnchorPoint(display.ANCHOR_POINTS[anchor])
    if x and y then self:setPosition(x, y) end
    return self
end

--------------------------------------------------------------------------------
-- private method
--------------------------------------------------------------------------------

--[[
-- @function 初始化界面
--]]
function PageView:initUI(params)
    local numberHandler = params.numberHandler
    local pageCount = params.pageCount
    local pageSize = params.pageSize
    local dataset = params.dataset
    local indicator = params.indicator
    local pageview = self._pageview

    if dataset then
        pageCount = #dataset
    elseif numberHandler then
        pageCount = numberHandler(self)
    end

    if params.default > pageCount then
        params.default = pageCount
    elseif params.default < 1 then
        params.default = 1
    end

    if indicator == "cursor" then
        if not self._leftIndicator then
            local leftIndicator = ui.newButton({
                normalImage = "c_59.png",
                clickAction = function(sender, event)
                    self:scrollToPage(self._index - 1)
                end,
            })
            leftIndicator:runAction(cc.RepeatForever:create(cc.Sequence:create({
                cc.MoveBy:create(0.5, cc.p(-20, 0)), cc.MoveBy:create(0.5, cc.p(20, 0))
            })))
            leftIndicator:setVisible(params.default ~= 1)
            self:addChild(leftIndicator)
            self._leftIndicator = leftIndicator

            local rightIndicator = ui.newButton({
                normalImage = "c_59.png",
                clickAction = function(sender, event)
                    self:scrollToPage(self._index + 1)
                end,
            })
            rightIndicator:runAction(cc.RepeatForever:create(cc.Sequence:create({
                cc.MoveBy:create(0.5, cc.p(20, 0)), cc.MoveBy:create(0.5, cc.p(-20, 0))
            })))
            rightIndicator:setVisible(params.default ~= pageCount)
            rightIndicator:setRotation(180)
            self:addChild(rightIndicator)
            self._rightIndicator = rightIndicator
        end
    else
        local indicator = self._indicator
        if not indicator then
            indicator = require("Common.PageIndicator").new({
                default   = params.default, 
                count     = pageCount, 
                maxSize   = pageSize.width, 
                direction = "horizontal",
            })
            self:addChild(indicator)
            self._indicator = indicator
        else
            indicator:setCount(pageCount)
            indicator:setIndex(params.default, false)
        end
    end

    if not pageview then
        pageview = ccui.PageView:create()
        self:addChild(pageview)
        self._pageview = pageview

        -- set page size
        pageview:setContentSize(pageSize)
        if pageSize.width / 3 > 80 then
            pageview:setCustomScrollThreshold(80)
        end
        -- scroll event
        pageview:addEventListener(handler(self, self.handlePageEvent))
    end
    self:updateLayout(pageSize)

    -- create pages
    local pages = self._pages
    for i = 1, pageCount do
        local page = pages[i]
        if not page then
            page = ccui.Layout:create()
            page:setContentSize(pageSize)
            pageview:addPage(page)
            table.insert(pages, page)
        else
            page:removeAllChildren()
        end
        page._loaded = false
    end

    for i = #pages, pageCount + 1, -1 do
        pageview:removePageAtIndex(i - 1)
        table.remove(pages)
    end

    self._count = pageCount
    if pageCount > 0 then
        pageview:scrollToPage(params.default - 1, false)
        -- On Axmol 2.x, setCurrentPageIndex / scrollToPage(idx, false) does not fire turning event
        -- during initUI, leaving pages unloaded and changedHandler uncalled (e.g. HeroUpdateScene Tăng Lv).
        if self._index ~= params.default then
            self:_applyPageChanged(params.default)
        end
    end
end

function PageView:_applyPageChanged(index)
    if index < 1 or index > self._count then return end
    if index == self._index then return end

    local saved = self._index
    self._index = index

    -- 滑动时加载页面
    self:loadCurrentPages(index)

    if self._indicator then
        self._indicator:setIndex(index)
    end

    if self._leftIndicator and self._rightIndicator then
        self._leftIndicator:setVisible(index ~= 1)
        self._rightIndicator:setVisible(index ~= self._count)
    end

    if self._bundle.changedHandler then
        self._pageview:runAction(cc.Sequence:create({
            cc.DelayTime:create(0.05),
            cc.CallFunc:create(function()
                if self._bundle and self._bundle.changedHandler then
                    self._bundle.changedHandler(index, saved)
                end
            end)
        }))
    end
end

--[[
-- @function 处理事件
--]]
function PageView:handlePageEvent(sender, event)
    if event == ccui.PageViewEventType.turning then
        local index = sender:getCurPageIndex() + 1
        self:_applyPageChanged(index)
    end
end

--[[
-- @function update page layout
--]]
function PageView:updateLayout(pageSize)
    local pageview = self._pageview
    local indicator = self._indicator
    local leftIndicator = self._leftIndicator
    local rightIndicator = self._rightIndicator

    if indicator then
        local indicatorSize = indicator:getContentSize()

        local nodeSize = cc.size(math.max(pageSize.width, indicatorSize.width), pageSize.height+indicatorSize.height)
        self:setContentSize(nodeSize)

        pageview:setPosition(0, indicatorSize.height)
        indicator:setPosition((nodeSize.width-indicatorSize.width)/2, 0)
    elseif leftIndicator and rightIndicator then
        local indicatorSize = leftIndicator:getContentSize()

        local nodeSize = cc.size(
            pageSize.width + indicatorSize.width + indicatorSize.width,
            math.max(pageSize.height, indicatorSize.height)
        )
        self:setContentSize(nodeSize)
        pageview:setPosition(indicatorSize.width, 0)

        leftIndicator:setPosition(indicatorSize.width/2, nodeSize.height/2)
        rightIndicator:setPosition(indicatorSize.width*1.5+pageSize.width, nodeSize.height/2)
    end
end

--[[
-- @function 显示时加载页面
--]]
function PageView:loadCurrentPages(index)
    local pages = self._pages
    local dataset = self._bundle.dataset or NULL
    local cellHandler = self._bundle.cellHandler

    -- 加载三个页面
    for i = index - 1, index + 1 do
        local page = pages[i]
        if page and not page._loaded then
            cellHandler(page, i, dataset[i])
            page._loaded = true
        end
    end
end

return PageView