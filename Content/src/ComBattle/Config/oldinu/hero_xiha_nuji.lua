-- 戈薇["hero_gewei"]
local skill = {
res = {"effect_xiha_nuji", },
audio = {"effect_s_cuizi"},
excute = function(params)
local node = BattleData:findNodeByPos(params.from)

local randPos = randomBattlePos(6, 30)

local array = {}
for i , v in ipairs(params.to) do
    local pos = BattleData:getPosition(v.toPos)

    table.insert(array , cc.CallFunc:create(function()

    local pos1 = cc.p(pos.x + randPos[i].x, pos.y)
    local effect = require("ComBattle.BattleEffect"):addEffect({
    effectName = "effect_xiha_nuji" ,
    position = pos1 , parent = node:getParent(),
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


playEffect("effect_s_cuizi.mp3")


require("ComBattle.BattleTrack"):reorderList(effect , cc.p(pos.x, pos.y - 1))
end))

table.insert(array , cc.DelayTime:create(0.1))
end

BattleData:findNodeByPos(params.from):getParent():runAction(cc.Sequence:create(array))
end,
}
return skill
