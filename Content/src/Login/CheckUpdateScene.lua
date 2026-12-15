
local CheckUpdateScene = class("CheckUpdateScene", function()
return ui.newScene("CheckUpdateScene")
end)

local newDisPlay ={ }
local EVENT_CODE = cc.EventAssetsManagerEx.EventCode

local RESULT = {
eFailed   = -1,
eUpToDate = 1,
eSuccess  = 0,
}

local MANIFEST_FILE = "project.manifest"
local STORAGE_PATH = cc.FileUtils:getInstance():getWritablePath()
if cc.Application:getInstance():getTargetPlatform() == cc.PLATFORM_OS_MAC then
    STORAGE_PATH = STORAGE_PATH .. "Inuyasha/"
end
STORAGE_PATH = STORAGE_PATH .. "Download/"

function CheckUpdateScene:ctor(params)
    launchStepInfo(5, 0, "update beg")
    --base继承
    --    self.mBgLayer = require("Common.CommonBgLayer").new({title = "", bgSprite = "dl_21.jpg", closeBtnImage = "", showPlayerAttrs = {}, useBgAsParent = true, returnAction=function()
    --    end})
    self:InitDisPlay()
    self.Bgsprite = cc.Sprite:create("dl_21.jpg")
    self:addChild(self.Bgsprite)
    self.Bgsprite:setScale(newDisPlay.Minscale)
    self.Bgsprite:setPosition(cc.p(newDisPlay.width / 2, newDisPlay.height / 2))


    self.mBgSize = self.Bgsprite:getContentSize()

    self.params = params
    self:updateInit()

    self:createUpdateUI()
end

function CheckUpdateScene:InitDisPlay()
    local sharedDirector = cc.Director:getInstance()

    -- check device screen size
    local glview = sharedDirector:getOpenGLView()
    local size = glview:getFrameSize()
    newDisPlay.sizeInPixels = {width = size.width, height = size.height}

    local w = newDisPlay.sizeInPixels.width
    local h = newDisPlay.sizeInPixels.height

    if CONFIG_SCREEN_WIDTH == nil or CONFIG_SCREEN_HEIGHT == nil then
        CONFIG_SCREEN_WIDTH = w
        CONFIG_SCREEN_HEIGHT = h
    end

    local winSize = sharedDirector:getWinSize()
    newDisPlay.size               = {width = winSize.width, height = winSize.height}
    newDisPlay.widthInPixels      = newDisPlay.sizeInPixels.width
    newDisPlay.heightInPixels     = newDisPlay.sizeInPixels.height

    -- ipad高清时
    if newDisPlay.widthInPixels==2048 and newDisPlay.heightInPixels==1536 then
        newDisPlay.width = newDisPlay.widthInPixels/2.0
        newDisPlay.height = newDisPlay.heightInPixels/2.0
    else
    newDisPlay.width = newDisPlay.widthInPixels
    newDisPlay.height = newDisPlay.heightInPixels
end
newDisPlay.scaleX = newDisPlay.width / CONFIG_SCREEN_WIDTH
newDisPlay.scaleY = newDisPlay.height / CONFIG_SCREEN_HEIGHT

newDisPlay.Minscale = ((newDisPlay.scaleX > newDisPlay.scaleY) and newDisPlay.scaleY) or newDisPlay.scaleX

end

function CheckUpdateScene:onExit()
    -- self.am_:release()
end


function CheckUpdateScene:onEnterTransitionFinish()
    if not self.mOnEnterTransitionFinished then
        self.mOnEnterTransitionFinished = true

        self.failedFiles_ = {}
        self.failedCnt_ = 0
        self.speed = {
        downloadSize_ = 0,
        lastSize_ = 0,
        outtime_ = 0,
        lasttime_ = 0,
        }

        self.label_state:setString(TR("正在获取更新列表"))
        self.am_:update()
    end
end

function CheckUpdateScene:createProssBar(params)
    local maxValue = 0
    local currnetValue = 0
    local progressLabel
    local tempSprite = cc.Sprite:create(params.barImage)
    local progressTimer = cc.ProgressTimer:create(tempSprite)
    progressTimer:setType(cc.PROGRESS_TIMER_TYPE_BAR)
    progressTimer:setMidpoint(cc.p(0, 0))
    progressTimer:setBarChangeRate(cc.p(1, 0))
    local font
    local barImgSize
    if cc.FileUtils:getInstance():isFileExist("FZZY-GBK.TTF") == true then
        font = "FZZY-GBK.TTF"

        barImgSize = cc.Director:getInstance():getTextureCache():addImage(params.barImage):getContentSizeInPixels()
        progressLabel = cc.Label:createWithTTF("", font, 26)
        progressTimer:addChild(progressLabel)
        progressLabel:setPosition(cc.p(barImgSize.width / 2, barImgSize.height / 2))

    else
    font = "Helvetica"
    barImgSize = cc.Director:getInstance():getTextureCache():addImage(params.barImage):getContentSizeInPixels()
    progressLabel = cc.Label:createWithSystemFont("", font, 26)
    progressTimer:addChild(progressLabel)
    progressLabel:setPosition(cc.p(barImgSize.width / 2, barImgSize.height / 2))
