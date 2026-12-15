-- 白夜["hero_baiye"]
local skill = {
res = {"effect_baiye","effect_shanguang"},
audio = {"effect_s_baiye"},
excute = function(params)
local targetCount = #params.to

local array = {}
for i , v in pairs(params.to) do
    table.insert(array, cc.CallFunc:create(function()
    local target1 = v.toPos
    local pos = BattleData:getPosition(target1)

    local node = BattleData:findNodeByPos(params.from)

    -- 鸽子
    local fromPosx = (node.config.type == BattleObjectType.eEnemy) and (display.right + 200) or -200

    local moveTime = 0.3
    local gezi = require("ComBattle.BattleEffect"):addEffect({
    effectName = "effect_baiye" ,
    animation = "gezi",
    position = cc.p(fromPosx, display.top + pos.y) , parent = node:getParent(),
    rotationY = (node.config.type == BattleObjectType.eEnemy),
    loop = true,
    endRelease = true,
    scale = Adapter.MinScale,
    })
    require("ComBattle.BattleTrack"):reorderList(gezi , pos)

    local bezierConfig1 = {
    cc.p(fromPosx, display.top + pos.y),
    cc.p((fromPosx + pos.x) / 2, (display.top + pos.y + pos.y - 300 * Adapter.MinScale) / 2 ),
    pos
    }
    local bezier1 = cc.BezierTo:create(moveTime, bezierConfig1)


    gezi:runAction(bezier1)


    -- 影子
    local yingziNode = cc.Node:create()
    yingziNode:setPosition(cc.p(fromPosx, pos.y))
    node:getParent():addChild(yingziNode)

    local yingzi = require("ComBattle.BattleEffect"):addEffect({
    effectName = "effect_baiye" ,
    animation = "yingzi",
    position = cc.p(0, 0) , parent = yingziNode,
    rotationY = (node.config.type == BattleObjectType.eEnemy),
    loop = true,
    endRelease = true,
    scale = Adapter.MinScale,
    })
    require("ComBattle.BattleTrack"):reorderList(yingziNode , pos)


    local function playBaozhaEffect()
    local effect = require("ComBattle.BattleEffect"):addEffect({
    effectName = "effect_baiye" ,
    animation = "texiao",
    position = cc.p(pos.x, pos.y + 50*Adapter.MinScale) , parent = node:getParent(),
    rotationY = (node.config.type == BattleObjectType.eEnemy),
    endRelease = true,
    scale = Adapter.MinScale,
    completeListener = function(p)
    if params.animFinishCallback and i == targetCount then
        params.animFinishCallback()
    end
end,
startListener = function()
gezi:removeFromParent(true)
yingziNode:removeFromParent(true)
end,
eventListener = function(p)
if (p.event.stringValue == "daji") then
    if target1 and params.attackCallback then
        params.attackCallback(target1)
    end

    local flashEffect = require("ComBattle.BattleEffect"):addEffect({
    parent = node:getParent(),
    effectName = "effect_shanguang",
    animation = "heibai",
    position = cc.p(display.cx, display.cy) ,
    rotationY = (node.config.type == BattleObjectType.eEnemy),
    endRelease = true,
    scale = Adapter.MinScale,
    })
    flashEffect:setLocalZOrder(MAX_NODE_ZORDER)
end
end
})

if target1 then
    effect:setLocalZOrder(BattleData:findNodeByPos(target1):getLocalZOrder() + 1)
end
end

require("ComBattle.BattleTrack"):straight({
node = yingziNode , time = moveTime,
endPos = function()
return pos
end,
callback = function()
playBaozhaEffect()
end
})

playEffect("effect_s_baiye.mp3")
end))
table.insert(array, cc.DelayTime:create(0.17))
end

BattleData:findNodeByPos(params.from):getParent():runAction(cc.Sequence:create(array))
end,
}

return skill
