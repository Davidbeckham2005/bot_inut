--[[
	文件名：FairPvpScene.lua
	描述：万古大会主界面
	创建人：yuechunlin
	创建时间：2017.05.16
-- ]]

local FairPvpScene = class("FairPvpScene", function ( ... )
	return ui.newScene()
end)

function FairPvpScene:ctor( ... )
	self:createUI()

    self.mData = require("Challenge.FairPVP.FairCacheData")
    self.mData:init()
end

function FairPvpScene:onEnter( ... )
    self.mData:requestFairpvpData(function ( ... )
        self:dealMatchBtn()
        self:createChallengeCount()
        self:createFormationView()
    end)
end

function FairPvpScene:createUI( ... )
	-- 创建背景
    local layer = require("Common.ModalColorLayer").new({
        bgImage         = "ghfb_20.jpg",
        needDealMargin  = true,
        showPlayerAttrs = {ResourcetypeSub.eGold, ResourcetypeSub.eDiamond},
        onCloseCallback = function ( ... )
            if self.mData:getGameState() == 2 then
                self.mData:requestCancleMathch(function ( ... )
                    self.mData:clear()
                    game.replaceScene(require("Home.HomeScene").new())
                end)
            else
                self.mData:clear()
                game.replaceScene(require("Home.HomeScene").new())
            end
        end
    })
    self:addChild(layer)

    layer.mBgSprite:setTexture("xsbz_1.jpg")
    layer.mBgSprite:setTextureRect(cc.rect(0, 120, 1136, 640))

    self.mBgLayer  = layer
    self.mNodeRoot = layer.mBgSprite
    self.mSize     = layer.mBgSize

    local safeBottomLocal = self.mNodeRoot:convertToNodeSpace(cc.p(display.cx, Adapter.SafeBottom or 0)).y
    local matchHalfH = ui.getImageSize("c_76.png").height * 0.9 * 0.5
    self.mFooterY = math.max(30, safeBottomLocal + matchHalfH + 8)

	local tempBtnInfo = {
        { -- 排名
            normalImage = "c_50054.png",
            scale 		= 0.85,
            position    = cc.p(60, self.mSize.height * 0.92),
            clickAction = function()
                local tempLayer = require("Challenge.FairPVP.FairPvpRankLayer").new()
                self:addChild(tempLayer)
            end
        },
        {
            normalImage = "c_50051.png",
            position    = cc.p(160, self.mSize.height * 0.92),
            scale       = 0.85,
            clickAction = function()
                local layer = require("GodDomain.GodDomainExchangeLayer").new(function (  )
                    if self.mBgLayer.refreshPlayerAttrs then
                        self.mBgLayer:refreshPlayerAttrs()
                    end
                end)
                self:addChild(layer)
            end,
        },
        { -- 奖励
            normalImage = "c_50055.png",
            scale 		= 0.85,
            moduleId    = ModuleSub.eFairpvp,
            position    = cc.p(260, self.mSize.height * 0.92),
            clickAction = function()
                local tempLayer = require("Challenge.FairPVP.FairPvpRewardLayer").new(function ( ... )
                    self.mBgLayer:refreshPlayerAttrs()
                end)
                self:addChild(tempLayer)
            end
        },
        {-- 战报
            normalImage = "c_76.png",
            text        = "Chiến Báo",
            fontSize    = 18,
            scale       = 0.72,
            position    = cc.p(360, self.mSize.height * 0.92),
            clickAction = function()
                local tempLayer = require("Challenge.FairPVP.FairPvpBattleRecordLayer").new()
                self:addChild(tempLayer)
            end
        },
        { -- 奖励预览
            normalImage = "dwdh_11.png",
            position    = cc.p(460, self.mSize.height * 0.92),
            clickAction = function()
                local tempLayer = require("Challenge.FairPVP.FairPvpRewardPreviewLayer").new()
                self:addChild(tempLayer)
            end
        },
        { -- 规则
            normalImage = "zh_4.png",
            position    = cc.p(560, self.mSize.height * 0.91),
            clickAction = function()
            	require("Data.Rule")
                ui.showRole(RuleDescription.eFairPvp)
            end
        },
    }
    for _, v in ipairs(tempBtnInfo) do
        local tempBtn = ui.newButton(v)
        self.mNodeRoot:addChild(tempBtn)

        -- 小红点逻辑
        if v.moduleId then
            local btnSize = tempBtn:getContentSize()
            local function dealRedDotVisible(redDotSprite)
                local isOpen = NetworkResData:modulePlayerIsOpen(v.moduleId)
                if not isOpen then
                    redDotSprite:setVisible(false)
                    return
                end
    
                local redDotData = NetworkResData:getRedDotInfoById(v.moduleId)
                redDotSprite:setVisible(redDotData >= 1)
            end
    
            local tempSprite = ui.createBubble({position = cc.p(btnSize.width - 30, btnSize.height - 30)})
            tempBtn:addChild(tempSprite)
    
            local eventNames = {EventsName.eRedDotPrefix .. tostring(v.moduleId) }
            Notification:registerAutoObserver(tempSprite, dealRedDotVisible, eventNames)
            dealRedDotVisible(tempSprite)
        end
    end

    -- 提示性文字
    self.mDescLabel = ui.newLabel({
        text            = TR("拖动椭圆可以更改阵容"),
        size            = 22,
        font            = _FONT_PANGWA,
        outlineColor    = ColorList.ccOranger
    })
    self.mDescLabel:setScale(0.9)
    self.mDescLabel:setPosition(cc.p(self.mSize.width * 0.26, self.mFooterY))
    self.mNodeRoot:addChild(self.mDescLabel)

    self.mDescLabel:runAction(cc.RepeatForever:create(cc.Sequence:create(
        cc.ScaleTo:create(1,1),
        cc.ScaleTo:create(1,0.9)
    )))

    -- 匹配时间
    self.mMatchTimeLabel = ui.newLabel({
        text        = "",
        font        = _FONT_PANGWA,
        needOutLine = true,
        size        = 20,
    })
    self.mMatchTimeLabel:setPosition(cc.p(self.mSize.width * 0.26, self.mFooterY))
    self.mNodeRoot:addChild(self.mMatchTimeLabel)

    -- 匹配按钮
    self.mMatchBtn = ui.newButton({
        normalImage = "c_76.png",
        text        = "",
        fontSize    = 22,
        scale       = 0.9,
        clickAction = function ( pSender, eventType )
            self:onClick()
        end
    })
    self.mMatchBtn:setPosition(cc.p(self.mSize.width / 2, self.mFooterY))
    self.mNodeRoot:addChild(self.mMatchBtn)

    self:registerEvent()
