--[[
    文件名：RecruitScene.lua
	描述：购买主页
	创建人：shuaixitao
	创建时间：2014.09.17
-- ]]

require("Config.CallequipConfig")
require("Config.VipBuyLimitModel")

local TimeTick = require("Common.TimeTickCache")

local Ctrl = require("Common.Ctrl")
local scheduler = cc.Director:getInstance():getScheduler()

local PageType = {
    PERSON = 1,
    EQUIP = 2
}
local PageList = {
    {
        type = PageType.PERSON,
        text = TR("人物购买"),
        pos = cc.p(120, 595),
        tag = ModuleSub.eHeroRecruit    -- "学员购买"
    },
    {
        type = PageType.EQUIP,
        text = TR("装备购买"),
        pos = cc.p(280, 595),
        tag = ModuleSub.eEquipRecruit   -- "装备购买"
    }
}

--- 购买类型枚举
local RecruitEnum = {
    normal      = 1,
    normalTen   = 10,
    good        = 2,
    excellent   = 3,
    excellentEx = 30
}

require("Config.HeroRecruitModel")
local normalUse = AnalysisStrResList(HeroRecruitModel.items[RecruitEnum.normal].recruitUse)[1]
local RECRUIT_HERO_TOKEN = normalUse.modelId

local StudentData = {
    {star = string.format(TR("送%s绿色%s~%s橙色"), ColorList.green,  ColorList.white, ColorList.oranger), title = "zhh_10.png", button = nil},
    {star = string.format(TR("送%s蓝色%s~%s橙色"), ColorList.blue,   ColorList.white, ColorList.oranger), title = "zhh_09.png", button = nil},
    {star = string.format(TR("送%s紫色%s~%s橙色"), ColorList.purple, ColorList.white, ColorList.oranger), title = "zhh_08.png", button = nil}
}

local RecruitScene = class("RecruitScene", function()
    return ui.newScene("RecruitScene")
end)

function RecruitScene:ctor(recruitType, onCloseClicked)
    self.mFirstZi = false
    self.mOutBestCount = 10
    self.mEnterEquipLayer = false
    self.mGoodFreeTime = 0
    self.mExcellentFreeTime = 0
    --
    self.mGetStoneCoolTime = 0
    --
    self.mCurrentPageType = recruitType or PageType.PERSON
    self.mPageButtonList = {}

    --- 父背景图
    self.mLayer = require("Common.CommonBgLayer").new({
        bgSprite = "zhh_46.jpg",
        title = "",
        useBgAsParent = true,
        closeBtnImage = "c_15.png",
        showPlayerAttrs = {ResourcetypeSub.eDiamond, ResourcetypeSub.eGold},
        returnAction = function()
            --- 新手引导逻辑
            local eventId = GuideMng:getGuideEventID(GuideMng.mainGuideId)
            if eventId == 106 then-- 箭头指向购买界面的关闭按钮
--                or eventId == 132 then -- 箭头指向购买界面的关闭按钮
                self:nextStep(eventId)
            end
            --- 新手引导逻辑结束
            if onCloseClicked then
                onCloseClicked()
            else
                game.replaceRootScene(require("Home.HomeScene").new(), "CCtransitionCrossFade", 0.3)
            end
        end})
    self:addChild(self.mLayer)
    self.mParentLayer = self.mLayer:getBackgroundSprite()

    self.mLayer.mPlayerAttrNodes[ResourcetypeSub.eGold].sprite:setPosition(cc.p(690, 600))
    self.mLayer.mPlayerAttrNodes[ResourcetypeSub.eDiamond].sprite:setPosition(cc.p(865, 600))

    local titleBkg = cc.Sprite:create("zhh_47.png")
    titleBkg:setPosition(cc.p(780,600))
    self.mParentLayer:addChild(titleBkg)

    self:createPagesButton()

    self.mBackLayer = cc.Sprite:create("zhh_41.png")
    self.mBackLayer:setPosition(cc.p(568, 295))
    self.mParentLayer:addChild(self.mBackLayer)
end

function RecruitScene:onEnter()

end

function RecruitScene:onEnterTransitionFinish()
    self:setCurrentPage(self.mCurrentPageType)
    if self.mCurrentPageType == PageType.PERSON and not self.mTimerStart then
        self:requestRecruitInfo()
    end
    if self.mCurrentPageType == PageType.EQUIP and not self.mEquitTimeStart then
        self:requestEquipInfo()
    end

    -- 获取缓存时间
    if not self.mTimerStart then
        local goodFreeTime = TimeTick:getTick("RecruitScene.mGoodFreeTime")
        if goodFreeTime >= 0 then
            self.mGoodFreeTime = goodFreeTime
        end

        local excellentFreeTime = TimeTick:getTick("RecruitScene.mExcellentFreeTime")
        if excellentFreeTime >= 0 then
            self.mExcellentFreeTime = excellentFreeTime
        end

        local getStoneCoolTime = TimeTick:getTick("RecruitScene.mGetStoneCoolTime")
        if getStoneCoolTime >= 0 then
            self.mGetStoneCoolTime = getStoneCoolTime
        end

        if self.mCurrentPageType == PageType.PERSON then
            if goodFreeTime >= 0 and excellentFreeTime >= 0 then
                self.mTimerStart = true
            end
        elseif self.mCurrentPageType == PageType.EQUIP then
            if getStoneCoolTime >= 0 then
                self.mEquitTimeStart = true
            end
        end
    end

    dump("RecruitScene:onEnter")
    if self.mNewDuanZaoSprite then
        dump("refersh redDotInfo")
        local tempCount = NetworkResData:getRedDotInfoById(ModuleSub.eEquip)
        local visble = tempCount ~= 0 or CalcPrefData:getSlotEquipCanStep()
        self.mNewDuanZaoSprite:setVisible(visble)
    end

    if not self.mScheduleHandle then
        local onScheduler = function()
            if self.mGoodFreeTime > 0 then
                self.mGoodFreeTime = self.mGoodFreeTime - 1
            end
            if self.mExcellentFreeTime > 0 then
                self.mExcellentFreeTime = self.mExcellentFreeTime - 1
            end

            if self.mGetStoneCoolTime > 0 then
                self.mGetStoneCoolTime = self.mGetStoneCoolTime - 1
            end

            --- 刷新倒计时时间
            self:updateTimerLable()
        end
        self.mScheduleHandle = scheduler:scheduleScriptFunc(onScheduler, 1.0, false)
    end

    -- 纠正该页面到引导步骤
    self:correctGuideEventId()
    -- 执行该页面当前的新手引导
    self:executeGuide()
end

function RecruitScene:onExit()
    if self.mScheduleHandle  then
        scheduler:unscheduleScriptEntry(self.mScheduleHandle)
        self.mScheduleHandle = nil
        self.mEquitTimeStart = false
        self.mTimerStart = false
    end
end

function RecruitScene:onCloseScene()
end

