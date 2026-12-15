-- 斗牙王["hero_quandajiang"]
local skill = {
res = {"effect_douyawang", },
audio = {"effect_s_quandajiang"},
excute = function(params)
--第一位id ， 第二位id ， 第三位id , 动画位置
local target1, target2, target3, pos, col1, col2, col3 = rowPosition(params.to)
local node = BattleData:findNodeByPos(params.from)

local targets = {col3, col2, col1}
local targets2 = {target3, target2, target1}

local pos = BattleData:getPosition(col2)
local index = 1

local effect = require("ComBattle.BattleEffect"):addEffect({effectName = "effect_douyawang",
animation = "a",
position = pos, parent = node:getParent(),
rotationY = (node.config.type == BattleObjectType.eEnemy),
endRelease = true,
scale = Adapter.MinScale,
eventListener = function(p)
if (p.event.stringValue == "effect") then
    playEffect("effect_s_quandajiang.mp3")
end

if (p.event.stringValue == "daji1") or (p.event.stringValue == "daji2") or (p.event.stringValue == "daji3") then
    -- 添加爆炸效果
    local pos2 = BattleData:getPosition(targets[index])

    local i = 1
    if (p.event.stringValue == "daji1") then
        i = 1
    elseif (p.event.stringValue == "daji2") then
    i = 2
elseif (p.event.stringValue == "daji3") then
i = 3
end

local effect2 = require("ComBattle.BattleEffect"):addEffect({
effectName = "effect_douyawang",
animation = "b",
position = cc.p(pos2.x, pos2.y + 40*Adapter.MinScale), parent = node:getParent(),
rotationY = (node.config.type == BattleObjectType.eEnemy),
endRelease = true,
scale = Adapter.MinScale,
eventListener = function(p)
if (p.event.stringValue == "daji") then
    if params.attackCallback and targets2[i] then
        params.attackCallback(targets2[i])
    end
end
end,
})

require("ComBattle.BattleTrack"):reorderList(effect2, pos2)
index = index + 1
end
end
})

effect:setLocalZOrder(MAX_NODE_ZORDER)
end,
}

return skill
