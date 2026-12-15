-- 女主角 原地施法（单体攻击）["hero_nvzhujue"]
local skill = {
res = {"effect_nvzhu_a", },
audio = {"effect_s_nvzhujue_a"},
excute = function(params)
local target1 = params.to[1].toPos
local pos = BattleData:getPosition(target1)

local node = BattleData:findNodeByPos(params.from)

local function step2()
local effect = require("ComBattle.BattleEffect"):addEffect({
effectName = "effect_nvzhu_a" ,
animation = "texiao_2",
position = cc.p(pos.x, pos.y) , parent = node:getParent(),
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

if target1 then
    effect:setLocalZOrder(BattleData:findNodeByPos(target1):getLocalZOrder() + 1)
end

end

local effect = require("ComBattle.BattleEffect"):addEffect({
effectName = "effect_nvzhu_a" ,
animation = "texiao_1",
position = cc.p(pos.x, pos.y) , parent = node:getParent(),
rotationY = (node.config.type == BattleObjectType.eEnemy),
endRelease = true,
scale = Adapter.MinScale * 0.7,
speed = 0.7,
completeListener = function(p)
performWithDelay(node, function()
step2()
end, 0.3)
end,
eventListener = function(p)
end
})

playEffect("effect_s_nvzhujue_a.mp3")

if target1 then
    effect:setLocalZOrder(BattleData:findNodeByPos(target1):getLocalZOrder() + 1)
end
end,
}

return skill
