-- 邪见 远程单体["hero_xiejian"]
local skill = {
res = {"effect_bianfuxia_nuji",},
audio = {"effect_yuandi_suiji_b"},
excute = function(params)
local target1 = params.to[1].toPos

local node = BattleData:findNodeByPos(params.from)


local function playBaozhaEffect(index, topos)
local toNode = BattleData:findNodeByPos(topos)

local baozhaEffect = require("ComBattle.BattleEffect"):addEffect({
effectName = "effect_bianfuxia_nuji",
animation = "bao",
position = cc.p(0, 45) , parent = toNode,
rotationY = (node.config.type == BattleObjectType.eEnemy),
loop = false,
endRelease = true,
scale = 2.6 * Adapter.MinScale,
eventListener = function(p)
if (p.event.stringValue == "daji") and index == #params.to then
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

for i, v in pairs(params.to) do
    table.insert(array , cc.CallFunc:create(function()
    local pos = BattleData:getPosition(v.toPos)

    local huoqiuNode = cc.Node:create()
    huoqiuNode:setPosition(hitPointAbs)
    node:getParent():addChild(huoqiuNode)

    local huoqiuSprite = require("ComBattle.BattleEffect"):addEffect({
    effectName = "effect_bianfuxia_nuji",
    animation = "feibiao",
    position = cc.p(0, 0) , parent = huoqiuNode,
    rotationY = (node.config.type == BattleObjectType.eEnemy),
    loop = true,
    endRelease = true,
    scale = Adapter.MinScale,
    })
    require("ComBattle.BattleTrack"):reorderList(huoqiuNode , hitPointAbs)

    require("ComBattle.BattleTrack"):straight({
    node = huoqiuNode , time = 0.25,
    endPos = function()
    return cc.p(pos.x, pos.y + 45)
end,
callback = function()
huoqiuNode:setVisible(false)

performWithDelay(node, function()
huoqiuNode:removeFromParent(true)
end, 0.2)
playBaozhaEffect(i, v.toPos)
end
})

huoqiuNode:setLocalZOrder(MAX_NODE_ZORDER)

playEffect("effect_yuandi_suiji_b.mp3")
end))
table.insert(array , cc.DelayTime:create(0.08))
end

node:getParent():runAction(cc.Sequence:create(array))
end,
}

return skill
