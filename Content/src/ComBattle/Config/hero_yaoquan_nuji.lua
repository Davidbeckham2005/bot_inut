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

local row1, row2, zorderPos
if params.from < 7 then
    row1, row2 = 8, 11
else
row1, row2 = 2, 5
end

zorderPos = bd.getBattlePos(3)


local atkPos = cc.pMidpoint(bd.getBattlePos(row1), bd.getBattlePos(row2))


local atkEffect = bd.addEffect({
parent = nodeParent,
effectName = "effect_boss_yaoquan",
scale = bd.MinScale,
position = atkPos,
eventListener = function(p)
local value = bd.checkActionType_daji(p.event.stringValue)
if value and params.attackCallback then
    params.attackCallback(value)

    bd.audio_playEffect("effect_s_yaoquan.mp3")
end
end
})

atkEffect:setLocalZOrder(-zorderPos.y + 1)

bd.audio_playEffect("effect_s_yaoquan.mp3")
end



local chengchangsheng_pugong = {
res = {"effect_boss_yaoquan", },
audio = {"hero_baixianyisheng_nuji.mp3"},
excute = function(params)
skill_func(params)
end,
}

return chengchangsheng_pugong
