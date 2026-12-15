--[[
    文件名: VipEmailLayer.lua
    描述：贵宾邮件
    创建人：yuechunlin
    创建时间：2016.11.10
-- ]]

local VipEmailLayer = class("VipEmailLayer",function ( ... )
	local layer = CCLayerExtend.extend(require("Common.ModalColorLayer").new({               
        bgImage = "gb_4.png",
        closeBtnImage = "gb_1.png",
        onCloseCallback = function ( layer )      
			local scaleAction = cc.ScaleTo:create(0.1,1.2)
    		local fadeAction = cc.FadeTo:create(0.1,0)
		
    		layer:runAction(fadeAction)
    		layer:runAction(cc.Sequence:create(scaleAction,cc.CallFunc:create(function()layer:removeFromParent()end)))
        end
    }))
	layer:setOpacity(0)
    layer:setScale(1.2)

    local scaleAction = cc.ScaleTo:create(0.1,1.0)
    local fadeAction = cc.FadeTo:create(0.1,180)

    layer:runAction(fadeAction)
    layer:runAction(scaleAction)

    return layer
end)

function VipEmailLayer:ctor( ... )
	self.mQQStr = "800103310"
	self:createUI()
end

function VipEmailLayer:createUI( ... )
	local tempLabel = ui.newLabel({
		text  	   = TR("主人,你已经升级成尊贵用户,加入专属美女客服QQ享受终身会员服务"),
		color 	   = ColorList.ccBlack,
		size  	   = 15,
		font       = _FONT_PANGWA,
		dimensions = cc.size(230,0)
	})
	tempLabel:setPosition(cc.p(150,365))
	self.mBgSprite:addChild(tempLabel)

	local tempSprite = ui.newSprite("gb_5.png")
	tempSprite:setPosition(cc.p(150,237))
	self.mBgSprite:addChild(tempSprite)

	tempLabel = ui.newLabel({
		text  	   = string.format(TR("%s美女客服QQ:"),"#6c2308"),
		size  	   = 18,
		font       = _FONT_PANGWA,
	})
	tempLabel:setAnchorPoint(cc.p(0,0.5))
	tempLabel:setPosition(cc.p(40,125))
	self.mBgSprite:addChild(tempLabel)

	tempLabel = ui.newLabel({
		text  	   = "#50bb00"..self.mQQStr,
		size  	   = 20,
		font       = _FONT_PANGWA,
	})
	tempLabel:setAnchorPoint(cc.p(0,0.5))
	tempLabel:setPosition(cc.p(40,105))
	self.mBgSprite:addChild(tempLabel)

	local copyBtn = ui.newButton({
		normalImage = "c_8.png",
		text        = TR("点击复制"),
		scale       = 0.7,
		clickAction = function ( ... )
			IPlatform:getInstance():copyWords(self.mQQStr)
			ui.showFlashView({parent = self,text = TR("复制成功")})
		end
	})
	copyBtn:setPosition(cc.p(220,115))
	self.mBgSprite:addChild(copyBtn)

	tempLabel = ui.newLabel({
		text  	   = TR("如不方便,请留下QQ,我们将第一时间联系你~~"),
		size  	   = 14,
		font       = _FONT_PANGWA,
		color      = cc.c3b(60,35,8),
		dimensions = cc.size(220,0)
	})
	tempLabel:setAnchorPoint(cc.p(0,0.5))
	tempLabel:setPosition(cc.p(40,75))
	self.mBgSprite:addChild(tempLabel)

	local qqEditBox = ui.newEditBox({
        image = "gb_3.png",
        size = cc.size(104, 39),
        fontSize = 18,
        fontColor = ColorList.ccGreen,
    })
    qqEditBox:setPosition(cc.p(95,35))
	qqEditBox:setPlaceholderFont(_FONT_HELVETICA, 34)
    qqEditBox:setPlaceHolder(TR("输入qq"))
    self.mBgSprite:addChild(qqEditBox)

    local commitBtn = ui.newButton({
    	normalImage = "dwdh_14.png",
    	text 		= TR("提 交"),
    	fontSize    = 20,
    	scale       = 0.8,
    	clickAction = function ( ... )
    		local qq = string.trim(qqEditBox:getText())
    		if #qq > 0 then
    			self:requestCommitQQ(qq)
    		else
    			ui.showFlashView({parent = self,text = TR("请输入qq号!")})
    		end
    	end
    })
    commitBtn:setPosition(cc.p(220,38))
    self.mBgSprite:addChild(commitBtn)

	local tempSprite = ui.newSprite("gb_2.png")
	tempSprite:setPosition(cc.p(446,360))
	self.mBgSprite:addChild(tempSprite)

	tempLabel = ui.newLabel({
		text  = TR("1.专属通道"),
		color = ColorList.ccGold,
		size  = 16,
		font  = _FONT_PANGWA,
	})
	tempLabel:setAnchorPoint(cc.p(0,0.5))
	tempLabel:setPosition(cc.p(310,323))
	self.mBgSprite:addChild(tempLabel)

	tempLabel = ui.newLabel({
		text  = TR("这里有贴心的美女客服服务哦~"),
		color = ColorList.ccWhite,
		size  = 16,
		font  = _FONT_PANGWA,
	})
	tempLabel:setAnchorPoint(cc.p(0,0.5))
	tempLabel:setPosition(cc.p(310,300))
	self.mBgSprite:addChild(tempLabel)

	tempLabel = ui.newLabel({
		text  = TR("2.优先权"),
		color = ColorList.ccGold,
		size  = 16,
		font  = _FONT_PANGWA,
	})
	tempLabel:setAnchorPoint(cc.p(0,0.5))
	tempLabel:setPosition(cc.p(310,268))
	self.mBgSprite:addChild(tempLabel)

	tempLabel = ui.newLabel({
		text  = TR("不管什么活动都能第一时间知晓呢~"),
		color = ColorList.ccWhite,
		size  = 16,
		font  = _FONT_PANGWA,
	})
	tempLabel:setAnchorPoint(cc.p(0,0.5))
	tempLabel:setPosition(cc.p(310,245))
	self.mBgSprite:addChild(tempLabel)

	tempLabel = ui.newLabel({
		text  = TR("3.福利"),
		color = ColorList.ccGold,
		size  = 16,
		font  = _FONT_PANGWA,
	})
	tempLabel:setAnchorPoint(cc.p(0,0.5))
	tempLabel:setPosition(cc.p(310,203))
	self.mBgSprite:addChild(tempLabel)

	tempLabel = ui.newLabel({
		text  = TR("还有随时可以领的专属礼包和充值返利~"),
		color = ColorList.ccWhite,
		size  = 16,
		font  = _FONT_PANGWA,
	})
	tempLabel:setAnchorPoint(cc.p(0,0.5))
	tempLabel:setPosition(cc.p(310,180))
	self.mBgSprite:addChild(tempLabel)

	tempLabel = ui.newLabel({
		text  = TR("4.终身制度"),
		color = ColorList.ccGold,
		size  = 16,
		font  = _FONT_PANGWA,
	})
	tempLabel:setAnchorPoint(cc.p(0,0.5))
	tempLabel:setPosition(cc.p(310,138))
	self.mBgSprite:addChild(tempLabel)

	tempLabel = ui.newLabel({
		text  = TR("终身享受!"),
		color = ColorList.ccWhite,
		size  = 16,
		font  = _FONT_PANGWA,
	})
	tempLabel:setAnchorPoint(cc.p(0,0.5))
	tempLabel:setPosition(cc.p(310,115))
	self.mBgSprite:addChild(tempLabel)

	tempLabel = ui.newLabel({
		text  		= TR("联系美女客服,验证填写信息:角色名,服务器,充值金额,验证成功后,就可享受终身享受专属贵宾服务。"),
		color 		= ColorList.ccBlack,
		size  		= 16,
		font  		= _FONT_PANGWA,
		dimensions  = cc.size(315,0)
	})
	tempLabel:setAnchorPoint(cc.p(0.5,1))
	tempLabel:setPosition(cc.p(446,82))
	self.mBgSprite:addChild(tempLabel)
end

function VipEmailLayer:requestCommitQQ( qq )
	LoadingWait:begin(self)
    HttpRequest("Svip","CommitQQ",{qq},function(result)
            LoadingWait:ends()
            if result.Status == 0 then
                ui.showFlashView({parent = self,text = TR("提交成功,美女客服会尽快给你联系!")})
            end
        end
    )
end

return VipEmailLayer