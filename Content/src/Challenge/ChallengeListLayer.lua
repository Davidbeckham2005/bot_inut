--[[
文件名：ChallengeListLayer
描述：挑战导航列表页面
创建人：liaoyuangang
创建时间：2014.09.17
-- ]]

--[[
-- 从ModalColorLayer继承
-- 参数
onCloseCallback: 关闭该窗体时通知调用者的回调函数
--]]

--当前模块与限时活动对应表,用于获取限时活动数据,显示加倍
local convertModuleId =
{
    [ModuleSub.eChallengeArena] = ModuleSub.eTimedWelfareMaxJJC, --决斗
    [ModuleSub.eChallengeGGZJ] = ModuleSub.eTimedWelfareMaxYCJK, --勇闯金库
    [ModuleSub.eChallengeWrestle] = ModuleSub.eTimedWelfareMaxDWDH, --斗武大会
    [ModuleSub.ePracticeBloodyDemonDomain] = ModuleSub.eTimedWelfareMaxBDD, --神兵地穴
}

local ROW_COUNT = 2

local ChallengeListLayer = class("ChallengeListLayer", function(onCloseCallback)
    return require("Common.ModalColorLayer").new({
        bgImage          = "c_36.png",
        title            = TR("挑战"),
        closeBtnImage    = "c_15.png",
        onCloseCallback  = function(self)
            --- 新手引导逻辑
            local otherGuideId = GuideMng:getOtherGuideId()
            if otherGuideId then
                local eventId = GuideMng:getGuideEventID(otherGuideId)  -- 需要进行的非主引导
                if eventId == 182 then -- 箭头指向挑战界面右上方的关闭按钮
                    self:nextStep(eventId, otherGuideId)
                end
            end
            --- 新手引导逻辑结束
            if self.onCloseCallback then
                self.onCloseCallback(self)
            else
                self:removeFromParent()
            end
        end,
        isEnterAction   = true,
        enterActionFunc = function (self)
            -- 执行该页面打新手引导
            self:executeGuide()
        end
    })
end)

local sharedDirector = cc.Director:getInstance()
local shareTextureCache = cc.Director:getInstance():getTextureCache()

