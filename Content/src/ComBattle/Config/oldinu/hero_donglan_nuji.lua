-- 冬岚 远程直线["hero_donglan"]
local skill = {
res = {"effect_donglan",},
audio = {"effect_s_baitongzhi"},
excute = function(params)
--第一位id ， 第二位id ， 动画位置
local target1 , target2 , pos, col1, col2 = colPosition(params.to)

local pos1 = BattleData:getPosition(col1)
local pos2 = BattleData:getPosition(col2)

local node = BattleData:findNodeByPos(params.from)


local effect = require("ComBattle.BattleEffect"):addEffect({
effectName = "effect_donglan" ,
animation = "bao",
position = cc.p((pos1.x + pos2.x)/2, pos.y) , parent = node:getParent(),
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
elseif  (p.event.stringValue == "end") then
if params.animFinishCallback then
    params.animFinishCallback()
end
end
end
})

playEffect("effect_s_baitongzhi.mp3")

if target2 then
    effect:setLocalZOrder(BattleData:findNodeByPos(target2):getLocalZOrder() + 1)
elseif target1 then
effect:setLocalZOrder(BattleData:findNodeByPos(target1):getLocalZOrder() + 1)
end
end,
}

return skill
