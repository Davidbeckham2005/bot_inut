--
-- Author: Your Name
-- Date: 2016-01-27 19:10:21
--

-- sz_06.png

local FashionInfoLayer = class("FashionInfoLayer", function(params)
return CCLayerExtend.extend(require("Common.ModalColorLayer").new{
bgImage         = "sz_06.png",
closeBtnImage   = "c_15.png",
title           = TR("套装查看"),
})
end)


--[[
params:
{
modelID:    时装选择包ID
}
]]
function FashionInfoLayer:ctor(params)
    require("Config.GoodsModel")
    require("Config.FashionModel")

    local outGoodsModel = GoodsModel.items[params.modelID]
    local goodsOutputRelation = GoodsOutputRelation.items[outGoodsModel.goodsOutputOddsCode]

    local pos = {
    [1] = cc.p(155, self.mBgSize.height / 2 + 30),
    [2] = cc.p(self.mBgSize.width - 155, self.mBgSize.height / 2 + 30),
    }
    for i, v in pairs(goodsOutputRelation) do
        local fashionModel = FashionModel.items[v.outputModelID]
        if fashionModel then
            local sp = ui.newSprite(fashionModel.prPic .. ".png")
            sp:setPosition(pos[i])
            self.mBgSprite:addChild(sp)

            local cnt = NetworkResData:getHeroFashionCountByModelId(v.outputModelID)
            if cnt > 0 then
                -- 已拥有
                local tag = ui.newSprite("sz_09.png")
                tag:setAnchorPoint(cc.p(0, 1))
                tag:setPosition(0, sp:getContentSize().height)
                sp:addChild(tag)
            end
        end
    end

    self.mTitleLabel:setPosition(cc.p(self.mBgSize.width / 2, self.mBgSize.height + 20))
    self.mCloseButton:setPosition(cc.p(self.mBgSize.width, self.mBgSize.height + 20))

    local label = ui.newLabel{
    text        = TR("使用后可从上面物品任选其一"),
    font        = _FONT_PANGWA,
    needOutLine = true,
    size        = 26,
    x           = self.mBgSize.width / 2,
    y           = 50,
    }
    self.mBgSprite:addChild(label)
end

return FashionInfoLayer
