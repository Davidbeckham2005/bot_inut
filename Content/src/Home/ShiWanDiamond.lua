--[[
	文件名:ShiWanDiamond
	描述：十万钻石
	作者:杨东霖
	时间:2016.9.21
]]

local ShiWanDiamond = class("ShiWanDiamond",function( ... )
	return require("Common.ModalColorLayer").new{
        bgImage = "c_36.png",
        title   = TR("百万钻石"),
        onCloseCallback = function(self)
            self:removeFromParent()
        end,
    }
end)

function ShiWanDiamond:ctor( ... )
	 self:requestBaseInfo(function ( retVal )
        self:createUI(retVal)
    end)	
end

function ShiWanDiamond:createUI( retVal )
	local tempSprite = ui.newSprite("swzs_2.png")
	tempSprite:setPosition(cc.p(self.mBgSize.width * 0.502,self.mBgSize.height * 0.44))
	self.mBgSprite:addChild(tempSprite)



	local pic = ui.newSprite("swzs_1.png")
	pic:setPosition(cc.p(250,465))
	self.mBgSprite:addChild(pic)

	local tempLabel = ui.newLabel({
		text = string.format(TR("累计登录:%d天"),retVal.LoginDays or 0),
		size = 24,
		font = _FONT_PANGWA,
		needOutLine = true,
	})
	tempLabel:setPosition(cc.p(250,410))
	self.mBgSprite:addChild(tempLabel)

	local listView = ccui.ListView:create()
    listView:setDirection(ccui.ScrollViewDir.vertical)
    listView:setBounceEnabled(true)
    listView:setContentSize(cc.size(595, 460))
    listView:setPosition(cc.p(440, 50))
    listView:setItemsMargin(5)
    self.mBgSprite:addChild(listView)

    local function cellForListView( data, index )
    	local layout = ccui.Layout:create()
        layout:setContentSize(cc.size(591,118))

        local itemBgSprite = nil
        local cellBgList = {"jd_9.png", "jd_10.png", "jd_11.png"}
		--添加背景
        dump(index)
		if index % 4 == 1 then
			if cellBgList[1] then
				itemBgSprite = ccui.Scale9Sprite:create(cellBgList[1])
				itemBgSprite:setPreferredSize(cc.size(600,120))
				itemBgSprite:setPosition(cc.p(591/2,118/2))
				layout:addChild(itemBgSprite)
			end
        elseif index % 4 == 2 then
            if cellBgList[2] then
                itemBgSprite = ccui.Scale9Sprite:create(cellBgList[2])
                itemBgSprite:setPreferredSize(cc.size(600,120))
                itemBgSprite:setPosition(cc.p(591/2,118/2))
                layout:addChild(itemBgSprite)
            end 
        elseif index % 4 == 3 then
            if cellBgList[3] then
                itemBgSprite = ccui.Scale9Sprite:create(cellBgList[3])
                itemBgSprite:setPreferredSize(cc.size(600,120))
                itemBgSprite:setPosition(cc.p(591/2,118/2))
                layout:addChild(itemBgSprite)
            end  
		elseif index % 4 == 0 then
			itemBgSprite = ccui.Scale9Sprite:create("c_81.png")
			itemBgSprite:setPreferredSize(cc.size(591,118))
			itemBgSprite:setPosition(cc.p(591/2,118/2))
			layout:addChild(itemBgSprite)
			
		end
        if ShiwanyuanbaoRelation.items[data.Days].description ~= "" then
            --添加免费到Vip
            local spBg1 = ui.newSprite("xshd_92.png")
            spBg1:setFlippedX(true)
            spBg1:setPosition(cc.p(545,78))
            spBg1:setScale(0.91)
            layout:addChild(spBg1)

            local labelInfo = ui.newLabel{
                text        = string.format(TR("%s"),ShiwanyuanbaoRelation.items[data.Days].description),
                size        = 16,
                color       = ColorList.ccWhite,  
                font        = _FONT_PANGWA,
                needOutLine = true,
            }
            labelInfo:setRotation(45)
            labelInfo:setPosition(cc.p(550,88))
            layout:addChild(labelInfo)
        end
        
        local tempLabel = ui.newLabel({
        	text = string.format(TR("登录%d天"),data.Days),
        	size = 24,
        	color = ColorList.ccBlack,
        })
        tempLabel:setAnchorPoint(cc.p(0,0.5))
        tempLabel:setPosition(cc.p(45,59))
        layout:addChild(tempLabel)

        if ShiwanyuanbaoRelation.items[data.Days].getVipExp > 0 then
            local vipExpCard = createCardNode({
                resourceTypeSub =  ResourcetypeSub.eVIPEXP,
                modelId         = 0,
                num             = ShiwanyuanbaoRelation.items[data.Days].getVipExp, 
                cardShowAttrs   = {CardShowAttr.eBorder,CardShowAttr.eNum},
                isTouch         = true, --是否可点击
            })
            vipExpCard:setScale(0.8)
            vipExpCard:setPosition(cc.p(240,59))
            layout:addChild(vipExpCard)
        end

        local diamondCard = createCardNode({
        	resourceTypeSub =  ResourcetypeSub.eDiamond,
            modelId         = 0,
            num             = ShiwanyuanbaoRelation.items[data.Days].getDimonds, 
            cardShowAttrs   = {CardShowAttr.eBorder,CardShowAttr.eNum},
            isTouch         = true, --是否可点击
        })
        diamondCard:setScale(0.8)
        diamondCard:setPosition(cc.p(325,59))
        layout:addChild(diamondCard)

        local function getBtnInfo( status )
            local imgStr = (data.Status ~= 1 and "c_183.png" or "c_8.png")
            local textStr = TR("领取")
            if status == 0 then
                textStr = TR("领取")
            elseif status == 2 then
                textStr = TR("已领")
            end
            return {[1] = imgStr,[2] = textStr}
        end

        local btnInfo = getBtnInfo(data.Status)
        local getBtn = ui.newButton({
        	normalImage = btnInfo[1],
        	text        = btnInfo[2],
        	clickAction = function ( pSender )
                if data.Status == 2 then
                    ui.showFlashView({text = TR("你已经领取了奖励哦")})
                elseif data.Status == 0 then
                    ui.showFlashView({text = TR("你还不能领取奖励哦")})
                else
                    self:requestGetReward(data.Days,function ( ... )
                        data.Status = 2
                        self._reload_data()
                    end)
                end
        	end
        })
        getBtn:setPosition(cc.p(465,59))
        layout:addChild(getBtn)

        if data.Status == 1 then
            local effect = ui.newEffect{
                parent          = getBtn,
                effectName      = "effect_ui_shouchong",
                position        = cc.p(getBtn:getContentSize().width * 0.5, getBtn:getContentSize().height * 0.5 + 1),
                loop            = true,
                endRelease      = false,
            }
            effect:setScale(0.55,0.75)
        end

        return layout
    end

    local function reloadData( )
        dump(retVal.SwDiamondInfo)
        table.sort( retVal.SwDiamondInfo, function ( left,right )
            if left.Status ~= right.Status then
                if left.Status == 1 or right.Status == 1 then
                    return left.Status == 1
                else
                    return left.Status < right.Status
                end
            else
                return left.Days < right.Days
            end
        end)

        if not tolua.isnull(listView) then
            listView:removeAllItems()
            --listView:getInnerContainer():setPosition(cc.p(0,0))
        end

        for k,v in pairs(retVal.SwDiamondInfo or {}) do
            local item = cellForListView(v,k)
            if not tolua.isnull(item) then
                listView:pushBackCustomItem(item)
            end
        end
    end

    self._reload_data = reloadData

    reloadData()
end

-- 请求基本信息
function ShiWanDiamond:requestBaseInfo( callback )
	LoadingWait:begin(self)
    HttpRequest("Swdiamonds", "GetSwdiamondInfo", {}, function(retVal)
        LoadingWait:ends()
        if retVal and retVal.Status == 0 then
            if callback then
            	callback(retVal.Value)
            end
        end
    end)
end

--请求领取奖励
function ShiWanDiamond:requestGetReward( days,callback )
	LoadingWait:begin(self)
    HttpRequest("Swdiamonds", "GetSwdiamondReward", {days}, function(retVal)
        LoadingWait:ends()
        if retVal and retVal.Status == 0 then
            if callback then
            	callback(retVal.Value)
            end
            ShowRewardGoods(retVal.Value.BaseGameResource)
        end
    end)
end

return ShiWanDiamond