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

local rotationY = ((params.from > 6) and 180 or nil)
if params.dmgTimes == 1 then
    local atkEffect = bd.addEffect({
    parent     = nodeParent,
    effectName = "effect_qinfang",
    animation  = "daoguang",
    scale      = bd.MinScale,
    position3D = params.effectPos,
    rotationY  = rotationY,
    eventListener = function(p)
    dump(p.event.stringValue)
    if p.event.stringValue == "daji" and params.attackCallback then
        params.attackCallback()
    end
end,
})
atkEffect:setLocalZOrder(zorder)

bd.audio_playEffect("effect_s_qinfang.mp3")
elseif params.dmgTimes == 2 then
local baoEfefct = bd.addEffect({
parent     = nodeParent,
effectName = "effect_qinfang",
animation  = "bao",
scale      = bd.MinScale,
rotationY  = rotationY,
position3D = params.effectPos,
eventListener = function(p)
if p.event.stringValue == "daji" and params.attackCallback then
    params.attackCallback()
end
end,
})
baoEfefct:setLocalZOrder(zorder)
end

end


local skill = {
res = {"effect_qinfang", },
audio = {"effect_s_qinfang.mp3"},
explode = explode_func,
}

return skill
