--[[
    文件名：WrestleExchangeLayer.lua
    描述：格斗大会兑换页面
    创建人：shuaixitao
    创建时间：2014.07.09
-- ]]

require("Config.GddhShopModel")

--如果没有排名服务器返回 1000000
local unAvailableRank = 1000000


local CardNode = require("Common.CardNode")

local WrestleExchangeLayer = class("WrestleExchangeLayer", function()
    return CCLayerExtend.extend(require("Common.ModalColorLayer").new({
--        color4B = cc.c4b(0, 0, 0, 128),
        bgImage = "c_37.png",      
        closeBtnImage = "c_15.png"}))
end)

function WrestleExchangeLayer:ctor(aGDDHCoin,HistortRank,onClose)

    self.onClose = onClose
  
    self.mParentLayer = self.mBgSprite
    self.mParentSize = self.mBgSprite:getContentSize()
    --背景上面的蓝色条
--[[    local blueBg = cc.Sprite:create("c_53.jpg")
    blueBg:setPosition(self.mParentSize.width * 0.5,self.mParentSize.height * 0.9)
    self.mBgSprite:addChild(blueBg)]]
    --蓝条上面的山
    --[[local mountain = cc.Sprite:create("c_73.png")
    mountain:setPosition(self.mParentSize.width * 0.5,self.mParentSize.height * 0.89)
    self.mBgSprite:addChild(mountain)
    --标题的背景图
    local titleBgSprite = cc.Sprite:create("c_20.png")
    titleBgSprite:setPosition(self.mParentSize.width * 0.5,self.mParentSize.height * 0.84)
    self.mBgSprite:addChild(titleBgSprite)
    --兑换的标题
    local titleLabel = ui.newLabel({
        text = TR("兑换"),
        x = self.mParentSize.width * 0.5,
        y = self.mParentSize.height * 0.86,
        color = ColorList.ccWhite,
        outlineColor = ColorList.ccOutline,
        outlineSize = 2,
        size = 30,
        font = _FONT_BUTTON,
        needOutLine = true,
    })
    self.mBgSprite:addChild(titleLabel)]]

    --背景图的高和宽
    local w,h = self.mBgSprite:getContentSize().width,self.mBgSprite:getContentSize().height

    --设置一下关闭按钮的位置
    self.mCloseButton:setPosition(w * 0.92,h * 0.9)


    self.mCellCount = 0
    ---玩家积分
    self.mGDDHCoin = aGDDHCoin or 0
    self.mGDDHCoin = NetworkResData:getPlayerAttr(ResourcetypeSub.eGDDHCoin)
    self.mShopGoodsList = {}

    --玩家排名
    self.HistortRank = HistortRank or unAvailableRank
    

    --self:setNodeEventEnabled(true)
    

