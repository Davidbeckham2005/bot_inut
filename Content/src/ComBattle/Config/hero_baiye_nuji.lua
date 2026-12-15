--
--[[
params:
from 			人物节点
to 				攻击的对象
effectPos 		攻击目标位置
attackCallback  伤害结算函数
return:
NULL
]]
local function skill_func(params)
local nodeParent = BattleData.battle.layer.plant

local targetCount = #params.to

local actionArray = {}


for i, af in ipairs(params.to) do
    table.insert(actionArray, cc.CallFunc:create(function()

    local target1 = af.toPos
    local pos = bd.getBattlePos(target1)

    -- 鸽子
    local fromPosx = (params.from > 6) and (display.right + 200) or -200

    local moveTime = 0.3
    local gezi = bd.addEffect({
    parent = nodeParent,
    effectName = "effect_baiye" ,
    animation = "gezi",
    position = cc.p(fromPosx, display.top + pos.y) ,
    rotationY = (params.from > 6),
    loop = true,
    endRelease = true,
    scale = Adapter.MinScale,
    })

    local bezierConfig1 = {
    cc.p(fromPosx, display.top + pos.y),
    cc.p((fromPosx + pos.x) / 2, (display.top + pos.y + pos.y - 300 * Adapter.MinScale) / 2 ),
    pos
    }
    local bezier1 = cc.BezierTo:create(moveTime, bezierConfig1)


    gezi:runAction(bezier1)


    -- 影子
    local yingziNode = cc.Node:create()
    yingziNode:setPosition(cc.p(fromPosx, pos.y))
    nodeParent:addChild(yingziNode)

    local yingzi = bd.addEffect({
    effectName = "effect_baiye" ,
    animation = "yingzi",
    position = cc.p(0, 0) , parent = yingziNode,
    rotationY = (params.from > 6),
    loop = true,
    endRelease = true,
    scale = Adapter.MinScale,
    })


    local function playBaozhaEffect()
    local effect = bd.addEffect({
    effectName = "effect_baiye" ,
    animation = "texiao",
    position = cc.p(pos.x, pos.y + 50*Adapter.MinScale) , parent = nodeParent,
    rotationY = (params.from > 6),
    endRelease = true,
    scale = Adapter.MinScale,
    completeListener = function(p)
    if params.animFinishCallback and i == targetCount then
        params.animFinishCallback()
    end
end,
startListener = function()
gezi:removeFromParent(true)
yingziNode:removeFromParent(true)
end,
eventListener = function(p)
if (p.event.stringValue == "daji") then
    if target1 and params.attackCallback then
        params.attackCallback(1, af)
    end

    local flashEffect = bd.addEffect({
    parent = nodeParent,
    effectName = "effect_shanguang",
    animation = "heibai",
    position = cc.p(display.cx, display.cy) ,
    rotationY = (params.from > 6),
    endRelease = true,
    scale = Adapter.MinScale,
    })
    flashEffect:setLocalZOrder(bd.BattleLayerZorder.eForeGround - 1)
end
end
})

if target1 then
    effect:setLocalZOrder(BattleData:findNodeByPos(target1):getLocalZOrder() + 1)
end
end

bd.projectTileAtk({
tileObj = yingziNode,
to = pos,
zorder = atkZorder,
callback = function()
playBaozhaEffect()
end
})



end))

if #params.to > 3 then
    table.insert(actionArray , cc.DelayTime:create(0.14 * math.floor(i / 3) ))
else
table.insert(actionArray , cc.DelayTime:create(0.11))
end
end

playEffect("effect_s_baiye.mp3")

nodeParent:runAction(cc.Sequence:create(actionArray))
bd.audio_playEffect("effect_s_daodaozhai.mp3")
end



local skill = {
res = {"effect_daodaozhai", },
audio = {"effect_s_daodaozhai.mp3"},
excute = function(params)
skill_func(params)
end,
}

return skill
