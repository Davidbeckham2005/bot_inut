-- 药老毒仙 原地施法（单体攻击）["hero_yaolaoduxian"]
local skill = {
res = {"effect_yaolaoduxian", "effect_shanguang"},
audio = {"effect_s_yaolaoduxian"},
excute = function(params)
local node = BattleData:findNodeByPos(params.from)

local array = {}
for i, v in ipairs(params.to) do
    table.insert(array , cc.CallFunc:create(function()
    local pos = BattleData:getPosition(v.toPos)

    local effect = require("ComBattle.BattleEffect"):addEffect({
    effectName = "effect_yaolaoduxian",
    position = pos, parent = node:getParent(),
    rotationY = (node.config.type == BattleObjectType.eEnemy),
    endRelease = true,
    scale = Adapter.MinScale,
    eventListener = function(p)
    if (p.event.stringValue == "daji") then

        if i == #params.to and params.animFinishCallback then
            if params.attackCallback then
                params.attackCallback()
            end

            params.animFinishCallback()
        end

        if i % 3 == 1 then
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
end
})
require("ComBattle.BattleTrack"):reorderList(effect , cc.p(pos.x, pos.y - 1))

if i % 2 == 1 then
    playEffect("effect_s_yaolaoduxian.mp3")
end

end))
table.insert(array , cc.DelayTime:create(0.14))
end

BattleData:findNodeByPos(params.from):getParent():runAction(cc.Sequence:create(array))
end,
}
return skill
