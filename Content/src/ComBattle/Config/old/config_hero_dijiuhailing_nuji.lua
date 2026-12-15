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

local target1, target2, target3, col1, col2, col3 = bd.rowPosition(params.to)

local atkPos = bd.getBattlePos(col2)

local atkEffect = bd.addEffect({
parent = nodeParent,
effectName = "effect_dijiuhailing_nuji",
scale = bd.MinScale * 1.3,
position3D = atkPos,
eventListener = function(p)
local value = bd.checkActionType_daji(p.event.stringValue)
if value and params.attackCallback then
    params.attackCallback(value)


    bd.audio_playEffect("hero_dijiuhailing_nuji2.mp3")
end
end,
})

atkEffect:setLocalZOrder(-atkPos.y + 1)

bd.audio_playEffect("hero_dijiuhailing_nuji1.mp3")
end



local chengchangsheng_pugong = {
res = {"effect_dijiuhailing_nuji", },
audio = {"hero_dijiuhailing_nuji1.mp3", "hero_dijiuhailing_nuji2.mp3"},
excute = function(params)
skill_func(params)
end,
}

return chengchangsheng_pugong
