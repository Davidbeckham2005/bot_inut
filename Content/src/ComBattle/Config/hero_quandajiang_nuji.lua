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



for i, af in ipairs(params.to) do
    table.insert(actionArray, cc.CallFunc:create(function()
    local atkPos = bd.getBattlePos(af.toPos)
    local zorder = -atkPos.y + 1

    atkPos.y = atkPos.y + 40 * bd.MinScale

    local function explode()
    local explodeEffect = bd.addEffect({
    parent = nodeParent,
    effectName = "effect_douyawang",
    animation = "b",
    scale = bd.MinScale,
    position3D = atkPos,
    rotationY = params.from > 6 and 180 or nil,
    eventListener = function(p)
    local value = bd.checkActionType_daji(p.event.stringValue)
    if value and params.attackCallback then
        params.attackCallback(value, af)
    end
end,
})

explodeEffect:setLocalZOrder(zorder)
end


local atkTime = 0
local atkEffect = bd.addEffect({
parent = nodeParent,
effectName = "effect_douyawang",
animation = "a",
scale = bd.MinScale,
position3D = atkPos,
rotationY = params.from > 6 and 180 or nil,
eventListener = function(p)
local value = bd.checkActionType_daji(p.event.stringValue)
if value and params.attackCallback then
    params.attackCallback(value, af)

    atkTime = atkTime + 1

    if atkTime == 3 then
        explode()
    end
    if i == 1 then
        bd.audio_playEffect("effect_s_quandajiang.mp3")
    end
end
end,
})

atkEffect:setLocalZOrder(zorder)
end))

table.insert(actionArray , cc.DelayTime:create(0.05 * i))
end

nodeParent:runAction(cc.Sequence:create(actionArray))
end


local skill = {
res = {"effect_douyawang", },
audio = {"effect_s_quandajiang.mp3"},
excute = function(params)
skill_func(params)
end,
}

return skill
