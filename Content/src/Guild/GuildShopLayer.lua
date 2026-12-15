--[[
-- 文件名：GuildShopLayer.lua
-- 描述：公会商店界面
-- 创建人：xiaoxiang
-- 创建时间：2014.10.09
--]]

require("Config.GuildShopModel")

local PositionArrange = require("System.SystemLayer"):getPositionArrange()

--从服务器获得玩家公会商店的状态
local GuildShopBuyList = {}
--玩家的公会信息
local GuildInfo = {}

local TagEnum = {
    eHeroDebris = 1,
    ePropEquip = 2,
}

local GuildShopLayer = class("GuildShopLayer", function()
    local self
    self = require("Common.ModalColorLayer").new({
        bgImage = "c_25.jpg",
        title = TR("公会商店"),
        closeBtnImage = "c_15.png", 
        useBgAsParent = true,
        needDealMargin = false,
        showPlayerAttrs = {ResourcetypeSub.eContribution},       
        returnAction = function()
            --关闭按钮执行不同的操作
            self:removeFromParent()
        end
    })
    return self
end)

--从序号创建商店物品需要用到的界面组合，背景和按钮等
function GuildShopLayer:createShopItem(id)
    --找到配置文件中对应信息
    local info = GuildShopBuyList[id]  
    if not info then
        return nil
    end
    
    --创建背景图
    local bgSprite = ccui.ImageView:create("gh_4.png")
    --创建物品的cardnode
    local card = createCardNode({
        isTouch         = true,
        resourceTypeSub = info.TypeId, 
        modelId         = info.ModelId, 
        num             = info.Num, 
        cardShowAttrs   = {CardShowAttr.eNum, CardShowAttr.eName,CardShowAttr.eBorder}
    })
    bgSprite:addChild(card)
    card:setPosition(95,90)
    
    --找到cardnode的名字label
    local nameLabel = card.mShowAttrControl[CardShowAttr.eName].label
    nameLabel:setVisible(false)
        
    --创建新的道具名称
    local newNameLabel = ui.newLabel({
        text = nameLabel.mParams.text,
        size = 24,
        color = nameLabel.mParams.color,
        font = _FONT_BUTTON,
        outlineColor = ColorList.ccOutline,
        needOutLine = true,
    })
    newNameLabel:setPosition(150,120)
    newNameLabel:setAnchorPoint(cc.p(0,0.5))
    bgSprite:addChild(newNameLabel)
    
    --创建道具的价格
    local itemPriceLabel = ui.createLabelWithBg({
        bgFilename = GetPlayerAttrImage(ResourcetypeSub.eContribution),
        labelStr = tostring(info.NeedCoin),
        fontSize = 24,
        alignType = ui.TEXT_ALIGN_CENTER,
        color = cc.c3b(0x6c, 0x01, 0x01),
        offset = 50, 
        fontName = _FONT_DEFAULT,
    })
    itemPriceLabel:setPosition(cc.p(150, 80))
    itemPriceLabel:setAnchorPoint(cc.p(0,0.5))
    bgSprite:addChild(itemPriceLabel)
       
    local exchangeTimeLabel = nil
    --先判定总限购
    if info.TotalMaxNum > 0 then
        --需要总共可以购买的次数
        exchangeTimeLabel = ui.newLabel({
            text = TR("总共可兑换") .. (info.TotalMaxNum - info.BuyNum) .. TR("次"),
            size = 22,
            color = ColorList.ccBlack,
        })
        exchangeTimeLabel:setPosition(cc.p(150, 40))
        exchangeTimeLabel:setAnchorPoint(cc.p(0,0.5))
        bgSprite:addChild(exchangeTimeLabel)
    elseif info.PerMaxNum > 0 then
        --需要显示当前本日可以购买的次数
        exchangeTimeLabel = ui.newLabel({
            text = TR("今日可兑换") .. (info.PerMaxNum - info.BuyNum) .. TR("次"),
            size = 22,
            color = ColorList.ccBlack,
        })
        exchangeTimeLabel:setPosition(cc.p(150, 40))
        exchangeTimeLabel:setAnchorPoint(cc.p(0,0.5))
        bgSprite:addChild(exchangeTimeLabel)
    end
        
    --显示解锁商店等级
    local shopLv = (GuildInfo and GuildInfo.GuildBuildInfo and GuildInfo.GuildBuildInfo[2] and GuildInfo.GuildBuildInfo[2].Lv) or 1
    local openLvColor = (shopLv < info.NeedBuildingLv and ColorList.red or ColorList.green)
    local unlockLabel = ui.newLabel({
        text = string.format(TR("商店%s%d%s级开启"),openLvColor,info.NeedBuildingLv,ColorList.black),
        size = 22,
        color = ColorList.ccBlack,
    })
    unlockLabel:setPosition(cc.p(420, 35))
    bgSprite:addChild(unlockLabel)
    
    --创建购买按钮
    local available,text = self:isItemAvailable(GuildShopBuyList[id]) 

    local buyButton 
    buyButton = ui.newButton({
        text = TR("购买"),
        fontSize = 28,
        textColor = ColorList.ccWhite,
        outlineColor = ColorList.ccOutline,
        normalImage = available and "c_7.png" or "c_84.png",                           
        clickAction = function(parameters)
            self:purchase(GuildShopBuyList[id],function()
                    --一些需要修改的界面显示信息
                    if exchangeTimeLabel then
                        if info.TotalMaxNum > 0 then 
                            exchangeTimeLabel:setString(TR("总共可兑换") .. (info.TotalMaxNum - info.BuyNum) .. TR("次"))
                        elseif info.PerMaxNum > 0 then
                            exchangeTimeLabel:setString(TR("今日可兑换") .. (info.PerMaxNum - info.BuyNum) .. TR("次"))
                        end 
                    end
                    --刷新界面上的贡献信息
                    self:refreshPlayerAttrs()

                    --更新按钮如果不能购买显示为灰色
                    for k,v in pairs(self.btUpdateFunc) do
                        v()
                    end
                end)
        end
    })
    buyButton:setPosition(420,90)
    bgSprite:addChild(buyButton)

    --所有的按钮都需要更新显示
    if not self.btUpdateFunc then
        self.btUpdateFunc = {}
    end
    table.insert(self.btUpdateFunc,function( ... )
        -- body
        available,text = self:isItemAvailable(GuildShopBuyList[id])
        buyButton:loadTextureNormal(available and "c_7.png" or "c_84.png")
        buyButton:loadTexturePressed(available and "c_7.png" or "c_84.png")
    end)
    
    return bgSprite
