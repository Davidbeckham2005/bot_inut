-- 邪见 远程单体["hero_xiejian"]
local skill = {
res = {"effect_xiejian",},
audio = {"effect_s_xiejian"},
excute = function(params)
local target1 = params.to[1].toPos

local node = BattleData:findNodeByPos(params.from)
local toNode = BattleData:findNodeByPos(target1)

local pos = BattleData:getPosition(target1)
local toOffsetX = ((node.config.type == BattleObjectType.eEnemy) and 30 or -30)

local function playBaozhaEffect(index)
local baozhaEffect = require("ComBattle.BattleEffect"):addEffect({
effectName = "effect_xiejian",
animation = "bao",
position = cc.p(toOffsetX, (index - 1) * 30) , parent = toNode,
rotationY = (node.config.type == BattleObjectType.eEnemy),
loop = false,
endRelease = true,
scale = 2.6 * Adapter.MinScale,
eventListener = function(p)
if (p.event.stringValue == "daji") and index == 3 then
    if params.attackCallback then
        params.attackCallback()
    end

    if params.animFinishCallback then
        params.animFinishCallback()
    end
end
end,

})

baozhaEffect:setLocalZOrder(toNode:getLocalZOrder() + 1)
end

local hitPointAbs = node:getHitPointAbs()
local bulletOffset = cc.p(30, 20)
if bulletOffset then
    local offsetX = ((node.config.type == BattleObjectType.eEnemy) and -bulletOffset.x or bulletOffset.x)
    hitPointAbs = cc.p(hitPointAbs.x + offsetX * Adapter.MinScale, hitPointAbs.y + bulletOffset.y * Adapter.MinScale)
end

local array = {}

for i=1, 3 do
    table.insert(array , cc.CallFunc:create(function()
    local huoqiuNode = cc.Node:create()
    huoqiuNode:setPosition(hitPointAbs)
    node:getParent():addChild(huoqiuNode)

    local huoqiuSprite = require("ComBattle.BattleEffect"):addEffect({
    effectName = "effect_xiejian",
    animation = "huoqiu",
    position = cc.p(0, 0) , parent = huoqiuNode,
    rotationY = (node.config.type == BattleObjectType.eEnemy),
    loop = true,
    endRelease = true,
    scale = Adapter.MinScale,
    })
    require("ComBattle.BattleTrack"):reorderList(huoqiuNode , hitPointAbs)

    require("ComBattle.BattleTrack"):straight({
    node = huoqiuNode , time = 0.2,
    endPos = function()
    return cc.p(pos.x + toOffsetX * Adapter.MinScale, pos.y + (i - 1) * 30)
end,
callback = function()
huoqiuNode:setVisible(false)

performWithDelay(node, function()
huoqiuNode:removeFromParent(true)
end, 0.2)
playBaozhaEffect(i)
end
})

huoqiuNode:setLocalZOrder(MAX_NODE_ZORDER)

playEffect("effect_s_xiejian.mp3")
end))
table.insert(array , cc.DelayTime:create(0.08))
end

node:getParent():runAction(cc.Sequence:create(array))
end,
}

return skill
