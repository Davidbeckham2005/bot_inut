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

local actionArray = {}

local target1, target2, row1, row2 = bd.colPosition(params.to)
local rotationY = ((params.from > 6) and 180 or nil)

local function bao(target)
local explodePos = bd.getBattlePos(target.toPos)
local zorder = -explodePos.y + 1
explodePos.y = explodePos.y + 25 * bd.MinScale
local baoEffect = bd.addEffect({
parent        = nodeParent,
effectName    = "effect_m_zsgj_a",
animation     = "bao",
scale         = bd.MinScale,
position3D    = explodePos,
rotationY     = rotationY,
eventListener = function(p)
local value = bd.checkActionType_daji(p.event.stringValue)
if value and params.attackCallback then
    params.attackCallback(value, target)
end
end,
})
baoEffect:setLocalZOrder(zorder)
end

local posToData = {}
for _, v in pairs(params.to) do
    posToData[v.toPos] = v
end
local atkPos = bd.getBattlePos(row1)

local zorder = -atkPos.y + 1
atkPos.y = atkPos.y + 38 * bd.MinScale
local atkEffect = bd.addEffect({
parent        = nodeParent,
effectName    = "effect_m_zsgj_a",
animation     = "fei",
scale         = bd.MinScale,
position3D    = atkPos,
rotationY     = rotationY,
eventListener = function(p)
if p.event.stringValue == "bao1" and target1 then
    bao(posToData[target1])
elseif p.event.stringValue == "bao2" and target2 then
bao(posToData[target2])
end
end,
})
atkEffect:setLocalZOrder(zorder)
bd.audio_playEffect("effect_s_jinzhan_zhixian.mp3")
end



local skill = {
res = {"effect_m_zsgj_a", },
audio = {"effect_s_jinzhan_zhixian.mp3"},
excute = function(params)
skill_func(params)
end,
}

return skill
