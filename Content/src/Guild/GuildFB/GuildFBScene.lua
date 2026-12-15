--[[
    文件名: GuildFBScene.lua
    描述：公会副本
    创建人：yuechunlin
    创建时间：2017.02.17
-- ]]

local GuildFBScene = class("GuildFBScene", function ( ... )
	return ui.newScene()
end)

function GuildFBScene:ctor( enterChapter )
    -- 公会副本的缓存信息
    self.mFBCacheData = require("Guild.GuildFB.GuildFBCacheData").new()

    -- 保存下公会信息
    self.mGuildInfo = NetworkResData:getGuildInfo().GuildInfo

	-- 创建基本的UI
	self:createUI()

    Notification:registerAutoObserver(self.mNodeRoot, function ( ... )
        -- 章节信息更新
        dump("chapterInfo update")
        self:onEnter()
    end, EventsName.eGuildFB)

    -- 是否进入当前章节
    if enterChapter then
        self.mEnterChapterPending = true
    end
end

function GuildFBScene:onEnter( ... )
    self.mFBCacheData:requestBaseInfo(function ( ... )
        self:reloadData()

        -- 挑战次数
        self.mChallengeLabel:setString(string.format(TR("挑战次数: %s%d"), ColorList.green, self.mFBCacheData:getChallengeCount()))
        self.mGuildScore:setString(string.format(TR("#f5ba4f公会积分: %s%d"), ColorList.green, self.mFBCacheData:getChapterInfo().Score))

        if self.mEnterChapterPending then
            self.mEnterChapterPending = false
            self:enterChapter()
        end
    end)
end

function GuildFBScene:createUI( ... )
	-- 创建背景
    local layer = require("Common.ModalColorLayer").new({
        bgImage         = "ghfb_20.jpg",
        needDealMargin  = true,
        bgSize          = cc.size(1136, 640),
        showPlayerAttrs = {ResourcetypeSub.eGold, ResourcetypeSub.eDiamond},
        onCloseCallback = function ( ... )
            game.replaceScene(require("Guild.GuildHomeScene").new())
        end
    })
    self:addChild(layer)

    self.mBgLayer  = layer
    self.mNodeRoot = layer.mBgSprite
    self.mSize     = layer.mBgSize

    self.mGuildScore = ui.newLabel({
        text        = "",
        font        = _FONT_PANGWA,
        needOutLine = true,
        size        = 24,
    })
    self.mGuildScore:setPosition(cc.p(850, 560))
    self.mNodeRoot:addChild(self.mGuildScore)

    self.mChallengeLabel = ui.newLabel({
        text        = "",
        font        = _FONT_PANGWA,
        needOutLine = true,
        size        = 22,
    })
    self.mChallengeLabel:setAnchorPoint(cc.p(1, 0.5))
    self.mChallengeLabel:setPosition(cc.p(400, 20))
    self.mNodeRoot:addChild(self.mChallengeLabel)

    local addChallengeBtn = ui.newButton({
        normalImage = "dwdh_20.png",
        clickAction = function ( ... )
            self:createBuyChallengeCount()
        end
    })
    addChallengeBtn:setPosition(cc.p(430, 20))
    self.mNodeRoot:addChild(addChallengeBtn)

    local tempLabel = ui.newLabel({
        text        = TR("每天零点,重置挑战次数"),
        font        = _FONT_PANGWA,
        needOutLine = true,
        size        = 22,
    })
    tempLabel:setAnchorPoint(cc.p(0, 0.5))
    tempLabel:setPosition(cc.p(460, 20))
    self.mNodeRoot:addChild(tempLabel)

    self:creaetOpreateBtn()
    self:createListView()
end

