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

local atkEffect = bd.addEffect({
parent        = nodeParent,
effectName    = "effect_nanzhu_c",
animation 	  = "shanguang",
scale         = bd.MinScale,
position3D    = cc.p(bd.cx, bd.cy),
eventListener = function(p)
if p.event.stringValue == "bao" then
    local actionArray = {}
    local rotationY = ((params.from > 6) and 180 or nil)
    for i, af in ipairs(params.to) do
        table.insert(actionArray, cc.CallFunc:create(function()
        local atkPos = bd.getBattlePos(af.toPos)
        local zorder = -atkPos.y + 1

        local atkEffect = bd.addEffect({
        parent        = nodeParent,
        effectName    = "effect_nanzhu_c",
        animation     = "bao",
        scale         = bd.MinScale,
        position3D    = atkPos,
        rotationY     = rotationY,
        eventListener = function(p)
        local value = bd.checkActionType_daji(p.event.stringValue)
        if value and params.attackCallback then
            params.attackCallback(value, af)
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

bd.audio_playEffect("effect_snanzhujiao_a.mp3")

nodeParent:runAction(cc.Sequence:create(actionArray))
end
end,
})

-- atkEffect:setLocalZOrder(zorder)
end



local skill = {
res = {"effect_nanzhu_c", },
audio = {"effect_snanzhujiao_a.mp3"},
excute = function(params)
skill_func(params)
end,
}

return skill
