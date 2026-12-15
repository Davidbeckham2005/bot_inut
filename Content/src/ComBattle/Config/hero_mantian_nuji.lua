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

local atkPos = bd.getBattlePos(params.from)
local zorder = -atkPos.y + 2

atkPos.y = atkPos.y + 40 * bd.MinScale

local rotationY = ((params.from > 6) and 180 or nil)
local atkEffect = bd.addEffect({
parent = nodeParent,
effectName = "effect_mantian",
animation = "gaungjian",
scale = bd.MinScale,
rotationY = rotationY,
position3D = atkPos,
eventListener = function(p)
table.sort(params.to, function(a, b)
return a.toPos < b.toPos
end)
for i, af in ipairs(params.to) do
    table.insert(actionArray, cc.CallFunc:create(function()
    local atkPos2 = bd.getBattlePos(af.toPos)

    atkPos2.y = atkPos2.y + 40 * bd.MinScale

    local baoEffect = bd.addEffect({
    parent = nodeParent,
    effectName = "effect_mantian",
    animation = "bao",
    rotationY = rotationY,
    scale = bd.MinScale,
    position3D = atkPos2,
    eventListener = function(p)
    local value = bd.checkActionType_daji(p.event.stringValue)
    if value and params.attackCallback then
        params.attackCallback(value, af)
    end
end,
})


baoEffect:setLocalZOrder(zorder - 1)

if i == 1 then
    bd.audio_playEffect("effect_s_yunmu.mp3")
end
end))

if #params.to > 3 then
    table.insert(actionArray , cc.DelayTime:create(0.11 * math.floor(i / 3) ))
else
table.insert(actionArray , cc.DelayTime:create(0.1))
end
end

nodeParent:runAction(cc.Sequence:create(actionArray))
end,
})


atkEffect:setLocalZOrder(zorder)

bd.audio_playEffect("effect_s_yunmu.mp3")
end



local skill = {
res = {"effect_mantian", },
audio = {"effect_s_yunmu.mp3"},
excute = function(params)
skill_func(params)
end,
}

return skill