--[[
-- 参数
onCloseCallback: 关闭该窗体时通知调用者的回调函数
--]]
function ChallengeListLayer:ctor(onCloseCallback)
    local otherGuideId = GuideMng:getOtherGuideId()  -- 需要进行的非主引导
    if otherGuideId then
        local eventId = GuideMng:getGuideEventID(otherGuideId)
        if eventId and eventId ~= 0 then
            self.have_guide_ = true
        end
    end

    self.onCloseCallback = onCloseCallback  -- 关闭该窗体时通知调用者的回调函数

    -- 模块入口按钮列表，其中的每项为：[moduleId] = button
    self.mModuleButtonList = {}

    if self.mTitleLabel then
        --
        local tempSprite = cc.Sprite:create("c_20.png")
        tempSprite:setPosition(cc.p(self.mBgSize.width * 0.52, self.mBgSize.height * 0.85))
        self.mBgSprite:addChild(tempSprite)

        --
        tempSprite = cc.Sprite:create("c_72.png")
        tempSprite:setPosition(cc.p(self.mBgSize.width * 0.52, self.mBgSize.height * 0.9))
        self.mBgSprite:addChild(tempSprite)
    end

    -- 列表中的条目信息
    self.mListItemInfo = {
        {-- 决斗
            normalImage     = "tz_2.png",
            title           = TR("决斗"),
            intro           = TR("参加决斗可获得大量声望"),
            muduleId        = ModuleSub.eChallengeArena,
            redDotModelId   = {ModuleSub.eChallengeArena},
            clickAction     = function()
                local isOpen, retInfo = NetworkResData:modulePlayerIsOpen(ModuleSub.eChallengeArena)
                if not isOpen then
                    ui.showFlashView({parent = self, text = retInfo.openMessage,})
                    return
                end
                --- 新手引导逻辑
                local otherGuideId = GuideMng:getOtherGuideId()
                if otherGuideId then
                    local eventId = GuideMng:getGuideEventID(otherGuideId)  -- 需要进行的非主引导
                    if eventId == 205 then -- 箭头指向决斗按钮
                        self:nextStep(eventId, otherGuideId)
                    end
                end
                --- 新手引导逻辑结束

                game.replaceScene(require("Challenge.ArenaPVP.ArenaHomeScene").new(), "CCtransitionCrossFade", 0.0)
            end,
        },
        {-- 夺宝
            normalImage     = "tz_3.png",
            title           = TR("寻宝"),
            intro           = TR("通过寻宝获得宝物碎片"),
            muduleId        = ModuleSub.eChallengeGrab,
            redDotModelId   = {ModuleSub.eChallengeGrab},
            clickAction     = function()
                local isOpen, retInfo = NetworkResData:modulePlayerIsOpen(ModuleSub.eChallengeGrab)
                if not isOpen then
                    ui.showFlashView({parent = self, text = retInfo.openMessage,})
                    return
                end
                --- 新手引导逻辑
                local otherGuideId = GuideMng:getOtherGuideId()
                if otherGuideId then
                    local eventId = GuideMng:getGuideEventID(otherGuideId)  -- 需要进行的非主引导
                    if eventId == 177 -- 箭头指向“夺宝”
                            or eventId == 189 then -- 箭头指向“夺宝”
                        self:nextStep(eventId, otherGuideId)
                    end
                end
                --- 新手引导逻辑结束

                local tempParams = nil
                local haveRedDot = NetworkResData:getRedDotInfoById(ModuleSub.eChallengeGrab) == 1
                if haveRedDot then
                    NetworkResData:setRedDotInfo({[tostring(ModuleSub.eChallengeGrab)] = 0})
                    local haveDot, treasureModelId = NetworkResData:haveRedDotTreasureDebris(true)
                    if haveDot then
                        local tempModel = TreasureModel.items[treasureModelId]
                        if tempModel then
                            tempParams = {
                                selectType = (tempModel.typeID == ResourcetypeSub.eBook) and 2 or 1,
                                treasureId = treasureModelId
                            }
                        end
                    end
                end

                game.replaceScene(require("Grab.GrabTreasureScene").new(tempParams), "CCtransitionCrossFade", 0.0);
            end,
        },
        {-- 勇闯金库(过关斩将)
            normalImage     = "tz_4.png",
            title           = TR("勇闯金库"),
            intro           = TR("参加勇闯金库获得金币和宝箱\n{fbfe00}每日23:50至24:00休战"),
            muduleId        = ModuleSub.eChallengeGGZJ,
            redDotModelId   = {ModuleSub.eChallengeGGZJ},
            clickAction     = function()
                local isOpen, retInfo = NetworkResData:modulePlayerIsOpen(ModuleSub.eChallengeGGZJ)
                if not isOpen then
                    ui.showFlashView({parent = self, text = retInfo.openMessage,})
                    return
                end

                --- 新手引导逻辑
                local otherGuideId = GuideMng:getOtherGuideId()
                if otherGuideId then
                    local eventId = GuideMng:getGuideEventID(otherGuideId)  -- 需要进行的非主引导
                    if eventId == 233 then -- 箭头指向大厅的“决战妖域”按钮
                        self:nextStep(eventId, otherGuideId)
                    end
                end
                --- 新手引导逻辑结束

                game.replaceScene(require("GGZJ.GGZJHomeScene").new())
            end,
        },
        {-- 斗武大会
            normalImage     = "tz_5.png",
            title           = TR("斗武大会"),
            intro           = TR("参加斗武大会可获得稀有道具和武将"),
            muduleId        = ModuleSub.eChallengeWrestle,
            redDotModelId   = {ModuleSub.eChallengeWrestle},
            clickAction     = function()
                local isOpen, retInfo = NetworkResData:modulePlayerIsOpen(ModuleSub.eChallengeWrestle)
                if not isOpen then
                    ui.showFlashView({parent = self, text = retInfo.openMessage,})
                    return
                end

                --- 新手引导逻辑
                local otherGuideId = GuideMng:getOtherGuideId()
                if otherGuideId then
                    local eventId = GuideMng:getGuideEventID(otherGuideId)  -- 需要进行的非主引导
                    if eventId == 243 then -- 箭头指向斗武大会
                        self:nextStep(eventId, otherGuideId)
                    end
                end
                --- 新手引导逻辑结束

                require("Challenge.WrestlePVP.WrestleRaceScene"):popup()
            end,
        },
        {-- 血战妖域
            normalImage     = "tz_6.png",
            title           = TR("神兵地穴"),
            intro           = TR("产出各种{FBFE00}装备{FFFFFF}，战力大涨"),
            muduleId        = ModuleSub.ePracticeBloodyDemonDomain,
            redDotModelId   = {ModuleSub.ePracticeBloodyDemonDomain},
            clickAction     = function()
                -- 新手引导逻辑
                local otherGuideId = GuideMng:getOtherGuideId()
                if otherGuideId then
                    local eventId = GuideMng:getGuideEventID(otherGuideId)  -- 需要进行的非主引导
                    if eventId == 313 then -- 神兵
                        self:nextStep(eventId, otherGuideId)
                    end
                end

                local isOpen, retInfo = NetworkResData:modulePlayerIsOpen(ModuleSub.ePracticeBloodyDemonDomain)
                if not isOpen then
                    ui.showFlashView({parent = self, text = retInfo.openMessage,})
                    return
                end

                game.replaceScene(require("NewXZYY.XzyyMainScene").new(), "CCtransitionCrossFade", 0.2);
            end,
        },
    }

    local isOpen = NetworkResData:moduleIsOpenInServer(ModuleSub.ePVPInter)
    if isOpen then
       table.insert(self.mListItemInfo, { -- 跨服战
            normalImage     = "tz_7_kf.png",
            title           = TR("跨服战"),
            intro           = TR("参加跨服排位赛获得积分兑换奖品"),
            muduleId        = ModuleSub.ePVPInter,
            redDotModelId   = {ModuleSub.ePVPInter, ModuleSub.eGodWorship},
            clickAction     = function()
                local isOpen,retInfo = NetworkResData:modulePlayerIsOpen(ModuleSub.ePVPInter)
                if not isOpen then
                    ui.showFlashView({parent = self, text = retInfo.openMessage,})
                    return
                end

                isOpen = NetworkResData:moduleIsOpenInServer(ModuleSub.eWhosTheGod)
                if isOpen then
                    LoadingWait:begin(self)
                    HttpRequest("PVPinterTop", "Open", {}, function ( retVal )
                        LoadingWait:ends()
                        if retVal and retVal.Status == 0 then
                            local isOpenVal = retVal.Value and tonumber(retVal.Value.IsOpen) or 0
                            if isOpenVal <= 0 then
                                game.replaceScene(require("Challenge.CrossServerPVP.CSBSecondScene").new())
                            else
                                game.replaceScene(require("Challenge.CrossServerPVP.CrossServerBattleScene").new(retVal.Value.LastPvpinterTop or 0))
                            end
                        end
                    end)
                else
                    game.replaceScene(require("Challenge.CrossServerPVP.CrossServerBattleScene").new(0))
                end
            end
        })
    end

    local isOpen = NetworkResData:moduleIsOpenInServer(ModuleSub.eFairpvp)
    if isOpen then
        table.insert(self.mListItemInfo, {-- 万古大会
            normalImage     = "tz_8.png",
            title           = TR("公平竞技场"),
            intro           = TR("参加获得稀有道具"),
            muduleId        = ModuleSub.eFairpvp,
            redDotModelId   = {ModuleSub.eFairpvp},
            clickAction     = function()
                local isOpen, retInfo = NetworkResData:modulePlayerIsOpen(ModuleSub.eFairpvp)
                if not isOpen then
                    ui.showFlashView({parent = self, text = retInfo.openMessage,})
                    return
                end
                
                game.replaceScene(require("Challenge.FairPVP.FairPvpScene").new())
            end
        })
    end

    -- 更具开放等级自动排序
    table.sort(self.mListItemInfo, function(item1, item2)
        local openLv1 = ModuleSubModel.items[item1.muduleId or -1] and ModuleSubModel.items[item1.muduleId or -1].openLv or 1000
        local openLv2 = ModuleSubModel.items[item2.muduleId or -1] and ModuleSubModel.items[item2.muduleId or -1].openLv or 1000
        return openLv1 < openLv2
    end)

    self:createListView()
    self:registerScriptHandler(function( event )
        if "enter" == event then
            -- Todo
        elseif "exit" == event then
            -- Todo
        elseif "enterTransitionFinish" == event then
            if NetworkResData:modulePlayerIsOpen(ModuleSub.eChallengeWrestle) then
                --- TODO::获取活动的基本信息，目前格斗大会使用到了
                self:requestWrestleSignupInfo()
            else
                self.mListView:reloadData(nil, nil, not self.have_guide_)
                self.mListView:runAction(cc.Sequence:create({
                    cc.DelayTime:create(0), cc.CallFunc:create(function()
                        -- 执行该页面打新手引导
                        self:executeGuide(true)
                    end)
                }))
            end
        elseif "exitTransitionStart" == event then
            -- Todo
        end
    end)
