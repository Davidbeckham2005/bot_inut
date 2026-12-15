-- 白童子["hero_baitongzhi"]
local skill = {
res = {"effect_baitongzi", },
audio = {"effect_s_baitongzhi"},
excute = function(params)

--第一位id ， 第二位id ， 第三位id , 动画位置
local target1 , target2 , target3 , pos = rowPosition(params.to)
local node = BattleData:findNodeByPos(params.from)
local effect = require("ComBattle.BattleEffect"):addEffect({
effectName = "effect_baitongzi" ,
position = cc.p(pos.x , pos.y) , parent = node:getParent(),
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
elseif (p.event.stringValue == "daji3") then
if target3 and params.attackCallback then
    params.attackCallback(target3)
end
end
end
})

playEffect("effect_s_baitongzhi.mp3")

effect:setLocalZOrder(MAX_NODE_ZORDER)
end,
}

return skill
