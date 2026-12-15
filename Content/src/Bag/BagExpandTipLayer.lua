--[[
文件名：BagExpandTipLayer
描述：  扩充背包的提示
创建人：yangke (大)
创建时间：2014.09.11
-- ]]

local Ctrl = require("Common.Ctrl")

local BagExpandTipLayer = class("BagExpandTipLayer", function()
return CCLayerExtend.extend(require("Common.ModalColorLayer").new{
bgImage         = "c_43.png",
closeBtnImage   = "c_15.png",
title           = TR("扩充背包"),
})
end)

local BUTTON_POS_Y = 130

--[[
-- <params>:
-- {
--      <bagModelID>        背包模型ID
--      <successCallback>   背包扩展后回调     successCallback(newBagInfo)
-- }
-- ]]
function BagExpandTipLayer:ctor(params)
    self.mSuccessCallback = params.successCallback

    local allBagData = NetworkResData:getAllBagInfo()
    local bagData = allBagData and allBagData[params.bagModelID]
    self:createUI(bagData)
end

function BagExpandTipLayer:createUI(bagData)
    require("Config.BagExpandUseRelation")
    require("Config.BagModel")

    local text
    local diamondNeed

    if not bagData then
        return
    end
    local maxExpand = table.maxn(BagExpandUseRelation.items)
    local expandNum = tonumber(bagData.ExpandNum) or 0
    if expandNum >= maxExpand then
        expandNum = math.max(0, maxExpand - 1)
    end

    local diamondImg = GetPlayerAttrImage(ResourcetypeSub.eDiamond)
    local colorRedWine = "{8A0604}"

    local label = ui.newLabel{
    text    = string.format(TR("拥有{%s}%s%s"), diamondImg, colorRedWine, Ctrl.getItemCount{type = ResourcetypeSub.eDiamond}),
    color   = ColorList.ccBlack,
    size    = 26,
    x       = self.mBgSize.width / 2 - 165,
    y       = self.mBgSize.height / 2 + 100,
    }
    label:setAnchorPoint(cc.p(0, 0.5))
    self.mBgSprite:addChild(label)

    local nextCfg = BagExpandUseRelation.items[expandNum + 1] or BagExpandUseRelation.items[maxExpand]
    local expandCharge = nextCfg and nextCfg.useDiamondNum or 200
    local model = BagModel.items[bagData.BagModelId] or { perExpandSize = 5, name = "" }
    diamondNeed = expandCharge

    local colorRedWine = "{8A0604}"
    text = string.format(TR("你确定要花费%s%d%s{%s}\n增加%s%d%s个%s%s%s背包空位吗?"),
    colorRedWine, expandCharge, ColorList.black, diamondImg,
    colorRedWine, model.perExpandSize, ColorList.black,
    colorRedWine, model.name, ColorList.black)
    local label = ui.newLabel{
    text = text,
    size = 30,
    color = ColorList.ccBlack,
    dimensions = cc.size(330, 0),
    align = ui.TEXT_ALIGN_LEFT,
    valign = ui.TEXT_VALIN_TOP,
    x = self.mBgSize.width / 2,
    y = self.mBgSize.height / 2 + 50,
    }
    label:setAnchorPoint(cc.p(0.5, 1))
    self.mBgSprite:addChild(label)

    -- 确定
    local btnOK = ui.newButton{
    normalImage = "c_7.png",
    text        = TR("确定"),
    textColor   = ColorList.ccWhite,
    outlineColor= ColorList.ccOutline,
    fontSize    = 30,
    position    = cc.p(self.mBgSize.width / 2 + 100, BUTTON_POS_Y),
    clickAction = function()
    if not BagExpandUseRelation.items[expandNum + 1] then
        return self:removeFromParent()
    end
    if Ctrl.isItemEnough({ resourcetypeSub = ResourcetypeSub.eDiamond, count = diamondNeed}) then
        self:requestExpandBag(bagData.BagModelId)
    end
end
}
self.mBgSprite:addChild(btnOK)

-- 取消
local btnCancel = ui.newButton{
normalImage = "c_7.png",
text        = TR("取消"),
textColor   = ColorList.ccWhite,
outlineColor= ColorList.ccOutline,
fontSize    = 30,
position    = cc.p(self.mBgSize.width / 2 - 100, BUTTON_POS_Y),
clickAction = function()
self:removeFromParent()
end
}
self.mBgSprite:addChild(btnCancel)

if not BagExpandUseRelation.items[expandNum + 1] then
    btnCancel:setVisible(false)
    btnOK:setPosition(self.mBgSize.width / 2, BUTTON_POS_Y)
end
end

-- 扩展背包
function BagExpandTipLayer:requestExpandBag(bagID)
    LoadingWait:begin(self)
    HttpRequest("Bag", "BagExpand", {bagID}, handler(self, self.responseExpandBag))
end

--
function BagExpandTipLayer:responseExpandBag(result)
    LoadingWait:ends()
    if result and result.Status == 0 then
        -- 修改数据
        NetworkResData:modifyBagInfo(result.Value)

        -- 回调
        local _ = self.mSuccessCallback and self.mSuccessCallback(result.Value)

        -- remove
        self:removeFromParent(true)
    end
end

return BagExpandTipLayer
