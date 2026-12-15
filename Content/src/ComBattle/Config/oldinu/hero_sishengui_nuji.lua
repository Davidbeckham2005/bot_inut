-- 死神鬼 原地施法（单体攻击）["hero_sishengui"]
local skill = {
res = {"effcet_sishengui",},
audio = {"effect_s_sishengui1", "effect_s_sishengui2"},
excute = function(params)
local target1 = params.to[1].toPos
local pos = BattleData:getPosition(target1)

local node = BattleData:findNodeByPos(params.from)

local effect = require("ComBattle.BattleEffect"):addEffect({
effectName = "effcet_sishengui" ,
animation = "guang",
position = pos , parent = node:getParent(),
rotationY = (node.config.type == BattleObjectType.eEnemy),
endRelease = true,
scale = Adapter.MinScale,
completeListener = function(p)
if params.animFinishCallback then
    params.animFinishCallback()
end
end,
eventListener = function(p)
if (p.event.stringValue == "di") then
    local effect1 = require("ComBattle.BattleEffect"):addEffect({
    effectName = "effcet_sishengui",
    animation = "keng",
    position = cc.p(pos.x , pos.y) , parent = node:getParent(),
    rotationY = (node.config.type == BattleObjectType.eEnemy),
    endRelease = true,
    scale = Adapter.MinScale,
    })
    effect1:setLocalZOrder(0)
elseif (p.event.stringValue == "daji") then
playEffect("effect_s_sishengui2.mp3")

if target1 and params.attackCallback then
    params.attackCallback(target1)
end
end
end
})

playEffect("effect_s_sishengui1.mp3")

if target1 then
    effect:setLocalZOrder(BattleData:findNodeByPos(target1):getLocalZOrder() + 1)
end
end,
}

return skill
