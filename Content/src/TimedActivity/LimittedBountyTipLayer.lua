---[[
-- 文件名：LimittedBountyTipLayer.lua
-- 描述：限时赏金提示页面
-- 创建人：yejiyun
-- 创建时间：2016.05.13
--]]

local LimittedBountyTipLayer = class("LimittedBountyTipLayer", function(params)
local layer
layer = require("Common.ModalColorLayer").new({
bgImage = params and params.bgFile or "xshd_81.png",
closeBtnImage = "c_15.png",
closeBtnPos      = cc.p(810, 330),
returnAction = function()
layer:removeFromParent()
end
})
return layer
end)

function LimittedBountyTipLayer:ctor(params)
    if params and params.jump then
        local btn = ui.newButton{
        normalImage = "c_7.png",
        text        = TR("立即前往"),
        textColor   = ColorList.ccBtnText,
        position    = cc.p(520, 145),
        clickAction = params.jump,
        }
        self.mBgSprite:addChild(btn)
    end
    --self.mBgSprite:setPosition(display.cx, display.cy + 50 * Adapter.MinScale)

    self:createRewardsList(params and params.rewards
    or AnalysisStrResList(LimitthebountyModel.items[1].reward))
end

function LimittedBountyTipLayer:createRewardsList(rewards)
    require("Config.LimitthebountyModel")

    local list = ccui.ListView:create()
    list:setBounceEnabled(true)
    list:setTouchEnabled(true)
    list:setContentSize(math.min(#rewards * 120, 440), 150)
    list:setAnchorPoint(cc.p(0.5, 0))
    list:setPosition(520, 170)
    list:setDirection(ccui.ListViewDirection.horizontal)
    self.mBgSprite:addChild(list)

    for k, v in pairs(rewards) do
        local item = ccui.Widget:create()
        item:setContentSize(cc.size(120, 130))

        local node = require("Common.CardNode").new()

        node:setCardData({
        resourceTypeSub = v.resourcetypeSub,
        modelId         = v.modelId,
        num             = v.count,
        cardShowAttrs   = {CardShowAttr.eName, CardShowAttr.eNum
        , CardShowAttr.eBorder},
        })

        node:setPosition(60, 68)
        item:addChild(node)

        list:pushBackCustomItem(item)
    end
end

return LimittedBountyTipLayer
