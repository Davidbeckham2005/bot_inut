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
    atkPos.y = atkPos.y - 30 * bd.MinScale
    local zorder = -atkPos.y + 1

    local atkTime = 0
    local atkEffect = bd.addEffect({
    parent = nodeParent,
    effectName = "effect_bingjingshou_nuji",
    scale = bd.MinScale * 0.8,
    position3D = atkPos,
    eventListener = function(p)
    local value = bd.checkActionType_daji(p.event.stringValue)
    if value and params.attackCallback then
        params.attackCallback(value, af)

        atkTime = atkTime + 1
        if atkTime == 1 then
            bd.audio_playEffect("hero_bingjingshou_nuji2.mp3")
        end
    end
end,
})


atkEffect:setLocalZOrder(zorder)

bd.audio_playEffect("hero_bingjingshou_nuji1.mp3")
end))

if #params.to > 3 then
    table.insert(actionArray , cc.DelayTime:create(0.14 * math.floor(i / 3) ))
else
table.insert(actionArray , cc.DelayTime:create(0.11))
end
end


nodeParent:runAction(cc.Sequence:create(actionArray))
end



local skill = {
res = {"effect_bingjingshou_nuji", },
audio = {"hero_bingjingshou_nuji1.mp3", "hero_bingjingshou_nuji2.mp3"},
excute = function(params)
skill_func(params)
end,
}

return skill
