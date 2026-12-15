--[[
-- 文件名：FashionResolveLayer.lua
-- 描述：时装分解页面
-- 创建人：yejiyun
-- 创建时间：2016.04.25
--]]

local FashionResolveLayer = class("FashionAttributeLayer", function(params)
local layer
layer = require("Common.ModalColorLayer").new({
color4B = cc.c4b(0, 0, 0, 200),
title = TR("分解"),
bgImage = "c_43.png",
closeBtnImage = "c_15.png",
returnAction = function()
layer:removeFromParent()
end
})
return layer
end)


function FashionResolveLayer:ctor(params)
    self.mCallBack = params and params.callback
    self.mFashionModelId = params and params.fashionModelId
    self:createUI()
end

--创建界面
function FashionResolveLayer:createUI()
    --提示文本
    local tipLabel = ui.newLabel({
    text = TR("分解可获得以下道具"),
    size = 20,
    color = ColorList.ccLabelText,
    needOutLine = true,
    })
    tipLabel:setPosition(cc.p(self.mBgSize.width / 2, 350))
    self.mBgSprite:addChild(tipLabel)
    --创建分解产出物品
    local fashionModel = FashionModel.items[self.mFashionModelId]
    local pointStrList = string.split(fashionModel.decompose, "||")
    local itemStr = string.split(pointStrList[1], ",")
    if table.maxn(itemStr) == 3 then
        local card = createCardNode({
        resourceTypeSub = tonumber(itemStr[1]),
        modelId = tonumber(itemStr[2]),
        num = tonumber(itemStr[3]),
        isTouch = true,
        cardShowAttrs = {CardShowAttr.eName, CardShowAttr.eBorder, CardShowAttr.eNum},
        })
        card:setPosition(cc.p(self.mBgSize.width / 2, 270))
        self.mBgSprite:addChild(card)
    end
    --取消按钮
    local btnCancle = ui.newButton({
    normalImage = "c_7.png",
    text = TR("取消"),
    fontSize = 25,
    textColor = ColorList.ccBtnText,
    outlineColor = ColorList.ccOutline,
    outlineSize = 2,
    position = cc.p(self.mBgSize.width / 2 - 100, 150),
    clickAction = function()
    self:removeFromParent()
end
})
self.mBgSprite:addChild(btnCancle)
--确定按钮
local btnOk = ui.newButton({
normalImage = "c_7.png",
text = TR("确定"),
fontSize = 25,
textColor = ColorList.ccBtnText,
outlineColor = ColorList.ccOutline,
outlineSize = 2,
position = cc.p(self.mBgSize.width / 2 + 100, 150),
clickAction = function()
if self.mCallBack then
    self.mCallBack()
end
self:removeFromParent()
end
})
self.mBgSprite:addChild(btnOk)
end

return FashionResolveLayer
