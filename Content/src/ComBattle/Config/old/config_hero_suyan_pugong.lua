--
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

local actionArray = {}



for i, af in ipairs(params.to) do
    table.insert(actionArray, cc.CallFunc:create(function()
    local atkPos = bd.getBattlePos(af.toPos)
    local zorder = -atkPos.y + 1
    atkPos.y = atkPos.y + 130 * bd.MinScale

    local atkEffect = bd.addEffect({
    parent = nodeParent,
    effectName = "effect_suyan_pugong",
    scale = bd.MinScale,
    position3D = atkPos,
    eventListener = function(p)
    local value = bd.checkActionType_daji(p.event.stringValue)
    if value and params.attackCallback then
        params.attackCallback(value, af)

    elseif p.event.stringValue == "audio" then
    bd.audio_playEffect("hero_suyan_pugong2.mp3")
end
end,
})


atkEffect:setLocalZOrder(zorder)
end))

if #params.to > 3 then
    table.insert(actionArray , cc.DelayTime:create(0.14 * math.floor(i / 3) ))
else
table.insert(actionArray , cc.DelayTime:create(0.11))
end
end

bd.audio_playEffect("hero_suyan_pugong1.mp3")

nodeParent:runAction(cc.Sequence:create(actionArray))
end



local skill = {
res = {"effect_suyan_pugong", },
audio = {"hero_suyan_pugong1.mp3", "hero_suyan_pugong2.mp3"},
excute = function(params)
skill_func(params)
end,
}

return skill
