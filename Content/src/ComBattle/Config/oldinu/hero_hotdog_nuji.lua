-- 戈薇["hero_gewei"]
local skill = {
res = {"effect_hotdog_nuji", "effect_shanguang"},
audio = {"effect_s_zouji"},
excute = function(params)
local node = BattleData:findNodeByPos(params.from)

local randPos = randomBattlePos(6, 30)

local array = {}
for i , v in ipairs(params.to) do
    local pos = BattleData:getPosition(v.toPos)

    table.insert(array , cc.CallFunc:create(function()

    local pos1 = cc.p(pos.x + randPos[i].x, pos.y + randPos[i].y)
    local effect = require("ComBattle.BattleEffect"):addEffect({
    effectName = "effect_hotdog_nuji" ,
    position = pos1 , parent = node:getParent(),
    rotationY = (node.config.type == BattleObjectType.eEnemy),
    endRelease = true,
    scale = Adapter.MinScale,
    eventListener = function(p)
    if (p.event.stringValue == "flash") then
        -- if i == 1 or  i == 3 then
        local flashEffect = require("ComBattle.BattleEffect"):addEffect({
        effectName = "effect_shanguang",
        animation = "heibai",
        position = cc.p(display.cx, display.cy) , parent = node:getParent(),
        rotationY = (node.config.type == BattleObjectType.eEnemy),
        endRelease = true,
        scale = Adapter.MinScale,
        })
        flashEffect:setLocalZOrder(MAX_NODE_ZORDER)
        -- end
    elseif (p.event.stringValue == "daji") then
    if params.attackCallback then
        params.attackCallback(v.toPos)
    end

    if i == #params.to then
        params.animFinishCallback()
    end
end
end
})

require("ComBattle.BattleTrack"):reorderList(effect , cc.p(pos.x, pos.y - 1))
end))

table.insert(array , cc.DelayTime:create(0.1))
end

playEffect("effect_s_zouji.mp3")

BattleData:findNodeByPos(params.from):getParent():runAction(cc.Sequence:create(array))
end,
}
return skill