function GuildFBScene:createBuyChallengeCount( ... )
    if self.mFBCacheData:getMaxBuyCount() <= 0 then
        ui.showFlashView({text = TR("你今日的购买次数已达上限")})
        return
    end

    local totalPrice = 0
    local count = 0
    local tempData = {
        Title = TR("购买次数"),
        BtnInfo = {
            {key = "cancle"},
            {
                key = "ok",
                clickAction = function ( layer,pSender )
                    if NetworkResData:getPlayerInfo().Diamond >= totalPrice then
                        --请求服务器购买挑战次数
                        self.mFBCacheData:requestBuyCount(count, function ( ... )
                            self.mBgLayer:refreshPlayerAttrs()
                            self.mChallengeLabel:setString(string.format(TR("挑战次数:%s%d"), ColorList.green, self.mFBCacheData:getChallengeCount()))
                        end)
                        layer:removeFromParent()
                    else
                        layer:removeFromParent()
                        ShowBuyDiamondHint()
                    end
                end
            },
        },
        DIYCallback = function ( p,parent,viewSize )
            p:showBuyCountView({
                desc            = TR("请选择购买的挑战次数"),
                maxCount        = self.mFBCacheData:getMaxBuyCount(),
                getPriceFunc    = function ( diffVal )
                    count = diffVal
                    totalPrice = 0

                    local hadBuyCount = self.mFBCacheData:getFBInfo().DailyBuyCount
                    if hadBuyCount > GuildFbFightnumBuyRelation.items_count then
                        totalPrice = count * GuildFbFightnumBuyRelation.items[GuildFbFightnumBuyRelation.items_count].useDiamond
                    else
                        local start = hadBuyCount
                        for i = 1, count do
                            start = start + 1
                            if start > GuildFbFightnumBuyRelation.items_count then
                                totalPrice = totalPrice + GuildFbFightnumBuyRelation.items[GuildFbFightnumBuyRelation.items_count].useDiamond
                            else
                                totalPrice = totalPrice + GuildFbFightnumBuyRelation.items[start].useDiamond
                            end
                        end
                    end
                    
                    return {{
                            resourceTypeSub = ResourcetypeSub.eDiamond,
                            modelId         = 0,
                            num             = totalPrice,
                        }}
                end
            })
        end 
    }

    --创建购买界面
    local layer = require("Common.CommonPopLayer").new(tempData)
    layer:setLocalZOrder(10)
    self:addChild(layer)
end

function GuildFBScene:creaetOpreateBtn( ... )
    local btnInfo = {
        {
            normalImage = "ghfb_24.png",
            position    = cc.p(70, 590),
            clickAction = function ( ... )
                local layer = require("Guild.GuildFB.GuildFBStoreLayer").new(function ( ... )
                    
                end)
                self:addChild(layer)
            end
        },
        {
            normalImage = "ghfb_22.png",
            position    = cc.p(200, 590),
            clickAction = function ( ... )
                local layer = require("Guild.GuildFB.GuildFBRankLayer").new()
                self:addChild(layer)
            end
        },
        {
            normalImage = "ghfb_23.png",
            position    = cc.p(330, 590),
            clickAction = function ( ... )
                local score = self.mFBCacheData:getChapterInfo().Score
                local layer = require("Guild.GuildFB.GuildFBRewardLayer").new(score)
                self:addChild(layer)
            end,
            redDotModuleId = ModuleSub.eGuildFBPoints,
        },
    }

    for i,v in ipairs(btnInfo) do
        local tempBtn = ui.newButton(v)
        self.mNodeRoot:addChild(tempBtn)

        if v.redDotModuleId then
            local function dealRedDotVisible(redDotSprite)
                local isVisible = NetworkResData:getRedDotInfoById(ModuleSub.eGuildFBPoints) > 0
                redDotSprite:setVisible(isVisible)
            end

            local tempSprite = ui.createBubble({position = cc.p(tempBtn:getContentSize().width * 0.8, tempBtn:getContentSize().height * 0.8)})
            tempBtn:addChild(tempSprite)

            Notification:registerAutoObserver(tempSprite, dealRedDotVisible, EventsName.eRedDotPrefix..tostring(ModuleSub.eGuildFBPoints))
            dealRedDotVisible(tempSprite)
        end
    end
end

function GuildFBScene:createListView( ... )
    self.mListSize = cc.size(self.mSize.width, 500)
    self.mCellSize = cc.size(320, self.mListSize.height)

    self.mListView = ccui.ListView:create()
    self.mListView:setDirection(ccui.ScrollViewDir.horizontal)
    self.mListView:setBounceEnabled(true)
    self.mListView:setContentSize(self.mListSize)
    self.mListView:setPosition(cc.p(0, 40))
    self.mNodeRoot:addChild(self.mListView)
end

