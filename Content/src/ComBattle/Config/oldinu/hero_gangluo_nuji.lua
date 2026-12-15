-- 刚罗 原地施法（后排攻击）["hero_gangluo"]
local skill = {
res = {"effect_gangluo",},
audio = {"effect_s_gangluo"},
excute = function(params)
--第一位id ， 第二位id ， 第三位id , 动画位置
local node = BattleData:findNodeByPos(params.from)

local randPos = randomBattlePos(6, 20)

local array = {}
for i , v in pairs(params.to) do
    local pos = BattleData:getPosition(v.toPos)

    table.insert(array , cc.CallFunc:create(function()
    local pos1 = cc.p(pos.x + randPos[i].x, pos.y + randPos[i].y)

    local effect = require("ComBattle.BattleEffect"):addEffect({effectName = "effect_gangluo" ,
    position = pos1 , parent = node:getParent(),
    rotationY = (node.config.type == BattleObjectType.eEnemy),
    endRelease = true,
    scale = Adapter.MinScale,
    eventListener = function(p)
    if (p.event.stringValue == "daji") then
        params.attackCallback(v.toPos)

        if i == #params.to and params.animFinishCallback then
            params.animFinishCallback()
        end
    end
end
})

require("ComBattle.BattleTrack"):reorderList(effect , cc.p(pos.x, pos.y - 50))

playEffect("effect_s_gangluo.mp3")

end))

table.insert(array , cc.DelayTime:create(0.14))
end


BattleData:findNodeByPos(params.from):getParent():runAction(cc.Sequence:create(array))
end,
}

return skill
