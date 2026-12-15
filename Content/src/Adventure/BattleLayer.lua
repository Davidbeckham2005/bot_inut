--[[
    文件名：BattleLayer.lua
	描述：普通战役Layer，从原来的BattleMainScene中分离出来
	创建人：shuaixitao
	创建时间：2014.05.20
-- ]]
require("Config.BattleChapterModel")
require("Config.BattleNodeModel")
require("Config.VitConfig")

-- 按章节ID 为索引的战斗节点信息
local BattleNodeModelInOrder
local NightmareNodeModelInOrder

local BattleDataCache
local scheduler = cc.Director:getInstance():getScheduler()
local SLEECT_CHAPTER_FRAME = 0x100

local NODE_LOCKED = 0
local NODE_UNLOCK = 1
local NODE_PASSED = 2

-- Weak-key metadata tables avoid raw field writes on Axmol C++ ccui.Layout userdata
local s_sliderNodeFlags = setmetatable({}, { __mode = "k" })
local s_chapterItemBoxes = setmetatable({}, { __mode = "k" })

local RoadBtnStatus = {
    eCannotRead  = 1,   -- 不可领取
    eCanRead     = 2,   -- 可领取
    eAllreadRead = 3,   -- 已领取
}

local PopLayer = {
    eStarBox    = 1,
    eBossHint   = 2,
    eLimitStore = 3,
    eLimitTask  = 4
}

-- 弹窗队列，先加入的弹窗优先弹出
local PopLayerList = class("PopLayerList")

function PopLayerList:ctor()
    self.mList = {}
end

function PopLayerList:push(keys, item)
    table.insert(self.mList, {key = keys, info = clone(item)})
end

function PopLayerList:pop(key)
    local listCount = table.maxn(self.mList)
    for i = 1, listCount do
        if self.mList[i].key == key then
            table.remove(self.mList, i)
            break
        end
    end
end

function PopLayerList:get()
    for i = 1, table.maxn(self.mList) do
        local item  = self.mList[i]
        self:pop(item.key)
        return item
    end

    return nil
end

function PopLayerList:clear()
    self.mList = {}
end

