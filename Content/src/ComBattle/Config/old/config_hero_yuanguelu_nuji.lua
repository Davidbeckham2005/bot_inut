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

local expload = function( ... )
local actionArray = {}

for i, af in ipairs(params.to) do
    table.insert(actionArray, cc.CallFunc:create(function()
    local atkPos = bd.getBattlePos(af.toPos)
    local atkZorder = -atkPos.y + 1

    local atkEffect = bd.addEffect({
    parent = nodeParent,
    effectName = "effect_yuanguelu_nuji",
    animation = "bao",
    scale = bd.MinScale * 1.2,
    position3D = atkPos,
    endRelease = true,
    eventListener = function(p)
    bd.handleShakeEvent(p)

    if p.event.stringValue == "daji" and params.attackCallback then
        params.attackCallback(1, af)

        if i % 2 == 0 then
            bd.audio_playEffect("hero_yuanguelu_nuji2.mp3")
        end

        if i == 1 then
            bd.flashScreen("zi_kong")
        end
    end
end,
})
atkEffect:setLocalZOrder(-atkZorder + 1)
end))

table.insert(actionArray , cc.DelayTime:create(0.01 * i))
end

nodeParent:runAction(cc.Sequence:create(actionArray))
end

--------------------------------------------------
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
effectName = "effect_yuanguelu_nuji",
animation = "xuan",
scale = bd.MinScale,
position3D = f_pos,
endRelease = true,
eventListener = function(p)
if p.event.stringValue == "daji" then
    expload()
end
end,
})
atkEffect:setLocalZOrder(-f_pos.y + 1)


bd.audio_playEffect("hero_yuanguelu_nuji1.mp3")
end


local skill = {
res = {"effect_yuanguelu_nuji", },
audio = {"hero_yuanguelu_nuji1.mp3", "hero_yuanguelu_nuji2.mp3"},
excute = function(params)
skill_func(params)
end,
-- explode = function(params)
--     explode_func(params)
-- end,
}

return skill
