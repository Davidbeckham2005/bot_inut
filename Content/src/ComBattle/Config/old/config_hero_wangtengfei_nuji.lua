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

local f_pos = nil
local node = BattleData:findNodeByPos(params.from)
if node.config.standType == bd.StandType.eTeammate then
    --敌方放技能。
    f_pos = bd.getBattlePos(8)
elseif node.config.standType == bd.StandType.eEnemy then
f_pos = bd.getBattlePos(5)
end

-- 吸收效果
local atkEffect = bd.addEffect({
parent = nodeParent,
effectName = "effect_wangtengfei_nuji",
scale = 0.6* bd.MinScale,
position3D = f_pos,
endRelease = true,
eventListener = function(p)
bd.handleShakeEvent(p)
local value = bd.checkActionType_daji(p.event.stringValue)
if value and params.attackCallback then
    params.attackCallback(value, af)
end
end,
})
atkEffect:setLocalZOrder(-f_pos.y + 1)

bd.audio_playEffect("hero_wangtengfei_nuji.mp3")
end

local skill = {
res = {"effect_wangtengfei_nuji", },
audio = {"hero_wangtengfei_nuji.mp3"},
excute = function(params)
skill_func(params)
end,
}

return skill
