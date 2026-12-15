
-- 近战_直线攻击a
--skill_jinzhan_zhixian_a
local skill = {
res = {"effect_m_zsgj_a", },
audio = {"effect_s_jinzhan_zhixian"},
excute = function(params)

--第一位id ， 第二位id ， 动画位置
local target1, target2, pos, row1, row2 = colPosition(params.to)

local targets = {row1, row2}
local targets2 = {target1, target2}

local node = BattleData:findNodeByPos(params.from)

local array = {}
for i , v in pairs(targets) do
    local pos = BattleData:getPosition(v)

    table.insert(array , cc.CallFunc:create(function()
    local effect = require("ComBattle.BattleEffect"):addEffect({effectName = "effect_m_zsgj_a" ,
    position = cc.p(pos.x, pos.y + 30*Adapter.MinScale) , parent = node:getParent(),
    animation = "bao",
    rotationY = (node.config.type == BattleObjectType.eEnemy),
    endRelease = true,
    scale = Adapter.MinScale,
    startListener = function()

end,
eventListener = function(p)
if (p.event.stringValue == "daji") then
    if params.attackCallback and targets2[i] then
        params.attackCallback(targets2[i])
    end
elseif (p.event.stringValue == "sound") then
playEffect("effect_s_jinzhan_zhixian.mp3")
end
end
})

require("ComBattle.BattleTrack"):reorderList(effect , cc.p(pos.x, pos.y - 1))

end))

table.insert(array, cc.DelayTime:create(0.05))
if i == 2 then
    table.insert(array, cc.DelayTime:create(0.1))
    table.insert(array, cc.CallFunc:create(function()
    local effect2 = require("ComBattle.BattleEffect"):addEffect({
    effectName = "effect_m_zsgj_a" ,
    animation = "fei",
    position = cc.p(pos.x, pos.y + 40*Adapter.MinScale) ,
    parent = node:getParent(),
    rotationY = (node.config.type == BattleObjectType.eEnemy),
    endRelease = true,
    scale = Adapter.MinScale,
    })
    effect2:setLocalZOrder(node:getLocalZOrder() + 1)
end))
end

end


BattleData:findNodeByPos(params.from):getParent():runAction(cc.Sequence:create(array))
end
}

return skill