function GuildFBScene:createCellItem( data, chapterInfo )
    local layout = ccui.Layout:create()
    layout:setContentSize(self.mCellSize)

    local chatperSprite = ui.newSprite(string.format("%s.png", data.pic))
    chatperSprite:setPosition(cc.p(self.mCellSize.width / 2, self.mCellSize.height / 2))
    layout:addChild(chatperSprite)

    local skeletonNode = figure.createFigure({
        heroModelID = data.heroID,
        parent      = layout,
        scale       = 0.8,
        position    = cc.p(self.mCellSize.width / 2, 100),
        shadow      = true,
    })

    local tempSprite = ui.newSprite("ghfb_3.png")
    tempSprite:setPosition(cc.p(90, self.mCellSize.height - 40))
    layout:addChild(tempSprite)

    local chapterLabel = ui.newLabel({
        text        = string.format(TR("第%d章"), data.chapterID),
        font        = _FONT_PANGWA,
        size        = 28,
        color       = cc.c3b(232, 190, 65),
        needOutLine = true,
    })
    chapterLabel:setAnchorPoint(cc.p(0, 0.5))
    chapterLabel:setPosition(cc.p(30, self.mCellSize.height - 40))
    layout:addChild(chapterLabel)

    tempSprite = ui.newSprite("c_20.png")
    tempSprite:setPosition(cc.p(self.mCellSize.width / 2, self.mCellSize.height - 90))
    layout:addChild(tempSprite)

    local chapterNameLabel = ui.newLabel({
        text        = data.name,
        font        = _FONT_PANGWA,
        size        = 26,
        needOutLine = true,
    })
    chapterNameLabel:setPosition(cc.p(self.mCellSize.width / 2, self.mCellSize.height - 80))
    layout:addChild(chapterNameLabel)

    if data.chapterID == chapterInfo.ChapterId then
        if chapterInfo.percent >= 1 then
            local remindLabel = ui.newLabel({
                text        = TR("恭喜已经通关了!"),
                font        = _FONT_PANGWA,
                size        = 24,
                needOutLine = true,
            })
            remindLabel:setPosition(cc.p(self.mCellSize.width / 2, 40))
            layout:addChild(remindLabel)
        else
            local remindLabel = ui.newLabel({
                text        = TR("攻略进度"),
                font        = _FONT_PANGWA,
                size        = 24,
                needOutLine = true,
            })
            remindLabel:setPosition(cc.p(self.mCellSize.width / 2, 65))
            layout:addChild(remindLabel)
    
            local progressNode = require("Common.ProgressBar").new({
                barImage    = "xyzy_17.png",
                bgImage     = "xyzy_16.png",
                currValue   = 100 * chapterInfo.percent,
                maxValue    = 100,
                barType     = ProgressBarType.eHorizontal,
                needLabel   = true,
                font        = _FONT_PANGWA,
                size        = 30,
                color       = ColorList.ccWhite,
            })
            progressNode:setScale(0.5)
            progressNode:setPosition(cc.p(self.mCellSize.width / 2, 30))
            layout:addChild(progressNode)
        end

        if self.mGuildInfo.Lv < data.needGuildLv then
            local needGuildLvLabel = ui.newLabel({
                text        = string.format(TR("需要公会等级:%d"), data.needGuildLv),
                font        = _FONT_PANGWA,
                size        = 22,
                color       = ColorList.ccRed,
                needOutLine = true,
            })
            needGuildLvLabel:setPosition(cc.p(self.mCellSize.width / 2, 100))
            layout:addChild(needGuildLvLabel)
        end

        layout:setTouchEnabled(true)
        layout:addTouchEventListener(function ( pSender, eventType )
            if eventType == ccui.TouchEventType.ended then
                if self.mGuildInfo.Lv < data.needGuildLv then
                    ui.showFlashView({text = string.format(TR("需要公会等级:%d"), data.needGuildLv)})
                    return
                end

                if chapterInfo.percent >= 1 then
                    ui.showFlashView({text = TR("你已经通关了哦,请耐心等待新的关卡！")})
                    return
                end

                local layer = require("Guild.GuildFB.GuildFBChallengeLayer").new(self.mFBCacheData)
                self:addChild(layer)
            end
        end)
    else
        if self.mGuildInfo.Lv < data.needGuildLv then
            local needGuildLvLabel = ui.newLabel({
                text        = string.format(TR("需要公会等级:%d"), data.needGuildLv),
                font        = _FONT_PANGWA,
                size        = 22,
                color       = ColorList.ccRed,
                needOutLine = true,
            })
            needGuildLvLabel:setPosition(cc.p(self.mCellSize.width / 2, 70))
            layout:addChild(needGuildLvLabel)
        end

        local remindStr = ""
        if data.chapterID < chapterInfo.ChapterId then
            remindStr = TR("恭喜已经通关了!")
        elseif data.chapterID > chapterInfo.ChapterId then
            remindStr = TR("章节暂未开启!")
        end
        
        local remindLabel = ui.newLabel({
            text        = remindStr,
            font        = _FONT_PANGWA,
            size        = 24,
            needOutLine = true,
        })
        remindLabel:setPosition(cc.p(self.mCellSize.width / 2, 40))
        layout:addChild(remindLabel)
    end

    local status, tips = self.mFBCacheData:getFirstPassReward(data.chapterID)
    if status < 3 then
        local tempBtn = self:craeteChapterFirstPassBox(status, data)
        layout:addChild(tempBtn)
    else
        status, tips = self.mFBCacheData:getPassReward(data.chapterID)
        if status < 3 then
            local tempBtn = self:craeteChapterPassBox(status, data)
            layout:addChild(tempBtn)
        end
    end
    return layout
end

