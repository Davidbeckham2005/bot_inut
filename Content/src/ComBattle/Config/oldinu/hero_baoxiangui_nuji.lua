-- 宝仙鬼 原地施法（直线攻击）["hero_baoxiangui"]
local skill = {
res = {"effect_baoxiangui", },
audio = {"effect_s_baoxiangui"},
excute = function(params)
local node = BattleData:findNodeByPos(params.from)

local array = {}
for i, v in pairs(params.to) do
    local pos = BattleData:getPosition(v.toPos)

    table.insert(array, cc.CallFunc:create(function()
    local effect = require("ComBattle.BattleEffect"):addEffect({
    effectName = "effect_baoxiangui" ,
    animation = "bing",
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
elseif (p.event.stringValue == "bingjian") then
local effect2 = require("ComBattle.BattleEffect"):addEffect({
effectName = "effect_baoxiangui" ,
animation = "bingjian",
position = pos , parent = node:getParent(),
rotationY = (node.config.type == BattleObjectType.eEnemy),
endRelease = true,
scale = Adapter.MinScale,
})
effect2:setLocalZOrder(node:getLocalZOrder() + 1)
end
end
})

require("ComBattle.BattleTrack"):reorderList(effect , cc.p(pos.x, pos.y - 1))

end))

table.insert(array , cc.DelayTime:create(0.16))
end

playEffect("effect_s_baoxiangui.mp3")

BattleData:findNodeByPos(params.from):getParent():runAction(cc.Sequence:create(array))
end,
}


return skill
