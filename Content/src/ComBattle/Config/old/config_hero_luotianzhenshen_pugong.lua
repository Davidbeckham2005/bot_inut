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

local target1, target2, target3, col1, col2, col3 = bd.rowPosition(params.to)

local atkPos = bd.getBattlePos(col2)
local zorder = -atkPos.y + 1

atkPos.y = atkPos.y + 60 * bd.MinScale


local idx = 0
local atkEffect = bd.addEffect({
parent = nodeParent,
effectName = "hero_luotianzhenshen_pugong",
scale = bd.MinScale,
position3D = atkPos,
eventListener = function(p)
local value = bd.checkActionType_daji(p.event.stringValue)
if value and params.attackCallback then
    params.attackCallback(value)

    idx = idx + 1
    if idx == 1 then
        bd.flashScreen("hong_kong")
    end
end
end,
})

atkEffect:setLocalZOrder(zorder)

bd.audio_playEffect("hero_luotianzhenshen_pugong.mp3")
end


local skill = {
res = {"hero_luotianzhenshen_pugong", },
audio = {"hero_luotianzhenshen_pugong.mp3"},
excute = function(params)
skill_func(params)
end,
}

return skill
