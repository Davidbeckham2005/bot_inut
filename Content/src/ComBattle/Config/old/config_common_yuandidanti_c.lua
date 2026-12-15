-- 近战单体攻击实现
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
local fromPos = bd.getBattlePos(params.from)


local actionArray = {}

for i, af in ipairs(params.to) do
    table.insert(actionArray, cc.CallFunc:create(function()
    local atkEffect
    local atkPos = bd.getBattlePos(af.toPos)
    local zorder = math.min(fromPos.y, atkPos.y)
    local atkZorder = -atkPos.y + 1

    atkPos.y = atkPos.y + 160 * bd.MinScale

    local expload = function()
    bd.projectTileAtk({
    tileObj = atkEffect,
    to = atkPos,
    zorder = atkZorder,
    callback = function()
    performWithDelay(BattleData.battle.layer, function ( ... )
    SkeletonAnimation.action({skeleton = atkEffect , action = "baozha" , loop = false ,
    completeListener = function(p)
    atkEffect:removeFromParent(true)
end,
eventListener = function(p)
p.self = atkEffect
bd.handleShakeEvent(p)

if p.event.stringValue == "daji" and params.attackCallback then
    params.attackCallback(1, af)

    bd.audio_playEffect("common_yuandidanti_c2.mp3")
end
end,
})
end, 0.01 / bd.BattleSpeedOriginal)
end
})
end

-- 吸收效果
atkEffect = bd.addEffect({
parent = nodeParent,
effectName = "effect_yuandidanti_c",
animation = "xuli",
scale = bd.MinScale,
endRelease = false,
position3D = fromPos,
eventListener = function(p)
if p.event.stringValue == "daji" then
    expload()

    if i == 1 then
        bd.audio_playEffect("common_yuandidanti_c1.mp3")
    end
end
end,
})
atkEffect:setLocalZOrder(-zorder + 1)

--
bd.ajustTileRotation(params.from, fromPos, atkPos, atkEffect)
end))

table.insert(actionArray , cc.DelayTime:create(0.01 * i))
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
local nodeParent = BattleData.battle.layer.plant

local actionArray = {}



for i, af in ipairs(params.to) do
    table.insert(actionArray, cc.CallFunc:create(function()
    local atkPos = bd.getBattlePos(af.toPos)
    local zorder = -atkPos.y + 1

    local diffy = 110 * bd.MinScale + (params.dmgTimes - 1) * 40 * bd.MinScale
    atkPos.y = atkPos.y + diffy

    local atkEffect = bd.addEffect({
    parent = nodeParent,
    effectName = "effect_yuandidanti_c",
    animation = "baozha",
    scale = bd.MinScale,
    position3D = atkPos,
    eventListener = function(p)
    local value = bd.checkActionType_daji(p.event.stringValue)
    if value and params.attackCallback and i == 1 then
        params.attackCallback(value)
    end
end,
})


atkEffect:setLocalZOrder(zorder)

bd.audio_playEffect("common_yuandidanti_a.mp3")
end))

end


nodeParent:runAction(cc.Sequence:create(actionArray))
end



local skill = {
res = {"effect_yuandidanti_c", },
audio = {"common_yuandidanti_c1.mp3", "common_yuandidanti_c2.mp3"},
excute = function(params)
skill_func(params)
end,
explode = function(params)
explode_func(params)
end,
}

return skill

