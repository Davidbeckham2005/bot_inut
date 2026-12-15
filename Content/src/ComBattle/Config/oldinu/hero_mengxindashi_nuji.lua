-- 梦心大师["hero_mengxindashi"]
local skill = {
res = {"effect_mengxindashi", },
audio = {"effect_s_mengxindashi"},
excute = function(params)
local targetCount = #params.to

for i , v in pairs(params.to) do
    local target1 = v.toPos
    local pos = BattleData:getPosition(target1)

    local node = BattleData:findNodeByPos(params.from)

    local effect1 = require("ComBattle.BattleEffect"):addEffect({
    effectName = "effect_mengxindashi",
    animation = "a",
    position = cc.p(pos.x, pos.y + 70*Adapter.MinScale), parent = node:getParent(),
    rotationY = (node.config.type == BattleObjectType.eEnemy),
    endRelease = true,
    scale = Adapter.MinScale,
    eventListener = function(p)
    if (p.event.stringValue == "end") then
        local effect2 = require("ComBattle.BattleEffect"):addEffect({
        effectName = "effect_mengxindashi",
        animation = "b",
        position = cc.p(pos.x, pos.y + 50*Adapter.MinScale), parent = node:getParent(),
        rotationY = (node.config.type == BattleObjectType.eEnemy),
        endRelease = true,
        scale = Adapter.MinScale,
        eventListener = function(p)
        if (p.event.stringValue == "daji") then
            if target1 and params.attackCallback then
                params.attackCallback(target1)
            end
        end
    end
    })

    effect2:setLocalZOrder(BattleData:findNodeByPos(target1):getLocalZOrder() + 1)
end
end
})


if target1 then
    effect1:setLocalZOrder(BattleData:findNodeByPos(target1):getLocalZOrder() + 1)
end
end

playEffect("effect_s_mengxindashi.mp3")
end,
}

return skill
