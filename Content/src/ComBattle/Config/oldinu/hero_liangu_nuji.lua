--炼骨["hero_liangu"]
local skill = {
res = {"effect_liangu", },
audio = {"effect_s_liangu"},
excute = function(params)
--第一位id ， 第二位id ， 第三位id , 动画位置
local target1 , target2 , target3 , pos = rowPosition(params.to)
local node = BattleData:findNodeByPos(params.from)
local effect = require("ComBattle.BattleEffect"):addEffect({
effectName = "effect_liangu" ,
position = cc.p(pos.x , pos.y + 80*Adapter.MinScale) , parent = node:getParent(),
rotationY = (node.config.type == BattleObjectType.eEnemy),
endRelease = true,
scale = Adapter.MinScale,
completeListener = function(p)
if params.animFinishCallback then
    params.animFinishCallback()
end
end,
eventListener = function(p)
if (p.event.stringValue == "daji1") then
    if target1 and params.attackCallback then
        params.attackCallback(target1)
    end
elseif (p.event.stringValue == "daji2") then
if target2 and params.attackCallback then
    params.attackCallback(target2)
end
elseif (p.event.stringValue == "daji3") then
if target3 and params.attackCallback then
    params.attackCallback(target3)
end
elseif (p.event.stringValue == "effect") then
playEffect("effect_s_liangu.mp3")
end
end
})

effect:setLocalZOrder(MAX_NODE_ZORDER)
end,
}

return skill