end


local bgSprite = cc.Sprite:create(params.bagImage)
progressTimer:addChild(bgSprite, -1)
bgSprite:setPosition(cc.p(barImgSize.width / 2, barImgSize.height / 2))


function progressTimer:getProgressStr()
    local textStr = string.format("%s / %s"
    , ByteToViewStr(currnetValue), ByteToViewStr(maxValue))
    return textStr
end

function progressTimer:doProgress(currValue, duration)
    if tolua.isnull(progressTimer) then
        release_print("progressTimer is nil")
        return
    end

    local fromProg = 0;
    -- 计算进度条的起始位置和终止位置
    local toProg = 0;
    if maxValue > 0 then
        fromProg = (currnetValue / maxValue) * 100
        toProg = (currValue / maxValue) * 100
    end
    toProg = math.min(100, toProg);
    if toProg < fromProg
        then fromProg = 0
    end
    -- 创建action对象
    local actionArray = {
    cc.ProgressFromTo:create(duration, fromProg, toProg),
    cc.CallFunc:create(function()
    if not tolua.isnull(progressLabel) then
        local progStr = progressTimer:getProgressStr()
        progressLabel:setString(progStr)
    end
end),
}
progressTimer:runAction(cc.Sequence:create(actionArray))

-- 更新mCurrValue
if (currValue < 0) then
    currnetValue = 0
else
currnetValue = currValue
end
end

function progressTimer:setCurrValue(currValue)
    if not tolua.isnull(progressTimer) then
        progressTimer:doProgress(currValue, 0.3)
    end
end

--[[
-- 设置最大进度值
-- currMaxValue: 需要设置最大进度值
]]
function progressTimer:setMaxValue(currMaxValue)
    if not tolua.isnull(progressTimer) and not tolua.isnull(progressLabel) then
        maxValue = currMaxValue
        progressLabel:setString(progressTimer:getProgressStr())
    end
end

return progressTimer
end


function CheckUpdateScene:updateInit()
    local am_ = require("Login.AssetsMgr").new{
    manifest = MANIFEST_FILE,
    storage  = STORAGE_PATH,
    max_thread = 10,
    }
    self.am_ = am_
    self.am_:setPackageUrl(self.params["Url"], self.params["ResourceVersionName"])

    -- 失败文件个数
    self.failedCnt_ = 0
    self.failedFiles_ = {}
end

--创建更新UI
function CheckUpdateScene:createUpdateUI()

    --进度条
    --    self.mProgressBar = require("Common.ProgressBar").new({
    --        barImage = "dl_18.png",
    --        bgImage = "dl_19.png",
    --        currValue = 0,
    --        maxValue=  100,
    --        barType = ProgressBarType.eHorizontal,
    --        color = cc.c3b(255,255,255),
    --        needLabel = true
    --    })
    self.mProgressBar = self:createProssBar({barImage = "dl_18.png",bagImage = "dl_19.png"})
    self.mProgressBar:setPosition(cc.p(self.mBgSize.width / 2, self.mBgSize.height / 2 - 250))
    self.Bgsprite:addChild(self.mProgressBar, 10)

    local font
    if cc.FileUtils:getInstance():isFileExist("FZZY-GBK.TTF") == true then
        font = "FZZY-GBK.TTF"

        --LOADING
        self.label_state = cc.Label:createWithTTF("", font, 26)
        self.label_state:setPosition(self.mBgSize.width / 2, self.mBgSize.height / 2 - 280)
        self.label_state:setColor(cc.c3b(255, 255, 255))
        self.Bgsprite:addChild(self.label_state)

        --下载速度
        self.label_speed = cc.Label:createWithTTF("", font, 26)
        self.label_speed:setPosition(self.mBgSize.width / 2 + 200, self.mBgSize.height / 2 - 280)
        self.Bgsprite:addChild(self.label_speed)

    else
    font = "Helvetica"
    --LOADING
    self.label_state = cc.Label:createWithSystemFont("", font, 26)
    self.label_state:setPosition(self.mBgSize.width / 2, self.mBgSize.height / 2 - 280)
    self.label_state:setColor(cc.c3b(255, 255, 255))
    self.Bgsprite:addChild(self.label_state)

    --下载速度
    self.label_speed = cc.Label:createWithSystemFont("", font, 26)
    self.label_speed:setPosition(self.mBgSize.width / 2 + 200, self.mBgSize.height / 2 - 280)
    self.Bgsprite:addChild(self.label_speed)
