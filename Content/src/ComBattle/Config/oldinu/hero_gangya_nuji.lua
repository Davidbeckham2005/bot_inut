-- 钢牙 近战单体["hero_gangya"]
local skill = {
res = {"effect_gangya", },
audio = {"effect_s_gangya"},
excute = function(params)

local actionArray = {}

for i, v in ipairs(params.to) do
    table.insert(actionArray , cc.CallFunc:create(function()

    local target1 = v.toPos
    local pos = BattleData:getPosition(target1)

    local node = BattleData:findNodeByPos(params.from)

    local effect = require("ComBattle.BattleEffect"):addEffect({
    effectName = "effect_gangya" ,
    position = pos , parent = node:getParent(),
    rotationY = (node.config.type == BattleObjectType.eEnemy),
    endRelease = true,
    scale = Adapter.MinScale * 1.1,
    eventListener = function(p)
    if (p.event.stringValue == "daji") then
        if target1 and params.attackCallback then
            params.attackCallback(target1)
        end
    end
end
})

playEffect("effect_s_gangya.mp3")

if target1 then
    effect:setLocalZOrder(BattleData:findNodeByPos(target1):getLocalZOrder() + 1)
end

end))

table.insert(actionArray , cc.DelayTime:create(0.1))
end

BattleData:findNodeByPos(params.from):getParent():runAction(cc.Sequence:create(actionArray))
end,
}

return skill
