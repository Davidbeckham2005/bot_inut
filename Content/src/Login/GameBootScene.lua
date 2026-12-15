--[[
文件名：GameBootScene.lua
描述：游戏启动显示页
创建人：shuaixitao
创建时间：2015.1.6
-- ]]
local scheduler = cc.Director:getInstance():getScheduler()
local GameLoginScene = class("GameBootScene", function()
return ui.newScene("GameBootScene")
end)

function GameLoginScene:ctor(bootImage1, bootImage2)
    self.mBootImage2 = bootImage2

    self.mColorLayer = cc.LayerColor:create(cc.c4b(255, 255, 255, 255))
    local logSprite = cc.Sprite:create(bootImage1)
    logSprite:setPosition(cc.p(display.cx, display.cy))
    logSprite:setScaleX(Adapter.AutoScaleX)
    logSprite:setScaleY(Adapter.AutoScaleY)
    self.mColorLayer:addChild(logSprite)
    self:addChild(self.mColorLayer)
end

function GameLoginScene:onEnterTransitionFinish()
    self:createTimer()
end

function GameLoginScene:onExit()
    self:closeTimer()
end

function GameLoginScene:createTimer()
    if self.mScheduleHandle then
        return
    end
    local onScheduler = function()
    self:closeTimer()
    if self.mBootImage2 and cc.FileUtils:getInstance():isFileExist(self.mBootImage2)  then
        game.replaceScene(require("Login.GameBootScene").new(self.mBootImage2), "CCtransitionCrossFade", 0.5)
    elseif not _G.__INU_BOOT_PRELOAD_DONE__ then
        game.replaceScene(require("Login.BootLoadingScene").new(), "CCtransitionCrossFade", 0.35)
    else
        game.replaceScene(require("Login.GameLoginScene").new(), "CCtransitionCrossFade", 0.5)
    end
end
self.mScheduleHandle = scheduler:scheduleScriptFunc(onScheduler, 2.0, false)
end

function GameLoginScene:closeTimer()
    if self.mScheduleHandle then
        scheduler:unscheduleScriptEntry(self.mScheduleHandle)
        self.mScheduleHandle = nil
    end
end

return GameLoginScene
