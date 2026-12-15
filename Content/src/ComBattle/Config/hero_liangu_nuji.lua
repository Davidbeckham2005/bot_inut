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

local target1, target2, target3, col1, col2, col3 = bd.rowPosition(params.to)
local atkPos = bd.getBattlePos(col2)
local baoZOrder = -bd.getBattlePos(col3).y + 1

atkPos.y = atkPos.y + 40 * bd.MinScale


local af = {}
for _, v in pairs(params.to) do
    af[v.toPos] = v
end
local rotationY = ((params.from > 6) and 180 or nil)
local atkEffect = bd.addEffect({
parent        = nodeParent,
effectName    = "effect_liangu",
scale         = bd.MinScale,
position3D    = atkPos,
rotationY     = rotationY,
eventListener = function(p)
if (p.event.stringValue == "daji1") then
    if target1 and params.attackCallback then
        params.attackCallback(1, af[target1])
    end
elseif (p.event.stringValue == "daji2") then
if target2 and params.attackCallback then
    params.attackCallback(1, af[target2])
end
elseif (p.event.stringValue == "daji3") then
if target3 and params.attackCallback then
    params.attackCallback(1, af[target3])
end
elseif (p.event.stringValue == "effect") then
playEffect("effect_s_liangu.mp3")
end
end,
})
atkEffect:setLocalZOrder(baoZOrder)
end


local skill = {
res = {"effect_liangu", },
audio = {"effect_s_liangu.mp3"},
excute = function(params)
skill_func(params)
end,
}

return skill
