--[[
文件名：GuildContributeLayer
描述：工会捐献
创建人：黄涛（大）
创建时间：2014.10.11
-- ]]

require("Config.GoodsModel")
require("Config.GuildDonateRelation")

local selectType = {
eOne = 1,--捐献一次
eAll = 2,--全部捐献
}

local GuildContributeLayer = class("GuildContributeLayer", function()
local modelID
local scorelable
local cardnodeList = {}
--捐献道具
local donatetable = GuildDonateRelation.items
local requestContribute = function(type)
if not modelID then
    ui.showFlashView({parent = cc.Director:getInstance():getRunningScene(), text = TR("请选择需要捐献的道具！")})
    return
end
if NetworkResData:getGoodsCountByModelId(modelID) <=0 then
    ui.showFlashView({parent = cc.Director:getInstance():getRunningScene(), text = TR("数量不足！")})
    return
end
local tempScore = NetworkResData:getPlayerInfo().Contribution
LoadingWait:begin(cc.Director:getInstance():getRunningScene())
HttpRequest("Guild","GuildContribute", {modelID,type == selectType.eOne and 1 or NetworkResData:getGoodsCountByModelId(modelID)}, function(event)
LoadingWait:ends()
if event and event.Status == 0 then
    scorelable:setString(string.format(TR("%s个人捐献：{6c0101}%d"), ColorList.black, NetworkResData:getPlayerInfo().Contribution))
    local k = 1
    for i , v in pairs(donatetable) do
        cardnodeList[k][CardShowAttr.eNum].label:setString(string.format("%d", NetworkResData:getGoodsCountByModelId(v.useGoodsModelID)))
        k = k + 1
    end
    ui.showFlashView({parent = cc.Director:getInstance():getRunningScene(), text = string.format(TR("个人捐献增加%d"), NetworkResData:getPlayerInfo().Contribution - tempScore)})
end
end)
end

return require("Common.MessageBoxLayer").new({
bgImage = "c_43.png",
title = TR("公会捐献"),
closeBtnImage = "c_15.png",
leftBtnTitle = TR("捐一个"),
rightBtnTitle = TR("全部捐献"),
leftBtnCallback =function(target)
requestContribute(selectType.eOne)
end,
rightBtnCallback = function(target)
requestContribute(selectType.eAll)
end,
DIYUiCallback = function(target,BgSprite,mBgSize)
--个人捐献
scorelable = ui.newLabel({
text = string.format(TR("%s个人捐献：{6c0101}%d"), ColorList.black, NetworkResData:getPlayerInfo().Contribution),
size = 26,
})
scorelable:setPosition(cc.p(mBgSize.width * 0.1 , mBgSize.height * 0.75))
scorelable:setAnchorPoint(cc.p(0, 0.5))
BgSprite:addChild(scorelable)

--ListView
local bg = cc.Sprite:create("gh_3.jpg")
bg:setPosition(cc.p(mBgSize.width * 0.485, mBgSize.height * 0.48))
BgSprite:addChild(bg)

local k = 1
local tempSprite
for i , v in pairs(donatetable) do
    local card, cardAttr = createCardNode({resourceTypeSub = ResourcetypeSub.eFunctionProps,
    num = NetworkResData:getGoodsCountByModelId(v.useGoodsModelID),
    modelId = v.useGoodsModelID,
    cardShowAttrs = {CardShowAttr.eBorder, CardShowAttr.eNum},
    isTouch = true,
    callFunc = function(cardNode, data)
    if not cardNode:getChildByTag(1) then
        if tempSprite then
            tempSprite:removeFromParent()
        end
        local sprite = cc.Sprite:create("c_34.png")
        cardNode:addChild(sprite,0,1)
        sprite:setPosition(cardNode:getContentSize().width / 2, cardNode:getContentSize().height / 2)
        tempSprite = sprite

        modelID = v.useGoodsModelID
    end
end
})
card:setPosition(cc.p(mBgSize.width * 0.32 * k, mBgSize.height * 0.5))
BgSprite:addChild(card)
table.insert(cardnodeList, cardAttr)

local outputLable = ui.newLabel({
text = string.format(TR("每个贡献+%d"), v.outputContribution),
size = 26,
})
outputLable:setPosition(cc.p(mBgSize.width * 0.32 * k, mBgSize.height * 0.35))
BgSprite:addChild(outputLable)

if k == 1 and NetworkResData:getGoodsCountByModelId(v.useGoodsModelID) > 0  then
    local sprite = cc.Sprite:create("c_34.png")
    card:addChild(sprite,0,1)
    sprite:setPosition(card:getContentSize().width / 2, card:getContentSize().height / 2)
    tempSprite = sprite
    modelID = v.useGoodsModelID
end

if k== 2 and NetworkResData:getGoodsCountByModelId(v.useGoodsModelID) > 0 and not tempSprite then

    local sprite = cc.Sprite:create("c_34.png")
    card:addChild(sprite,0,1)
    sprite:setPosition(card:getContentSize().width / 2, card:getContentSize().height / 2)
    tempSprite = sprite
    modelID = v.useGoodsModelID
end

k = k + 1
end

end,

})
end)
function GuildContributeLayer:ctor()
end
return GuildContributeLayer
