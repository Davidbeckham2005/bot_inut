--[[
params:
from            人物节点
to              攻击的对象
effectPos       攻击目标位置
attackCallback  伤害结算函数
return:
NULL
]]


local function skill_func(params)
local nodeParent = BattleData.battle.layer.plant

local target1, target2, target3, col1, col2, col3 = bd.rowPosition(params.to)

local atkPos = bd.getBattlePos(col2)
local zorder = -atkPos.y + 1

atkPos.y = atkPos.y + 80 * bd.MinScale


local atkEffect = bd.addEffect({
parent = nodeParent,
effectName = "effect_yigu_nuji",
scale = bd.MinScale,
position3D = atkPos,
eventListener = function(p)
local value = bd.checkActionType_daji(p.event.stringValue)
if value and params.attackCallback then
    params.attackCallback(value)

    bd.audio_playEffect("common_daji4.mp3")
end
end,
})

atkEffect:setLocalZOrder(zorder)

bd.audio_playEffect("hero_yigu_nuji.mp3")
end


local skill = {
res = {"effect_yigu_nuji", },
audio = {"hero_yigu_nuji.mp3", "common_daji4.mp3"},
excute = function(params)
skill_func(params)
end,
}

return skill
