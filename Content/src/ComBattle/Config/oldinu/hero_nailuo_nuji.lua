-- 奈落  闪屏效果未添加["hero_nailuo"]
local skill = {
res = {"effect_nailuo", "effect_shanguang"},
audio = {"effect_s_nailuo"},
excute = function(params)
--第一位id ， 第二位id ， 第三位id , 动画位置
local target1, target2, target3, pos, col1, col2, col3 = rowPosition(params.to)
local node = BattleData:findNodeByPos(params.from)

local targets = {col3, col2, col1}
local targets2 = {target3, target2, target1}

reorderByAttacker(params.atkPos, targets)
reorderByAttacker(params.atkPos, targets2)

local targetCount = #targets

local array = {}
for i , v in pairs(targets) do
    local pos = BattleData:getPosition(v)

    local effectZorder = 0
    table.insert(array , cc.CallFunc:create(function()
    local effect = require("ComBattle.BattleEffect"):addEffect({effectName = "effect_nailuo",
    animation = "a",
    position = pos, parent = node:getParent(),
    rotationY = (node.config.type == BattleObjectType.eEnemy),
    endRelease = true,
    scale = Adapter.MinScale,
    eventListener = function(p)
    if (p.event.stringValue == "end") then
    elseif (p.event.stringValue == "flash") then
    if i == 1 then
        local flashEffect = require("ComBattle.BattleEffect"):addEffect({
        effectName = "effect_shanguang",
        animation = "heibai",
        position = cc.p(display.cx, display.cy) , parent = node:getParent(),
        rotationY = (node.config.type == BattleObjectType.eEnemy),
        endRelease = true,
        scale = Adapter.MinScale,
        })
        flashEffect:setLocalZOrder(MAX_NODE_ZORDER)
    end
elseif (p.event.stringValue == "daji") then
if params.attackCallback and targets2[i] then
    params.attackCallback(targets2[i])
end

-- 添加爆炸效果
local randPos = randomBattlePos(3)
for i, rPos in ipairs(randPos) do
    node:runAction(cc.Sequence:create({
    cc.DelayTime:create(0.05 * (i - 1)),
    cc.CallFunc:create(function()
    local effect2 = require("ComBattle.BattleEffect"):addEffect({
    effectName = "effect_nailuo",
    animation = "b",
    position = cc.p(pos.x + rPos.x, pos.y + rPos.y + 70*Adapter.MinScale) , parent = node:getParent(),
    rotationY = (node.config.type == BattleObjectType.eEnemy),
    endRelease = true,
    scale = Adapter.MinScale,
    completeListener = function(p)
end,
eventListener = function(p)
end
})

effect2:setLocalZOrder(effectZorder)
end),
}))
end
end
end
})

require("ComBattle.BattleTrack"):reorderList(effect, pos)
effectZorder = effect:getLocalZOrder()
end))

table.insert(array , cc.DelayTime:create(0.2))
end

playEffect("effect_s_nailuo.mp3")

BattleData:findNodeByPos(params.from):getParent():runAction(cc.Sequence:create(array))
end,
}

return skill