end

-- 创建活动大厅列表的tableview
function ChallengeListLayer:createListView()
    self.mWrestleSingupStatus = false

    local listSize = cc.size(960, 455)
local leftArrow, rightArrow = nil, nil

local function updateArrows()
if not leftArrow or not rightArrow or not self.mListView then return end
local hasOverflow = #self.mListItemInfo > 5
if not hasOverflow then
leftArrow:setVisible(false)
rightArrow:setVisible(false)
return
end
local inner = self.mListView:getInnerContainer()
local x = inner and inner:getPositionX() or 0
local innerW = inner and inner:getContentSize().width or 0
local minX = math.min(0, listSize.width - innerW)
leftArrow:setVisible(x < -10)
rightArrow:setVisible(x > minX + 10)
end

    self.mListView = ui.newListView({
        direction   = "horizontal",
        viewSize    = listSize,
        margin      = 1,
        itemSize    = ui.getImageSize("tz_2.png"),
        dataset     = self.mListItemInfo,
        cellHandler = handler(self, self.refreshListItem),
    scrollHandler= function()
    updateArrows()
    end,
    })
    self.mListView:setPosition(85, 60)
    self.mListView:setChildrenActionType(ui.LISTVIEW_ACTION_NONE)
    self.mBgSprite:addChild(self.mListView)

    if #self.mListItemInfo > 5 then
        local arrowY = 60 + listSize.height * 0.5
        leftArrow = ui.newButton({
            normalImage = "c_29.png",
            position = cc.p(44, arrowY),
            clickAction = function()
                self.mListView:jumpToLeft()
                leftArrow:setVisible(false)
                rightArrow:setVisible(true)
            end,
        })
        leftArrow:setScaleX(-1)
        leftArrow:setVisible(false)
        self.mBgSprite:addChild(leftArrow, 20)

        rightArrow = ui.newButton({
            normalImage = "c_29.png",
            position = cc.p(85 + listSize.width + 41, arrowY),
            clickAction = function()
                self.mListView:jumpToRight()
                leftArrow:setVisible(true)
                rightArrow:setVisible(false)
            end,
        })
        rightArrow:setVisible(true)
        self.mBgSprite:addChild(rightArrow, 20)
        schedule(self.mListView, updateArrows, 0.12)
    end
