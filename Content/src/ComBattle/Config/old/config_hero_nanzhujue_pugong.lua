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
local zorder = -params.effectPos.y + 1

params.effectPos.y = params.effectPos.y + params.dmgTimes * 70 * bd.MinScale


local atkEffect = bd.addEffect({
parent = nodeParent,
effectName = "effect_yuandidanti_b",
animation = "baodian",
scale = bd.MinScale,
position3D = params.effectPos,
eventListener = function(p)
if p.event.stringValue == "daji" and params.attackCallback then
    params.attackCallback()
end
end,
})
atkEffect:setLocalZOrder(zorder)


if params.dmgTimes == 1 then
    bd.audio_playEffect("hero_nanzhujue_pugong1.mp3")
else
bd.audio_playEffect("hero_nanzhujue_pugong2.mp3")
end
end


local skill = {
res = {"effect_yuandidanti_b", },
audio = {"hero_nanzhujue_pugong1.mp3", "hero_nanzhujue_pugong2.mp3"},
explode = function(params)
explode_func(params)
end,
}

return skill
