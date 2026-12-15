-- 原地_单体攻击b
--skill_yuandi_danti_b
local skill = {
res = {"effect_yd_dtgj_b",},
audio = {"effect_s_yuandi_danti_b"},
excute = function(params)

local target1 = params.to[1].toPos
local pos = BattleData:getPosition(target1)

local node = BattleData:findNodeByPos(params.from)

local effect = require("ComBattle.BattleEffect"):addEffect({
effectName = "effect_yd_dtgj_b",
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
    if target1 and params.attackCallback then
        params.attackCallback(target1)
    end

    playEffect("effect_s_yuandi_danti_b.mp3")
end
end
})


if target1 then
    effect:setLocalZOrder(BattleData:findNodeByPos(target1):getLocalZOrder() + 1)
end
end
}

return skill
