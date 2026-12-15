-- 原地_直线攻击a
--skill_yuandi_zhixian_a
local skill = {
res = {"effect_yd_zxgj_a",},
audio = {"effect_s_yuandi_zhixian_a_2", "effect_s_yuandi_zhixian_a"},
excute = function(params)

--第一位id ， 第二位id ， 动画位置
local target1, target2, pos, row1, row2 = colPosition(params.to)

local node = BattleData:findNodeByPos(params.from)

local effect2 = require("ComBattle.BattleEffect"):addEffect({
effectName = "effect_yd_zxgj_a" ,
animation = "qiu",
position = pos , parent = node:getParent(),
rotationY = (node.config.type == BattleObjectType.eEnemy),
endRelease = true,
scale = Adapter.MinScale,
eventListener = function(p)
if (p.event.stringValue == "daji1") and params.attackCallback and target1 then
    local pos = BattleData:getPosition(target1)
    local effect = require("ComBattle.BattleEffect"):addEffect({effectName = "effect_yd_zxgj_a" ,
    scale = Adapter.MinScale,
    position = pos , parent = node:getParent(),
    animation = "bao",
    rotationY = (node.config.type == BattleObjectType.eEnemy),
    endRelease = true,
    eventListener = function(p)
    playEffect("effect_s_yuandi_zhixian_a_2.mp3")
    if (p.event.stringValue == "daji") then
        params.attackCallback(target1)
    end
end
})

require("ComBattle.BattleTrack"):reorderList(effect , cc.p(pos.x, pos.y - 1))

elseif (p.event.stringValue == "daji2") and params.attackCallback and target2 then
local pos = BattleData:getPosition(target2)
local effect = require("ComBattle.BattleEffect"):addEffect({effectName = "effect_yd_zxgj_a" ,
position = pos , parent = node:getParent(),
animation = "bao",
rotationY = (node.config.type == BattleObjectType.eEnemy),
endRelease = true,
eventListener = function(p)
playEffect("effect_s_yuandi_zhixian_a_2.mp3")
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

playEffect("effect_s_yuandi_zhixian_a.mp3")

require("ComBattle.BattleTrack"):reorderList(effect2 , cc.p(pos.x, pos.y - 1))
end
}

return skill
