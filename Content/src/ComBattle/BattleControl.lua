--[[
    文件名：BattleData
	描述：新的操作模式与显示
	创建人：luoyibo
	创建时间：2016.03.10
-- ]]

local BattleControl = {}

--初始化触摸层
function BattleControl:init( ... )
	local parentLayer = BattleData.battle.layer
	--如果触摸层存在，则释放
    if parentLayer.touchLayer then
        parentLayer.touchLayer:removeFromParent()
    end

    -- 创建新的触摸层
    local touchLayer = cc.Layer:create()
    touchLayer:setTouchEnabled(true)
    parentLayer:addChild(touchLayer)
    parentLayer.touchLayer = touchLayer

    local touchList = {}
    local function addTouchList(id)
        if not touchList[id] then
            local parentLayer = BattleData.battle.layer
            local tmp = parentLayer.viewHeaderList[id]
            if tmp then
                -- SkeletonAnimation.action({skeleton = tmp.anim , action = "chufa" , loop = false})
            end
        end
        touchList[id] = true
    end

    local function testTouchNode(pos)
        local parentLayer = BattleData.battle.layer
        if parentLayer.viewHeaderList then
            for i , v in pairs(parentLayer.viewHeaderList) do
                if v.header then
                    local rect = v.header:getBoundingBox()
                    if cc.rectContainsPoint(rect , v:convertToNodeSpace(pos)) then
                        local find = false
                        if BattleData.stage.skillIndex then
                            for p , q in pairs(BattleData.stage.skillIndex) do
                                if q.posId == i then
                                    find = true
                                    break
                                end
                            end
                        end
                        if not find then
                            addTouchList(i)
                            v.header:setColor(cc.c3b(255,0,0))
                        end
                    end
                end
            end
        end
    end

    --注册触摸事件
    ui.registerSwallowTouch({
        node = touchLayer ,
        allowTouch = true,
        beganEvent = function(touch, event)
            local pos = touch:getLocation()
            testTouchNode(pos)

            if BattleData.battle.layer.uiLayer then
                BattleData.battle.layer.uiLayer.streak:reset()
                BattleData.battle.layer.uiLayer.streak:setVisible(true)
            end

            pos = touchLayer:convertToNodeSpace(pos)
            local rect = cc.rect(0 , 0 + 200*bd.MinScale , bd.width , bd.height-200*bd.MinScale)
            if cc.rectContainsPoint(rect , pos) then
                --显示人物名称
                if BattleData.stage.nodeList then
                    BattleData.game.viewName = not BattleData.game.viewName
                    for i ,v in pairs(BattleData.stage.nodeList) do
                        v:setViewName(BattleData.game.viewName)
                    end
                end
            end
            return true
        end,
        movedEvent = function(touch, event)
            local pos = touch:getLocation()
            testTouchNode(pos)

            if pos.y < 140 * bd.MinScale and BattleData.battle.layer.uiLayer then
                BattleData.battle.layer.uiLayer.streak:setPosition(pos)
            end
        end,
        endedEvent = function(touch, event)
            if BattleData.battle.layer.uiLayer then
                BattleData.battle.layer.uiLayer.streak:setVisible(false)
            end

            for i , v in pairs(touchList) do
                if v and parentLayer.viewHeaderList[i] and parentLayer.viewHeaderList[i].header then
                    require("ComBattle.BattleProcess"):onSkillInput(i)
                end
            end
            touchList = {}
        end,
    })
end

--怒气满
function BattleControl:fullRage(posId , callback)
	local parentLayer = BattleData.battle.layer
    if not parentLayer.viewHeaderList then
        parentLayer.viewHeaderList = {}
    end
    if not parentLayer.viewHeaderList[posId] then
        parentLayer.viewHeaderList[posId] = self:createHeader(posId)
        --飞行动画
        self:addSeqAnimation(posId , callback)
    end
end