function RecruitScene:createPagesButton()
--    for i = 1, table.maxn(PageList) do
--        local pageInfo = PageList[i]
--        local pButton = ui.newButton({
--            normalImage = "c_10.png",
--            lightedImage = "c_9.png",
--            text = pageInfo.text,
--            fontSize = 26,
--            position = pageInfo.pos,
--            textColor = ColorList.ccWhite,
--            outlineColor = ColorList.ccOutline,
--            titlePosRateY = 0.45,
--            clickAction = function()2
--                self:setCurrentPage(pageInfo.type)
--
--                -- 新手引导逻辑开始
--                if PageList[i].type == PageType.EQUIP then
--                    local otherGuideId = GuideMng:getOtherGuideId()
--                    if otherGuideId then
--                        local eventId = GuideMng:getGuideEventID(otherGuideId)  -- 需要进行的非主引导
--                        if eventId == 7502 then -- 箭头指向“装备”页签
--                            self:nextStep(eventId, otherGuideId)
--                        end
--                    end
--                end
--                -- 新手引导逻辑结束
--            end
--        })
--        pButton.pageType = pageInfo.type
--        pButton.tag = pageInfo.tag
--        self.mParentLayer:addChild(pButton)
--
--        local tempSprite, tempLabel = ui.createBubble({
--            hintStr = "",
--            needFlash = true,
--        })
--        tempSprite:setVisible(false)
--        tempSprite:setTag(pageInfo.tag)
--        tempSprite:setPosition(cc.p(138,55))
--        pButton:addChild(tempSprite)
--
--        self.mPageButtonList[pageInfo.tag] = pButton
--    end
end

function RecruitScene:setCurrentPage(page)
    if self.mCurrentPageType == page then
        print("then same page,return")
        for _, button in pairs(self.mPageButtonList) do
            if  button.pageType == type then
                button:setHighlighted(true)
                return
            end
        end
    end

    if page == PageType.EQUIP then
        local isOpen, retInfo = NetworkResData:modulePlayerIsOpen(ModuleSub.eEquipRecruit)
        if not isOpen then
            return ui.showFlashView({parent = self, text = retInfo.openMessage})
        end
    end

    self.mCurrentPageType = page
    if self.mEquipRecruitLayer then
        self.mEquipRecruitLayer:setVisible(false)
    end
    if self.mPersonRecruitLayer then
        self.mPersonRecruitLayer:setVisible(false)
    end
    for _, button in pairs(self.mPageButtonList) do
        button:setHighlighted(button.pageType == page)
    end
    if self.mCurrentPageType == PageType.PERSON then
        self:showPersonLayer()
    elseif  self.mCurrentPageType == PageType.EQUIP then
        self:showEquipLayer()
    end
end

-- 显示人物购买页面
function RecruitScene:showPersonLayer()
    print("RecruitScene:showPersonRecruitLayer\n")
    if not self.mPersonRecruitLayer then
        self.mPersonRecruitLayer = cc.Layer:create()
        self.mParentLayer:addChild(self.mPersonRecruitLayer)

        --local recruitButton = ui.newButton({
        --    normalImage = "zhh_07.png",
        --    position = cc.p(90 , 500),
        --    clickAction = function()
        --        self:addChild(require("Store.RecruitPreviewLayer").new(1))
        --    end
        --})
        --self.mPersonRecruitLayer:addChild(recruitButton)

        local ruleBtn = ui.newButton({
            normalImage = "zh_4.png",
            position    = cc.p(90 , 500),
            clickAction = function ( ... )
                require("Data.Rule")
                ui.showRole(RuleDescription.eRecruit.desInfor)
            end
        })
        self.mPersonRecruitLayer:addChild(ruleBtn)

        local rechargeBtn = ui.newButton({
            normalImage = "zhh_18.png",
            position    = cc.p(1050, 500),
            clickAction = function()
                local pagetype = self.mCurrentPageType
                game.replaceScene(require("Store.RechargeScene").new(function()
                    game.replaceScene(require("Store.RecruitScene").new(pagetype))
                end))
            end
        })
        self.mPersonRecruitLayer:addChild(rechargeBtn)

        self:createListView()
        self:refreshListView()
        return
    end
    self.mPersonRecruitLayer:setVisible(true)
end

