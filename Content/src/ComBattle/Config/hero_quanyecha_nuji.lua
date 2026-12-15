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

local target1, target2, row1, row2 = bd.colPosition(params.to)
local atkPos = bd.getBattlePos(row1)
local baoZOrder = -bd.getBattlePos(row1).y + 1

local rotationY = ((params.from > 6) and 180 or nil)
local atkEffect = bd.addEffect({
parent        = nodeParent,
effectName    = "effect_quanyecha",
animation     = "bao",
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
atkEffect:setLocalZOrder(baoZOrder)

local diZOrder = -bd.getBattlePos(row1).y - 1
local diEffect = bd.addEffect({
parent     = nodeParent,
effectName = "effect_quanyecha",
animation  = "dilie",
rotationY  = rotationY,
scale      = bd.MinScale,
position3D = atkPos,
})
diEffect:setLocalZOrder(diZOrder)

bd.audio_playEffect("effect_s_shenjiuye.mp3")
end


local skill = {
res = {"effect_quanyecha", },
audio = {"effect_s_shenjiuye.mp3"},
excute = function(params)
skill_func(params)
end,
}

return skill
