-- 兽罗["hero_shouluo"]
local skill = {
res = {"effect_shouluo",},
audio = {"effect_s_shouluo"},
excute = function(params)
local targetCount = #params.to

local array = {}
for i , v in pairs(params.to) do
    table.insert(array , cc.CallFunc:create(function()
    local node = BattleData:findNodeByPos(v.toPos)
    local posx, posy = node:getPosition()
    local effect = require("ComBattle.BattleEffect"):addEffect({effectName = "effect_shouluo" ,
    position = cc.p(posx, posy + 50 * Adapter.MinScale) , parent = node:getParent(),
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
    elseif (p.event.stringValue == "effect" and i == 1) then
    playEffect("effect_s_shouluo.mp3")
end
end
})
effect:setLocalZOrder(node:getLocalZOrder() + 1)
end))
table.insert(array , cc.DelayTime:create(0.2))
end

BattleData:findNodeByPos(params.from):getParent():runAction(cc.Sequence:create(array))
end,
}

return skill
