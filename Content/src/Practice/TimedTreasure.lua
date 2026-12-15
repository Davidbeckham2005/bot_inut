--[[
    文件名：TimedTreasure
	描述：神秘宝藏
	创建人：黄涛（大）
	创建时间：2015.06.12
-- ]]

require("Config.XxbzModel")
require("Config.XxbzRewardBaseRelation")
require("Config.VitConfig")
require("Config.XxbzConfig")

BattleDataCache = require("Adventure.BattleDataCache")

local TimedTreasure = class("TimedTreasure", function()
    return ui.newScene("TimedTreasure ")
end)

--[[
--selectId：默认选中的副本ID
-- ]]
function TimedTreasure:ctor(onCloseCallback,selectId)
    self.mSelectId = selectId

    --base继承
    self.mBgLayer = require("Common.CommonBgLayer").new({
        title           = "", 
        bgSprite        = "xsbz_1.jpg", 
        closeBtnImage   = "c_15.png", 
        showPlayerAttrs = {ResourcetypeSub.eDiamond, ResourcetypeSub.eGold}, 
        useBgAsParent   = true, 
        returnAction    = function()
            -- 关闭按钮执行不同的操作
            if onCloseCallback then
                onCloseCallback()
            else
                game.replaceRootScene(require("Home.HomeScene").new(), "CCtransitionCrossFade", 0.3)
            end
        end
    })
    self:addChild(self.mBgLayer)

    self.mParentSprite = self.mBgLayer:getBackgroundSprite()
    self.mBgSize = self.mParentSprite:getContentSize()

    self:createUi()
end

function TimedTreasure:onEnterTransitionFinish()
    self:requestInfor()
    self.mListview:jumpToIndex(self.mSelectId)
end

