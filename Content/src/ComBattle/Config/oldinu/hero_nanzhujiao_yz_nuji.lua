-- 戈薇["hero_gewei"]
local skill = {
res = {"effect_nanzhuyongzhuang_nuji", },
audio = {"effect_nanzhujiao_yz"},
excute = function(params)
local node = BattleData:findNodeByPos(params.from)

local array = {}
for i , v in ipairs(params.to) do
    local pos = clone(BattleData:getPosition(v.toPos))
    pos.y = pos.y + 30 * Adapter.MinScale

    table.insert(array , cc.CallFunc:create(function()

    local effect = require("ComBattle.BattleEffect"):addEffect({
    effectName = "effect_nanzhuyongzhuang_nuji" ,
    position = pos , parent = node:getParent(),
    rotationY = (node.config.type == BattleObjectType.eEnemy),
    endRelease = true,
    scale = Adapter.MinScale,
    eventListener = function(p)
    if (p.event.stringValue == "daji") then
        if params.attackCallback then
            params.attackCallback(v.toPos)
        end

        if i == #params.to then
            params.animFinishCallback()
        end
    end
end
})

playEffect("effect_nanzhujiao_yz.mp3")

effect:setLocalZOrder(BattleData:findNodeByPos(v.toPos):getLocalZOrder() + 1)
end))

table.insert(array , cc.DelayTime:create(0.12))
end



BattleData:findNodeByPos(params.from):getParent():runAction(cc.Sequence:create(array))
end,
}
return skill
