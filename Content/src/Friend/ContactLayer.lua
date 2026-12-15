--[[
    文件名：ContactLayer.lua
	描述：好友交流提示页面
	创建人：shuaixitao
	创建时间：2014.07.04
-- ]]


local ContactLayer = class("ContactLayer", function()
    return CCLayerExtend.extend(require("Common.ModalColorLayer").new({
        bgImage = "c_43.png",
        title = TR("好友交流"),
    }))
end)

function ContactLayer:ctor(parent, friend, cbDeleteFriend, directMessage)
    self.mFriend = friend
    self.mParent = parent
    self.mParentLayer = self.mBgSprite
    self.mParentSize = self.mBgSprite:getContentSize()
    self.mDeleteFriendCallback = cbDeleteFriend
    
    self.mTitleLabel = ui.newLabel({
        text = string.format(TR("您想和好友 %s 做些什么呢？"), self.mFriend.Name),
        x = self.mParentSize.width * 0.5,
        y = self.mParentSize.height * 0.73,
        size = 24,
        color = ColorList.ccBlack,
        align = ui.TEXT_ALIGN_CENTER,
        valign = ui.TEXT_ALIGN_CENTER
    })
    self.mParentLayer:addChild(self.mTitleLabel)

    --- 留言
    self.mBtnConsort = ui.newButton({
        normalImage = "c_7.png",
        position = cc.p(self.mParentSize.width / 2, self.mParentSize.height * 0.6),
        text = TR("留言"),
        fontSize = 24,
        textColor = ColorList.ccWhite,
        outlineColor = ColorList.ccOutline,
        clickAction = function()
            self.mBtnConsort:setVisible(false)
            self.mBtnDelete:setVisible(false)
            self.mBtnView:setVisible(false)
            self.mBtnCancel:setVisible(true)
            self.mBtnSend:setVisible(true)
            self.mEditBox:setVisible(true)
            self.mTitleLabel:setString(TR("内容:"))
        end
    })
    self.mParentLayer:addChild(self.mBtnConsort)

    --- 查看阵容
    self.mBtnView = ui.newButton({
        normalImage = "c_7.png",
        position = cc.p(self.mParentSize.width / 2, self.mParentSize.height * 0.45),
        text = TR("查看阵容"),
        fontSize = 24,
        textColor = ColorList.ccWhite,
        outlineColor = ColorList.ccOutline,
        clickAction = function()
            self:requestFomationInfo()
        end
    })
    self.mParentLayer:addChild(self.mBtnView)

    --- 删除
    self.mBtnDelete = ui.newButton({
        normalImage = "c_7.png",
        position = cc.p(self.mParentSize.width / 2, self.mParentSize.height * 0.3),
        text = TR("删除"),
        fontSize = 24,
        textColor = ColorList.ccWhite,
        outlineColor = ColorList.ccOutline,
        clickAction = function()
            self.mDeleteFriendCallback()
            self:removeFromParent()
        end
    })
    self.mParentLayer:addChild(self.mBtnDelete)

    --- 发 送
    self.mBtnSend = ui.newButton({
        normalImage = "c_7.png",
        position = cc.p(385, 120),
        text = TR("发送"),
        fontSize = 24,
        textColor = ColorList.ccWhite,
        outlineColor = ColorList.ccOutline,
        clickAction = function()
            --self.mDeleteFriendCallback()
            self:requestSendInfo()
        end
    })
    self.mParentLayer:addChild(self.mBtnSend)
    self.mBtnSend:setVisible(false)

    --- 返回
    self.mBtnCancel = ui.newButton({
        normalImage = "c_7.png",
        position = cc.p(190, 120),
        text = TR("返回"),
        fontSize = 24,
        textColor = ColorList.ccWhite,
        outlineColor = ColorList.ccOutline,
        clickAction = function()
            self.mBtnView:setVisible(true)
            self.mBtnConsort:setVisible(true)
            self.mBtnDelete:setVisible(true)
            self.mBtnCancel:setVisible(false)
            self.mBtnSend:setVisible(false)
            self.mEditBox:setVisible(false)
            self.mTitleLabel:setString(string.format(TR("您想和好友 %s 做些什么呢？"),  self.mFriend.Name))
        end
    })
    self.mParentLayer:addChild(self.mBtnCancel)
    self.mBtnCancel:setVisible(false)

    self.mEditBox = ui.newEditBox({
        image = "c_54.png",
        multiLines = true,
        size = cc.size(426, 226),
        x = self.mParentSize.width / 2,
        y = 275,
        fontSize = 20,
        listener = function() end
    })
    self.mParentLayer:addChild(self.mEditBox)
    self.mEditBox:setVisible(false)


    if directMessage and self.mBtnConsort and type(self.mBtnConsort.mClickAction) == "function" then
        self.mBtnConsort.mClickAction()
    end
end

function ContactLayer:requestSendInfo()
    if not self.mFriend or not self.mFriend.PlayerId then return end
    --[[@参数顺序说明:
   --   Guid:接收留言玩家的PlayerId
        String:留言
    ]]
    LoadingWait:begin(self)
    HttpRequest("FriendMessage", "SendFriendMessage",{self.mFriend.PlayerId, self.mEditBox:getText()},
        handler(self, self.responseSendInfo)
    )
end

function ContactLayer:responseSendInfo(response)
    LoadingWait:ends()
    if response and response.Status == 0 then
        ui.showFlashView({parent = self.mParent, image = nil, text =TR("发送留言成功！")})
        self:removeFromParent()
    end
end

function ContactLayer:requestFomationInfo()
    if not self.mFriend or not self.mFriend.PlayerId then return end
    LoadingWait:begin(self)
    HttpRequest("Slot", "SlotFormations",{self.mFriend.PlayerId}, handler(self, self.responseFormationInfo))
end

function ContactLayer:responseFormationInfo(response)
    LoadingWait:ends()
    if response and response.Status == 0 and type(response.Value) == "table" then
        local tempLayer = require("Formation.PlayerFormationLayer").new({
            isMyself = false,        -- 是不是玩家自己
            formationInfo = response.Value, -- 阵容信息
            --battleSkills = response.SkillInfos,     -- 上阵的主角技能
            combatPet = response.Value.CombatPet,
            playerLv = self.mFriend and self.mFriend.Lv or 1     -- 玩家等级

        })
        self:addChild(tempLayer)
    end
end


return ContactLayer