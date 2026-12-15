-- 凶罗 原地施法（单体攻击）["hero_xiongluo"]
local skill = {
res = {"effect_xiongluo", },
audio = {"effect_s_xiongluo", "effect_s_xiongluo2"},
excute = function(params)
local target1 = params.to[1].toPos
local pos = BattleData:getPosition(target1)

local node = BattleData:findNodeByPos(params.from)

local effect = require("ComBattle.BattleEffect"):addEffect({
effectName = "effect_xiongluo",
position = cc.p(pos.x, pos.y) , parent = node:getParent(),
rotationY = (node.config.type == BattleObjectType.eEnemy),
endRelease = true,
scale = Adapter.MinScale,
completeListener = function(p)
if params.animFinishCallback then
    params.animFinishCallback()
end
end,
eventListener = function(p)
if (p.event.stringValue == "daji") then
    playEffect("effect_s_xiongluo2.mp3")

    if target1 and params.attackCallback then
        params.attackCallback(target1)
    end
end
end
})

playEffect("effect_s_xiongluo.mp3")

if target1 then
    effect:setLocalZOrder(BattleData:findNodeByPos(target1):getLocalZOrder() + 1)
end
end,
}
return skill