--[[    local titleBkg = CCSprite:create("c_57.png")
    titleBkg:setPosition(cc.p(230, 472))
    self.mParentLayer:addChild(titleBkg)]]
    --
    local lableTitle = ui.createLabelWithBg({
        bgFilename = GetPlayerAttrImage(ResourcetypeSub.eGDDHCoin),
        labelStr = TR("当前:"),
        fontSize = 24,
        alignType = ui.TEXT_ALIGN_CENTER,
        color = ColorList.ccBlack,
        offset = -55,
        fontName = _FONT_DEFAULT,
      
    })
    lableTitle:setPosition(cc.p(w * 0.45, h * 0.81))
    self.mParentLayer:addChild(lableTitle)

    self.mLabelWrestlePoints = ui.createLabelWithBg({
        labelStr = "0",
        bgFilename = "c_63.png",
        fontSize = 24,    
        fontName = _FONT_DEFAULT,
        color = ColorList.ccWhite,
        alignType = cc.TEXT_ALIGNMENT_CENTER,  
        needShadow = true,      
    })
    self.mLabelWrestlePoints:setPosition(w * 0.55, h * 0.81)
    self.mParentLayer:addChild(self.mLabelWrestlePoints)
    --self:createTableView()

    local rank = HistortRank == unAvailableRank and 0 or HistortRank
    self.mRankLabel = ui.newLabel({
            text = TR("赛季最高排名 ") .. rank,
            fontSize = 24,
            color = ColorList.ccBlack,
        })
    self.mRankLabel:setPosition(w * 0.75, h * 0.81)
    self.mParentLayer:addChild(self.mRankLabel)
   
    --创建2个按钮
    local title = {TR("奖励兑换"),TR("排名兑换")}
    local position = {cc.p(w * 0.15,h * 0.81),cc.p(w * 0.29,h * 0.81)}


    for k,v in pairs(title) do
        local bt
        bt = ui.newButton({
            normalImage = "c_10.png",
            lightedImage = "c_9.png",
            text = v,
            textColor = ColorList.ccWhite,
            outlineColor = ColorList.ccOutline,
            outlineSize = 2,
            position = position[k],
            titlePosRateY = 0.4,
            fontSize = 26,
            clickAction = function()
                if self.curBt == bt then
                    return
                else
                   bt:getExtendNode2():stopAllActions()
                   bt:getRendererClicked():setVisible(true)
                   bt:getRendererClicked():setScale(1.1)
                   bt:setHighlighted(true)
                   --bt:setEnabled(false)
                   local result = self.curBt and self.curBt:setHighlighted(false)
                   --result = self.curBt and self.curBt:setEnabled(true)

                   local t1,t2
                   t1 = k == 1 and self.mListView1 or self.mListView2
                   t2 = k == 1 and self.mListView2 or self.mListView1
                   if t1 and t2 then
                        t1:setVisible(true)
                        t1:jumpToLeft()
                        t2:setVisible(false)
                    end

                   self.curBt = bt
                end
            end
        })
        self.mBgSprite:addChild(bt)
        if k == 1 then
            bt.mClickAction()
        end

        if k == 2 then
            --排名兑换需要个小红点
             local bubble = ui.createBubble({
                hintStr = "",
                needFlash = true,
            })
            bubble:setPosition(bt:getContentSize().width - 10,bt:getContentSize().height - 10)
            bt:addChild(bubble)
            self.rankBubble = bubble
            bubble:setVisible(false)
        end

    end

     --背景框
    local bg = cc.Sprite:create("jd_14.png")
    bg:setPosition(self.mParentSize.width * 0.49,self.mParentSize.height * 0.42)
    self.mBgSprite:addChild(bg)


    self:requestExchangeInfo()


end

--[[
function WrestleExchangeLayer:onEnterTransitionFinish()
    self:requestExchangeInfo()
end
]]

function WrestleExchangeLayer:createTableView()
    local w,h = self.mBgSprite:getContentSize().width,self.mBgSprite:getContentSize().height

    -- 兑换列表Cell的大小
    self.mCellSize = ui.getImageSize("jd_5.png")
    self.mCellSize = cc.size(self.mCellSize.width,self.mCellSize.height * 0.95)
    local listSize = cc.size(w - 200, self.mCellSize.height)
    --创建list
    self.mListView = ccui.ListView:create()
    self.mListView:setDirection(ccui.ScrollViewDir.horizontal)
    self.mListView:setBounceEnabled(true)
    --self.mListView:setItemsMargin(25)
    self.mListView:setContentSize(listSize)
    self.mListView:setPosition(cc.p(w * 0.079, h * 0.1))
    self.mBgSprite:addChild(self.mListView)
    
    --指示箭头的处理
    --[[local leftArrow,rightArrow = nil,nil
    local upX 
    --添加指示箭头上面和下面各一个
    leftArrow = cc.Sprite:create("c_29.png")
    leftArrow:setFlippedX(true) 
    self.mBgSprite:addChild(leftArrow)
    leftArrow:setPosition(w * 0.09,self.mParentSize.height * 0.5)
    leftArrow:setVisible(false)    
    rightArrow = cc.Sprite:create("c_29.png")
    self.mBgSprite:addChild(rightArrow)
    rightArrow:setPosition(w * 0.89,self.mParentSize.height * 0.5)
    
    --箭头事件的处理
    self.mListView:addScrollViewEventListener(function(widget,event)              
        if event == ccui.ScrollviewEventType.scrolling then                   
            local containerX =  self.mListView:getInnerContainer():getPositionX()           
            if upX and containerX < 0 and containerX > upX then
                local result = leftArrow and leftArrow:setVisible(true)          
                result = rightArrow and rightArrow:setVisible(true)
            elseif upX and containerX >= 0 then
                leftArrow:setVisible(false)  
                rightArrow:setVisible(true)
            elseif upX and containerX <= upX then
                rightArrow:setVisible(false)
                leftArrow:setVisible(true)
            end      
        end                       
    end)    
    local id                       
    id = cc.Director:getInstance():getScheduler():scheduleScriptFunc(function() 
        
        cc.Director:getInstance():getScheduler():unscheduleScriptEntry(id) 
        --是否需要显示向下的箭头
        if self.mListView:getInnerContainerSize().width <= self.mListView:getContentSize().width then          
            rightArrow:setVisible(false)
            self.mListView:addScrollViewEventListener(function() end)
        end            
        self.mListView:jumpToRight()
        upX = self.mListView:getInnerContainer():getPositionX() 
        self.mListView:jumpToLeft()  
    end,0,false)   
    ]]
  
