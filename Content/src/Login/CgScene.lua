--[[
文件名: CgScene.lua
描述：片头动画
创建人：yanweicai
创建时间：2014.12.3
-- ]]

local CgScene = class("CgScene", function(params)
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


local aniSpeed = 0.9

local soundConfig = {
[1] = "cg_sp01_ep01.mp3",
[10] = "cg_sp01_ep01x.mp3",
[2] = "cg_sp01_ep02.mp3",
[20] = "cg_sp01_ep02x.mp3",
[3] = "cg_sp01_ep03.mp3",
[4] = "cg_sp01_yx01.mp3",
[40] = "cg_sp01_yx02.mp3",

[21] = "cg_sp02_ep01.mp3",
[22] = "cg_sp02_ep02.mp3",
[23] = "cg_sp02_ep03.mp3",
[24] = "cg_sp02_ep04.mp3",

[31] = "cg_sp03_ep01.mp3",
[32] = "cg_sp03_ep02.mp3",
[33] = "cg_sp03_ep03.mp3",
[34] = "cg_sp03_ep04.mp3",
[35] = "cg_sp03_ep05.mp3",
[36] = "cg_sp03_ep06.mp3",
[37] = "cg_sp03_ep07.mp3",

[41] = "cg_sp04_ep01.mp3",
[42] = "cg_sp04_ep02.mp3",
[43] = "cg_sp04_ep03.mp3",
[44] = "cg_sp04_ep04.mp3",

[51] = "cg_sp05_ep01.mp3",

[61] = "cg_sp06_ep01.mp3",
[610] = "cg_sp06_yx01.mp3",
[611] = "cg_sp06_yx02.mp3",
[62] = "cg_sp06_ep02.mp3",

[71] = "cg_sp07_ep01.mp3",
[710] = "cg_sp07_yx01.mp3",
[72] = "cg_sp07_ep02.mp3",
[73] = "cg_sp07_ep03.mp3",
[74] = "cg_sp07_ep04.mp3",
}


local cgEventHandler = function(p)
if p.event.stringValue == "click" then
    p.self:setTimeScale(aniSpeed)
elseif p.event.stringValue == "sound" then
local soundid = p.event.intValue
if soundConfig[soundid] then
    cc.SimpleAudioEngine:getInstance():stopAllEffects()
    playEffect(soundConfig[soundid])
end
end
end


--[[
playPart:指定播放那一部分的动画，默认为第一部分, 取值如下
"1" : 新手引导战斗前动画
"2" : 新手引导战斗后播放动画
"3" : 章节切换动画1
"4" : 章节切换动画2
callback:动画播放完成后的完成回调, 暂时只供第 3 、4 部分动画使用
]]
function CgScene:ctor(params)
    local playPart = params.playPart or "1"
    self.mEndCallback = params.callback

    -- 把该步骤保持到服务器，用于玩家数据统计
    GuideMng:saveGuideOrdinal(GuideMng.statisticsGuideId, StatisticsGuide.ePlayAnimation)

    -- 添加统一遮罩
    local backgroundLayer = cc.LayerColor:create(cc.c4b(255, 255, 255, 255))
    self:addChild(backgroundLayer)

    local heikuangSprite = cc.Sprite:create("cg_heikuang.png")
    heikuangSprite:setPosition(cc.p(display.cx, display.cy))
    heikuangSprite:setScale(Adapter.WidthScale)
    self:addChild(heikuangSprite, 1)


    -- 跳过按钮
    self.tiaoguoButton = ui.newButton({
    normalImage = "zd_12.png",
    clickAction = function(value , pSender)
    self.tiaoguoButton:setEnabled(false)
    -- 停止所有音效
    cc.SimpleAudioEngine:getInstance():stopAllEffects()
    -- 由该函数确定该跳转到什么页面，因为如果还在新手引导期间，需要做现场回复，而不是简单地跳转到首页
    if playPart == "3" or playPart == "4" then
        if self.mEndCallback then
            self.mEndCallback()
        end
    else
    GuideMng:enterGamePage()
end
end,
scale = Adapter.MinScale,
position = Adapter.AutoPos(1060 , 590),
titleImage = "c_144.png",
})
self:addChild(self.tiaoguoButton, 1)
--    self.tiaoguoButton:setVisible(false)

-- 监听点击事件
local function bgLayerTouchBegin(touch, event)
--        local isVisible = self.tiaoguoButton:isVisible()
--        self.tiaoguoButton:setVisible(not isVisible)
-- 加快播放速度
if self.aniObj then
    self.aniObj:setTimeScale(10)
end
return false
end

local tempListener = cc.EventListenerTouchOneByOne:create()
tempListener:setSwallowTouches(false)
tempListener:registerScriptHandler(bgLayerTouchBegin, cc.Handler.EVENT_TOUCH_BEGAN )

local eventDispatcher = self:getEventDispatcher()
eventDispatcher:addEventListenerWithSceneGraphPriority(tempListener, self)

self.aniObj = nil

-- 开始播放cg动画
if playPart == "1" then
    self:playScene1()
    -- 背景音乐
    playGameBackgroundMusic("cg_music_AB.mp3", false)

elseif playPart == "2" then
self:playScene4()
-- 背景音乐
playGameBackgroundMusic("cg_music_CE.mp3", false)
elseif playPart == "3" then
self:playDiyizhang()
-- 背景音乐
playGameBackgroundMusic("cg_music_CE.mp3", false)
elseif playPart == "4" then
self:playDierzhang()
-- 背景音乐
playGameBackgroundMusic("music_challenge.mp3", false)
end
end

-- 场景1
function CgScene:playScene1()
    self.aniObj = ui.newEffect({
    parent = self,
    speed = aniSpeed,
    effectName = "a_qietu",
    position = cc.p(display.cx, display.cy),
    endRelease = true,
    scale = Adapter.WidthScale,
    completeListener = function(p)
    self:playScene2()
end,
eventListener = cgEventHandler,
})
end

-- 场景2
function CgScene:playScene2()
    self.aniObj = ui.newEffect({
    parent = self,
    speed = aniSpeed,
    effectName = "b_qietu",
    position = cc.p(display.cx, display.cy),
    endRelease = true,
    scale = Adapter.WidthScale,
    completeListener = function(p)
    self:playScene3()
end,
eventListener = cgEventHandler,
})
end

-- 场景3
function CgScene:playScene3()
    self.aniObj = ui.newEffect({
    parent = self,
    speed = aniSpeed,
    effectName = "c_qietu",
    position = cc.p(display.cx, display.cy),
    endRelease = true,
    scale = Adapter.WidthScale,
    completeListener = function(p)
    self:playScene3_2()
end,
eventListener = cgEventHandler,
})
end

-- 场景3_2
function CgScene:playScene3_2()
    self.aniObj = ui.newEffect({
    parent = self,
    speed = aniSpeed,
    effectName = "c_qietu2",
    position = cc.p(display.cx, display.cy),
    endRelease = true,
    scale = Adapter.WidthScale,
    completeListener = function(p)
    -- 由该函数确定该跳转到什么页面，因为如果还在新手引导期间，需要做现场回复，而不是简单地跳转到首页
    GuideMng:enterGamePage()

    self.aniObj = nil
end,
eventListener = cgEventHandler,
})
end


-- =====================================


-- 场景4
function CgScene:playScene4()
    self.aniObj = ui.newEffect({
    parent = self,
    speed = aniSpeed,
    effectName = "d_qietu",
    position = cc.p(display.cx, display.cy),
    endRelease = true,
    scale = Adapter.WidthScale,
    completeListener = function(p)
    self:playScene5()
end,
eventListener = cgEventHandler,
})
end

-- 场景5
function CgScene:playScene5()
    self.aniObj = ui.newEffect({
    parent = self,
    speed = aniSpeed,
    effectName = "e_qietu",
    position = cc.p(display.cx, display.cy),
    endRelease = true,
    scale = Adapter.WidthScale,
    completeListener = function(p)
    -- 由该函数确定该跳转到什么页面，因为如果还在新手引导期间，需要做现场回复，而不是简单地跳转到首页
    GuideMng:enterGamePage()
end,
eventListener = cgEventHandler,
})
end

-- =====================================
-- 第一部分
function CgScene:playDiyizhang()
    self.aniObj = ui.newEffect({
    parent = self,
    speed = aniSpeed,
    effectName = "diyizhang_qietu",
    position = cc.p(display.cx, display.cy),
    endRelease = true,
    scale = Adapter.WidthScale,
    completeListener = function(p)
    self.aniObj = nil

    if self.mEndCallback then
        self.mEndCallback()
    end
end,
eventListener = cgEventHandler,
})
end

-- =====================================
-- 第二部分
function CgScene:playDierzhang()
    self.aniObj = ui.newEffect({
    parent = self,
    speed = 0.55,
    effectName = "dierzhang_qietu",
    position = cc.p(display.cx, display.cy),
    endRelease = true,
    scale = Adapter.WidthScale,
    completeListener = function(p)
    self.aniObj = nil

    if self.mEndCallback then
        self.mEndCallback()
    end
end,
eventListener = cgEventHandler,
})
end


function CgScene:cleanup( ... )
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

return CgScene
