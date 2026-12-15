--[[
    文件名: RandomRedBagLayer.lua
    描述：跨服红包
    创建人：yuechunlin
    创建时间：2016.05.25
-- ]]

local RandomRedBagLayer = class("RandomRedBagLayer",function ( ... )
	local layer = CCLayerExtend.extend(require("Common.ModalColorLayer").new({               
        bgImage = "c_43.png",
        closeBtnImage = "c_15.png",
        title = TR("跨服红包"),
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

function RandomRedBagLayer:ctor( ... )
	self.mData = nil

	self:createUI()
	--初始化红包信息
	
	self:requestRedBagInfo()
end

-- 创建红包UI
function RandomRedBagLayer:createUI(  )
	local groupName = {
		[1] = TR("杀殿粉丝"),
		[2] = TR("犬迷部落"),
		[3] = TR("奈落联盟"),
		[4] = TR("桔梗大大"),
	}

	local descText = {
		[1] = TR("勇夺{06FF00}\"天照王者\"{FFFFFF}称号!"),
		[2] = TR("夺得{06FF00}第二名{FFFFFF}!"),
		[4] = TR("闯入{06FF00}四强{FFFFFF}!"),
		[8] = TR("闯入{06FF00}八强{FFFFFF}!"),
		[16] = TR("闯入{06FF00}十六强{FFFFFF}!"),
		[32] = TR("闯入{06FF00}三十二强{FFFFFF}!"),
	}

	local rankText = {
		[1] = TR("冠军"),
		[2] = TR("亚军"),
		[4] = TR("四强"),
		[8] = TR("八强"),
		[16] = TR("十六强"),
		[32] = TR("三十二强"),
	}

	local text = TR("恭喜{06FF00}%s{FFFFFF}服的殿下们!\n{06FF00}%s{FFFFFF}在本届全区争霸赛【{06FF00}%s组{FFFFFF}】中%s,为本服赢得了{06FF00}%d{FFFFFF}钻石的【{06FF00}%s红包{FFFFFF}】!\n")
	local descLabel = ui.newLabel({
		text 		= "",
		size 		= 20,
		font 		= _FONT_PANGWA,
		needOutLine = true,
		valign 		= ui.TEXT_VALIGN_TOP,
		dimensions 	= cc.size(420,200),
	})
	descLabel:setVisible(false)
	descLabel:setAnchorPoint(cc.p(0.5,1))
	descLabel:setPosition(cc.p(self.mBgSize.width / 2,400))
	self.mBgSprite:addChild(descLabel)

	local reciveButton = ui.newButton({
		normalImage = "kfpw2_12.png",
        clickAction = function()
        	if table.nums(self.mData) <= 0 then
        		ui.showFlashView({parent = self,text = TR("暂无可以领取的红包!")})
        		return
        	end
           	self:requestReciveRedBag()
        end
	})
	reciveButton:setPosition(cc.p(self.mBgSize.width * 0.5,190))
	self.mBgSprite:addChild(reciveButton)

	local tempLabel = ui.newLabel({
		text = TR("先到先得,点击领取~"),
		size = 20,
		needOutLine = true,
		font = _FONT_PANGWA,
	})
	tempLabel:setPosition(cc.p(self.mBgSize.width * 0.5,120))
	self.mBgSprite:addChild(tempLabel)

	local redBagNumLabel = ui.newLabel({
		text = 10000,
		color = ColorList.ccGreen,
		size = 22,
		font = _FONT_PANGWA,
		needOutLine = true,
	})
	redBagNumLabel:setVisible(false)
	redBagNumLabel:setPosition(cc.p(reciveButton:getContentSize().width * 0.8,reciveButton:getContentSize().height * 0.3))
	reciveButton:addChild(redBagNumLabel)

	self._refresh_red_bag_info = function ( data )
		if not data then
			descLabel:setString(TR("你的手太慢了,跨服红包已经被抢完了哦!"))
			descLabel:setVisible(true) 
			redBagNumLabel:setVisible(false)
			return 
		end
		descLabel:setString(string.format(text,data.ServerName,data.PlayerName,groupName[data.GroupId],descText[data.Strong],data.TotalFund,rankText[data.Strong]))
		descLabel:setVisible(true)

		redBagNumLabel:setString(tostring(data.Num))
		redBagNumLabel:setVisible(true)
	end
end

-- 获取红包信息
function RandomRedBagLayer:requestRedBagInfo( ... )
	LoadingWait:begin(self)
    HttpRequest("RandomRedBag", "GetRandomRedBagInfo", {}, function( retVal )
        LoadingWait:ends()
        if retVal and retVal.Status == 0 then
            self.mData = retVal.Value.RandomRedBagList
            self._refresh_red_bag_info(self.mData[1])
        end
    end)
end

-- 领取红包
function RandomRedBagLayer:requestReciveRedBag( ... )
	LoadingWait:begin(self)
    HttpRequest("RandomRedBag", "ReceiveRandomRedBag", {self.mData[1].PlayerId}, function( retVal )
        LoadingWait:ends()
        if retVal and retVal.Status == 0 then
            table.remove(self.mData,1)
            self._refresh_red_bag_info(self.mData[1])
            ShowRewardGoods(retVal.Value.BaseGetGameResourceList)
        end
    end)
end

return RandomRedBagLayer