end

--创建pageview底部的页面指示点
function GuildShopLayer:guidedPoint(pageView)
    --需要创建多少个点
    local pointCount = #pageView:getPages()
    --计算点的位置，获得每个点的宽度
    local pointWidth = ui.getImageSize("c_70.png").width
    local pointTotalWidth = pointWidth * pointCount 
    --空隙的大小 按照点的宽度比例计算
    local pointInterval = 0.4
    --加上空隙
    pointTotalWidth = pointTotalWidth + pointInterval * pointWidth * (pointCount - 1) 
    
    --计算出第一个点的位置
    local startX = self.mBgSize.width * 0.5 - pointTotalWidth * 0.5 + pointWidth * 0.5
    --开始创建点
    local pointVec = {}
    local arrange = PositionArrange:create(cc.p(startX,30),pointWidth * (1 + pointInterval),0,pointTotalWidth * 2,0)

    for i = 1,pointCount do
        local pointSprite = cc.Sprite:create("c_70.png")
        pointSprite:setPosition(arrange:arrange())
        self.mPageCursorNode:addChild(pointSprite)
        --放入点数组
        pointVec[i] =  pointSprite
    end

    --左右指示箭头
    local leftArrow,rightArrow = nil,nil

    leftArrow = cc.Sprite:create("c_29.png")
    leftArrow:setFlippedX(true) 
    leftArrow:setPosition(self.mBgSize.width * 0.02,self.mBgSize.height * 0.48)
    leftArrow:setVisible(false)
    self.mPageCursorNode:addChild(leftArrow)

    rightArrow = cc.Sprite:create("c_29.png")
    rightArrow:setPosition(self.mBgSize.width * 0.98,self.mBgSize.height * 0.48)
    self.mPageCursorNode:addChild(rightArrow)

    --创建指示当前位置的点
    local focusPoint = cc.Sprite:create("c_69.png")
    self.mPageCursorNode:addChild(focusPoint)

    if #pointVec == 0 then
        return
    end
    --选中当前页面
    focusPoint:setPosition(pointVec[pageView:getCurPageIndex() + 1]:getPosition())

    --添加事件函数
    pageView:addEventListener(function() 
        focusPoint:setPosition(pointVec[pageView:getCurPageIndex() + 1]:getPosition())
        if pageView:getCurPageIndex() == 0 then
            leftArrow:setVisible(false)
            rightArrow:setVisible(true)
        elseif pageView:getCurPageIndex() == #pageView:getPages() - 1 then
            leftArrow:setVisible(true)
            rightArrow:setVisible(false)
        else
            leftArrow:setVisible(true)
            rightArrow:setVisible(true)
        end
    end)
