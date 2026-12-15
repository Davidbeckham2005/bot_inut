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

local target1, target2, target3, col1, col2, col3 = bd.rowPosition(params.to)

local expload = function(idx)
local tmpIdx = 0
if idx == 3 then
    tmpIdx = target3
elseif idx == 2 then
tmpIdx = target2
elseif idx == 1 then
tmpIdx = target1
end
for i, af in ipairs(params.to) do
    if af.toPos == tmpIdx then
        local atkPos = bd.getBattlePos(af.toPos)
        local zorder = -atkPos.y + 1
        atkPos.y = atkPos.y + 120 * bd.MinScale

        local atkEffect = bd.addEffect({
        parent = nodeParent,
        effectName = "effect_shajiudong_pugong",
        animation = "jizhong",
        scale = bd.MinScale,
        position3D = atkPos,
        eventListener = function(p)
        local value = bd.checkActionType_daji(p.event.stringValue)
        if value and params.attackCallback then
            params.attackCallback(value, af)
        end
    end,
    })


    atkEffect:setLocalZOrder(zorder)
end
end
end

--------------------------------------------------
local f_pos = bd.getBattlePos(col2)
local fzorder = -f_pos.y + 1
f_pos.y = f_pos.y + 120 * bd.MinScale

local idx = 0
local feixingEffect = bd.addEffect({
parent = nodeParent,
effectName = "effect_shajiudong_pugong",
animation = "feixing",
scale = bd.MinScale,
position3D = f_pos,
endRelease = true,
eventListener = function(p)
if p.event.stringValue == "daji" then
    idx = idx + 1
    expload(idx)

    bd.audio_playEffect("hero_shajiudong_pugong2.mp3")
end
end,
})
feixingEffect:setLocalZOrder(fzorder)

bd.audio_playEffect("hero_shajiudong_pugong1.mp3")
end


local skill = {
res = {"effect_shajiudong_pugong", },
audio = {"hero_shajiudong_pugong1.mp3", "hero_shajiudong_pugong2.mp3"},
excute = function(params)
skill_func(params)
end,
}

return skill
