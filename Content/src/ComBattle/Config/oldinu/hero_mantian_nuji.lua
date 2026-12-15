-- 满天 直线攻击["hero_mantian"]
local skill = {
res = {"effect_mantian",},
audio = {"effect_s_mantian"},
excute = function(params)
--第一位id ， 第二位id ， 动画位置
local target1, target2, pos, row1, row2 = colPosition(params.to)

local node = BattleData:findNodeByPos(params.from)

local effect2 = require("ComBattle.BattleEffect"):addEffect({
effectName = "effect_mantian" ,
animation = "gaungjian",
position = cc.p(display.cx, pos.y + 50) , parent = node:getParent(),
rotationY = (node.config.type == BattleObjectType.eEnemy),
endRelease = true,
scale = Adapter.MinScale,
eventListener = function(p)
if (p.event.stringValue == "daji1") and params.attackCallback and target1 then
    local pos = BattleData:getPosition(target1)
    local effect = require("ComBattle.BattleEffect"):addEffect({effectName = "effect_mantian" ,
    scale = Adapter.MinScale,
    position = cc.p(pos.x, pos.y + 50), parent = node:getParent(),
    animation = "bao",
    rotationY = (node.config.type == BattleObjectType.eEnemy),
    endRelease = true,
    eventListener = function(p)
    if (p.event.stringValue == "daji") then
        params.attackCallback(target1)
    end
end
})

require("ComBattle.BattleTrack"):reorderList(effect , cc.p(pos.x, pos.y - 1))

elseif (p.event.stringValue == "daji2") and params.attackCallback and target2 then
local pos = BattleData:getPosition(target2)
local effect = require("ComBattle.BattleEffect"):addEffect({effectName = "effect_mantian" ,
position = cc.p(pos.x, pos.y + 50), parent = node:getParent(),
animation = "bao",
rotationY = (node.config.type == BattleObjectType.eEnemy),
endRelease = true,
eventListener = function(p)
if (p.event.stringValue == "daji") then
    params.attackCallback(target2)
end
end
})

require("ComBattle.BattleTrack"):reorderList(effect , cc.p(pos.x, pos.y - 1))
end
end,
completeListener = function(p)
if params.animFinishCallback then
    params.animFinishCallback()
end
end,
})

playEffect("effect_s_mantian.mp3")

require("ComBattle.BattleTrack"):reorderList(effect2 , cc.p(pos.x, pos.y - 1))
end,
}

return skill
