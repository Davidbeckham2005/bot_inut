-- 近战单体攻击实现
--[[
params:
from 			人物节点
to 				攻击的对象
dmgTimes        表示第几次打击点
effectPos 		攻击目标位置
attackCallback  伤害结算函数
return:
NULL
]]
local function skill_func(params)
local nodeParent = BattleData.battle.layer.plant

local diffy = 0
local zorderPos, rotation
local target1, target2, row1, row2 = bd.colPosition(params.to)

if params.from < 7 then
    zorderPos = bd.getBattlePos(row1)
    rotation = cc.vec3(0, 0, 0)
else
zorderPos = bd.getBattlePos(row2)
rotation = cc.vec3(180, 0, 0)
diffy = 220 * bd.MinScale
end


local atkPos = clone(bd.BattlePos[row1])
atkPos.y = atkPos.y + diffy


local atkEffect = bd.addEffect({
parent = nodeParent,
effectName = "effect_bingshanlaozu_pugong",
scale = bd.MinScale * 0.5,
position = atkPos,
eventListener = function(p)
local value = bd.checkActionType_daji(p.event.stringValue)
if value and params.attackCallback then
    params.attackCallback(value)
end
end
})

atkEffect:setLocalZOrder(-zorderPos.y + 1)
atkEffect:setRotation3D(rotation)


bd.audio_playEffect("hero_bingshanlaozu_pugong.mp3")
end



local chengchangsheng_pugong = {
res = {"effect_bingshanlaozu_pugong", },
audio = {"hero_bingshanlaozu_pugong.mp3"},
excute = function(params)
skill_func(params)
end,
}

return chengchangsheng_pugong
