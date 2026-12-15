--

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

local rotationY = ((params.from > 6) and 180 or nil)
for i, af in ipairs(params.to) do
    table.insert(actionArray, cc.CallFunc:create(function()
    local atkPos = bd.getBattlePos(af.toPos)
    local zorder = -atkPos.y + 1

    if params.dmgTimes == 1 then
        if i == 1 then
            bd.audio_playEffect("effect_s_dinianer1.mp3")
        end
        local atkEffect = bd.addEffect({
        parent        = nodeParent,
        effectName    = "effect_dinianer",
        animation     = "bao",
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
elseif params.dmgTimes == 2 then
local atkEffect2 = bd.addEffect({
parent        = nodeParent,
effectName    = "effect_dinianer",
animation     = "bao2",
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

atkEffect2:setLocalZOrder(zorder)
if i == 1 then
    bd.audio_playEffect("effect_s_dinianer2.mp3")
end
end
end))

if #params.to > 3 then
    table.insert(actionArray , cc.DelayTime:create(0.14 * math.floor(i / 3) ))
else
table.insert(actionArray , cc.DelayTime:create(0.11))
end
end

nodeParent:runAction(cc.Sequence:create(actionArray))
end


local skill = {
res = {"effect_dinianer", },
audio = {"effect_s_dinianer1.mp3", "effect_s_dinianer2.mp3"},
explode = function(params)
dump(params)
explode_func(params)
end,
}

return skill