function TimedTreasure:createUi()
    self.mRightBg =  cc.Sprite:create("xsbz_2.png")
    self.mParentSprite:addChild(self.mRightBg)
    self.mRightBg:setPosition(cc.p(self.mBgSize.width * 0.5 + 330, self.mBgSize.height * 0.55))

    self.mKeyLable = ui.newLabel({
        text        = TR("伤害值"),
        size        = 24,
        font        = _FONT_PANGWA,
        needOutLine = true,
        color       = ColorList.ccGold
    })
    self.mKeyLable:setPosition(cc.p(self.mRightBg:getContentSize().width * 0.2,self.mRightBg:getContentSize().height * 0.92))
    self.mRightBg:addChild(self.mKeyLable)

    self.mValueLable = ui.newLabel({
        text        = "",
        size        = 24,
        font        = _FONT_PANGWA,
        needOutLine = true,
        color       = ColorList.ccGold
    })
    self.mValueLable:setPosition(cc.p(self.mRightBg:getContentSize().width * 0.7,self.mRightBg:getContentSize().height * 0.92))
    self.mRightBg:addChild(self.mValueLable)

    self.mListView = ccui.ListView:create()
    self.mListView:setContentSize(cc.size(self.mRightBg:getContentSize().width * 0.9, self.mRightBg:getContentSize().height * 0.63))
    self.mListView:setPosition(cc.p(self.mRightBg:getContentSize().width * 0.05, self.mRightBg:getContentSize().height * 0.24))
    self.mListView:setDirection(ccui.ScrollViewDir.vertical)
    self.mListView:setTouchEnabled(true)
    self.mListView:setBounceEnabled(true)
    self.mRightBg:addChild(self.mListView)

    --历史最高达到
    local tishiyu = ui.newLabel({
        text        = TR("历史最高伤害达到:"),
        size        = 22,
        font        = _FONT_PANGWA,
        color       = ColorList.ccBlack
    })
    tishiyu:setAnchorPoint(cc.p(0,0.5))
    tishiyu:setPosition(cc.p(self.mRightBg:getContentSize().width * 0.08, self.mRightBg:getContentSize().height * 0.18))
    self.mRightBg:addChild(tishiyu)

    self.mMaxHarm = ui.newLabel({
        text        = "{ff0000}",
        size        = 24,
        font        = _FONT_PANGWA,
        needOutLine = true,
    })
    self.mMaxHarm:setAnchorPoint(cc.p(0,0.5))
    self.mMaxHarm:setPosition(cc.p(self.mRightBg:getContentSize().width * 0.08,self.mRightBg:getContentSize().height * 0.1))
    self.mRightBg:addChild(self.mMaxHarm)

    --消耗体力
    local rewardLable =  ui.newLabel({
        text        = string.format(TR("消耗体力:%d"),XxbzConfig.items[1].needVIT),
        size        = 24,
        font        = _FONT_PANGWA,
        needOutLine = true,
    })
    rewardLable:setPosition(cc.p(self.mBgSize.width * 0.5 - 185, self.mBgSize.height * 0.5 - 180 ))
    self.mParentSprite:addChild(rewardLable)

    --挑战按钮
    local butoon = ui.newButton({
        normalImage  = "c_7.png",
        text         = TR("挑战"),
        fontSize     = 28,
        textColor    = ColorList.ccBtnText,
        outlineColor = ColorList.ccOutline,
        clickAction  = function()
            local vipLv = NetworkResData:getPlayerInfo().Vip
            local canBuyCount = (VipModel and VipModel.items and VipModel.items[vipLv] and VipModel.items[vipLv].buyXSBZNum) or 0

            if  NetworkResData:getPlayerInfo().VIT < XxbzConfig.items[1].needVIT then
                showStaOrVitNotEnough(ResourcetypeSub.eVIT)
                return
            end

            local tempInfor = {}
            for i,v in pairs(self.mInforList or {}) do
                if self.mData and self.mData[self.mIndex] and v.TreasureId == self.mData[self.mIndex].ID then
                    tempInfor = v
                end
            end

            if (tempInfor.RemainCount or 0) < 1 then
                local haveRefreshNum = self.mHaveRefreshNum or 0
                if canBuyCount - haveRefreshNum <= 0 then
                    ui.showFlashView({parent = self, text = TR("宝藏的今日挑战次数已达上限!")})
                    return
                end

                local tempTab = XxbzFightnumBuyRelation and XxbzFightnumBuyRelation.items
                local buyList = {}
                if type(tempTab) == "table" then
                    for k, v in pairs(tempTab) do
                        if type(v) == "table" and v.useDiamond ~= nil then
                            table.insert(buyList, { idx = tonumber(v.num or k) or 0, item = v })
                        end
                    end
                    table.sort(buyList, function(a, b) return a.idx < b.idx end)
                end
                if #buyList == 0 then
                    ui.showFlashView({parent = self, text = TR("购买次数配置异常!")})
                    return
                end
                local nextBuyIdx = haveRefreshNum + 1
                local priceEntry = (type(tempTab[nextBuyIdx]) == "table" and tempTab[nextBuyIdx].useDiamond ~= nil and tempTab[nextBuyIdx])
                    or buyList[math.min(nextBuyIdx, #buyList)].item
                local price = priceEntry.useDiamond
                local messageBoxLayer = require("Common.MessageBoxLayer").new({
                    bgImage          = "c_43.png",
                    title            = TR("提示"),
                    closeBtnImage    = "c_15.png",
                    content          = string.format(TR("花费%d钻石购买一次挑战次数，确定要购买吗？"), price),
                    leftBtnTitle     = TR("取消"),
                    rightBtnTitle    = TR("确定"),
                    rightBtnCallback = function(target,BgSprite,mBgSize)
                        LoadingWait:begin(self)
                        HttpRequest("XxbzInfo","BuyCount", {tempInfor.TreasureId}, function(event)
                            LoadingWait:ends()
                            if event and event.Status == 0 then
                                self:requestFightInfor()
                            end
                        end)
                    end,
                    DIYUiCallback = function(target,BgSprite,mBgSize)
                    end
                })
                self:addChild(messageBoxLayer)
            else
                self:requestFightInfor()
            end
        end,
        position = cc.p(self.mBgSize.width * 0.5 - 185, self.mBgSize.height * 0.5 - 230),
    })
    self.mParentSprite:addChild(butoon)

    --挑战次数
    local bg1 = cc.Sprite:create("dwdh_8.png")
    self.mBgLayer:addChild(bg1)
    bg1:setPosition(cc.p((self.mBgSize.width * 0.5 - 185 ) * Adapter.AutoScaleX, 40 * Adapter.AutoScaleY))
    bg1:setScale(Adapter.MinScale)

    self.mFightCount = ui.newLabel({
        text        = "",
        size        = 22,
        font        = _FONT_PANGWA,
        needOutLine = true
    })
    self.mFightCount:setAnchorPoint(cc.p(0.5, 0.5))
    self.mFightCount:setPosition(cc.p(bg1:getContentSize().width / 2,bg1:getContentSize().height * 0.5))
    bg1:addChild(self.mFightCount)

    --耐力
    local bg2 = cc.Sprite:create("dwdh_8.png")
    self.mBgLayer:addChild(bg2)
    bg2:setPosition(cc.p((self.mBgSize.width / 2 - 280 ) * Adapter.AutoScaleX, display.height - 30 * Adapter.AutoScaleY))
    bg2:setScale(Adapter.MinScale)

    self.mVITTTF = ui.newLabel({
        text        = "",
        size        = 22,
        font        = _FONT_PANGWA,
        needOutLine = true
    })
    self.mVITTTF:setAnchorPoint(cc.p(0, 0.5))
    self.mVITTTF:setPosition(cc.p(10,bg2:getContentSize().height * 0.5))
    bg2:addChild(self.mVITTTF)

    self:scheduleUpdateWithPriorityLua(function()
        if self.mVITTTF then
            self.mVITTTF:setString(string.format(TR("体力:%d/%d"), NetworkResData:getPlayerInfo().VIT, VitConfig.items[1] and VitConfig.items[1].maxNum  or 150))
        end
    end, 0)

    self:getInitDta()
end

--[[
--Data:副本
-- ]]
function TimedTreasure:refreshUI(Data)
    local ID = Data.ID
    local actionArray = {}
    table.insert(actionArray, cc.CallFunc:create( function()
        self.mRightBg:setPosition(cc.p(self.mBgSize.width  * 1.5, self.mBgSize.height * 0.55))
    end))
    table.insert(actionArray, cc.MoveTo:create(0.2, cc.p(self.mBgSize.width * 0.5 + 330, self.mBgSize.height * 0.55)))
    self.mRightBg:runAction(cc.Sequence:create(actionArray))


    self.mListView:removeAllItems()

    --key
    local rewardList = {}
    for i, v in pairs(self.mRewardInfor) do
        if v.treasureID == ID then
            local temp ={}
            temp.key = v.needLower
            temp.value = v.rewardNum
            table.insert(rewardList ,temp)
        end
    end
    table.sort(rewardList,function(n1,n2)
        return n1.key < n2.key
    end)

    local valueList = {
        TR("获得金币"),
        TR("获得突破石"),
        TR("获得勾玉"),
    }
    self.mValueLable:setString(valueList[ID])

    for i = 1, #rewardList do

        local cellSize = cc.size(self.mRightBg:getContentSize().width * 0.9, 30)
        local cell = ccui.Layout:create()
        cell:setContentSize(cellSize)

        local keyLable =  ui.newLabel({
            text        = rewardList[i].key,
            size        = 22,
            font        = _FONT_PANGWA,
            needOutLine =  true,
        })
        keyLable:setAnchorPoint(cc.p(0,0.5))
        keyLable:setPosition(cc.p(10,20))
        cell:addChild(keyLable)

        local valueLable =  ui.newLabel({
            text        = rewardList[i].value,
            size        = 22,
            font        = _FONT_PANGWA,
            needOutLine =  true,
        })
        valueLable:setAnchorPoint(cc.p(0, 0.5))
        valueLable:setPosition(cc.p(150, 20))
        cell:addChild(valueLable)

        self.mListView:pushBackCustomItem(cell)
    end

    if #rewardList < 7 then
        self.mListView:setBounceEnabled(false)
    end
end

function TimedTreasure:getInitDta()
    local tempData = XxbzModel.items
    local currentLv = NetworkResData:getPlayerInfo().Lv
    self.mData = {}
    for i,v in pairs(tempData) do
         table.insert(self.mData, v)
    end
    self.mRewardInfor = XxbzRewardBaseRelation.items
    --上下剪头
    local up = cc.Sprite:create("c_35.png")
    up:setPosition(cc.p(self.mBgSize.width * 0.5 - 478.5, self.mBgSize.height * 0.5 + 280))
    up:setRotation(180)
    self.mParentSprite:addChild(up)

    local down = cc.Sprite:create("c_35.png")
    down:setPosition(cc.p(self.mBgSize.width * 0.5 - 478.5, self.mBgSize.height * 0.5 - 280))
    self.mParentSprite:addChild(down)

    local cellHandler = function(parent, index)

        local cellSize = cc.size(parent:getContentSize().width, parent:getContentSize().height)
        local cardNode = createCardNode({resourceTypeSub = ResourcetypeSub.eHero, modelId = tonumber(self.mData[index].PIC), cardShowAttrs = { CardShowAttr.eBorder}})
        parent:addChild(cardNode)
        cardNode:setPosition(cc.p(cellSize.width * 0.5, cellSize.height * 0.55))

        --副本名字
        local name = ui.newLabel({
            text = self.mData[index].treasureName,
            size = 20,
            font = _FONT_PANGWA,
            needOutLine = true
        })
        name:setPosition(cellSize.width * 0.5, cellSize.height * 0.55 - 60)
        name:setColor(cc.c3b(0,236,255))

        local needLv = self.mData[index].needLv

        if needLv > currentLv then
            cardNode:setEmpty({CardShowAttr.eBorder}, "c_1.png", "c_99.png")
            name:setColor(ColorList.ccWhite)

            local needVid = ui.newLabel({
                text = string.format(TR("等级%d开放"), needLv),
                size = 20,
                font = _FONT_DEFAULT,
            })
            needVid:setColor(ColorList.ccGold)
            needVid:setPosition(cellSize.width * 0.5, cellSize.height * 0.55 - 20)
            parent:addChild(needVid)
        end

        parent:addChild(name)
    end
    local tapHandler = function(listview, event, index)

        local needLv = self.mData[index].needLv
        if needLv > NetworkResData:getPlayerInfo().Lv then
           return
        end

       if self.mIndex and self.mIndex == index then
           return
       else
           self.mIndex = index
       end
       if self.mSelSprite then
           self.mSelSprite:removeFromParent()
           self.mSelSprite = nil
       end
       local cell = listview:getItem(index - 1)
       self.mSelSprite = cc.Sprite:create("c_34.png")
       self.mSelSprite:setPosition(cc.p(72.5, 130 * 0.55))
       cell:addChild(self.mSelSprite)

       self:createNPCNode(self.mData[index])

       self:refreshUI(self.mData[index])
       self:refreshReward(self.mData[index])

    end
    self.mListview = ui.newListView({
        direction   = "vertical",
        viewSize    = cc.size(145, 500),
        itemSize    = cc.size(145, 130),
        itemCount   = #self.mData,
        cellHandler = cellHandler,
        tapHandler  = tapHandler,
    })
    self.mListview:setPosition(cc.p(self.mBgSize.width * 0.5 - 550, self.mBgSize.height * 0.5 - 250))
    self.mParentSprite:addChild(self.mListview)
    self.mListview:reloadData()

    if self.mSelectId then
        for i,v in pairs(self.mData) do
            if v.ID == self.mSelectId then
                self.mSelectId = i
                break
            end
        end
    else
        self.mSelectId = 1
    end
    tapHandler(self.mListview,nil,self.mSelectId)
end
--[[
--Data：副本
-- ]]
function TimedTreasure:createNPCNode(tempData)
   if not  self.mNPCNode then
        self.mNPCNode = cc.Node:create()
        self.mParentSprite:addChild(self.mNPCNode)
   else
       self.mNPCNode:removeAllChildren()
   end

   --创建NPC
   local figurendoe = cc.Node:create()
   self.mNPCNode:addChild(figurendoe)

   figurendoe.figure = figure.createFigure({
       heroModelID = tonumber(tempData.PIC),
       parent      =  figurendoe,
       position    = cc.p(0, 0),
       scale       = 0.8
   })
   figurendoe:setPosition(cc.p(self.mBgSize.width * 0.5 - 185, self.mBgSize.height * 0.5 - 140))

   --对话
   local kuang = cc.Sprite:create("dw_15.png")
   self.mNPCNode:addChild(kuang)
   kuang:setPosition(cc.p(self.mBgSize.width * 0.5 + 30, self.mBgSize.height * 0.5 + 180))

   --说话内容

   local tempSize = ui.getImageSize("dw_15.png")
   local shuohua = ui.newLabel({
       text         = "",
       font         = _FONT_DEFAULT,
       size         = 18,
       color        = ColorList.ccBlack,
       align        = ui.TEXT_ALIGN_LEFT,
       valign       = ui.TEXT_VALIGN_CENTER,
       dimensions   = cc.size(tempSize.width * 0.75, tempSize.height * 0.75)
   })
   shuohua:setPosition(cc.p(tempSize.width * 0.53, tempSize.height / 2))
   kuang:addChild(shuohua)

   shuohua:setString("    " .. tempData.NPCWord)
   kuang:stopAllActions()
   kuang:setScale(0.1)
   local array = {
       cc.Show:create(),
       cc.ScaleTo:create(0.2, 1.2),
       cc.ScaleTo:create(0.1, 0.8),
       cc.ScaleTo:create(0.1, 1),
   }
   kuang:runAction(cc.Sequence:create(array))


   --奖励
   local rewardLable =  ui.newLabel({
       text         = TR("挑战奖励"),
       size         = 27,
       font         = _FONT_PANGWA,
       needOutLine  = true,
   })
   rewardLable:setColor(ColorList.ccGold)
   rewardLable:setPosition(cc.p(self.mBgSize.width * 0.5 + 30, self.mBgSize.height * 0.5 + 80 ))
   self.mNPCNode:addChild(rewardLable)

   local cardNode = createCardNode({resourceTypeSub = tempData.rewardTypeID, modelId = tempData.rewardModelID, cardShowAttrs = { CardShowAttr.eBorder, CardShowAttr.eName},isTouch = true})
   self.mNPCNode:addChild(cardNode)
   cardNode:setPosition(cc.p(self.mBgSize.width * 0.5 + 30, self.mBgSize.height * 0.5 ))
end

function TimedTreasure:refreshReward(tempData)
    local ID = tempData.ID
    if  not self.mInforList then
        return
    end
    --一次性奖励
    if self.mOneceReward then
        self.mOneceReward:removeFromParent()
        self.mOneceReward = nil
    end
    local tempInfor = {}
    for i,v in pairs(self.mInforList) do
        if v.TreasureId == ID then
            tempInfor = v
        end
    end
    --显示的奖励上限
    local currentRewardHurt  = 0
    --奖励的数量
    local currentRewardCount = 0
    for i = 1, #self.mRewardInfor do
        if self.mRewardInfor[i].treasureID == ID then
            if self.mRewardInfor[i].needLower >  tempInfor.DrawnMaxNum then
                currentRewardHurt = self.mRewardInfor[i].needLower
                currentRewardCount = self.mRewardInfor[i].onceRewardNum
                break
            end
        end
    end

    self.mOneceReward = createCardNode({resourceTypeSub = ResourcetypeSub.eDiamond, modelId = ResourcetypeSub.eDiamond, num = currentRewardCount, cardShowAttrs = { CardShowAttr.eBorder, CardShowAttr.eName,CardShowAttr.eNum},isTouch = true})
    self.mParentSprite:addChild(self.mOneceReward)
    self.mOneceReward:setPosition(cc.p(self.mBgSize.width * 0.5 + 230, self.mBgSize.height * 0.5 - 230 ))

   --一次性奖励的内容
    if  tempInfor.HighestHurt >= currentRewardHurt then
        self.mMaxHarm:setString(string.format("{00ff00}%d{ffffff}/%d",tempInfor.HighestHurt,currentRewardHurt))
    else
        self.mMaxHarm:setString(string.format("{ff0000}%d{ffffff}/%d",tempInfor.HighestHurt,currentRewardHurt))
    end

   --挑战
    if self.mRewardButton then
        self.mRewardButton:removeFromParent()
        self.mRewardButton = nil
    end

    self.mFightCount:setString(string.format(TR("挑战次数:%d"), tempInfor.RemainCount))

    self.mRewardButton = ui.newButton({
        normalImage  = "c_8.png",
        text         = TR("领 取"),
        clickAction  = function()
            if currentRewardHurt > tempInfor.HighestHurt then
                ui.showFlashView({parent = self, text = TR("未达到要求伤害值！")})
                return
            end
            self:requestReward(ID, currentRewardHurt)
        end
    })
    self.mRewardButton:setPosition(cc.p(self.mBgSize.width * 0.5 + 400, self.mBgSize.height * 0.5 - 230))
    self.mParentSprite:addChild(self.mRewardButton)

    if currentRewardHurt > tempInfor.HighestHurt then
        self.mRewardButton:loadTextures("c_183.png", "c_183.png")
    end
end

function TimedTreasure:requestInfor()
    LoadingWait:begin(self)
    HttpRequest("Xxbz","GetInfo", nil, handler(self, self.responseInfor))
end

function TimedTreasure:responseInfor(event)
    LoadingWait:ends()
    if event and event.Status == 0 then
        self.mInforList = event.Value.XxbzList
        self.mMissTime = event.Value.CooledTime
        self.mHaveRefreshNum = event.Value.XxbzInfo.BuyCount

        self:CountDown()

        table.sort(self.mInforList,function(n1,n2)
            return n1.TreasureId < n2.TreasureId
        end)

        self.mLeftCount = event.Value.RemainNum
        self:refreshReward(self.mData[self.mSelectId])
    end
end

function TimedTreasure:CountDown()
    local countdownLable =  ui.newLabel({
        text        = TR(""),
        size        = 24,
        font        = _FONT_PANGWA,
        needOutLine = true,
    })
    countdownLable:setPosition(cc.p(self.mBgSize.width * 0.5 - 50, self.mBgSize.height * 0.5 - 180))
    countdownLable:setAnchorPoint(cc.p(0,0.5))
    self.mParentSprite:addChild(countdownLable)

    local isOpen, retInfo = NetworkResData:modulePlayerIsOpen(ModuleSub.eXXBZDelFightCD)
    local tishi =  ui.newLabel({
        text        = string.format(TR("会员%d可清除时间限制"), retInfo.advancedOpenVIPLv),
        size        = 24,
        font        = _FONT_DEFAULT,
        needOutLine = true,
    })
    tishi:setPosition(cc.p(self.mBgSize.width * 0.5 - 70, self.mBgSize.height * 0.5 - 230))
    tishi:setAnchorPoint(cc.p(0,0.5))
    tishi:setColor(ColorList.ccGold)
    self.mParentSprite:addChild(tishi)

    countdownLable:scheduleUpdateWithPriorityLua(function()
        local serverTime = NetworkResData:getCurrentTime()
        self.mTime = self.mMissTime - serverTime
        if self.mTime <= 0 then
            countdownLable:setVisible(false)
            tishi:setVisible(false)
            countdownLable:unscheduleUpdate()
        else
            local h,m,s = getDateFromSeconds(self.mTime, true)
            countdownLable:setString(string.format("%02d:%02d:%02d", h, m, s))
        end
    end, 1)
end

--[[
--领取奖励
-- ]]
function TimedTreasure:requestReward(treasueID,hurt)
    LoadingWait:begin(self)
    HttpRequest("Xxbz", "DrawReward", {treasueID, hurt}, handler(self, self.responseReward))
end

function TimedTreasure:responseReward(event)
    LoadingWait:ends()
    if event and event.Status == 0 then
        self.mInforList = event.Value.XxbzList
        table.sort(self.mInforList,function(n1,n2)
            return n1.TreasureId < n2.TreasureId
        end)

        self.mLeftCount =  event.Value.RemainNum
        self:refreshReward(self.mData[self.mIndex])

        if event.Value.BaseGetGameResourceList then
            local messageBoxLayer = require("Common.MessageBoxLayer").new({
                bgImage         = "c_43.png",
                title           = TR("奖励"),
                closeBtnImage   = "c_15.png",
                middleBtnTitle  = TR("确定"),
                DIYUiCallback   = function(target,BgSprite,mBgSize)
                end
            })
            self:addChild(messageBoxLayer)
            messageBoxLayer:showGetGameResoureList(event.Value.BaseGetGameResourceList)
        end

        --刷新当前钻石
        self.mBgLayer:refreshPlayerAttrs({ResourcetypeSub.eDiamond, ResourcetypeSub.eGold})
    end
end

function TimedTreasure:requestFightInfor()
    LoadingWait:begin(self)
    HttpRequest("Xxbz","GetFightInfo", {self.mData[self.mIndex].ID}, handler(self, self.responseFightInfor))
end

function TimedTreasure:responseFightInfor(event)
    LoadingWait:ends()
    if event and event.Status == 0 then
        BattleDataCache:setXSBZData({NodeId = self.mData[self.mIndex].ID})
        BattleDataCache:setXSBZSkip(false)
        local display = getBattleDisplayInfo(BattleType.eXSBZ)
        require("ComBattle.BattleEntry"):startBattle({
            data        = event.Value.FightInfo,
            mapId       = "rongyan",
            skip        = display.skip,
            tuoguan     = display.tuoguan,
            skill       = display.skill,
            callback    = function(result, layer)
                local scene = cc.Director:getInstance():getRunningScene()
                if scene then
                    local callback = BattleDataCache:getCallback()
                    scene:addChild(require("Adventure.BattleSettleLayer").new(result, BattleType.eXSBZ, callback), 255)
                end
            end
        })
    end
end

return TimedTreasure