end

-- 刷新列表中的一条记录
function ChallengeListLayer:refreshListItem(parent, index, model, nextcall)
    local parentSize = parent:getContentSize()
    parent:setLocalZOrder(100 - index)

    local nodeSize = parentSize
    local container = ccui.Widget:create()
    container:setCascadeOpacityEnabled(true)
    container:setContentSize(nodeSize)
    container:setAnchorPoint(cc.p(0, 0))
    parent:addChild(container)

    local lvItem = container

    -- 当前cell需要显示的数据
    local tempData = model
    local tempNode = ccui.Widget:create()
    tempNode:setCascadeOpacityEnabled(true)
    tempNode:setPosition(cc.p(0, 0))
    lvItem:addChild(tempNode)

    tempData.position = cc.p(parentSize.width / 2, parentSize.height / 2)
    local pButton = ui.newButton(tempData)
    pButton:setCascadeOpacityEnabled(true)
    tempNode:addChild(pButton)

    -- 创建泡泡
    if tempData.muduleId then
        self.mModuleButtonList[tempData.muduleId] = pButton

        -- 小红点逻辑
        local btnSize = ui.getImageSize(tempData.normalImage)
        local function dealRedDotVisible(redDotSprite)
            local isOpen = NetworkResData:modulePlayerIsOpen(tempData.muduleId)
            if not isOpen then
                redDotSprite:setVisible(false)
                return
            end

            local redDotData = 0
            for i,v in ipairs(tempData.redDotModelId or {}) do
                redDotData = NetworkResData:getRedDotInfoById(v)
                if redDotData == 1 then
                    break
                end
            end
            redDotSprite:setVisible(redDotData == 1)
        end

        local tempSprite = ui.createBubble({position = cc.p(btnSize.width - 30, btnSize.height - 30)})
        lvItem:addChild(tempSprite)

        local eventNames = {EventsName.eRedDotPrefix .. tostring(tempData.muduleId) }
        Notification:registerAutoObserver(tempSprite, dealRedDotVisible, eventNames)
        dealRedDotVisible(tempSprite)

        --提示倍数
        local activityInfo = NetworkResData:getTimedActivityOpenInfo(true, true)
        local activityMuduleId = convertModuleId[tempData.muduleId]
        if activityMuduleId and activityInfo[activityMuduleId] and activityInfo[activityMuduleId][1] and activityInfo[activityMuduleId][1].ExtraInfo and activityInfo[activityMuduleId][1].ExtraInfo.RefNum then
            local times = activityInfo[activityMuduleId][1].ExtraInfo.RefNum
            if times > 1 then
               local timesSprite = ui.newSprite("xshd_83.png")
               timesSprite:setPosition(cc.p(32, parentSize.height - 35))
               lvItem:addChild(timesSprite)
            end
        end
    end

    -- 名称
    local tempSprite, tempLabel = ui.createLabelWithBg({
        bgFilename = "zdjd_6.png",
        labelStr    = tempData.title,
        fontName    = _FONT_PANGWA,
        fontSize    = 32,
        color       = ColorList.ccGold,
        alignType   = ui.TEXT_ALIGN_CENTER,
        needShadow  = true,                  -- 是否需要阴影
    })
    tempSprite:setScale(0.7)
    tempSprite:setPosition(cc.p(parentSize.width / 2, parentSize.height * 0.5))
    lvItem:addChild(tempSprite)

    -- 描述
    if tempData.intro then
        local introLabel = ui.newLabel({
            text        = tempData.intro,
            font        = _FONT_DEFAULT,
            size        = 18,
            align       = ui.TEXT_ALIGN_CENTER,
            valign      = ui.TEXT_ALIGN_TOP,
            needOutLine = true,
            font        = _FONT_PANGWA,-- 是否需要阴影
            dimensions = cc.size(parentSize.width * 0.8, 0)
        })
        introLabel:setAnchorPoint(cc.p(0.5, 1))
        introLabel:setPosition(cc.p(parentSize.width / 2, parentSize.height * 0.45))
        lvItem:addChild(introLabel)
    end

    -- 如果未开启，标记开启等级
    if tempData.muduleId then
        local isOpen, retInfo = NetworkResData:modulePlayerIsOpen(tempData.muduleId)
        if not isOpen then
            local tempLabel = ui.newLabel({
                text        = string.format(TR("%d级开启"), retInfo.openLv),
                font        = _FONT_PANGWA,
                size        = 18,
                align       = ui.TEXT_ALIGN_CENTER,
                valign      = ui.TEXT_ALIGN_CENTER,
                needOutLine = true,
            })
            tempLabel:setPosition(cc.p(parentSize.width / 2, parentSize.height * 0.12))
            lvItem:addChild(tempLabel)
        else
            if tempData.muduleId == ModuleSub.eChallengeWrestle then
                local tempStr = ""
                if self.mWrestleSingupInfo and self.mWrestleSingupInfo.IsJoin == 1 then
                    tempStr = TR("Đã báo danh")
                end
                local lblSignupInfo = ui.newLabel({
                    text        = tempStr,
                    x           = 120,
                    y           = 28,
                    font        = _FONT_PANGWA,
                    size        = 18,
                    align       = ui.TEXT_ALIGN_CENTER,
                    valign      = ui.TEXT_ALIGN_CENTER,
                    color       = ColorList.ccLabelText,
                    needOutLine = true,
                })
                lvItem:addChild(lblSignupInfo)
            end
        end
    end

    if nextcall then
        local x, y = container:getPosition()
        container:setOpacity(0)
        container:setPosition(x-360, y)
        container:runAction(cc.Sequence:create({
            cc.Spawn:create({
                cc.MoveTo:create(0.16, cc.p(x+20, y)),
                cc.FadeTo:create(0.16, 255),
                cc.Sequence:create({cc.DelayTime:create(0.08), cc.CallFunc:create(nextcall)}),
            }),
            cc.MoveTo:create(0.06, cc.p(x, y))
        }))
    end