--创建人物头像
function BattleControl:createHeader(posId)
	local uiLayer = BattleData.battle.layer.uiLayer
	local node = BattleData:findNodeByPos(posId)
	local headPic = bd.getSmallByHeroId(node)

    --按钮根节点
    local touchNode = cc.Node:create()
    uiLayer:addChild(touchNode)
    local pos = node:getPosition3D()
    touchNode:setPosition(pos.x, pos.y + 70 * bd.MinScale)

    --头像
    local clipNode = nil
    if _G.__INU_NATIVE_CPP__ and cc.DrawNode and type(cc.DrawNode.create) == "function" then
        -- On Axmol 2.x Native, Sprite stencil with setAlphaThreshold(0.1) (zd_32.png has only 51/255 alpha)
        -- can fail to write stencil bits and hide all 5 battle portrait icons. Use a geometric 32-gon DrawNode
        -- circle (radius 37 = half of zd_32.png 74x74) with alphaThreshold=1.0 for 100% reliable hardware clipping.
        local circleMask = cc.DrawNode:create()
        local radius = 37
        local segs = 32
        local center = cc.p(0, 0)
        local white = cc.c4f(1, 1, 1, 1)
        local twoPi = math.pi * 2
        for i = 0, segs - 1 do
            local a1 = (i / segs) * twoPi
            local a2 = ((i + 1) / segs) * twoPi
            local p1 = cc.p(math.cos(a1) * radius, math.sin(a1) * radius)
            local p2 = cc.p(math.cos(a2) * radius, math.sin(a2) * radius)
            if type(circleMask.drawTriangle) == "function" then
                pcall(circleMask.drawTriangle, circleMask, center, p1, p2, white)
            elseif type(circleMask.drawSolidPoly) == "function" then
                pcall(circleMask.drawSolidPoly, circleMask, { center, p1, p2 }, 3, white)
            end
        end
        clipNode = cc.ClippingNode:create(circleMask)
        clipNode:setAlphaThreshold(1.0)
    else
        -- mask sprite
        local maskSprite = cc.Sprite:create("zd_32.png")
        clipNode = cc.ClippingNode:create(maskSprite)
        clipNode:setAlphaThreshold(0.1)
    end
    touchNode:addChild(clipNode)
    clipNode:setScale(bd.MinScale * 1.2)

    local headerFile = (type(headPic) == "string" and headPic ~= "") and (headPic .. ".png") or "xy_s_1043.png"
    touchNode.header = cc.Sprite:create(headerFile) or cc.Sprite:create("xy_s_1043.png")
    if touchNode.header then
        touchNode.header:setScale(1.2)
        clipNode:addChild(touchNode.header)
    end

    --特效
    touchNode.anim = bd.addEffect({
        effectName = "effect_ui_shifang" ,
        animation = "zhanshi",
        --position = cc.p(0, 50) ,
        parent = touchNode,
        loop = true,
        scale = 0.7 * bd.MinScale,
        endRelease = false
    })

    return touchNode
end

function BattleControl:getPositionByList(posId)
    local parentLayer = BattleData.battle.layer
    local tmpList = {}
    if parentLayer.viewHeaderList then
        for i ,v in pairs(parentLayer.viewHeaderList) do
            if (not v.fly) or (i == posId) then
                table.insert(tmpList , i)
            end
        end
    end
    for i , v in pairs(tmpList) do
        if v == posId then
            return cc.p(bd.cx - (#tmpList / 2 - i + 0.5) * 130 * bd.MinScale , 70 * bd.MinScale)
        end
    end
    return cc.p(bd.cx,100 * bd.MinScale)
end

--头像飞入队列动画
function BattleControl:addSeqAnimation(posId , callback)
    local parentLayer = BattleData.battle.layer
    if parentLayer.viewHeaderList and parentLayer.viewHeaderList[posId] then
        local node = parentLayer.viewHeaderList[posId]
        local actionTime = 0.6
        node:setScale(0.1)
        node.fly = true
        node:runAction(cc.Sequence:create({
            cc.DelayTime:create(0.5),
            cc.ScaleTo:create(actionTime , 1)
        }))
        node:runAction(cc.Sequence:create({
            cc.DelayTime:create(0.5),
            cc.EaseBackIn:create(cc.MoveTo:create(actionTime , self:getPositionByList(posId))),
            cc.CallFunc:create(function()
                node.fly = false
                node:setPosition(self:getPositionByList(posId))
                self:reSortPosition()
                if callback then
                    callback()
                end
            end)
        }))
    end
end

function BattleControl:reSortPosition( ... )
    local parentLayer = BattleData.battle.layer
    for i ,v in pairs(parentLayer.viewHeaderList) do
        if not v.fly then
            if v.action then
                v:stopAction(v.action)
                v.action = nil
            end
            v.action = cc.Sequence:create({
                cc.MoveTo:create(0.2 , self:getPositionByList(i)),
                cc.CallFunc:create(function( ... )
                    v:setPosition(self:getPositionByList(i))
                end)
            })
            v:runAction(v.action)
        end
    end
end

function BattleControl:normalRage(posId)
    local parentLayer = BattleData.battle.layer
    if not parentLayer.viewHeaderList then
        parentLayer.viewHeaderList = {}
    end
    local tmp = parentLayer.viewHeaderList[posId]
    if tmp then
        tmp.header:runAction(cc.Sequence:create({
            cc.FadeOut:create(0.3),
            cc.CallFunc:create(function( ... )
                tmp:removeFromParent()
            end)
        }))
        parentLayer.viewHeaderList[posId] = nil
        self:reSortPosition()
    end
end

return BattleControl