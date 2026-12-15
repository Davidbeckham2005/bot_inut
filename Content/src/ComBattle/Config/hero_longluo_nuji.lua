-- 近战单体攻击实现
--[[
params:
from            人物节点
to              攻击的对象
dmgTimes        表示第几次打击点
effectPos       攻击目标位置
attackCallback  伤害结算函数
return:
NULL
]]
local function skill_func(params)
local nodeParent = BattleData.battle.layer.plant

local zorderPos
local target1, target2, row1, row2 = bd.colPosition(params.to)
if params.from < 7 then
    zorderPos = bd.getBattlePos(row1)
else
zorderPos = bd.getBattlePos(row2)
end


local atkPos = cc.pMidpoint(bd.getBattlePos(row1), bd.getBattlePos(row2))


local atkEffect = bd.addEffect({
parent = nodeParent,
effectName = "effect_longluo",
scale = bd.MinScale,
position = atkPos,
eventListener = function(p)
local value = bd.checkActionType_daji(p.event.stringValue)
if value and params.attackCallback then
    params.attackCallback(value)
end
end
})

atkEffect:setLocalZOrder(-zorderPos.y + 1)
bd.audio_playEffect("effect_s_longluo.mp3")
end



local chengchangsheng_pugong = {
res = {"effect_longluo", },
audio = {"effect_s_longluo.mp3"},
excute = function(params)
skill_func(params)
end,
}

return chengchangsheng_pugong
