--[[
	文件名:LiQuanLayer.Lua
	描述:礼券界面
	创建人:ydl
	创建时间:2016.5.24

]]

local LiQuanLayer = class("LiQuanLayer",function ( )
	 return require("Common.ModalColorLayer").new({
     	color4B = cc.c4b(0, 0, 0, 180),
        title = TR("礼券"),
        bgImage = "c_64.png",
        closeBtnImage = "c_15.png",
    })
end)
function LiQuanLayer:ctor()
	--礼券列表
	self.liJuan = {}
	self:createLiQuanOnce()
end

function LiQuanLayer:createLiQuanOnce()
	local cnt1,cnt2,cnt3=0,0,0
	--获取道具列表
    local propsList = NetworkResData:getPropsList(true) --所有得dao
    for i,v in ipairs(propsList) do
    	--普通代金券
    	if math.floor(v.GoodsModelId / 10000) == ResourcetypeSub.eBaseVoucher then
    		table.insert(self.liJuan,v)
    	--高级代金券	
    	elseif 	math.floor(v.GoodsModelId / 10000) == ResourcetypeSub.eAdvancedVoucher then
    	    table.insert(self.liJuan,v)
    	--尊贵代金券	
    	elseif  math.floor(v.GoodsModelId / 10000) == ResourcetypeSub.eEnjoyableVoucher then
    		table.insert(self.liJuan,v)
    	end
    end

    table.sort(self.liJuan,function(n1,n2)
        return n1.Status and n2.Status and  n1.Status < n2.Status
    end)

    local tempListView = ccui.ListView:create()
    tempListView:setContentSize(cc.size(500, 500))
    tempListView:setPosition(cc.p(80, 45))
    tempListView:setDirection(ccui.ScrollViewDir.vertical)
    tempListView:setTouchEnabled(true)
    tempListView:setBounceEnabled(true)
    self.mBgSprite:addChild(tempListView)

    if #self.liJuan > 0 then
        for index, item in pairs(self.liJuan) do
            local cellSize = cc.size(500,150)
            local cell = ccui.Layout:create()
            cell:setContentSize(cellSize)
            self:createTaskItem(tempListView,item, cc.size(500,150), cell)
            tempListView:pushBackCustomItem(cell)
        end
    else
        local emptyTitle = ui.newLabel{
            text    = TR("暂无礼券"),
            size    = 48,
            color   = ColorList.ccBlack,
        }
        emptyTitle:setPosition(cc.p(320,300))
        self.mBgSprite:addChild(emptyTitle)
    end
end

function LiQuanLayer:createTaskItem(listview, liJuan, size, item)
    local posX
    local posY

	--添加背景
	local bgSprite = cc.Sprite:create("c_81.png")
	bgSprite:setScaleX(500 / 924)
	bgSprite:setScaleY(150 / 184)
    bgSprite:setPosition(size.width / 2, size.height / 2)
    item:addChild(bgSprite)

    local resouceType = math.floor(liJuan.GoodsModelId / 10000)

    local function removeLiQuanItem( ... )
        listview:removeItem(listview:getIndex(item))

        if listview:getChildrenCount() == 0 then
            local emptyTitle = ui.newLabel{
                text    = TR("暂无礼券"),
                size    = 48,
                color   = ColorList.ccBlack,
            }
            emptyTitle:setPosition(cc.p(320,300))
            self.mBgSprite:addChild(emptyTitle)
        end
    end
    
    local card = require("Common.CardNode").new({
        isBigCard       = false,
        isTouchEnabled  = true,
        onClickCallback = function ( ... )
            if liJuan.Status == 1 or liJuan.Status == 2 then
                local layer = require("System.LiQuanInfoLayer").new(liJuan, true, function ( ... )
                    removeLiQuanItem()
                end)
                self:addChild(layer)
            end
        end
    })
    card:setGoods(liJuan,{CardShowAttr.eBorder, CardShowAttr.eNum})
    card:setPosition(size.width / 8, size.height / 2)
    item:addChild(card)

    local decText,btnText,callFunc  = 0,nil,nil,nil
    if liJuan.Status == 0 then
        -- 表示可以使用
        decText = string.format(TR("使用后相当于代充%s"),liJuan.GoodsVoucherConfig.VoucherLimit)
        btnText = TR("使用")
        callFunc = function ()
            
            LoadingWait:begin(self)
            HttpRequest("Goods", "GoodsUse",{liJuan.Id, liJuan.GoodsModelId, liJuan.Num},
            function(result)
                LoadingWait:ends()
                if result and result.Status == 0 then
                    if table.nums(result.Value.BaseGetGameResourceList[1] or {}) > 0 then
                        -- 显示
                        local messageBoxLayer = require("Common.MessageBoxLayer").new({
                            bgImage         = "c_43.png",
                            closeBtnImage   = "c_15.png",
                            title           = title or TR("奖励"),
                            middleBtnTitle  = TR("确定"),
                        })
                        self:addChild(messageBoxLayer)
                        messageBoxLayer:showGetGameResoureList(result.Value.BaseGetGameResourceList)
                    else
                        ui.showFlashView{parent = self, text = TR("使用成功"),}
                    end
                    removeLiQuanItem()
                end
            end)
        end
    elseif liJuan.Status == 3 then
        --表示过期
        decText = TR("物品已过期，请出售")
        btnText = TR("出售")
        callFunc = function ()
            LoadingWait:begin(self)
            HttpRequest("Goods", "GoodsSell",{liJuan.Id, liJuan.GoodsModelId, liJuan.Num},
            function(result)
                LoadingWait:ends()
                if result and result.Status == 0 then
                    ui.showFlashView{parent = self, text = TR("出售成功"),}
                    removeLiQuanItem()
                end
            end)
        end
    elseif liJuan.Status == 1 or liJuan.Status == 2 then
    --表示需要充值
        if liJuan.Status == 1 then
            decText = string.format(TR("再充值%s可以使用"),liJuan.GoodsVoucherConfig.UseVoucherLimit - NetworkResData:getTodayChargeMoney())
            btnText = TR("使用")
        else
            --表示今天不可以使用
            decText = TR("今日无法使用")
            btnText = TR("使用")
        end
        callFunc = function ()
            local layer = require("System.LiQuanInfoLayer").new(liJuan, true, function ( ... )
                removeLiQuanItem()
            end)   
            self:addChild(layer)
        end
    elseif liJuan.Status == 2 then
--        --表示今天不可以使用
--        decText = TR("今日无法使用,明日再来")
--        btnText = TR("使用")
--        callFunc = function ()
--            ui.showFlashView({
--                parent = self,
--                image = nil,
--                text = TR("今日无法使用,明日再来")
--            })
--        end
    end

    --添加描述
    local dec = ui.newLabel{
    		text    = decText,
        	size    = 24,
        	color   = ColorList.ccBlack,
    	}
    dec:setPosition(size.width / 2 - 20, size.height / 2)
    item:addChild(dec)

    --添加按钮
    local btn = ui.newButton{
    	normalImage = "c_7.png",
        text        = btnText ,
        position    = cc.p(size.width - 80, size.height / 2),
        clickAction = callFunc,
	}
	btn:setScale(0.9)
	item:addChild(btn)
end

return LiQuanLayer