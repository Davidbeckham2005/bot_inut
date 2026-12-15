-- 亲方 近战单体["hero_qinfang"]
local skill = {
res = {"effect_qinfang", },
audio = {"effect_s_qinfang"},
excute = function(params)
local target1 = params.to[1].toPos
local pos = BattleData:getPosition(target1)

local node = BattleData:findNodeByPos(params.from)

local effect = require("ComBattle.BattleEffect"):addEffect({
effectName = "effect_qinfang",
animation = "daoguang",
position = pos , parent = node:getParent(),
rotationY = (node.config.type == BattleObjectType.eEnemy),
endRelease = true,
scale = Adapter.MinScale,
eventListener = function(p)
if (p.event.stringValue == "daoguang") then
    local offsetX = (node.config.type == BattleObjectType.eEnemy) and -50 or 50
    local effect = require("ComBattle.BattleEffect"):addEffect({
    effectName = "effect_qinfang",
    animation = "bao",
    position = cc.p(pos.x + offsetX, pos.y), parent = node:getParent(),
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

effect:setLocalZOrder(BattleData:findNodeByPos(target1):getLocalZOrder() + 1)
end
end
})

playEffect("effect_s_qinfang.mp3")

if target1 then
    effect:setLocalZOrder(BattleData:findNodeByPos(target1):getLocalZOrder() + 1)
end
end,
}

return skill
