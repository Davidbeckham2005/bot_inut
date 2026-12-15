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

    atkPos.y = atkPos.y + 120 * bd.MinScale

    local atkEffect = bd.addEffect({
    parent = nodeParent,
    effectName = "effect_nvzhujue_pugong",
    scale = bd.MinScale * 1.25,
    position3D = atkPos,
    eventListener = function(p)
    local value = bd.checkActionType_daji(p.event.stringValue)
    if value and params.attackCallback then
        params.attackCallback(value, af)
    end
end,
})

atkEffect:setLocalZOrder(zorder)

bd.audio_playEffect("hero_nvzhujue_pugong.mp3")
end))

if #params.to > 3 then
    table.insert(actionArray , cc.DelayTime:create(0.14 * math.floor(i / 3) ))
else
table.insert(actionArray , cc.DelayTime:create(0.11))
end

end


nodeParent:runAction(cc.Sequence:create(actionArray))
end




-- 爆炸效果实现
--[[
params:
from            人物节点
to              攻击的对象
effectPos       攻击目标位置
attackCallback  伤害结算函数
return:
NULL
]]
local function explode_func(params)
params.attackCallback()

local tmpShake = {0, -35, 0, 1}

bd.shakeTimes({node = BattleData.battle.layer,
time = 3,
direction = cc.vec3(rotationY and -tonumber(tmpShake[1]) or tonumber(tmpShake[1]), rotationX and -tonumber(tmpShake[2]) or tonumber(tmpShake[2]), tonumber(tmpShake[3])),
duration = 0.1
})

if params.dmgTimes == 1 then
    bd.audio_playEffect("hero_nvzhujue_pugong1.mp3")
else
bd.audio_playEffect("hero_nvzhujue_pugong2.mp3")
end
end


local skill = {
res = {"effect_nvzhujue_pugong", },
audio = {"hero_nvzhujue_pugong.mp3"},

explode = function(params)
explode_func(params)
end,

excute = function(params)
skill_func(params)
end,
}

return skill