end

-------------------------------------------------------
---网络请求和响应
-------------------------------------------------------
--- 请求格斗大会报名信息
function ChallengeListLayer:requestWrestleSignupInfo()
    LoadingWait:begin(self)
    HttpRequest("Gddh", "SignupInfo", {}, handler(self, self.responseWrestleSignupInfo))
end

function ChallengeListLayer:responseWrestleSignupInfo(retVal)
    LoadingWait:ends()
    if retVal and retVal.Status == 0 then
        self.mWrestleSingupInfo = clone(retVal.Value)

        self.mListView:reloadData(nil, nil, not self.have_guide_)
        self.mListView:runAction(cc.Sequence:create({
            cc.DelayTime:create(0), cc.CallFunc:create(function()
                -- 执行该页面打新手引导
                self:executeGuide(true)
            end)
        }))
    end
end

--- 请求格斗大会报名
function ChallengeListLayer:requestWrestleApplyGroup()
    local curtime = NetworkResData:getCurrentTime()
    if  self.mWrestleSingupInfo.BeginDate < curtime and curtime < self.mWrestleSingupInfo.EndDate then
        LoadingWait:begin(self)
        HttpRequest("Gddh", "ApplyGroup", {}, handler(self, self.responseWrestleApplyGroup))
    else
        sharedDirector:pushScene(require("Challenge.WrestlePVP.WrestleRaceScene").new())
    end
