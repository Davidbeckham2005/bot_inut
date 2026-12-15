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

    local aniName = "baodian"
    if i ~= 2 then
        aniName = "huangbaodian"
    end

    atkPos.y = atkPos.y + 120 * bd.MinScale

    local expload = function()
    bd.projectTileAtk({
    tileObj = atkEffect,
    to = atkPos,
    zorder = atkZorder,
    callback = function()
    performWithDelay(BattleData.battle.layer, function ( ... )
    SkeletonAnimation.action({skeleton = atkEffect , action = aniName , loop = false ,
    completeListener = function(p)
    atkEffect:removeFromParent(true)
end,
eventListener = function(p)
p.self = atkEffect
bd.handleShakeEvent(p)

if p.event.stringValue == "daji" and params.attackCallback then
    params.attackCallback(1, af)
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
effectName = "effect_yuandiqianpai_a",
animation = "xuli",
scale = bd.MinScale * 1.2,
endRelease = false,
position3D = fromPos,
eventListener = function(p)
if p.event.stringValue == "daji" then
    expload()

    if i == 1 then
        bd.audio_playEffect("common_yuandiqianpai_a2.mp3")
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


    local diffy = 40 * bd.MinScale
    local effectName = "effect_jinzhandanti_b"
    local aniName = "animation"
    if params.dmgTimes == 1 then
        effectName = "effect_yuandiqianpai_a"
        aniName = "huangbaodian"
        diffy = 120 * bd.MinScale
    end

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

bd.audio_playEffect("common_yuandiqianpai_a2.mp3")
end))

end


nodeParent:runAction(cc.Sequence:create(actionArray))
end


local skill = {
res = {"effect_yuandiqianpai_a", "effect_jinzhandanti_b"},
audio = {"common_yuandiqianpai_a2.mp3"},
excute = function(params)
skill_func(params)
end,
explode = function(params)
explode_func(params)
end,
}

return skill
