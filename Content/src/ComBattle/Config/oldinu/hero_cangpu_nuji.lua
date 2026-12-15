-- 菖蒲["hero_cangpu"]
local skill = {
res = {"effect_chuangpu",},
audio = {"effect_s_cangpu"},
excute = function(params)
local actionArray = {}

for i , v in pairs(params.to) do
    table.insert(actionArray, cc.CallFunc:create(function()
    local target1 = v.toPos
    local pos = BattleData:getPosition(target1)

    local node = BattleData:findNodeByPos(params.from)

    local effect = require("ComBattle.BattleEffect"):addEffect({
    effectName = "effect_chuangpu" ,
    animation = "texiao",
    position = pos , parent = node:getParent(),
    rotationY = (node.config.type == BattleObjectType.eEnemy),
    endRelease = true,
    scale = Adapter.MinScale,
    completeListener = function(p)
    if params.animFinishCallback and i == 1 then
        params.animFinishCallback()
    end
end,
eventListener = function(p)
if (p.event.stringValue == "effect") then
    playEffect("effect_s_cangpu.mp3")
elseif (p.event.stringValue == "daji") then
if target1 and params.attackCallback then
    params.attackCallback(target1)
end
end
end
})

local effect2 = require("ComBattle.BattleEffect"):addEffect({
effectName = "effect_chuangpu" ,
animation = "houdi",
position = pos , parent = node:getParent(),
rotationY = (node.config.type == BattleObjectType.eEnemy),
endRelease = true,
scale = Adapter.MinScale,
})

local effect3 = require("ComBattle.BattleEffect"):addEffect({
effectName = "effect_chuangpu" ,
animation = "qiandi",
position = pos , parent = node:getParent(),
rotationY = (node.config.type == BattleObjectType.eEnemy),
endRelease = true,
scale = Adapter.MinScale,
})


if target1 then
    effect:setLocalZOrder(BattleData:findNodeByPos(target1):getLocalZOrder() + 1)
    effect2:setLocalZOrder(BattleData:findNodeByPos(target1):getLocalZOrder() - 1)
    effect3:setLocalZOrder(BattleData:findNodeByPos(target1):getLocalZOrder() + 1)
end
end))
table.insert(actionArray, cc.DelayTime:create(0.12))
end

BattleData:findNodeByPos(params.from):getParent():runAction(cc.Sequence:create(actionArray))
end,
}

return skill
