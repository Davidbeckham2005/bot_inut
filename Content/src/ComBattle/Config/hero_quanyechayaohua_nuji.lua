--
--[[
params:
from 			人物节点
to 				攻击的对象
effectPos 		攻击目标位置
attackCallback  伤害结算函数
return:
NULL
]]
local function skill_func(params)
local nodeParent = BattleData.battle.layer.plant

local actionArray = {}

local target1, target2, target3, col1, col2, col3 = bd.rowPosition(params.to)
local atkPos = bd.getBattlePos(col2)
local zorder = -bd.getBattlePos(col3).y + 1

local rotationY = ((params.from > 6) and 180 or nil)
local atkEffect = bd.addEffect({
parent        = nodeParent,
effectName    = "effect_quanyechayaohua_nuji",
scale         = bd.MinScale,
position3D    = atkPos,
rotationY     = rotationY,
eventListener = function(p)
local value = bd.checkActionType_daji(p.event.stringValue)
if value and params.attackCallback then
    params.attackCallback(value)
end
end,
})
atkEffect:setLocalZOrder(zorder)

bd.audio_playEffect("effect_s_shenjiuye.mp3")
end


local skill = {
res = {"effect_quanyechayaohua_nuji", },
audio = {"effect_s_shenjiuye.mp3"},
excute = function(params)
skill_func(params)
end,
}

return skill