end 
 

function GuildShopLayer:ctor(params)
    --商店的背景框图
    local shopBg = cc.Sprite:create("gh_5.jpg")
    shopBg:setPosition(self.mBgSize.width * 0.5,self.mBgSize.height * 0.45)
    shopBg:setScaleY(0.95)
    self.mBgSprite:addChild(shopBg,5)

    self:groupGuildShopData()
    self:createSwitchTab()

    self.mPageView = ccui.PageView:create()
    self.mPageView:setContentSize(cc.size(1120,500))
    self.mPageView:setPosition(35,50)
    self.mPageView:setScale(0.95)
    self.mPageView:setCustomScrollThreshold(1095 / 7)
    self.mBgSprite:addChild(self.mPageView,5)

    -- 保存游标
    self.mPageCursorNode = ccui.Widget:create()
    self.mBgSprite:addChild(self.mPageCursorNode,5)

    self:requestServer("Guild","GetGuildInfo",function(response)                   
        if response and response.Status == 0 then
            local shopLv = (GuildInfo and GuildInfo.GuildBuildInfo and GuildInfo.GuildBuildInfo[2] and GuildInfo.GuildBuildInfo[2].Lv) or 1
             --需要显示商店的等级
            local shopLvLabel = ui.newLabel({
                text = "{f5c535}" .. TR("商店等级:") .. shopLv,
                size = 24,
                color = ColorList.ccGold,
                outlineColor = ColorList.ccOutline,
                outlineSize = 2,
                font = _FONT_BUTTON,
                needOutLine = true,
            })
            shopLvLabel:setPosition(self.mBgSize.width * 0.6,self.mBgSize.height * 0.95)
            self.mBgSprite:addChild(shopLvLabel)

            --获取玩家公会商店信息
            self:requestServer("Guild","GetGuildShopBuyList",function(listRes)
                if listRes and listRes.Status == 0 then
                    self:reloadPageView(TagEnum.eHeroDebris)
                end
            end)
        end
    end)
end

function GuildShopLayer:groupGuildShopData( ... )
    self.mGuildShopModel = {
        [TagEnum.eHeroDebris] = {},
        [TagEnum.ePropEquip]  = {},
    }

    for i,v in ipairs(GuildShopModel.items) do
        if v.typeID == ResourcetypeSub.eHeroDebris then
            table.insert(self.mGuildShopModel[TagEnum.eHeroDebris],v)
        else
            table.insert(self.mGuildShopModel[TagEnum.ePropEquip],v)
        end
    end

    for k,v in pairs(self.mGuildShopModel) do
        table.sort(v,function ( l,r )
            return l.order < r.order
        end)
    end
end

function GuildShopLayer:reloadPageView( tag,index )
    self.mPageView:removeAllPages()
    self.mPageCursorNode:removeAllChildren()
    self.btUpdateFunc = {}

    local pageData = self.mGuildShopModel[tag]

    local dataIdx,maxIdx = 1,table.maxn(pageData)
    while(pageData[dataIdx]) do
        local layout = ccui.Layout:create()       
        layout:setContentSize(cc.size(1120,500))
        self.mPageView:addPage(layout)

        --每个界面创建6个物品
        local arrange = PositionArrange:create(cc.p(270,420),580,-170,800,1120)

        for idx = 0,5 do
            local tempData = pageData[dataIdx]
            if not tempData then break end
        
            local item = self:createShopItem(tempData.ID)
            if not tolua.isnull(item) then
                item:setPosition(arrange:arrange())
                layout:addChild(item)
            end
            dataIdx = dataIdx + 1
        end
    end
    self:guidedPoint(self.mPageView)
