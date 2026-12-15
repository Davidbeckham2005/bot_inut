--[[
    文件名：FriendMsgLayer.lua
	描述：好友请求页面
	创建人：shuaixitao
	创建时间：2014.08.14
-- ]]


local FriendMsgLayer = class("FriendMsgLayer", function()
	return CCLayerExtend.extend(require("Common.ModalColorLayer").new({
		bgImage = "c_43.png",
		title = TR("交友请求"),
	}))
end)

function FriendMsgLayer:ctor(friend, callback)
	self.mParentLayer = self.mBgSprite
	self.mParentSize = self.mBgSprite:getContentSize()
	self.mCallback = callback
	self.mFriend = friend
	self.width = self.mBgSprite:getContentSize().width
	self.height = self.mBgSprite:getContentSize().height


	--- 发 送
	self.mBtnSend = ui.newButton({
		normalImage = "c_8.png",
		position = cc.p(self.width * 0.37, self.height * 0.21),
		text = TR("发送"),
		fontSize = 24,
		textColor = ColorList.ccWhite,
		outlineColor = ColorList.ccOutline,
		clickAction = function()
			self.mCallback(self.mFriend.PlayerId, self.mEditBox:getText())
			self:removeFromParent()
		end
	})
	self.mParentLayer:addChild(self.mBtnSend)

	---关闭
	self.mBtnCancel = ui.newButton({
		normalImage = "c_8.png",
		position = cc.p(self.width * 0.64, self.height * 0.21),
		text = TR("关闭"),
		fontSize = 24,
		textColor = ColorList.ccWhite,
		outlineColor = ColorList.ccOutline,
		clickAction = function()
			self:removeFromParent()
		end
	})
	self.mParentLayer:addChild(self.mBtnCancel)

	self.mEditBox = ui.newEditBox({
		image = "c_54.png",
		multiLines = true,
		size = cc.size(460, 241),
		x = self.width * 0.5,
		y = self.height * 0.51,
		fontSize = 20,
		listener = function() end
	})
    self.mEditBox:setText(TR("加个好友一起冒险吧"))
    self.mParentLayer:addChild(self.mEditBox)
end

return FriendMsgLayer