-- 显示装备购买页面
function RecruitScene:showEquipLayer()
    print("RecruitScene:showPersonEquipLayer\n")
    if not self.mEquipRecruitLayer then
        self.mEquipRecruitLayer = cc.Layer:create()
        self.mParentLayer:addChild(self.mEquipRecruitLayer)

        local bkg = cc.Sprite:create("zhh_49.png")
        bkg:setPosition(cc.p(568, 295))
        self.mEquipRecruitLayer:addChild(bkg)

        -- 添加冒泡效果
        self:addMaoPaoEffect(bkg)

        ---
        local btnStorePreview = ui.newButton({
            normalImage = "zhh_51.png",
            position = cc.p(1040 , 500),
            clickAction = function()
                self:addChild(require("Store.EquipRecruitPreviewLayer").new())
            end
        })
        self.mEquipRecruitLayer:addChild(btnStorePreview)

        -- 锻造 按钮
        local btnEquipmentScene = ui.newButton({
            normalImage = "dz_33.png",
            position    = cc.p(1040, 385),
            clickAction = function()
                local pagetype = self.mCurrentPageType
                game.replaceScene(require("Equipment.EquipmentScene").new{
                    currLayerFlag = EquipPageFlag.eEquipmentEnhance,
                    returnCallback = function()
                        game.replaceScene(require("Store.RecruitScene").new(pagetype))
                    end,
                })
            end
        })
        self.mEquipRecruitLayer:addChild(btnEquipmentScene)

        self.mNewDuanZaoSprite = ui.createBubble({
            hintStr = "",
            needFlash = true,
        })
        self.mNewDuanZaoSprite:setVisible(false)
        self.mNewDuanZaoSprite:setPosition(cc.p(80, 80))
        btnEquipmentScene:addChild(self.mNewDuanZaoSprite)
        local tempCount = NetworkResData:getRedDotInfoById(ModuleSub.eEquip)
        if tempCount ~= 0 or CalcPrefData:getSlotEquipCanStep() or NetworkResData:haveRecommeComposeEquips() then
             self.mNewDuanZaoSprite:setVisible(true)
        end

        -- 装备购买1次 按钮
        self.mBtnEquipRecruitOne = ui.newButton({
            normalImage = "c_7.png",
            text        = TR("购买一次"),
            fontSize    = 24,
            position    = cc.p(580, 140),
            clickAction = function()
                -- 新手引导逻辑开始
                local otherGuideId = GuideMng:getOtherGuideId()
                if otherGuideId then
                    local eventId = GuideMng:getGuideEventID(otherGuideId)  -- 需要进行的非主引导
                    if eventId == 7503 then -- 箭头指向“抽一次”按钮
                        self:nextStep(eventId, otherGuideId)
                    end
                end
                -- 新手引导逻辑结束
                self:requestRecruitEquip(1)
            end
        })
        self.mEquipRecruitLayer:addChild(self.mBtnEquipRecruitOne)

        local iconName = GetPlayerAttrImage(ResourcetypeSub.eDiamond)
        self.mLblEquipOnceDiamond = ui.newLabel({
            text         = string.format("{%s}{8de4ff}%d",iconName, CallequipConfig.items[1].perPrice),
            x            = 580,
            y            = 90,
            font         = _FONT_TITLE,
            size         = 20,
            color        = ColorList.ccWhite,
            needOutLine  = true,
            outlineColor = ColorList.ccOutline,
            align        = ui.TEXT_ALIGN_CENTER,
            valign       = ui.TEXT_ALIGN_CENTER,
        })
        self.mEquipRecruitLayer:addChild(self.mLblEquipOnceDiamond)

        -- 是否打折
        local welfare = require("TimedActivity.WelfareData")
        local priceSave = welfare:getRecruitEquip()
        if priceSave then
            local cutLine = cc.Sprite:create("sc_13.png")
            cutLine:setScaleX(0.35)
            cutLine:setPosition(600, 80)
            self.mEquipRecruitLayer:addChild(cutLine)

            -- 保存,免费时setVersitble(false)
            self.mLblEquipOnceDiamond.cutLine = cutLine

            local priceLabel = ui.newLabel{
                text        = math.ceil(CallequipConfig.items[1].perPrice * priceSave / 100),
                color       = ColorList.ccGold,
                font        = _FONT_PANGWA,
                needOutLine = true,
            }
            priceLabel:setPosition(570, 60)
            priceLabel:setAnchorPoint(cc.p(0, 0.5))
            self.mEquipRecruitLayer:addChild(priceLabel)

             -- 保存,免费时setVersitble(false)
            self.mLblEquipOnceDiamond.priceLabel = priceLabel
        end

        -- 1次免费购买剩余时间
        self.mLabelStoneCoolTime = ui.newLabel({
            text         = "{fbfe00}{ffffff}",
            x            = 710,
            y            = 260,
            font         = _FONT_TITLE,
            size         = 25,
            color        = ColorList.ccWhite,
            needOutLine  = true,
            outlineColor = ColorList.ccOutline,
            align        = ui.TEXT_ALIGN_CENTER,
            valign       = ui.TEXT_ALIGN_CENTER,
        })
        self.mEquipRecruitLayer:addChild(self.mLabelStoneCoolTime)

        -- 装备购买十次
        self.mBtnEquipRecruitTen = ui.newButton({
            normalImage = "c_7.png",
            text        = TR("购买十次"),
            fontSize    = 24,
            position    = cc.p(860, 140),
            clickAction = function()
                self:requestRecruitEquip(10)
            end
        })
        self.mEquipRecruitLayer:addChild(self.mBtnEquipRecruitTen)

        self.mEquipRecruitTenDiamond = ui.newLabel({
            text        = string.format("{%s}{8de4ff}%d",iconName, CallequipConfig.items[1].tenTimesPrice),
            x           = 860,
            y           = 90,
            font        = _FONT_TITLE,
            size        = 20,
            color       = ColorList.ccWhite,
            needOutLine = true,
            outlineColor = ColorList.ccOutline,
        })
        self.mEquipRecruitLayer:addChild(self.mEquipRecruitTenDiamond)

        -- 是否打折活动
        if priceSave then
            local cutLine = cc.Sprite:create("sc_13.png")
            cutLine:setScaleX(0.4)
            cutLine:setPosition(20, -10)
            self.mEquipRecruitTenDiamond:addChild(cutLine)

            local priceLabel = ui.newLabel{
                text        = math.ceil(CallequipConfig.items[1].tenTimesPrice * priceSave / 100),
                color       = ColorList.ccGold,
                font        = _FONT_PANGWA,
                needOutLine = true,
            }
            priceLabel:setPosition(-10, -30)
            priceLabel:setAnchorPoint(cc.p(0, 0.5))
            self.mEquipRecruitTenDiamond:addChild(priceLabel)
        end

        self.mEquipLeftCountLabel = ui.newLabel({
            text       = "",
            x          = 661.5,
            y          = 419,
            size       = 38,
            font       = _FONT_TITLE,
            color      = cc.c3b(0xD4, 0x1E, 0x1E),
            needShadow = true,
            align      = ui.TEXT_ALIGN_CENTER,
            valign     = ui.TEXT_ALIGN_CENTER,
        })
        self.mEquipRecruitLayer:addChild(self.mEquipLeftCountLabel)

        if not self.mEnterEquipLayer then
            self:requestEquipInfo()
        end
        return
    end
    self.mEquipRecruitLayer:setVisible(true)
end

function RecruitScene:createListView()
    local listView = cc.Node:create()
    listView:setVisible(false)
    listView:setContentSize(cc.size(960, 480))
    listView:setPosition(cc.p(112, 40))
    self.mPersonRecruitLayer:addChild(listView, 1)
    self.mListView = listView

    local container = cc.Node:create()
    container:setContentSize(cc.size(960, 480))
    container:setPosition(cc.p(112, 40))
    self.mPersonRecruitLayer:addChild(container)

    --local summonlist = {}
    local x, margin = 0, 5
    local cellSize = cc.size(295, 480)

    for i, v in ipairs(StudentData) do
        local tempNode = cc.Node:create()
        tempNode:setContentSize(cellSize)
        tempNode:setPosition(x, 0)
        container:addChild(tempNode)

        x = x + cellSize.width + margin

        local summonBtn = self:newRecruitItem(i, function()
            --- 新手引导逻辑
            local eventId = GuideMng:getGuideEventID(GuideMng.mainGuideId)
            if eventId == 104  -- 箭头指向宿命购买
                or eventId == 1051 then -- 精灵引导指向宿命购买模块（130）
                --                        or eventId == 130 then -- 精灵引导指向灵魂模块
                self:nextStep(eventId)
            end
            --- 新手引导逻辑结束

            if i == RecruitEnum.excellent then
                local isFreeOnce = (self.mExcellentFreeTime <= 0)
                local singleUsed = self:getHeroRecruitConsumeByType(RecruitEnum.excellent)
                local tenConsume = self:getHeroRecruitConsumeByType(RecruitEnum.excellentEx)

                -- 是否打折
                local priceSave = require("TimedActivity.WelfareData"):getRecruitHero()
                -- 购买一次的价格
                local singleCnt = {
                    resourcetypeSub = ResourcetypeSub.eDiamond,
                    modelId         = 0,
                    count           = singleUsed.count * (priceSave and (priceSave / 100) or 1),
                }
                -- 购买十次价格
                local tenCnt = {
                    resourcetypeSub = ResourcetypeSub.eDiamond,
                    modelId         = 0,
                    count           = tenConsume.count * (priceSave and (priceSave / 100) or 1)
                }

                self:addChild(require("Store.BatchRecruitLayer").new({
                    callback     = handler(self, self.requestRecruit),
                    oneceConsume = isFreeOnce and TR("本次免费") or singleCnt,
                    tenConsume   = tenCnt,
                    outBestCount = tonumber(self.mOutBestCount) or 10,
                    firstZi      = self.mFirstZi,
                    typeOnce     = RecruitEnum.excellent,
                    typeTen      = RecruitEnum.excellentEx,
                }))
            elseif i == RecruitEnum.normal then
                -- 购买令数量
                local normalUseRecourceCnt = NetworkResData:getGoodsCountByModelId(RECRUIT_HERO_TOKEN)
                if normalUseRecourceCnt >= 10 then
                    local onceConsume = self:getHeroRecruitConsumeByType(RecruitEnum.normal)
                    local tenConsume = self:getHeroRecruitConsumeByType(RecruitEnum.normalTen)

                    self:addChild(require("Store.BatchRecruitLayer").new({
                        title        = TR("梦境购买"),
                        callback     = handler(self, self.requestRecruit),
                        tips         = string.format(TR("拥有10个以上%s可使用10连招"), GoodsModel.items[onceConsume.modelId].name),
                        typeOnce     = RecruitEnum.normal,
                        typeTen      = RecruitEnum.normalTen,
                        oneceConsume = onceConsume,
                        tenConsume   = tenConsume,
                    }))
                else
                    self:requestRecruit(i)
                end
            else
                self:requestRecruit(i)
            end
        end)
        summonBtn:setPosition(155, 240)
        tempNode:addChild(summonBtn)
        v.button = summonBtn

        summonBtn:runOpenAction(true, nil, function()
            self.mListView:setVisible(true)
        end)
    end
