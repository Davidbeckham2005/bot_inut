--[[
-- 文件名：MayorSelectLayer.lua
-- 描述：选择领地驻守主将页面
-- 创建人：杨科
-- 创建时间：2015.05.19
--]]

local Ctrl = require("Common.Ctrl")

local MayorSelectLayer = class("MayorSelectLayer", function(params)
params = params or {}
params.title = params.title or TR("选择主将")
return require("Territory.HeroListBaseLayer").new(params)
end)

--[[
<params>:
{
<selectHeroCb>      @selectHeroCb(heroId)
}
--]]
function MayorSelectLayer:ctor(params)
    self.mSelectHeroCb = params.selectHeroCb
end

function MayorSelectLayer:loadHeroData()
    require("Config.HeroModel")
    local heroItems = HeroModel.items

    local heroList = NetworkResData:getHeroList(true)

    local dataHelper = require("Territory.TerritoryDataHelper")
    table.sort(heroList, function (a, b)
    -- 是否主角
    local isPlayerA = Ctrl.isPlayerModel(a.HeroModelId)
    local isPlayerB = Ctrl.isPlayerModel(b.HeroModelId)
    if isPlayerA ~= isPlayerB then
        return not isPlayerA
    end

    -- 是否神将
    local isTaleHeroA = Ctrl.isHeroTale(a.HeroModelId)
    local isTaleHeroB = Ctrl.isHeroTale(b.HeroModelId)
    if isTaleHeroA ~= isTaleHeroB then
        return not isTaleHeroA
    end

    -- 是否镇守中
    local isMayorA = dataHelper:isHeroMayoring(a.HeroModelId)
    local isMayorB = dataHelper:isHeroMayoring(b.HeroModelId)
    if isMayorA ~= isMayorB then
        return not isMayorA
    end

    -- 是否上阵
    local isInFormationA = NetworkResData:heroInFormation(a.Id)
    local isInFormationB = NetworkResData:heroInFormation(b.Id)
    if isInFormationA ~= isInFormationB then
        return isInFormationA
    end

    if a.HeroModelId == b.HeroModelId then
        if a.Step == b.Step then
            return a.Lv > b.Lv
        else
        return a.Step > b.Step
    end
else
local isHeroCanBeMayorA = dataHelper:isHeroCanBeMayor(a.HeroModelId)
local isHeroCanBeMayorB = dataHelper:isHeroCanBeMayor(b.HeroModelId)
if isHeroCanBeMayorA ~= isHeroCanBeMayorB then
    return isHeroCanBeMayorA
end

local hero1 = heroItems[a.HeroModelId]
local hero2 = heroItems[b.HeroModelId]

return hero1.quality > hero2.quality
end
end)

--去掉主角
for i = 1,#heroList do
    if Ctrl.isPlayerModel(heroList[i].HeroModelId) then
        table.remove(heroList,i)
        break
    end
end


return heroList
end

function MayorSelectLayer:onEnterTransitionFinish()
    if not self.mOnEnterTransitionFinished then
        self.mOnEnterTransitionFinished = true

        -- 加载主将数据
        self:setData(self:loadHeroData())
        -- 刷新页面
        self.mPageView:reloadData()
    end
end

