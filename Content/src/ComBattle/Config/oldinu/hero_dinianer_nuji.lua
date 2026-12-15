-- 地念儿 近战单体["hero_dinianer"]
local skill = {
res = {"effect_dinianer", },
audio = {"effect_s_dinianer1", "effect_s_dinianer2"},
excute = function(params)
local target1 = params.to[1].toPos
local pos = BattleData:getPosition(target1)

local node = BattleData:findNodeByPos(params.from)

local effect = require("ComBattle.BattleEffect"):addEffect({
effectName = "effect_dinianer",
animation = "bao",
position = cc.p(pos.x, pos.y+60) , parent = node:getParent(),
rotationY = (node.config.type == BattleObjectType.eEnemy),
endRelease = true,
scale = Adapter.MinScale,
eventListener = function(p)
if (p.event.stringValue == "daoguang") then
    local effect = require("ComBattle.BattleEffect"):addEffect({
    effectName = "effect_dinianer",
    animation = "bao2",
    position = cc.p(pos.x, pos.y - 40) , parent = node:getParent(),
    rotationY = (node.config.type == BattleObjectType.eEnemy),
    endRelease = true,
    scale = Adapter.MinScale * 1.2,
    eventListener = function(p)
    if (p.event.stringValue == "daji") then
        playEffect("effect_s_dinianer1.mp3")

        if target1 and params.attackCallback then
            params.attackCallback(target1)
        end
    end
end
})

effect:setLocalZOrder(BattleData:findNodeByPos(target1):getLocalZOrder() + 1)
end
end
})

playEffect("effect_s_dinianer2.mp3")

if target1 then
    effect:setLocalZOrder(BattleData:findNodeByPos(target1):getLocalZOrder() + 1)
end
end,
}

return skill