end

function ChallengeListLayer:responseWrestleApplyGroup(retVal)
    LoadingWait:ends()
    if retVal and retVal.Status == 0 then
        sharedDirector:pushScene(require("Challenge.WrestlePVP.WrestleRaceScene").new(retVal.Value))
    end
end

-- =============================== 新手引导相关逻辑 ============================
--- 该页面新手引导现场恢复
function ChallengeListLayer:restoreGuide()
    local otherGuideId = GuideMng:getOtherGuideId()  -- 需要进行的非主引导
    if otherGuideId then
        local eventId = GuideMng:getGuideEventID(otherGuideId)
        if eventId == 178 -- 箭头指向空缺的碎片格子
            or eventId == 1781 -- 箭头指向碎片信息框的确定按钮
            or eventId == 179 -- 箭头指向第一个对手后方的“抢夺”按钮。
            or eventId == 1791 -- 箭头指向翻牌界面中的第一张牌
            or eventId == 180 -- 箭头指向合成按钮
            or eventId == 181 -- 箭头指向宝物界面右上方的关闭按钮
            or eventId == 182 -- 箭头指向挑战界面右上方的关闭按钮
            or eventId == 190 then-- 第二次进入夺宝页面（无箭头提示）
            game.replaceScene(require("Grab.GrabTreasureScene").new(), "CCtransitionCrossFade", 0.0)
        elseif eventId == 206 then-- 进入决斗页面（无箭头提示）
            sharedDirector:pushScene(require("Challenge.ArenaPVP.ArenaHomeScene").new(
                function(aLayer)
                    sharedDirector:popScene()

                    if self.onCloseCallback then
                        self.onCloseCallback(self)
                    else
                        self:removeFromParent()
                    end
                end
            ))
        elseif eventId == 234 then -- 进入“决战妖域”页面 (无箭头提示)
            game.replaceScene(require("GGZJ.GGZJHomeScene").new())
        else
            self:executeGuide()
        end
    end
