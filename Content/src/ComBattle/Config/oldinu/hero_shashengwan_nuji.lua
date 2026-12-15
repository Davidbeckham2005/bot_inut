-- 杀生丸 原地施法（前排进攻） ["hero_shashengwan"]
local skill = {
res = {"effcet_shashengwan",},
audio = {"effect_s_shashengwan"},
excute = function(params)
--第一位id ， 第二位id ， 第三位id , 动画位置
local target1 , target2 , target3 , pos = rowPosition(params.to)
local node = BattleData:findNodeByPos(params.from)
local effect = require("ComBattle.BattleEffect"):addEffect({
effectName = "effcet_shashengwan",
animation = "bao",
position = cc.p(pos.x , pos.y - 80*Adapter.MinScale) , parent = node:getParent(),
rotationY = (node.config.type == BattleObjectType.eEnemy),
endRelease = true,
scale = Adapter.MinScale,
completeListener = function(p)
if params.animFinishCallback then
    params.animFinishCallback()
end
end,
eventListener = function(p)
if (p.event.stringValue == "di") then
    local effect1 = require("ComBattle.BattleEffect"):addEffect({
    effectName = "effcet_shashengwan",
    animation = "di",
    position = cc.p(pos.x , pos.y) , parent = node:getParent(),
    rotationY = (node.config.type == BattleObjectType.eEnemy),
    endRelease = true,
    scale = Adapter.MinScale,
    })
    effect1:setLocalZOrder(0)
elseif (p.event.stringValue == "daji") then
if params.attackCallback then
    params.attackCallback()
end
end
end
})

playEffect("effect_s_shashengwan.mp3")

effect:setLocalZOrder(MAX_NODE_ZORDER)
end,
}

return skill
