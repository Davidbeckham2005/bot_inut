local BattleFigureEntry = {}


-- 跳入的实现方式
-- params.isOut                 出场(true) 或者 入场(false)
-- params.fromPos               出发位置
-- params.toPos                 目标位置
-- params.node                  参与入场的节点
-- params.callback              结束回调
-- params.time                  动画总时间
-- params.animation
local function jump_impl(params)
local yanchengScale = 1
local aniTime = math.max(0.05, tonumber(params.time) or 0.2)
local node = params.node

local jumpToPos = params.toPos

local cbFired = false
local function fireCb()
    if cbFired then return end
    cbFired = true
    if params.callback then
        params.callback()
    end
end

-- if node.config.isBoss then
--     yanchengScale = BattleData:getBossInfo(node.config.figurePic).shadowScale or 1
-- end

node:setNodeVisible(true)
node:setPosition3D(params.fromPos)


local actionArray = {}

table.insert(actionArray, cc.JumpTo:create(aniTime, jumpToPos, 220 * bd.MinScale, 1) )
if params.isOut == false then
    table.insert(actionArray, cc.CallFunc:create(function()
    local effPos = clone(jumpToPos)
    effPos.y = effPos.y - 20 * bd.MinScale

    local ok, effect = pcall(bd.addEffect, {
    parent = node:getParent(),
    effectName = params.animation or "effect_tongyi_qitiaoyanchen" ,
    rotationY = (node.config.type == bd.StandType.eEnemy),
    position3D = effPos,
    scale = yanchengScale,
    endRelease = true,
    completeListener = fireCb,
    endListener = fireCb,
})
    if ok and effect and not (tolua and tolua.isnull and tolua.isnull(effect)) then
        effect:setLocalZOrder(-effPos.y + 1)
        performWithDelay(node, fireCb, 0.7)
    else
        fireCb()
    end
end))
else
    table.insert(actionArray, cc.CallFunc:create(fireCb))
end

node:runAction(cc.Sequence:create(actionArray))
end


-- step_impl
local function step_impl(node, stepByPos, callback, stepTime)
local oldScale = node:getScale()
local scaleTo = 1.15 * oldScale

local actionArray = cc.Sequence:create({
cc.Spawn:create({
cc.MoveBy:create(stepTime, stepByPos),
cc.Sequence:create({
cc.ScaleTo:create(stepTime / 2, scaleTo),
cc.ScaleTo:create(stepTime / 2, oldScale),
})
}),
cc.CallFunc:create(function()
local effPos = node:getPosition3D()
effPos.y = effPos.y - 20 * bd.MinScale

local effect = bd.addEffect({
parent = node:getParent(),
effectName = "effect_tongyi_yanchen" ,
rotationY = (node.config.type == bd.StandType.eEnemy),
position3D = effPos,
endRelease = true,
})
effect:setLocalZOrder(-effPos.y + 1)
end),
cc.DelayTime:create(stepTime / 2),
cc.CallFunc:create(function()
if callback then
    callback()
end
end)
})

node:runAction(actionArray)
end

-- 跳入的实现方式
-- params.isOut                 出场(true) 或者 入场(false)
-- params.fromPos               出发位置
-- params.toPos                 目标位置
-- params.node                  参与入场的节点
-- params.callback              结束回调
-- params.time                  动画总时间
-- params.moveDistance          地图背景移动的距离
-- params.localMove             原地不动
local function jump_step_impl(params)
local stepLenth = 60 * bd.MinScale
local stepTime = params.time or 0.2
local node = params.node
local localMove = params.localMove or false

local jumpToPos = params.toPos

node:setNodeVisible(true)
node:setPosition3D(params.fromPos)

-- 计算跳入次数
local disty
if localMove then
    disty = params.moveDistance
else
disty = jumpToPos.y - params.fromPos.y
end

local tmpTime = math.abs(disty) / stepLenth
local mod = math.abs(disty) % stepLenth

if mod > stepLenth / 2 then
    tmpTime = math.ceil(tmpTime)
else
tmpTime = math.floor(tmpTime)
end

local moveBy
if localMove then
    moveBy = cc.p(0, 0)
else
moveBy = cc.p(0, disty / tmpTime)
end

local callback
callback = function()
tmpTime = tmpTime - 1

if tmpTime == 0 then
    params.callback()
else
step_impl(node, moveBy, callback, stepTime)
end
end
step_impl(node, moveBy, callback, stepTime)

return tmpTime * params.time * 1.5
end

