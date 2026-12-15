-- 近战单体攻击实现
--[[
params:
from 			人物节点
to 				攻击的对象
dmgTimes        表示第几次打击点
effectPos 		攻击目标位置
attackCallback  伤害结算函数
return:
NULL
]]
local function skill_func(params)
local nodeParent = BattleData.battle.layer.plant


local row1
if params.from < 7 then
    row1 = 8
else
row1 = 2
end

local atkPos = bd.getBattlePos(row1)

--
local yunEffect = bd.addEffect({
parent = nodeParent,
effectName = "effect_luotian_nuji",
animation = "yun",
scale = bd.MinScale,
position = atkPos,
})

yunEffect:setLocalZOrder(bd.BattleLayerZorder.eLoading)



local actionArray = {}

for i, af in ipairs(params.to) do
    table.insert(actionArray, cc.CallFunc:create(function()
    local atkPos = bd.getBattlePos(af.toPos)
    local zorder = -atkPos.y + 1

    local atkEffect = bd.addEffect({
    parent = nodeParent,
    effectName = "effect_luotian_nuji",
    animation = "shou",
    scale = bd.MinScale,
    position3D = atkPos,
    eventListener = function(p)
    local value = bd.checkActionType_daji(p.event.stringValue)
    if value and params.attackCallback then
        params.attackCallback(value, af)


        bd.audio_playEffect("common_daji2.mp3")

        if i == 1 then
            bd.flashScreen("zi_kong")
        end
    end
end,
})


atkEffect:setLocalZOrder(zorder)

bd.audio_playEffect("common_yuandisuiji_b.mp3")
end))

if #params.to > 3 then
    table.insert(actionArray , cc.DelayTime:create(0.14 * math.floor(i / 3) ))
else
table.insert(actionArray , cc.DelayTime:create(0.11))
end
end


nodeParent:runAction(cc.Sequence:create(actionArray))



end



local chengchangsheng_pugong = {
res = {"effect_luotian_nuji", },
audio = {"common_daji2.mp3"},
excute = function(params)
skill_func(params)
end,
}

return chengchangsheng_pugong