end

function RecruitScene:refreshListView()
    if not self.mListView then
        print("NOT ListView, return ")
        return
    end
    self.mListView:removeAllChildren()
    self:createRecruitItem()
end

--- 刷新免费购买的倒计时
function RecruitScene:updateTimerLable()
    local text = ""
    if self.mPersonRecruitLayer then
        if self.mLableGoodFreeRecruitTime then
            if self.mGoodFreeTime > 0 then
                text = string.format(TR("{fbfe00}%s{ffffff}后免费"),formatTimeEx(self.mGoodFreeTime))
            else
                text = TR("{ffffff}今日免费一次购买")
            end
            self.mGoodFreeTag:setVisible(self.mGoodFreeTime <= 0)
            self.mLableGoodFreeRecruitTime:setString(text)
        end

        if self.mLableExcellentFreeRecruitTime then
            if self.mExcellentFreeTime > 0 then
                text = string.format(TR("{fbfe00}%s{ffffff}后免费"),formatTimeEx(self.mExcellentFreeTime))
            else
                text = TR("{ffffff}今日免费一次购买")
            end
            self.mExcellentFreeTag:setVisible(self.mExcellentFreeTime <= 0)
            self.mLableExcellentFreeRecruitTime:setString(text)
        end
    end

    if self.mEquipRecruitLayer then
        if self.mLabelStoneCoolTime then
            self.mLabelStoneCoolTime:setVisible(self.mGetStoneCoolTime > 0 and not self.mShowRecruitEquip)
            if self.mGetStoneCoolTime > 0 then
                text = string.format(TR("{fbfe00}%s{ffffff}后免费购买一次"),formatTimeEx(self.mGetStoneCoolTime))
                self.mLabelStoneCoolTime:setString(text)
                local iconName = GetPlayerAttrImage(ResourcetypeSub.eDiamond)
                self.mLblEquipOnceDiamond:setString(string.format("{%s}{8de4ff}%d",iconName, CallequipConfig.items[1].perPrice))

                if self.mLblEquipOnceDiamond.priceLabel then
                    self.mLblEquipOnceDiamond.priceLabel:setVisible(self.mLabelStoneCoolTime:isVisible())
                    self.mLblEquipOnceDiamond.cutLine:setVisible(self.mLabelStoneCoolTime:isVisible())
                end
            else
                if self.mIsGetEquipInfo then
                    if self.mLblEquipOnceDiamond.priceLabel then
                        self.mLblEquipOnceDiamond.priceLabel:setVisible(false)
                        self.mLblEquipOnceDiamond.cutLine:setVisible(false)
                    end
                    self.mLblEquipOnceDiamond:setString(TR("本次购买免费"))
                end
            end
        end
    end
end

function RecruitScene:createRecruitItem()
    local summonlist = {}

    local container = self.mListView

    local x, margin = 0, 5
    local cellSize = cc.size(295, 480)
    for i, v in ipairs(StudentData) do
        local tempNode = cc.Node:create()
        tempNode:setContentSize(cellSize)
        tempNode:setPosition(x, 0)
        container:addChild(tempNode)
        x = x + cellSize.width + margin

        self:createConsumeItem(i, tempNode)
    end
end

function RecruitScene:getHeroRecruitConsumeByType(type)
    require("Config.HeroRecruitModel")
    for k,v in pairs(HeroRecruitModel.items) do
        if k == type then
            local retsList = AnalysisStrResList(v.recruitUse)
            return  retsList[1]
        end
    end
end

function RecruitScene:refreshCallEquipInfo()
    if not self.mEquipRecruitLayer then
        return
    end

    if self.mCallEquipInfo["IsFrist"] > 0 then
        -- 首次钻石抽必出橙
        if not self.mEquipRecruitLayer._firstCallEquip then
            local tmpSprite = cc.Sprite:create("zhh_45.png")
            tmpSprite:setPosition(cc.p(710, 420))
            self.mEquipRecruitLayer:addChild(tmpSprite)

            self.mEquipRecruitLayer._firstCallEquip = tmpSprite
        end

        -- 还为进行首抽,只接return
        return
    elseif self.mEquipRecruitLayer._firstCallEquip then
        self.mEquipRecruitLayer._firstCallEquip:removeFromParent()
        self.mEquipRecruitLayer._firstCallEquip = nil
    end

    if self.mEquipRecruitLayer._specifiedColorSprite then
        self.mEquipRecruitLayer._specifiedColorSprite:removeFromParent()
        self.mEquipRecruitLayer._specifiedColorSprite = nil
    end

    self.mEquipLeftCountLabel:setVisible(self.mCallEquipInfo["CallCount"] ~= 0)

    local colorImage = ""
    if self.mCallEquipInfo["CallCount"] == 0 then
        -- 本次必出紫色或者橙色装备
        if self.mCallEquipInfo["ColorLv"] == 4 then
            colorImage = "zhh_54.png"  -- 紫色
        else
            colorImage = "zhh_43.png"
        end
    else
        -- 再召 次必出紫色或者橙色装备
        if self.mCallEquipInfo["ColorLv"] == 4 then
            colorImage = "zhh_53.png" -- 紫色
        else
            colorImage = "zhh_52.png"
        end

        -- 剩余次数
        self.mEquipLeftCountLabel:setString(tostring(self.mCallEquipInfo["CallCount"]))
    end

    local tmpSprite = cc.Sprite:create(colorImage)
    tmpSprite:setPosition(cc.p(710, 420))
    self.mEquipRecruitLayer:addChild(tmpSprite)
    self.mEquipRecruitLayer._specifiedColorSprite = tmpSprite