end


self.speed = {
downloadSize_ = 0,
lastSize_ = 0,
outtime_ = 0,
lasttime_ = 0,
}
self.label_speed:scheduleUpdateWithPriorityLua(function(delta)
self.speed.outtime_ = self.speed.outtime_ + delta

local outime = self.speed.outtime_ - self.speed.lasttime_
if outime >= 0.8 then
    local speed = (self.speed.downloadSize_ - self.speed.lastSize_) / outime
    if speed < 0 then
        speed = 0
    end
    local s = ByteToViewStr(speed)
    self.label_speed:setString(s .. "/s")

    self.speed.lastSize_ = self.speed.downloadSize_
    self.speed.lasttime_ = self.speed.outtime_
end
end, 1)

-- 显示版本号label
local label = ui.newLabel({
text  = string.format(TR("版本号:%s(%s)")
, IPlatform:getInstance():getConfigItem("ClientVersion")
, string.sub(LocalData:getResourceVersionName(), 12, 20)),
size  = 20 * Adapter.MinScale,
color = cc.c3b(255, 255, 255),
})
label:setAnchorPoint(cc.p(1, 0))
label:setPosition(cc.p(display.width - 30 * Adapter.MinScale, 0))
self:addChild(label)

-- 绑定响应
for k, v in pairs(EVENT_CODE) do
    if self["on_" .. k] then
        self.am_:on(v, function(...)
        if tolua.isnull(self) then
            return
        end
        self["on_" .. k](self, ...)
    end)
end
end
end

-------------- 事件 --------------

-- 有新版本
function CheckUpdateScene:on_NEW_VERSION_FOUND(event)
    local version = self.am_:getRemoteManifest():getVersion()
    dump(version, "Remote Manifest Version")

    self.label_state:setString(TR("解析中"))
    self.am_:update()
end

-- 已最新，无需更新
function CheckUpdateScene:on_ALREADY_UP_TO_DATE(...)
    if self.params.onEnd then
        self.params.onEnd(RESULT.eUpToDate, event)
    end
    self:reboot()
end

