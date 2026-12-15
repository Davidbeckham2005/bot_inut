--[[
    文件名：System.AccountSwitchLayer.lua
    描述：账号切换界面
    创建人：xiaoxiang
    创建时间：2014.9.18
-- ]]


local AccountSwitchLayer = class("AccountSwitchLayer", function()
    local self
    self = require("Common.ModalColorLayer").new({
        color4B = cc.c4b(0, 0, 0, 120),
        title = TR("账号切换"),
        bgImage = "c_43.png",     
        closeBtnImage = "c_15.png",       
        onCloseCallback = function()
            --关闭按钮执行不同的操作
            self:removeFromParent()
        end
    })
    return self
end)

function AccountSwitchLayer:ctor()
    local w,h = self.mBgSize.width,self.mBgSize.height
    --设置一下关闭按钮的位置
    --[[self.mCloseButton:setPosition(w * 0.92,h * 0.88)

    --游戏设置的标题
    local title = ui.createLabelWithBg({
        bgFilename = "c_20.png",
        labelStr = TR("账号切换"),
        color = ColorList.ccWhite,
        outlineColor = ColorList.ccOutline,
        outlineSize = 2,
        fontSize = 30,
        offsetY = 10,
        offset = 20,       
        needOutLine  = true,       
    })
    title:setPosition(w * 0.5,h * 0.82)
    self.mBgSprite:addChild(title)]]
    
    --确认切换的按钮
    local confirmBt = ui.newButton({
        normalImage = "c_7.png",
        text = TR("确认切换"),
        color = ColorList.ccWhite,
        outlineColor = ColorList.ccOutline,
        outlineSize = 2,
        position = cc.p(w * 0.5,h * 0.19),
        fontSize = 28,
        clickAction = function(parameters)
            ServerInfo:setLoginInfo()
            ServerInfo:setServerListInfo()
            local channel = IPlatform:getInstance():getConfigItem("Channel")
            self.mIsMqkk = (not channel or channel == "" or string.lower(channel) == "mqkk")
            if self.mIsMqkk then 
                game.replaceRootScene(require("Login.GameLoginScene").new(), "CCtransitionCrossFade", 0);
                return
            end

            print("call logout begg")
            IPlatform:getInstance():onExit()
            IPlatform:getInstance():logout()
            print("call logout end")
        end,           
    })
    self.mBgSprite:addChild(confirmBt) 

    --获取玩家服务器信息
    local info =  NetworkResData:getServerInfo(true)

    --创建信息字符串
    local infoLabel = ui.newLabel({
        text = TR("所在服务器:") .. "{6c0101}" .. info.ServerName,
        size = 28,
        color = ColorList.ccBlack,
        dimensions = cc.size(w,0),
        align = cc.TEXT_ALIGNMENT_CENTER,
        --font = _FONT_LiSHU,
    })
    infoLabel:setPosition(w * 0.5,h * 0.55)
    --infoLabel:setMaxLineWidth(500)
    --infoLabel:setAnchorPoint(0,0.5)
    self.mBgSprite:addChild(infoLabel)

end

function AccountSwitchLayer:onLogout(response)
    dump(response)
    LoadingWait:ends()
    game.replaceRootScene(require("Login.GameLoginScene").new(), "CCtransitionCrossFade", 0);
end

return AccountSwitchLayer