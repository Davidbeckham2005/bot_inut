-- 治疗术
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
local node = BattleData:findNodeByPos(params.from)
local actionArray = {}


for i, af in ipairs(params.to) do

    table.insert(actionArray, cc.CallFunc:create(function()
    local atkPos = bd.getBattlePos(af.toPos)

    local atkEffect = bd.addEffect({
    parent = node:getParent(),
    effectName = "effect_buff_huifushengming",
    scale = 1 * bd.MinScale,
    position3D = atkPos,
    eventListener = function(p)
    if p.event.stringValue == "daji" and params.attackCallback then
        params.attackCallback(1, af)
    end
end,
})
atkEffect:setLocalZOrder(-atkPos.y + 1)
end))

table.insert(actionArray , cc.DelayTime:create(0.02 * i))
end

bd.audio_playEffect("effect_c_huifushengming.mp3")

node:getParent():runAction(cc.Sequence:create(actionArray))
end

local config_zhiliao = {
res = {"effect_buff_huifushengming" },
audio = {"effect_c_huifushengming.mp3"},
excute = function(params)
skill_func(params)
end,
}

return config_zhiliao
