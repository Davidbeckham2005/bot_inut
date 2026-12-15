-- 近战_前排攻击 随机
--skill_jinzhan_suiji
local skill = {
res = {"effect_m_qpgj_a",},
audio = {"effect_s_jinzhan_qianpai_a"},
excute = function(params)

local node = BattleData:findNodeByPos(params.from)

local array = {}
for i , v in pairs(params.to) do
    local pos = BattleData:getPosition(v.toPos)

    table.insert(array , cc.CallFunc:create(function()
    local effect = require("ComBattle.BattleEffect"):addEffect({effectName = "effect_m_qpgj_a" ,
    position = pos , parent = node:getParent(),
    rotationY = (node.config.type == BattleObjectType.eEnemy),
    endRelease = true,
    scale = Adapter.MinScale,
    eventListener = function(p)
    if (p.event.stringValue == "daji") then
        if params.attackCallback and params.to[i] then
            params.attackCallback(params.to[i].toPos)
        end
    elseif (p.event.stringValue == "sound") then
    playEffect("effect_s_jinzhan_qianpai_a.mp3")
end
end
})

require("ComBattle.BattleTrack"):reorderList(effect , cc.p(pos.x, pos.y - 1))
end))

table.insert(array , cc.DelayTime:create(0.09))
end

BattleData:findNodeByPos(params.from):getParent():runAction(cc.Sequence:create(array))
end
}

return skill
