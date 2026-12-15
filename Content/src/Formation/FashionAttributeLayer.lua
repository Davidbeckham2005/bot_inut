--[[
-- 文件名：FashionAttributeLayer.lua
-- 描述：时装加成总览页面
-- 创建人：yejiyun
-- 创建时间：2016.04.25
--]]

local FashionAttributeLayer = class("FashionAttributeLayer", function(params)
local layer
layer = require("Common.ModalColorLayer").new({
bgImage = "c_43.png",
closeBtnImage = "c_15.png",
title = TR("加成总览"),
useBgAsParent = true,
returnAction = function()
layer:removeFromParent()
end
})
return layer
end)

function FashionAttributeLayer:ctor(params)
    self:loadData()
    self:createUI()
end

--加载数据
function FashionAttributeLayer:loadData()
    self.mAttrData = {}
    --加载默认值
    for i, v in pairs(FashionStepRelation.items) do
        local relationModel = v[0]
        local pointStrList = string.split(relationModel.heroAttrStrR, "||")
        for i = 1, table.maxn(pointStrList) do
            local itemStr = string.split(pointStrList[i], ",")
            if table.maxn(itemStr) == 3 then
                if not self.mAttrData[tonumber(itemStr[1])]  then
                    self.mAttrData[tonumber(itemStr[1])] = {}
                end
                if not self.mAttrData[tonumber(itemStr[1])][tonumber(itemStr[2])] then
                    self.mAttrData[tonumber(itemStr[1])][tonumber(itemStr[2])] = 0
                end
            end
        end
    end
    --加载获得时装数据
    for i,v in pairs(NetworkResData:getHeroFashionStepModelList()) do
        local fashionModel = v
        if fashionModel then
            local relationModel = FashionStepRelation.items[fashionModel.FashionModelId][fashionModel.Step]
            local pointStrList = string.split(relationModel.heroAttrStrR, "||")
            for i = 1, table.maxn(pointStrList) do
                local itemStr = string.split(pointStrList[i], ",")
                if table.maxn(itemStr) == 3 then
                    if not self.mAttrData[tonumber(itemStr[1])]  then
                        self.mAttrData[tonumber(itemStr[1])] = {}
                    end
                    if self.mAttrData[tonumber(itemStr[1])][tonumber(itemStr[2])] then
                        self.mAttrData[tonumber(itemStr[1])][tonumber(itemStr[2])] = self.mAttrData[tonumber(itemStr[1])][tonumber(itemStr[2])] + tonumber(itemStr[3])
                    else
                    self.mAttrData[tonumber(itemStr[1])][tonumber(itemStr[2])] = tonumber(itemStr[3])
                end
            end
        end
    end
end
end

--创建界面
function FashionAttributeLayer:createUI()
    local attrTypeName =
    {
    TR("自身"),
    TR("全体"),
    TR("1阵营"),
    TR("2阵营"),
    TR("3阵营"),
    TR("前排"),
    TR("后排"),
    }
    self.mAttrListView = ccui.ListView:create()
    self.mAttrListView:setBounceEnabled(true)
    self.mAttrListView:setTouchEnabled(true)
    self.mAttrListView:setAnchorPoint(cc.p(0, 0))
    self.mAttrListView:setPosition(cc.p(60, 90))
    self.mAttrListView:setContentSize(cc.size(self.mBgSize.width - 120, 340))
    self.mBgSprite:addChild(self.mAttrListView)

    --属性大小
    local size = cc.size(self.mBgSize.width - 120, 250)
    --创建一个属性的小条目
    local function  createAttributeItem(attrName,attrValue)
    local label = ui.newLabel({
    text = string.format("{FFFFFF}%s:{06FF00}%d",attrName,attrValue),
    size = 28 ,
    color = ColorList.ccWhite,
    needOutLine = true,
    align = ui.TEXT_ALIGN_CENTER,
    })
    return label
end
--创建一个属性
local  function createAttribute(attrName, data)
local widget = ccui.Widget:create()
widget:setAnchorPoint(cc.p(0.5, 1))
widget:setContentSize(cc.size(size.width, size.height + 10))
--背景图
local bgSprite = ui.newScale9Sprite("kfpw_26.png")
bgSprite:setContentSize(size.width, size.height)
bgSprite:setPosition(cc.p(size.width / 2 , size.height / 2))
widget:addChild(bgSprite)
--名称
local attrNameLabel = ui.newLabel({
text = attrName,
size = 32 ,
color = ColorList.ccWhite,
needOutLine = true,
align = ui.TEXT_ALIGN_CENTER,
valign = ui.TEXT_VALIGN_TOP,
})
attrNameLabel:setAnchorPoint(cc.p(0, 1))
attrNameLabel:setPosition(cc.p(30, size.height - 15))
widget:addChild(attrNameLabel)
local posY = 180
for i, v in pairs(data) do
    local item = createAttributeItem(FightattrName[i],v)
    item:setPosition(cc.p(size.width / 2, posY))
    widget:addChild(item)
    posY = posY - 70
end
return widget
end
for i, v in pairs(self.mAttrData) do
    local widget = createAttribute(attrTypeName[i], v)
    self.mAttrListView:addChild(widget)
end
end

return FashionAttributeLayer
