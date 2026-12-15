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
local zorderPos, rotation, zorderPos2
local target1, target2, row1, row2 = bd.colPosition(params.to)

if params.from < 7 then
    zorderPos = bd.getBattlePos(row1)
    zorderPos2 = bd.getBattlePos(row2)
    rotation = cc.vec3(0, 0, 0)
else
zorderPos = bd.getBattlePos(row2)
zorderPos2 = bd.getBattlePos(row1)
rotation = cc.vec3(180, 0, 0)
diffy = 150 * bd.MinScale
end


local atkPos = cc.pMidpoint(clone(bd.BattlePos[row1]), clone(bd.BattlePos[row2]))
atkPos.y = atkPos.y + diffy


local atkEffect = bd.addEffect({
parent = nodeParent,
effectName = "effect_choumentai_nuji",
scale = bd.MinScale,
position = atkPos,
eventListener = function(p)
local value = bd.checkActionType_daji(p.event.stringValue)
if value and params.attackCallback then
    params.attackCallback(value)

    bd.flashScreen("zi_kong")
end
end
})

atkEffect:setLocalZOrder(-zorderPos.y + 1)
atkEffect:setRotation3D(rotation)


local dimianEffect = bd.addEffect({
parent = nodeParent,
effectName = "effect_choumentai_nuji",
animation = "DiMian",
scale = bd.MinScale,
position = atkPos,
eventListener = function(p)
local value = bd.checkActionType_daji(p.event.stringValue)
if value and params.attackCallback then
    params.attackCallback(value)
end
end
})

dimianEffect:setLocalZOrder(-zorderPos2.y - 1)
dimianEffect:setRotation3D(rotation)

bd.audio_playEffect("hero_choumentai_nuji.mp3")
end



local chengchangsheng_pugong = {
res = {"effect_choumentai_nuji", },
audio = {"hero_choumentai_nuji.mp3"},
excute = function(params)
skill_func(params)
end,
}

return chengchangsheng_pugong
