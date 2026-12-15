-- 万妖之王["hero_wanyaozhiwang"]
local skill = {
res = {"effect_boss_wanyaozhiwang", },
audio = {"effect_s_wanyaozhiwang"},
excute = function(params)
local node = BattleData:findNodeByPos(params.from)

local posList = getEnemyPos(node)
local targetCount = #posList

local array = {}
for i , pos in pairs(posList) do
    table.insert(array , cc.CallFunc:create(function()
    local effect = require("ComBattle.BattleEffect"):addEffect({
    effectName = "effect_boss_wanyaozhiwang",
    position = pos, parent = node:getParent(),
    rotationY = (node.config.type ~= BattleObjectType.eEnemy),
    endRelease = true,
    scale = Adapter.MinScale,
    eventListener = function(p)
    if (p.event.stringValue == "daji") then

        targetCount = targetCount - 1
        if targetCount == 0 and params.animFinishCallback then
            if params.attackCallback then
                params.attackCallback()
            end

            params.animFinishCallback()
        end
    end
end
})
require("ComBattle.BattleTrack"):reorderList(effect , cc.p(pos.x, pos.y - 1))
end))
table.insert(array , cc.DelayTime:create(0.06))
end

playEffect("effect_s_wanyaozhiwang.mp3")

BattleData:findNodeByPos(params.from):getParent():runAction(cc.Sequence:create(array))
end,
}

return skill
