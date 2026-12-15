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

    atkPos.y = atkPos.y + (50 * Adapter.MinScale)

    local atkEffect = bd.addEffect({
    parent = nodeParent,
    effectName = "effect_wuxingui",
    animation = "a",
    scale = bd.MinScale * 1.2,
    position3D = atkPos,
    eventListener = function(p)
    local value = bd.checkActionType_daji(p.event.stringValue)
    if value and params.attackCallback then
        params.attackCallback(value, af)
    end

    if p.event.stringValue == "daji0.4" then
        local atkEffect2 = bd.addEffect({
        parent = nodeParent,
        effectName = "effect_wuxingui",
        animation = "b",
        scale = bd.MinScale * 1.2,
        position3D = atkPos,
        eventListener = function(p)
        local value = bd.checkActionType_daji(p.event.stringValue)
        if value and params.attackCallback then
            params.attackCallback(value, af)

            bd.audio_playEffect("effect_s_wuxingui2.mp3")
        end
    end,
    })
    atkEffect2:setLocalZOrder(zorder)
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

bd.audio_playEffect("effect_s_wuxingui.mp3")
nodeParent:runAction(cc.Sequence:create(actionArray))
end



local skill = {
res = {"effect_wuxingui", },
audio = {"effect_s_wuxingui.mp3", "effect_s_wuxingui2.mp3"},
excute = function(params)
skill_func(params)
end,
}

return skill