end

function RecruitScene:updateLayer()
    --- 刷新Layer信息
    print("updateLayer")
    if self.mCurrentPageType == PageType.PERSON then
        self:refreshListView()
    elseif self.mCurrentPageType == PageType.EQUIP then
        print("PageType.EQUIP")
        self:refreshCallEquipInfo()
    end
    self.mLayer:refreshPlayerAttrs()
    self:refreshRedDot()
end

--- 获取可存储英雄的剩余容量
function RecruitScene:getHeroCapacity()
    -- 武将列表
    local allHeroList = NetworkResData:getHeroList(false)
    local battleHeroList = NetworkResData:getInFormationHero(false)
    local unBattleHeroCount = table.maxn(allHeroList) - table.maxn(battleHeroList)

    local bagSize = 0
    local bagInfoList = NetworkResData:getAllBagInfo()
    for _, v in pairs(bagInfoList) do
        if v.BagModelId == BagType.eHero then
            bagSize = v.Size
            break
        end
    end
    return bagSize - unBattleHeroCount
end

-- 购买消耗
function RecruitScene:createConsumeItem(i, lvItem)
    local tempModel = HeroRecruitModel.items[i]
    if not tempModel or not tempModel.recruitUse then
        dump("not exist model")
        return
    end

    local recruitConsume = AnalysisStrResList(tempModel.recruitUse)[1]
    if (self.mGoodFreeTime > 0 and i == 2) or (self.mExcellentFreeTime > 0 and i == 3) then
        local iconName = GetPlayerAttrImage(ResourcetypeSub.eDiamond)
        local iconLabel = ui.createLabelWithBg({
            bgFilename  = iconName,
            labelStr    = tostring(recruitConsume.count),
            fontSize    = 22,
            alignType   = ui.TEXT_ALIGN_LEFT,
            color       = cc.c3b(0x8d, 0xe4, 0xff),
            needOutLine = true,
            offset      = 45
        })
        lvItem:addChild(iconLabel)

        if tempModel.extraRewardsC and tempModel.extraRewardsC ~= "" then
            local extra = AnalysisStrResList(tempModel.extraRewardsC)[1]
            local extraRewardLabel = ui.newLabel({
                text        = string.format(TR("得{%s}#00FF00%d"), getDaibiImage(extra.resourcetypeSub, extra.modelId), extra.count),
                font        = _FONT_PANGWA,
                size        = 22,
                needOutLine = true,
            })
            extraRewardLabel:setAnchorPoint(cc.p(1, 0.5))
            extraRewardLabel:setPosition(cc.p(lvItem:getContentSize().width - 20, 20))
            lvItem:addChild(extraRewardLabel)

            iconLabel:setAnchorPoint(cc.p(0, 0.5))
            iconLabel:setPosition(cc.p(30, 20))
        else
            iconLabel:setAnchorPoint(cc.p(0.5, 0.5))
            iconLabel:setPosition(cc.p(lvItem:getContentSize().width / 2 - 20, 20))
        end

        local welfare = require("TimedActivity.WelfareData")
        -- 是否打折
        local priceSave = welfare:getRecruitHero()
        if priceSave then
            local cutLine = cc.Sprite:create("sc_13.png")
            cutLine:setScaleX(0.2 + i * 0.05)
            cutLine:setAnchorPoint(cc.p(0, 0.5))
            cutLine:setPosition(40, 20)
            iconLabel:addChild(cutLine)

            local priceLabel = ui.newLabel{
                text        = math.ceil(recruitConsume.count * priceSave / 100),
                color       = ColorList.ccGold,
                font        = _FONT_PANGWA,
                x           = 40 + 20 * i,
                y           = 20,
                needOutLine = true,
            }
            priceLabel:setAnchorPoint(cc.p(0, 0.5))
            iconLabel:addChild(priceLabel)
        end
    end

    if i == 1 then
        self.mRecruitTokenCount = NetworkResData:getGoodsCountByModelId(recruitConsume.modelId)
        self.mLableRecruitToken = ui.newLabel({
            text        = string.format(TR("拥有购买符{%s}X%d"), "db_50003.png", self.mRecruitTokenCount),
            x           = 155,
            y           = 20,
            font        = _FONT_TITLE,
            size        = 23,
            color       = ColorList.ccWhite,
            needOutLine = true,
        })
        lvItem:addChild(self.mLableRecruitToken)
    elseif i == 2 then  --- 4星
        self.mLableGoodFreeRecruitTime = ui.newLabel({
            text        = "{fbfe00}{ffffff}",
            x           = 154,
            y           = 92,
            font        = _FONT_TITLE,
            size        = 21,
            color       = ColorList.ccWhite,
            needOutLine = true,
        })
        lvItem:addChild(self.mLableGoodFreeRecruitTime)

        -- 免费标识
        local freeTag = ui.newSprite("zhh_55.png")
        freeTag:setPosition(280, 295)
        lvItem:addChild(freeTag)
        freeTag:setVisible(false)

        self.mGoodFreeTag = freeTag

        --if self.mGoodFreeTime > 0 and self.mMidAlreadyUseResource == false then
        --    self.mImgFirst4StartReward = cc.Sprite:create("zhh_15.png")
        --    self.mImgFirst4StartReward:setPosition(cc.p(155, 130))
        --    lvItem:addChild(self.mImgFirst4StartReward)
        --end
    elseif i == 3 then --- 5星
        self.mLableExcellentFreeRecruitTime = ui.newLabel({
            text        = "{fbfe00}{ffffff}",
            x           = 154,
            y           = 92,
            font        = _FONT_TITLE,
            size        = 21,
            color       = ColorList.ccWhite,
            needOutLine = true,
        })
        lvItem:addChild(self.mLableExcellentFreeRecruitTime)

        -- 免费标识
        local freeTag = ui.newSprite("zhh_55.png")
        freeTag:setPosition(280, 295)
        lvItem:addChild(freeTag)
        freeTag:setVisible(false)

        self.mExcellentFreeTag = freeTag

        --if self.mExcellentFreeTime > 0 then
        --    if self.mHigAlreadyUseResource == false then
        --        self.mFirstZi = true
        --        --local recruitHintImg  = cc.Sprite:create("zhh_19.png")
        --        --recruitHintImg:setPosition(cc.p(155, 130))
        --        --lvItem:addChild(recruitHintImg)
        --    end
        --end
--
        --if self.mHigAlreadyUseResource == true then
            local outBest = tonumber(self.mOutBestCount) or 10
            if outBest == 0 then
                local recruitHintImg  = cc.Sprite:create("zhh_16.png")
                recruitHintImg:setPosition(cc.p(155, 130))
                lvItem:addChild(recruitHintImg)
            else
                local recruitHintImg  = cc.Sprite:create("zhh_14.png")
                recruitHintImg:setPosition(cc.p(155, 130))
                lvItem:addChild(recruitHintImg)

                local recruitCountLabel = ui.newLabel({
                    text        = tostring(outBest),
                    x           = 115,
                    y           = 128,
                    size        = 30,
                    font        = _FONT_PANGWA,
                    color       = cc.c3b(0xD4, 0x1E, 0x1E),
                    needOutLine = true,
                })
                lvItem:addChild(recruitCountLabel)
            end
        --end
    end

    local starLabel = ui.newLabel{
        text        = StudentData[i].star,
        font        = _FONT_PANGWA,
        x           = 150,
        y           = 340,
        needOutLine = true,
    }
    lvItem:addChild(starLabel)
