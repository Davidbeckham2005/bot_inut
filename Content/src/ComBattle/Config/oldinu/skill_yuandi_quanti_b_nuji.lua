-- 原地_全体攻击b
-- skill_yuandi_quanti_b

local skill = {
res = {"effect_yd_dtgj_b",},
audio = {"effect_s_yuandi_danti_b"},
excute = function(params)

local targetCount = #params.to

local array = {}
for i , v in pairs(params.to) do
    table.insert(array , cc.CallFunc:create(function()
    local node = BattleData:findNodeByPos(v.toPos)
    local posx, posy = BattleData:getPosition(v.toPos)
    local effect = require("ComBattle.BattleEffect"):addEffect({effectName = "effect_yd_dtgj_b",
    position = cc.p(posx, posy) , parent = node:getParent(),
    rotationY = (node.config.type ~= BattleObjectType.eEnemy),
    endRelease = true,
    scale = Adapter.MinScale,
    eventListener = function(p)
    if (p.event.stringValue == "daji") then
        if params.attackCallback then
            params.attackCallback(v.toPos)
        end
        targetCount = targetCount - 1
        if targetCount == 0 and params.animFinishCallback then
            params.animFinishCallback()
        end

        playEffect("effect_s_yuandi_danti_b.mp3")
    end
end
})

effect:setLocalZOrder(node:getLocalZOrder() + 1)
end))
table.insert(array , cc.DelayTime:create(0.1))
end

BattleData:findNodeByPos(params.from):getParent():runAction(cc.Sequence:create(array))
end
}

return skill
