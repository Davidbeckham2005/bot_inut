-- 野狼干["hero_yelanggan"]
local skill = {
res = {"effect_yelanggan", },
audio = {"effect_s_yelanggan"},
excute = function(params)
local target1 = params.to[1].toPos
local pos = BattleData:getPosition(target1)

local node = BattleData:findNodeByPos(params.from)

local effect1 = require("ComBattle.BattleEffect"):addEffect({
effectName = "effect_yelanggan",
animation = "a",
position = cc.p(pos.x, pos.y), parent = node:getParent(),
rotationY = (node.config.type == BattleObjectType.eEnemy),
endRelease = true,
scale = Adapter.MinScale,
eventListener = function(p)
if (p.event.stringValue == "end") then
    local effect2 = require("ComBattle.BattleEffect"):addEffect({
    effectName = "effect_yelanggan",
    animation = "b",
    position = cc.p(pos.x, pos.y + 70*Adapter.MinScale), parent = node:getParent(),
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

playEffect("effect_s_yelanggan.mp3")

if target1 then
    effect1:setLocalZOrder(BattleData:findNodeByPos(target1):getLocalZOrder() + 1)
end
end,
}

return skill
