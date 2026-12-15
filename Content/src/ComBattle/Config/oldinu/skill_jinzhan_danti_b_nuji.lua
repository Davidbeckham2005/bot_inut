-- 近战_单体攻击b
--skill_jinzhan_danti_b
local skill = {
res = {"effect_m_dtgj_b", },
audio = {"effect_s_jinzhan_danti_b"},
excute = function(params)
local target1 = params.to[1].toPos
local pos = BattleData:getPosition(target1)

local node = BattleData:findNodeByPos(params.from)

local effect = require("ComBattle.BattleEffect"):addEffect({
effectName = "effect_m_dtgj_b" ,
position = pos , parent = node:getParent(),
rotationY = (node.config.type == BattleObjectType.eEnemy),
endRelease = true,
scale = Adapter.MinScale,
eventListener = function(p)
if (p.event.stringValue == "daji") then
    if target1 and params.attackCallback then
        params.attackCallback(target1)
    end
end
end
})

playEffect("effect_s_jinzhan_danti_b.mp3")

if target1 then
    effect:setLocalZOrder(BattleData:findNodeByPos(target1):getLocalZOrder() + 1)
end
end
}

return skill
