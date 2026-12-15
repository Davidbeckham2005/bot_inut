-- 星黄泉 原地施法（单体攻击）["hero_xinghuangquan"]
local skill = {
res = {"effcet_xinghuangquan", },
audio = {"effect_s_xinghuangquan"},
excute = function(params)
local target1 = params.to[1].toPos
local pos = BattleData:getPosition(target1)

local node = BattleData:findNodeByPos(params.from)

local effect = require("ComBattle.BattleEffect"):addEffect({
effectName = "effcet_xinghuangquan",
position = cc.p(pos.x, pos.y + 50*Adapter.MinScale) , parent = node:getParent(),
rotationY = (node.config.type == BattleObjectType.eEnemy),
endRelease = true,
scale = Adapter.MinScale,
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
end
end
})

playEffect("effect_s_xinghuangquan.mp3")

if target1 then
    effect:setLocalZOrder(BattleData:findNodeByPos(target1):getLocalZOrder() + 1)
end
end,
}

return skill