end

-- 购买主将
function RecruitScene:newRecruitItem(index, callback)
    local nodeSize = cc.size(280, 400)
    local container = cc.Node:create()
    container:setContentSize(nodeSize)
    container:setAnchorPoint(cc.p(0.5, 0.5))
    container.nodeSize = nodeSize

    -- 购买类型
    local modellist = {
        {title= "zhh_20.png", panel = "zhh_21.png", body = "zhh_22.png"},
        {title= "zhh_23.png", panel = "zhh_24.png", body = "zhh_25.png"},
        {title= "zhh_26.png", panel = "zhh_27.png", body = "zhh_28.png"},
    }
    local model = modellist[index]

    -- 标题
    local titleSprite = ui.newSprite(model.title)
    titleSprite:setPosition(nodeSize.width/2, nodeSize.height-20)
    container:addChild(titleSprite)
    container.titleSprite = titleSprite

    local topSprite = ui.newSprite(model.panel)
    topSprite:setPosition(nodeSize.width/2, nodeSize.height-65)
    container:addChild(topSprite, 1)
    container.topSprite = topSprite

    local bottomSprite = ui.newSprite(model.panel)
    bottomSprite:setRotation(180)
    bottomSprite:setPosition(nodeSize.width/2, 295)
    container:addChild(bottomSprite, 1)
    container.bottomSprite = bottomSprite

    local bodyButton = ui.newButton({
        normalImage= model.body,
        clickAction= callback,
    })
    bodyButton:setAnchorPoint(cc.p(0.5,1))
    bodyButton:setPosition(cc.p(nodeSize.width / 2, nodeSize.height - 75))
    container:addChild(bodyButton)
 
    bodyButton:setVisible(false)
    local sprite = ui.newSprite(model.body)
    sprite:setAnchorPoint(cc.p(0.5,1))
    sprite:setPosition(cc.p(nodeSize.width / 2,nodeSize.height - 75))
    container:addChild(sprite)

    container.bodySprite = sprite
    container.bodySize = sprite:getContentSize()

    sprite:setTextureRect(cc.rect(0,0,0,0))

    -- 执行开场动画
    function container:runOpenAction(animate, nextcall, complete)
        if animate then
            local total, duration, delay = 0.0, 0.4, 0.3
            container:scheduleUpdateWithPriorityLua(function(delta)
                total = total + delta
                local time = total-delay
                if time < 0 then return end

                if time > duration then
                    self.bodySprite:setTextureRect(cc.rect(0, 0, self.bodySize.width, self.bodySize.height))
                    self.bottomSprite:setPosition(self.nodeSize.width/2, 22)
                    self:unscheduleUpdate()

                    bodyButton:setVisible(true)
                    self.bodySprite:removeFromParent()

                    return complete and complete()
                else
                    local y = self.bodySize.height * (1 - time / duration)
                    self.bodySprite:setTextureRect(cc.rect(0, 0, self.bodySize.width, self.bodySize.height - y))
                    self.bottomSprite:setPosition(self.nodeSize.width/2, y+22)
                    if nextcall and time > 0.18 then
                        nextcall()
                    end
                end
            end, 0)
        else
            self.bodySprite:setTextureRect(cc.rect(0, 0, self.bodySize.width, self.bodySize.height))
            self.bottomSprite:setPosition(self.nodeSize.width/2, 22)

            bodyButton:setVisible(true)
            self.bodySprite:removeFromParent()

            nextcall()
            return complete and complete()
        end
    end

    return container
end

function RecruitScene:refreshRedDot()
    print("refreshRedDot")
    for _, v in pairs(self.mPageButtonList) do
        local redDot = v:getChildByTag(v.tag)
        if redDot then
            local tempCount = NetworkResData:getRedDotInfoById(v.tag)
            local isDotVisible = (tempCount == -1 or tempCount > 0)
            if v.tag == ModuleSub.eHeroRecruit then
                redDot:setVisible(isDotVisible or NetworkResData:getGoodsCountByModelId(RECRUIT_HERO_TOKEN) > 0)
            else
                redDot:setVisible(isDotVisible)
            end
        end
    end
end

----请求各类型的购买信息
function RecruitScene:requestRecruitInfo()
    LoadingWait:begin(self)

    HttpRequest("HeroRecruit","RecruitInfo",{},handler(self, self.responseRecruitInfo))
end

function RecruitScene:addMaoPaoEffect(parent)
    local posList = {
        cc.p(590, 400),cc.p(590, 385),cc.p(590, 400),
        --cc.p(600, 370),cc.p(600, 385),cc.p(600, 415),
        cc.p(640, 355),cc.p(640, 360),cc.p(660, 350),
        cc.p(760, 385),cc.p(760, 370),cc.p(760, 355),
        cc.p(760, 340),cc.p(760, 400),cc.p(760, 415),
        cc.p(760, 430),cc.p(780, 400),cc.p(780, 375),
        --cc.p(780, 415),cc.p(780, 400),cc.p(800, 375),
        cc.p(800, 415),cc.p(800, 430),cc.p(790, 445),
    }
    self.bubbling = function()
        ui.newEffect({
            parent = parent,
            effectName = "effect_ui_zhuzao",
            animation = "maopao",
            position = posList[math.random(1, table.maxn(posList))],
            loop = false,
            endRelease = true,
            speed = math.random(1.0, 1.8),
            endListener = function()
                self.bubbling()
            end
        })
    end
    self.bubbling()
    self.bubbling()
    self.bubbling()
end

function RecruitScene:onPreciousBoxLayerClose()
    self.mShowRecruitEquip = false
    self.mBtnEquipRecruitTen:setVisible(true)
    self.mBtnEquipRecruitOne:setVisible(true)
    self.mEquipRecruitTenDiamond:setVisible(true)
    self.mLabelStoneCoolTime:setVisible(true)
    self.mLblEquipOnceDiamond:setVisible(true)

    if self.mLblEquipOnceDiamond.priceLabel then
        self.mLblEquipOnceDiamond.priceLabel:setVisible(true)
        self.mLblEquipOnceDiamond.cutLine:setVisible(true)
    end
end

