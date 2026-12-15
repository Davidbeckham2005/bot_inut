-- 神久夜["hero_shenjiuye"]
local skill = {
res = {"effect_shenjiuye", },
audio = {"effect_s_shenjiuye"},
excute = function(params)
local target1, target2, target3, pos, col1, col2, col3 = rowPosition(params.to)

local node = BattleData:findNodeByPos(params.from)
local pos = BattleData:getPosition(col2)
local diffx  = (node.config.type == BattleObjectType.eEnemy) and -25*Adapter.MinScale or 25*Adapter.MinScale
pos.x = pos.x + diffx

local effect = require("ComBattle.BattleEffect"):addEffect({
effectName = "effect_shenjiuye" ,
position = pos , parent = node:getParent(),
rotationY = (node.config.type == BattleObjectType.eEnemy),
endRelease = true,
scale = Adapter.MinScale,
completeListener = function(p)
if params.animFinishCallback then
    params.animFinishCallback()
end
end,
eventListener = function(p)
if (p.event.stringValue == "daji") then
    if params.attackCallback then
        params.attackCallback()
    end
end
end
})

playEffect("effect_s_shenjiuye.mp3")

effect:setLocalZOrder(MAX_NODE_ZORDER)
end,
}

return skill
