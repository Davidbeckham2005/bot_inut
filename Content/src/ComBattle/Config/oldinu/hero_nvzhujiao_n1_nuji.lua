-- 戈薇["hero_gewei"]
local skill = {
res = {"effcet_sanhu", },
audio = {"effect_s_sanhu"},
excute = function(params)
local node = BattleData:findNodeByPos(params.from)

local array = {}
for i , v in ipairs(params.to) do

    table.insert(array , cc.CallFunc:create(function()
    local pos = BattleData:getPosition(v.toPos)

    local effect1 = require("ComBattle.BattleEffect"):addEffect({
    effectName = "effcet_sanhu",
    animation = "di",
    position = pos, parent = node:getParent(),
    rotationY = (node.config.type == BattleObjectType.eEnemy),
    endRelease = true,
    scale = Adapter.MinScale,
    })
    effect1:setLocalZOrder(0)


    local effect = require("ComBattle.BattleEffect"):addEffect({
    effectName = "effcet_sanhu" ,
    animation = "zhuang",
    position = pos, parent = node:getParent(),
    rotationY = (node.config.type == BattleObjectType.eEnemy),
    endRelease = true,
    scale = Adapter.MinScale,
    completeListener = function(p)
    if params.animFinishCallback and i == #params.to then
        params.animFinishCallback()
    end
end,
eventListener = function(p)
if (p.event.stringValue == "daji1") then
    if params.attackCallback then
        params.attackCallback(v.toPos)
    end
end
end
})

playEffect("effect_s_sanhu.mp3")

effect:setLocalZOrder(BattleData:findNodeByPos(v.toPos):getLocalZOrder() + 1)

end))

table.insert(array , cc.DelayTime:create(0.04))
end

playEffect("effect_s_liangu.mp3")

BattleData:findNodeByPos(params.from):getParent():runAction(cc.Sequence:create(array))
end,
}

return skill