function RecruitScene:responseRecruitInfo(response)
    LoadingWait:ends()
    if response and response.Status == 0 and type(response.Value) == "table" then
        self.mOutBestCount = tonumber(response.Value.OutZiCount) or self.mOutBestCount or 10
        self.mRecruitCooled = clone(response.Value.CooledInfo or {})
        self.mMidAlreadyUseResource = response.Value.MidAlreadyUseResource
        self.mHigAlreadyUseResource = response.Value.HigAlreadyUseResource
        for _, v in pairs(self.mRecruitCooled) do
            if v.Type  == RecruitEnum.good then
                self.mGoodFreeTime = v.CooledTime - response.TimeTick

                -- 缓存
                TimeTick:setTick("RecruitScene.mGoodFreeTime", self.mGoodFreeTime)
            elseif v.Type == RecruitEnum.excellent then
                self.mExcellentFreeTime = v.CooledTime - response.TimeTick

                -- 缓存
                TimeTick:setTick("RecruitScene.mExcellentFreeTime", self.mExcellentFreeTime)
            end
        end
        -- 人物购买定时器启动
        self.mTimerStart = true
        self:updateLayer()
    end
end

function RecruitScene:requestRecruit(type)
    local isFree = 0
    self.mCurrentRecruit = type
    if type == RecruitEnum.normal then
        if self.mRecruitTokenCount <= 0 then
            ui.showFlashView({parent = self, image = nil, text = TR("没有购买符，无法购买!")})
            return
        end
    end
    if (type == RecruitEnum.good and self.mGoodFreeTime <= 0) or (type == RecruitEnum.excellent and (self.mExcellentFreeTime <= 0)) then
        isFree = 1
    end
    
    self.mRecruitType = type
    if isFree == 0 and type ~= RecruitEnum.normal and type ~= RecruitEnum.normalTen then
        local player = NetworkResData:getPlayerInfo()
        local playerDiamond = NetworkResData:getPlayerInfo()
        local needDiamond = self:getHeroRecruitConsumeByType(type).count

        -- 是否打折
        local welfare = require("TimedActivity.WelfareData")
        local priceSave = welfare:getRecruitHero()
        if priceSave then
            needDiamond = math.ceil(needDiamond * priceSave / 100)
        end

        if needDiamond > player.Diamond then
            self:addChild(require("Store.RechargeHintLayer").new(player.Vip + 1))
            return
        end
    end
    --]]
    --[[@参数顺序说明
      Byte:购买类型(1:劣等生,2:优等生,3:尖子生,30:尖子生x10次)
      Byte:是否免费购买(0:不使用免费方式 1:使用免费购买方式)
    ]]
    LoadingWait:begin()
    HttpRequest("HeroRecruit", "Recruit", {type, isFree},handler(self, self.responseRecruit))
end

function RecruitScene:responseRecruit(response)
    LoadingWait:ends()
    if response and response.Status == 0 then
        --- 刷新购买冷却时间
        if self.mCurrentRecruit == RecruitEnum.good then
            self.mGoodFreeTime = response.Value.CooledTick - response.TimeTick

            -- 缓存
            TimeTick:setTick("RecruitScene.mGoodFreeTime", self.mGoodFreeTime)

            self.mMidAlreadyUseResource = response.Value.MidAlreadyUseResource
        elseif self.mCurrentRecruit == RecruitEnum.excellent then
            self.mExcellentFreeTime = response.Value.CooledTick - response.TimeTick

            -- 缓存
            TimeTick:setTick("RecruitScene.mExcellentFreeTime", self.mExcellentFreeTime)

            self.mOutBestCount = tonumber(response.Value.OutZiCount) or self.mOutBestCount or 10
            if self.mHigAlreadyUseResource == false and self.mFirstZi == true then
                self.mFirstZi = false
            end
            self.mHigAlreadyUseResource = response.Value.HigAlreadyUseResource
        end
        self:updateLayer()

        local heroList = response.Value.BaseGetGameResourceList
        local resultLayer = require("Store.RecruitResultLayer").new(
            heroList,
            self.mRecruitType,
            handler(self, self.requestRecruit),
            function()
                self:executeGuide()
            end,
            "store")
        self:addChild(resultLayer)
    end
end

-- 请求装备购买相关信息
function RecruitScene:requestEquipInfo()
    LoadingWait:begin(self)

    HttpRequest("Callequip","GetCallEquipData",{},handler(self, self.responseEquipInfo))
end

function RecruitScene:responseEquipInfo(response)
    LoadingWait:ends()
    if response and response.Status == 0 then
        self.mEnterEquipLayer = true
        self.mGetStoneCoolTime = response.Value.LastFreeCallTime - response.TimeTick

        -- 缓存时间
        TimeTick:setTick("RecruitScene.mGetStoneCoolTime", self.mGetStoneCoolTime)

        self.mCallEquipInfo = response.Value

        self:updateLayer()
        self.mIsGetEquipInfo = true
        self.mEquitTimeStart = true
    end
end

-- 购买装备
-- 参数: @type = 1 or 10
function RecruitScene:requestRecruitEquip(types)
    local consume = 3 --钻石
    local price = CallequipConfig.items[1].tenTimesPrice
    if types ~= 10 then
        price = CallequipConfig.items[1].perPrice
        if self.mGetStoneCoolTime < 0 then
            consume = 1
        end
    end

    if consume == 3 then
        -- 是否打折
        local welfare = require("TimedActivity.WelfareData")
        local priceSave = welfare:getRecruitEquip()
        if priceSave then
            price = math.ceil(price * priceSave / 100)
        end

        local diamonds = NetworkResData:getPlayerInfo().Diamond
        if diamonds < price then
            self:addChild(require("Store.RechargeHintLayer").new())
            return
        end
    end
    self.mShowRecruitEquip = false
    self.mSelectEquipType = types
    self.mBtnEquipRecruitTen:setVisible(true)
    self.mBtnEquipRecruitOne:setVisible(true)
    self.mEquipRecruitTenDiamond:setVisible(true)
    self.mLabelStoneCoolTime:setVisible(true)
    self.mLblEquipOnceDiamond:setVisible(true)
    if self.mLblEquipOnceDiamond.priceLabel then
        self.mLblEquipOnceDiamond.priceLabel:setVisible(true)
        self.mLblEquipOnceDiamond.cutLine:setVisible(true)
    end
    LoadingWait:begin(self)
    HttpRequest("Callequip","CallEquip",{types, consume},handler(self, self.responseRecruitEquip))
end

