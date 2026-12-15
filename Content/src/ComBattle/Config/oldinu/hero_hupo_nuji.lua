-- 琥珀["hero_hupo"]
local skill = {
res = {"effect_hupo", },
audio = {"effect_s_hupo"},
excute = function(params)
--第一位id ， 第二位id ， 动画位置
local target1, target2, pos, row1, row2 = colPosition(params.to)

local targets = {row1, row2}
local targets2 = {target1, target2}

local targetCount = #targets

local node = BattleData:findNodeByPos(params.from)

local array = {}
for i , v in pairs(targets) do
    local pos = BattleData:getPosition(v)

    table.insert(array , cc.CallFunc:create(function()
    local effect = require("ComBattle.BattleEffect"):addEffect({effectName = "effect_hupo" ,
    position = pos , parent = node:getParent(),
    rotationY = (node.config.type == BattleObjectType.eEnemy),
    endRelease = true,
    scale = Adapter.MinScale,
    eventListener = function(p)
    if (p.event.stringValue == "daji") then
        if params.attackCallback and targets2[i] then
            playEffect("effect_s_hupo.mp3")

            params.attackCallback(targets2[i])
        end

        targetCount = targetCount - 1
        if targetCount == 0 and params.animFinishCallback then
            params.animFinishCallback()
        end
    end
end
})

require("ComBattle.BattleTrack"):reorderList(effect , cc.p(pos.x, pos.y - 1))
end))

table.insert(array , cc.DelayTime:create(0.1))
end

BattleData:findNodeByPos(params.from):getParent():runAction(cc.Sequence:create(array))
end,
}

return skill
