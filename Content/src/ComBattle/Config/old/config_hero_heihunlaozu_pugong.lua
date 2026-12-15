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

    bd.audio_playEffect("hero_heihunlaozu_pugong2.mp3")
end
end,
})
end, 0.01 / bd.BattleSpeedOriginal)
end
})
end

-- 吸收效果
local firstEvent = true
atkEffect = bd.addEffect({
parent = nodeParent,
effectName = "effect_heihunlaozu_pugong",
animation = "xuli",
scale = bd.MinScale,
endRelease = false,
position3D = fromPos,
eventListener = function(p)
if p.event.stringValue == "daji" and firstEvent == true then
    expload()

    bd.audio_playEffect("hero_heihunlaozu_pugong1.mp3")
    firstEvent = false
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


local skill = {
res = {"effect_heihunlaozu_pugong", },
audio = {"hero_heihunlaozu_pugong1.mp3", "hero_heihunlaozu_pugong2.mp3"},
excute = function(params)
skill_func(params)
end,
}

return skill