end

function GuildShopLayer:createSwitchTab( ... )
    local tabList = {
        {
            text = TR("人物碎片"),
            tag  = TagEnum.eHeroDebris,
        },
        {
            text = TR("道具装备"),
            tag  = TagEnum.ePropEquip,
        },
    }

    local TabView = require("Common.TabView")
    local tabListNode = TabView.new({
        normalImage = "c_10.png",
        selectedImage = "c_9.png",
        disabledImage = "c_10.png",
        default = TagEnum.eHeroDebris,
        tabList = tabList,
        tabMargin = 10,       
        tabPosition = TabView.eTop,
        tabAlign = TabView.eLeft,  
        cellSize = cc.size(0,0), 

        changedHandler = function ( tag,index )
            if self.mPageView and next(GuildShopBuyList) then
                self:reloadPageView(tag,index)
            end
        end
    })
    tabListNode:setPosition(cc.p(30,530))
    self.mBgSprite:addChild(tabListNode)
end

--判断道具是否可以购买
function GuildShopLayer:isItemAvailable(itemInfo)
    local playerInfo = NetworkResData:getPlayerInfo(true)
    --玩家的贡献
    local contribution = playerInfo.Contribution
    --玩家的公会等级,商店建筑ID为2
    local guildLevel = (GuildInfo and GuildInfo.GuildBuildInfo and GuildInfo.GuildBuildInfo[2] and GuildInfo.GuildBuildInfo[2].Lv) or 1 
    
    
    --公会商店等级不足    
    if guildLevel < itemInfo.NeedBuildingLv then        
        return false,TR("需要商店等级Lv") .. itemInfo.NeedBuildingLv
    end      
    
    --玩家贡献判断是否足够   
    if contribution < itemInfo.NeedCoin then        
         return false, TR("贡献不足")
    end  
     
    --限购只会出现一种状况                              
    --每天的上限  
    if itemInfo.PerMaxNum > 0 and itemInfo.BuyNum >= itemInfo.PerMaxNum then                
         return false, TR("今日商品已售完")
    elseif itemInfo.TotalMaxNum > 0 and itemInfo.BuyNum >= itemInfo.TotalMaxNum then     
         return false, TR("全部商品已售完") 
    end          
          
    return true        
end

--购买道具
function  GuildShopLayer:purchase(itemInfo,addCall)       
    local available,text = self:isItemAvailable(itemInfo)    
    if available then
        --需要检查下背包
        if not checkBagSpace() then
            return
        end

        --通过筛选进行购买操作
        self:requestServer("Guild","GuildShopBuy",function(response)
             if response.Status == 0 then
                --购买成功后需要修改本地购买数量的信息
                itemInfo.BuyNum = itemInfo.BuyNum + 1
                --需要修改界面上的显示信息
                local result = addCall and addCall()
             end
         end,{itemInfo.Id,1})
    else
        ui.showFlashView({parent = self, text = text})
    end 
end


--请求服务器购买道具
function GuildShopLayer:requestServer(module,method,callBack,arg)
	local localCallBack = {
	   ["Guild"] = {
	       ["GetGuildShopBuyList"] = {
               ["callBack"] = function(response)
                   --获取玩家的公会商店信息
	           	   if response and response.Status == 0 then
                        local raw = response.Value and response.Value.GuildShopInfo or {}
                        GuildShopBuyList = {}
                        for k, v in pairs(raw) do
                            local numKey = tonumber(k)
                            GuildShopBuyList[numKey or k] = v
                        end
	           	   end
	           end
	       },
	       ["GuildShopBuy"] = {
               ["callBack"] = function(response)
                    --玩家请求购买物品
                    if response and response.Status == 0 then
                        ui.showFlashView({parent = self,text = TR("购买成功!")})
                    end
               end
           },    	          
           ["GetGuildInfo"] = {
               ["callBack"] = function(response)
                    --获取玩家的公会信息
                    if response and response.Status == 0 then
                        GuildInfo = response.Value   
                    end
               end
           },                 
	   },
	}
    LoadingWait:begin(self)
    HttpRequest(module, method, arg or {}, 
        function(response)
            LoadingWait:ends()
            if not response then
                return
            end
            localCallBack[module][method].callBack(response)
            local result = callBack and callBack(response)
        end  
    )
end

return GuildShopLayer
