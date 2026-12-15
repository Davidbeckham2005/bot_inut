-- 蛇骨["hero_shegu"]
local skill = {
res = {"effect_shegu", },
audio = {"effect_s_shegu"},
excute = function(params)
local node = BattleData:findNodeByPos(params.from)

local array = {}
for i , v in pairs(params.to) do
    local pos = BattleData:getPosition(v.toPos)

    table.insert(array , cc.CallFunc:create(function()
    local effect = require("ComBattle.BattleEffect"):addEffect({effectName = "effect_shegu" ,
    position = pos , parent = node:getParent(),
    rotationY = (node.config.type == BattleObjectType.eEnemy),
    endRelease = true,
    scale = Adapter.MinScale,
    eventListener = function(p)
    if (p.event.stringValue == "daji") then
        if params.attackCallback and params.to[i] then
            params.attackCallback(params.to[i].toPos)
        end
    end
end
})

require("ComBattle.BattleTrack"):reorderList(effect , cc.p(pos.x, pos.y - 1))
playEffect("effect_s_shegu.mp3")
end))

table.insert(array , cc.DelayTime:create(0.15))
end

BattleData:findNodeByPos(params.from):getParent():runAction(cc.Sequence:create(array))
end,
}

return skill
