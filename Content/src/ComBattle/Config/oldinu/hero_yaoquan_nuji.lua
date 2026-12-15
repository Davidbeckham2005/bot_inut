-- 妖犬["hero_yaoquan"]
local skill = {
res = {"effect_boss_yaoquan", },
audio = {"effect_s_yaoquan"},
excute = function(params)
local node = BattleData:findNodeByPos(params.from)

local t
if (node.config.type == BattleObjectType.eEnemy) then
    t = 3
else
t = 9
end

local pos = BattleData:getPosition(t)

local effect = require("ComBattle.BattleEffect"):addEffect({
effectName = "effect_boss_yaoquan" ,
position = pos , parent = node:getParent(),
rotationY = (node.config.type ~= BattleObjectType.eEnemy),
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
elseif (p.event.stringValue == "sound") then
playEffect("effect_s_yaoquan.mp3")
end
end
})

playEffect("effect_s_yaoquan.mp3")

effect:setLocalZOrder(MAX_NODE_ZORDER)
end,
}

return skill
