--[[
    文件名: AntiAddictionLayer.lua
    描述：防沉迷
    创建人：yuechunlin
    创建时间：2017.06.05
-- ]]

local AntiAddictionLayer = class("AntiAddictionLayer", function ( ... )
	local layer = CCLayerExtend.extend(require("Common.ModalColorLayer").new({               
        bgImage		  = "c_43.png",
        closeBtnImage = "c_15.png",
        title 		  = TR("提示"),
    }))
    return layer
end)

function AntiAddictionLayer:ctor( ... )
	local onlineTime = (NetworkResData and NetworkResData.getOnlineTime and NetworkResData:getOnlineTime()) or 0
	local pf = IPlatform and IPlatform.getInstance and IPlatform:getInstance()
	local tempState = tonumber(pf and pf.getConfigItem and pf:getConfigItem("FangChenMi")) or 0

	local tempStrList = {}
	if onlineTime >= 3 and onlineTime <= 5 then
		table.insert(tempStrList, TR("\t您已经累计在线超过3小时,现进入疲劳游戏时间,您的收益已减半,为了您的健康,请您下线休息,劳逸结合,健康游戏!"))
	elseif onlineTime > 5 then
		table.insert(tempStrList, TR("\t您已经累计在线超过5小时,现进入不健康游戏时间,为了您的健康,请您立即下线休息。如不下线,您的身体将受到损害,您的收益已降为零,直到您的累计下线时间满5小时后,才能恢复正常!"))
	end
	table.insert(tempStrList, TR("\t如果您是成年用户,遇到弹出身份认证页面,请您配合填写相关的认证信息,以便通过“未成年人防沉迷系统”!"))

	local tempY = self.mBgSize.height * 0.73
	for i, v in ipairs(tempStrList) do
		local tempLabel = ui.newLabel({
			text 		= v,
			font 		= _FONT_PANGWA,
			color 		= ColorList.ccBlack,
			size 		= 20,
			dimensions  = cc.size(self.mBgSize.width * 0.8, 0)
		})
		tempLabel:setAnchorPoint(cc.p(0.5, 1))
		tempLabel:setPosition(cc.p(self.mBgSize.width / 2, tempY))
		self.mBgSprite:addChild(tempLabel)

		tempY = tempY - tempLabel:getContentSize().height
	end

	local tempBtn = ui.newButton({
		normalImage = "c_8.png",
		text 		= TR("确 定"),
		clickAction = function ( ... )
			self:removeFromParent()
		end
	})
	tempBtn:setPosition(cc.p(self.mBgSize.width / 2, 110))
	self.mBgSprite:addChild(tempBtn)
end

return AntiAddictionLayer