local BattleLayer = class("BattleLayer", function()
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

function BattleLayer:ctor(titleBkg, parentLayer, battleInfo, chapter, nodeModelId,isNightmare)
    --如果有章节信息，需要显示正确的图片信息
    if isNightmare then
        BattleDataCache = require("Adventure.NightmareDataCache")
    else
        BattleDataCache = require("Adventure.BattleDataCache")
    end
    self.mBattleDataCache = BattleDataCache
    local mapImage = "map01.jpg"
    if self.mBattleDataCache.mBattleChapter then
        local chModels = isNightmare and NightmareChapterModel.items or BattleChapterModel.items
        local chCfg = chModels and chModels[self.mBattleDataCache.mBattleChapter.ChapterModelId]
        if chCfg and chCfg.bgPic then
            mapImage = chCfg.bgPic..".jpg"
        end
    end

    self.mPopLayerList = PopLayerList.new()

    self.mJumpToChapter = chapter
    self.mNightmare = isNightmare
    self.mPopFightNodeId = nodeModelId
    self.mBackground = cc.Sprite:create(mapImage)
    self.mBackground:setPosition(cc.p(display.cx, display.cy))
    self.mBackground:setScaleX(Adapter.FullScaleX or Adapter.AutoScaleX)
    self.mBackground:setScaleY(Adapter.FullScaleY or Adapter.AutoScaleY)
    self:addChild(self.mBackground)

    self.mCurrentIndex = -1
    self.mSelectIndex = -1
    self.mTitleBkg = titleBkg
    self.mParentLayer = parentLayer
    self.mOnFirstEnter = true
    self.mLvClicked = false

    -- 当前战役场景名称
    self.mLabelName = ui.newLabel({
        text = "",
        x = 555,
        y = 31,
        font = _FONT_TITLE,
        size = 33,
        align = ui.TEXT_ALIGN_LEFT,
        valign = ui.TEXT_ALIGN_CENTER,
        color = ColorList.ccWhite,
        outlineColor = ColorList.ccOutline,
        needOutLine  = true,
    })
    self.mTitleBkg:addChild(self.mLabelName)

    if self.mNightmare then
        self.mRankButton = ui.newButton{
            normalImage = "zdjd_43.png",
            position    = Adapter.AutoPos(700,588),
            clickAction = function()
                self.mParentLayer:addChild(require("Adventure/NightmareRankLayer").new())
            end
        }
        self.mParentLayer:addChild(self.mRankButton)
        self.mRankButton:setScale(Adapter.MinScale)
    end


    -- 创建功能性按钮事件
    --self:createEventButton()
    -- 新手引导遮罩对象(防止在新手引导过程中玩家操作过快中断引导)
    if not (GuideMng and GuideMng.isAllSkipped and GuideMng:isAllSkipped()) then
        self.mGuideLayer = require("Guide.GuideLayer").new()
        self.mGuideLayer:setPosition(cc.p(0, 0))
        self.mParentLayer:addChild(self.mGuideLayer, 20)
    end
end

function BattleLayer:onEnterTransitionFinish()
    if not self.mOnEnterTransitionFinished then
        self.mOnEnterTransitionFinished = true
        -- 创建功能性按钮事件
        self:createEventButton()
        -- 请求战役基本信息
        self:requestGetBattleInfo()
    else
         self:updateRedDot()
        -- 执行新手引导
        self:executeGuide()
        if self.showEvetnButton then
            self.showEvetnButton(true)
        end
    end
end

function BattleLayer:onExit()
    if self.mBattleDataCache then
        self.mBattleDataCache:saveBattleStatus(self.mChapter)
    end

    --add
    if self.mCreateConnectPoint then
        scheduler:unscheduleScriptEntry(self.mCreateConnectPoint)
        self.mCreateConnectPoint = nil
    end
    if self.showEvetnButton then
        self.showEvetnButton(false)
    end
    if self.mRankButton then
        self.mRankButton:removeFromParent()
        self.mRankButton = nil
    end
end

function BattleLayer:showPopWindow()
    -- 检查新章节开启
    local function tryJumpToNewChapter()
        local newChapter = BattleDataCache:getNextChapter()
        if newChapter then
            self.mChapter = self:getNewChapterById(newChapter.ChapterModelId)
            BattleDataCache:clearNewChapter()
            self.mBattleSceneView:setSelectItemIndex(self.mChapter.index - 1, true)
            print("新章节开了")
            return true
        end
    end

    -- 检查新功能开启
    local function tryModuleJump()
        return GuideMng:checkModuleJump(self.mParentLayer, function()
            --执行该页面当前的新手引导
           self:executeGuide()
        end)
    end

    local function checkJump()
        -- 1.检查章节开启
        -- 2.检查模块开启
        return tryJumpToNewChapter() or tryModuleJump()
    end

    local item = self.mPopLayerList:get()
    if not item then
        if checkJump() then
            return
        end

        --检测挂机战斗的妖王和限时商店事件
        if self:eventCheck() then
            self.mPopLayerList:clear()
            return
        end
    else
        while true do
            if item.key == PopLayer.eStarBox then
                self:drawStarBox(item.info)
                break
            end

            -- 跳转优先级低于星数宝箱
            if checkJump() then
                self.mPopLayerList:push(item.key, item.info)
                return
            end

            --检测挂机战斗的妖王和限时商店事件
            if self:eventCheck() then
                self.mPopLayerList:clear()
                return
            end

            if item.key == PopLayer.eBossHint then
                self:showBossComeEffect(item.info)
                break
            end
            if item.key == PopLayer.eLimitStore then
                self.mParentLayer:addChild(require("Store.LimitStoreHintLayer").new(handler(self, self.onPopWindowClose)))
                break
            end
            if item.key == PopLayer.eLimitTask then
                self.mParentLayer:addChild(require("Task.TimedTaskListLayer").new({
                    isNotice = true,
                    onCloseCallback = handler(self, self.onPopWindowClose)
                }))
                break
            end
            break
        end
    end
end

function BattleLayer:onPopWindowClose(layer)
    if layer then
        layer:removeFromParent()
    end
    self:showPopWindow()
end

function BattleLayer:createEventButton()

    --设置按钮状态
    local btVec = {}
    local function setBt( able )
        -- body
        for k,v in pairs(btVec) do
            v:setEnabled(able)
        end
    end

    --背景图
    local bgSprite = cc.Sprite:create("nm_1.png")
    local bgSize = bgSprite:getContentSize()
    bgSize.width = bgSize.width * 1.3
    bgSprite:setPosition(bgSize.width * 0.5,bgSize.height * 0.5)
    local layout = ccui.Layout:create()
    layout:setContentSize(bgSize)
    layout:addChild(bgSprite)
    self.mParentLayer:addChild(layout)
    local uiScale = (LocalData and type(LocalData.getUiIconScale) == "function") and (tonumber(LocalData:getUiIconScale()) or 1.0) or 1.0
    local layoutBase = Adapter.AutoPos(1060 - bgSize.width * 0.5, 60)
    layout:setPosition(display.width + (layoutBase.x - display.width) * uiScale, layoutBase.y * uiScale)
    layout:setScale(Adapter.MinScale * uiScale)
    layout:setClippingEnabled(true)
    --初始为收起状态
    bgSprite:setPositionY(-bgSize.height * 0.5)
     --创建新缩放的按钮
    local state = 0 -- 0 收起状态  1 展开状态
    local eventControlButton
    local ctrlBase = Adapter.AutoPos(1060, 60)
    eventControlButton = ui.newButton({
        normalImage = "nm_3.png",
        position    = cc.p(display.width + (ctrlBase.x - display.width) * uiScale, ctrlBase.y * uiScale),
        clickAction = function( ... )
            -- body
            bgSprite:stopAllActions()
            eventControlButton:stopAllActions()
            if state == 0 then
                state = 1
                bgSprite:runAction(cc.MoveTo:create(0.2,cc.p(bgSize.width * 0.5,bgSize.height * 0.5)))
                bgSprite:runAction(cc.CallFunc:create(function( ... )
                    -- body
                    setBt(true)
                end))
                eventControlButton:runAction(cc.RotateTo:create(0.2,180))
            elseif state == 1 then
                state = 0
                setBt(false)
                bgSprite:runAction(cc.MoveTo:create(0.2,cc.p(bgSize.width * 0.5,-bgSize.height * 0.5)))
                eventControlButton:runAction(cc.RotateTo:create(0.2,0))
            end
        end
    })
    self.mParentLayer:addChild(eventControlButton)
    eventControlButton:setScale(Adapter.MinScale * uiScale)

    self.showEvetnButton = function(bShow)
        -- body
        eventControlButton:setVisible(bShow)
        layout:setVisible(bShow)
        if self.mPanelRedDot:isVisible() and bShow then
            self.mPanelRedDot:setVisible(bShow)
        elseif not bShow then
            self.mPanelRedDot:setVisible(bShow)
        end
        if not tolua.isnull(self.mAutoFightButton) then
            self.mAutoFightButton:setVisible(bShow)
        end
        if not tolua.isnull(self.mSeniorSweepButton) then
            self.mSeniorSweepButton:setVisible(bShow)
        end
        if not tolua.isnull(self.mLimitthebountyBtn) then
            self.mLimitthebountyBtn:setVisible(bShow)
        end
    end

    -- 设置是否展开
    self.setEventControlExpand = function(self, isExpand)
        if isExpand then
            state = 1
            bgSprite:setPosition(bgSize.width * 0.5, bgSize.height * 0.5)
            eventControlButton:setRotation(180)
        else
            state = 0
            bgSprite:setPosition(bgSize.width * 0.5,-bgSize.height * 0.5)
            eventControlButton:setRotation(0)
        end
        setBt(isExpand == true)
    end

    --默认面板为打开
    self:setEventControlExpand(true)
    --展开按钮需要小红点
    self.mPanelRedDot = ui.createBubble({
        hintStr = "",
        needFlash = true,
    })
    local redBase = Adapter.AutoPos(1080, 80)
    self.mPanelRedDot:setPosition(display.width + (redBase.x - display.width) * uiScale, redBase.y * uiScale)
    self.mParentLayer:addChild(self.mPanelRedDot)
    self.mPanelRedDot:setVisible(false)
    self.mPanelRedDot:setScale(Adapter.MinScale * uiScale)


     -- 寻玉 -- 修改为挂机
    if not self.mNightmare then
        local autoBase = Adapter.AutoPos(750, 588)
        self.mAutoFightButton = ui.newButton{
            normalImage = "zdjd_41.png",
            position    = cc.p(display.width + (autoBase.x - display.width) * uiScale, display.height + (autoBase.y - display.height) * uiScale),
            clickAction = function()
                --模块是否开放
                local isOpen, retInfo = NetworkResData:modulePlayerIsOpen(ModuleSub.eBattleAutomatic)
                if not isOpen then
                    ui.showFlashView({parent = nil, text = retInfo.openMessage,})
                    return
                end

                local function callAutoAdventure()
                    require("Adventure.AutoAdventure"):setNightmare(self.mNightmare)
                    local layer = require("Adventure.AutoAdventure")

                    layer:popupPanel(self.mParentLayer,function( ... )
                    -- body
                    --self.mLabelSpendHp:setString(NetworkResData:getPlayerInfo().VIT)
                    end,
                        self.mChapter.ModelData.chapterModelID, self.mNightmare)
                end

                --------------- 挂机引导 ---------------
                local otherGuideId = GuideMng:getOtherGuideId()  -- 需要进行的非主引导
                if otherGuideId then
                    local eventId = GuideMng:getGuideEventID(otherGuideId)
                    if eventId == 1642 then  -- 挂机->指向挂机按钮
                        self:nextStep(eventId)
                    elseif eventId == 274 then
                        requestGetStepCountReward(otherGuideId, 274, callAutoAdventure)
                        return
                    end
                end
                ---------------------------------------------

                callAutoAdventure()
            end,
        }
        self.mParentLayer:addChild(self.mAutoFightButton)
        self.mAutoFightButton:setScale(Adapter.MinScale * uiScale)
    end
    --bgSprite:addChild(self.mAutoFaightButton)

    --使用挂机按钮 不需要章节名字
    self.mLabelName:setVisible(false)

    if not self.mNightmare then
        --添加高级扫荡按钮
        local sweepBase = Adapter.AutoPos(850, 588)
        self.mSeniorSweepButton = ui.newButton{
            normalImage = "zdjd_42.png",
            position    = cc.p(display.width + (sweepBase.x - display.width) * uiScale, display.height + (sweepBase.y - display.height) * uiScale),
            clickAction = function()

                local isOpen, retInfo = NetworkResData:modulePlayerIsOpen(ModuleSub.eBattleForTen)
                if not isOpen then
                    ui.showFlashView({parent = self, text = retInfo.openMessage})
                    return
                end
                cc.Director:getInstance():getRunningScene():addChild(require("Adventure.SeniorSweepLayer").new(
                    handler(self, self.requestConFight),self, self.mNightmare),10)
            end
        }
        --self.mSeniorSweepButton:setVisible(false)
        self.mParentLayer:addChild(self.mSeniorSweepButton)
        self.mSeniorSweepButton:setScale(Adapter.MinScale * uiScale)
    end

    if NetworkResData:moduleIsOpenInServer(ModuleSub.eTimeLimitTheBounty) then
        local tempCount = NetworkResData:getRedDotInfoById(ModuleSub.eTimeLimitTheBounty)
        if tempCount == -1 or tempCount > 0 then
            -- 限时赏金
            self.mLimitthebountyBtn = ui.newButton({
                normalImage = "null.png",
                size        = cc.size(127,104),
                clickAction = function ( ... )
                    local otherGuideId = GuideMng:getOtherGuideId()  -- 需要进行的非主引导
                    if otherGuideId then
                        local eventId = GuideMng:getGuideEventID(otherGuideId)
                        if eventId == 272 then
                            self:nextStep(eventId)
                        elseif eventId == 1642 then
                            return
                        end
                    end

                    local layer = require("TimedActivity.LimitthebountyLayer").new({
                        returnCallback = function(layer)
                            layer:removeFromParent()
                        end,
                    })
                    self.mParentLayer:addChild(layer,10)
                end,
            })
            local bountyBase = Adapter.AutoPos(950, 588)
            self.mLimitthebountyBtn:setScale(Adapter.MinScale * uiScale)
            self.mLimitthebountyBtn:setPosition(cc.p(display.width + (bountyBase.x - display.width) * uiScale, display.height + (bountyBase.y - display.height) * uiScale))
            self.mParentLayer:addChild(self.mLimitthebountyBtn)

            local btnSize = self.mLimitthebountyBtn:getContentSize()

            local effectNode = ui.newEffect({
                parent = self.mLimitthebountyBtn,
                effectName = "effect_qibaopaodong",
                loop = true,
                scale = 0.2,
            })
            effectNode:setPosition(cc.p(btnSize.width / 2,10))

            --local labelSprite = ui.newSprite("zdjd_45.png")
            --labelSprite:setPosition(cc.p(btnSize.width / 2,27))
            --labelSprite:setScale(1.05)
            --self.mLimitthebountyBtn:addChild(labelSprite)

            local effectLabel = ui.newEffect({
                parent = self.mLimitthebountyBtn,
                effectName = "effect_ui_shangjin",
                loop = true,
            })
            effectLabel:setPosition(cc.p(btnSize.width / 2,27))

            --self.mLimitthebountyBtn = ui.newButton({
            --    normalImage = "zdjd_44.png",
            --    position    = Adapter.AutoPos(900,588),
            --    clickAction = function ( ... )
            --
            --    end
            --})
            --self.mParentLayer:addChild(self.mLimitthebountyBtn)
            --self.mLimitthebountyBtn:setScale(Adapter.MinScale)

            local triggerLv = NetworkResData:getLimitedBountyTriggerLv()
            if triggerLv > 0 then
                for i,v in ipairs(LimitthebountyModel.items) do
                    if v.triggerLV == triggerLv then
                        if v.receiveLV <= NetworkResData:getPlayerInfo().Lv then
                            local redSprite = ui.createBubble()
                            redSprite:setPosition(cc.p(btnSize.width * 0.9,80))
                            self.mLimitthebountyBtn:addChild(redSprite)
                            break
                        end
                    end
                end
            end

            --local array = {
            --    cc.MoveBy:create(0.2, cc.p(0, 20)),
            --    cc.MoveBy:create(0.3, cc.p(0, -20)),
            --    cc.DelayTime:create(2),
            --}
            --self.mLimitthebountyBtn:runAction(cc.RepeatForever:create(cc.Sequence:create(array)))
        end
    end

    --寻玉按钮
     self.mXunYuButton = ui.newButton{
        normalImage = "c_182.png",
        position     = cc.p(30, bgSize.height * 0.85),
        clickAction = function()
            local isOpen, retInfo = NetworkResData:modulePlayerIsOpen(ModuleSub.ePracticeExplore)
            if not isOpen then
                ui.showFlashView({parent = self, text = retInfo.openMessage,})
                return
            end
            game.replaceScene(require("Practice.XunYuScene").new({
                onCloseCallback = function()
                    game.replaceScene(require("Adventure.AdventureScene").new(BattleType.eNormal))
                end,
            }), "CCtransitionCrossFade", 0.15)
        end,
    }
    self.mXunYuButton:setScale(0.7)
    bgSprite:addChild(self.mXunYuButton)
    table.insert(btVec,self.mXunYuButton)


    self.mXunYuRedDot, self.mXunYuNumLabel = ui.createBubble({
        imgName = "c_50046.png",
        needFlash = false,
    })
    self.mXunYuRedDot:setPosition(cc.p(self.mXunYuButton:getContentSize().width / 2, self.mXunYuButton:getContentSize().height + 30))
    self.mXunYuButton:addChild(self.mXunYuRedDot)
    self.mXunYuRedDot:setScale(1)
    self.mXunYuRedDot:setVisible(false)
    self.mXunYuRedDot:runAction(cc.RepeatForever:create(cc.Sequence:create(cc.ScaleTo:create(0.7,0.9),
            cc.ScaleTo:create(0.7,1))))

    local arrowSprite = ui.newSprite("c_50047.png")
    arrowSprite:setPosition(cc.p(self.mXunYuRedDot:getContentSize().width / 2,-8))
    self.mXunYuRedDot:addChild(arrowSprite)

    --- 百灵悟道 按钮
    self.mWudaoBtn = ui.newButton({
        normalImage = "zdjd_27.png",
        position    = cc.p(30, bgSize.height * 0.45),
        clickAction = function()
            --- 新手引导逻辑开始
            local otherGuideId = GuideMng:getOtherGuideId()  -- 需要进行的非主引导
            if otherGuideId then
                local eventId = GuideMng:getGuideEventID(otherGuideId)
                if eventId == 223 then -- 箭头指向战斗节点界面的“白灵悟道”
                    self:nextStep(eventId, otherGuideId)
                end
            end
            --- 新手引导逻辑结束

            local isOpen, retInfo = NetworkResData:modulePlayerIsOpen(ModuleSub.ePracticeLightenStar)
            if not isOpen then
                ui.showFlashView({text = retInfo.openMessage})
                return
            end
            cc.Director:getInstance():pushScene(require("Practice.LightenStarScene").new(true, self))
        end
    })
    self.mWudaoBtn:setScale(0.79)
    --self.mTitleBkg:addChild(self.mWudaoBtn)
    bgSprite:addChild(self.mWudaoBtn)
    table.insert(btVec,self.mWudaoBtn)

    self.mWudaoRedDot, self.mWudaoNumLabel = ui.createBubble({
        hintStr = "",
        needFlash = true,
    })
    self.mWudaoRedDot:setPosition(cc.p(80, 80))
    self.mWudaoBtn:addChild(self.mWudaoRedDot)
    self.mWudaoRedDot:setVisible(false)

    --- 锻造按钮
    self.mbtnDuanZao = ui.newButton({
        normalImage = "dz_33.png",
        position    = cc.p(30, bgSize.height * 0.65),
        clickAction = function()
            --新手引导逻辑开始
            local eventId = GuideMng:getGuideEventID(GuideMng.mainGuideId)
            if eventId == 7601 then -- 箭头指向“锻造”快捷按钮，进入“合成”页面。
                self:nextStep(eventId)
            end
            --- 新手引导逻辑结束
            local scene = display.wrapSceneWithTransition(require("Equipment.EquipmentScene").new({
                currLayerFlag = EquipPageFlag.eEquipmentEnhance,
                returnCallback = function()
                    cc.Director:getInstance():popScene()
                    -- 执行新手引导
                    self:executeGuide()
                end}), "CCTransitionShrinkGrow", 0.2)
            cc.Director:getInstance():pushScene(scene)
        end
    })
    self.mbtnDuanZao:setScale(0.8)
    --self.mTitleBkg:addChild(self.mbtnDuanZao)
    bgSprite:addChild(self.mbtnDuanZao)
    table.insert(btVec,self.mbtnDuanZao)

    self.mNewDuanZaoSprite = ui.createBubble({
        hintStr = "",
        needFlash = true,
    })
    self.mNewDuanZaoSprite:setVisible(false)
    self.mNewDuanZaoSprite:setPosition(cc.p(75, 80))
    self.mbtnDuanZao:addChild(self.mNewDuanZaoSprite)

    --- 队伍按钮
    self.mFormationBtn = ui.newButton({
        normalImage = "zdjd_10.png",
        position    = cc.p(30, bgSize.height * 0.25),
        clickAction = function()
            require("Formation.MyFormationLayer")
            local tempParams = {
                isMyself = true,
                onCloseCallback = function()
                    self:updateRedDot()
                    self.mFormationLayer:removeFromParent()
                    self.mFormationLayer = nil
                    self:executeGuide()
                end,
            }

            --- 新手引导逻辑开始
            local eventId = GuideMng:getGuideEventID(GuideMng.mainGuideId)
            if eventId == 1231  -- 箭头指向“队伍”快捷按钮，默认处于装备页面（主角）
                    or eventId == 1237 then -- 箭头指向“队伍”快捷按钮，默认锁定在主角页面
                self:nextStep(eventId)
                tempParams.initViewSlot = 1
                tempParams.initViewRightPage = FormationRightPageType.eEquipment
            else
                local preferEquip = NetworkResData:havePreferableEquip()
                if preferEquip then
                    tempParams.initViewSlot = preferEquip.slotId
                    tempParams.initViewRightPage = FormationRightPageType.eEquipment
                else

                end
                local otherGuideId = GuideMng:getOtherGuideId()  -- 需要进行的非主引导
                if otherGuideId then
                    local eventId = GuideMng:getGuideEventID(otherGuideId)
                    if eventId == 11861 then -- 箭头指向“队伍”快捷按钮，默认锁定在蓝将页面
                        self:nextStep(eventId, otherGuideId)
                        tempParams.initViewSlot = 2
                        tempParams.initViewRightPage = FormationRightPageType.eHero
                    elseif eventId == 1621 then -- 箭头指向“队伍”快捷按钮
                        self:nextStep(eventId, otherGuideId)
                        tempParams.initViewSlot = 1
                        tempParams.initViewRightPage = FormationRightPageType.eHero
                    end
                end
            end
            --- 新手引导逻辑结束

            if eventId and eventId ~= 0 then
                local block = require("Guide.GuideLayer").new({})
                self:addChild(block)
                performWithDelay(block, function()
                    block:removeFromParent()
                end, 0.7)
            end

            self.mFormationLayer = require("Formation.MyFormationLayer").new(tempParams)
            self.mFormationLayer:setPosition(cc.p(0, 0))
            self.mParentLayer:addChild(self.mFormationLayer)
        end
    })
    self.mFormationBtn:setScale(0.8)
    --self.mTitleBkg:addChild(self.mFormationBtn)
    bgSprite:addChild(self.mFormationBtn)
    table.insert(btVec,self.mFormationBtn)

    self.mFormationNewSprite = ui.createBubble({
        hintStr = "",
        needFlash = true,
    })
    self.mFormationNewSprite:setVisible(false)
    self.mFormationNewSprite:setPosition(cc.p(80, 80))
    self.mFormationBtn:addChild(self.mFormationNewSprite)


    --间隔时间刷新小红点
    local n = cc.Node:create()
    eventControlButton:addChild(n)
    n:runAction(cc.RepeatForever:create(
            cc.Sequence:create(
                cc.DelayTime:create(3),
                cc.CallFunc:create(function( ... )
                    if eventControlButton:isVisible() then
                        self:updateRedDot()
                    end
                end)
            )
        )
    )

end


function BattleLayer:isNodePassed(nodeId)
    for _, v in pairs(self.mBattleNodeList) do
        if v.NodeModelId == nodeId then
            if v.Flag == 2 then
                return true
            end
        end
    end
    return false
end

function BattleLayer:getRoadBoxList()
    local roadBoxList = {}

    local boxId
    if self.mNightmare then
        return roadBoxList
    end
    if self.mChapter.ModelData.roadBoxAID > 0 then
        local roadBox = {}
        roadBox.boxId = self.mChapter.ModelData.roadBoxAID
        roadBox.points = self.mChapter.ModelData.APoints
        roadBox.drawStatus = (self.mChapter.CanDrawRoadBoxA == 2)
        roadBox.data = BattleRoadBoxRelation.items[self.mChapter.ModelData.roadBoxAID]
        table.insert(roadBoxList, roadBox)
    end

    if self.mChapter.ModelData.roadBoxBID > 0 then
        local roadBox = {}
        roadBox.boxId = self.mChapter.ModelData.roadBoxBID
        roadBox.points = self.mChapter.ModelData.BPoints
        roadBox.drawStatus = (self.mChapter.CanDrawRoadBoxB == 2)
        roadBox.data = BattleRoadBoxRelation.items[self.mChapter.ModelData.roadBoxBID]
        table.insert(roadBoxList, roadBox)
    end

    if self.mChapter.ModelData.roadBoxCID > 0 then
        local roadBox = {}
        roadBox.boxId = self.mChapter.ModelData.roadBoxCID
        roadBox.drawStatus = (self.mChapter.CanDrawRoadBoxC == 2)
        roadBox.points = self.mChapter.ModelData.CPoints
        roadBox.data = BattleRoadBoxRelation.items[self.mChapter.ModelData.roadBoxCID]
        table.insert(roadBoxList, roadBox)
    end

    return roadBoxList
end


function BattleLayer:getRoadBoxPoint(param)

    local pointList = string.split(param, ",")
    local x = tonumber(pointList[1]) + 45
    local y = 880 - tonumber(pointList[2])
    return cc.p(x,y)
end

function BattleLayer:createRoadBox(parent)
    require("Config.BattleChapterModel")
    require("Config.BattleRoadBoxRelation")
    local firstRoadBoxID = BattleChapterModel.items[11].roadBoxAID
    local firstRoadBoxNodeID = BattleRoadBoxRelation.items[firstRoadBoxID].needNodeModelID
    local roadBoxList = self:getRoadBoxList()
    self.chapterRoadBoxList = {}
    for i = 1, table.maxn(roadBoxList) do
        local roadBox = roadBoxList[i]

        local boxPoint = self:getRoadBoxPoint(roadBox.points) --self:getRoadBoxPoint(roadBox.data.needNodeModelID)
        local isCanDraw = self:isNodePassed(roadBox.data.needNodeModelID) and (roadBox.drawStatus == false)
        local priority = 16

        local node = self:getNodeById(roadBox.data.needNodeModelID)
        if  node and node.Flag == 1 then
            priority = -1
        end

        if not roadBox.drawStatus then
            local roadBoxImage  = "bx1.png"
            local btnRoadBox
            btnRoadBox = ui.newButton({
                normalImage = roadBoxImage,
                position = boxPoint,
                clickAction = function()
                    if isCanDraw then
                        self:requestDrawRoadBox(roadBox.boxId)
                        self.curBtnRoadBox = btnRoadBox
                    else
                        if roadBox.drawStatus then
                            ui.showFlashView({self.mParentLayer, image = nil, text = TR("该宝箱已经领取了")})
                            return
                        end
                        local outputs = AnalysisStrResList(roadBox.data.outputResource)
                        self.mParentLayer:addChild(require("Adventure.BattleStarBoxLayer").new(nil,nil,true, outputs,self.mNightmare))
                    end
                end
            })
            parent:addChild(btnRoadBox, 16)

            local boxShadow = cc.Sprite:create("bx6.png")
            boxShadow:setPosition(cc.p(boxPoint.x, boxPoint.y))
            parent:addChild(boxShadow)
            btnRoadBox.boxShadow = boxShadow

            if isCanDraw then
                -- 添加可领取的特效
                local boxFlashLight = cc.Sprite:create("zy_30.png")
                local spawn1 = cc.Spawn:create(cc.RotateBy:create(3.0, 360), cc.ScaleTo:create(1, 0.5), cc.FadeTo:create(1, 255 * 0.6))
                local spawn2 = cc.Spawn:create(cc.RotateBy:create(3.0, 360),cc.ScaleTo:create(1, 0.7),cc.FadeTo:create(1, 255 * 0.85))
                local sequence = cc.Sequence:create(spawn1, spawn2)
                boxFlashLight:setPosition(34, 28)
                btnRoadBox:addChild(boxFlashLight, -1)
                btnRoadBox.flash = boxFlashLight
                boxFlashLight:runAction(cc.RepeatForever:create(sequence))

                local digress = 7.5
                local rotateLeft = cc.RotateTo:create(0.1, -digress)
                local rotateRight= cc.RotateTo:create(0.1, digress)
                local act = cc.Sequence:create(
                    rotateLeft,
                    rotateRight,
                    rotateLeft,
                    rotateRight,
                    rotateLeft,
                    cc.RotateTo:create(0.05, 0),
                    cc.DelayTime:create(1.2))
                btnRoadBox:runAction(cc.RepeatForever:create(act))

                --可以领取的标志
                btnRoadBox.canDraw = isCanDraw

            else
                --不能领取的地图宝箱设置为灰色
                local grayPic = cc.Sprite:create("bx1.png")
                btnRoadBox:getExtendNode2():addChild(grayPic)
                grayPic:setGray(true)
            end
            if firstRoadBoxNodeID == roadBox.data.needNodeModelID and isCanDraw then
                self.mBtnFirstRoadBox = btnRoadBox
            end
            table.insert(self.chapterRoadBoxList, btnRoadBox)
        end
    end
    if not self.mTotalRoadBoxList then
        self.mTotalRoadBoxList = {}
    end
    self.mTotalRoadBoxList[self.mChapter.index] = self.chapterRoadBoxList
end


function BattleLayer:getConnectPointsList(connectPoints)
    local list = {}
    if connectPoints == "0" then
        return list
    end
    local pointStrList = string.split(connectPoints, "|")
    for i = 1, table.maxn(pointStrList) do
        local itemStr = string.split(pointStrList[i], ",")
        if table.maxn(itemStr) == 2 then
            local x = tonumber(itemStr[1])
            local y = 880 - tonumber(itemStr[2])
            table.insert(list, cc.p(x, y))
        end
    end
    return list
end

-- 创建当前战役场景上的节点序列
function BattleLayer:createNodeSequence(parentNode)
    local function createStarNode(starCount, allStarCount, nodeType)
        local node = cc.Node:create()
        for i = 1, allStarCount  do
            local starImage = "star_sm2.png"
            if i <= starCount then
                starImage = "star_sm1.png"
            end
            local pos = cc.p((i-1) * 18 - ((allStarCount - 1) * 10), 0)
            if allStarCount == 3 then
                if nodeType == 0 and i ~= 2 then
                    pos.y = 5
                end
            end
            local star = cc.Sprite:create(starImage)
            star:setPosition(pos)
            node:addChild(star)
        end
        return node
    end

    --未通过的节点创建为灰色 grayFlag
    local function createButtonNode(self, nodeData, grayFlag)
        --print(nodeData.ModelData.name)
        -- 关卡节点图片
        local btnImage = "guanqia_10.png"
        local nodeType = nodeData.ModelData.rimType
        if nodeType == 1 then
            btnImage = "guanqia_20.png"
        elseif nodeType == 2 then
            btnImage = "guanqia_30.png"
        end
        --- 战斗按钮
        local nodePoint = self:convertStrToPoint(nodeData.ModelData.points)
        nodePoint.y = nodePoint.y
        local btnFight = ui.newButton({
            normalImage = btnImage,
            position = nodePoint,
            clickAction = function()
                self:popFightLayer(nodeData)
            end
        })
        btnFight:setAnchorPoint(cc.p(0.0, 1.0))
        parentNode:addChild(btnFight, 2)

        if grayFlag then
            local grayPic = cc.Sprite:create(btnImage)
            btnFight:getExtendNode2():addChild(grayPic)
            grayPic:setGray(true)
            btnFight:setEnabled(false)
        end

        local btnWidth = btnFight:getContentSize().width
        local btnHeight = btnFight:getContentSize().height
        local lblNodeName = ui.newLabel({
            text = nodeData.ModelData.name or "",
            size = 16,
            x = btnWidth * 0.5,
            y = 3,
            font = _FONT_DEFAULT,
            align = ui.TEXT_ALIGN_CENTER,
            color = cc.c3b(0xff, 0xff, 0x00),
            needShadow = true,
        })
        --btnFight:addChild(lblNodeName)

        local starNodePos = cc.p(37, 30)
        if nodeType > 0 then
            starNodePos = cc.p(40, 32)
        end
        local starNode = createStarNode(nodeData.StarCount, self.mNightmare and 6 or nodeData.ModelData.starCount , nodeType)
        starNode:setPosition(starNodePos)
        btnFight:addChild(starNode)

        local btnShadowPos = cc.p(nodePoint.x + 33.5, nodePoint.y - 30)
        if nodeType > 0 then
            btnShadowPos = cc.p(nodePoint.x + btnWidth * 0.5 - 1, nodePoint.y - btnHeight * 0.5 + 5)
        end
        local btnShadow = cc.Sprite:create("guanqia_00.png")
        btnShadow:setPosition(btnShadowPos)
        parentNode:addChild(btnShadow)

        local maskBkg = ""
        if nodeType == 1 then
            maskBkg = "guanqia_21.png"
        elseif nodeType == 2 then
            maskBkg = "guanqia_31.png"
        end
        if nodeData.ModelData.rimType > 0 then
            local headImage = createCardNode({resourceTypeSub = ResourcetypeSub.eHero,
                        modelId = tonumber(nodeData.ModelData.pic),
                        cardShowAttrs = {},
                        isTouch = false
            })
            headImage:setScale(0.8)
            headImage:setPosition(cc.p(40,72.5))
            btnFight:addChild(headImage)

            local mask = cc.Sprite:create(maskBkg)
            mask:setPosition(cc.p(0,0))
            mask:setAnchorPoint(cc.p(0,0))
            btnFight:addChild(mask)


            if grayFlag then
                headImage:setGray(true)
                mask:setGray(true)
            end

        end

        return btnFight
    end

    self.mNodeBtnList = {}
    local newBattleNode = BattleDataCache:getNewBattleNode()
    for i = 1, table.maxn(self.mBattleNodeList) do
        local nodeData = self.mBattleNodeList[i]
        if newBattleNode and newBattleNode.NodeModelId == nodeData.NodeModelId then
            local btnFight = createButtonNode(self, nodeData)
            self.mNodeBtnList[i] = btnFight
            btnFight:setScale(2)
            local nodeType = nodeData.ModelData.rimType
            local nodePoint = self:convertStrToPoint(nodeData.ModelData.points)
            btnFight:runAction(cc.Sequence:create({
                cc.DelayTime:create(0.1),
                cc.ScaleTo:create(0.1, 0.8),
                cc.ScaleTo:create(0.08, 1.1),
                cc.ScaleTo:create(0.05, 1),
                cc.CallFunc:create(function()
                    if nodeData.ModelData.rimType == 0 then
                        nodePoint.x = nodePoint.x + 33
                        nodePoint.y = nodePoint.y - 85
                    else
                        nodePoint.x = nodePoint.x + 37
                        nodePoint.y = nodePoint.y - 105
                    end
                    local effect = ui.newEffect({
                        parent = parentNode,
                        effectName = "effect_ui_zhanyijiedian",
                        position = nodePoint,
                        loop = true,
                        endRelease = false
                    })
                    effect:setAnchorPoint(cc.p(0.0, 1.0))

                    btnFight:runAction(cc.RepeatForever:create(cc.Sequence:create({
                        cc.MoveBy:create(0.3, cc.p(0, 10)),
                        cc.MoveBy:create(0.3, cc.p(0, -10)),
                        cc.DelayTime:create(0.2),
                    })))
                end),
            }))
        else
            local nodePoint = self:convertStrToPoint(nodeData.ModelData.points)
            local btnFight = createButtonNode(self, nodeData)
            if nodeData.Flag == 1 then
                if nodeData.ModelData.rimType == 0 then
                    nodePoint.x = nodePoint.x + 33
                    nodePoint.y = nodePoint.y - 85
                else
                    nodePoint.x = nodePoint.x + 37
                    nodePoint.y = nodePoint.y - 105
                end
                local effect = ui.newEffect({
                    parent = parentNode,
                    effectName = "effect_ui_zhanyijiedian",
                    position = nodePoint,
                    loop = true,
                    endRelease = false
                })
                effect:setAnchorPoint(cc.p(0.0, 1.0))
                local array = {
                cc.MoveBy:create(0.3, cc.p(0, 10)),
                    cc.MoveBy:create(0.3, cc.p(0, -10)),
                    cc.DelayTime:create(0.2),
                }
                btnFight:runAction(cc.RepeatForever:create(cc.Sequence:create(array)))
            end
            self.mNodeBtnList[i] = btnFight
        end
    end


    --初始化节点信息 索引为章节ID
    local orderedMap
    if self.mNightmare then
        if not NightmareNodeModelInOrder then
            NightmareNodeModelInOrder = {}
            for k,v in pairs(NightmareNodeModel.items) do
                if not NightmareNodeModelInOrder[v.chapterModelID] then
                    NightmareNodeModelInOrder[v.chapterModelID] = {}
                end
                table.insert(NightmareNodeModelInOrder[v.chapterModelID],v)
            end
        end
        orderedMap = NightmareNodeModelInOrder
    else
        if not BattleNodeModelInOrder then
            BattleNodeModelInOrder = {}
            for k,v in pairs(BattleNodeModel.items) do
                if not BattleNodeModelInOrder[v.chapterModelID] then
                    BattleNodeModelInOrder[v.chapterModelID] = {}
                end
                table.insert(BattleNodeModelInOrder[v.chapterModelID],v)
            end
        end
        orderedMap = BattleNodeModelInOrder
    end
    --创建所有的战斗节点
    local curNodeInfo = self.mBattleNodeList[#self.mBattleNodeList]
    local allNodeInfo = orderedMap[self.mChapter.ChapterModelId]
    if not allNodeInfo and not self.mNightmare and self.mChapter.ChapterModelId >= 91 then
        allNodeInfo = {}
        for ord = 11, 20 do
            local n = BattleNodeModel.items[self.mChapter.ChapterModelId * 100 + ord]
            if n then
                table.insert(allNodeInfo, n)
            end
        end
        orderedMap[self.mChapter.ChapterModelId] = allNodeInfo
    end
    for k,v in pairs(allNodeInfo or {}) do
        if curNodeInfo.NodeModelId < v.ID then
            local d = {}
            d.ModelData = clone(v)
            d.StarCount = 0
            createButtonNode(self,d,true)
        end
    end


end

function BattleLayer:createStarBox(parent)

    --- 宝箱奖励按钮列表
    self.mBoxButtonList = {}
    --- 初始化宝箱奖励按钮相关数据
    self.mBoxRewardList = {
        {
            imgClosed = "bx3.png",
            imgOpend = "bx5.png",
            boxId = self.mChapter.ModelData.boxAID,
            needStar = self.mChapter.ModelData.boxANeedStar,
            isDrawBox = self.mChapter.IfDrawBoxA
        },
        {
            imgClosed = "bx3.png",
            imgOpend = "bx5.png",
            boxId = self.mChapter.ModelData.boxBID,
            needStar = self.mChapter.ModelData.boxBNeedStar,
            isDrawBox = self.mChapter.IfDrawBoxB,
        },
        {
            imgClosed = "bx3.png",
            imgOpend = "bx5.png",
            boxId = self.mChapter.ModelData.boxCID,
            needStar = self.mChapter.ModelData.boxCNeedStar,
            isDrawBox = self.mChapter.IfDrawBoxC,
        }
    }
    --- 创建宝箱
    local begPos = 470
    for i = 1, self.mChapter.ModelData.boxNum do
        local boxStarBkg = cc.Sprite:create("bx0.png")
        boxStarBkg:setPosition(begPos + (i-1) * 80, 30)
        self.mTitleBkg:addChild(boxStarBkg)
        --需要保存星数宝箱对象
        self.starBoxBtVec = self.starBoxBtVec or {}
        self.starBoxBtVec[self.mChapter.index] = self.starBoxBtVec[self.mChapter.index] or {}
        table.insert(self.starBoxBtVec[self.mChapter.index],boxStarBkg)
        --如果不是当前章节初始隐藏
        if self.mChapter.index ~= self.mSelectIndex then
            boxStarBkg:setVisible(false)
        else
            self.curStarBoxBtVec = self.starBoxBtVec[self.mChapter.index]
        end
        local chapterStar = cc.Sprite:create("star_sm1.png")
        chapterStar:setPosition(cc.p(45, 0))
        boxStarBkg:addChild(chapterStar)

        local lblNeedStar = ui.newLabel({
            text = string.format("%d",self.mBoxRewardList[i].needStar),
            size = 20,
            x = 25,
            y = 0,
            font = _FONT_DEFAULT,
            align = ui.TEXT_ALIGN_CENTER,
            color = ColorList.ccWhite,
            needShadow = true,
        })
        boxStarBkg:addChild(lblNeedStar)

        local imgIcon = self.mBoxRewardList[i].imgClosed
        local boxData = self:getBoxDataById(self.mBoxRewardList[i].boxId)
        if boxData.isDrawBox == true then
            imgIcon =  self.mBoxRewardList[i].imgOpend
        end

        --add
        boxData = self.mBoxRewardList[i]

        local boxFlashLight
        local btnStarBox
        btnStarBox = ui.newButton({
            normalImage = imgIcon,
            position = cc.p(45, 46),
            clickAction = function()
                if not boxData.isDrawBox and self.mChapter.StarCount >= boxData.needStar then
                    --可以领取宝箱直接领取
                    self:drawStarBox(btnStarBox,function( ... )
                        -- body
                        if boxFlashLight then
                            boxFlashLight:removeFromParent()
                        end
                        --更新界面上的宝箱提示
                        if self.refreshRoadBoxTip then
                            for k,v in pairs(self.refreshRoadBoxTip) do
                                v()
                            end
                        end
                    end)

                else
                    self.mCurrentBoxId = boxData.boxId
                    self.mParentLayer:addChild(require("Adventure.BattleStarBoxLayer").new(boxData,nil,nil,nil,self.mNightmare))
                end
            end
        })
        btnStarBox.boxData = self.mBoxRewardList[i]
        boxStarBkg:addChild(btnStarBox)
        table.insert(self.mBoxButtonList, btnStarBox)

        --可以领取的宝箱添加特效
        if not boxData.isDrawBox and self.mChapter.StarCount >= boxData.needStar then
            boxFlashLight = cc.Sprite:create("zy_30.png")
            local spawn1 = cc.Spawn:create(cc.RotateBy:create(3.0, 360), cc.ScaleTo:create(1, 0.5), cc.FadeTo:create(1, 255 * 0.6))
            local spawn2 = cc.Spawn:create(cc.RotateBy:create(3.0, 360),cc.ScaleTo:create(1, 0.7),cc.FadeTo:create(1, 255 * 0.85))
            local sequence = cc.Sequence:create(spawn1, spawn2)
            boxFlashLight:setPosition(34, 28)
            boxStarBkg:addChild(boxFlashLight, -1)
            btnStarBox.flash = boxFlashLight
            boxFlashLight:runAction(cc.RepeatForever:create(sequence))

            --添加可以领取的标志
            boxData.canDraw = true
        end
    end

    --add
    if not self.mBoxButtonListTotal then
        self.mBoxButtonListTotal = {}
    end
    self.mBoxButtonListTotal[self.mChapter.index] =  self.mBoxButtonList
end

-- 是否存在可以领取的宝箱
function BattleLayer:isCanDrawStarBox()
    --add
    self.mBoxButtonList = self.mBoxButtonListTotal[self.mChapter.index]

    if not self.mBoxButtonList then
        return false,nil
    end

    for _, pButton in pairs(self.mBoxButtonList) do
        if (self.mChapter.StarCount >= pButton.boxData.needStar) and (not pButton.boxData.isDrawBox) then
            return true, pButton
        end
    end
    return false, nil
end

function BattleLayer:drawStarBox(pButton,addCall)
    self.mNeedOpenDrawBox = true
    local sliderViewItem = self.mBattleSceneView:getItemNode(self.mSelectIndex - 1)
    --直接请求服务器数据 再播放特效
    LoadingWait:begin(self)
    HttpRequest(self.mNightmare and "Nightmare" or "Battle", "DrawBox", {self.mChapter.ChapterModelId, pButton.boxData.boxId}, function( response )
        -- body
        LoadingWait:ends()
        if response.Status == 0 then

            self:updateChapterStatus(response.Value.Chapter)
            -- 更新缓存
            BattleDataCache:updateChapterInfo(response.Value.Chapter)


            if addCall then
                addCall()
            end

            self:responseDrawBox(response)
            pButton:loadTextures(pButton.boxData.imgOpend, pButton.boxData.imgOpend)

            --修改宝箱的数据
            pButton.boxData.isDrawBox = true

        else
            self.mNeedOpenDrawBox = false
        end
    end)
end

function BattleLayer:getBoxDataById(boxId)
    for _, v in pairs(self.mBoxRewardList) do
        if v.boxId == boxId then
            return v
        end
    end
end

-- 创建战役场景
function BattleLayer:createBattleScene()

    --- 左右箭头标识
    local leftArrows = ui.newButton({
        normalImage = "c_59.png",
        position = Adapter.AutoPos(30, 320),
        clickAction = function()end
    })
    leftArrows:setScale(Adapter.MinScale)
    leftArrows:setTouchEnabled(false)
    leftArrows:setVisible(false)
    self:addChild(leftArrows, 10)

    local rightArrows = ui.newButton({
        normalImage = "c_29.png",
        position = Adapter.AutoPos(1010, 320),
        clickAction = function()end
    })
    rightArrows:setScale(Adapter.MinScale)
    rightArrows:setTouchEnabled(false)
    rightArrows:setVisible(false)
    self:addChild(rightArrows, 10)

    local checkoutArrows = function(index)
        if index == 0 then
            leftArrows:setVisible(false)
        else
            leftArrows:setVisible(true)
        end
        if index + 1 == table.maxn(self.mChapterList) then
            rightArrows:setVisible(false)
        else
            rightArrows:setVisible(true)
        end
    end
    checkoutArrows(self.mChapter.index - 1)

    self.mBattleSceneView = require("Common.SliderTableView").new({
        width = Adapter.AutoWidth(1160),
        height = Adapter.AutoHeight(880),
        isVertical = false,
        selectIndex = self.mChapter.index - 1,
        selItemOnMiddle = true,
        disableOutsideClick = false,
        needRefreshSelectChangedItem = false,
        itemCountOfSlider = function(sliderView)
            return table.maxn(self.mChapterList)
        end,
        itemSizeOfSlider = function(sliderView)
            return Adapter.AutoWidth(1160), Adapter.AutoHeight(880)
        end,
        sliderItemAtIndex = function(sliderView, node, index, isSelected)
            self.mCurrentIndex = index + 1

            --章节背景图采用正确的背景
            local charpterList = self.mBattleDataCache:readChapterList()
            local chapterItems = self.mNightmare and NightmareChapterModel.items or BattleChapterModel.items
            local chData = charpterList and charpterList[index + 1]
            local chCfg = chData and chapterItems and chapterItems[chData.ChapterModelId]
            local mapImage = (chCfg and chCfg.bgPic) and (chCfg.bgPic..".jpg") or "map01.jpg"

            local battleMap = cc.Sprite:create(mapImage)
            battleMap:setPosition(cc.p(display.cx, display.cy))
            battleMap:setScaleX(Adapter.FullScaleX or Adapter.AutoScaleX)
            battleMap:setScaleY(Adapter.FullScaleY or Adapter.AutoScaleY)
            node:addChild(battleMap)

            local ret, nodeList = self.mBattleDataCache:readBattleNodes(charpterList[index + 1].ChapterModelId)
            --如果有节点信息则需要创建
            if nodeList then
                -- Save active chapter state so background preloading of neighboring chapters
                -- (e.g. Chapter 2 preloaded 0.5s after entering Chapter 1) NEVER overwrites
                -- self.mNodeBtnList / self.mBtnFirstRoadBox / self.chapterRoadBoxList with off-screen nodes!
                local savedChapter = self.mChapter
                local savedBattleNodeList = self.mBattleNodeList
                local savedNodeBtnList = self.mNodeBtnList
                local savedRoadBoxList = self.chapterRoadBoxList
                local savedFirstRoadBox = self.mBtnFirstRoadBox
                local isCurrentChapter = (savedChapter ~= nil and savedChapter.ChapterModelId == charpterList[index + 1].ChapterModelId)

                --当前章节
                self.mChapter = charpterList[index + 1]
                self.mChapter.ModelData = clone(chapterItems[self.mChapter.ChapterModelId])
                self.mChapter.index = index + 1
                if nodeList then
                    self.mBattleNodeList = nodeList
                    for k,v in pairs(self.mBattleNodeList) do
                        if self.mNightmare then
                            v.ModelData = clone(NightmareNodeModel.items[v.NodeModelId])
                        else
                            v.ModelData = clone(BattleNodeModel.items[v.NodeModelId])
                        end

                    end
                end
                -- 创建星数宝箱
                self:createStarBox(node)
                --
                self:createNodeSequence(battleMap)
                self.mNodeBtnListByChapter = self.mNodeBtnListByChapter or {}
                self.mNodeBtnListByChapter[self.mChapter.ChapterModelId] = self.mNodeBtnList
                -- 创建路上节点通关宝箱
                self:createRoadBox(battleMap)
                --避免多余的refresh
                local tempNode = self.mBattleSceneView:getItemNode(index)
                if tempNode then
                    s_sliderNodeFlags[tempNode] = true
                end
                --还原现场
                self.mChapter = savedChapter
                self.mBattleNodeList = savedBattleNodeList
                if not isCurrentChapter then
                    self.mNodeBtnList = savedNodeBtnList
                    self.chapterRoadBoxList = savedRoadBoxList
                    self.mBtnFirstRoadBox = savedFirstRoadBox
                end
            end
        end,
        selectItemChanged = function(sliderView, index)
            checkoutArrows(index)
            local tempNode = self.mBattleSceneView:getItemNode(index)
            index = index + 1
            if self.mSelectIndex == index then
                self:showPopWindow()
                return
            end
            self.mChapter = self.mChapterList[index]
            -- 更新场景状态
            self:updateStatus(index)
            -- 请求场景战斗节点数据
            self:requestNodeList(true)
        end,
    })
    self.mBattleSceneView:setAnchorPoint(cc.p(0, 0))
    self.mBattleSceneView:setPosition(cc.p(0, 0))
    self:addChild(self.mBattleSceneView)
    self:updateStatus(self.mChapter.index)

end

function BattleLayer:createListView()
     --- 左右箭头标识
    self.mLeftArrows = ui.newButton({
        normalImage = "zt_1.png",
        position = Adapter.AutoPos(30, 60),
        clickAction = function()end
    })
    self.mLeftArrows:setScale(Adapter.MinScale)
    self.mLeftArrows:setTouchEnabled(false)
    self.mLeftArrows:setVisible(false)
    self:addChild(self.mLeftArrows, 10)

    self.mRightArrows = ui.newButton({
        normalImage = "zt_2.png",
        position = Adapter.AutoPos(980, 60),
        clickAction = function()end
    })
    self.mRightArrows:setScale(Adapter.MinScale)
    self.mRightArrows:setTouchEnabled(false)
    self.mRightArrows:setVisible(false)
    self:addChild(self.mRightArrows, 10)

    self.mListView = ccui.ListView:create()
    self.mListView:setDirection(ccui.ScrollViewDir.horizontal)
    self.mListView:setBounceEnabled(true)
    if _G.__INU_NATIVE_CPP__ then
        if ccui.ListViewGravity and ccui.ListViewGravity.bottom then
            self.mListView:setGravity(ccui.ListViewGravity.bottom)
        end
        self.mListView:setContentSize(Adapter.AutoSize(910, 175))
    else
        self.mListView:setContentSize(Adapter.AutoSize(910, 155))
    end
    self.mListView:setAnchorPoint(cc.p(0.5, 0))
    self.mListView:setPosition(Adapter.AutoPos(500, 0))
    self:addChild(self.mListView, 10)
    self.mListViewRect = self.mListView:getBoundingBox()

    self:refreshListView()
end

function BattleLayer:updateStatus(index)
    if self.mLabelName then
        local chapterItems = self.mNightmare and NightmareChapterModel.items or BattleChapterModel.items
        local chCfg = self.mChapter and chapterItems and chapterItems[self.mChapter.ChapterModelId]
        local chapterName = (chCfg and chCfg.name) or ""
        self.mLabelName:setString(chapterName)

        --隐藏当前宝箱
        if self.curStarBoxBtVec then
            for k,v in pairs(self.curStarBoxBtVec) do
                v:setVisible(false)
            end
        end
         --显示当前星数宝箱
        if self.starBoxBtVec and self.starBoxBtVec[self.mChapter.index] then
            self.curStarBoxBtVec = self.starBoxBtVec[self.mChapter.index]
            for k,v in pairs(self.starBoxBtVec[self.mChapter.index]) do
                v:setVisible(true)
            end
            self.curStarBoxBtVec = self.starBoxBtVec[self.mChapter.index]
        end
    end

    local chapterCount = table.maxn(self.mChapterList) + 1
    local lvWidth = math.min(910, 145 * chapterCount)
    local lvHeight = _G.__INU_NATIVE_CPP__ and 175 or 155
    if lvWidth < Adapter.AutoWidth(910) then
        dump("reset ListView content size")
        self.mListView:setContentSize(Adapter.AutoSize(lvWidth, lvHeight))
    end
     if chapterCount > 6 then
        if self.mLeftArrows then
            self.mLeftArrows:setVisible(true)
        end
        if self.mRightArrows then
            self.mRightArrows:setVisible(true)
        end
    end

    local lvoffset = false
    local srcItem = self.mListView:getItem(self.mSelectIndex - 1)
    if srcItem then
        srcItem:setScale(Adapter.MinScale)
        srcItem:removeChildByTag(SLEECT_CHAPTER_FRAME)
    end
    local lvItem = self.mListView:getItem(index - 1)
    if lvItem then
        lvItem:setScale(1.1 * Adapter.MinScale)
        local frame = cc.Sprite:create("zhangjie_0.png")
        frame:setAnchorPoint(cc.p(0, 0))
        frame:setPosition(cc.p(5, 20))
        frame:setTag(SLEECT_CHAPTER_FRAME)
        lvItem:addChild(frame)

        if _G.__INU_NATIVE_CPP__ then
            self.mListView:forceDoLayout()
        end
        local viewW = self.mListView:getContentSize().width
        local inner = self.mListView:getInnerContainer()
        local innerW = inner and inner:getContentSize().width or viewW
        local minOffset = math.min(0, viewW - innerW)
        local function setClampedOffset(targetX)
            if inner then
                inner:setPositionX(math.max(minOffset, math.min(0, targetX)))
            end
        end

        local x, y = lvItem:getPosition()
        local rect = lvItem:getBoundingBox()
        local offset = inner and inner:getPositionX() or 0
        local itemStep = rect.width > 0 and rect.width or Adapter.AutoWidth(150)

        if x + offset + rect.width > viewW then
            lvoffset = true
            setClampedOffset(viewW - x - rect.width - Adapter.MinWidth(10))
        end
        if x + offset < 0 then
            lvoffset = true
            setClampedOffset(-x + Adapter.MinWidth(10))
        end
        if not lvoffset and not self.mLvClicked then
            self.mLvClicked = false
            local offsetCount = math.max(index - 6, 0)
            setClampedOffset(-offsetCount * itemStep)
        end
    elseif not lvoffset and not self.mLvClicked then
        self.mLvClicked = false
        local offsetCount = math.max(index - 6, 0)
        self.mListView:getInnerContainer():setPositionX(-offsetCount * Adapter.AutoWidth(150))
    end

    self.mSelectIndex = index
end

function BattleLayer:refreshListView()
    dump("refreshListView")
    if not self.mListView then
        dump("no ListView, so return.")
        return
    end
    self.mListView:removeAllChildren()
    for i = 1, table.maxn(self.mChapterList) do
        local chapter = self.mChapterList[i]
        local lvItem = self:createChapterItem(chapter)
        self.mListView:pushBackCustomItem(lvItem)
    end
    if (not self.mNightmare) or table.maxn(self.mChapterList) < NightmareChapterModel.items_count then
        -- 添加未开放章节提示按钮
        local lvItem = ccui.Layout:create()
        lvItem:setScale(1.0 * Adapter.MinScale)
        -- Axmol 2.x ListView lays out items by contentSize * scale, whereas Cocos2d-x 3.x / Web ignores scale.
        -- Using unscaled design size on Axmol prevents 1.4x double-scaling & clipping off the bottom/left edge.
        if _G.__INU_NATIVE_CPP__ then
            lvItem:setContentSize(cc.size(145, 130))
        else
            lvItem:setContentSize(Adapter.AutoSize(145, 130))
        end

        local curLastChapter = self.mChapterList[table.maxn(self.mChapterList)]
        local curLastChapterId = curLastChapter.ChapterModelId
        local nextChapter = self.mNightmare and NightmareChapterModel.items[curLastChapterId + 1] or BattleChapterModel.items[curLastChapterId + 1]
        local curLv = NetworkResData:getPlayerInfo().Lv

        local btnCell = ui.newButton({
            normalImage = "zj00.png",
            position = cc.p(80, 60),
            clickAction = function()
                if nextChapter and curLv < nextChapter.needLV then
                    ui.showFlashView({parent = self.mParentLayer, text = string.format(TR("需要到达%d级开放"), nextChapter.needLV)})
                    return
                end
                if curLastChapter and curLastChapter.IfPass then
                    -- Force refresh from server in case NextChapter was missed by client cache
                    BattleDataCache:clear()
                    BattleDataCache:init()
                    self:requestGetBattleInfo()
                    return
                end
                ui.showFlashView({parent = self.mParentLayer, text = TR("通关上一章节后解锁")})
            end
        })
        lvItem:addChild(btnCell)

        if nextChapter and curLv < nextChapter.needLV then
            local lblOpenHint = ui.newLabel({
                text = string.format(TR("%d级开放"), nextChapter.needLV),
                size = 20,
                x = 60,
                y = 110,
                font = _FONT_DEFAULT,
                color = ColorList.ccWhite,
                needShadow = true
            })
            btnCell:addChild(lblOpenHint)
        end
        self.mListView:pushBackCustomItem(lvItem)
    end
    self.mListView:forceDoLayout()
end

function BattleLayer:createChapterItem(chapter)
    local lvItem = ccui.Layout:create()
    lvItem:setScale(1.0 * Adapter.MinScale)
    if _G.__INU_NATIVE_CPP__ then
        lvItem:setContentSize(cc.size(145, 155))
    else
        lvItem:setContentSize(Adapter.AutoSize(145, 155))
    end
    -- 当前章节节点名称
    local lblTitle = ui.newLabel({
        text = string.format(TR("第%d章"), chapter.index),
        size = 22,
        x = 75,
        y = 128,
        font = _FONT_DEFAULT,
        align = ui.TEXT_ALIGN_CENTER,
        color = ColorList.ccWhite,
        needShadow = true,
    })
    lvItem:addChild(lblTitle)
    -- 节点按钮
    local btnCell = ui.newButton({
        normalImage = chapter.ModelData.pic..".png",
        position = cc.p(75, 65),
        clickAction = function()
            self.mLvClicked = true
            if self.mBattleSceneView then
                self.mBattleSceneView:setSelectItemIndex(chapter.index - 1, true)
            end
            if chapter.ChapterModelId == 12 and self.mGuideLayer and self.mGuideLayer:getEventID() == 7400 then
                BattleDataCache:setShowHand(false)

                self.mGuideLayer:removeFromParent()
                self.mGuideLayer = nil
            end
        end
    })
    lvItem:addChild(btnCell)

    --不是完美通关才创建获得的星数
    if chapter.StarCount ~= chapter.ModelData.starCount then
        local starIcon = cc.Sprite:create("star_sm1.png")
        starIcon:setPosition(cc.p(40, 12))
        lvItem:addChild(starIcon)

        -- 节点状态(获得的星星数目)
        local lblStar = ui.newLabel({
            text = string.format("%d/%d",chapter.StarCount, chapter.ModelData.starCount),
            size = 19,
            x = 50,
            y = 12,
            font = _FONT_DEFAULT,
            --align = ui.TEXT_ALIGN_LEFT,
            color = ColorList.ccWhite,
            needOutLine = true,
            --needShadow = true,
            --dimensions = cc.size(40, 20)
        })
        lblStar:setAnchorPoint(cc.p(0,0.5))
        lvItem:addChild(lblStar)
    end

    if chapter.StarCount == chapter.ModelData.starCount then
        local passFlag = cc.Sprite:create("wmtg.png")
        passFlag:setPosition(cc.p(28,20))
        btnCell:getExtendNode2():addChild(passFlag)
    end

    local boxInfoList = self:haveUnReceiveBox(chapter)
    if table.maxn(boxInfoList) > 0 then
        --提示玩家有奖励领取
        local roadBoxTip = ui.newButton({
            normalImage = "zy_43.png",
            clickAction = function()
                local _list = boxInfoList
                if self.mChapter.index == chapter.index then
                    _list = self:haveUnReceiveBox(self.mChapter)
                end
                    local layer = require("Adventure.DrawBoxRewardLayer").new({ChapterId = chapter.ChapterModelId,
                         boxList = _list, isNightmare = self.mNightmare, callback = function()
                            if tolua.isnull(self) then return end
                            local charpterList = self.mBattleDataCache:readChapterList()
                            if charpterList then
                                self.mChapterList = charpterList
                                local ret, nodeList = self.mBattleDataCache:readBattleNodes(self.mChapter.ChapterModelId)
                                self:bindChapterModelData()
                                self:updateRoadBoxStatus(chapter.index)
                                self:updateStarBoxStatus(chapter.index)
                                -- 刷新列表上的宝箱状态按钮
                                local targetCh = self.mChapterList[chapter.index]
                                local remainBoxes = targetCh and self:haveUnReceiveBox(targetCh) or {}
                                if table.maxn(remainBoxes) <= 0 then
                                    self:refreshListBoxStatus(chapter.index)
                                end
                            end
                        end})
                self.mParentLayer:addChild(layer)
            end
        })
        roadBoxTip:setAnchorPoint(cc.p(0,0))
        roadBoxTip:setPosition(5,10)
        lvItem:addChild(roadBoxTip)
        roadBoxTip:setLocalZOrder(1)
        s_chapterItemBoxes[lvItem] = roadBoxTip

        -- 添加可领取的特效
        local boxFlashLight = cc.Sprite:create("zy_30.png")
        local spawn1 = cc.Spawn:create(cc.RotateBy:create(3.0, 360), cc.ScaleTo:create(1, 0.5), cc.FadeTo:create(1, 255 * 0.6))
        local spawn2 = cc.Spawn:create(cc.RotateBy:create(3.0, 360),cc.ScaleTo:create(1, 0.7),cc.FadeTo:create(1, 255 * 0.85))
        local sequence = cc.Sequence:create(spawn1, spawn2)
        boxFlashLight:setPosition(45, 40)
        roadBoxTip:addChild(boxFlashLight, -1)
        boxFlashLight:runAction(cc.RepeatForever:create(sequence))

        local digress = 7.5
        local rotateLeft = cc.RotateTo:create(0.1, -digress)
        local rotateRight= cc.RotateTo:create(0.1, digress)
        local act = cc.Sequence:create(
            rotateLeft,
            rotateRight,
            rotateLeft,
            rotateRight,
            rotateLeft,
            cc.RotateTo:create(0.05, 0),
            cc.DelayTime:create(1.2))
        roadBoxTip:runAction(cc.RepeatForever:create(act))
    end

    return lvItem
end

function BattleLayer:popFightLayer(fightNode)
    self.mSelectFightNode = clone(fightNode)
    self.mChapter = BattleDataCache:readChapter(fightNode.ModelData.chapterModelID)

    local function gotoDropPreview()
        if self.mGuideLayer then
            self.mGuideLayer:removeFromParent()
            self.mGuideLayer = nil
        end

        local layer = require("Adventure.BattleDropLayer").new(self.mSelectFightNode, self.mBattleInfo,
                handler(self, self.requestConFight), handler(self, self.requestGetFightInfo),
                handler(self, self.refreshNodeFightCount),self.mNightmare)
        self.mParentLayer:addChild(layer)
    end

    --- 新手引导逻辑
    local eventId = GuideMng:getGuideEventID(GuideMng.mainGuideId)
    if (not eventId) or eventId == 0 then
        local otherGuideId = GuideMng:getOtherGuideId()  -- 需要进行的非主引导
        if otherGuideId then
            eventId = GuideMng:getGuideEventID(otherGuideId)
        end
    end
    print("click fight button eventId:", eventId)
    if eventId == 113 -- 箭头指向第1关
        or eventId == 10212
        or eventId == 116  -- 箭头指向第2关战斗按钮
        or eventId == 119  -- 箭头指向第3关战斗按
        or eventId == 7608
        or eventId == 7610
        or eventId == 7613
        or eventId == 7615
        or eventId == 11865
        or eventId == 11867
        or eventId == 1626
        or eventId == 16262
        or eventId == 16264
        or eventId == 16266
      then -- 箭头指向第4关战斗按钮
        self:nextStep(eventId)
        self:requestGetFightInfo(1)
    else
        local hadShowChart = LocalData:getBattleNodeDlg(fightNode.NodeModelId, BattleNodeDlgType.eClickNode)
        local chatEventId = ConfigFunc:getBeforeBattleEventId(fightNode.NodeModelId)
        if (fightNode.StarCount or 0) == 0 and chatEventId and not hadShowChart then
            if self.mGuideLayer then
                self.mGuideLayer:removeFromParent()
                self.mGuideLayer = nil
            end
            self.mGuideLayer = require("Guide.GuideLayer").new({
                eventID = chatEventId,
                nextStepCb = function()
                    LocalData:setBattleNodeDlg(fightNode.NodeModelId, {BattleNodeDlgType.eClickNode})
                    gotoDropPreview()
                end,
            })
            self:addChild(self.mGuideLayer)
        else
            gotoDropPreview()
        end
    end
    --- 新手引导逻辑结束
end

function BattleLayer:getNewChapterById(chapterId)
    for i = 1, table.maxn(self.mChapterList) do
        local chapter = self.mChapterList[i]
        if chapterId == chapter.ChapterModelId then
            return chapter
        end
    end
end

-- 获取当前的章节进度
function BattleLayer:getCurrentChapter()
    local recoverChapter = BattleDataCache:recoverBattleStatus()
    for i = 1, table.maxn(self.mChapterList) do
        local chapter = self.mChapterList[i]
        -- 如果有指定章节跳转
        if self.mJumpToChapter then
            if self.mJumpToChapter.ChapterModelId == chapter.ChapterModelId then
                return chapter
            end
        else
            -- 如果有保存的章节状态
            if recoverChapter then
                if BattleDataCache:isAutoFightFlag() then
                    if chapter.IfPass == false then
                        --BattleDataCache:clearAutoFightFlag()
                        return chapter
                    end
                else
                    if recoverChapter.ChapterModelId == chapter.ChapterModelId then
                        return chapter
                    end
                end
            end
        end

        if chapter.IfPass == false then
            return chapter
        end
    end
    -- 如果以上条件都不满足，则返回最后一个章节信息
    return self.mChapterList[table.maxn(self.mChapterList)]
end

-- 绑定战斗节点模型数据
function BattleLayer:bindNodeModelData(battleNodeList)
    self.mBattleNodeList = battleNodeList

    for i = 1, table.maxn(self.mBattleNodeList) do
        local modelId = self.mBattleNodeList[i].NodeModelId

        if self.mNightmare then
            local data = NightmareNodeModel.items[modelId]
            self.mBattleNodeList[i].ModelData = clone(data)
        else
            local data = BattleNodeModel.items[modelId]
            self.mBattleNodeList[i].ModelData = clone(data)
        end
    end
    table.sort(self.mBattleNodeList, function(v1, v2)
        return v1.NodeModelId < v2.NodeModelId
    end)
end

-- 绑定章节模型数据
function BattleLayer:bindChapterModelData()
    for i = 1, table.maxn(self.mChapterList) do
        local modelId = self.mChapterList[i].ChapterModelId
        local data
        if self.mNightmare then
            data = NightmareChapterModel.items[modelId]
        else
            data = BattleChapterModel.items[modelId]
        end
        self.mChapterList[i].ModelData = clone(data)
        self.mChapterList[i].index = i
    end
end

-- 刷新当前章节的宝箱领取信息
function BattleLayer:updateChapterStatus(chapter)

    self.mChapter.CanDrawRoadBoxA = chapter.CanDrawRoadBoxA
    self.mChapter.CanDrawRoadBoxB = chapter.CanDrawRoadBoxB
    self.mChapter.CanDrawRoadBoxC = chapter.CanDrawRoadBoxC

    self.mChapter.IfDrawBoxA = chapter.IfDrawBoxA
    self.mChapter.IfDrawBoxB = chapter.IfDrawBoxB
    self.mChapter.IfDrawBoxC = chapter.IfDrawBoxC
end

function BattleLayer:onBatchRewardClose()
    if self.mSeniorSweepCallback then
        self.mSeniorSweepCallback()
        return
    end
    -- 刷新页面
    self.mBattleSceneView:refreshItem(self.mChapter.index - 1)

    local bossId = BattleDataCache:getTriggerBossId()
    local isTrader = BattleDataCache:getIsTriggerTrader()
    if bossId then
        self.mPopLayerList:push(PopLayer.eBossHint, bossId)
    end
    if isTrader then
        self.mPopLayerList:push(PopLayer.eLimitStore)
    end

    local cache = require("Common.PlayerCacheData")
    local isNeedNotice = cache:get("TimedTask.isNotice")
    if isNeedNotice then
        cache:set("TimedTask.isNotice", nil)
        self.mPopLayerList:push(PopLayer.eLimitTask)
    end

    self:showPopWindow()
end

function BattleLayer:convertStrToPoint(pointStr)
    local pointList = string.split(pointStr, ",")
    local x = tonumber(pointList[1])
    local y = 880 - tonumber(pointList[2])
    return cc.p(x,y)
end


-------------------------------------------------------
---网络请求和响应
-------------------------------------------------------
function BattleLayer:requestGetBattleInfo()
    --- 缓存信息初始化
    local isInited = BattleDataCache:init()
    if isInited then
        local charpterList = BattleDataCache:readChapterList()
        if charpterList then
            dump("Read BattleInfo from cache.")
            self.mBattleInfo = BattleDataCache:readBattleInfo()
            self.mChapterList = charpterList
            self:bindChapterModelData()
            self.mChapter = self:getCurrentChapter()
            self:requestNodeList(true)
            return
        end
    end
    LoadingWait:begin(self.mParentLayer)
    dump("request BattleInfo from server")
    HttpRequest(self.mNightmare and "Nightmare" or "Battle", self.mNightmare and "GetNightmareInfo" or "GetBattleInfo", {1, 1}, handler(self, self.responseGetBattleInfo))
end

function BattleLayer:responseGetBattleInfo(response)
    if tolua.isnull(self) then
        LoadingWait:ends()
        return
    end
    if response and response.Status == 0 and response.Value then
        --- 缓存数据
        local battleInfo = self.mNightmare and (response.Value.NightmareInfo or response.Value.BattleInfo) or response.Value.BattleInfo
        self.mBattleDataCache:writeBattleInfo(battleInfo)
        self.mBattleDataCache:writeChapterList(response.Value.ChapterList)
        ---
        self.mBattleInfo = battleInfo
        self.mChapterList = response.Value.ChapterList
        self:bindChapterModelData()
        self.mChapter = self:getCurrentChapter()
        self:requestNodeList()
    else
        if self.mGuideLayer and not tolua.isnull(self.mGuideLayer) then
            self.mGuideLayer:removeFromParent()
        end
        self.mGuideLayer = nil
        LoadingWait:ends()
    end
end

--挂机战斗结束需要检测是否发生了妖王和限时商店事件
function BattleLayer:eventCheck( ... )
    -- body
    if BattleDataCache:isAutoFightFlag() then
        BattleDataCache:clearAutoFightFlag()
        --获取自动战斗产生的事件
        local ifBoss,ifTrader = require("Adventure.AutoAdventure"):getEvent()
        local cache = require("Common.PlayerCacheData")
        local ifTask = cache:get("TimedTask.isNotice")


        --如果有新手引导
        if GuideMng:haveGuide() then
            return
        end

        if ifBoss or ifTrader or ifTask then

            local messageBoxLayer
            messageBoxLayer = require("Common.MessageBoxLayer").new({
                    bgImage = "c_43.png",
                    title = TR("提示"),
                    --[[middleBtnTitle = TR("关闭"),
                    middleBtnCallback = function(target)
                        messageBoxLayer:removeFromParent()
                    end,]]
                    DIYUiCallback = function( box, mBgSprite, mBgSize )
                        -- body
                        local tipLabel = ui.newLabel({
                                text = TR("触发以下功能,前往试试看呢~"),
                                color = ColorList.ccBlack,
                                size = 26,
                            })
                        tipLabel:setPosition(mBgSize.width * 0.5,mBgSize.height * 0.65)
                        mBgSprite:addChild(tipLabel)

                        --计算按钮的位置
                        local count = 0
                        count = ifBoss and count + 1 or count
                        count = ifTrader and count + 1 or count
                        count = ifTask and count + 1 or count
                        local curPos = cc.p(mBgSize.width * 0.5 - (count - 1) * 70 - 10,mBgSize.height * 0.48)

                        --boss的跳转按钮
                        local b1 = ui.newButton({
                                normalImage = "c_146.png",
                                clickAction = function()
                                        ShowSubModule({
                                           subModuleId = ModuleSub.eBattleBoss,
                                           callBack = function()

                                           end
                                    })
                                    messageBoxLayer:removeFromParent()
                                end,
                            })
                        mBgSprite:addChild(b1)
                        b1:setVisible(ifBoss)

                        --boss的前往按钮
                        local b1go = ui.newButton({
                                text = TR("前往"),
                                normalImage = "c_7.png",
                                clickAction = function()
                                        ShowSubModule({
                                           subModuleId = ModuleSub.eBattleBoss,
                                           callBack = function()

                                           end
                                    })
                                    messageBoxLayer:removeFromParent()
                                end,
                            })
                        mBgSprite:addChild(b1go)
                        b1go:setPosition(curPos.x,curPos.y - 150)
                        b1go:setVisible(ifBoss)

                        if ifBoss then
                            b1:setPosition(curPos)
                            curPos.x = curPos.x + 150
                        end

                        --限时商店的跳转按钮
                        local b2 = ui.newButton({
                                normalImage = "c_190.png",
                                clickAction = function()
                                   game.replaceScene(require("Store.LimitStoreScene").new(), "CCtransitionCrossFade", 0.1)
                                end,
                            })
                        b2:setScale(1)
                        mBgSprite:addChild(b2)
                        b2:setVisible(ifTrader)

                         --限时商店的前往按钮
                        local b2go = ui.newButton({
                                text = TR("前往"),
                                normalImage = "c_7.png",
                                clickAction = function()
                                    game.replaceScene(require("Store.LimitStoreScene").new(), "CCtransitionCrossFade", 0.1)
                                end,
                            })
                        mBgSprite:addChild(b2go)
                        b2go:setPosition(curPos.x,curPos.y - 150)
                        b2go:setVisible(ifTrader)

                        if ifTrader then
                            b2:setPosition(curPos)
                            curPos.x = curPos.x + 150
                        end

                        --限时任务跳转按钮
                        local b3 = ui.newButton({
                                normalImage = "sy_91.png",
                                texturePlist = "homeNaviBtn.plist",
                                textureResType = ccui.TextureResType.plistType,
                                clickAction = function()
                                    TimedTask:checkForNotice()
                                end,
                            })
                        b3:setScale(1.2)
                        mBgSprite:addChild(b3)
                        b3:setVisible(ifTask)

                        --限时任务的前往按钮
                        local b3go = ui.newButton({
                                text = TR("前往"),
                                normalImage = "c_7.png",
                                clickAction = function()
                                    TimedTask:checkForNotice()
                                end,
                            })
                        mBgSprite:addChild(b3go)
                        b3go:setPosition(curPos.x,curPos.y - 150)
                        b3go:setVisible(ifTask)


                        if ifTask then
                            b3:setPosition(curPos)
                            curPos.x = curPos.x + 150
                        end

                    end
                })
            self.mParentLayer:addChild(messageBoxLayer)
            return true
        end
    end
end

function BattleLayer:updateLayer(nodeList)
    -- 绑定模型数据
    self:bindNodeModelData(nodeList)

    if self.mOnFirstEnter then
        self.mOnFirstEnter = false
         -- 创建战役章节列表
        self:createListView()
        --获取完章节信息，根据章节信息创建战斗场景
        self:createBattleScene()
    else
        local tempNode = self.mBattleSceneView:getItemNode(self.mChapter.index - 1)
        if not tempNode or not s_sliderNodeFlags[tempNode] then
            self.mBattleSceneView:refreshItem(self.mChapter.index - 1)
            tempNode = self.mBattleSceneView:getItemNode(self.mChapter.index - 1)
            if tempNode then
                s_sliderNodeFlags[tempNode] = true
            end
        elseif self.mNodeBtnListByChapter and self.mChapter and self.mNodeBtnListByChapter[self.mChapter.ChapterModelId] then
            self.mNodeBtnList = self.mNodeBtnListByChapter[self.mChapter.ChapterModelId]
        end
    end

    -- 领取星数宝箱
    --不自动领取星数宝箱
    --[[local ret, button = self:isCanDrawStarBox()
    if ret then
        self.mPopLayerList:push(PopLayer.eStarBox, button)
    end]]
    -- 刷新功能模块的小红点
    self:updateRedDot()

    --- 刷新战斗节点列表
    local bossId = BattleDataCache:getTriggerBossId()
    if bossId then
        self.mPopLayerList:push(PopLayer.eBossHint, bossId)
    end

    local isTrader = BattleDataCache:getIsTriggerTrader()
    if isTrader then
        self.mPopLayerList:push(PopLayer.eLimitStore)
    end

    local cache = require("Common.PlayerCacheData")
    local isNeedNotice = cache:get("TimedTask.isNotice")
    if isNeedNotice then
        cache:set("TimedTask.isNotice", nil)
        self.mPopLayerList:push(PopLayer.eLimitTask)
    end

    if self.mPopFightNodeId then
        local nodeData = self:getNodeById(self.mPopFightNodeId)
        self.mPopFightNodeId = nil
        self:popFightLayer(nodeData)
    end
end

function BattleLayer:getNodeById(nodeId)
    for i = 1, table.maxn(self.mBattleNodeList) do
        if self.mBattleNodeList[i].NodeModelId == nodeId then
            return self.mBattleNodeList[i]
        end
    end
    return nil
end

function BattleLayer:updateRedDot()
    local panelRedDot

    if self.mFormationNewSprite then
        local visible = false
        if NetworkResData:havePreferableEquip() then
            visible = true
        else
        end
        self.mFormationNewSprite:setVisible(visible)

        panelRedDot = panelRedDot and panelRedDot or visible
    end

    if self.mNewDuanZaoSprite then
        local tempCount = NetworkResData:getRedDotInfoById(ModuleSub.eEquip)
        local duanZaoVisible = (tempCount ~= 0 or CalcPrefData:getSlotEquipCanStep())
        self.mNewDuanZaoSprite:setVisible(duanZaoVisible)
        panelRedDot = panelRedDot or duanZaoVisible
    end

    if self.mWudaoRedDot then
        local isOpen, retInfo = NetworkResData:modulePlayerIsOpen(ModuleSub.ePracticeLightenStar)
        local tempCount = NetworkResData:getRedDotInfoById(ModuleSub.ePracticeLightenStar)
        self.mWudaoRedDot:setVisible(isOpen and tempCount ~= 0)
        panelRedDot = panelRedDot and panelRedDot or (isOpen and tempCount ~= 0)
    end

    if self.mXunYuRedDot then
        local isOpen, retInfo = NetworkResData:modulePlayerIsOpen(ModuleSub.ePracticeExplore)
        local tempCount = NetworkResData:getRedDotInfoById(ModuleSub.ePracticeExplore)
        self.mXunYuRedDot:setVisible(isOpen and tempCount ~= 0)

        panelRedDot = panelRedDot and panelRedDot or (isOpen and tempCount ~= 0)

    end


    --更新面板上面的小红点
    if self.mPanelRedDot then
        self.mPanelRedDot:setVisible(panelRedDot)
    end

end

function BattleLayer:showBossComeEffect(bossId)
    local effect = ui.newEffect({
        parent = self.mParentLayer,
        effectName = "effect_ui_yaowanglaixi",
        position = Adapter.AutoPos(568, 320),
        loop = false,
        endRelease = true,
        startListener = function()
            --self.mBkgLayer.mCloseButton:setVisible(false)
            playEffect("sound_yaowanglaixi.mp3")
        end,
        completeListener = function()
            --self.mBkgLayer.mCloseButton:setVisible(true)
            self.mParentLayer:addChild(require("Adventure.BossAppearLayer").new(bossId, handler(self, self.onPopWindowClose)))
        end
    })
    effect:setScale(Adapter.MinScale)

     --用layer屏蔽点击事件
    local layer = cc.Layer:create()
    layer:setContentSize(cc.Director:getInstance():getWinSizeInPixels())
    layer:setTouchEnabled(true)
    layer:registerScriptTouchHandler(function( ... )
        return true
    end)
    effect:addChild(layer)
    -- Watchdog so a missing/stalled boss Spine effect can never permanently block touches
    performWithDelay(layer, function()
        if not tolua.isnull(layer) then
            layer:removeFromParent()
        end
    end, 3.5)

end

function BattleLayer:haveUnReceiveBox(chapter)
    local boxInfoList = {}
    local chapterModel = BattleChapterModel.items[chapter.ChapterModelId]
    if self.mNightmare then
        chapterModel = NightmareChapterModel.items[chapter.ChapterModelId]
    end
    -- 是否A宝箱未领取
    if chapterModel.boxANeedStar > 0 and
        chapter.StarCount >= chapterModel.boxANeedStar and chapter.IfDrawBoxA == false then
        local boxInfo = {chapterId = chapter.ChapterModelId}
        boxInfo.type = 1
        boxInfo.boxId = chapterModel.boxAID
        boxInfo.needStar = chapterModel.boxANeedStar
        boxInfo.index = 1
        table.insert(boxInfoList, boxInfo)
    end
    -- 是否B宝箱未领取
    if chapterModel.boxBNeedStar > 0 and
        chapter.StarCount >= chapterModel.boxBNeedStar and chapter.IfDrawBoxB == false then
        local boxInfo = {}
        boxInfo.type = 1
        boxInfo.boxId = chapterModel.boxBID
        boxInfo.needStar = chapterModel.boxBNeedStar
        boxInfo.index = 2
        table.insert(boxInfoList, boxInfo)
    end
    -- 是否C宝箱未领取
    if chapterModel.boxCNeedStar > 0 and
        chapter.StarCount >= chapterModel.boxCNeedStar and chapter.IfDrawBoxC == false then
        local boxInfo = {}
        boxInfo.type = 1
        boxInfo.boxId = chapterModel.boxCID
        boxInfo.needStar = chapterModel.boxCNeedStar
        boxInfo.index = 3
        table.insert(boxInfoList, boxInfo)
    end

    -- 是否RoadBox 未领取
    if chapter.CanDrawRoadBoxA == 1 then
        local boxInfo = {}
        boxInfo.type = 2
        boxInfo.boxId = chapterModel.roadBoxAID
        table.insert(boxInfoList, boxInfo)
    end

    if chapter.CanDrawRoadBoxB == 1  then
        local boxInfo = {}
        boxInfo.type = 2
        boxInfo.boxId = chapterModel.roadBoxBID
        table.insert(boxInfoList, boxInfo)
    end

    if chapter.CanDrawRoadBoxC == 1 then
        local boxInfo = {}
        boxInfo.type = 2
        boxInfo.boxId = chapterModel.roadBoxCID
        table.insert(boxInfoList, boxInfo)
    end
    return boxInfoList
end

function BattleLayer:refreshListBoxStatus(index)
    local lvItem = self.mListView:getItem(index - 1)
    local boxBtn = lvItem and s_chapterItemBoxes[lvItem] or nil
    if boxBtn and not tolua.isnull(boxBtn) then
        boxBtn:removeFromParent()
        s_chapterItemBoxes[lvItem] = nil
    end
end

function BattleLayer:requestNodeList(isNewChapter)
    local ret, nodeList = BattleDataCache:readBattleNodes(self.mChapter.ChapterModelId)
    if ret and nodeList then
        dump("NodeList.Read cache")
        if self.mBackground then
            self.mBackground:removeFromParent()
            self.mBackground = nil
        end
        -- 刷新界面
        self:updateLayer(nodeList)

        self:showPopWindow()

        if not self.mFormationLayer then
            -- 纠正强制引导的引导步骤
            self:correctGuideEventId()
            -- 执行该页面当前的新手引导
            self:executeGuide()
        end
        return
    end
    if isNewChapter then
        LoadingWait:begin(self.mParentLayer)
    end
    dump("request NodeList from server")
    local reqChapterId = self.mChapter.ChapterModelId
    self.mPendingNodeChapterId = reqChapterId
    HttpRequest(self.mNightmare and "Nightmare" or "Battle","GetNodeList", {reqChapterId}, function(response)
        self:responseNodeList(response, reqChapterId)
    end)
end

function BattleLayer:responseNodeList(response, reqChapterId)
    LoadingWait:ends()
    if tolua.isnull(self) then return end
    if response and response.Status == 0 and response.Value then
        local targetChapterId = reqChapterId or (self.mChapter and self.mChapter.ChapterModelId)
        if targetChapterId then
            self.mBattleDataCache:writeBattleNodes(targetChapterId, response.Value)
        end
        if self.mChapter and targetChapterId and self.mChapter.ChapterModelId ~= targetChapterId then
            return
        end
        if self.mBackground then
            self.mBackground:removeFromParent()
            self.mBackground = nil
        end
--        dump(response.Value)
        self:updateLayer(response.Value)
        self:showPopWindow()

        if not self.mFormationLayer then
            -- 纠正强制引导的引导步骤
            self:correctGuideEventId()
            -- 执行该页面当前的新手引导
            self:executeGuide()
        end
    end
end

function BattleLayer:requestConFight(params)
    --[[
    --@参数顺序说明:
        Int32：章节模型Id
        Int32：节点模型Id
        Byte：节点星数（难度）
        Int32：连战次数
        Int32:2(道具)，3(钻石)
    --]]
    LoadingWait:begin(self)
    local fightCount = params.fightCount
    if self.mNightmare then
        if NetworkResData:getPlayerInfo().VIT < NightmareConfig.items[1].perUseNum * params.fightCount then
            fightCount = math.floor(NetworkResData:getPlayerInfo().VIT / NightmareConfig.items[1].perUseNum)
        end
    else
        if NetworkResData:getPlayerInfo().VIT < VitConfig.items[1].perUseNum * params.fightCount then
            fightCount = math.floor(NetworkResData:getPlayerInfo().VIT / VitConfig.items[1].perUseNum)
        end
    end
    fightCount = math.max(1, fightCount or 1)
    self.mCurFightCount = fightCount
    self.mSelectModelId = params.NodeModelId
    self.mSelectChapterId = params.ChapterModelId
    if self.mNightmare then
        HttpRequest("Nightmare","ConFight",{params.ChapterModelId,
            params.NodeModelId, fightCount},
            handler(self, self.responseConFight))
    else
        HttpRequest("Battle","ConFight",{params.ChapterModelId,
            params.NodeModelId, params.level, fightCount, params.consumeType},
            handler(self, self.responseConFight))
    end
    -- 保存高级扫荡的回调
    self.mSeniorSweepCallback = params.callback
end

function BattleLayer:responseConFight(response)
    LoadingWait:ends()
    if tolua.isnull(self) then return end
    if response and response.Status == 0 and response.Value then
        if not self.mNightmare and response.Value.BattleInfo then
            local hasBoss = (response.Value.BattleInfo.HasBoss == "True")
            self.mBattleDataCache:updateBossInfo(hasBoss)
        end
        ---保存触发的BOSS ID信息
        if response.Value.BossId and response.Value.BossId > 0 then
            self.mBattleDataCache:setTriggerBossId(response.Value.BossId)
        end
        -- 保存是否触发了限时商店
        if response.Value.IsTriggerTrader then
            self.mBattleDataCache:setIsTriggerTrader(response.Value.IsTriggerTrader)
        end
        --计算fightcount前 更新下nodelist的数据
        local ret, nodeList = self.mBattleDataCache:readBattleNodes(self.mSelectChapterId)
        self.mBattleNodeList = nodeList

        if self.mBattleNodeList then
            for _, v in pairs(self.mBattleNodeList) do
                if v.NodeModelId == self.mSelectModelId then
                    v.FightCount = v.FightCount + self.mCurFightCount
                    self.mBattleDataCache:udpateNodeFightCount(v.NodeModelId, v.FightCount)
                    break
                end
            end
        end
        local layer = require("Adventure.BatchRewardLayer").new(
            response.Value.BaseGetGameResourceList, handler(self, self.onBatchRewardClose))
        display.getRunningScene():addChild(layer, 128)
    end
end

--@starCount: 战斗星级
function BattleLayer:requestGetFightInfo(starLv)
    --[[
        @ 参数顺序说明:
        Int32:章节模型Id
        Int32:节点模型Id
        Byte:节点星数难度
    --]]

    BattleDataCache:setShowHand(false)
    if self.mChapter.ChapterModelId == 11 then
        local lastCount = table.maxn(self.mBattleNodeList)
        local node = self.mBattleNodeList[lastCount]
        if node.NodeModelId == self.mSelectFightNode.NodeModelId and (node.Flag == NODE_UNLOCK) then
            BattleDataCache:setShowHand(true)
        end
    end
    local isNightmare = self.mNightmare

    LoadingWait:begin(self)
    local tempFightNodeId = self.mSelectFightNode.NodeModelId
    BattleDataCache:setFightInfo({chapter = self.mChapter, nodeInfo = self.mSelectFightNode, startCount = starLv})
    HttpRequest(self.mNightmare and "Nightmare" or "Battle","GetFightInfo", {self.mChapter.ChapterModelId, tempFightNodeId, starLv},
        function(response)
            LoadingWait:ends()
            if tolua.isnull(self) then return end
            if response and response.Status == 0 and response.Value then
                local isPassed = self.mSelectFightNode.StarCount >= (isNightmare and 6 or starLv)
                local needChat = self.mSelectFightNode.StarCount == 0 and not isNightmare
                print("self.mSelectFightNode.StarCount", self.mSelectFightNode.StarCount)


                local _data, _guider
                local modelFile = string.format("ComBattle.Script.BattleScript%d", tempFightNodeId)
                local nodeCfg = (not isNightmare) and BattleNodeModel.items[tempFightNodeId] or nil
                local guideType = nodeCfg and nodeCfg.guideType or 0

                if not guideType or guideType == 0 then  -- 没有剧情
                    _data = response.Value.FightInfo
                elseif guideType == 1 then -- 全剧情
                    _data = (self.mSelectFightNode.Flag == 1) and require(modelFile) or response.Value.FightInfo
                elseif  guideType == 2 then -- 半剧情
                    _data = (self.mSelectFightNode.Flag == 1) and require(modelFile) or nil
                end
                -- 确保下战斗数据不为空
                if not _data or self.mNightmare then
                    _data = response.Value.FightInfo
                end

                local displayInfo = getBattleDisplayInfo(BattleType.eNormal, isPassed)
                local cacheRef = self.mBattleDataCache
                require("ComBattle.BattleEntry"):startBattle({
                    data = _data,
                    mapId = ConfigFunc:getBattleNodeBgList(tempFightNodeId),
                    skip = displayInfo.skip,
                    tuoguan = displayInfo.tuoguan,
                    skill = displayInfo.skill,
                    beforeBattleFunc = not isNightmare and function(layer, cb)
                        local inGuide = GuideMng:showDialogGuide(layer, GuideTriggerType.eBattleNodeOrdinalStar, tempFightNodeId, cb)
                    end or nil,
                    callback = function(result, layer)
                        local scene = cc.Director:getInstance():getRunningScene()
                        if scene then
                            local callback = cacheRef:getCallback()
                            GuideMng:showDialogGuide(scene, GuideTriggerType.eBattleNodeOrdinalEnd, tempFightNodeId, function()
                                -- 第一次通关这两个节点时需要播放动画
                                if needChat and (tempFightNodeId == 1115 or tempFightNodeId == 1217) then
                                    local params = {
                                        playPart = (tempFightNodeId == 1115) and "3" or "4",
                                        callback = function()
                                            cc.Director:getInstance():popScene()
                                            scene:addChild(require("Adventure.BattleSettleLayer").new(result, isNightmare and BattleType.eNightmare or BattleType.eNormal, callback), 255)
                                        end}
                                    if NetworkResData:moduleIsOpenInServer(ModuleSub.eCartoonSwitch) then   
                                        cc.Director:getInstance():pushScene(require("Login.CgScene").new(params))
                                    else
                                        scene:addChild(require("Adventure.BattleSettleLayer").new(result, isNightmare and BattleType.eNightmare or BattleType.eNormal, callback), 255)
                                    end
                                else
                                    scene:addChild(require("Adventure.BattleSettleLayer").new(result, isNightmare and BattleType.eNightmare or BattleType.eNormal, callback), 255)
                                end
                            end)
                        end
                    end})
            end
        end)
end

function BattleLayer:refreshNodeFightCount()
    self.mBattleSceneView:refreshItem(self.mChapter.index - 1)
end

--- 领取宝箱奖励
function BattleLayer:requestDrawBox(boxId)
    --[[
   --@参数顺序说明:
       Int32:章节模型Id
       Int32:宝箱id
    ]]
    LoadingWait:begin(self)
    HttpRequest(self.mNightmare and "Nightmare" or "Battle", "DrawBox", {self.mChapter.ChapterModelId, boxId},  handler(self, self.responseDrawBox))
end

function BattleLayer:responseDrawBox(response)
    LoadingWait:ends()
    if tolua.isnull(self) then return end
    local needCheckModuleJump = true
    if response and response.Status == 0 then
         if response.Value then
            needCheckModuleJump = false
            self.mMessageBoxLayer = require("Common.MessageBoxLayer").new({
                bgImage = "c_43.png",
                title = TR("宝箱奖励"),
                closeBtnImage = "",
                middleBtnTitle = TR("确定"),
                middleBtnCallback = function(target)
                    if tolua.isnull(self) then return end
                    -- 更新缓存信息
                    self.mBattleDataCache:updateChapterInfo(response.Value.Chapter)
                    self:updateChapterStatus(response.Value.Chapter)
                    local boxInfoList = self:haveUnReceiveBox(self.mChapter)
                    if boxInfoList and table.maxn(boxInfoList) <= 0 then
                        self:refreshListBoxStatus(self.mChapter.index)
                    end
                    if self.mMessageBoxLayer then
                        self.mMessageBoxLayer:removeFromParent()
                        self.mMessageBoxLayer = nil
                    end
                    if not tolua.isnull(self.mGuideLayer) then
                        self.mGuideLayer:removeFromParent()
                    end
                    self.mGuideLayer = nil
                    self.mNeedOpenDrawBox = false

                    self:executeGuide()
                    self:showPopWindow()
                end,
            })
            self.mParentLayer:addChild(self.mMessageBoxLayer)
            self.mMessageBoxLayer:showGetGameResoureList(response.Value.BaseGetGameResourceList, nil, nil, function()
                -- 执行该页面当前的新手引导
                self:executeGuide()
            end)
        end
    end

    if needCheckModuleJump then
        self.mNeedOpenDrawBox = false
        -- 检查是否有新功能开始，如果有显示跳转页面
        self.mModuleOpen = GuideMng:checkModuleJump(self.mParentLayer, function()
            -- 执行该页面当前的新手引导
           self:executeGuide()
       end)
       self:executeGuide()
    end
end

function BattleLayer:requestDrawRoadBox(boxId)
    --[[
   --@参数顺序说明:
       Int32:章节模型Id
       Int32:宝箱id
    ]]
    LoadingWait:begin(self)
    HttpRequest(self.mNightmare and "Nightmare" or "Battle", "DrawRoadBox", {self.mChapter.ChapterModelId, boxId},  handler(self, self.responseDrawRoadBox))
end

function BattleLayer:responseDrawRoadBox(response)
    LoadingWait:ends()
    if tolua.isnull(self) then return end
    if response and response.Status == 0 and response.Value then
        self:updateChapterStatus(response.Value.Chapter)
        -- 更新缓存
        self.mBattleDataCache:updateChapterInfo(response.Value.Chapter)

        local boxInfoList = self:haveUnReceiveBox(self.mChapter)
        if boxInfoList and table.maxn(boxInfoList) <= 0 then
            self:refreshListBoxStatus(self.mChapter.index)
        end
        self.mRoadBoxRewardLayer = require("Common.MessageBoxLayer").new({
            bgImage = "c_43.png",
            title = TR("通关奖励"),
            closeBtnImage = "",
            middleBtnTitle = TR("确定"),
            middleBtnCallback = function(target)
                if self.mRoadBoxRewardLayer then
                    self.mRoadBoxRewardLayer:removeFromParent()
                    self.mRoadBoxRewardLayer = nil
                end
                if not tolua.isnull(self.mGuideLayer) then
                    self.mGuideLayer:removeFromParent()
                end
                self.mGuideLayer = nil
                local eventId = GuideMng:getGuideEventID(GuideMng.mainGuideId)
                if eventId == 1182 then
                    self:nextStep(GuideMng.mainGuideId)
                    return
                end
                -- 检查是否有新功能开始，如果有显示跳转页面
                self.mModuleOpen = GuideMng:checkModuleJump(self.mParentLayer, function()
                    -- 执行该页面当前的新手引导
                    self:executeGuide()
                end)
            end
        })
        -- 新手引导
        local eventId = GuideMng:getGuideEventID(GuideMng.mainGuideId)
        if eventId == 1181 then -- 箭头指向节点宝箱ICON（新增）
            self:nextStep(eventId)
        end

        self.mParentLayer:addChild(self.mRoadBoxRewardLayer)
        self.mRoadBoxRewardLayer:showGetGameResoureList(response.Value.BaseGetGameResourceList)

        if self.curBtnRoadBox then
            self.curBtnRoadBox:setVisible(false)
            self.curBtnRoadBox.boxShadow:setVisible(false)
        end
        -- 需要更新下界面上领取宝箱的提示
        if self.refreshRoadBoxTip then
            for k,v in pairs(self.refreshRoadBoxTip) do
                v()
            end
        end
    end
end


-- 刷新星数宝箱的状态
function BattleLayer:updateStarBoxStatus(index)
    print("updateStarBoxStatus")
    local starBoxList = self.mBoxButtonListTotal and self.mBoxButtonListTotal[index]
    if not starBoxList then
        return
    end
    local chapter = self.mChapterList and self.mChapterList[index]
    for i = 1, table.maxn(starBoxList) do
        local btnBox = starBoxList[i]
        local isDrawn = false
        if chapter then
            if i == 1 then isDrawn = chapter.IfDrawBoxA
            elseif i == 2 then isDrawn = chapter.IfDrawBoxB
            elseif i == 3 then isDrawn = chapter.IfDrawBoxC
            end
        else
            isDrawn = btnBox.boxData and btnBox.boxData.canDraw
        end
        if isDrawn then
            btnBox.boxData.isDrawBox = true
            btnBox.boxData.canDraw = false
            btnBox:loadTextures(btnBox.boxData.imgOpend, btnBox.boxData.imgOpend)
            if btnBox.flash and not tolua.isnull(btnBox.flash)then
                btnBox.flash:removeFromParent()
            end
        end
    end
end

-- 刷新关卡节点宝箱的状态
function BattleLayer:updateRoadBoxStatus(index)
    local roadBoxList = self.mTotalRoadBoxList and self.mTotalRoadBoxList[index]
      if not roadBoxList then
        return
    end
    local chapter = self.mChapterList and self.mChapterList[index]
    for i = 1, table.maxn(roadBoxList) do
        local btnRoadBox = roadBoxList[i]
        local isDrawn = false
        if chapter then
            if i == 1 then isDrawn = (chapter.CanDrawRoadBoxA == RoadBtnStatus.eAllreadRead)
            elseif i == 2 then isDrawn = (chapter.CanDrawRoadBoxB == RoadBtnStatus.eAllreadRead)
            elseif i == 3 then isDrawn = (chapter.CanDrawRoadBoxC == RoadBtnStatus.eAllreadRead)
            end
        else
            isDrawn = btnRoadBox.canDraw
        end
        if isDrawn then
            btnRoadBox.canDraw = false
            if btnRoadBox.boxShadow and not tolua.isnull(btnRoadBox.boxShadow) then
                btnRoadBox.boxShadow:removeFromParent()
            end
            if btnRoadBox and not tolua.isnull(btnRoadBox) then
                btnRoadBox:removeFromParent()
            end
        end
    end
end

--- =============================== 新手引导相关逻辑 ============================
--- 纠正战斗模块的引导步骤
function BattleLayer:correctGuideEventId()
    if not self.executeGuideAg_ and (not self.mInDialog_) then
        performWithDelay(self, function()
            self.executeGuideAg_ = true
            -- 纠正强制引导的引导步骤
            self:correctGuideEventId()
            -- 执行该页面当前的新手引导
            self:executeGuide()
        end, 0)
    end
    local function nodeIsPassed(nodeIndex)
        if type(self.mBattleNodeList) ~= "table" or #self.mBattleNodeList == 0 then
            return false
        end
        local nodeID = nodeIndex
        local maxData = self.mBattleNodeList[#self.mBattleNodeList]
        if maxData and (maxData.NodeModelId or 0) > nodeID then
            return true
        end
        return false
    end

    local otherGuideId
    local eventId = GuideMng:getGuideEventID(GuideMng.mainGuideId)
    if (not eventId) or eventId == 0 then
        otherGuideId = GuideMng:getOtherGuideId()  -- 需要进行的非主引导
        if otherGuideId then
            eventId = GuideMng:getGuideEventID(otherGuideId)
        end
    else
        otherGuideId = GuideMng.mainGuideId
    end

    if (not eventId) or (eventId == 0) then
        return
    end

    local newEventId = eventId

    if eventId == 113   -- 箭头指向第1关
        or eventId == 10212
        or eventId == 10213
        or eventId == 1132 -- 无箭头，小精灵展示
        or eventId == 114  --  箭头指向结算界面的确定按钮
        or eventId == 115 -- 箭头指向恭喜升级的确定按钮（2级）
        or eventId == 1231 -- 箭头指向“队伍”快捷按钮，默认处于装备页面（主角）
        or eventId == 1232 -- 箭头指向武器装备位
        or eventId == 1233 -- 箭头指向获得武器后方的穿戴按钮
        or eventId == 1234 -- 箭头指向“强化”按钮
        or eventId == 1235 -- 箭头指向下方的装备“强10次”按钮
        or eventId == 1236
      then --  指头装备界面右上角的关闭按钮，返回节点选择界面
        if not nodeIsPassed(1111) then
            newEventId = 10212
        end
    elseif eventId == 7609 then
        if not nodeIsPassed(1114) then
            -- 如果第三关没有通过
            newEventId = 7608
        else
            newEventId = 7610
        end
    elseif eventId == 7611
        or eventId == 7612
      then
        if not nodeIsPassed(1115) then
            -- 如果第三关没有通过
            newEventId = 7610
        else
            newEventId = 7613
        end
    elseif eventId == 7613
        or eventId == 7614
      then
        if not nodeIsPassed(1211) then
            -- 如果第三关没有通过
            newEventId = 7613
        else
            newEventId = 7615
        end
    elseif eventId == 7615
        or eventId == 7616
      then
        if not nodeIsPassed(1212) then
            -- 如果第三关没有通过
            newEventId = 7615
        else
            newEventId = 0
        end
    elseif eventId == 11865
        or eventId == 11866
      then
        if not nodeIsPassed(1213) then
            -- 如果第三关没有通过
            newEventId = 11865
        else
            newEventId = 11867
        end
    elseif eventId == 11867
        or eventId == 11868
      then
        if not nodeIsPassed(1214) then
            -- 如果第三关没有通过
            newEventId = 11867
        else
            newEventId = 11868
        end
    elseif eventId == 1626
        or eventId == 16261
      then
        if not nodeIsPassed(1215) then
            -- 如果第三关没有通过
            newEventId = 1626
        else
            newEventId = 16262
        end
    elseif eventId == 16262
        or eventId == 16263
      then
        if not nodeIsPassed(1216) then
            -- 如果第三关没有通过
            newEventId = 16262
        else
            newEventId = 16264
        end
    elseif eventId == 16264
        or eventId == 16265
      then
        if not nodeIsPassed(1217) then
            -- 如果第三关没有通过
            newEventId = 16264
        else
            newEventId = 16266
        end
    elseif eventId == 16266
        or eventId == 16267
      then
        if not nodeIsPassed(1311) then
            -- 如果第三关没有通过
            newEventId = 16266
        end
    elseif eventId == 116 -- 箭头指向第2关战斗按钮
            or eventId == 1161 -- 无箭头，小精灵展示
            or eventId == 117 -- 箭头指向结算界面的确定按钮
            or eventId == 118  -- 箭头指向恭喜升级的确定按钮（3级）
            or eventId == 1181          -- 箭头指向节点宝箱ICON（新增）
            or eventId == 1182 then -- 点击宝箱界面的确定按钮（新增）
            if nodeIsPassed(1112) then
                if self.mBtnFirstRoadBox then -- 宝箱存在表示未领取
                    newEventId = 1181
                else
                    newEventId = 119
                end
            else
                newEventId = 116
            end
    elseif eventId == 1237 -- 箭头指向“队伍”快捷按钮，默认锁定在主角页面
            or eventId == 1238 -- 箭头指向头部装备位
            or eventId == 1239 -- 箭头指向获得头部装备后方的穿戴按钮
            or eventId == 1242 then -- 指头装备界面右上角的关闭按钮，返回节点选择界面
        if nodeIsPassed(1112) then
            if eventId == 1242 then
                newEventId = 119
            else
                newEventId = 1237
            end
        else
            newEventId = 116
        end
    elseif eventId == 119       -- 箭头指向第3关战斗按钮
            or eventId == 7600 then --  箭头指向结算界面的确定按钮。
        if nodeIsPassed(1113) then
            local tempCount = NetworkResData:getRedDotInfoById(ModuleSub.eEquip)
            if tempCount == 1 then
                -- 如果第三关已通过，有可合成的装备
                newEventId = 7601
            else
                -- 如果第三关已通过，但没有可合成的装备
                newEventId = 76001
            end
        else
            newEventId = 119
        end
    elseif eventId == 76001 then --  给予玩家五个白色品质项链
        if not nodeIsPassed(1113) then
            -- 如果第三关没有通过
            newEventId = 119
        end
    elseif eventId == 7601  --  箭头指向“锻造”快捷按钮，进入“合成”页面。
            or eventId == 7602  --  箭头指向“一键放入”按钮。
            or eventId == 7603  --  箭头指向“合成”按钮
            or eventId == 7604  --  箭头指向弹出的确认框中的“确定”按钮
            or eventId == 7605  --  箭头指向合成面板上的“装备”快捷按钮，进入装备页面。
            or eventId == 7606  --  箭头指向“一键装备”按钮
            or eventId == 76061 --  箭头指向“一键强化”按钮
            or eventId == 7607  then -- 箭头指向“关闭”按钮，返回战斗节点界面

        local tempCount = NetworkResData:getRedDotInfoById(ModuleSub.eEquip)
        if tempCount == 1 then
                if eventId == 7601
                    or eventId == 7602
                    or eventId == 7603 then
                newEventId = 7601
            else
                newEventId = 7608
            end
        else
            -- 如果没有可合成的装备，则跳过合成的引导的步骤
            newEventId = 7608
        end
    elseif eventId == 11862 or eventId == 1622 then
        newEventId = eventId - 1
    elseif eventId == 272 then
        if not self.mLimitthebountyBtn then
            GuideMng:addGuideOrdinal(otherGuideId)
        end
    end
    if eventId ~= newEventId then
        GuideMng:setGuideOrdinalByEventId(otherGuideId, newEventId)
    end
end

function BattleLayer:createGuideLayer(parent, eventId)
    if self.mGuideLayer then
        self.mGuideLayer:removeFromParent()
        self.mGuideLayer = nil
    end

    self.mGuideLayer = require("Guide.GuideLayer").new({
        eventID          = eventId,
        getCrystalRectCb = handler(self, self.getGuideCrystalRect),
        getClickRectCb   = handler(self, self.getClickRect),
        nextStepCb       = handler(self, self.nextStep),
        -- mute             = self.executeGuideAg_,
    })
    self.mGuideLayer:setPosition(cc.p(0, 0))
    parent:addChild(self.mGuideLayer)

    self.mBattleSceneView:setTouchEnabled(false)
end

--- 执行该页面当前的引导步骤
function BattleLayer:executeGuide()
    self.mBattleSceneView:setTouchEnabled(true)
    self.mInDialog_ = GuideMng:showDialogGuide(self:getParent(), GuideTriggerType.echapteropen, self.mChapter.ChapterModelId, function()
        self.mInDialog_ = false

        -- 获取强制引导的当前步骤的eventId
        local eventId = GuideMng:getGuideEventID(GuideMng.mainGuideId)
        if (not eventId) or eventId == 0 then
            local otherGuideId = GuideMng:getOtherGuideId()  -- 需要进行的非主引导
            if otherGuideId then
                eventId = GuideMng:getGuideEventID(otherGuideId)
            end
        end

        if self.mGuideLayer then
            self.mGuideLayer:removeFromParent()
            self.mGuideLayer = nil
        end

        if eventId == 113 -- 箭头指向第1关
            or eventId == 1181 -- 箭头指向节点宝箱ICON（新增）
            or eventId == 1182 -- 箭头指向节点宝箱ICON（新增）
            or eventId == 1231 -- 箭头指向“队伍”快捷按钮，默认处于装备页面（主角）
            or eventId == 116  -- 箭头指向第2关战斗按钮
            or eventId == 1237 -- 箭头指向“队伍”快捷按钮，默认锁定在主角页面
            or eventId == 119   -- 箭头指向第3关战斗按钮
            or eventId == 7601  -- 箭头指向“锻造”快捷按钮，进入“合成”页面。
            or eventId == 7608
            or eventId == 7610
            or eventId == 7613
            or eventId == 7615
            or eventId == 10212
            or eventId == 11865
            or eventId == 11867
            or eventId == 1626
            or eventId == 16262
            or eventId == 16264
            or eventId == 16266
          then -- 箭头指向第4关战斗按钮
            if eventId == 1182 then
                self:createGuideLayer(self.mRoadBoxRewardLayer, eventId)
            else
                self:createGuideLayer(self.mParentLayer, eventId)
            end
            return
        elseif eventId == 76001 then -- 给予玩家五个白色品质项链
            requestGetStepCountReward(GuideMng.mainGuideId, eventId, function ()
                self:correctGuideEventId()
                self:executeGuide()
            end)
        elseif eventId == 11860 or eventId == 162 then
            if tolua.isnull(GuideMng.moduelOpenLayer_) then
                GuideMng:checkModuleJump(self.mParentLayer, function()
                    self:executeGuide()
                end)
            end
        else
            --- 如果当前没有宝箱需要打开才判断其他的引导逻辑
            if not self.mNeedOpenDrawBox then
                --- 先判断是否有等级触发的新手引导
                local otherGuideId = GuideMng:getOtherGuideId()  -- 需要进行的非主引导
                if otherGuideId then
                    local eventId = GuideMng:getGuideEventID(otherGuideId)
                    if eventId == 11861  -- 箭头指向“队伍”快捷按钮，默认锁定在蓝将页面
                        or eventId == 1621  -- 箭头指向“队伍”快捷按钮
                        or eventId == 223 -- 箭头指向战斗节点界面的“白灵悟道”
                        or eventId == 272
                        or eventId == 1642
                      then -- 挂机：指向挂机按钮
                        self:createGuideLayer(self.mParentLayer, eventId)
                        return
                    end
                end
            end
        end
    end)
end

--- 获取引导的透明区域
--[[
-- 参数：
    eventId：事件ID
 ]]
function BattleLayer:getGuideCrystalRect(eventId)
    if eventId == 113 or eventId == 7613 or eventId == 10212 -- 箭头指向第1关
        or eventId == 116 or eventId == 7615 -- 箭头指向第2关战斗按钮
        or eventId == 119 or eventId == 11865  -- 箭头指向第3关战斗按钮
        or eventId == 7608 or eventId == 11867 -- 箭头指向第4关战斗按钮
        or eventId == 7610 or eventId == 1626 -- 箭头指向第4关战斗按钮
        or eventId == 16262
        or eventId == 16264
      then
        local maxData = self.mBattleNodeList and self.mBattleNodeList[#self.mBattleNodeList]
        if not maxData or not self.mNodeBtnList then return nil end
        local index = (maxData.NodeModelId or 0) % 10
        local targetBtn = self.mNodeBtnList[index] or self.mNodeBtnList[#self.mNodeBtnList]
        return getControlWorldSpaceRect(targetBtn)
    elseif eventId == 16266 then
        return {
            y = display.cy - 104 * Adapter.MinScale,
            x = 66 * Adapter.MinScale,
            height = 88 * Adapter.MinScale,
            width = 68 * Adapter.MinScale,
        }
    elseif eventId == 1231 then -- 箭头指向“队伍”快捷按钮，默认处于装备页面（主角）
        self:setEventControlExpand(true)
        return getControlWorldSpaceRect(self.mFormationBtn)
    elseif eventId == 1237 then -- 箭头指向“队伍”快捷按钮，默认锁定在主角页面
        self:setEventControlExpand(true)
        return getControlWorldSpaceRect(self.mFormationBtn)
    elseif eventId == 7601 then -- 箭头指向“锻造”快捷按钮，进入“合成”页面。
        self:setEventControlExpand(true)
        return getControlWorldSpaceRect(self.mbtnDuanZao)
    -- 非主要引导
    elseif eventId == 11861 then -- 箭头指向“队伍”快捷按钮，默认锁定在蓝将页面
        self:setEventControlExpand(true)
        return getControlWorldSpaceRect(self.mFormationBtn)
    elseif eventId == 1621 then -- 箭头指向“队伍”快捷按钮
        self:setEventControlExpand(true)
        return getControlWorldSpaceRect(self.mFormationBtn)
    elseif eventId == 223 then -- 箭头指向战斗节点界面的“白灵悟道”
        self:setEventControlExpand(true)
        return getControlWorldSpaceRect(self.mWudaoBtn)
    elseif eventId == 1642 or eventId == 274 then -- 挂机 -> 指向挂机按钮
        self:setEventControlExpand(true)
        return getControlWorldSpaceRect(self.mAutoFightButton)
    elseif eventId == 7300 and self.mMessageBoxLayer then -- 打开通关宝箱引导
        return cc.rect(0, 0, display.width, display.height)
    elseif eventId == 7400 then -- 指向下一章引导
        return cc.rect(0, 0, display.width, display.height)
    elseif eventId == 272 then
        return getControlWorldSpaceRect(self.mLimitthebountyBtn)
    end

    return cc.rect(0, 0, 0, 0)
end

--- 获取引导的点击区域
--[[
-- 参数：
    eventId：事件ID
 ]]
function BattleLayer:getClickRect(eventId)
    if eventId == 113 or eventId == 7613 or eventId == 10212 -- 箭头指向第1关
        or eventId == 116 or eventId == 7615 -- 箭头指向第2关战斗按钮
        or eventId == 119 or eventId == 11865  -- 箭头指向第3关战斗按钮
        or eventId == 7608 or eventId == 11867 -- 箭头指向第4关战斗按钮
        or eventId == 7610 or eventId == 1626 -- 箭头指向第4关战斗按钮
        or eventId == 16262
        or eventId == 16264
      then
        local maxData = self.mBattleNodeList and self.mBattleNodeList[#self.mBattleNodeList]
        if not maxData or not self.mNodeBtnList then return nil end
        local index = (maxData.NodeModelId or 0) % 10
        local targetBtn = self.mNodeBtnList[index] or self.mNodeBtnList[#self.mNodeBtnList]
        return getControlWorldSpaceRect(targetBtn)
    elseif eventId == 1181 then -- 箭头指向节点宝箱ICON（新增）
        -- mBoxButtonList
        if self.mBtnFirstRoadBox then
            return getControlWorldSpaceRect(self.mBtnFirstRoadBox)
        end
    elseif eventId == 1182 then
        local tempList = self.mRoadBoxRewardLayer.mBbtnInfoList
        local tempCount = tempList and #tempList or 0
        if tempCount > 0 then
            return getControlWorldSpaceRect(tempList[#tempList].button)
        end
    elseif eventId == 1231 then -- 箭头指向“队伍”快捷按钮，默认处于装备页面（主角）
        self:setEventControlExpand(true)
        return getControlWorldSpaceRect(self.mFormationBtn)
    elseif eventId == 1237 then -- 箭头指向“队伍”快捷按钮，默认锁定在主角页面
        self:setEventControlExpand(true)
        return getControlWorldSpaceRect(self.mFormationBtn)
    elseif eventId == 119 or eventId == 11865 then  -- 箭头指向第3关战斗按钮
        local maxData = self.mBattleNodeList and self.mBattleNodeList[#self.mBattleNodeList]
        if not maxData or not self.mNodeBtnList then return nil end
        local index = (maxData.NodeModelId or 0) % 10
        local targetBtn = self.mNodeBtnList[index] or self.mNodeBtnList[#self.mNodeBtnList]
        return getControlWorldSpaceRect(targetBtn)
    elseif eventId == 7601 then -- 箭头指向“锻造”快捷按钮，进入“合成”页面。
        self:setEventControlExpand(true)
        return getControlWorldSpaceRect(self.mbtnDuanZao)
    elseif eventId == 16266 then
        return {
            y = display.cy - 104 * Adapter.MinScale,
            x = 66 * Adapter.MinScale,
            height = 88 * Adapter.MinScale,
            width = 68 * Adapter.MinScale,
        }
    -- 非主要引导
    elseif eventId == 11861 then -- 箭头指向“队伍”快捷按钮，默认锁定在蓝将页面
        self:setEventControlExpand(true)
        return getControlWorldSpaceRect(self.mFormationBtn)
    elseif eventId == 1621 then -- 箭头指向“队伍”快捷按钮
        self:setEventControlExpand(true)
        return getControlWorldSpaceRect(self.mFormationBtn)
    elseif eventId == 223 then -- 箭头指向战斗节点界面的“白灵悟道”
        self:setEventControlExpand(true)
        return getControlWorldSpaceRect(self.mWudaoBtn)
    elseif eventId == 1642 or eventId == 274 then -- 挂机 -> 指向挂机按钮
        self:setEventControlExpand(true)
        return getControlWorldSpaceRect(self.mAutoFightButton)
    elseif eventId == 7300 and self.mMessageBoxLayer then -- 打开通关宝箱引导
        local tempList = self.mMessageBoxLayer.mBbtnInfoList
        local tempCount = tempList and #tempList or 0
        if tempCount > 0 then
            return getControlWorldSpaceRect(tempList[#tempList].button)
        end
    elseif eventId == 7400 then -- 指向下一章引导
        return getControlWorldSpaceRect(self.mListView:getItem(1))
    elseif eventId == 272 then
        return getControlWorldSpaceRect(self.mLimitthebountyBtn)
    end

    return cc.rect(0, 0, 0, 0)
end

--- 执行下一步引导
--[[
-- 参数：
    eventId：事件ID
 ]]
function BattleLayer:nextStep(eventId)
    local otherGuideId = GuideMng:getOtherGuideId()  -- 需要进行的非主引导
    if otherGuideId then
        local otherEventId = GuideMng:getGuideEventID(otherGuideId)
        if otherEventId == 11861  -- 箭头指向“队伍”快捷按钮，默认锁定在蓝将页面
            or otherEventId == 1621  -- 箭头指向“队伍”快捷按钮
            or otherEventId == 223 -- 箭头指向战斗节点界面的“白灵悟道”
            or otherEventId == 1642  -- 挂机：指向挂机按钮
            or otherEventId == 272
            or otherEventId == 273
            or otherEventId == 274 -- 挂机前从体力丹
            or otherEventId == 11865
            or otherEventId == 11867
            or otherEventId == 1626
            or otherEventId == 16262
            or otherEventId == 16264
            or otherEventId == 16266
          then
            GuideMng:addGuideOrdinal(otherGuideId)
            self:executeGuide()
            return
        end
    end
    local mainEventId = GuideMng:getGuideEventID(GuideMng.mainGuideId)
    if mainEventId and mainEventId ~= 0 and (not eventId or eventId == mainEventId) then
        GuideMng:addGuideOrdinal(GuideMng.mainGuideId)
        self:executeGuide()
    elseif self.mGuideLayer and not tolua.isnull(self.mGuideLayer) then
        self.mGuideLayer:removeFromParent()
        self.mGuideLayer = nil
        if self.mBattleSceneView and not tolua.isnull(self.mBattleSceneView) then
            self.mBattleSceneView:setTouchEnabled(true)
        end
    end
end

return BattleLayer