end

--- 执行该页面当前的引导步骤
function ChallengeListLayer:executeGuide(mute)
    local function createGuideLayer(eventId)
        if self.mGuideLayer then
            self.mGuideLayer:setGuideInfo({
                mute             = mute,
                eventID          = eventId,
                getCrystalRectCb = handler(self, self.getGuideCrystalRect),
                getClickRectCb   = handler(self, self.getClickRect),
                nextStepCb       = handler(self, self.nextStep),
            })
        else
            self.mGuideLayer = require("Guide.GuideLayer").new({
                mute             = mute,
                eventID          = eventId,
                getCrystalRectCb = handler(self, self.getGuideCrystalRect),
                getClickRectCb   = handler(self, self.getClickRect),
                nextStepCb       = handler(self, self.nextStep),
            })
            self.mGuideLayer:setPosition(cc.p(0, 0))
            self:addChild(self.mGuideLayer)
        end
    end

    local otherGuideId = GuideMng:getOtherGuideId()  -- 需要进行的非主引导
    if otherGuideId then
        local eventId = GuideMng:getGuideEventID(otherGuideId)
        if eventId == 177 -- 箭头指向“夺宝”
            or eventId == 182 -- 箭头指向挑战界面右上方的关闭按钮
            or eventId == 189 -- 箭头指向“夺宝”
            or eventId == 205  -- 箭头指向决斗按钮
            or eventId == 233  -- 箭头指向大厅的“决战妖域”按钮
            or eventId == 243 -- 箭头指向斗武大会
            or eventId == 313 -- 箭头指向妖灵塔按钮
            or eventId == 319 then -- 妖灵引导->指向血战妖域
            createGuideLayer(eventId)
            return
        end
    end

    -- 如果当前步骤没有在该页面内，则不需要引导页面对象了
    if self.mGuideLayer then
        self.mGuideLayer:removeFromParent()
        self.mGuideLayer = nil
    end
end