end

-- 挑战次数的显示
function FairPvpScene:createChallengeCount( ... )
    local tempSprite = ui.newSprite("c_20.png")
    tempSprite:setPosition(cc.p(self.mSize.width * 0.65, self.mFooterY))
    tempSprite:setScale(1.2)
    self.mNodeRoot:addChild(tempSprite)

    local ChallengeCntLabel = ui.newLabel({
        text        = string.format(TR("挑战次数:%s%d"), ColorList.green, self.mData:getFightCount()),
        font        = _FONT_PANGWA,
        needOutLine = true,
        size        = 22,
    })
    ChallengeCntLabel:setPosition(cc.p(self.mSize.width * 0.63, self.mFooterY))
    self.mNodeRoot:addChild(ChallengeCntLabel)

    local function createBuyCntView( ... )
        local perPrice = AnalysisStrResList(FairpvpConfig.items[1].addChallengeNum)[1]
        local totalPrice = clone(perPrice)
        local buyCount = 0

        local tempData = {
            Title = TR("购买次数"),
            BtnInfo = {
                {key = "cancle"},
                {
                    key         = "ok",
                    clickAction = function ( layer, pSender )
                        layer:removeFromParent()
                        if GetResourceCount(totalPrice.resourcetypeSub, totalPrice.modelId) >= totalPrice.count then
                            self.mData:requestBuyCount(buyCount, function ( ... )
                                ChallengeCntLabel:setString(string.format(TR("挑战次数:%s%d"), ColorList.green, self.mData:getFightCount()))
                                self.mBgLayer:refreshPlayerAttrs()
                            end)
                        else
                            showGoodsNotEnough(totalPrice.resourcetypeSub, totalPrice.modelId)
                        end
                    end
                },
            },
            DIYCallback = function ( p,parent,viewSize )
                p:showBuyCountView({
                    desc         = TR("请选择购买的斗武次数"),
                    maxCount     = 99,
                    getPriceFunc = function ( diffVal )
                        buyCount = diffVal
                        totalPrice.count = buyCount * perPrice.count

                        return string.format(TR("总价{%s}%s%d"), getDaibiImage(totalPrice.resourcetypeSub, totalPrice.modelId), 
                            ColorList.green, totalPrice.count)
                    end
                })
            end 
        }
    
        --创建购买界面
        local layer = require("Common.CommonPopLayer").new(tempData)
        layer:setLocalZOrder(10)
        self:addChild(layer)
    end

    local tempAddCntBtn = ui.newButton({
        normalImage = "dwdh_20.png",
        clickAction = function ( ... )
            createBuyCntView()
        end
    })
    tempAddCntBtn:setPosition(cc.p(self.mSize.width * 0.72, self.mFooterY))
    self.mNodeRoot:addChild(tempAddCntBtn)
end

