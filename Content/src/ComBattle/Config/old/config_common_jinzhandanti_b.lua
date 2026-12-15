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


    local atkEffect = bd.addEffect({
    parent = nodeParent,
    effectName = "effect_jinzhandanti_b",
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

bd.audio_playEffect("common_jinzhandanti_b.mp3")
end))

table.insert(actionArray , cc.DelayTime:create(0.1 * i))
end



nodeParent:runAction(cc.Sequence:create(actionArray))
end



-- 爆炸效果实现
--[[
params:
from 			人物节点
to 				攻击的对象
effectPos 		攻击目标位置
attackCallback  伤害结算函数
return:
NULL
]]
local function explode_func(params)
local nodeParent = BattleData.battle.layer.plant

local actionArray = {}



for i, af in ipairs(params.to) do
    table.insert(actionArray, cc.CallFunc:create(function()
    local atkPos = bd.getBattlePos(af.toPos)
    local zorder = -atkPos.y + 1


    local diffy = 40 * bd.MinScale
    local effectName = "effect_jinzhandanti_b"
    local aniName = "animation"

    atkPos.y = atkPos.y + diffy

    local atkEffect = bd.addEffect({
    parent = nodeParent,
    effectName = effectName,
    animation = aniName,
    scale = bd.MinScale,
    position3D = atkPos,
    eventListener = function(p)
    local value = bd.checkActionType_daji(p.event.stringValue)
    if value and params.attackCallback and i == 1 then
        params.attackCallback()
    end
end,
})


atkEffect:setLocalZOrder(zorder)

bd.audio_playEffect("common_jinzhandanti_b.mp3")

end))

end

nodeParent:runAction(cc.Sequence:create(actionArray))
end


local skill = {
res = {"effect_jinzhandanti_b", },
audio = {"common_jinzhandanti_b.mp3"},
explode = function(params)
explode_func(params)
end,
excute = function(params)
skill_func(params)
end,
}

return skill
