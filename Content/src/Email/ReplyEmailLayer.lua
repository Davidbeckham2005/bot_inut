--[[
    文件名：ReplyEmailLayer
	描述：  邮件回复
	创建人：yangke (大)
	创建时间：2014.09.15
-- ]]

local Ctrl = require("Common.Ctrl")

local ReplyEmailLayer = class("ReplyEmailLayer", function(params)
    return CCLayerExtend.extend(require("Common.MessageBoxLayer").new{
        bgImage         = "c_43.png",
        closeBtnImage   = "c_15.png",
        title           = params.title or TR("回复邮件"),
    })
end)

--[[
-- <params>:
--  {
--      <PlayerId>          接收信息的玩家ID
--      [title]             可选，默认"回复邮件"
--  }
-- ]]
function ReplyEmailLayer:ctor(params)
    self.mToPlayerId = params.PlayerId
    local bgSize = Ctrl.getImageSize("c_43.png")
    local size = cc.size(bgSize.width - 130, bgSize.height - 320)
    self.mEditBox = ui.newEditBox{
        image   = "c_54.png",
        size    = size,
        x       = self.mBgSize.width / 2,
        y       = 170,
        fontSize = 24,
        multiLines = true,
        listener= handler(self, self.onEdit),
    }
    self.mEditBox:setAnchorPoint(cc.p(0.5, 0))
    self.mBgSprite:addChild(self.mEditBox)

    -- 回复按钮
    local btnReply = ui.newButton{
        normalImage = "c_7.png",
        text        = TR("回复"),
        textColor   = ColorList.ccWhite,
        outlineColor= ColorList.ccOutline,
        fontSize    = 30,
        position    = cc.p(self.mBgSize.width / 2 - 100, 110),
        clickAction = handler(self, self.onBtnReplyClicked)
    }
    self.mBgSprite:addChild(btnReply)

    -- 取消按钮
    local btnCancel = ui.newButton{
        normalImage = "c_7.png",
        text        = TR("取消"),
        textColor   = ColorList.ccWhite,
        outlineColor= ColorList.ccOutline,
        fontSize    = 30,
        position    = cc.p(self.mBgSize.width / 2 + 100, 110),
        clickAction = function()
            self:removeFromParent()
        end
    }
    self.mBgSprite:addChild(btnCancel)
end

--[[ 事件 ]]--

--
function ReplyEmailLayer:onEdit(event, editbox)
    if event == "began" then
        -- 开始输入
    elseif event == "changed" then
        -- 输入框内容发生变化
        local _text = editbox:getText()
        local _trimed = string.trim(_text)
        if _trimed ~= _text then
            editbox:setText(_trimed)
        end
    elseif event == "ended" then
        -- 输入结束
    elseif event == "return" then
        -- 从输入框返回
    end
end

-- 点击回复按钮
function ReplyEmailLayer:onBtnReplyClicked()
    local text = self.mEditBox:getText()
    if string.asciilen(text) < 1 then
        return ui.showFlashView{parent = self, text = TR("请输入内容"),}
    elseif string.asciilen(text) > 40 then
        return ui.showFlashView{parent = self, text = TR("最多输入20个字"),}
    end

    self:requestSendMsg(self.mToPlayerId, text)
end

--[[ 网络 ]]--

function ReplyEmailLayer:requestSendMsg(PlayerId, text)
    LoadingWait:begin()

    HttpRequest(
        "FriendMessage",
        "SendFriendMessage",
        {PlayerId, text},
        function(result)
            LoadingWait:ends()
            if result and result.Status == 0 then
                ui.showFlashView{
                    text    = TR("发送留言成功"),
                }
                self:removeFromParent(true)
            end
        end
    )
end

return ReplyEmailLayer
