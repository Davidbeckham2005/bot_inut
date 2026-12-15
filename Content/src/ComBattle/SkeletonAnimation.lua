--[[
文件名：SkeletonAnimation
描述：骨骼动画,封装了创建、执行、回调、速度等参数
创建人：luoyibo
创建时间：2015.04.23
-- ]]

--[[
spine标准接口：
sp.SkeletonAnimation:setMix(fromAnimation, toAnimation, duration)设置混合
sp.SkeletonAnimation:getBindingNode(name , zorder)对应骨骼名称，z坐标
sp.SkeletonAnimation:getEventString(animationName , eventName)
sp.SkeletonAnimation:releaseBindingNode(idx)
sp.SkeletonAnimation:clearTrack(idx)
sp.SkeletonAnimation:clearTracks()
sp.SkeletonAnimation:findEventTime(animation , event , string)//获取事件的执行时间
sp.SkeletonAnimation:setPause(v)
sp.SkeletonAnimation:create(skeletonDataFile , atlasFile)
sp.SkeletonAnimation:create(skeletonDataFile , atlasFile , scale)
sp.SkeletonAnimation:addAnimation(trackIndex, name, loop, delay)
sp.SkeletonAnimation:addAnimation(trackIndex, name, loop)
sp.SkeletonAnimation:setAnimation(trackIndex, name, loop)
sp.SkeletonAnimation:setBlendFunc(src, dst)
sp.SkeletonAnimation:getCurrent(trackIndex)
sp.SkeletonAnimation:getBoundingBox()

sp.SkeletonAnimation:setStartListener(function) params(trackIndex)
sp.SkeletonAnimation:setEndListener(function) params(trackIndex)
sp.SkeletonAnimation:setCompleteListener(function) params(trackIndex, loopCount)
sp.SkeletonAnimation:setEventListener(function) params({trackIndex , animationName , name , intValue..})

sp.SkeletonAnimation:setTrackStartListener(entry , function)
sp.SkeletonAnimation:setTrackEndListener(entry , function)
sp.SkeletonAnimation:setTrackCompleteListener(entry , function)
sp.SkeletonAnimation:setTrackEventListener(entry , function)

sp.SkeletonRenderer:setDebugBonesEnabled(v)
sp.SkeletonRenderer:setTimeScale(v)
sp.SkeletonRenderer:isOpacityModifyRGB()
sp.SkeletonRenderer:setDebugSlotsEnabled(v)
sp.SkeletonRenderer:setToSetupPose()
sp.SkeletonRenderer:setSlotsToSetupPose()
sp.SkeletonRenderer:setOpacityModifyRGB(v)
sp.SkeletonRenderer:getBlendFunc()
sp.SkeletonRenderer:setSkin(skin)
sp.SkeletonRenderer:setBonesToSetupPose()
sp.SkeletonRenderer:getDebugSlotsEnabled()
sp.SkeletonRenderer:getDebugBonesEnabled()
sp.SkeletonRenderer:setDebugBBoxEnabled()
sp.SkeletonRenderer:getTimeScale()

-- 设置拖影效果
sp.SkeletonRenderer:enableGhost(maxGhostFrame = 3, stepFrame = 3)
sp.SkeletonRenderer:disableGhost()
sp.SkeletonRenderer:setGhostColor(cc.c4b color)
-- 设置模糊效果
sp.SkeletonRenderer:setBlur(true false)
--]]

SkeletonAnimation = {}

SkeletonTimeType = {
STT_TIME 	= 1,
STT_PERCENT = 2,
STT_FLAG 	= 3,
}

SkeletonFileType = {
SP_FILETYPE_JSON = 1,
SP_FILETYPE_BINARY = 2,
SP_FILETYPE_JSON_ASYN = 3,
SP_FILETYPE_BINARY_ASYN = 4,
SP_FILETYPE_BINARY_SINGlETON = 5,
}

--创建骨骼
--[[
params:
file 			文件名(必须).特别说明：文件名不带路径。如"hero_lu_M1"
parent 			父节点
position 		坐标
position3D		3d坐标
scale 			缩放
zorder 			排序
--以下一组回调会监视当前人物的所有回调
startListener 	动作开始回调
endListener 	动作结束回调
completeListener 动作完成回调
eventListener 	事件回调
async 			是否是异步模式（true表示异步，false表示同步，默认false）
singleton 		是否是单例（无缓存）
return:
skeleton 		骨骼对象
--]]
function SkeletonAnimation.create(params)
    if not params.file then
        dump("-----错误:没有文件路径")
        return nil
    end
    local sType = params.async and SkeletonFileType.SP_FILETYPE_BINARY_ASYN or SkeletonFileType.SP_FILETYPE_BINARY
    sType = params.singleton and SkeletonFileType.SP_FILETYPE_BINARY_SINGlETON or sType
    local jsonFile = params.file..".skel"
    local atlasFile = params.file..".atlas"
    local skeleton = sp.SkeletonAnimation:create(jsonFile,atlasFile,1--[[形象大小--]] , sType)
    --添加父子关系
    if params.parent then
        params.parent:addChild(skeleton , params.zorder or 0)
    end
    --设置坐标
    if params.position then
        skeleton:setPosition(params.position)
    end
    --设置3d坐标
    if params.position3D then
        skeleton:setPosition3D(params.position3D)
    end
    --设置缩放
    if params.scale then
        skeleton:setScale(params.scale)
    end
    --skeleton:setDebugBBoxEnabled(true)

    --注册全局函数
    if params.startListener then
        skeleton:setStartListener(params.startListener)
    end
    if params.endListener then
        skeleton:setEndListener(params.endListener)
    end
    if params.completeListener then
        skeleton:setCompleteListener(params.completeListener)
    end
    if params.eventListener then
        skeleton:setEventListener(params.eventListener)
    end
    skeleton.typeSpecialId = "skeleton"
    skeleton.animationName = params.file
    return skeleton
