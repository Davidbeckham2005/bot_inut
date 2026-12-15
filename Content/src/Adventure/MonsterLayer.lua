--[[
    文件名：MonsterLayer.lua
	描述: 妖王来袭
	创建人：shuaixitao
	创建时间：2015.04.14
-- ]]
local scheduler = cc.Director:getInstance():getScheduler()
local BattleDataCache = require("Adventure.BattleDataCache")

local MonsterLayer = class("MonsterLayer", function()
    local layer = cc.Layer:create()
    local function onNodeEvent(event)
        if "enter" == event then
            if layer.onEnter then
                layer:onEnter()
            end
        elseif ("enterTransitionFinish" == event) and (layer.onEnterTransitionFinish) then
            layer:onEnterTransitionFinish()
        elseif "exit" == event then
            if layer.onExit then
                layer:onExit()
            end
        end
    end
    layer:registerScriptHandler(onNodeEvent)
    return layer
end)

function MonsterLayer:ctor(titleBkg, parent)

     local background = cc.Sprite:create("changjing_rongyan_zhongjing.png")
    background:setScale(Adapter.MinScale)
    background:setPosition(Adapter.AutoPos(568, 320))
    self:addChild(background)

    self.mTitleBkg = titleBkg
    self.mParentNode = parent

    require("Config.VipModel")
    self.mVimRecoverTime = 0
    self.mBossRunAwayTime = 0
    self.mBossRunAwayTimeList = {}
    self.mOnRefreshRedDot = onRefreshRedDot
	self.mDrawBoxCallback = cbDrawBox
    self.mMaxFightCount =  VipModel.items[NetworkResData:getPlayerInfo().Vip].attackLuckBossMaxNum

    self.mLabelCurrentVim = ui.newLabel({
        text = TR("次数: 0"),
        x = 500,
        y = 30,
        size = 22,
        needOutLine = true,
        color = ColorList.ccWhite,
        align = ui.TEXT_ALIGN_CENTER,
        valign = ui.TEXT_ALIGN_CENTER,
    })
    self.mTitleBkg:addChild(self.mLabelCurrentVim)

    local btnBuyFightCount =  ui.newButton({
        normalImage = "bb_4.png",
        position = cc.p(595, 30),
        text = "+",
        fontSize = 30,
        clickAction = function()
            local totalPrice = 0
            local count = 0
            local tempData = {
                Title = TR("购买次数"),
                BtnInfo = {
                    {key = "cancle"},
                    {
                        key = "ok",
                        clickAction = function ( layer, pSender )
                            if NetworkResData:getPlayerInfo().Diamond < self.mPrice then
                                ui.showFlashView({parent = self.mParentNode,text = TR("钻石不足")})
                                ShowBuyDiamondHint()
                                return
                            end
                                --请求服务器购买挑战次数
                            self:requestBuyFightCount(count)
                            layer:removeFromParent()
                        end
                    },
                },
                DIYCallback = function ( p,parent,viewSize )
                    p:showBuyCountView({
                        desc            = TR("请选择购买的妖王挑战次数"),
                        maxCount        = VipModel.items[NetworkResData:getPlayerInfo().Vip].allowBuyLuckBossFightNum,
                        getPriceFunc    = function ( diffVal )
                            count = diffVal
                            totalPrice = 0
                            local buyAttackNumBaseUseNum = LuckbossConfig.items[1].buyAttackNumBaseUseNum
                            for i = self.mBattleInfo.BuyCount + 1, self.mBattleInfo.BuyCount + count do
                                totalPrice = totalPrice + (math.ceil(i / 2) * buyAttackNumBaseUseNum)
                            end
                            
                            self.mPrice = totalPrice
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
            self.mParentNode:addChild(layer)
        end
    })
    self.mTitleBkg:addChild(btnBuyFightCount)


    --体力
    self.mLabelCurrentVit = ui.newLabel({
        text = TR("体力:") .. NumberToBigUnit(NetworkResData:getPlayerInfo().VIT),
        x = 700,
        y = 30,
        size = 22,
        needOutLine = true,
        color = ColorList.ccWhite,
        align = ui.TEXT_ALIGN_CENTER,
        valign = ui.TEXT_ALIGN_CENTER,
    })
    self.mTitleBkg:addChild(self.mLabelCurrentVit)


    --购买体力按钮
    local btnBuyVit
    btnBuyVit = ui.newButton({
        normalImage = "bb_4.png",
        position = cc.p(770, 30),
        text = "+",
        fontSize = 30,
        clickAction = function()
            showStaOrVitNotEnough(ResourcetypeSub.eVIT,function( ... )
                -- body
                self.mLabelCurrentVit:setString(TR("体力:") .. NumberToBigUnit(NetworkResData:getPlayerInfo().VIT))
                --重新设置购买按钮的位置
                btnBuyVit:setPositionX(690 + self.mLabelCurrentVit:getContentSize().width * 0.5 + btnBuyVit:getContentSize().width * 0.5)
            end)
        end
    })
    btnBuyVit:setPositionX(710 + self.mLabelCurrentVit:getContentSize().width * 0.5 + btnBuyVit:getContentSize().width * 0.5)
    self.mTitleBkg:addChild(btnBuyVit)


    self.mLabelVimRecover = ui.newLabel({
        text = TR("恢复时间 00:00:00"),
        x = 970,
        y = 30,
        size = 22,
        needOutLine = true,
        color = ColorList.ccWhite,
        align = ui.TEXT_ALIGN_LEFT,
        valign = ui.TEXT_ALIGN_CENTER
    })
    self.mTitleBkg:addChild(self.mLabelVimRecover)

    --- 奖励预览
    local btnRewardPreview = ui.newButton({
        normalImage = "c_77.png",
        text = TR("奖励领取"),
        fontSize = 24,
        position = cc.p(1000, -30),
        textColor = ColorList.ccBtnText,
        outlineColor = ColorList.ccOutling,
        clickAction = function()
            self.mParentNode:addChild(require("Adventure.BossRewardPreviewLayer").new(self.mBattleInfo.JiFen, handler(self, self.onRewardLayerClose)))
        end
    })
    self.mTitleBkg:addChild(btnRewardPreview)

    local tempSprite, tempLabel = ui.createBubble({
        hintStr = "",
        needFlash = true,
    })
    self.mRedDot = tempSprite
    self.mRedDot:setVisible(false)
    self.mRedDot:setPosition(cc.p(140,45))
    btnRewardPreview:addChild(self.mRedDot)

    --- 没有妖王出现的提示信息
    self.mEmptyHintSprite = cc.Sprite:create("zy_34.png")
    self.mEmptyHintSprite:setPosition(Adapter.AutoPos(540, 250))
    self.mEmptyHintSprite:setScale(Adapter.MinScale)
    self:addChild(self.mEmptyHintSprite)

     --title的背景
    local titleBg = cc.Sprite:create("mainbg.png")
    titleBg:setPosition(540,320)
    self.mEmptyHintSprite:addChild(titleBg)
    titleBg:setScaleX(0.5)

    local labelTitle = ui.newLabel({
        text = TR("高级妖王可以掉落以下宝物"),
        x = 540,
        y = 320,
        font = _FONT_TITLE,
        size = 34,
        color = ColorList.ccGold,
        needOutLine = true,
        outlineColor = ColorList.ccOutline,
        align = ui.TEXT_ALIGN_CENTER,
        valign = ui.TEXT_ALIGN_CENTER,
    })
    self.mEmptyHintSprite:addChild(labelTitle)
    self.mEmptyHintSprite:setVisible(false)


    --妖王令翻倍时间1
    local tokenDoubleTime1 = math.ceil(LuckbossConfig.items[1].valueDoubleBeginTime1 * 24) .. "-" .. math.ceil(LuckbossConfig.items[1].valueDoubleEndTime1 * 24)
    --妖王令翻倍时间2
    local tokenDoubleTime2 = math.ceil(LuckbossConfig.items[1].valueDoubleBeginTime2 * 24) .. "-" .. math.ceil(LuckbossConfig.items[1].valueDoubleEndTime2 * 24)

    local labelDoubleReward = ui.newLabel({
        text = string.format(TR("每日%s点获得积分翻倍!"), tokenDoubleTime1),
        x = 568,
        y = -30,
        font = _FONT_TITLE,
        size = 24,
        color = ColorList.ccWhite,
        needOutLine = true,
        outlineColor = ColorList.ccOutline,
        align = ui.TEXT_ALIGN_CENTER,
        valign = ui.TEXT_ALIGN_CENTER
    })
    self.mTitleBkg:addChild(labelDoubleReward)

    --显示玩家的体力
    --[[self.vitLable = ui.newLabel({
        text = TR("体力:") .. NumberToBigUnit(NetworkResData:getPlayerInfo().VIT),
        x = 780,
        y = -30,
        size = 26,
        font = _FONT_TITLE,
        needOutLine = true,
        color = ColorList.ccWhite,
        outlineColor = ColorList.ccOutline,
    })
    self.vitLable:setAnchorPoint(cc.p(0, 0.5))
    self.mTitleBkg:addChild(self.vitLable)]]

    --self:createBossListView()

    --妖王积分排名
    local bossRankBt = ui.newButton({
            normalImage = "ylt_18.png",
            clickAction = function( ... )
                -- body
                --请求服务器数据
                LoadingWait.begin()
                HttpRequest("BossBattle", "JiFenRanking", {}, function( response )
                    -- body
                    LoadingWait:ends()
                    if response and response.Status == 0 then
                        --获取数据成功创建页面
                        dump(response)
                        local l =require("Common.ModalColorLayer").new({
                                    bgImage = "c_64.png",
                                    title = TR("排行榜"),
                                    closeBtnImage = "c_15.png"})
                        self.mParentNode:addChild(l)
                        --需要设置下关闭按钮的位置
                        l.mCloseButton:setPosition(l.mBgSize.width * 0.91,l.mBgSize.height * 0.95)
                        --如果没有信息
                        if #response.Value == 0 then
                            local sprite = cc.Sprite:create("c_136.png")
                            local label = ui.newLabel({
                                    text = TR("没有信息"),
                                    size = 40,
                                    outlineSize = 3,
                                    needOutLine = true,
                                    font = _FONT_PANGWA,
                                })
                            label:setPosition(sprite:getContentSize().width * 0.65,sprite:getContentSize().height * 0.4)
                            sprite:addChild(label)
                            sprite:setPosition(l.mBgSprite:getContentSize().width * 0.5,l.mBgSprite:getContentSize().height * 0.5)
                            l.mBgSprite:addChild(sprite)
                            sprite:setScale(0.8)

                        else
                            --创建列表
                            local listView = ccui.ListView:create()
                            listView:setContentSize(cc.size(550, 520))
                            listView:setPosition(58, 38 )
                            listView:setBounceEnabled(true)
                            l.mBgSprite:addChild(listView)

                            for k,v in pairs(response.Value) do
                                local bgImageStr = "ylt_14.png"
                                if k == 1 then
                                    bgImageStr = "ylt_11.png"
                                elseif k == 2 then
                                    bgImageStr = "ylt_12.png"
                                elseif k == 3 then
                                    bgImageStr = "ylt_13.png"
                                end

                                local bgWidget = ccui.ImageView:create(bgImageStr)
                                listView:pushBackCustomItem(bgWidget)

                                local w,h = bgWidget:getContentSize().width,bgWidget:getContentSize().height

                                --创建名次
                                local rankPos = cc.p(w * 0.07,h * 0.5)
                                local rankImage = {"dwdh_3.png","dwdh_4.png","dwdh_5.png"}
                                local labelAtlasRank
                                if rankImage[v.Id] then
                                    labelAtlasRank = cc.Node:create()
                                    local numberSprite = cc.Sprite:create(rankImage[v.Id])
                                    numberSprite:setPosition(labelAtlasRank:getContentSize().width * 0.5, labelAtlasRank:getContentSize().height * 0.4)
                                    labelAtlasRank:addChild(numberSprite)
                                    rankPos = cc.p(w * 0.07,h * 0.5)
                                else
                                    labelAtlasRank = ui.newLabel({
                                        text = tostring(v.Id),
                                        font = _FONT_BUTTON,
                                        size = 30,
                                        color = cc.c3b(245,197,53),
                                        outlineColor = ColorList.ccOutline,
                                        needOutLine = true,
                                    })
                                end



                                labelAtlasRank:setPosition(rankPos)
                                bgWidget:addChild(labelAtlasRank)

                                --- 玩家头像展示
                                local playerCard = require("Common.CardNode").new({
                                    isBigCard = false,
                                    isTouchEnabled = false,
                                    onClickCallback = function(cardNode, data)
                                    end
                                })
                                playerCard:setPosition(cc.p(w * 0.2, h * 0.55))
                                playerCard:setHero({HeroModelId = v.HeadImageId},{CardShowAttr.eBorder})
                                bgWidget:addChild(playerCard)

                                ---玩家等级和昵称
                                local lblPlayerName = ui.newLabel({
                                    text = string.format("%d %s", v.Lv, v.Name),
                                    x = w * 0.3,
                                    y = h * 0.8,
                                    font = _FONT_BUTTON,
                                    size = 18,
                                    color = ColorList.ccWhite,
                                    needOutLine = true,
                                })
                                --设置锚点
                                lblPlayerName:setAnchorPoint(cc.p(0,0.5))
                                bgWidget:addChild(lblPlayerName)


                                --战斗力背景
                                local bg1 = cc.Sprite:create("ylt_25.png")
                                local bg2 = cc.Sprite:create("ylt_25.png")
                                bgWidget:addChild(bg1)
                                bgWidget:addChild(bg2)
                                bg1:setPosition(w * 0.51,h * 0.55)
                                bg2:setPosition(w * 0.51,h * 0.3)
                                bg1:setScaleX(1.8)
                                bg2:setScaleX(1.8)

                                --战斗力
                                local fightPoints = ui.newLabel({
                                    text = TR("战力:") .. "  " .. NumberToBigUnit(v.FAP),
                                    x = w * 0.3,
                                    y = h * 0.55,
                                    font = _FONT_BUTTON,
                                    size = 18,
                                    color = ColorList.ccWhite,
                                    needOutLine = true,
                                })
                                --设置锚点
                                fightPoints:setAnchorPoint(cc.p(0,0.5))
                                bgWidget:addChild(fightPoints)

                                 --积分
                                local bossPoints = ui.newLabel({
                                    text = TR("积分:") .. "  " .. NumberToBigUnit(v.JiFen),
                                    x = w * 0.3,
                                    y = h * 0.3,
                                    font = _FONT_BUTTON,
                                    size = 18,
                                    color = ColorList.ccWhite,
                                    needOutLine = true,
                                })
                                --设置锚点
                                bossPoints:setAnchorPoint(cc.p(0,0.5))
                                bgWidget:addChild(bossPoints)

                                --创建查看阵容按钮
                                local bt = ui.newButton({
                                        normalImage = "c_7.png",
                                        text = TR("阵容"),
                                        clickAction = function( ... )
                                            -- body
                                            LoadingWait:begin(self)
                                            HttpRequest("Slot", "SlotFormations", {v.PlayerId},
                                                function(response)
                                                    LoadingWait:ends()
                                                    local retVal = response
                                                    if retVal and retVal.Status == 0 then
                                                        local tempLayer = require("Formation.PlayerFormationLayer").new({
                                                            isMyself = v.PlayerId == NetworkResData:getPlayerInfo().PlayerId,        -- 是不是玩家自己
                                                            formationInfo = retVal.Value, -- 阵容信息
                                                            battleSkills = retVal.SkillInfos,     -- 上阵的主角技能
                                                            combatPet = retVal.Value.CombatPet,
                                                            playerLv = (retVal.Value.PlayerInfo and retVal.Value.PlayerInfo.Lv) or v.Lv or 1,           -- 玩家等级
                                                        })
                                                        self.mParentNode:addChild(tempLayer)
                                                        tempLayer:setPosition(cc.p(0, 0))
                                                    end
                                                end)
                                        end
                                    })
                                bt:setPosition(w * 0.83,h * 0.55)
                                bgWidget:addChild(bt)

                            end

                        end

                    end
                end)
            end
        })
    bossRankBt:setPosition(1000, -120)
    self.mTitleBkg:addChild(bossRankBt)


end

function MonsterLayer:onEnter()
    if self.mScheduleHandle then
        return
    end
    local onScheduler = function()
        if self.mLabelVimRecover and self.mVimRecoverTime > 0 then
            self.mVimRecoverTime = self.mVimRecoverTime - 1
            self.mLabelVimRecover:setString(string.format(TR("恢复时间: %s"), formatTimeEx(self.mVimRecoverTime)))
        end
        if not self.mBossInfoList then
            return
        end
        local removeList = {}
        for key, value in pairs(self.mBossInfoList) do
            if value.mLabelBossRun then
                if value.mBossRunAwayTime and value.mBossRunAwayTime > 0 then
                    value.mBossRunAwayTime = value.mBossRunAwayTime - 1
                    value.mLabelBossRun:setString(string.format(TR("逃走时间:   {06FF00}%s  "), formatTimeEx(value.mBossRunAwayTime)))
                else
                    table.insert(removeList, key)
                end
            end
        end

        local removeCount = table.maxn(removeList)
        if removeCount > 0 then
            table.remove(self.mBossInfoList, removeList[1])
            self:refreshListView()
        end
    end
    self.mScheduleHandle =  scheduler:scheduleScriptFunc(onScheduler, 1.0, false)
end

function MonsterLayer:onExit()
    if self.mScheduleHandle then
        scheduler:unscheduleScriptEntry(self.mScheduleHandle)
    end
    self.mScheduleHandle = nil
end

function MonsterLayer:onEnterTransitionFinish()
    self:requestGetBossList()
end

--- 创建Boss信息列表
function MonsterLayer:createBossListView()

    if self.mListView then
        self.mListView:removeFromParent()
        self.leftArrowBt:removeFromParent()
        self.rightArrowBt:removeFromParent()
    end

    --listview 修改为pageview
    self.mListView = ccui.PageView:create()
    -- set list view ex direction
    self.mListView:setCustomScrollThreshold(1136 * Adapter.MinScale / 7)
    self.mListView:setContentSize(Adapter.AutoSize(1136, 600))
    self.mListView:setPosition(Adapter.AutoPos(0, 0))
    self:addChild(self.mListView)

    --检测箭头的显示状态
    local stateCheck


    --创建两边的箭头按钮
    local curIndex = 1
    local leftArrowBt = ui.newButton({
            normalImage = "c_29.png",
            clickAction = function( ... )
                -- body
                --向左边移动
                curIndex = curIndex - 1
                stateCheck()
            end
        })
    leftArrowBt:setScale(Adapter.MinScale)
    leftArrowBt:setPosition(Adapter.AutoPos(50,320))
    leftArrowBt:setRotation(180)
    self:addChild(leftArrowBt)
    self.leftArrowBt = leftArrowBt

     local rightArrowBt = ui.newButton({
            normalImage = "c_29.png",
            clickAction = function( ... )
                -- body
                curIndex = curIndex + 1
                stateCheck()
            end
        })
    rightArrowBt:setScale(Adapter.MinScale)
    rightArrowBt:setPosition(Adapter.AutoPos(1080,320))
    self:addChild(rightArrowBt)
    self.rightArrowBt = rightArrowBt


    stateCheck = function( flag )
        -- body
        if #self.mListView:getPages() == 0 or #self.mListView:getPages() == 1 then
            rightArrowBt:setVisible(false)
            leftArrowBt:setVisible(false)
        elseif curIndex == 1 then
            leftArrowBt:setVisible(false)
            rightArrowBt:setVisible(true)
        elseif curIndex == #self.mListView:getPages() then
            leftArrowBt:setVisible(true)
            rightArrowBt:setVisible(false)
        else
            rightArrowBt:setVisible(true)
            leftArrowBt:setVisible(true)
        end

        if not flag then
            self.mListView:scrollToPage(curIndex - 1)
        end
    end

    self.stateCheck = stateCheck


    --添加事件函数
    self.mListView:addEventListener(function(a,b,c)
        curIndex = self.mListView:getCurPageIndex() + 1
        stateCheck(true)
    end)


end

function MonsterLayer:getBossScale(modelId)
    local tempScale = 0.5
    local position = cc.p(100, 20)
    if modelId == 12010054 then
        tempScale = 0.38
        position = cc.p(170, 50)
    elseif modelId == 12010055 then
        tempScale = 0.25
    elseif modelId == 12010050 then
        tempScale = 0.6
    elseif modelId == 12010051 then
        tempScale = 0.45
        position = cc.p(125, 20)
    elseif modelId == 12010052 then
        position = cc.p(125, 20)
    elseif modelId == 12010053 then
        tempScale = 0.45
        position = cc.p(125, 20)
    end
    return tempScale, position
end

function MonsterLayer:refreshListView()

    self:createBossListView()

    if not self.mBossInfoList then
        print("no boss")
        BattleDataCache:updateBossInfo(false)
        self.mListView:setVisible(false)
        return
    end
    self.mListView:removeAllChildren()
    local bossCount = table.maxn(self.mBossInfoList)
    self.mEmptyHintSprite:setVisible(bossCount == 0)
    --[[if (bossCount > 2) then
        local moreBossSprite = cc.Sprite:create("c_35.png")
        moreBossSprite:setPosition(Adapter.AutoPos(568, 30))
        self:addChild(moreBossSprite)
    end]]


    for i = 1, table.maxn(self.mBossInfoList) do
        local itemBkgName = "zy_34.png"
        local playerInfo = NetworkResData:getPlayerInfo()
        local bossInfo = self.mBossInfoList[i]

        local itemTitle = TR("我的妖王战斗")
        local titleFont = _FONT_TITLE  -- 使用胖娃字体并描边
        local _needOutLine = true
        local _needShadow = false
        if playerInfo.PlayerId ~= bossInfo.PlayerId then
            itemBkgName = "zy_34.png"
            titleFont = _FONT_DEFAULT  -- 使用默认字体并用阴影
            _needOutLine = false
            _needShadow = true
            itemTitle = string.format("Trận Yêu Vương của %s", bossInfo.PlayerName)
        end

        local lvItem = ccui.Layout:create()
        lvItem:setContentSize(Adapter.AutoSize(1136, 600))
        local bkgSprite = cc.Sprite:create(itemBkgName)
        --bkgSprite:setScale(Adapter.MinScale)
        bkgSprite:setPosition(Adapter.AutoPos(540, 250))
        lvItem:addChild(bkgSprite)
        bkgSprite:setScale(Adapter.MinScale)

        --title的背景
        local titleBg = cc.Sprite:create("mainbg.png")
        titleBg:setPosition(540,320)
        bkgSprite:addChild(titleBg)
        titleBg:setScaleX(0.5)


        local labelTitle = ui.newLabel({
            text = itemTitle,
            x = 540,
            y = 320,
            font = titleFont,
            size = 40,
            color = ColorList.ccGold,
            needOutLine = _needOutLine,
            needShadow = _needShadow,
            outlineColor = ColorList.ccOutline,
            align = ui.TEXT_ALIGN_CENTER,
            valign = ui.TEXT_ALIGN_CENTER,
        })
        bkgSprite:addChild(labelTitle)

        local _scale, _position = self:getBossScale(bossInfo.BossModelId)
        local heroNode = cc.Node:create()
        heroNode.figure = figure.createFigure({
            heroModelID = bossInfo.BossModelId,
            parent = heroNode,
            position = cc.p(0, 0),
            scale = _scale,
        })
        if bossInfo.BossModelId == 12010054 then
            heroNode:setRotationSkewY(180)
        end
        _position.x = _position.x + 50
        _position.y = _position.y + 20
        heroNode:setPosition(_position)
        bkgSprite:addChild(heroNode)
        heroNode:setScale(1.5)

        local bossNameBkgSprite = cc.Sprite:create("mainbg.png")
        bossNameBkgSprite:setScaleX(0.2)
        bossNameBkgSprite:setScaleY(0.4)
        bossNameBkgSprite:setPosition(cc.p(150, 40))
        bkgSprite:addChild(bossNameBkgSprite)

        local bossNameBkg = cc.Node:create()--cc.Sprite:create("zy_7.png")
        bossNameBkg:setPosition(cc.p(150,40))
        bkgSprite:addChild(bossNameBkg)

        local lblBoosName = ui.newLabel({
            text = bossInfo.Name,
            x = 0,
            y = 0,
            size = 34,
            font = _FONT_TITLE,
            color = GetColorByQuality(HeroModel.items[bossInfo.BossModelId].quality,1),
            needOutLine = true,
            outlineColor = ColorList.ccOutline,
            align = ui.TEXT_ALIGN_CENTER,
            valign = ui.TEXT_ALIGN_CENTER,
            --dimensions = cc.size(41, 135) --bossNameBkg:getContentSize()
        })
        lblBoosName:setAnchorPoint(cc.p(0,0.5))
        bossNameBkg:addChild(lblBoosName)

        local lblBoosLv = ui.newLabel({
            text = string.format("%d", bossInfo.Lv),
            x = 0,
            y = 0,
            size = 34,
            font = _FONT_DEFAULT,
            color = GetColorByQuality(HeroModel.items[bossInfo.BossModelId].quality,1),
            outlineColor = ColorList.ccOutline,
            align = ui.TEXT_ALIGN_CENTER,
            needOutLine = true,
            valign = ui.TEXT_ALIGN_CENTER,
        })
        lblBoosLv:setAnchorPoint(cc.p(1,0.5))
        bossNameBkg:addChild(lblBoosLv)

        --- item 背景框图 TODO
        local bkgShadow= cc.Node:create()
        bkgShadow:setPosition(Adapter.AutoPos(350, 250))
        bkgShadow:setScale(Adapter.MinScale)
        lvItem:addChild(bkgShadow)

        local lableLeftRunTime = ui.newLabel({
            text = string.format(TR("逃走时间:   {06FF00}%s"), formatTimeEx(bossInfo.mBossRunAwayTime)),
            x = 40,
            y = 40,
            size = 26,
            color = ColorList.ccWhite,
            needShadow = true,
            align = ui.TEXT_ALIGN_CENTER,
            valign = ui.TEXT_ALIGN_CENTER,
        })
        lableLeftRunTime:setAnchorPoint(cc.p(0,0.5))
        bkgShadow:addChild(lableLeftRunTime)
        bossInfo.mLabelBossRun = lableLeftRunTime

        local rewardInfo = TR("击败获得:")
        if playerInfo.PlayerId ~= bossInfo.PlayerId then
            rewardInfo = TR("概率获得:")
        end
        local modelName = GetResourceName(bossInfo.DropResource.TypeId, bossInfo.DropResource.ModelId)
        local lableKillReward = ui.newLabel({
            text = rewardInfo,
            x = 40,
            y = -30,
            size = 26,
            color = ColorList.ccWhite,
            needShadow = true,
            align = ui.TEXT_ALIGN_CENTER,
            valign = ui.TEXT_ALIGN_CENTER,
        })
        lableKillReward:setAnchorPoint(cc.p(0,0.5))
        bkgShadow:addChild(lableKillReward)

         local tempCard, cardInfo = createCardNode({
                resourceTypeSub =  bossInfo.DropResource.TypeId,
                modelId = bossInfo.DropResource.ModelId,
                num = bossInfo.DropResource.Num,
                cardShowAttrs = {CardShowAttr.eNum, CardShowAttr.eName, CardShowAttr.eBorder},
                isTouch = true, --是否可点击
                target =  self.mParentNode
        })

        --添加溜边的效果
        local tempModelId
        if ResourceSubIsTreasure(bossInfo.DropResource.TypeId) then
            tempModelId = bossInfo.DropResource.ModelId
        elseif ResourceSubIsTresureDebris(bossInfo.DropResource.TypeId) then
            local tempItem = TreasureDebrisModel.items[bossInfo.DropResource.ModelId]
            tempModelId = tempItem and tempItem.treasureModelID
        end
        if tempModelId then
            local tempItem = TreasureModel.items[tempModelId]
            if tempItem and tempItem.maxLV ~= 0 then
                local effect = ui.newEffect({
                    parent = tempCard,
                    effectName = "effect_ui_dapeikuang_tishi",
                    position = cc.p(tempCard:getContentSize().width / 2, tempCard:getContentSize().height / 2),
                    loop = true,
                    endRelease = true,
                })
            end
        end

        --tempCard:setScale(0.8)
        tempCard:setPosition(cc.p(220, -30))
        --cardInfo[CardShowAttr.eName].label:setPosition(cc.p(150, 60))
        bkgShadow:addChild(tempCard)

        local lableBossHp = ui.newLabel({
            text = TR("剩余血量:"),
            x = 95,
            y = 100,
            font = _FONT_DEFAULT,
            size = 26,
            color = ColorList.ccWhite,
            needShadow = true,
            align = ui.TEXT_ALIGN_CENTER,
            valign = ui.TEXT_ALIGN_CENTER,
        })
        bkgShadow:addChild(lableBossHp)

        self.mProgressBar = require("Common.ProgressBar").new({
            bgImage = "zdjs_12.png",
            barImage = "zdjs_13.png",
            currValue = bossInfo.CurHP,
            maxValue= bossInfo.TotalHP,
            barType = ProgressBarType.eHorizontal,
            needLabel = true,
            percentView = true
        })
        self.mProgressBar:setPosition(cc.p(420, 100))
        bkgShadow:addChild(self.mProgressBar)

        if playerInfo.PlayerId == bossInfo.PlayerId then
            local btnCallFriend = ui.newButton({
                normalImage = "c_7.png",
                text = TR("全服邀战"),
                fontSize = 22,
                position = cc.p(400,-10),
                size = cc.size(130,52),
                textColor = ColorList.ccBtnText,
                outlineColor = ColorList.ccOutline,
                clickAction = function()
                    --全服邀战需要限定时间
                    if NetworkResData:getCurrentTime() <= bossInfo.CanHelpTime then
                        ui.showFlashView({parent = nil, image = nil, text = TR("邀请过于频繁,请") .. math.ceil(bossInfo.CanHelpTime - NetworkResData:getCurrentTime()) .. TR("秒后再试")})
                        return
                    end
                    self:requestFriendHelp(bossInfo.Id)
                end
            })
            btnCallFriend:setScale(1.2)
            bkgSprite:addChild(btnCallFriend)
        end

        local mBtnLeave = ui.newButton({
            normalImage = "c_7.png",
            text = TR("开战"),
            fontSize = 22,
            position = cc.p(650, -10),
            size = cc.size(130,52),
            textColor = ColorList.ccBtnText,
            outlineColor = ColorList.ccOutline,
            clickAction = function()
                if  self.mBattleInfo.AttackNum <= 0 then
                    ui.showFlashView({parent = self.mParentNode, image = nil, text = TR("已经没有挑战次数了！")})
                    return
                end
                self.mSelectBoss = {}
                self.mSelectBoss.Id = bossInfo.Id
                self.mSelectBoss.IsFullFight = 0
                self:requestGetFightInfo(bossInfo, 0)
            end
        })
        mBtnLeave:setScale(1.2)
        bkgSprite:addChild(mBtnLeave)


        --显示挑战需要消耗的体力
        --显示消耗的体力
        local vitLabel = ui.newLabel({
                text = VitConfig.items[1].perUseNum .. TR("体力"),
                needOutLine = true,
            })
        mBtnLeave:addChild(vitLabel)
        vitLabel:setScale(0.83)
        --vitLabel:setAnchorPoint(cc.p(0,0.5))
        vitLabel:setPositionX(mBtnLeave:getContentSize().width * 0.5)
        vitLabel:setPositionY(-vitLabel:getContentSize().height * 0.5)


        ---全力一击
        local buttonChallenge = ui.newButton({
            normalImage = "c_7.png",
            text = TR("全力一击"),
            fontSize = 22,
            position = cc.p(900, -10),
            size = cc.size(130,52),
            textColor = ColorList.ccBtnText,
            outlineColor = ColorList.ccOutline,
            clickAction = function()

                --在这里检查玩家的体力是否足够
                --全力一击
                if NetworkResData:getPlayerInfo().VIT < VitConfig.items[1].perUseNum * LuckbossConfig.items[1].alloutAttackUseR / 10000 then
                    --玩家体力不足
                    showStaOrVitNotEnough(ResourcetypeSub.eVIT)
                    return
                end


                require("Config.LuckbossConfig")
                local alloutAttackUse = LuckbossConfig.items[1].alloutAttackUseR / 10000
                local alloutAttackAttrUp = LuckbossConfig.items[1].alloutAttackAttrUpR / 10000
                if  self.mBattleInfo.AttackNum < alloutAttackUse then
                    ui.showFlashView({parent = self.mParentNode, image = nil, text = TR("挑战次数不足，无法全力一击!")})
                    return
                end
                
                local hintStr = string.format(TR("全力一击花费{6c0101}%d{000000}次挑战次数,并且本次攻击力提升{6c0101}%d{000000}倍,初始满怒气。消耗体力{6c0101}%d{000000}。{000000}确定要使用全力一击?"), alloutAttackUse, alloutAttackAttrUp,VitConfig.items[1].perUseNum * LuckbossConfig.items[1].alloutAttackUseR / 10000)
                self.mLayerHint = require("Common.MessageBoxLayer").new({
                    bgImage = "c_43.png",
                    content = hintStr,
                    title = TR("全力一击"),
                    leftBtnTitle = TR("取消"),
                    rightBtnTitle = TR("确定"),
                    rightBtnCallback = function()
                        self.mSelectBoss = {}
                        self.mSelectBoss.Id = bossInfo.Id
                        self.mSelectBoss.IsFullFight = 1
                        self:requestGetFightInfo(bossInfo, 1)
                    end,
                    leftBtnCallback = function()
                        self.mLayerHint:removeFromParent()
                        self.mLayerHint = nil
                    end
                })
                self.mParentNode:addChild(self.mLayerHint)
            end
        })
        buttonChallenge:setScale(1.2)
        bkgSprite:addChild(buttonChallenge)

        self.mListView:addPage(lvItem)

         --显示全力一击上面的攻击几倍
        local attackLabel = cc.Sprite:create("c_191.png")
        buttonChallenge:addChild(attackLabel)
        attackLabel:setPositionX(buttonChallenge:getContentSize().width * 0.95)
        attackLabel:setPositionY(buttonChallenge:getContentSize().height * 0.8)

        --全力一击消耗的体力
        local challengevitLabel = ui.newLabel({
                text = VitConfig.items[1].perUseNum * LuckbossConfig.items[1].alloutAttackUseR / 10000 .. TR("体力"),
                needOutLine = true,
            })
        buttonChallenge:addChild(challengevitLabel)
        challengevitLabel:setScale(0.83)
        --vitLabel:setAnchorPoint(cc.p(0,0.5))
        challengevitLabel:setPositionX(buttonChallenge:getContentSize().width * 0.5)
        challengevitLabel:setPositionY(-challengevitLabel:getContentSize().height * 0.5)


        --切换到当前的BOSS
        if BattleDataCache:getFightBossInfo() then
            if bossInfo.Id == BattleDataCache:getFightBossInfo().Id then
                self.mListView:scrollToPage(i - 1,false)
                BattleDataCache:setFightBossInfo(nil)
            end
        end

    end

    self.stateCheck()

end

function MonsterLayer:updateLayer()
    self.mLabelCurrentVim:setString(string.format(TR("次数:%d/%d"), self.mBattleInfo.AttackNum, self.mMaxFightCount))
    self:refreshListView()
    self:refreshRedDot()
end

function MonsterLayer:refreshRedDot()
    local visible = false
    if self.mRedDot then
        local isOpen = NetworkResData:modulePlayerIsOpen(ModuleSub.eBattleBossBox)
        local tempCount = NetworkResData:getRedDotInfoById(ModuleSub.eBattleBossBox)
        visible = isOpen and (tempCount == -1 or tempCount > 0)
        self.mRedDot:setVisible(visible)
    end
end

function MonsterLayer:onRewardLayerClose()
    self:refreshRedDot()
    if (self.mOnRefreshRedDot) then
        self.mOnRefreshRedDot()
    end
end
----------------------------------------------------
----网络请求和响应
----------------------------------------------------
function MonsterLayer:requestGetBossList()
    LoadingWait:begin(self.mParentNode)
    HttpRequest("BossBattle", "GetBossList", {}, handler(self, self.responseGetBossList))
end

function MonsterLayer:responseGetBossList(response)
    LoadingWait:ends()
    local playerId = NetworkResData:getPlayerInfo().PlayerId
    if response.Status == 0 then
        self.mBattleInfo = clone(response.Value.BattleInfo)
        self.mBossInfoList = clone(response.Value.BossList)
        self.mVimRecoverTime = self.mBattleInfo.RecoverTime - NetworkResData:getCurrentTime()
        --- 计算出每个BOSS逃走的剩余时间，额外添加到BOSS信息字段中
        for _, v in pairs(self.mBossInfoList) do
            v.mBossRunAwayTime = v.AwayTime - NetworkResData:getCurrentTime()
        end
        self.mEmptyHintSprite:setVisible((table.maxn(self.mBossInfoList) == 0))

        local myBossList = {}
        local otherBossList = {}
        for i = 1, table.maxn(self.mBossInfoList) do
            local v = self.mBossInfoList[i]
            if v.PlayerId == playerId then
                table.insert(myBossList, v)
            else
                table.insert(otherBossList, v)
            end
        end
        table.sort(myBossList, function(a, b) return a.mBossRunAwayTime < b.mBossRunAwayTime end)
        table.sort(otherBossList, function(a, b) return a.mBossRunAwayTime < b.mBossRunAwayTime end)
        self.mBossInfoList = {}
        for i = 1, table.maxn(myBossList) do
            table.insert(self.mBossInfoList, myBossList[i])
        end
        for i = 1, table.maxn(otherBossList) do
            table.insert(self.mBossInfoList, otherBossList[i])
        end
        myBossList = nil
        otherBossList = nil
        --- TODO:根据某些条件排序列表
       -- table.sort(self.mBossInfoList, function(a, b) return a.mBossRunAwayTime < b.mBossRunAwayTime end)
        self:updateLayer()

        if response.Value.BattleInfo.NextBoss.NCount <= 0 then
            local labelTail = ui.newLabel({
                text = TR("下次必出高级妖王"),
                x = 568,
                y = -70,
                font = _FONT_TITLE,
                size = 28,
                color = ColorList.ccGreen,
                needOutLine = true,
                outlineColor = ColorList.ccOutline,
                align = ui.TEXT_ALIGN_CENTER,
                valign = ui.TEXT_ALIGN_CENTER
            })
            self.mTitleBkg:addChild(labelTail)
        else
            local labelHead = ui.newLabel({
            text = TR("再击败"),
            x = 320,
            y = -70,
            font = _FONT_TITLE,
            size = 24,
            color = ColorList.ccWhite,
            needOutLine = true,
            outlineColor = ColorList.ccOutline,
            align = ui.TEXT_ALIGN_CENTER,
            valign = ui.TEXT_ALIGN_CENTER
            })
            labelHead:setAnchorPoint(cc.p(0, 0.5))
            self.mTitleBkg:addChild(labelHead)

            local posx = 320 + labelHead:getContentSize().width + 5
            local labelCount = ui.newLabel({
                text = tostring(response.Value.BattleInfo.NextBoss.NCount),
                x = posx,
                y = -70,
                font = _FONT_TITLE,
                size = 32,
                color = ColorList.ccGreen,
                needOutLine = true,
                outlineColor = ColorList.ccOutline,
                align = ui.TEXT_ALIGN_CENTER,
                valign = ui.TEXT_ALIGN_CENTER
            })
            labelCount:setAnchorPoint(cc.p(0, 0.5))
            self.mTitleBkg:addChild(labelCount)

            posx = posx + labelCount:getContentSize().width + 5
            local labelTail = ui.newLabel({
                text = TR("次自己的妖王必出高级妖王"),
                x = posx,
                y = -70,
                font = _FONT_TITLE,
                size = 24,
                color = ColorList.ccWhite,
                needOutLine = true,
                outlineColor = ColorList.ccOutline,
                align = ui.TEXT_ALIGN_CENTER,
                valign = ui.TEXT_ALIGN_CENTER
            })
            labelTail:setAnchorPoint(cc.p(0, 0.5))
            self.mTitleBkg:addChild(labelTail)
        end

        --创建高级妖王会掉落的宝物
        local function getDropGoods(bossModelId)
            local quality = {}
            local treasureList = {}
            if bossModelId == 12010055 then
                quality = {10, 11} -- 指定紫色宝物
            elseif bossModelId == 12010054 then
                quality = {16}    -- 指定橙色宝物
            end
            for _, v in pairs(TreasureModel.items) do
                if v.quality == quality[1] or v.quality == quality[2] then
                    table.insert(treasureList, v)
                end
            end
            return treasureList
        end

        --宝物可能超过12个 需要使用scrollview
        local dropView = ccui.ScrollView:create()
        local dropViewSize = self.mEmptyHintSprite:getContentSize()
        dropViewSize.width = dropViewSize.width * 0.8
        dropView:setContentSize(dropViewSize)
        dropView:setInnerContainerSize(dropViewSize)
        --dropView:setBounceEnabled(true)
        dropView:setPositionX(130)
        dropView:setDirection(ccui.ScrollViewDir.horizontal)
        self.mEmptyHintSprite:addChild(dropView)
        self.mEmptyHintSprite:setLocalZOrder(1)
        local treasureList = getDropGoods(response.Value.BattleInfo.NextBoss.BossModelId)


        for k,v in pairs(treasureList) do
            local cardNode = createCardNode({
                    resourceTypeSub = Resourcetype.eTreasure,
                    modelId = v.ID,
                    cardShowAttrs = {CardShowAttr.eName, CardShowAttr.eBorder,},
                    nameOutlineColor = nameOutlineColor,
                    isTouch = true,
            })
            dropView:addChild(cardNode)
            cardNode:setPositionX(math.floor((k - 1) / 2) * 120 + 100)

            if k % 2 == 0 then
                cardNode:setPositionY(80)
            else
                cardNode:setPositionY(220)
            end
        end

        if math.floor((#treasureList - 1) / 2) * 120 + 100 > dropViewSize.width then
            dropViewSize.width = math.floor((#treasureList - 1) / 2) * 120 + 100 + 120
            dropView:setInnerContainerSize(dropViewSize)
        end

    end
end

-- @isFullFight: 是否全力一击(0为否，1为全力一击)
function MonsterLayer:requestGetFightInfo(bossInfo, isFullFight)

    --检测玩家的体力是否足够
    if isFullFight == 0 then
        if NetworkResData:getPlayerInfo().VIT < VitConfig.items[1].perUseNum then
            --玩家体力不足
            showStaOrVitNotEnough(ResourcetypeSub.eVIT)
            return
        end
    elseif isFullFight == 1 then
        --全力一击
        if NetworkResData:getPlayerInfo().VIT < VitConfig.items[1].perUseNum * LuckbossConfig.items[1].alloutAttackUseR / 10000 then
            --玩家体力不足
            showStaOrVitNotEnough(ResourcetypeSub.eVIT)
            return
        end
    end




    LoadingWait:begin(self.mParentNode)
    BattleDataCache:setFightBossInfo({Id = bossInfo.Id, IsFullFight = isFullFight, playerId = bossInfo.PlayerId})
    HttpRequest("BossBattle", "GetFightInfo", {bossInfo.Id, isFullFight}, handler(self, self.responseGetFightInfo))
end

function MonsterLayer:responseGetFightInfo(response)
    LoadingWait:ends()
    if response.Status == 0 then
        local display = getBattleDisplayInfo(BattleType.eBoss)
        require("ComBattle.BattleEntry"):startBattle({
            data = response.Value.FightInfo,
            skip = display.skip,
            tuoguan = display.tuoguan,
            skill = display.skill,
            callback = function(result, layer)
                local scene = cc.Director:getInstance():getRunningScene()
                if scene then
                    scene:addChild(require("Adventure.BattleSettleLayer").new(result, BattleType.eBoss), 255)
                end
            end})
    else
        self:requestGetBossList()
    end
end

local helpBossID
function MonsterLayer:requestFriendHelp(bossId)
    LoadingWait:begin(self.mParentNode)
    helpBossID = bossId
    HttpRequest("BossBattle", "FriendHelp", {bossId}, handler(self, self.responseFriendHelp))
end

function MonsterLayer:responseFriendHelp(response)
    LoadingWait:ends()
    if response.Status == 0 then
        ui.showFlashView({parent = self.mParentNode, image = nil, text = TR("全服邀战消息发送成功")})
        --更新全服邀战的冷却时间信息
        for i = 1, table.maxn(self.mBossInfoList) do
            if self.mBossInfoList[i].Id == helpBossID then
                self.mBossInfoList[i].CanHelpTime = response.Value.CanHelpTime
                break
            end
        end
    else
        self:requestGetBossList()
    end
end

function MonsterLayer:requestBuyFightCount(count)
    LoadingWait:begin(self.mParentNode)
    HttpRequest("BossBattle", "BuyCount", {count}, handler(self, self.responseBuyFightCount))
end

function MonsterLayer:responseBuyFightCount(response)
    LoadingWait:ends()
    if response and response.Status == 0 then
        ui.showFlashView({parent = self.mParentNode, image = nil, text = TR("购买妖王挑战次数成功")})
        self.mBattleInfo.BuyCount = response.Value.BuyCount
        self.mBattleInfo.AttackNum = response.Value.AttackNum
        self.mLabelCurrentVim:setString(string.format(TR("次数:%d/%d"), self.mBattleInfo.AttackNum, self.mMaxFightCount))

    end
end

return MonsterLayer




