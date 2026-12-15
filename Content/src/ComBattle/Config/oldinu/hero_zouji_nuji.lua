-- 奏姬["hero_zouji"]
local skill = {
res = {"effect_zouji", "effect_shanguang"},
audio = {"effect_s_zouji"},
excute = function(params)
local targetCount = #params.to

local array = {}
for i , v in pairs(params.to) do
    table.insert(array , cc.CallFunc:create(function()
    local node = BattleData:findNodeByPos(v.toPos)
    local posx, posy = node:getPosition()
    local effect = require("ComBattle.BattleEffect"):addEffect({effectName = "effect_zouji" ,
    position = cc.p(posx, posy) , parent = node:getParent(),
    rotationY = (node.config.type ~= BattleObjectType.eEnemy),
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
    targetCount = targetCount - 1
    if targetCount == 0 and params.animFinishCallback then
        params.animFinishCallback()
    end
end
end
})
effect:setLocalZOrder(node:getLocalZOrder() + 1)
end))
table.insert(array , cc.DelayTime:create(0.14))
end

playEffect("effect_s_zouji.mp3")

BattleData:findNodeByPos(params.from):getParent():runAction(cc.Sequence:create(array))
end,
}

return skill