end

--刷新动画参数
--[[
params:
skeleton 		骨骼(必须)
speed 			速度
skin 			皮肤
return:
NULL
--]]
function SkeletonAnimation.update(params)
    if not params.skeleton then
        error("-----错误:找不到骨骼")
        return
    end
    --设置皮肤
    if params.skin then
        if not params.skeleton:setSkin(params.skin) then
            if params.skeleton:setSkin("skin_02") == false then
                params.skeleton:setSkin("default")
            end
        end
        params.skeleton:setToSetupPose()
    end
    --设置动画播放速度
    if params.speed then
        params.skeleton:setTimeScale(params.speed)
    end
end

--执行骨骼动作
--[[
params:
skeleton 		骨骼对象(必须)
action 			动作(必须)
loop 			是否循环
delay 			延迟执行
startListener 	动作开始回调
endListener 	动作结束回调
completeListener 动作完成回调
eventListener 	事件回调
trackIndex 		动作序列
customAction	自定义动作序列
{
timeStart = {
time,			时间类型SkeletonTimeType
value,
flagName,		对应的帧名
}
timeEnd = {
同上
}
callback,			当前动作完成的回调
loop,				循环次数
}
特别说明:在customAction动作存在的情况下，标准的动作回调有可能被覆盖，使用时请注意！
return:
NULL
--]]
function SkeletonAnimation.action(params)
    if not params.skeleton or not params.action or type(params.action) ~= "string" then
        error("-----错误:找不到骨骼或没有动作")
        return
    end

    if not params.delay then
        params.skeleton:clearTracks()
        -- params.skeleton:setToSetupPose()
        params.skeleton:setSlotsToSetupPose()
    end

    local entry = nil
    local tIndex = params.trackIndex or 0
    ----以下一部分代码兼容老版本
    --设置动画
    if params.delay then
        entry = params.skeleton:addAnimation(tIndex ,  params.action , params.loop or false , params.delay)
    else
    entry = params.skeleton:setAnimation(tIndex , params.action , params.loop or false)
end

if not entry then
    error("没找到对应的动画:"..params.skeleton.animationName)
    return
end

local function deferNativeSpineCb(fn)
    if _G.__INU_NATIVE_CPP__ then
        local sched = cc.Director:getInstance():getScheduler()
        local h = nil
        h = sched:scheduleScriptFunc(function()
            if h then
                sched:unscheduleScriptEntry(h)
                h = nil
            end
            fn()
        end, 0, false)
    else
        fn()
    end
end

--注册回调
if params.startListener then
    --[[
    setAnimation中start回调会在设置时执行，但是在开始之前不知道entry
    所以手动调用回调。在addAnimation中不用处理
    --]]
    if not params.delay then
        params.startListener({trackIndex = trackIndex})
    elseif entry then
        params.skeleton:setTrackStartListener(entry , function(trackIndex)
            deferNativeSpineCb(function()
                params.startListener({trackIndex = trackIndex})
            end)
        end)
    end
end

if params.endListener and entry then
    params.skeleton:setTrackEndListener(entry , function(trackIndex)
        deferNativeSpineCb(function()
            params.endListener({trackIndex = trackIndex})
        end)
    end)
end

if params.completeListener and entry then
    params.skeleton:setTrackCompleteListener(entry , function(trackIndex, loopCount)
        deferNativeSpineCb(function()
            params.completeListener({trackIndex = trackIndex, loopCount = loopCount})
        end)
    end)
end

if params.eventListener and entry then
    params.skeleton:setTrackEventListener(entry , function(p)
        local evCopy = p
        deferNativeSpineCb(function()
            params.eventListener(evCopy)
        end)
    end)
end
--[[
--处理自定义动作
if params.customAction then
    for i , v in pairs(params.customAction) do
        params.skeleton:addCustomAction(
        entry ,
        v.timeStart ,
        v.timeEnd ,
        v.callback ,
        v.loop
        )
    end
end--]]
end

--设置动作混合
--[[
params:
skeleton 		骨骼
fromAnimation	从X动作结束
toAnimation		从X动作开始
duration		混合时长
return:
NULL
]]
function SkeletonAnimation.mix(params)
    if not params.skeleton then
        error("-----错误:找不到骨骼或没有动作")
        return
    end
    params.skeleton:setMix(params.fromAnimation, params.toAnimation, params.duration)
end

----------------------------示例-------------------------------
--[[
require("ComBattle.SkeletonAnimation")
local node = SkeletonAnimation.create({
file = "hero_lu_M1" ,
parent = self.plant ,
position3D = BattlePos[idx],
scale = 0.4,
})
SkeletonAnimation.update({skeleton = node , speed = 1})
SkeletonAnimation.action({skeleton = node,
action = "daiji" ,
loop = false ,
startListener = function(trackIndex)
dump("开始")
end,
endListener = function(trackIndex)
dump("结束")
end,
completeListener = function(trackIndex, loopCount)
dump("完成")
end,
eventListener = function(params)
dump(params)
end,
customAction = {
{
timeStart = {type = 1 , value = 0},
timeEnd = {type = 1 , value = 0.5},
callback = function( ... )
dump(1111111)
end,
loop = 1,
},
{
timeStart = {type = 1 , value = 0},
timeEnd = {type = 1 , value = 0.5},
callback = function( ... )
dump(2222222)
end,
loop = 1,
}
},
})
--]]