end

--- 刷新页面
function WrestleExchangeLayer:updateLayer()
    self.mLabelWrestlePoints:setString(tostring(NumberToBigUnit(self.mGDDHCoin)))
    --删除所有显示项目
    self.mListView1:removeAllItems()
    self.mListView2:removeAllItems()
   --[[
    if self.mTableView then
        self.mTableView:reloadData()
    end]]
    --创建可兑换物品的列表
  
    for i = #self.mShopGoodsList,1,-1 do 
        local v = self.mShopGoodsList[i]
        local configData = GddhShopModel.items[v.ShopId]
        if configData then
            local widget = self:createItem(v)
            local canStillBuy = (v.TotalMaxNum or 0) == 0 or ((v.BuyTotalNum or 0) < v.TotalMaxNum)
            if configData.needRank == 0 then
                --可以领取的放在前面
                if canStillBuy then
                    self.mListView1:insertCustomItem(widget,0)
                else
                    self.mListView1:pushBackCustomItem(widget)
                end
            else
                --排名兑换
                if canStillBuy then
                    self.mListView2:insertCustomItem(widget,0)
                else
                    self.mListView2:pushBackCustomItem(widget)
                end
            end
        end
    end
    
end

--创建一个显示兑换的物品
function WrestleExchangeLayer:createItem(data)
    local widget = ccui.Widget:create()
   
    -- cell的背景图
    local cellBgSprite = ccui.ImageView:create("jd_5.png")  
    widget:addChild(cellBgSprite)   
    --这张图需要修改一下大小
    cellBgSprite:setScale9Enabled(true)
    cellBgSprite:setContentSize(self.mCellSize)
    
    widget:setContentSize(self.mCellSize.width * 1.1,self.mCellSize.height)
    cellBgSprite:setPosition(cc.p(self.mCellSize.width * 1.2 / 2, self.mCellSize.height / 2))
    
    -- 兑换的卡牌
    --[[local tempCard = require("Common.CardNode").new({isBigCard = false, isTouchEnabled = true,})
    tempCard:setCardData({
        resourceTypeSub = data.TypeId, -- 资源类型
        modelId = data.ModelId,  -- 模型Id
        num = data.Num, -- 资源数量
        cardShowAttrs = {CardShowAttr.eBorder, CardShowAttr.eNum, CardShowAttr.eDebris, CardShowAttr.eStar}, -- 卡牌上需要显示的属性，枚举 CardShowAttr 值的集合
    })]]
    local tempCard,cardAtts = createCardNode({
            resourceTypeSub = data.TypeId, -- 资源类型
            modelId = data.ModelId,  -- 模型Id
            num = data.Num, -- 资源数量
            cardShowAttrs = {CardShowAttr.eBorder, CardShowAttr.eNum, CardShowAttr.eDebris, --[[CardShowAttr.eStar]]},
            isTouch = true, --是否可点击
        })
    --星级的位置需要移动下
    --[[local tempStarNode = cardAtts[CardShowAttr.eStar] and cardAtts[CardShowAttr.eStar].node
    if tempStarNode then
        local tempSize = tempCard:getContentSize()
        tempStarNode:setPosition(cc.p(tempSize.width / 2, -20))
    end]]


    tempCard:setPosition(cc.p(self.mCellSize.width / 2, self.mCellSize.height * 0.7))
    cellBgSprite:addChild(tempCard)
    
    -- 可兑换卡牌的名字
    local cardQuality = GetResourceQuality(data.TypeId, data.ModelId)
    local tempLabel = ui.newLabel({
        text = GetResourceName(data.TypeId, data.ModelId),
        font = _FONT_TITLE,
        size = 24,
        color = GetColorByQuality(cardQuality, 1),
        outlineColor = ColorList.ccOutline,
        outlineSize = 2,
        align = ui.TEXT_ALIGN_CENTER,
        valign = ui.TEXT_VALIGN_CENTER,
        x = self.mCellSize.width / 2,
        y = self.mCellSize.height * 0.9,
        needOutLine = true,
    })
    tempLabel:setAnchorPoint(cc.p(0.5, 0.5))
    cellBgSprite:addChild(tempLabel)
    
    -- 兑换需要的点数
