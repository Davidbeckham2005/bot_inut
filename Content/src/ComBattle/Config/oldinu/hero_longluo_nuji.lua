-- 龙罗["hero_longluo"]
local skill = {
res = {"effect_longluo", },
audio = {"effect_s_longluo"},
excute = function(params)
--第一位id ， 第二位id ， 动画位置
local target1 , target2 , pos = colPosition(params.to)

local node = BattleData:findNodeByPos(params.from)
local effect = require("ComBattle.BattleEffect"):addEffect({
effectName = "effect_longluo" ,
position = pos , parent = node:getParent(),
rotationY = (node.config.type == BattleObjectType.eEnemy),
endRelease = true,
scale = Adapter.MinScale,
eventListener = function(p)
if (p.event.stringValue == "daji") then
    if target1 and params.attackCallback then
        params.attackCallback(target1)
    end

    if target2 and params.attackCallback then
        params.attackCallback(target2)
    end
end
end
})

playEffect("effect_s_longluo.mp3")

if target1 then
    effect:setLocalZOrder(BattleData:findNodeByPos(target1):getLocalZOrder() + 1)
elseif target2 then
effect:setLocalZOrder(BattleData:findNodeByPos(target2):getLocalZOrder() + 1)
end
end,
}

return skill
