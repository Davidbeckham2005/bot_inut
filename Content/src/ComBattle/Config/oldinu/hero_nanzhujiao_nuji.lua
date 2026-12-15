-- 男主角 原地施法（单体攻击）["hero_nanzhujiao"]
local skill = {
res = {"effect_nanzhu_a", "effect_shanguang"},
audio = {"effect_snanzhujiao_a"},
excute = function(params)
local target1 = params.to[1].toPos
local pos = BattleData:getPosition(target1)

local node = BattleData:findNodeByPos(params.from)

local effect = require("ComBattle.BattleEffect"):addEffect({
effectName = "effect_nanzhu_a" ,
position = pos, parent = node:getParent(),
rotationY = (node.config.type == BattleObjectType.eEnemy),
endRelease = true,
scale = Adapter.MinScale * 0.6,
completeListener = function(p)
if params.animFinishCallback then
    params.animFinishCallback()
end
end,
eventListener = function(p)
if (p.event.stringValue == "daji") then
    if target1 and params.attackCallback then
        params.attackCallback(target1)
    end

    local flashEffect = require("ComBattle.BattleEffect"):addEffect({
    parent = node:getParent(),
    effectName = "effect_shanguang",
    animation = "heibai",
    position = cc.p(display.cx, display.cy) ,
    rotationY = (node.config.type == BattleObjectType.eEnemy),
    endRelease = true,
    scale = Adapter.MinScale,
    })
    flashEffect:setLocalZOrder(MAX_NODE_ZORDER)
end
end
})

playEffect("effect_snanzhujiao_a.mp3")

if target1 then
    effect:setLocalZOrder(BattleData:findNodeByPos(target1):getLocalZOrder() + 1)
end
end,
}

return skill
