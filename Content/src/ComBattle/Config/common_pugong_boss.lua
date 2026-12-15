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

    atkPos.y = atkPos.y + 50 * bd.MinScale
    -- atkPos.x = atkPos.x + 120 * bd.MinScale

    local atkEffect = bd.addEffect({
    parent = nodeParent,
    effectName = "effect_dongwu_pugong",
    scale = bd.MinScale,
    position3D = atkPos,
    eventListener = function(p)
    local value = bd.checkActionType_daji(p.event.stringValue)
    if value and params.attackCallback then
        params.attackCallback(value, af)

        local tmpShake = {0, -35, 0, 1}

        bd.shakeTimes({node = cc.Camera:getDefaultCamera(),
        time = 3,
        direction = cc.vec3(rotationY and -tonumber(tmpShake[1]) or tonumber(tmpShake[1]), rotationX and -tonumber(tmpShake[2]) or tonumber(tmpShake[2]), tonumber(tmpShake[3])),
        duration = 0.1
        })

    end
end,
})


local rotation = cc.vec3(0, 180, 0)
if params.from < 7 then
    rotation = cc.vec3(0, 0, 0)
end
atkEffect:setRotation3D(rotation)

atkEffect:setLocalZOrder(zorder)

bd.audio_playEffect("effect_c_dongwu.mp3")
end))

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

    atkPos.y = atkPos.y + 50 * bd.MinScale

    local atkEffect = bd.addEffect({
    parent = nodeParent,
    effectName = "effect_dongwu_pugong",
    scale = bd.MinScale,
    position3D = atkPos,
    eventListener = function(p)
    local value = bd.checkActionType_daji(p.event.stringValue)
    if value and params.attackCallback and i == 1 then
        params.attackCallback()

        local tmpShake = {0, -35, 0, 1}

        bd.shakeTimes({node = cc.Camera:getDefaultCamera(),
        time = 3,
        direction = cc.vec3(rotationY and -tonumber(tmpShake[1]) or tonumber(tmpShake[1]), rotationX and -tonumber(tmpShake[2]) or tonumber(tmpShake[2]), tonumber(tmpShake[3])),
        duration = 0.1
        })
    end
end,
})

local rotation = cc.vec3(0, 180, 0)
if params.from < 7 then
    rotation = cc.vec3(0, 0, 0)
end
atkEffect:setRotation3D(rotation)


atkEffect:setLocalZOrder(zorder)

bd.audio_playEffect("effect_c_dongwu.mp3")
end))

end


nodeParent:runAction(cc.Sequence:create(actionArray))
end



local skill = {
res = {"effect_dongwu_pugong", },
audio = {"effect_c_dongwu.mp3"},
explode = function(params)
explode_func(params)
end,
excute = function(params)
skill_func(params)
end,
}

return skill