--[[    local tempSprite, tempLabel = ui.createLabelWithBg({
        bgFilename = GetPlayerAttrImage(ResourcetypeSub.eGDDHCoin),
        labelStr = tonumber(data.NeedGDDHCoin),
        fontName = _FONT_NUMBER,
        fontSize = 22,
        color = ColorList.ccWhite,
        alignType = ui.TEXT_ALIGN_LEFT,
        offsetRate = 1.1,
    })
    tempSprite:setPosition(cc.p(self.mCellSize.width * 0.15, self.mCellSize.height * 0.5))
    --tempSprite:setAnchorPoint(cc.p(0, 0.5))
    cellBgSprite:addChild(tempSprite)]]
    -- 兑换需要的点数
    --需要的排名
    local labelText
    local configData = GddhShopModel.items[data.ShopId]
    if configData.needRank == 0 then
        labelText = tostring(NumberToBigUnit(data.NeedGDDHCoin))
    else
        labelText = TR("赛季排名") .. configData.needRank
    end

    local label = --[[ui.newLabel({
        text = "{" .. GetPlayerAttrImage(ResourcetypeSub.eGDDHCoin) .."}" .. tostring(data.NeedGDDHCoin),
        font = _FONT_TITLE,
        size = 22,
        color = ColorList.ccWhite,
        outlineColor = ColorList.ccOutline,
    })]]
        ui.createLabelWithBg({
            labelStr = labelText,
            bgFilename = "c_63.png",
            fontSize = 24,    
            font = _FONT_DEFAULT,
            color = ColorList.ccWhite,
            offset = configData.needRank ~= 0 and -5 or 15,
            alignType = configData.needRank ~= 0 and cc.TEXT_ALIGNMENT_CENTER or nil,
            needShadow = true,        
        })
    label:setPosition(cc.p(self.mCellSize.width * 0.6, self.mCellSize.height * 0.48))
    if configData.needRank ~= 0 then
        label:setPosition(cc.p(self.mCellSize.width * 0.5, self.mCellSize.height * 0.48))
    end
    cellBgSprite:addChild(label)
    
    --货币的图标
    local cointSprite
    if configData.needRank == 0 then
        cointSprite = cc.Sprite:create(GetPlayerAttrImage(ResourcetypeSub.eGDDHCoin))
        cellBgSprite:addChild(cointSprite)
        cointSprite:setPosition(self.mCellSize.width * 0.18, self.mCellSize.height * 0.48)
    end
    
    
    
    
    -- 兑换记录对应的配置信息
    local tempStartPosY = self.mCellSize.height * 0.4
    local configData = GddhShopModel.items[data.ShopId]
    local allow, hint = false, string.format(TR("配置表中没有ShopId为%d的记录"), data.ShopId)
    if configData then
        local perDayLabel,perDayCount = nil,0
        local totalLabel,totalCount = nil,0
        -- 每日可兑换的次数
        if configData.perMaxNum > 0 then
            local tempCount = configData.perMaxNum - data.BuyNum            
            tempLabel = ui.newLabel({
                text = TR("每日兑换:") .. string.format("{6C0101}%d/%d", tempCount, configData.perMaxNum),
                size = 22,
                color = ColorList.ccBlack,
                align = ui.TEXT_ALIGN_CENTER,
                valign = ui.TEXT_VALIGN_CENTER,
                x = self.mCellSize.width / 2,
                y = tempStartPosY - 10,
            })
            tempLabel:setAnchorPoint(cc.p(0.5, 0.5))
            cellBgSprite:addChild(tempLabel)
            tempStartPosY = tempStartPosY - 30
            
            perDayLabel = tempLabel
            perDayCount = tempCount
        end
        -- 总限购次数
        if configData.totalMaxNum > 0 then
            local tempCount = configData.totalMaxNum - data.BuyTotalNum
            tempLabel = ui.newLabel({
                text = TR("总次数:") .. string.format("{6C0101}%d/%d", tempCount, configData.totalMaxNum),
                size = 22,
                color = ColorList.ccBlack,
                align = ui.TEXT_ALIGN_CENTER,
                valign = ui.TEXT_VALIGN_CENTER,
                x = self.mCellSize.width / 2,
                y = tempStartPosY - 10,
            })
            tempLabel:setAnchorPoint(cc.p(0.5, 0.5))
            cellBgSprite:addChild(tempLabel)
            tempStartPosY = tempStartPosY - 30
            
            totalLabel = tempLabel
            totalCount = tempCount
        end
        -- 玩家等级限制 --排名兑换不需要等级
        if configData.needLV > 0 and configData.needRank == 0 then
            --不显示需求人物等级
            --[[tempLabel = ui.newLabel({
                text = TR("需要人物等级") .. "{6c0101}" .. configData.needLV,
                size = 22, 
                color = ColorList.ccBlack,               
                x = self.mCellSize.width / 2,
                y = tempStartPosY - 20,               
            })
            tempLabel:setAnchorPoint(cc.p(0.5, 0.5))
            cellBgSprite:addChild(tempLabel)
            tempStartPosY = tempStartPosY - 30]]

            --兑换次数往下移动
            local targetLabel = perDayLabel or totalLabel
            targetLabel:setPositionY(targetLabel:getPositionY() - 30)
            label:setPositionY(label:getPositionY() - 20)
            cointSprite:setPositionY(cointSprite:getPositionY() - 20)

        elseif configData.needRank > 0 then
            --排名兑换显示为功勋
            tempLabel = ui.newLabel({
                text = "{" .. GetPlayerAttrImage(ResourcetypeSub.eGDDHCoin) .. "}" .. "{6c0101}" .. configData.needGDDHCoin,
                size = 22, 
                color = ColorList.ccBlack,               
                x = self.mCellSize.width / 2,
                y = tempStartPosY - 20,               
            })
            tempLabel:setAnchorPoint(cc.p(0.5, 0.5))
            cellBgSprite:addChild(tempLabel)
            tempStartPosY = tempStartPosY - 30
          
        end

        
        -- 兑换按钮
        allow = self:isExchangeEnabledWithoutFlash(data)
        local tempBtn

         --需要个按钮的更新函数来显示能否购买
        if not self.updateButtonFunc then
            self.updateButtonFunc = {}
        end
        table.insert(self.updateButtonFunc,function( ... )
            -- body
            allow = self:isExchangeEnabledWithoutFlash(data)
            tempBtn:loadTextureNormal(allow and "c_7.png" or "c_84.png")
            tempBtn:loadTexturePressed(allow and "c_7.png" or "c_84.png")

            --跟新界面上的小红点
            local configData = GddhShopModel.items[data.ShopId]
            if configData.needRank > 0 and allow then
                return true
            end

        end)


        --如果是排名兑换需要显示出小红点
            local configData = GddhShopModel.items[data.ShopId]
            if configData.needRank > 0 and allow then
                self.rankBubble:setVisible(true)
            end
        

        tempBtn = ui.newButton({
            normalImage = allow and "c_7.png" or "c_84.png",
            text = TR("兑换"),
            fontSize = 25,
            textColor = allow and ColorList.ccBtnText or cc.c3b(0xA8, 0xA8, 0xA8),
            outlineColor = ColorList.ccOutline,
            outlineSize = 2,
            position = cc.p(self.mCellSize.width / 2, self.mCellSize.height * 0.13),
            clickAction = function()
                if not self:isExchangeEnabled(data) then
                    --ui.showFlashView({parent = self, text = hint,})
                    return
                end
                --添加callback回调函数
                self:requestExchangeProps(data.ShopId, data.Num,
                    function(response)                       
                        if response.Status == 0 then
                            tempStartPosY = self.mCellSize.height * 0.4
                            local dis = configData.needRank == 0 and 40 or 10
                            --修改物品的显示信息每天
                            if perDayLabel then
                                perDayCount = math.max(0, perDayCount - 1)
                                perDayLabel:removeFromParent()
                                perDayLabel = ui.newLabel({
                                    text = TR("每日兑换:") .. string.format("{6C0101}%d/%d", perDayCount, configData.perMaxNum),
                                    size = 22,
                                    color = ColorList.ccBlack,
                                    align = ui.TEXT_ALIGN_CENTER,
                                    valign = ui.TEXT_VALIGN_CENTER,
                                    x = self.mCellSize.width / 2,
                                    y = tempStartPosY - dis,
                                })
                                perDayLabel:setAnchorPoint(cc.p(0.5, 0.5))
                                cellBgSprite:addChild(perDayLabel)
                                tempStartPosY = tempStartPosY - 30
                            end
                            --总购买数量
                            if totalLabel then
                                totalCount = math.max(0, totalCount - 1)
                                totalLabel:removeFromParent()
                                totalLabel = ui.newLabel({
                                    text = TR("总次数:") .. string.format("{6C0101}%d/%d", totalCount, configData.totalMaxNum),
                                    size = 22,
                                    color = ColorList.ccBlack,
                                    align = ui.TEXT_ALIGN_CENTER,
                                    valign = ui.TEXT_VALIGN_CENTER,
                                    x = self.mCellSize.width / 2,
                                    y = tempStartPosY - dis,
                                })
                                totalLabel:setAnchorPoint(cc.p(0.5, 0.5))
                                cellBgSprite:addChild(totalLabel)
                                tempStartPosY = tempStartPosY - 30
                            end
                            
                            data.BuyNum = (data.BuyNum or 0) + 1
                            data.BuySeasonNum = (data.BuySeasonNum or 0) + 1
                            data.BuyTotalNum = (data.BuyTotalNum or 0) + 1
                            
                            --修改按钮的图标
                            allow = self:isExchangeEnabledWithoutFlash(data)
                            tempBtn:loadTextureNormal(allow and "c_7.png" or "c_84.png")
                            tempBtn:loadTexturePressed(allow and "c_7.png" or "c_84.png")


                            local result
                            for k,v in pairs(self.updateButtonFunc) do
                                if not result then
                                    result = v()
                                else
                                    v()
                                end
                            end
                            
                            self.rankBubble:setVisible(result)

                            self.onClose(result)
                            
                        end
                    end                
                )
            end,
        })
        cellBgSprite:addChild(tempBtn)
    end
    
    
    return widget
