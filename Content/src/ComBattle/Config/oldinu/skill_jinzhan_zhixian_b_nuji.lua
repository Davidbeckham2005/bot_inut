-- 近战_直线攻击b
--skill_jinzhan_zhixian_b
local skill = {
res = {"effect_m_zsgj_b", "effect_shanguang"},
audio = {"effect_s_jinzhan_zhixian_b"},
excute = function(params)

--第一位id ， 第二位id ， 动画位置
local target1, target2, pos, row1, row2 = colPosition(params.to)

local pos1 = BattleData:getPosition(row1)
local pos2 = BattleData:getPosition(row2)

local node = BattleData:findNodeByPos(params.from)
local effect = require("ComBattle.BattleEffect"):addEffect({
effectName = "effect_m_zsgj_b" ,
position = cc.p((pos1.x + pos2.x)/2, pos.y + 50*Adapter.MinScale) , parent = node:getParent(),
rotationY = (node.config.type == BattleObjectType.eEnemy),
endRelease = true,
scale = Adapter.MinScale,
eventListener = function(p)
if (p.event.stringValue == "daji") then
    if target1 and params.attackCallback then
        params.attackCallback(target1)
    end

    if target2 and params.attackCallback then
        params.attackCallback(target2)
    end

    local flashEffect = require("ComBattle.BattleEffect"):addEffect({
    effectName = "effect_shanguang",
    animation = "heibai",
    position = cc.p(display.cx, display.cy) , parent = node:getParent(),
    rotationY = (node.config.type == BattleObjectType.eEnemy),
    endRelease = true,
    scale = Adapter.MinScale,
    })
    flashEffect:setLocalZOrder(MAX_NODE_ZORDER)
end
end
})

playEffect("effect_s_jinzhan_zhixian_b.mp3")

if target2 then
    effect:setLocalZOrder(BattleData:findNodeByPos(target2):getLocalZOrder() + 1)
elseif target1 then
effect:setLocalZOrder(BattleData:findNodeByPos(target1):getLocalZOrder() + 1)
end
end
}

return skill