function FairPvpScene:dealMatchBtn( ... )
    local gameState = self.mData:getGameState()
    local tempBtnStr = (gameState < 2 and TR("开始匹配") or TR("取消匹配"))
    if self.mData:isTruce() then
        tempBtnStr = TR("休战中..")
    end
    self.mMatchBtn:setTitleText(tempBtnStr)

    self.mDescLabel:setVisible(gameState < 2)
    self.mMatchTimeLabel:setVisible(gameState >= 2)

    if gameState >= 2 then
        self.mMatchTimeLabel:stopAllActions()
        local time = NetworkResData:getCurrentTime()
        schedule(self.mMatchTimeLabel, function ( ... )
            local diffVal = NetworkResData:getCurrentTime() - time
            local tempStr = string.format(TR("匹配中:%s%s"), ColorList.green, formatTime(diffVal))
            self.mMatchTimeLabel:setString(tempStr)
        end, 1)
    else
        self.mMatchTimeLabel:setString("")
        self.mMatchTimeLabel:stopAllActions()
    end
end

function FairPvpScene:onClick(  )
    if self.mData:isTruce() then
        ui.showFlashView({text = TR("正在休战中!")})
        return
    end

    if not self.mData:canMatch() then
        ui.showFlashView({text = TR("必须每个位置全部上阵了学员,才能开始匹配哦!")})
        return
    end

    if self.mData:getFightCount() < 1 then
        ui.showFlashView({text = TR("挑战次数不足，请购买!")})
        return
    end

    if self.mData:getGameState() < 2 then
        self.mData:reuqestStartMatch(function (isSuccess, matchVal)
            self:dealMatchBtn()
            if isSuccess and matchVal and matchVal.MatchPushData and not tolua.isnull(self) then
                performWithDelay(self, function()
                    if not tolua.isnull(self) then
                        self.mData:setGameState(0)
                        self:dealMatchBtn()
                        Notification:postNotification(EventsName.eFairPvp, matchVal.MatchPushData)
                    end
                end, 0.8)
            end
        end)
    else
        self.mData:requestCancleMathch(function (isSuccess)
            self:dealMatchBtn()
        end)
    end
end

-- 注册接受推送消息
function FairPvpScene:registerEvent(  )
    local function recevieFunc( node, pushData )
        local tempPlayerInfo = NetworkResData:getPlayerInfo()
        local leftInfo = {
            Name            = tempPlayerInfo.PlayerName,
            Lv              = tempPlayerInfo.Lv,
            HeroModelId     = tempPlayerInfo.HeadImageId,
            FashionModelId  = tempPlayerInfo.FashionModelId,
            ServerName      = NetworkResData:getServerInfo().ServerName,
            Score           = self.mData:getInfo().SeasonFightScore,
        }

        tempPlayerInfo = cjson.decode(pushData)
        local rightInfo = {
            Name            = tempPlayerInfo.TargetName,
            Lv              = tempPlayerInfo.TargetLv,
            HeroModelId     = tempPlayerInfo.TargetHeadImageId,
            FashionModelId  = tempPlayerInfo.TargetFashionModelId,
            ServerName      = tempPlayerInfo.TargetZone,
            Score           = tempPlayerInfo.TargetBeforeSeasonFightScore,
        }
        self:showFightInfo(leftInfo, rightInfo, function ( ... )
            self.mData:requestGetFightInfo(tempPlayerInfo.BattleReportId, function ( response )
                self:startBattle(response, rightInfo)
            end)
        end)
    end
    Notification:registerAutoObserver(self.mNodeRoot, recevieFunc, EventsName.eFairPvp)
end

