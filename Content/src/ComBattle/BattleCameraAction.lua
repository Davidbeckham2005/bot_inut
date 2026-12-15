--[[
文件名：BattleCameraAction
描述：镜头动画文件
创建人：luoyibo
创建时间：2016.09.23
-- ]]

local BattleCameraAction = {}

--[[
params:
deadList
parent
callback
return:
NULL
]]
function BattleCameraAction:deathAnimation(params)
    local speed_fix = 0.3

    local flashEffect = bd.addEffect({
    parent = params.parent ,
    effectName = "effect_flashCamera",
    position = cc.p(bd.cx,bd.cy),
    scale = bd.AutoScaleY,
    animation = "mian",
    --endRelease = true,
    loop = true,
    zorder = bd.BattleLayerZorder.eUI,
    --speed = 1/speed_fix,
    })

    --中点
    local nodePos = cc.p(0,0)
    local tmpCount = 0
    for i , v in pairs(params.deadList or {}) do
        local tmp = bd.getBattlePos(v.deadSlotID)
        nodePos.x = nodePos.x + tmp.x
        nodePos.y = nodePos.y + tmp.y + 50 * bd.MinScale
        tmpCount = tmpCount + 1
    end
    if tmpCount > 0 then
        nodePos.x = nodePos.x / tmpCount
        nodePos.y = nodePos.y / tmpCount
    else
        nodePos.x = bd.cx
        nodePos.y = bd.cy
    end

    --闪光特效
    local flashEffect1 = bd.addEffect({
    parent = params.parent ,
    effectName = "effect_flashCamera" ,
    animation = "xian",
    position = cc.p(nodePos.x, nodePos.y),
    scale = bd.MinScale * 1.23,
    loop = true,
    zorder = bd.BattleLayerZorder.eUI,
    --speed = 1/speed_fix,
    })

    --屏幕缩放比例
    local scale = 1.5
    --根据屏幕缩放比例决定的最大移动范围
    local rectView = {x = 0 , y = 0 ,
    width = math.abs((bd.width - bd.width*scale)/2),
    height = math.abs((bd.height - bd.height*scale)/2)
    }

    --计算释放在范围内
    local function convertToWorld(pos)
    local offset = cc.p(display.cx , display.cy)
    return cc.p( (offset.x - pos.x)*scale , (offset.y - pos.y)*scale)
end

local containsPoint = function(target , point)
if (point.x >= (target.x - target.width) and point.x <= (target.x + target.width)
    and point.y >= (target.y - target.height) and point.y <= (target.y + target.height)) then
    return true
end
return false
end

local pos = convertToWorld(nodePos)
if not containsPoint(rectView , pos) then
    if pos.x > rectView.x + rectView.width then
        pos.x = rectView.x + rectView.width
    elseif pos.x < rectView.x - rectView.width then
    pos.x = rectView.x - rectView.width
end
if pos.y > rectView.y + rectView.height then
    pos.y = rectView.y + rectView.height
elseif pos.y < rectView.y - rectView.height then
pos.y = rectView.y - rectView.height
end
end

local randAction = nil
local origSpeed = BattleData.game.speed
local speedSlowed = false
local cleanedUp = false

local function restoreCamera(immediate)
    if cleanedUp then return end
    cleanedUp = true
    if BattleData.battle then
        BattleData.battle.cameraCleanup = nil
    end
    if flashEffect and not tolua.isnull(flashEffect) then
        flashEffect:removeFromParent()
        flashEffect = nil
    end
    if flashEffect1 and not tolua.isnull(flashEffect1) then
        flashEffect1:removeFromParent()
        flashEffect1 = nil
    end
    if speedSlowed then
        speedSlowed = false
        BattleData.game.speed = origSpeed
        if BattleData.battle and BattleData.battle.layer and BattleData.battle.layer.plant and not tolua.isnull(BattleData.battle.layer.plant) then
            self:updateCameraSpeed(1 / speed_fix)
        end
    end
    if params.parent and not tolua.isnull(params.parent) then
        if randAction then
            params.parent:stopAction(randAction)
            randAction = nil
        end
        if immediate then
            params.parent:stopAllActions()
            params.parent:setScale(1)
            params.parent:setPosition(cc.p(0, 0))
        end
    end
end

if BattleData.battle then
    BattleData.battle.cameraCleanup = function()
        restoreCamera(true)
    end
end

params.parent:runAction(cc.Sequence:create({
cc.CallFunc:create(function( ... )
if cleanedUp then return end
origSpeed = BattleData.game.speed
speedSlowed = true
BattleData.game.speed = BattleData.game.speed * speed_fix
self:updateCameraSpeed(speed_fix)
params.parent:runAction(cc.EaseSineOut:create(cc.ScaleTo:create(0.5 , scale)))
end),
cc.EaseSineOut:create(cc.MoveTo:create(0.5 , pos)),
cc.CallFunc:create(function( ... )
if cleanedUp then return end
--随机移动
local tmpRandAcion = {}
for i = 1 , 10 do
    table.insert(tmpRandAcion , cc.EaseSineInOut:create(cc.MoveTo:create(1 ,
    cc.p(pos.x + math.random(-20,20) , pos.y + math.random(-20,20)))))
end
randAction = cc.RepeatForever:create(cc.Sequence:create(tmpRandAcion))
params.parent:runAction(randAction)
end),
cc.DelayTime:create(1),
cc.CallFunc:create(function( ... )
restoreCamera(false)
if params.parent and not tolua.isnull(params.parent) then
    params.parent:runAction(cc.EaseSineOut:create(cc.ScaleTo:create(0.8 , 1)))
end
end),
cc.EaseSineOut:create(cc.MoveTo:create(0.8 , cc.p(0 , 0))),
cc.CallFunc:create(function( ... )
if params.callback then
    params.callback()
end
end),
}))
end

function BattleCameraAction:updateCameraSpeed(speed)
    local function walkChild(node)
    for i , v in pairs(node:getChildren()) do
        if v.typeSpecialId == "skeleton" then
            local oSpeed = v:getTimeScale()
            SkeletonAnimation.update({skeleton = v , speed = oSpeed * speed})
        else
        walkChild(v)
    end
end
end
walkChild(BattleData.battle.layer.plant)
end

return BattleCameraAction
