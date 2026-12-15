--犬夜叉["hero_quanyecha"]
local skill = {
res = {"effect_quanyecha","effect_shanguang"},
audio = {"effect_s_quanyecha"},
excute = function(params)

--第一位id ， 第二位id ， 动画位置
local target1 , target2 , pos = colPosition(params.to)

local node = BattleData:findNodeByPos(params.from)

-- 地裂
local dilieEffect = require("ComBattle.BattleEffect"):addEffect({
effectName = "effect_quanyecha",
animation = "dilie",
position = cc.p(pos.x, pos.y) , parent = node:getParent(),
rotationY = (node.config.type == BattleObjectType.eEnemy),
endRelease = true,
scale = Adapter.MinScale,
})

local effect = require("ComBattle.BattleEffect"):addEffect({
effectName = "effect_quanyecha",
animation = "bao",
position = cc.p(pos.x, pos.y - 10*Adapter.MinScale) , parent = node:getParent(),
rotationY = (node.config.type == BattleObjectType.eEnemy),
endRelease = true,
scale = Adapter.MinScale,
eventListener = function(p)
if (p.event.stringValue == "daji1") then
    if target1 and params.attackCallback then
        params.attackCallback(target1)
    end
elseif (p.event.stringValue == "daji2") then
if target2 and params.attackCallback then
    params.attackCallback(target2)
end

local flashEffect = require("ComBattle.BattleEffect"):addEffect({
effectName = "effect_shanguang",
animation = "heibai",
position = cc.p(display.cx, display.cy) , parent = node:getParent(),
rotationY = (node.config.type == BattleObjectType.eEnemy),
endRelease = true,
scale = Adapter.MinScale,
})
flashEffect:setLocalZOrder(MAX_NODE_ZORDER)
end
end
})

playEffect("effect_s_quanyecha.mp3")

if target2 then
    effect:setLocalZOrder(BattleData:findNodeByPos(target2):getLocalZOrder() + 1)
elseif target1 then
effect:setLocalZOrder(BattleData:findNodeByPos(target1):getLocalZOrder() + 1)
end
end,
}

return skill