-- 找不到本地版本文件
function CheckUpdateScene:on_ERROR_NO_LOCAL_MANIFEST(...)
    self:onFailed(...)
    local tips = {
    TR("本地配置文件丢失"),
    TR("本地配置文件在躲猫猫"),
    }
    self:tips(tips[math.random(1, #tips)])
end

-- 版本文件解析错误
function CheckUpdateScene:on_ERROR_PARSE_MANIFEST(...)
    self:onFailed(...)
    local tips = {
    TR("配置文件解析出错"),
    TR("配置文件又调皮了"),
    }
    self:tips(tips[math.random(1, #tips)])
end

-- 下载远程版本文件失败
function CheckUpdateScene:on_ERROR_DOWNLOAD_MANIFEST(...)
    self:onFailed(...)
    local tips = {
    TR("配置文件下载出错"),
    TR("远程配置文件也爱躲猫猫"),
    TR("服务器正在打瞌睡"),
    }
    self:tips(tips[math.random(1, #tips)])
end

-- 更新结果：失败
function CheckUpdateScene:on_UPDATE_FAILED(...)
    local fails = self.failedFiles_

    self.retryCnt_ = self.retryCnt_ or 0

    local function retry(outtime)
    self.failedCnt_ = 0
    self.failedFiles_ = {}
    self.am_:downloadFailedAssets(outtime or 30)
end

for k, v in pairs(fails or {}) do
    release_print("失败文件: " .. v)
end

if self.retryCnt_ < 3 then
    self.retryCnt_ = self.retryCnt_ + 1

    release_print("自动重试: " .. self.retryCnt_)
    retry(15)
else
self:onFailed(...)

local tips = {
string.format(TR("更新有点小问题，%s个文件未完成"), self.failedCnt_),
string.format(TR("这不是一次完美的更新，有个%s个文件未完成"), self.failedCnt_),
string.format(TR("如果给我再来一次的机会...我会把另外%s个文件撩到手"), self.failedCnt_),
}
self:tips(tips[math.random(1, #tips)], nil, function()
self.label_state:setString(TR("下载中"))
self.retryCnt_ = 0
retry(30)
end)
end
end

-- 更新结果：成功
function CheckUpdateScene:on_UPDATE_FINISHED(event)
    launchStepInfo(5, 0, "update end")
    self.label_state:setString(TR("更新完成"))
    if self.params.onEnd then
        self.params.onEnd(RESULT.eSuccess, event)
    end

    self:reboot()
end

-- 更新过程：单个文件成功
function CheckUpdateScene:on_ASSET_UPDATED(event)
end

-- 更新过程：单个文件更新失败
function CheckUpdateScene:on_ERROR_UPDATING(event)
    self.failedCnt_ = self.failedCnt_ + 1

    local assetId = event:getAssetId()
    table.insert(self.failedFiles_, assetId)
end

-- 更新过程：解压失败
function CheckUpdateScene:on_ERROR_DECOMPRESS(...)
    self:onFailed(...)
end


-- 更新过程：进度
function CheckUpdateScene:on_UPDATE_PROGRESSION(event)
    local assetId = event:getAssetId()
    local percent = event:getPercent()
    local strInfo = ""

    if assetId == cc.AssetsManagerExStatic.VERSION_ID then
        strInfo = string.format("Version file: %d%%", percent)
    elseif assetId == cc.AssetsManagerExStatic.MANIFEST_ID then
    self.label_state:setString(string.format(TR("正在获取更新列表 %d%%"), percent))
    strInfo = string.format("Manifest file: %.02f%%", percent)
else
self.label_state:setString(TR("下载中"))
strInfo = string.format("%s %d%%", assetId, percent)

local total = event:getTotalSize()
local done = percent * total / 100
if done >= (self.speed.downloadSize_ or 0) then
    self.speed.downloadSize_ = done

    local _, readableTotal = ByteToViewStr(total)
    local _, readableDone = ByteToViewStr(done, nil, readableTotal[2])

    -- self.label_size:setString(string.format("%.02f/%.02f %s",
    --     readableDone[1], readableTotal[1], readableTotal[2]))
    self.mProgressBar:setMaxValue(total)
    self.mProgressBar:setCurrValue(done)
end
end
-- dump(strInfo, "UPDATE_PROGRESSION")
end


-----------
function CheckUpdateScene:onFailed(event)
    self.label_state:setString(string.format(TR("更新中断<%s>"), event:getEventCode()))
end

function CheckUpdateScene:tips(text, left, right)
    local hintStr = string.format("%s\n%s", text, self:genMotion())
    local okBtnInfo = {
    text = TR("重新下载"),
    clickAction = function(layerObj, btnObj)
    local params = self.params
    game.replaceScene(require("Login.CheckUpdateScene").new(params), "CCtransitionCrossFade", 0.15)
end
}
local cancelBtnInfo = {
text = TR("清理缓存"),
clickAction = function(layerObj, btnObj)
cc.FileUtils:getInstance():removeDirectory(STORAGE_PATH)
self:reboot()
end
}

local tempLayer = require("Common.MessageBoxLayer").new({
bgImage          = "c_43.png",
closeBtnImage    = "",
title            = TR("提示"),
leftBtnTitle     = okBtnInfo.text,
rightBtnTitle    = cancelBtnInfo.text,
content          = text,
leftBtnCallback  = okBtnInfo.clickAction,
rightBtnCallback = cancelBtnInfo.clickAction,
})
self:addChild(tempLayer)
end

function CheckUpdateScene:genMotion()
    local MOTIONS = {
    TR("o_O"),
    TR("x_x"),
    TR("+_+"),
    TR("- -."),
    TR("(- -)"),
    TR("- -#"),
    TR("- -!"),
    TR("@_@"),
    TR("\\\\(ToT)//"),
    }

    return MOTIONS[math.random(1, #MOTIONS)]
end


function CheckUpdateScene:reboot()
    self:runAction(cc.Sequence:create(
    cc.DelayTime:create(0),
    cc.CallFunc:create(function()
    --清空spine资源(假如当前场景有spine正在引用，则该资源不会释放。
    --    如果这个更新包需要更新该资源，则会出现动画错乱的情况。)
    if skeletonCache_clear then
        skeletonCache_clear()
    end

    --清空缓存 (never call Director:purgeCachedData on Axmol 2.x native — it wipes FontAtlasCache)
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

    -- 直接进入游戏
    clearRequireList()
    require("main")
end)
))
end

return CheckUpdateScene
