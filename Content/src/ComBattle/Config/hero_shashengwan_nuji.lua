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
local baoZOrder = -bd.getBattlePos(col3).y + 1

local atkEffect = bd.addEffect({
parent = nodeParent,
effectName = "effcet_shashengwan",
animation  = "bao",
scale = bd.MinScale,
position3D = atkPos,
eventListener = function(p)
if p.event.stringValue == "di" then
    local diPos = clone(atkPos)
    diPos.y = diPos.y + (30 * bd.MinScale)

    local diZOrder = -bd.getBattlePos(col1).y - 1

    local effect = bd.addEffect({
    parent     = nodeParent,
    effectName = "effcet_shashengwan",
    animation  = "di",
    scale      = bd.MinScale,
    position3D = diPos,
    })
    effect:setLocalZOrder(diZOrder)
else
local value = bd.checkActionType_daji(p.event.stringValue)
if value and params.attackCallback then
    params.attackCallback(value)
end
end
end,
})
atkEffect:setLocalZOrder(baoZOrder)
bd.audio_playEffect("effect_s_shashengwan.mp3")
end


local skill = {
res = {"effcet_shashengwan", },
audio = {"effect_s_shashengwan.mp3"},
excute = function(params)
skill_func(params)
end,
}

return skill