end



function WrestleExchangeLayer:isExchangeEnabledWithoutFlash(goodsItem)
    local player = NetworkResData:getPlayerInfo()   

    local configData = GddhShopModel.items[goodsItem.ShopId]
    if self.HistortRank > configData.needRank and configData.needRank ~= 0 then
        return false
    elseif player.Lv < goodsItem.NeedLv or self.mGDDHCoin < goodsItem.NeedGDDHCoin then
        return false
    end
    if (goodsItem.PerMaxNum or 0) > 0 and (goodsItem.BuyNum or 0) >= goodsItem.PerMaxNum then
        return false
    end
    if (goodsItem.SeasonMaxNum or 0) > 0 and (goodsItem.BuySeasonNum or 0) >= goodsItem.SeasonMaxNum then
        return false
    end
    if (goodsItem.TotalMaxNum or 0) > 0 and (goodsItem.BuyTotalNum or 0) >= goodsItem.TotalMaxNum then
        return false
    end   
    
    return true
end

function WrestleExchangeLayer:isExchangeEnabled(goodsItem)
    local enabled = true
    local hintStr = ""

    local player = NetworkResData:getPlayerInfo()
    if player.Lv < goodsItem.NeedLv then
        ui.showFlashView({parent = self,text = string.format(TR("需要达到") .. goodsItem.NeedLv .. TR("级才能购买!"), goodsItem.NeedLv)})
        return
    end
    
     local configData = GddhShopModel.items[goodsItem.ShopId]
    if self.HistortRank > configData.needRank and configData.needRank ~= 0 then
        ui.showFlashView({parent = self,text = string.format(TR("排名不够，无法兑换!"), goodsItem.NeedLv)})
        return
    elseif self.mGDDHCoin < goodsItem.NeedGDDHCoin then
        ui.showFlashView({parent = self,text = string.format(TR("功勋不足，无法兑换!"), goodsItem.NeedLv)})
        return
    end


    if (goodsItem.PerMaxNum or 0) > 0 and (goodsItem.BuyNum or 0) >= goodsItem.PerMaxNum then
        enabled = false
        hintStr = TR("每日限购已经达到上限！")
    elseif (goodsItem.SeasonMaxNum or 0) > 0 and (goodsItem.BuySeasonNum or 0) >= goodsItem.SeasonMaxNum then
        enabled = false
        hintStr = TR("该赛季限购已经达到上限！")
    elseif (goodsItem.TotalMaxNum or 0) > 0 and (goodsItem.BuyTotalNum or 0) >= goodsItem.TotalMaxNum then
        enabled = false
        hintStr = TR("总限购已经达到上限！")
    end
    if enabled == false then
        ui.showFlashView({parent = self,text = hintStr})
    end

    return enabled
