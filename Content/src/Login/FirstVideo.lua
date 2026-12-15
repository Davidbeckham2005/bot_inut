require "cocos.ui.experimentalUIConstants"

local FirstVideo = class("FirstVideo", function(params)
local scene = ui.newScene(params)

local function onNodeEvent(event)
if "cleanup" == event then
    if scene.cleanup then
        scene:cleanup()
    end
end
end
scene:registerScriptHandler(onNodeEvent)
return scene
end)

local endCallback = nil

-- 结束回调函数
local end_callback = function(...)
if endCallback then
    endCallback(...)
end
end

function FirstVideo:ctor(params)
    launchStepInfo(7, 0, "video beg")
    endCallback = params and params.callFunc

    local backgroundLayer = cc.LayerColor:create(cc.c4b(255, 255, 255, 255))
    self:addChild(backgroundLayer)

    local heikuangSprite = cc.Sprite:create("cg_heikuang.png")
    heikuangSprite:setPosition(cc.p(display.cx, display.cy))
    heikuangSprite:setScale(Adapter.WidthScale)
    self:addChild(heikuangSprite, 2)


    -- 添加樱花效果
    local fromPosY = display.top
    local quad = cc.ParticleSystemQuad:create("effect_particle_yinghua1.plist")
    quad:setTotalParticles(40)
    quad:setSourcePosition(cc.p(display.cx, fromPosY))
    quad:setPosVar(cc.p(display.cx, 0))
    quad:setPosition(0, 0)
    quad:setStartSize(20 * Adapter.HeightScale)
    quad:setStartSizeVar(15 * Adapter.HeightScale)
    quad:setEndSize(15 * Adapter.HeightScale)
    quad:setEndSizeVar(0 * Adapter.HeightScale)
    quad:resetSystem()
    self:addChild(quad, 1)


    ui.newEffect({
    parent = self,
    effectName = "effect_ui_piantou",
    position = cc.p(display.cx, display.cy),
    endRelease = true,
    scale = Adapter.WidthScale,
    completeListener = function(p)
    -- 开始播放cg动画
    quad:removeFromParent(true)
    self:playVideo()
end,
})
end

-- 播放mp4
function FirstVideo:playVideo()
    local function onVideoEventCallback(sener, eventType)
    if eventType == ccexp.VideoPlayerEvent.COMPLETED then
        -- 延迟调用回调函数，避免ios版本闪退的问题
        performWithDelay(self, function()
        launchStepInfo(7, 1, "video end")
        end_callback()
    end, 0.1)
end
end
if ccexp.VideoPlayer and type(ccexp.VideoPlayer) == "table" then
    -- 停止所有音效
    cc.SimpleAudioEngine:getInstance():stopAllEffects()
    cc.SimpleAudioEngine:getInstance():stopMusic()

    local videoPlayer = ccexp.VideoPlayer:create()
    videoPlayer:setPosition(cc.p(display.cx, display.cy))
    videoPlayer:setAnchorPoint(cc.p(0.5, 0.5))
    videoPlayer:setContentSize(cc.size(1136 * Adapter.WidthScale, 640 * Adapter.WidthScale))
    videoPlayer:addEventListener(onVideoEventCallback)

    videoPlayer:setFullScreenEnabled(true)
    videoPlayer:setKeepAspectRatioEnabled(true)
    self:addChild(videoPlayer)

    videoPlayer:setFileName(cc.FileUtils:getInstance():fullPathForFilename("qycmovop.mp4"))
    videoPlayer:play()

    -- 注册事件
    Notification:registerAutoObserver(self, function()
    if videoPlayer ~= nil then
        videoPlayer:removeFromParent(true)
        videoPlayer = nil
    end

    -- body
    videoPlayer = ccexp.VideoPlayer:create()
    videoPlayer:setPosition(cc.p(display.cx, display.cy))
    videoPlayer:setAnchorPoint(cc.p(0.5, 0.5))
    videoPlayer:setContentSize(cc.size(1136 * Adapter.WidthScale, 640 * Adapter.WidthScale))
    videoPlayer:addEventListener(onVideoEventCallback)

    videoPlayer:setFullScreenEnabled(true)
    videoPlayer:setKeepAspectRatioEnabled(true)
    self:addChild(videoPlayer)

    videoPlayer:setFileName(cc.FileUtils:getInstance():fullPathForFilename("qycmovop.mp4"))
    videoPlayer:play()
end, "EnterForegroundVideoResume")
else
local lblNotSurported = ui.newLabel({
text = TR("视频播放器仅支持安卓和ios设备，请点击跳过按钮."),
size = 26,
})
lblNotSurported:setPosition(cc.p(display.cx, display.cy))
self:addChild(lblNotSurported, 1)

-- 跳过按钮
local tiaoguoButton = ui.newButton({
normalImage = "zd_12.png",
titleImage = "c_144.png",
clickAction = function(value , pSender)
end_callback(true)
end,
scale = Adapter.MinScale,
position = Adapter.AutoPos(1020 , 590),
})
self:addChild(tiaoguoButton, 1)
end
end

function FirstVideo:cleanup( ... )
    if _G.__INU_NATIVE_CPP__ then
        pcall(function()
            local sfc = cc.SpriteFrameCache and cc.SpriteFrameCache.getInstance and cc.SpriteFrameCache:getInstance()
            if sfc and sfc.removeUnusedSpriteFrames then sfc:removeUnusedSpriteFrames() end
            local tc = cc.Director:getInstance():getTextureCache()
            if tc and tc.removeUnusedTextures then tc:removeUnusedTextures() end
        end)
    else
        cc.Director:getInstance():purgeCachedData()
    end
end

return FirstVideo

