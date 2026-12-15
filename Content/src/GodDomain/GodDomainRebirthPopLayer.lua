--[[
	文件名: GodDomainRebirthPopLayer.lua
	描述: 神域争霸复活页面
	创建人: yuechunlin
	创建时间: 2017.01.09
--]]

local GodDomainRebirthPopLayer = class("GodDomainRebirthPopLayer", function(params)
    return CCLayerExtend.extend(require("Common.ModalColorLayer").new({
        bgImage 	  = "c_43.png",
        closeBtnImage = "",
        title 		  = TR("要复活吗？"),
    }))
end)

function GodDomainRebirthPopLayer:ctor()
	self:setUI()
end

function GodDomainRebirthPopLayer:setUI()
	-- 倒计时
	self.mRemainTimeLabel = ui.newLabel({
		text        = string.format(TR("#F5F5F5复活倒计时: #8EF20D%s#F5F5F5秒"), GodDomainHelper.rebirthTime),
		font 		= _FONT_PANGWA,
		needOutLine = true,
		size 		= 30,
	})
	self.mRemainTimeLabel:setPosition(cc.p(self.mBgSize.width * 0.5,self.mBgSize.height * 0.65))
	self.mBgSprite:addChild(self.mRemainTimeLabel)

	-- 定时器
	schedule(self.mBgSprite, function ( ... )
		self:upTime()
	end, 1.0)

	-- 立即复活
	self.mResurgenceBtn = ui.newButton({
		normalImage 	= "c_76.png",
        text 	    	= TR("立即复活"),
        clickAction 	= function()
		    LoadingWait:begin(self)
    		HttpRequest("GodDomainTeam", "Relive", {}, function( retVal )
        		LoadingWait:ends()
        		if retVal and retVal.Status == 0 then
        			self.mResurgenceBtn:setTouchEnabled(false)

		        	GodDomainHelper:rebirth()

		        	ui.showFlashView({text = TR("复活成功")})
		        end
		    end)
        end
    })
    self.mResurgenceBtn:setPosition(cc.p(self.mBgSize.width / 2, 140))
    self.mBgSprite:addChild(self.mResurgenceBtn)

	-- 需要元宝
	local needResource = AnalysisStrResList(GoddomainConfig.items[1].resurrectNeedResource)
	local needNum  = needResource[1].count
	local needType = needResource[1].resourcetypeSub
	local needModelId = needResource[1].modelId

	-- "立即复活消耗:%s{%s}"
	local costLabel = ui.newLabel({
		text        = string.format(TR("#F5F5F5消耗{%s}:#F6D908%s"), getDaibiImage(needType, needModelId), tostring(needNum)),
		font 		= _FONT_PANGWA,
		needOutLine = true,
		size 		= 30,
	})
	costLabel:setPosition(cc.p(self.mBgSize.width / 2, self.mBgSize.height * 0.45))
	self.mBgSprite:addChild(costLabel)
end

function GodDomainRebirthPopLayer:upTime()
	if self.mRemainTimeLabel then
		self.mRemainTimeLabel:setString(string.format(TR("#F5F5F5复活倒计时: #8EF20D%s#F5F5F5秒"), GodDomainHelper.rebirthTime))
	end

	if GodDomainHelper.rebirthTime <= 0 then
		self.mResurgenceBtn:setTouchEnabled(false)
	end
end

return GodDomainRebirthPopLayer