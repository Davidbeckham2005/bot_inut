local function skill_func(params)
bd.audio_playEffect("effect_s_mengxindashi.mp3")
end

-- 爆炸效果实现
--[[
params:
from 			人物节点
to 				攻击的对象
effectPos 		攻击目标位置
attackCallback  伤害结算函数
return:
NULL
]]
local function explode_func(params)
local nodeParent = BattleData.battle.layer.plant

local actionArray = {}

local aniName = "a"
if params.dmgTimes == 2 then
    aniName = "b"
end


local rotationY = ((params.from > 6) and 180 or nil)
for i, af in ipairs(params.to) do
    table.insert(actionArray, cc.CallFunc:create(function()
    local atkPos = bd.getBattlePos(af.toPos)
    local zorder = -atkPos.y + 1
    atkPos.y = atkPos.y + 60 *bd.MinScale

    local atkEffect = bd.addEffect({
    parent        = nodeParent,
    effectName    = "effect_mengxindashi",
    animation     = aniName,
    scale         = bd.MinScale,
    position3D    = atkPos,
    rotationY     = rotationY,
    eventListener = function(p)
    local value = bd.checkActionType_daji(p.event.stringValue)
    if value and params.attackCallback and i == 1 then
        params.attackCallback()
    end
end,
})

atkEffect:setLocalZOrder(zorder)
end))
end


nodeParent:runAction(cc.Sequence:create(actionArray))
end


local skill = {
res = {"effect_mengxindashi", },
audio = {"effect_s_mengxindashi.mp3"},
excute = function(params)
skill_func(params)
end,
explode = function(params)
explode_func(params)
end,
}

return skill