-- 创建章节首通奖励的宝箱
function GuildFBScene:craeteChapterFirstPassBox( status, data )
    -- 创建宝箱奖励的图片
    local boxImageFiles = {[1] = "c_105.png", [2] = "c_105.png", [3] = "c_103.png"}

    local boxBtn
    boxBtn = ui.newButton({
        normalImage = boxImageFiles[status],
        clickAction = function (  )
            local status, tips = self.mFBCacheData:getFirstPassReward(data.chapterID)
            if status == 2 then
                self.mFBCacheData:requestGetPassReward(data.chapterID, 1, function ( ... )
                    status, tips = self.mFBCacheData:getPassReward(data.chapterID)
                    if status < 3 then
                        local parent = boxBtn:getParent()
                        parent:removeChild(boxBtn)

                        local tempBtn = self:craeteChapterPassBox(status, data)
                        parent:addChild(tempBtn)
                    end
                end)
            else
                local messageBoxLayer = require("Common.MessageBoxLayer").new({
                    bgImage         = "c_43.png",
                    closeBtnImage   = "c_15.png",
                    title           = TR("奖励"),
                    middleBtnTitle  = TR("确定"),
                })
                self:addChild(messageBoxLayer)
                messageBoxLayer:showGetGameResoureList(data.firstReward, tips)
            end
        end
    })
    boxBtn:setPosition(cc.p(self.mCellSize.width * 0.85, 140))

    local tempLabel = ui.newLabel({
        text        = TR("首通奖励"),
        color       = ColorList.ccGreen,
        font        = _FONT_PANGWA,
        needOutLine = true,
        size        = 20,
    })
    tempLabel:setPosition(cc.p(boxBtn:getContentSize().width / 2, boxBtn:getContentSize().height * 0.95))
    boxBtn:addChild(tempLabel)
    
    if status == 2 then
        ui.createShakeAction(boxBtn)
    end
    return boxBtn
end

-- 创建通过章节的宝箱
function GuildFBScene:craeteChapterPassBox( status, data )
    local boxImageFiles = {[1] = "c_106.png", [2] = "c_106.png", [3] = "c_104.png"}

    local boxBtn
    boxBtn = ui.newButton({
        normalImage = boxImageFiles[status],
        clickAction = function (  )
            local status, tips = self.mFBCacheData:getPassReward(data.chapterID)
            if status == 2 then
                self.mFBCacheData:requestGetPassReward(data.chapterID, 2, function ( ... )
                    boxBtn:removeFromParent()
                end)
            else
                local messageBoxLayer = require("Common.MessageBoxLayer").new({
                    bgImage             = "c_43.png",
                    closeBtnImage       = "c_15.png",
                    title               = TR("奖励"),
                    middleBtnTitle      = TR("确定"),
                })
                self:addChild(messageBoxLayer)
                messageBoxLayer:showGetGameResoureList(data.clearanceReward, tips)
            end
        end
    })
    boxBtn:setPosition(cc.p(self.mCellSize.width * 0.85, 140))
    
    local tempLabel = ui.newLabel({
        text        = TR("通关奖励"),
        color       = ColorList.ccGreen,
        font        = _FONT_PANGWA,
        needOutLine = true,
        size        = 20,
    })
    tempLabel:setPosition(cc.p(boxBtn:getContentSize().width / 2, boxBtn:getContentSize().height * 0.95))
    boxBtn:addChild(tempLabel)

    if status == 2 then
        ui.createShakeAction(boxBtn)
    end
    return boxBtn
end

function GuildFBScene:reloadData( ... )
    self.mListView:removeAllItems()
        
    local tempData = self.mFBCacheData:getChapterInfo()
    for i,v in ipairs(GuildFbChapterModel.items) do
        local tempItem = self:createCellItem(v, tempData)
        if not tolua.isnull(tempItem) then
            self.mListView:pushBackCustomItem(tempItem)
        end
    end
    self:jumpToCurChapter()
end

-- 进入到当前章节
function GuildFBScene:enterChapter( ... )
    local chapterInfo = self.mFBCacheData:getChapterInfo()
    for i,v in ipairs(GuildFbChapterModel.items) do
        if v.chapterID == chapterInfo.ChapterId then
            -- 找到当前章节
            if (self.mGuildInfo.Lv or 1) >= v.needGuildLv and (chapterInfo.percent or 0) < 1 then
                local layer = require("Guild.GuildFB.GuildFBChallengeLayer").new(self.mFBCacheData)
                self:addChild(layer)
            end
            break
        end
    end
end

-- 如果当前章节在显示区域外,则需要把它显示出来
function GuildFBScene:jumpToCurChapter( ... )
    local chapterInfo = self.mFBCacheData:getChapterInfo()
    if chapterInfo.ChapterId <= 3 then
        -- 不需要处理
        return
    end

    -- 加个容错处理
    local childCount = #self.mListView:getItems()
    local jumpIdx = cc.clampf(chapterInfo.ChapterId - 1, 0, childCount - 1)

    self.mListView:jumpToItem(jumpIdx,cc.p(0,0),cc.p(0,0))
end

return GuildFBScene