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

    atkPos.y = atkPos.y + 200 * bd.MinScale

    local atkEffect = bd.addEffect({
    parent = nodeParent,
    effectName = "effect_xuexian_pugong",
    animation = "animation",
    scale = bd.MinScale,
    position3D = atkPos,
    eventListener = function(p)
    local value = bd.checkActionType_daji(p.event.stringValue)
    if value and params.attackCallback then
        params.attackCallback(value, af)
    end
end,
})

atkEffect:setLocalZOrder(zorder)

bd.audio_playEffect("hero_xuexian_pugong.mp3")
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
res = {"effect_xuexian_pugong", },
audio = {"hero_xuexian_pugong.mp3"},

-- explode = function(params)
-- 	explode_func(params)
-- end,

excute = function(params)
skill_func(params)
end,
}

return skill
