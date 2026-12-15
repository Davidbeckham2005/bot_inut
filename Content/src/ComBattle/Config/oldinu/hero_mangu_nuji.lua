--蛮骨["hero_mangu"]
local skill = {
res = {"effect_mangu", },
audio = {"effect_s_mangu"},
excute = function(params)
local node = BattleData:findNodeByPos(params.from)

local array = {}
for i, v in pairs(params.to) do
    local pos = BattleData:getPosition(v.toPos)

    table.insert(array, cc.CallFunc:create(function()
    local effect = require("ComBattle.BattleEffect"):addEffect({
    effectName = "effect_mangu" ,
    position = pos,
    parent = node:getParent(),
    rotationY = (node.config.type == BattleObjectType.eEnemy),
    endRelease = true,
    scale = Adapter.MinScale,
    completeListener = function(p)
    if params.animFinishCallback and i == #params.to then
        params.animFinishCallback()
    end
end,
eventListener = function(p)
if (p.event.stringValue == "daji") then
    if params.attackCallback then
        params.attackCallback(v.toPos)
    end
end
end
})

require("ComBattle.BattleTrack"):reorderList(effect , cc.p(pos.x, pos.y - 1))
end))

table.insert(array , cc.DelayTime:create(0.16))
end

playEffect("effect_s_mangu.mp3")

BattleData:findNodeByPos(params.from):getParent():runAction(cc.Sequence:create(array))
end,
}


return skill