function RecruitScene:responseRecruitEquip(response)
    LoadingWait:ends()
    if response and response.Status == 0 then
        self.mShowRecruitEquip = true
        self.mBtnEquipRecruitTen:setVisible(false)
        self.mBtnEquipRecruitOne:setVisible(false)
        self.mEquipRecruitTenDiamond:setVisible(false)
        self.mLabelStoneCoolTime:setVisible(false)
        self.mLblEquipOnceDiamond:setVisible(false)
        if self.mLblEquipOnceDiamond.priceLabel then
            self.mLblEquipOnceDiamond.priceLabel:setVisible(false)
            self.mLblEquipOnceDiamond.cutLine:setVisible(false)
        end
        self.mGetStoneCoolTime = response.Value.CallEquipInfo.LastFreeCallTime - response.TimeTick

        -- 缓存
        TimeTick:setTick("RecruitScene.mGetStoneCoolTime", self.mGetStoneCoolTime)

        self.mCallEquipInfo = response.Value.CallEquipInfo
        self:updateLayer()

        local maopao1 = ui.newEffect({
            parent = self.mEquipRecruitLayer,
            effectName = "effect_ui_zhuzao",
            animation = "xishou",
            position = cc.p(730, 425),
            loop = false,
            endRelease = true,
            startListener = function()
                self.mLockLayer = require("Common.ModalColorLayer").new({
                    bgImage = "",
                    color4B = cc.c4b(0, 0, 0, 0),
                    closeBtnImage = ""
                })
                self.mEquipRecruitLayer:addChild(self.mLockLayer)
                playEffect("sound_zb_zhaohuan.mp3")
            end,
            completeListener = function()
                if self.mLockLayer then
                    self.mLockLayer:removeFromParent()
                    self.mLockLayer = nil
                end
                self.mShowRecruitEquip = false
                self.mBtnEquipRecruitTen:setVisible(true)
                self.mBtnEquipRecruitOne:setVisible(true)
                self.mEquipRecruitTenDiamond:setVisible(true)
                self.mLabelStoneCoolTime:setVisible(true)
                self.mLblEquipOnceDiamond:setVisible(true)
                if self.mLblEquipOnceDiamond.priceLabel then
                    self.mLblEquipOnceDiamond.priceLabel:setVisible(true)
                    self.mLblEquipOnceDiamond.cutLine:setVisible(true)
                end
                self:addChild(require("Store.PreciousBoxLayer").new(
                    response.Value.BaseGetGameResourceList, self.mSelectEquipType, self.mGetStoneCoolTime,
                    handler(self, self.requestRecruitEquip), handler(self, self.onPreciousBoxLayerClose)))
            end
        })
    end
end

-- =============================== 新手引导相关逻辑 ============================
--- 纠正该页相关的引导步骤
function RecruitScene:correctGuideEventId()
    local heroCount = #NetworkResData:getHeroList()
    local eventId = GuideMng:getGuideEventID(GuideMng.mainGuideId)
    local newEventId = eventId
    if (eventId == 105 -- 箭头指向购买结算界面的关闭按钮
            or eventId == 1051  -- 精灵引导指向宿命购买模块（130）
            or eventId == 1052  -- 精灵引导指向购买结算界面的关闭按钮（131）
            or eventId == 106) -- 箭头指向购买界面的关闭按钮
            and heroCount < 2 then
        newEventId = 104
    elseif (eventId == 1052  -- 精灵引导指向购买结算界面的关闭按钮（131）
            or eventId == 106) -- 箭头指向购买界面的关闭按钮
            and heroCount < 3 then
        newEventId = 1051
    end

    if newEventId ~= eventId then
        GuideMng:setGuideOrdinalByEventId(GuideMng.mainGuideId, newEventId)
    end
end

--- 执行该页面当前的引导步骤
function RecruitScene:executeGuide()
    -- 创建引导页面
    local function createGuideLayer(eventId)
        if self.mGuideLayer then
            self.mGuideLayer:setGuideInfo({
                eventID = eventId,
                getCrystalRectCb = handler(self, self.getGuideCrystalRect),
                getClickRectCb = handler(self, self.getClickRect),
                nextStepCb = handler(self, self.nextStep),
            })
        else
            self.mGuideLayer = require("Guide.GuideLayer").new({
                eventID = eventId,
                getCrystalRectCb = handler(self, self.getGuideCrystalRect),
                getClickRectCb = handler(self, self.getClickRect),
                nextStepCb = handler(self, self.nextStep),
            })
            self.mGuideLayer:setPosition(cc.p(0, 0))
            self:addChild(self.mGuideLayer)
        end
    end
    -- 获取强制引导的当前步骤的eventId
    local eventId = GuideMng:getGuideEventID(GuideMng.mainGuideId)
    print("eventId:", eventId)
    if eventId == 104  -- 箭头指向宿命购买
        or eventId == 1051 -- 精灵引导指向宿命购买模块（130）
        or eventId == 106 then -- 箭头指向购买界面的关闭按钮
        createGuideLayer(eventId)
        return
    else
        local otherGuideId = GuideMng:getOtherGuideId()  -- 需要进行的非主引导
        eventId = otherGuideId and GuideMng:getGuideEventID(otherGuideId)
        if eventId == 7502 -- 箭头指向“装备”页签
                or eventId == 7503 then  -- 箭头指向“抽一次”按钮
            if eventId == 7503 then
                self:setCurrentPage(PageType.EQUIP)
            end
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
function RecruitScene:getGuideCrystalRect(eventId)
    if eventId == 104 then -- 箭头指向宿命购买
        return getControlWorldSpaceRect(StudentData[1].button)
    elseif eventId == 1051 then -- 精灵引导指向宿命购买模块（130）
        return getControlWorldSpaceRect(StudentData[2].button)
    elseif eventId == 106 then -- 箭头指向购买界面的关闭按钮
        return getControlWorldSpaceRect(self.mLayer.mCloseButton)
    elseif eventId == 7502 then -- 箭头指向“装备”页签
        return getControlWorldSpaceRect(self.mPageButtonList[ModuleSub.eEquipRecruit])
    elseif eventId == 7503 then  -- 箭头指向“抽一次”按钮
        return getControlWorldSpaceRect(self.mBtnEquipRecruitOne)
    end

    return cc.rect(0, 0, 0, 0)
end

--- 获取引导的点击区域
--[[
-- 参数：
    eventId：事件ID
 ]]
function RecruitScene:getClickRect(eventId)
    if eventId == 104 then -- 箭头指向宿命购买
        return getControlWorldSpaceRect(StudentData[1].button)
    elseif eventId == 1051 then -- 精灵引导指向宿命购买模块（130）
        return getControlWorldSpaceRect(StudentData[2].button)
    elseif eventId == 106 then -- 箭头指向购买界面的关闭按钮
        return getControlWorldSpaceRect(self.mLayer.mCloseButton)
    elseif eventId == 7502 then -- 箭头指向“装备”页签
        return getControlWorldSpaceRect(self.mPageButtonList[ModuleSub.eEquipRecruit])
    elseif eventId == 7503 then  -- 箭头指向“抽一次”按钮
        return getControlWorldSpaceRect(self.mBtnEquipRecruitOne)
    end

    return cc.rect(0, 0, 0, 0)
end

--- 执行下一步引导
--[[
-- 参数：
    eventId：事件ID
 ]]
function RecruitScene:nextStep(eventId, guideId)
    if eventId == 7502  -- 箭头指向“装备”页签
            or eventId == 7503 then  -- 箭头指向“抽一次”按钮
        local otherGuideId = guideId or GuideMng:getOtherGuideId()  -- 需要进行的非主引导
        GuideMng:addGuideOrdinal(otherGuideId)
    else
        GuideMng:addGuideOrdinal(GuideMng.mainGuideId)
    end

    self:executeGuide()
end

return RecruitScene
