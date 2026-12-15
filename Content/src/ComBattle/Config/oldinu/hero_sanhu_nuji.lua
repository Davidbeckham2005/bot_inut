-- 珊瑚 原地施法（直线攻击）["hero_sanhu"]
local skill = {
res = {"effcet_sanhu",},
audio = {"effect_s_sanhu"},
excute = function(params)
--第一位id ， 第二位id ， 动画位置
local target1 , target2 , pos, col1, col2 = colPosition(params.to)

local pos1 = BattleData:getPosition(col1)
local pos2 = BattleData:getPosition(col2)

local node = BattleData:findNodeByPos(params.from)


local effect1 = require("ComBattle.BattleEffect"):addEffect({
effectName = "effcet_sanhu",
animation = "di",
position = cc.p((pos1.x + pos2.x)/2, pos.y) , parent = node:getParent(),
rotationY = (node.config.type == BattleObjectType.eEnemy),
endRelease = true,
scale = Adapter.MinScale,
})
effect1:setLocalZOrder(0)


local effect = require("ComBattle.BattleEffect"):addEffect({
effectName = "effcet_sanhu" ,
animation = "zhuang",
position = cc.p((pos1.x + pos2.x)/2, pos.y) , parent = node:getParent(),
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
end
end
})

playEffect("effect_s_sanhu.mp3")

if target2 then
    effect:setLocalZOrder(BattleData:findNodeByPos(target2):getLocalZOrder() + 1)
elseif target1 then
effect:setLocalZOrder(BattleData:findNodeByPos(target1):getLocalZOrder() + 1)
end
end,
}

return skill