function MayorSelectLayer:createItemContext(node, heroData, frameBatchNode)
    local itemSize = node:getContentSize()
    local nodePos = cc.p(node:getPosition())
    -- 头像
    local card = require("Common.CardNode").new({
    isBigCard = false,
    isTouchEnabled = false,
    })
    card:setPosition(80, itemSize.height / 2)
    node:addChild(card)

    local showAttr = {CardShowAttr.eBorder}
    if NetworkResData:heroInFormation(heroData.Id) then
        table.insert(showAttr, CardShowAttr.eBattle)
    end
    card:setCardData{
    resourceTypeSub = ResourcetypeSub.eHero,
    modelId         = heroData.HeroModelId,
    instanceData    = heroData,
    cardShowAttrs   = showAttr,
    }

    require("Config.HeroModel")
    local heroModel     = HeroModel.items[heroData.HeroModelId]
    local isSpecialHero = isNeedDefault(heroData.HeroModelId)   -- 是否使用默认字体

    -- 主将名+Step
    local heroNameLabel = ui.newLabel{
    text        = string.format("%s+%d", heroModel.name, heroData.Step),
    font        = isSpecialHero and _FONT_DEFAULT or _FONT_PANGWA,
    color       = GetColorByQuality(heroModel.quality, 1,true),
    needOutLine = not isSpecialHero,
    needShadow  = isSpecialHero,
    outlineSize = 1,
    size        = 24,
    x           = 135,
    y           = itemSize.height / 2 + 45,
    }
    heroNameLabel:setAnchorPoint(cc.p(0, 1))
    node:addChild(heroNameLabel)

    -- "资质:"
    local qualityHeight = itemSize.height / 2 + 45 - 45
    local tmpLabel = ui.newLabel({
    text       = TR("资质:"),
    font       = _FONT_DEFAULT,
    size       = 24,
    x          = 135,
    y          = qualityHeight,
    needShadow = true,
    })
    tmpLabel:setAnchorPoint(cc.p(0, 0.5))
    node:addChild(tmpLabel)

    -- 数字背景,因为frameBatchNode加在layer上,所以位置特殊
    local frameSprite = cc.Sprite:createWithTexture(frameBatchNode:getTexture())
    frameSprite:setAnchorPoint(cc.p(0, 0.5))
    frameSprite:setPosition(nodePos.x - (itemSize.width / 2) + 200,
    nodePos.y + qualityHeight)
    frameBatchNode:addChild(frameSprite)

    -- 资质
    local qualityLabel = ui.newLabel{
    text        = tostring(heroModel.quality),
    size        = 24,
    font        = _FONT_PANGWA,
    color       = cc.c3b(0xf5,0xc5,0x35),
    x           = 205,
    y           = qualityHeight - 2,
    needOutLine = true,
    outlineSize = 1,
    }
    qualityLabel:setAnchorPoint(cc.p(0, 0.5))
    node:addChild(qualityLabel)

    -- "等级:"
    local lvHeight = itemSize.height / 2 + 45 - 80
    local tmpLabel = ui.newLabel({
    text       = TR("等级:"),
    font       = _FONT_DEFAULT,
    size       = 24,
    x          = 135,
    y          = lvHeight,
    needShadow = true,
    })
    tmpLabel:setAnchorPoint(cc.p(0, 0.5))
    node:addChild(tmpLabel)

    -- 数字背景,因为frameBatchNode加在layer上,所以位置特殊
    local frameSprite = cc.Sprite:createWithTexture(frameBatchNode:getTexture())
    frameSprite:setAnchorPoint(cc.p(0, 0.5))
    frameSprite:setPosition(nodePos.x - (itemSize.width / 2) + 200,
    nodePos.y + lvHeight)
    frameBatchNode:addChild(frameSprite)

    -- 等级
    local lvLabel = ui.newLabel{
    text        = tostring(heroData.Lv),
    size        = 24,
    font        = _FONT_PANGWA,
    color       = cc.c3b(0xf5,0xc5,0x35),
    x           = 205,
    y           = lvHeight - 2,
    needOutLine = true,
    outlineSize = 1,
    }
    lvLabel:setAnchorPoint(cc.p(0, 0.5))
    node:addChild(lvLabel)

    local dataHelper = require("Territory.TerritoryDataHelper")
    local isHeroCanBeMayor, tips = dataHelper:isHeroCanBeMayor(heroData.HeroModelId)

    local btn = ui.newButton{
    text        = isHeroCanBeMayor and TR("开始镇守") or TR("无法镇守"),
    normalImage = isHeroCanBeMayor and "c_7.png" or "c_84.png",
    position    = cc.p(400, qualityHeight),
    clickAction = function ()
    if not isHeroCanBeMayor then
        return ui.showFlashView{parent = self, text = tips}
    end

    local _ = self.mSelectHeroCb and self.mSelectHeroCb(heroData.HeroModelId)
end
}
node:addChild(btn)
end

return MayorSelectLayer
