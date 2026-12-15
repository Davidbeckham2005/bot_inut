--[[
-- 文件名：TerritoryBossViewLayer.lua
-- 描述：领地镇守妖怪形象页面
-- 创建人：杨科
-- 创建时间：2015.05.22
--]]

local TerritoryBossViewLayer = class("TerritoryBossViewLayer", function()
local layer = cc.Layer:create()
local function onNodeEvent(event)
if ("enterTransitionFinish" == event) and (layer.onEnterTransitionFinish) then
    layer:onEnterTransitionFinish()
end
end
layer:registerScriptHandler(onNodeEvent)

return layer
end)

--[[
<params>:
{
<size>:             页面尺寸
[data]:
{
<bossModelID>:      BOSS模型ID
<bossName>:         BOSS名
[bossWords]:        BOSS吟诗
}
}
--]]
function TerritoryBossViewLayer:ctor(params)
    self.mSize = params.size
    self:setContentSize(params.size)

    self:createUI(params)
end

function TerritoryBossViewLayer:createUI(params)
    if params.data then
        self:setBossData(params.data)
    end
end

--[[ @更新BOSS数据
data:
{
<bossModelID>:      BOSS模型ID
<tipString>:
<bossName>:         BOSS名
[bossWords]:        BOSS吟诗
[clickAction]:      点击响应
}
--]]
function TerritoryBossViewLayer:setBossData(data)
    -- 删除旧形象
    if self.mBossAni ~= nil then
        self.mBossAni:removeFromParent(true)
        self.mBossAni = nil
    end

    -- 创建BOSS形象
    heroAni = figure.createFigure({
    heroModelID = data["bossModelID"],
    parent      = self,
    position    = cc.p(self.mSize.width / 2, 0),
    clickAction = function(event)
    print (event)
    if "begin" == event then
        if data.bossWords then
            self:showWords(data.bossWords)
        end
    elseif "ended" == event then
    if data.clickAction then
        data.clickAction(self, heroAni)
    end
end
end,
})
heroAni:setAnchorPoint(cc.p(0.5, 0))
self.mBossAni = heroAni

local tmpPos = cc.p(-150, 330)
local tmpSprite = cc.Sprite:create("shsk_13.png")
tmpSprite:setPosition(tmpPos.x, tmpPos.y)
heroAni:addChild(tmpSprite)

local tmpLabel = ui.newLabel{
text  = data.tipString,
color = ColorList.ccWhite,
x     = tmpPos.x,
y     = tmpPos.y + 10,
}
heroAni:addChild(tmpLabel)

-- BOSS名
local tmpLabel = ui.newLabel{
text       = data.bossName,
color      = cc.c3b(0xFF, 0x99, 0xFF),
x          = tmpPos.x + 35,
y          = tmpPos.y - 25,
size       = 26,
needShadow = true,
dimensions = cc.size(30, 0),
}
heroAni:addChild(tmpLabel)

if data.bossWords then
    self:showWords(data.bossWords)
end
end

function TerritoryBossViewLayer:showWords(text)
    if not self.mBossAni or not text then
        return
    end

    -- BOSS说话 --

    -- 创建气泡框
    if not self.mBossAni.mEffectSprite then
        local effectSprite = cc.Sprite:create("dw_15.png")
        effectSprite:setAnchorPoint(cc.p(0, 0))
        effectSprite:setPosition(100, 300)
        heroAni:addChild(effectSprite)

        self.mBossAni.mEffectSprite = effectSprite
    end

    local effectSprite = self.mBossAni.mEffectSprite

    -- 创建文字
    if not self.mBossAni.mEffectLabel then
        local tempSize = ui.getImageSize("dw_15.png")
        local effectLabel = ui.newLabel({
        text       = "",
        font       = _FONT_DEFAULT,
        size       = 18,
        color      = ColorList.ccBlack,
        align      = ui.TEXT_ALIGN_LEFT,
        valign     = ui.TEXT_VALIGN_CENTER,
        dimensions = cc.size(tempSize.width * 0.75, tempSize.height * 0.75)
        })
        effectLabel:setPosition(cc.p(tempSize.width * 0.53, tempSize.height / 2))
        effectSprite:addChild(effectLabel)

        self.mBossAni.mEffectLabel = effectLabel
    end

    local effectLabel = self.mBossAni.mEffectLabel

    effectLabel:setString("    " .. text)

    effectSprite:stopAllActions()
    effectSprite:setOpacity(255)
    effectSprite:setScale(0.1)
    local array = {
    cc.Show:create(),
    cc.ScaleTo:create(0.2, 1.2),
    cc.ScaleTo:create(0.1, 0.8),
    cc.ScaleTo:create(0.1, 1),
    cc.DelayTime:create(2),
    cc.FadeOut:create(0.5),
    cc.Hide:create(),
    }
    effectSprite:runAction(cc.Sequence:create(array))
end

return TerritoryBossViewLayer
