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


local yunEffect = bd.addEffect({
parent = nodeParent,
effectName = "effect_chuyuyan_nuji",
animation = "yun",
scale = bd.MinScale,
position3D = params.effectPos,
eventListener = function(p)
local value = bd.checkActionType_daji(p.event.stringValue)
if value and params.attackCallback then
    params.attackCallback(value, af)
end
end,
})
yunEffect:setLocalZOrder(bd.BattleLayerZorder.eSkillMask - 1)

bd.audio_playEffect("hero_chuyuyan_nuji1.mp3")


for i, af in ipairs(params.to) do
    table.insert(actionArray, cc.CallFunc:create(function()
    local atkPos = bd.getBattlePos(af.toPos)
    local zorder = -atkPos.y + 1
    atkPos.y = atkPos.y + 30 * bd.MinScale

    local atkEffect = bd.addEffect({
    parent = nodeParent,
    effectName = "effect_chuyuyan_nuji",
    animation = "daji",
    scale = bd.MinScale,
    position3D = atkPos,
    eventListener = function(p)
    local value = bd.checkActionType_daji(p.event.stringValue)
    if value and params.attackCallback then
        params.attackCallback(value, af)

        bd.audio_playEffect("hero_chuyuyan_nuji2.mp3")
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

bd.screenEffect("taihejin_g")


nodeParent:runAction(cc.Sequence:create(actionArray))
end



local skill = {
res = {"effect_chuyuyan_nuji", },
audio = {"hero_chuyuyan_nuji1.mp3", "hero_chuyuyan_nuji2.mp3"},
excute = function(params)
skill_func(params)
end,
}

return skill
