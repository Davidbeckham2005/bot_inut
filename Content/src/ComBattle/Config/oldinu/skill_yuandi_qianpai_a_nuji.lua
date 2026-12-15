
-- 原地_前排攻击a
--skill_yuandi_qianpai_a

local skill = {
res = {"effect_yd_qpgji_a",},
audio = {"effect_yuandi_qianpai_a"},
excute = function(params)

--第一位id ， 第二位id ， 第三位id , 动画位置
local target1, target2, target3, pos, col1, col2, col3 = rowPosition(params.to)
local node = BattleData:findNodeByPos(params.from)

local targets = {col3, col2, col1}
local targets2 = {target3, target2, target1}

reorderByAttacker(params.atkPos, targets)
reorderByAttacker(params.atkPos, targets2)

local targetCount = #targets

local array = {}
for i , v in pairs(targets) do
    local pos = BattleData:getPosition(v)

    table.insert(array , cc.CallFunc:create(function()
    local effect = require("ComBattle.BattleEffect"):addEffect({effectName = "effect_yd_qpgji_a" ,
    position = cc.p(pos.x, pos.y + 20*Adapter.MinScale) , parent = node:getParent(),
    rotationY = (node.config.type == BattleObjectType.eEnemy),
    endRelease = true,
    scale = Adapter.MinScale,
    eventListener = function(p)
    if (p.event.stringValue == "daji") then
        if params.attackCallback and targets2[i] then
            params.attackCallback(targets2[i])
        end

        playEffect("effect_yuandi_qianpai_a.mp3")

        targetCount = targetCount - 1
        if targetCount == 0 and params.animFinishCallback then
            params.animFinishCallback()
        end
    end
end
})

require("ComBattle.BattleTrack"):reorderList(effect , cc.p(pos.x, pos.y - 50))
end))

table.insert(array , cc.DelayTime:create(0.1))
end

playEffect("effect_yuandi_qianpai_a.mp3")

BattleData:findNodeByPos(params.from):getParent():runAction(cc.Sequence:create(array))
end
}

return skill
