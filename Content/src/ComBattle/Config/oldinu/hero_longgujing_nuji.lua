-- 龙骨精["hero_longgujing"]
local skill = {
res = {"effect_longgujing",},
audio = {"effect_s_longgujing"},
excute = function(params)
local node = BattleData:findNodeByPos(params.from)

local posList = getEnemyPos(node)

local array = {}
for i , pos in pairs(posList) do
    table.insert(array , cc.CallFunc:create(function()
    if i == 1 or i == 3 or i == 5 or i == #posList then
        local effect = require("ComBattle.BattleEffect"):addEffect({
        effectName = "effect_longgujing",
        position = pos, parent = node:getParent(),
        rotationY = (node.config.type == BattleObjectType.eEnemy),
        endRelease = true,
        scale = Adapter.MinScale,
        eventListener = function(p)
        if (p.event.stringValue == "daji") then
            if i == #posList and params.animFinishCallback then
                if params.attackCallback then
                    params.attackCallback()
                end

                params.animFinishCallback()
            end
        end
    end
    })
    require("ComBattle.BattleTrack"):reorderList(effect , cc.p(pos.x, pos.y - 1))
end
end))

if i % 2 == 0 or i == #posList then
    playEffect("effect_s_longgujing.mp3")
    table.insert(array , cc.DelayTime:create(0.13))
end
end

BattleData:findNodeByPos(params.from):getParent():runAction(cc.Sequence:create(array))
end,
}

return skill
