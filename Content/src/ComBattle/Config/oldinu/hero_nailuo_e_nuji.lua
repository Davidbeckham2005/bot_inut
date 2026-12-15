-- 七宝["hero_qibao"]
local skill = {
res = {"effect_nailuo_nuji", },
audio = {"effect_s_nainuo_e"},
excute = function(params)
local targetCount = #params.to

local array = {}
for i , v in pairs(params.to) do
    table.insert(array , cc.CallFunc:create(function()
    local node = BattleData:findNodeByPos(v.toPos)
    local posx, posy = node:getPosition()
    local effect = require("ComBattle.BattleEffect"):addEffect({effectName = "effect_nailuo_nuji" ,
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
    end
end
})

playEffect("effect_s_nainuo_e.mp3")

effect:setLocalZOrder(node:getLocalZOrder() + 1)
end))
table.insert(array , cc.DelayTime:create(0.15))
end

BattleData:findNodeByPos(params.from):getParent():runAction(cc.Sequence:create(array))
end,
}


return skill
