-- 男主角 高级["hero_nanzhujiao_3jie"]
local skill = {
res = {"effect_nanzhu_c", "effect_shanguang"},
audio = {"effect_snanzhujiao_a"},
excute = function(params)
local targetCount = #params.to

local nodeFrom = BattleData:findNodeByPos(params.from)

-- 显示闪屏
local tmpEffect = require("ComBattle.BattleEffect"):addEffect({
parent = nodeFrom:getParent(),
effectName = "effect_nanzhu_c",
animation = "shanguang",
position = cc.p(display.cx, display.cy) ,
rotationY = (nodeFrom.config.type == BattleObjectType.eEnemy),
endRelease = true,
scale = Adapter.MinScale,
eventListener = function(p)
if (p.event.stringValue == "bao") then

    local array = {}
    for i , v in pairs(params.to) do
        table.insert(array , cc.CallFunc:create(function()
        local node = BattleData:findNodeByPos(v.toPos)
        local posx, posy = BattleData:getPosition(v.toPos)
        local effect = require("ComBattle.BattleEffect"):addEffect({
        effectName = "effect_nanzhu_c",
        animation = "bao",
        position = cc.p(posx, posy) , parent = node:getParent(),
        rotationY = (node.config.type ~= BattleObjectType.eEnemy),
        endRelease = true,
        scale = Adapter.MinScale * 1.25,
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

    playEffect("effect_snanzhujiao_a.mp3")

end))
table.insert(array , cc.DelayTime:create(0.07))
end
BattleData:findNodeByPos(params.from):getParent():runAction(cc.Sequence:create(array))
end
end
})
tmpEffect:setLocalZOrder(MAX_NODE_ZORDER)
end,
}

return skill
