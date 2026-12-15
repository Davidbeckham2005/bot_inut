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

    atkPos.y = atkPos.y + 120 * bd.MinScale

    local expload = function()
    bd.projectTileAtk({
    tileObj = atkEffect,
    to = atkPos,
    zorder = atkZorder,
    callback = function()
    performWithDelay(BattleData.battle.layer, function ( ... )
    SkeletonAnimation.action({skeleton = atkEffect , action = "baodian" , loop = false ,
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
effectName = "effect_yuandiqianpai_b",
animation = "xuli",
scale = bd.MinScale,
endRelease = false,
position3D = fromPos,
eventListener = function(p)
if p.event.stringValue == "daji" then
    expload()

    if i == 1 then
        bd.audio_playEffect("common_yuandiqianpai_b.mp3")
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

local diffy = 160 * bd.MinScale
if params.dmgTimes ~= 1 then
    diffy = 220 * bd.MinScale
end

local zorder = -params.effectPos.y + 1

params.effectPos.y = params.effectPos.y + diffy

local atkEffect = bd.addEffect({
parent = nodeParent,
effectName = "effect_yuandiqianpai_b",
animation = "baodian",
position3D = params.effectPos,
scale = bd.MinScale,
eventListener = function(p)
if p.event.stringValue == "daji" and params.attackCallback then
    params.attackCallback()
end
end,
})
atkEffect:setLocalZOrder(zorder)

bd.audio_playEffect("common_yuandiqianpai_b.mp3")
end


local skill = {
res = {"effect_yuandiqianpai_b", },
audio = {"common_yuandiqianpai_b.mp3"},
excute = function(params)
skill_func(params)
end,
explode = function(params)
explode_func(params)
end,
}

return skill
