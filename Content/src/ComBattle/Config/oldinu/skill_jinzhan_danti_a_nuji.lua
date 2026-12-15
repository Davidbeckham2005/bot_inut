-- 蓝绿白将统一特效
-- 近战_单体攻击a
--skill_jinzhan_danti_a
local skill = {
res = {"effect_m_dtgj_a", },
audio = {"effect_s_jinzhan_danti_a"},
excute = function(params)
local target1 = params.to[1].toPos
local pos = BattleData:getPosition(target1)

local node = BattleData:findNodeByPos(params.from)

local effect = require("ComBattle.BattleEffect"):addEffect({
effectName = "effect_m_dtgj_a" ,
position = cc.p(pos.x, pos.y + 30*Adapter.MinScale) , parent = node:getParent(),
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

playEffect("effect_s_jinzhan_danti_a.mp3")

if target1 then
    effect:setLocalZOrder(BattleData:findNodeByPos(target1):getLocalZOrder() + 1)
end
end
}

return skill
