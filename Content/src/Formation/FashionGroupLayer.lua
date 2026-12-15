--[[
文件名：FashionLayer.lua
描述：时装套装展示页
创建人：shuaixitao
创建时间：2016.01.25
--]]

local FashionGroupLayer = class("FashionGroupLayer", function(params)
local layer
layer = require("Common.ModalColorLayer").new({
bgImage = "sz_14.jpg",
closeBtnImage = "c_15.png",
useBgAsParent = true,
returnAction = function()
if params.callback then
    params.callback()
end
layer:removeFromParent()
end
})
layer.mBgSprite:setOpacity(0)
return layer
end)

function FashionGroupLayer:ctor()

    self.mPalyerFashion = NetworkResData:getHeroFashionList()

    local listView = ccui.ListView:create()
    listView:setDirection(ccui.ScrollViewDir.horizontal)
    listView:setBounceEnabled(true)
    listView:setContentSize(cc.size(1136, 520))
    listView:setAnchorPoint(cc.p(0.5,0.5))
    listView:setPosition(cc.p(self.mBgSize.width/2, 320))
    self.mBgSprite:addChild(listView)

    for k, v in pairs(FashionPrRelation.items) do
        local layout = ccui.Layout:create()
        layout:setContentSize(cc.size(612, 484))
        listView:pushBackCustomItem(layout)

        local bgCell = cc.Sprite:create("sz_06.png")
        bgCell:setPosition(cc.p(612/2, 484/2))
        layout:addChild(bgCell)

        local members = string.split(v.memberS,",")
        for idx = 1, 2 do
            local id = tonumber(members[idx])
            local icon = FashionModel.items[id].prPic..".png"
            local fashion = cc.Sprite:create(icon)
            fashion:setPosition(cc.p(153 + (idx - 1) * 282, 484 * 0.55))
            bgCell:addChild(fashion)
        end

        local label = ui.newLabel({
        text = TR("属性加成对全部上阵人员有效"),
        size = 24,
        color = ColorList.ccGold,
        font = _FONT_PANGWA,
        needOutLine = true,
        })
        label:setPosition(cc.p(591/2, 60))
        bgCell:addChild(label)

        local label2 = ui.newLabel({
        text = v.intro,
        size = 22,
        color = ColorList.ccBlack,
        })
        label2:setPosition(cc.p(591/2, 30))
        bgCell:addChild(label2)
    end

    -- 显示一个期待页面
    local layout = ccui.Layout:create()
    layout:setContentSize(cc.size(612, 484))
    listView:pushBackCustomItem(layout)

    local bgCell = cc.Sprite:create("sz_06.png")
    bgCell:setPosition(cc.p(612/2, 484/2))
    layout:addChild(bgCell)
    for i = 1, 2 do
        local temp = cc.Sprite:create("sz_10.png")
        temp:setPosition(cc.p(153 + (i - 1) * 282, 484 * 0.55))
        bgCell:addChild(temp)
    end
end

function FashionGroupLayer:exist(modelId)
    for k, v in pairs(self.mPalyerFashion) do
        if v.FashionModelId == modelId then
            return true
        end
    end
    return false
end

return FashionGroupLayer
