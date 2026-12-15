--[[
-- 文件名：HeroListBaseLayer.lua
-- 描述：选择领主将|好友列表 基类
-- 创建人：杨科
-- 创建时间：2015.05.22
--]]

local Ctrl = require("Common.Ctrl")

local cntOfRow = 4 -- 4行
local cntOfCol = 2 -- 2列
local cntPerPage = cntOfRow * cntOfCol -- 每页数量

local HeroListBaseLayer = class("HeroListBaseLayer", function(params)
local layer = require("Common.ModalColorLayer").new({
color4B       = cc.c4b(0, 0, 0, 80),
bgImage       = "c_25.jpg",
title         = params.title,
closeBtnImage = "c_15.png",
onCloseCallback = params.closeCallback,
})

local function onNodeEvent(event)
if ("enterTransitionFinish" == event) and (layer.onEnterTransitionFinish) then
    layer:onEnterTransitionFinish()
end
end
layer:registerScriptHandler(onNodeEvent)

return layer
end)

function HeroListBaseLayer:ctor()
    print("HeroListBaseLayer:ctor()")
    self.mCntOfRow = cntOfRow
    self.mCntOfCol = cntOfCol
    self.mCntPerPage = cntPerPage
    self:setData(self:fakeData())

    self:createUI()
end

function HeroListBaseLayer:fakeData()
    return {}
end

function HeroListBaseLayer:setData(data)
    self.mDataList = data or {}
end

function HeroListBaseLayer:createUI()
    local bgGndSprite = cc.Sprite:create("c_50.jpg")
    bgGndSprite:setAnchorPoint(cc.p(0.5, 0))
    bgGndSprite:setPosition(self.mBgSize.width / 2, 10)
    self.mBgSprite:addChild(bgGndSprite)

    local bgGndSize = Ctrl.getImageSize("c_50.jpg")
    self.mPageView = self:createPageView(cc.size(bgGndSize.width - 10, bgGndSize.height - 10))
    self.mPageView:setAnchorPoint(cc.p(0.5, 0))
    self.mPageView:setPosition(self.mBgSize.width / 2 + 1, 15)
    self.mBgSprite:addChild(self.mPageView)
end

function HeroListBaseLayer:createPageView(viewSize)
    local pageView = require("Common.PageView").new{
    pageSize          = viewSize,
    pageCount         = self:calcPageCount(),
    numberHandler     = function()
    return self:calcPageCount()
end,
cellHandler       = function(parent, pageIdx)
-- 创建page页内容
local pageContext = self:createPageContext(viewSize, pageIdx)
parent:addChild(pageContext)
end,
changedHandler    = function(to, from)
-- pass
end,
}

return pageView
end

function HeroListBaseLayer:calcPageCount()
    return math.ceil(#self.mDataList / cntPerPage)
end

function HeroListBaseLayer:createPageContext(viewSize, pageIdx)
    local layer = cc.Node:create()
    layer:setContentSize(viewSize)

    local items = {}
    local itemSize = cc.size(viewSize.width / cntOfCol, viewSize.height / cntOfRow)

    -- 创建分割线的SpriteBatchNode放在layer上
    local lineBatchNode = cc.SpriteBatchNode:create("c_40.png", 1)
    layer:addChild(lineBatchNode, 1)

    -- 创建资质、等级背景
    local frameBatchNode = cc.SpriteBatchNode:create("dz_4.png", 2)
    layer:addChild(frameBatchNode)

    local baseIndex = cntPerPage * (pageIdx - 1)
    for i = 1, cntPerPage do
        local data = self.mDataList[baseIndex + i]
        if not data then
            break
        end

        -- 当前列、行
        local col = i % cntOfCol
        if col == 0 then
            col = 2
        end
        local row = math.ceil(i / cntOfCol)

        local nodePos = cc.p((col - 0.5) * itemSize.width, viewSize.height - row * itemSize.height)

        -- 分割线;lineBatchNode放在layer上
        local lineSprite = cc.Sprite:createWithTexture(lineBatchNode:getTexture())
        lineSprite:setAnchorPoint(cc.p(0.5, 0))
        lineSprite:setPosition(nodePos)
        lineSprite:setScaleX(2)
        lineBatchNode:addChild(lineSprite, 1)

        -- 创建node
        local node = cc.Node:create()
        table.insert(items, node)
        node:setContentSize(itemSize)
        node:setAnchorPoint(cc.p(0.5, 0))
        node:setPosition(nodePos)
        layer:addChild(node, 1) -- 层级1，摆在frameSprite上层

        self:createItemContext(node, data, frameBatchNode)
    end

    return layer, items
end

function HeroListBaseLayer:createItemContext(node, heroData, frameBatchNode)
    dump("Error: please overwrite HeroListBaseLayer:createItemContext")
end

return HeroListBaseLayer