-- 入场方式实现
-- params.isOut                 出场(true) 或者 入场(false)
-- params.node              	参与入场的节点
-- params.callback 				结束回调
-- params.time 					动画总时间
-- params.moveDistance          地图背景移动的距离
BattleFigureEntry.exec = {
[bd.EntryType.eJumpLeft] = function( params )
local toPos = bd.getBattlePos(params.node.config.idx)
local fromPos = bd.getBattlePos(params.node.config.idx)

if params.isOut then
    toPos = cc.vec3(-240 * bd.MinScale, toPos.y, toPos.z)
else
fromPos = cc.vec3(-240 * bd.MinScale, toPos.y, toPos.z)
end

params.fromPos = fromPos
params.toPos = toPos

jump_impl(params)
end,
[bd.EntryType.eJumpRight] = function( params )
local toPos = bd.getBattlePos(params.node.config.idx)
local fromPos = bd.getBattlePos(params.node.config.idx)

if params.isOut then
    toPos = cc.vec3(bd.width + 240 * bd.MinScale, toPos.y, toPos.z)
else
fromPos = cc.vec3(bd.width + 240 * bd.MinScale, toPos.y, toPos.z)
end

params.fromPos = fromPos
params.toPos = toPos

jump_impl(params)
end,
[bd.EntryType.eJumpTop] = function( params )
local toPos = bd.getBattlePos(params.node.config.idx)
local fromPos = bd.getBattlePos(params.node.config.idx)

if params.isOut then
    toPos = cc.vec3(toPos.x, bd.height + 400 * bd.MinScale, toPos.z)
else
fromPos = cc.vec3(toPos.x, bd.height + 400 * bd.MinScale, toPos.z)
end

params.fromPos = fromPos
params.toPos = toPos

jump_impl(params)
end,
[bd.EntryType.eJumpBottom] = function( params )
local toPos = bd.getBattlePos(params.node.config.idx)
local fromPos = bd.getBattlePos(params.node.config.idx)

if params.isOut then
    toPos = cc.vec3(toPos.x, - 400 * bd.MinScale, toPos.z)
else
fromPos = cc.vec3(toPos.x, - 400 * bd.MinScale, toPos.z)
end

params.fromPos = fromPos
params.toPos = toPos

jump_impl(params)
end,
[bd.EntryType.eFlash] = function( params )
local node = params.node

if params.isOut == false then
    node:setNodeVisible(false)
end

local function setNodeDisappear(node, pos)
-- 消失
if params.isOut == true then
    node:setPosition( pos )
    node:setNodeVisible(false)
    -- 出现
else
node:setPosition( pos )
node:setNodeVisible(true)
end
end

local pos = bd.getBattlePos(node.config.idx)
local displayed = false
local cbFired = false
local function ensureDisplay()
    if displayed then return end
    displayed = true
    setNodeDisappear(node, pos)
end
local function fireCb()
    ensureDisplay()
    if cbFired then return end
    cbFired = true
    if params.callback then
        params.callback()
    end
end
local ok, effect = pcall(bd.addEffect, {
parent = node:getParent(),
effectName = "effect_tongyi_zhandouchuxian",
position = pos,
scale = 1,
eventListener = function(p)
if p and p.event and p.event.stringValue == "display" then
    ensureDisplay()
end
end,
completeListener = fireCb,
endListener = fireCb,
endRelease = true
})
if ok and effect and not (tolua and tolua.isnull and tolua.isnull(effect)) then
    effect:setLocalZOrder(node:getLocalZOrder() + 1)
    performWithDelay(node, fireCb, 1.0)
else
    fireCb()
end
end,
[bd.EntryType.eJumpForward] = function( params )
local toPos = bd.getBattlePos(params.node.config.idx)
local fromPos = bd.getBattlePos(params.node.config.idx)

local offsety = (params.node.config.idx > 6) and 400 * bd.MinScale or -400 * bd.MinScale

if params.isOut then
    toPos = cc.vec3(toPos.x, toPos.y + offsety, toPos.z)
else
fromPos = cc.vec3(toPos.x, toPos.y + offsety, toPos.z)
end

params.fromPos = fromPos
params.toPos = toPos

jump_step_impl(params)
end,
[bd.EntryType.eJumpLocal] = function( params )
local toPos = bd.getBattlePos(params.node.config.idx)
local fromPos = bd.getBattlePos(params.node.config.idx)

local offsety = (params.node.config.idx > 6) and 400 * bd.MinScale or 0
if params.isOut then
    toPos = cc.vec3(toPos.x, toPos.y + offsety, toPos.z)
else
fromPos = cc.vec3(toPos.x, toPos.y + offsety, toPos.z)
end

params.fromPos = fromPos
params.toPos = toPos

params.localMove = true
return jump_step_impl(params)
end,
-- 从天上掉下来
[bd.EntryType.eBoss] = function(params)
local toPos = bd.getBattlePos(params.node.config.idx)
local fromPos = bd.getBattlePos(params.node.config.idx)

if params.isOut then
    toPos = cc.vec3(toPos.x, bd.height + 400 * bd.MinScale, toPos.z)
else
fromPos = cc.vec3(toPos.x, bd.height + 400 * bd.MinScale, toPos.z)
end

params.fromPos = fromPos
params.toPos = toPos
params.animation = "effect_ui_wanyaozhiwang"

jump_impl(params)
end,
}


return BattleFigureEntry
