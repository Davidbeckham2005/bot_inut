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

    fromPos.y = fromPos.y + 20 * bd.MinScale
    local atkZorder = -atkPos.y + 1

    atkPos.y = atkPos.y + 60 * bd.MinScale

    local expload = function()
    bd.projectTileAtk({
    tileObj = atkEffect,
    to = atkPos,
    zorder = atkZorder,
    callback = function()
    atkEffect:runAction(cc.Sequence:create({
    cc.FadeTo:create(0, 0.1),
    cc.CallFunc:create(function( ... )
    atkEffect:stopAllActions()
    atkEffect:removeFromParent(true)
end)
}))

performWithDelay(BattleData.battle.layer, function ( ... )

local explodeEffect = bd.addEffect({
parent = nodeParent,
effectName = "effect_duanbing_jinzhan_pugong_01",
scale = bd.MinScale,
position3D = atkPos,
eventListener = function(p)
local value = bd.checkActionType_daji(p.event.stringValue)
if value and params.attackCallback then
    params.attackCallback(value, af)
end
end,
})


explodeEffect:setLocalZOrder(atkZorder)

end, 0.01 / bd.BattleSpeedOriginal)
end
})
end

-- 吸收效果
atkEffect = cc.Sprite:create("resManual/weapon_xuenv.png")
atkEffect:setPosition3D(fromPos)
atkEffect:setOpacity(0)
nodeParent:addChild(atkEffect)

atkEffect:setLocalZOrder(-zorder + 1)


-- bd.ajustTileRotation(params.from, fromPos, atkPos, atkEffect)

expload()
atkEffect:runAction(cc.FadeTo:create(0.2, 255))

bd.audio_playEffect("effect_c_dongwu.mp3")
end))

table.insert(actionArray , cc.DelayTime:create(0.01 * i))
end

nodeParent:runAction(cc.Sequence:create(actionArray))
end



local skill = {
res = {"effect_yuancheng_toushe_pugong_01", },
audio = {"effect_c_dongwu.mp3"},
excute = function(params)
skill_func(params)
end,
}

return skill