-- 创建一个学员的显示
function FairPvpScene:createHeroView( slotId, heroInfo )
    local HeroSkeleton = class("HeroSkeleton", function ( ... )
        local tempNode = ccui.Widget:create()
        tempNode:setAnchorPoint(cc.p(0.5, 0.5))
        return tempNode
    end)

    function HeroSkeleton:ctor( slotId, heroInfo, clickFunc )
        self.mSlotId = slotId
        self.mHeroInfo = heroInfo
        self.mClickFunc = clickFunc

        local tempSprite = ui.newSprite("bz_1.png")
        self.mSize = tempSprite:getContentSize()
        self:setContentSize(self.mSize)

        tempSprite:setPosition(cc.p(self.mSize.width / 2, self.mSize.height / 2 - 10))
        self:addChild(tempSprite, -2)

        -- 添加编号的显示
        local indexBgSprite = ui.newSprite("syzb_49.png")
        indexBgSprite:setPosition(cc.p(30, 200))
        self:addChild(indexBgSprite, 50)

        self.mSlotLabel = ui.newLabel({
            text        = tostring(slotId),
            font        = _FONT_PANGWA,
            needOutLine = true,
            size        = 24,
        })
        self.mSlotLabel:setPosition(cc.p(30, 200))
        self:addChild(self.mSlotLabel, 50)

        if heroInfo and next(heroInfo) then
            self:setHero(heroInfo)
        else
            self:setEmpty()
        end
    end

    function HeroSkeleton:getHeroInfo( ... ) return self.mHeroInfo end
    function HeroSkeleton:setHeroInfo( heroInfo ) self.mHeroInfo = heroInfo end
    function HeroSkeleton:getHeroSlotId( ... ) return self.mSlotId end
    function HeroSkeleton:setHeroSlotId( slotId ) 
        self.mSlotId = slotId
        self.mSlotLabel:setString(tostring(slotId))
    end

    function HeroSkeleton:setHero( heroInfo )
        self.mHeroInfo = heroInfo

        if not tolua.isnull(self.mAddHerobtn) then self.mAddHerobtn:removeFromParent() end
        if not tolua.isnull(self.mSkeleton) then self.mSkeleton:removeFromParent() end

        local tempModel
        if heroInfo.type == 4 then
            local mainSlot = NetworkResData:getMainSlotInfo()
            tempModel = mainSlot and HeroModel.items[mainSlot.HeroModelId]
        else
            tempModel = HeroModel.items[heroInfo.heroModelId]
        end
        if not tempModel then
            self:setEmpty()
            return
        end

        local figureName = tempModel.largePic
        if tempModel.specialType == 255 and heroInfo.type == 4 then
            local tempFashionModel = FashionModel.items[heroInfo.heroModelId]
            if tempFashionModel then
                figureName = tempFashionModel.actionPic
            end
        end
        -- 学员骨骼动画
        self.mSkeleton = figure.createFigure({
            figureName   = figureName,
            parent       = self,
            position     = cc.p(self.mSize.width / 2, self.mSize.height / 2),
            scale        = 0.5,
            zorder       = -1,
            buttonAction = function()
                local _ = self.mClickFunc and self.mClickFunc(self)
            end,
        })

        -- 名字标签 (horizontal ribbon above hero so Vietnamese names never truncate vertically)
        if tolua.isnull(self.mNameLabel) then
            self.mNameSprite = ui.newSprite("bz_2.png")
            self.mNameSprite:setRotation(-90)
            self.mNameSprite:setPosition(cc.p(self.mSize.width / 2 + 12, 200))
            self:addChild(self.mNameSprite, 5)

            self.mNameLabel = ui.newLabel({
                text        = tempModel.name or "",
                color       = GetColorByQuality(tempModel.quality, 1, true),
                font        = _FONT_PANGWA,
                needOutLine = true,
                size        = 18,
            })
            self.mNameLabel:setPosition(cc.p(self.mSize.width / 2 + 12, 200))
            self:addChild(self.mNameLabel, 6)
        else
            self.mNameLabel:setString(GetColorByQuality(tempModel.quality, 2, true) .. (tempModel.name or ""))
        end
        if not tolua.isnull(self.mNameLabel) then
            local nw = self.mNameLabel:getContentSize().width or 0
            local maxNameW = 142
            self.mNameLabel:setScale((nw > maxNameW and nw > 0) and (maxNameW / nw) or 1)
        end
        
        -- 等级
        if tolua.isnull(self.mLvLabel) then
            self.mLvLabel = ui.newLabel({
                text        = string.format((TR("等级:").."%d"), heroInfo.Lv),
                size        = 20,
                color       = ColorList.ccLabelText,
                font        = _FONT_PANGWA,
                needOutLine = true,
            })
            self.mLvLabel:setPosition(cc.p(self.mSize.width / 2, self.mSize.height / 2 + 4))
            self:addChild(self.mLvLabel, 5)
        else
            self.mLvLabel:setString(string.format((TR("等级:").."%d"), heroInfo.Lv))
        end
        
        -- 战力
        if tolua.isnull(self.mFAPLabel) then
            self.mFAPLabel = ui.newLabel({
                text        = string.format((TR("战力:").. "{00FF00}%s"), NumberToBigUnit(heroInfo.FAP)),
                size        = 20,
                color       = ColorList.ccLabelText,
                font        = _FONT_PANGWA,
                needOutLine = true,
            })
            self.mFAPLabel:setPosition(cc.p(self.mSize.width / 2, self.mSize.height / 2 - 20))
            self:addChild(self.mFAPLabel, 5)
        else
            self.mFAPLabel:setString(string.format((TR("战力:").. "{00FF00}%s"), NumberToBigUnit(heroInfo.FAP)))
        end
    end

    function HeroSkeleton:setHeroFashion( fashionModelId )
        local tempModel = HeroModel.items[NetworkResData:getMainSlotInfo().HeroModelId]
        local figureName = tempModel.largePic
        if ModelIdIsValid(fashionModelId) then
            local tempFashionModel = FashionModel.items[fashionModelId]
            if tempFashionModel then
                figureName = tempFashionModel.actionPic
            end
        end

        if not tolua.isnull(self.mSkeleton) then
            self.mSkeleton:removeFromParent()
        end
        
        -- 学员骨骼动画
        self.mSkeleton = figure.createFigure({
            figureName   = figureName,
            parent       = self,
            position     = cc.p(self.mSize.width / 2, self.mSize.height / 2),
            scale        = 0.5,
            zorder       = -1,
            buttonAction = function()
                local _ = self.mClickFunc and self.mClickFunc(self)
            end,
        })
    end

    function HeroSkeleton:setEmpty( )
        self.mHeroInfo = nil

        if not tolua.isnull(self.mSkeleton) then self.mSkeleton:removeFromParent() end
        if not tolua.isnull(self.mNameSprite) then self.mNameSprite:removeFromParent() end
        if not tolua.isnull(self.mNameLabel) then self.mNameLabel:removeFromParent() end
        if not tolua.isnull(self.mLvLabel) then self.mLvLabel:removeFromParent() end
        if not tolua.isnull(self.mFAPLabel) then self.mFAPLabel:removeFromParent() end

        self.mAddHerobtn = ui.newButton({
            normalImage = "c_58.png",
            scale       = 2,
            clickAction = function ( ... )
                local _ = self.mClickFunc and self.mClickFunc(self)
            end
        })
        self.mAddHerobtn:setPosition(cc.p(self.mSize.width / 2, self.mSize.height / 2 + 40))
        self.mAddHerobtn:setOpacity(100)
        self:addChild(self.mAddHerobtn)

        local array = {
            cc.Spawn:create({
                cc.ScaleTo:create(1, 2.2),
                cc.FadeTo:create(1, 255)
            }),
            cc.Spawn:create({
                cc.ScaleTo:create(1, 2),
                cc.FadeTo:create(1, 100)
            }),
        }
        self.mAddHerobtn:runAction(cc.RepeatForever:create(cc.Sequence:create(array)))
    end

    local function onClickChange( heroSkeleton )
        local function callBack( modelId )
            self.mData:requestComBatHero(heroSkeleton:getHeroSlotId(), modelId, function ( ... )
                if ModelIdIsValid(modelId) then
                    heroSkeleton:setHero(FairpvpHeroNpc.items[modelId])
                else
                    heroSkeleton:setEmpty()
                end
            end)
        end

        local tempLayer = require("Challenge.FairPVP.FairPvpSelectedHeroLayer").new(heroSkeleton:getHeroSlotId(), callBack)
        self:addChild(tempLayer)
    end

    local function onClickCheck( heroSkeleton )
        local heroInfo = heroSkeleton:getHeroInfo()

        local heroModelId = heroInfo.heroModelId
        if heroSkeleton:getHeroSlotId() == 1 and heroInfo.type == 4 then
            heroModelId = NetworkResData:getMainSlotInfo().HeroModelId
        end

        local tempData = {
            AP          = heroInfo.AP,
            DEF         = heroInfo.DEF,
            HP          = heroInfo.HP,
            HeroModelId = heroModelId,
            Id          = heroModelId,
            Lv          = heroInfo.Lv,
            Step        = heroInfo.step,
            FSP         = heroInfo.FSP,
        }
        local tempLayer = require("Hero.HeroInforLayer").new({data = tempData})
        self:addChild(tempLayer)
    end

    local function onClickFashion( heroSkeleton )
        local function callBack( fashionModelId )
            local modelId = fashionModelId
            if not ModelIdIsValid(modelId) then
                modelId = NetworkResData:getMainSlotInfo().HeroModelId
            end

            self.mData:requestComBatHero(heroSkeleton:getHeroSlotId(), modelId, function ( ... )
                heroSkeleton:setHeroFashion(fashionModelId)
            end)
        end

        local tempLayer = require("Challenge.FairPVP.FairPvpSelectedFashionLayer").new(callBack)
        self:addChild(tempLayer)
    end

    local function showMenu( heroSkeleton )
        local tempHeroInfo = heroSkeleton:getHeroInfo()
        if not tempHeroInfo or not next(tempHeroInfo) then
            onClickChange(heroSkeleton)
            return
        end

        local tempBtnList = {
            {
                normalImage = "c_8.png",
                text        = TR("查 看"),
                clickAction = function ( ... )
                    self.mMenu:removeFromParent()

                    onClickCheck(heroSkeleton)
                end
            }
        }

        if tempHeroInfo and 
            HeroModel.items[tempHeroInfo.heroModelId] and 
            HeroModel.items[tempHeroInfo.heroModelId].specialType ~= 255 then
            table.insert(tempBtnList, {
                normalImage = "c_8.png",
                text        = TR("更 换"),
                clickAction = function ( ... )
                    self.mMenu:removeFromParent()

                    if not self.mData:canOpreateFormation() then
                        ui.showFlashView({text = TR("先取消匹配再来更换吧！")})
                        return
                    end

                    onClickChange(heroSkeleton)
                end
            })
        end

        -- 只需要判断类型，即可判断是否是主角，是否需要更换时装安妞
        if tempHeroInfo.type == 1 or tempHeroInfo.type == 4 then
            table.insert(tempBtnList, {
                normalImage = "c_8.png",
                text        = TR("时 装"),
                clickAction = function ( ... )
                    self.mMenu:removeFromParent()

                    if not self.mData:canOpreateFormation() then
                        ui.showFlashView({text = TR("先取消匹配再来穿时装吧！")})
                        return
                    end

                    onClickFashion(heroSkeleton)
                end
            })
        end

        if not tolua.isnull(self.mMenu) then
            self.mMenu:removeFromParent()
        end

        self.mMenu = ui.newScale9Sprite("gh_108.png")
        self.mMenu:setAnchorPoint(cc.p(0, 1))
        self.mMenu:setPreferredSize(cc.size(140, #tempBtnList * 54))
        self.mNodeRoot:addChild(self.mMenu, 25)

        local x,y = heroSkeleton:getPosition()
        self.mMenu:setPosition(cc.p(x + 40, y + 100))
        self.mMenu:stopAllActions()

        for i, v in ipairs(tempBtnList) do
            local tempBtn = ui.newButton(v)
            tempBtn:setScale(0.8)
            tempBtn:setPosition(cc.p(85, 30 + (i - 1) * 50))
            self.mMenu:addChild(tempBtn)
        end

        self.mMenu:runAction(cc.Sequence:create(
            cc.DelayTime:create(3),
            cc.FadeOut:create(0.1),
            cc.RemoveSelf:create()))
    end

    return HeroSkeleton.new(slotId, heroInfo, showMenu)
end

-- 根据slotId获取所在的坐标
function FairPvpScene:getPointBySlotId( slotId )
    local tempPoint = {
        cc.p(self.mSize.width * 0.23, 350),
        cc.p(self.mSize.width * 0.53, 350),
        cc.p(self.mSize.width * 0.83, 350),
        cc.p(self.mSize.width * 0.17, 150),
        cc.p(self.mSize.width * 0.47, 150),
        cc.p(self.mSize.width * 0.77, 150),
    }
    return tempPoint[slotId]
end

-- 根据slotId获取对应学员的Zorder
function FairPvpScene:getZOrderBySlotId( slotId )
    local tempZOrder = {
        5, 5, 5, 6, 6, 6
    }
    return tempZOrder[slotId]
end

-- 创建阵容显示
function FairPvpScene:createFormationView( ... )
    local tempFormation = self.mData:getFormation()

    --  学员的节点
    self.mHeroNodeList = {}
    for slotId = 1, 6 do
        local key = string.format("Formation%d", slotId)
        local tempHeroModelId = tempFormation[key]
        local heroInfo = FairpvpHeroNpc.items[tempHeroModelId]

        local tempHeroNode = self:createHeroView(slotId, heroInfo)
        tempHeroNode:setPosition(self:getPointBySlotId(slotId))
        tempHeroNode:setLocalZOrder(self:getZOrderBySlotId(slotId))
        self.mNodeRoot:addChild(tempHeroNode)

        table.insert(self.mHeroNodeList, tempHeroNode)
    end

    self:registerMoveEvent()
end

-- 注册移动事件,来交换学员的上阵顺序
function FairPvpScene:registerMoveEvent( ... )
    -- 回原位
    local function reSetPoint( nodeList )
        for _, node in ipairs(nodeList) do
            local tempPoint = self:getPointBySlotId(node:getHeroSlotId())

            node:runAction(cc.Sequence:create(
                cc.MoveTo:create(0.15, tempPoint),
                cc.CallFunc:create(function ( ... )
                    node:setLocalZOrder(self:getZOrderBySlotId(node:getHeroSlotId()))
                end)
            ))
        end
    end

    -- 交换顺序
    local function swapSort( l, r )
        local lSlotId = l:getHeroSlotId()
        local rSlotId = r:getHeroSlotId()

        local tempSortList = {}
        local tempFormation = self.mData:getFormation()
        for slotId = 1, 6 do
            table.insert(tempSortList, tempFormation[string.format("Formation%d", slotId)])
        end

        local tempSlotId = tempSortList[lSlotId]
        tempSortList[lSlotId] = tempSortList[rSlotId]
        tempSortList[rSlotId] = tempSlotId

        self.mData:requestChangeFormation(tempSortList, function ( isSuccess, response )
            if isSuccess then
                -- 交换按钮table的顺序
                l:setHeroSlotId(rSlotId)
                r:setHeroSlotId(lSlotId)

                reSetPoint({l, r})
            else
                reSetPoint({l, r})
            end
        end)
    end

    -- 处理出战顺序的移动
    local pSenderPos = cc.p(0, 0)
    local startPos = cc.p(0, 0)

    local function eventCallback( pSender, eventType )
        if eventType == ccui.TouchEventType.began then
            -- 关闭玩家的菜单
            if not tolua.isnull(self.mMenu) then
                self.mMenu:stopAllActions()
                self.mMenu:removeFromParent()
            end

            pSender:setLocalZOrder(10)
            startPos = self.mNodeRoot:convertToNodeSpace(pSender:getTouchBeganPosition())
            pSenderPos.x, pSenderPos.y = pSender:getPosition()

        elseif eventType == ccui.TouchEventType.moved then
            local movePos = self.mNodeRoot:convertToNodeSpace(pSender:getTouchMovePosition())
            local tempX = pSenderPos.x + movePos.x - startPos.x
            local tempY = pSenderPos.y + movePos.y - startPos.y
            pSender:setPosition(cc.p(tempX, tempY))

        elseif eventType == ccui.TouchEventType.canceled or eventType == ccui.TouchEventType.ended then
            local function halfRectIntersection( v )
                local pSenderSize = pSender:getContentSize()
                pSenderPos.x, pSenderPos.y = pSender:getPosition()
                local pSenderRect = cc.rect(pSenderPos.x, pSenderPos.y, pSenderSize.width, pSenderSize.height)

                local vSize = v:getContentSize()
                local vX,vY = v:getPosition()
                local vRect = cc.rect(vX, vY, vSize.width, vSize.height)

                -- 判断相交区域是否大于一半
                local intersection = cc.rectIntersection(pSenderRect, vRect)
                if intersection.width > 0 
                    and intersection.height > 0 
                    and intersection.width * intersection.height >= vSize.width * vSize.height / 2 then
                        return true
                end
                return false
            end

            if not self.mData:canOpreateFormation() then
                ui.showFlashView({text = TR("先取消匹配再来布阵吧！")})
                
                -- 回原位
                reSetPoint({pSender})
                return
            end

            for _, node in ipairs(self.mHeroNodeList) do
                if node ~= pSender and halfRectIntersection(node) then
                    swapSort(pSender, node)
                    return
                end
            end

            -- 回原位
            reSetPoint({pSender})
        end
    end

    -- 添加事件处理
    for _, node in ipairs(self.mHeroNodeList) do
        node:setTouchEnabled(true)
        node:addTouchEventListener(function(pSender, eventType)
            eventCallback(pSender, eventType)
        end)
    end
end

-- 展示对战的两个玩家的信息
function FairPvpScene:showFightInfo(left, right, callback)
    local tempLayer = require("Common.ModalColorLayer").new({
        bgImage         = "",
        needDealMargin  = false,
        closeBtnImage   = "",
    })
    self:addChild(tempLayer)

    local function createPlayerInfo( parent, info, offsetX )
        local tempSize = parent:getContentSize()
        local tempLabel = ui.newLabel{
            text        = string.format(TR("等级%d %s"), info.Lv, info.Name),
            size        = 24,
            font        = _FONT_PANGWA,
            needOutLine = true,
        }
        tempLabel:setAnchorPoint(cc.p(0, 0.5))
        tempLabel:setPosition(cc.p(70 + offsetX, tempSize.height * 0.8))
        parent:addChild(tempLabel)

        tempLabel = ui.newLabel{
            text        = TR("服务器"),
            size        = 22,
            font        = _FONT_PANGWA,
            needOutLine = true,
        }
        tempLabel:setAnchorPoint(cc.p(0, 0.5))
        tempLabel:setPosition(cc.p(70 + offsetX, tempSize.height * 0.5))
        parent:addChild(tempLabel)

        local tempSprite = ui.createLabelWithBg{
            bgFilename  = "c_12.png",
            labelStr    = info.ServerName,
            fontSize    = 22,
            fontName    = _FONT_PANGWA,
            color       = cc.c3b(0xF5, 0xC5, 0x35),
            alignType   = ui.TEXT_ALIGN_CENTER,
        }
        tempSprite:setAnchorPoint(cc.p(0, 0.5))
        tempSprite:setPosition(cc.p(155 + offsetX, tempSize.height * 0.5))
        parent:addChild(tempSprite)

        tempLabel = ui.newLabel{
            text        = TR("积分"),
            size        = 22,
            font        = _FONT_PANGWA,
            needOutLine = true,
        }
        tempLabel:setAnchorPoint(cc.p(0, 0.5))
        tempLabel:setPosition(cc.p(70 + offsetX, tempSize.height * 0.2))
        parent:addChild(tempLabel)

        tempSprite = ui.createLabelWithBg{
            bgFilename  = "c_12.png",
            labelStr    = info.Score,
            fontSize    = 22,
            fontName    = _FONT_PANGWA,
            color       = cc.c3b(0xF5, 0xC5, 0x35),
            alignType   = ui.TEXT_ALIGN_CENTER,
        }
        tempSprite:setAnchorPoint(cc.p(0, 0.5))
        tempSprite:setPosition(cc.p(155 + offsetX, tempSize.height * 0.2))
        parent:addChild(tempSprite)
    end

    local function createFigure( info )
        local tempHeroModel = HeroModel.items[info.HeroModelId]
        local figureName = tempHeroModel.largePic
        if tempHeroModel.specialType == 255 and info.FashionModelId then -- 主角
            local fashionModel = FashionModel.items[info.FashionModelId]
            if fashionModel then
                figureName = fashionModel.actionPic
            end
        end

        return figure.createFigure({
            figureName  = figureName,
            static      = true,
            scale       = 0.6,
        })
    end

    local tempInfo = {
        {
            Info   = left,
            Point1 = cc.p(0, display.cy),
            Point2 = cc.p(display.cx - 280, display.cy),
            Point3 = cc.p(0, display.cy),
            Point4 = cc.p(1, -0.2),
            BgSkewY = 180,
            OffsetX = -20,
        },
        {
            Info   = right,
            Point1 = cc.p(display.width, display.cy),
            Point2 = cc.p(display.cx + 280, display.cy),
            Point3 = cc.p(display.width, display.cy),
            Point4 = cc.p(0, -0.2),
            BgSkewY = 0,
            OffsetX = -10,
        }
    }
    for i, v in ipairs(tempInfo) do
        local tempWidget = ccui.Widget:create()
        tempWidget:setPosition(v.Point1)
        tempWidget:setAnchorPoint(cc.p(0.5, 0.5))
        tempLayer:addChild(tempWidget)

        local tempSprite = ui.newSprite("ggzj_10.png")
        local tempSize = tempSprite:getContentSize()
        tempSprite:setTextureRect(cc.rect(0, 20, tempSize.width - 80, tempSize.height - 40))
        tempSize.height = tempSize.height - 40
        tempSize.width = tempSize.width - 80
        tempWidget:setContentSize(tempSize)

        tempSprite:setRotationSkewY(v.BgSkewY)
        tempSprite:setPosition(cc.p(tempSize.width / 2, tempSize.height / 2))
        tempWidget:addChild(tempSprite)

        createPlayerInfo(tempWidget, v.Info, v.OffsetX)

        local tempSize = tempSprite:getContentSize()
        local tempFigure = createFigure(v.Info)
        tempFigure:setPosition(cc.p(tempSize.width * v.Point4.x, tempSize.height * v.Point4.y))
        tempWidget:addChild(tempFigure)

        local tempAction = {
            cc.MoveTo:create(0.25, v.Point2),
            cc.DelayTime:create(0.5),
            cc.MoveTo:create(0.25, v.Point3),
        }
        tempWidget:runAction(cc.Sequence:create(tempAction))
    end
    
    local vsSprite = cc.Sprite:create("ggzj_2.png")
    vsSprite:setScale(6)
    vsSprite:setPosition(cc.p(display.cx, display.cy))
    vsSprite:setOpacity(0)
    tempLayer:addChild(vsSprite)

    -- VS精灵动作
    local vsAction = {
        cc.Spawn:create{
            cc.ScaleTo:create(0.25, 1),
            cc.FadeIn:create(0.25),
        },
        cc.DelayTime:create(0.5),
        cc.FadeOut:create(0.25),
        cc.CallFunc:create(function()
            local _ = callback and callback()
            tempLayer:removeFromParent()
        end)
    }
    vsSprite:runAction(cc.Sequence:create(vsAction))
end

function FairPvpScene:startBattle( response, targetInfo )
    if type(response) ~= "table" then return end
    local rawFight = response.FightInfo or response
    local fightInfo = type(rawFight) == "string" and cjson.decode(rawFight) or rawFight
    if type(fightInfo) ~= "table" then return end
    local getScore = response.ChangeScore or 0
    local gameResult = response.GameResult or fightInfo.IsWinFight or 1
    local enemyInfo = targetInfo or {}

    local display = getBattleDisplayInfo(BattleType.eFairPvp)  
    require("ComBattle.BattleEntry"):startBattle({
        data        = fightInfo,
        mapId       = ConfigFunc:getBattleNodeBgList(),
        skip        = display.skip,
        tuoguan     = display.tuoguan,
        skill       = display.skill,
        callback    = function(result)
            -- 根据本地结果设置下胜利或者失败
            fightInfo.IsWinFight = gameResult
            -- 弹出结算界面
            local layer = require("Grab.FightBalanceLayer").new({
                type            = BattleType.eFairPvp,
                enemyName       = enemyInfo.Name,
                enemyZone       = enemyInfo.ServerName,
                fightValue      = fightInfo,
                score           = getScore,
                buttonFunc      = function(layer)
                    game.replaceScene(require("Challenge.FairPVP.FairPvpScene").new())
                end
            })
            cc.Director:getInstance():getRunningScene():addChild(layer, 100)
        end
    })
end

return FairPvpScene