-- 近战单体攻击实现
--[[
params:
from 			人物节点
to 				攻击的对象
dmgTimes        表示第几次打击点
effectPos 		攻击目标位置
attackCallback  伤害结算函数
return:
NULL
]]
local function skill_func(params)
local nodeParent = BattleData.battle.layer.plant

local target1, target2, target3, col1, col2, col3 = bd.rowPosition(params.to)

local atkPos = bd.getBattlePos(col2)
local zorder = -atkPos.y + 1

atkPos.y = atkPos.y + 180 * bd.MinScale


local atkEffect = bd.addEffect({
parent = nodeParent,
effectName = "effect_jinzhanqianpai_b",
scale = bd.MinScale,
position3D = atkPos,
eventListener = function(p)
local value = bd.checkActionType_daji(p.event.stringValue)
if value and params.attackCallback then
    params.attackCallback(value)
end
end,
})

atkEffect:setLocalZOrder(zorder)

bd.audio_playEffect("common_jinzhanqianpai_b.mp3")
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

    atkPos.y = atkPos.y + 100 * bd.MinScale

    local atkEffect = bd.addEffect({
    parent = nodeParent,
    effectName = "effect_jinzhanqianpai_b",
    scale = bd.MinScale,
    position3D = atkPos,
    eventListener = function(p)
    local value = bd.checkActionType_daji(p.event.stringValue)
    if value and params.attackCallback and i == 1 then
        params.attackCallback()
    end
end,
})


nodeParent:setLocalZOrder(zorder)

bd.audio_playEffect("common_jinzhanqianpai_b.mp3")
end))

end


nodeParent:runAction(cc.Sequence:create(actionArray))
end


local chengchangsheng_pugong = {
res = {"effect_jinzhanqianpai_b", },
audio = {"common_jinzhanqianpai_b.mp3"},

explode = function(params)
explode_func(params)
end,
excute = function(params)
skill_func(params)
end,
}

return chengchangsheng_pugong
