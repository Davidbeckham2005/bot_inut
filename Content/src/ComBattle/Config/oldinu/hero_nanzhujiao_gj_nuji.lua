-- 男主角 高级["hero_nanzhujiao_gj"]
local skill = {
res = {"effect_nanzhu_b", "effect_shanguang"},
audio = {"effect_snanzhujiao_b"},
excute = function(params)
local targetCount = #params.to

local array = {}
for i , v in pairs(params.to) do
    table.insert(array , cc.CallFunc:create(function()
    local node = BattleData:findNodeByPos(v.toPos)
    local posx, posy = BattleData:getPosition(v.toPos)
    local effect = require("ComBattle.BattleEffect"):addEffect({effectName = "effect_nanzhu_b",
    position = cc.p(posx, posy) , parent = node:getParent(),
    rotationY = (node.config.type ~= BattleObjectType.eEnemy),
    endRelease = true,
    scale = Adapter.MinScale,
    eventListener = function(p)
    if (p.event.stringValue == "daji") then
        if params.attackCallback then
            params.attackCallback(v.toPos)
        end
        targetCount = targetCount - 1
        if targetCount == 0 and params.animFinishCallback then
            params.animFinishCallback()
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
effect:setLocalZOrder(node:getLocalZOrder() + 1)

playEffect("effect_snanzhujiao_b.mp3")

end))
table.insert(array , cc.DelayTime:create(0.14))
end

BattleData:findNodeByPos(params.from):getParent():runAction(cc.Sequence:create(array))
end,
}

return skill
