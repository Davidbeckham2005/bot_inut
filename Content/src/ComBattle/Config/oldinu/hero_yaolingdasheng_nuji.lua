-- 妖灵大圣 远程直线攻击["hero_yaolingdasheng"]
local skill = {
res = {"effect_yaolingdasheng",},
audio = {"effect_s_gangluo"},
excute = function(params)
--第一位id ， 第二位id ， 第三位id , 动画位置
local target1, target2, pos, row1, row2 = colPosition(params.to)
local node = BattleData:findNodeByPos(params.from)

local targets =  {row1, row2, row1, row2, row1, row2, row1}
local targets2 = {nil, nil, nil, nil, nil, target1, target2}

reorderByAttacker(params.atkPos, targets)
reorderByAttacker(params.atkPos, targets2)


local randPos = randomBattlePos(7, 50)

local array = {}
for i , v in pairs(targets) do
    local pos = BattleData:getPosition(v)

    table.insert(array , cc.CallFunc:create(function()
    local pos1 = cc.p(pos.x + randPos[i].x, pos.y - 30 * Adapter.MinScale)

    local effect = require("ComBattle.BattleEffect"):addEffect({effectName = "effect_yaolingdasheng" ,
    position = pos1 , parent = node:getParent(),
    rotationY = (node.config.type == BattleObjectType.eEnemy),
    endRelease = true,
    scale = Adapter.MinScale,
    eventListener = function(p)
    if (p.event.stringValue == "daji") then
        if params.attackCallback and targets2[i] then
            params.attackCallback(targets2[i])
        end

        if i == #targets and params.animFinishCallback then
            params.animFinishCallback()
        end
    end
end
})

require("ComBattle.BattleTrack"):reorderList(effect , cc.p(pos.x, pos.y - 50))

playEffect("effect_s_gangluo.mp3")

end))

table.insert(array , cc.DelayTime:create(0.08))
end


BattleData:findNodeByPos(params.from):getParent():runAction(cc.Sequence:create(array))
end,
}

return skill