end

----------------------------------------------------
----网络请求和响应
----------------------------------------------------
function WrestleExchangeLayer:requestExchangeInfo()
    LoadingWait:begin(self)
    HttpRequest("GddhShop", "GetWrestleRaceShopInfo", {}, handler(self, self.responseExchangeInfo))
end

function WrestleExchangeLayer:responseExchangeInfo(response)
    LoadingWait:ends()
    local retVal = response
    if retVal.Status == 0 then
        self.mShopGoodsList = clone(retVal.Value)
        --self.mCellCount = math.ceil(table.maxn(self.mShopGoodsList) / 2)
        self:createTableView()
        self.mListView1 = self.mListView
        self:createTableView()
        self.mListView2 = self.mListView
        self.mListView2:setVisible(false)
        self:updateLayer()
    end
end

function WrestleExchangeLayer:requestExchangeProps(id,buyNumber,callback)

    --需要对背包进行一次检查
    if not checkBagSpace() then
        return
    end


    LoadingWait:begin(self)
    --print(id)
    HttpRequest("GddhShop", "WrestleRaceShopBuy", {id, 1}, 
                function(response)
                    self:responseExchangeProps(response)
                    callback(response)
                end
                --handler(self, self.responseExchangeProps)
                )
end

function WrestleExchangeLayer:responseExchangeProps(response)
    LoadingWait:ends()
    local retVal = response
    if retVal.Status == 0 then
        self.mGDDHCoin = retVal.Avatar.GDDHCoin
        self.mLabelWrestlePoints:setString(tostring(NumberToBigUnit(self.mGDDHCoin)))
        ui.showFlashView({parent = self,text = TR("兑换成功!")})
        ---TODO:是否需要刷新tableview
        --self:updateLayer()
        --self:refresh()
    end
end

--更新界面上的玩家信息 功勋数 商店物品的显示信息等
function WrestleExchangeLayer:refresh()
    self.mLabelWrestlePoints:setString(tostring(NumberToBigUnit(self.mGDDHCoin)))
    --显示的购买次数   
end


return WrestleExchangeLayer

--[[ 每条目的数据
-- "<var>" = {
Cocos2d: [8.6277] -     "BuyNum"       = 0
Cocos2d: [8.6277] -     "BuySeasonNum" = 0
Cocos2d: [8.6277] -     "BuyTotalNum"  = 0
Cocos2d: [8.6277] -     "ModelId"      = 140218
Cocos2d: [8.6277] -     "NeedGDDHCoin" = 10000
Cocos2d: [8.6277] -     "NeedLv"       = 20
Cocos2d: [8.6277] -     "Num"          = 1
Cocos2d: [8.6277] -     "PerMaxNum"    = 0
Cocos2d: [8.6277] -     "SeasonMaxNum" = 0
Cocos2d: [8.6277] -     "ShopId"       = 5
Cocos2d: [8.6277] -     "TotalMaxNum"  = 1
Cocos2d: [8.6277] -     "TypeId"       = 1402
Cocos2d: [8.6277] - }

 ]]