--- 获取引导的透明区域
--[[
-- 参数：
eventId：事件ID
]]
function ChallengeListLayer:getGuideCrystalRect(eventId)
    if eventId == 177 then -- 箭头指向“夺宝”
        return getControlWorldSpaceRect(self.mModuleButtonList[ModuleSub.eChallengeGrab])
    elseif eventId == 182 then -- 箭头指向挑战界面右上方的关闭按钮
        return getControlWorldSpaceRect(self.mCloseButton)
    elseif eventId == 189 then -- 箭头指向“夺宝”
        return getControlWorldSpaceRect(self.mModuleButtonList[ModuleSub.eChallengeGrab])
    elseif eventId == 205 then -- 箭头指向决斗按钮
        return getControlWorldSpaceRect(self.mModuleButtonList[ModuleSub.eChallengeArena])
    elseif eventId == 233 then -- 箭头指向大厅的“决战妖域”按钮
        return getControlWorldSpaceRect(self.mModuleButtonList[ModuleSub.eChallengeGGZJ])
    elseif eventId == 243 then -- 箭头指向斗武大会
        return getControlWorldSpaceRect(self.mModuleButtonList[ModuleSub.eChallengeWrestle])
    elseif eventId == 313 then -- 箭头指向血战妖域按钮
        return getControlWorldSpaceRect(self.mModuleButtonList[ModuleSub.ePracticeBloodyDemonDomain])
    elseif eventId == 319 then -- 点击“血战妖域”
        return getControlWorldSpaceRect(self.mModuleButtonList[ModuleSub.ePracticeBloodyDemonDomain])
    end

    return cc.rect(0, 0, 0, 0)
end

--- 获取引导的点击区域
--[[
-- 参数：
eventId：事件ID
]]
function ChallengeListLayer:getClickRect(eventId)
    if eventId == 177 then -- 箭头指向“夺宝”
        return getControlWorldSpaceRect(self.mModuleButtonList[ModuleSub.eChallengeGrab])
    elseif eventId == 182 then -- 箭头指向挑战界面右上方的关闭按钮
        return getControlWorldSpaceRect(self.mCloseButton)
    elseif eventId == 189 then -- 箭头指向“夺宝”
        return getControlWorldSpaceRect(self.mModuleButtonList[ModuleSub.eChallengeGrab])
    elseif eventId == 205 then -- 箭头指向决斗按钮
        return getControlWorldSpaceRect(self.mModuleButtonList[ModuleSub.eChallengeArena])
    elseif eventId == 233 then -- 箭头指向大厅的“决战妖域”按钮
        return getControlWorldSpaceRect(self.mModuleButtonList[ModuleSub.eChallengeGGZJ])
    elseif eventId == 243 then -- 箭头指向斗武大会
        return getControlWorldSpaceRect(self.mModuleButtonList[ModuleSub.eChallengeWrestle])
    elseif eventId == 313 then -- 箭头指向神兵地穴按钮
        return getControlWorldSpaceRect(self.mModuleButtonList[ModuleSub.ePracticeBloodyDemonDomain])
    elseif eventId == 319 then -- 点击“血战妖域”
        return getControlWorldSpaceRect(self.mModuleButtonList[ModuleSub.ePracticeBloodyDemonDomain])
    end

    return cc.rect(0, 0, 0, 0)
end

--- 执行下一步引导
--[[
-- 参数：
eventId：事件ID
]]
function ChallengeListLayer:nextStep(eventId, guideId)
    if eventId == 177 -- 箭头指向“夺宝”
        or eventId == 182 -- 箭头指向挑战界面右上方的关闭按钮
        or eventId == 189 -- 箭头指向“夺宝”
        or eventId == 205  -- 箭头指向决斗按钮
        or eventId == 233  -- 箭头指向大厅的“决战妖域”按钮
        or eventId == 243 -- 箭头指向斗武大会
        or eventId == 313 -- 箭头指向妖灵塔按钮
        or eventId == 319 then -- 点击“血战妖域”
        local otherGuideId = guideId or GuideMng:getOtherGuideId()  -- 需要进行的非主引导
        GuideMng:addGuideOrdinal(otherGuideId)
    end

    self:executeGuide()
end

return ChallengeListLayer
