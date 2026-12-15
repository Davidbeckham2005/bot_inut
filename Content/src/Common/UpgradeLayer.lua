--[[
    文件名：UpgradeLayer.lua
	描述：主角升级界面提示
	创建人：shuaixitao
	创建时间：2014.07.17
-- ]]
local scheduler = cc.Director:getInstance():getScheduler()
require("Config.ModuleSubModel")

local ModelButtonList = {
    [1] = {   -- 夺宝
        image = "c_108.png",
        position = cc.p(320, 345),
        onClickEvent = function()
            local isOpen, retInfo = NetworkResData:modulePlayerIsOpen(ModuleSub.eChallengeGrab)
            if not isOpen then
                ui.showFlashView({text = retInfo.openMessage})
                return
            end
            game.replaceScene(require("Grab.GrabTreasureScene").new(), "CCtransitionCrossFade", 0)
        end
    },
    [2] = {    --决斗
        image = "c_110.png",
        position = cc.p(485, 345),
        onClickEvent = function()
            local isOpen, retInfo = NetworkResData:modulePlayerIsOpen(ModuleSub.eChallengeArena)
            if not isOpen then
                ui.showFlashView({text = retInfo.openMessage})
                return
            end

            game.replaceScene(require("Challenge.ArenaPVP.ArenaHomeScene").new(
                function(aLayer)
                    game.replaceRootScene(require("Home.HomeScene").new(), "CCtransitionCrossFade", 0)
                end
            ), "CCtransitionCrossFade", 0)
        end
    },
    [3] = {  -- 斗武大会
        image = "c_120.png",
        position = cc.p(650, 345),
        onClickEvent = function()
            ShowSubModule({subModuleId = ModuleSub.eChallengeWrestle,
                createOnly = true,
                callBack = function()
                    game.replaceRootScene(require("Home.HomeScene").new(), "CCtransitionCrossFade", 0)
                    return true
                end}
            )
        end
    },
    [4] = {
        image = "c_182.png",
        position = cc.p(815, 345),
        onClickEvent = function()
            scene = ShowSubModule({subModuleId = ModuleSub.ePracticeExplore,
                createOnly = true,
                callBack = function()
                    game.replaceRootScene(require("Home.HomeScene").new(), "CCtransitionCrossFade", 0)
                    return true
                end}
            )
            game.replaceScene(require("Practice.XunYuScene").new(), "CCtransitionCrossFade", 0.15)
        end

    }
}

local UpgradeLayer = class("UpgradeLayer", function()
    local layer = CCLayerExtend.extend(require("Common.ModalColorLayer").new({
--        color4B = cc.c4b(0, 0, 0, 180),
        bgImage = "zdjs_5.png",
        useBgAsParent = true,
        closeBtnImage = "",
    }))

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

function UpgradeLayer:ctor(info, callback)

    self.mModelList = {}
    self.mParentSize = self.mBgSprite:getContentSize()
    self.mCenterPos = cc.p(self.mParentSize.width / 2, self.mParentSize.height / 2)
    self.mBgSprite:setPosition(Adapter.AutoPos(self.mCenterPos.x,  320))

    self.mParentLayer = self.mBgSprite
    self.mPlayerInfo = NetworkResData:getPlayerInfo()
    self.mUpdateLvInfo = info

    local oldLvBkg = cc.Sprite:create("zdjs_11.png")
    oldLvBkg:setPosition(cc.p(375, 535))
    self.mParentLayer:addChild(oldLvBkg)

    local oldSTABkg = cc.Sprite:create("zdjs_11.png")
    oldSTABkg:setPosition(cc.p(395, 500))
    self.mParentLayer:addChild(oldSTABkg)

    -- 寻玉次数背景
    local oldXunYuBkg = cc.Sprite:create("zdjs_11.png")
    oldXunYuBkg:setPosition(cc.p(405, 465))
    self.mParentLayer:addChild(oldXunYuBkg)

    local arrowsSprite = cc.Sprite:create("c_32.png")
    arrowsSprite:setPosition(cc.p(self.mCenterPos.x, 510))
    self.mParentLayer:addChild(arrowsSprite)

    local newLvBkg = cc.Sprite:create("zdjs_11.png")
    newLvBkg:setPosition(cc.p(765, 535))
    self.mParentLayer:addChild(newLvBkg)

    local newSTABkg = cc.Sprite:create("zdjs_11.png")
    newSTABkg:setPosition(cc.p(745, 500))
    self.mParentLayer:addChild(newSTABkg)

    -- 寻玉次数背景
    local newXunYuBkg = cc.Sprite:create("zdjs_11.png")
    newXunYuBkg:setPosition(cc.p(735, 465))
    self.mParentLayer:addChild(newXunYuBkg)

    local oldLvLabel = ui.newLabel({
        text = string.format(TR("等级: {ffffff}%d"), tonumber(info and info.oldLv) or 0),
        x = 227 / 2,
        y = 11,
        font = _FONT_TITLE,
        size = 21,
        align = ui.TEXT_ALIGN_LEFT,
        valign = ui.TEXT_ALIGN_CENTER,
        color = cc.c3b(0xf4,0xef,0x55),
        outlineColor = ColorList.ccOutline,
    })
    oldLvBkg:addChild(oldLvLabel)

    local oldSTALabel = ui.newLabel({
        text = string.format(TR("耐力: {ffffff}%d"), tonumber(info and info.oldMaxSTA) or 0),
        x = 227 / 2,
        y = 11,
        font = _FONT_TITLE,
        size = 21,
        align = ui.TEXT_ALIGN_LEFT,
        valign = ui.TEXT_ALIGN_CENTER,
        color = cc.c3b(0xf4,0xef,0x55),
        outlineColor = ColorList.ccOutline,
    })
    oldSTABkg:addChild(oldSTALabel)

    local oldXunYuLabel = ui.newLabel({
        text = string.format(TR("寻玉次数: {ffffff}%d"), tonumber(info and info.oldXYCurCount) or 0),
        x = 227 / 2,
        y = 11,
        font = _FONT_TITLE,
        size = 21,
        align = ui.TEXT_ALIGN_LEFT,
        valign = ui.TEXT_ALIGN_CENTER,
        color = cc.c3b(0xf4,0xef,0x55),
        outlineColor = ColorList.ccOutline,
    })
    oldXunYuBkg:addChild(oldXunYuLabel)


    self.mNewLvLabel = ui.newLabel({
        text = string.format(TR("等级: {06FF00}%d"), tonumber(info and info.newLv) or 0),
        x = 227 / 2,
        y = 11,
        font = _FONT_TITLE,
        size = 21,
        align = ui.TEXT_ALIGN_LEFT,
        valign = ui.TEXT_ALIGN_CENTER,
        color =  cc.c3b(0xf4,0xef,0x55),
        outlineColor = ColorList.ccOutline,
    })
    newLvBkg:addChild(self.mNewLvLabel)

    local oldSTALabel = ui.newLabel({
        text = string.format(TR("耐力: {06FF00}%d"), tonumber(info and info.newMaxSTA) or 0),
        x = 227 / 2,
        y = 11,
        font = _FONT_TITLE,
        size = 21,
        align = ui.TEXT_ALIGN_LEFT,
        valign = ui.TEXT_ALIGN_CENTER,
        color = cc.c3b(0xf4,0xef,0x55),
        outlineColor = ColorList.ccOutline,
    })
    newSTABkg:addChild(oldSTALabel)

    local newXunYuLabel = ui.newLabel({
        text = string.format(TR("寻玉次数: {06FF00}%d"), tonumber(info and info.newXYCurCount) or 0),
        x = 227 / 2,
        y = 11,
        font = _FONT_TITLE,
        size = 21,
        align = ui.TEXT_ALIGN_LEFT,
        valign = ui.TEXT_ALIGN_CENTER,
        color = cc.c3b(0xf4,0xef,0x55),
        outlineColor = ColorList.ccOutline,
    })
    newXunYuBkg:addChild(newXunYuLabel)

    self.mOpenHintLabel = ui.newLabel({
        text = "",
        x = self.mCenterPos.x,
        y = 280,
        size = 28,
        align = ui.TEXT_ALIGN_CENTER,
        valign = ui.TEXT_ALIGN_CENTER,
        color = ColorList.ccGreen, --cc.c3b(0x51,0xc7,0xb7),
        needShadow = true,
    })
    self.mParentLayer:addChild(self.mOpenHintLabel)

    if NetworkResData:getPlayerInfo().Lv > 10 then
        for i = 1, table.maxn(ModelButtonList) do
           local btnInfo = ModelButtonList[i]
           local button = ui.newButton({
                normalImage = btnInfo.image,
                position = btnInfo.position,
                clickAction = btnInfo.onClickEvent,
            })
            self.mParentLayer:addChild(button)
        end
    end

    self.mcCloseBtn = ui.newButton({
        normalImage = "c_7.png",
        position = cc.p(self.mCenterPos.x, 240),
        text = TR("确定"),
        fontSize = 28,
        textColor = ColorList.ccWhite,
        outlineColor = ColorList.ccOutline,
        clickAction = function()
            --- 新手引导逻辑
            local eventId = GuideMng:getGuideEventID(GuideMng.mainGuideId)
            if eventId == 115  -- 箭头指向恭喜升级的确定按钮（2级）
                or eventId == 118
                or eventId == 7612
              then -- 箭头指向恭喜升级的确定按钮（3级）
                self:nextStep(eventId)
            end
            --- 新手引导逻辑结束
            if callback then
                 callback()
            end
            self:removeFromParent()
        end
    })
    self.mcCloseBtn:setVisible(false)
    self.mParentLayer:addChild(self.mcCloseBtn)
    -- 执行该页面当前的新手引导
   	self:executeGuide()
end


function UpgradeLayer:onEnterTransitionFinish()
    print("UpgradeLayer:onEnterTransitionFinish")
    -- Clamp vertical beam effect (raw skeleton is 500x1154 with tall 748-814px pillars)
    -- and place behind stat rows so it frames the level-up popup cleanly instead of stretching across the screen.
    local effect2 = ui.newEffect({
        parent = self.mParentLayer,
        effectName = "effect_ui_zhujuedengjitisheng",
        position = cc.p(self.mCenterPos.x, 340),
        scale = 0.5,
        loop = false,
        endRelease = true,
        startListener = function()
            if self.mGuideLayer then
                self.mGuideLayer:setVisible(false)
            end
            playEffect("sound_js_shengji.mp3")
        end
    })
    if effect2 and not (tolua and tolua.isnull and tolua.isnull(effect2)) then
        effect2:setLocalZOrder(-1)
        effect2:setScaleX(0.65)
        effect2:setScaleY(0.38)
        effect2:runAction(cc.Sequence:create(
            cc.DelayTime:create(1.8),
            cc.CallFunc:create(function()
                if effect2 and not (tolua and tolua.isnull and tolua.isnull(effect2)) then
                    effect2:removeFromParent()
                end
            end)
        ))
    end

    local function revealConfirmAndGuide()
        if self.mGuideLayer and not (tolua and tolua.isnull and tolua.isnull(self.mGuideLayer)) then
            local needSound
            local otherGuideId = GuideMng:getOtherGuideId()  -- 需要进行的非主引导
            if otherGuideId then
                local eventId = GuideMng:getGuideEventID(otherGuideId)
                local tempEvent = GuideEventModel.items[eventId]
                if tempEvent and tempEvent.eventTypeEnum == GuideEventType.eGoto then
                    needSound = false
                end
            end
            self.mGuideLayer:setVisible(true, needSound)
        end

        if self.mcCloseBtn and not (tolua and tolua.isnull and tolua.isnull(self.mcCloseBtn)) then
            self.mcCloseBtn:setVisible(true)
        end
    end

    local onScheduler = function()
        ui.newEffect({
            parent = self.mParentLayer,
            effectName = "effect_ui_gongxishengji",
            position = cc.p(self.mCenterPos.x, 600),
            scale = 0.85,
            loop = false,
            endRelease = false,
            endListener = revealConfirmAndGuide,
        })
        if self.mScheduleHandle then
            scheduler:unscheduleScriptEntry(self.mScheduleHandle)
            self.mScheduleHandle = nil
        end
        -- Safety fallback so Confirm button always appears even if Spine endListener is skipped.
        self:runAction(cc.Sequence:create(
            cc.DelayTime:create(1.2),
            cc.CallFunc:create(revealConfirmAndGuide)
        ))
    end
    --- 延迟0.4秒后显示文字
    self.mScheduleHandle = scheduler:scheduleScriptFunc(onScheduler, 0.4, false)
end

function UpgradeLayer:onExit()
    print("UpgradeLayer:onExit")
    if self.mScheduleHandle then
        scheduler:unscheduleScriptEntry(self.mScheduleHandle)
        self.mScheduleHandle = nil
    end
end

function UpgradeLayer:createCardsView()

    if self.mCurrentLv then
        self.mOpenHintLabel:setString(string.format(TR("升到%d级，将开放以下功能"), self.mCurrentLv))
    else
        self.mOpenHintLabel:setVisible(false)
        return
    end
    self.mListView = ccui.ListView:create()
    -- set list view ex direction
    self.mListView:setDirection(ccui.ScrollViewDir.horizontal)
    self.mListView:setBounceEnabled(true)
    self.mListView:setContentSize(cc.size(360, 130))
    self.mListView:setPosition(cc.p(390, 145))
    self.mParentLayer:addChild(self.mListView)
    self.mListView:setItemsMargin(2)

    for i = 1, table.maxn(self.mModelList) do
        local data = self.mModelList[i]
        local lvItem = ccui.Layout:create()
        lvItem:setContentSize(cc.size(120, 100))

        local sprite = cc.Sprite:create(string.format("%s.png", data.pic))
        if not sprite then
            local sprite = cc.Sprite:create(string.format("%s.jpg", data.pic))
        end
        if sprite then
            sprite:setPosition(cc.p(65, 43))
            lvItem:addChild(sprite)
        else
            print("UpgradeLayer:createCardsView not found module id:", data.pic)
        end
        self.mListView:pushBackCustomItem(lvItem)
    end
end

function UpgradeLayer:initModelList()
    require("Config.PlayerLvRelation")
    local findOpenModel = function(lv)
        local modelList = {}
        for _, v in pairs(ModuleSubModel.items) do
            if v.openLv == lv then
                if v.pic and v.pic ~= "" then
                    table.insert(modelList, v)
                end
            end
        end
        if table.maxn(modelList) > 0 then
            return clone(modelList)
        end
        return {}
    end

    for lv = self.mUpdateLvInfo.newLv, PlayerLvRelation.items_count do
        self.mModelList = findOpenModel(lv)
        if table.maxn(self.mModelList) > 0 then
            self.mCurrentLv = lv
            return
        end
    end
end

-- =============================== 新手引导相关逻辑 ============================
--- 执行该页面当前的引导步骤
function UpgradeLayer:executeGuide()
    -- 创建引导遮罩页面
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
    if eventId == 115  -- 箭头指向恭喜升级的确定按钮（2级）
        or eventId == 118
        or eventId == 7612
      then -- 箭头指向恭喜升级的确定按钮（3级）
        createGuideLayer(eventId)
        return
    else
        local otherGuideId = GuideMng:getOtherGuideId()  -- 需要进行的非主引导
        print("UpgradeLayer:executeGuide otherGuideId", otherGuideId)
        if otherGuideId then
            local eventId = GuideMng:getGuideEventID(otherGuideId)
            local tempEvent = GuideEventModel.items[eventId]
            print("UpgradeLayer:executeGuide eventId", eventId)
            if tempEvent and tempEvent.eventTypeEnum == GuideEventType.eGoto then
                createGuideLayer(eventId)
                return
            end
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
function UpgradeLayer:getGuideCrystalRect(eventId)
    if eventId == 115  -- 箭头指向恭喜升级的确定按钮（2级）
        or eventId == 118 -- 箭头指向恭喜升级的确定按钮（3级）
        or eventId == 7612
      then
        return cc.rect(0, 0, display.width, display.height)
    else
        local tempEvent = GuideEventModel.items[eventId]
        if tempEvent and tempEvent.eventTypeEnum == GuideEventType.eGoto then
            return cc.rect(0, 0, display.width, display.height)
        end
    end

    return cc.rect(0, 0, 0, 0)
end

--- 获取引导的点击区域
--[[
-- 参数：
    eventId：事件ID
 ]]
function UpgradeLayer:getClickRect(eventId)
    if eventId == 115  -- 箭头指向恭喜升级的确定按钮（2级）
        or eventId == 118 -- 箭头指向恭喜升级的确定按钮（3级）
        or eventId == 7612
      then
        return getControlWorldSpaceRect(self.mcCloseBtn)
    else
        local tempEvent = GuideEventModel.items[eventId]
        if tempEvent and tempEvent.eventTypeEnum == GuideEventType.eGoto then
            return getControlWorldSpaceRect(self.mcCloseBtn)
        end
    end

    return cc.rect(0, 0, 0, 0)
end

--- 执行下一步引导
--[[
-- 参数：
    eventId：事件ID
 ]]
function UpgradeLayer:nextStep(eventId)
    if eventId == 115  -- 箭头指向恭喜升级的确定按钮（2级）
        or eventId == 118
        or eventId == 7612
      then -- 箭头指向恭喜升级的确定按钮（3级）
        GuideMng:addGuideOrdinal(GuideMng.mainGuideId)
    else
        -- Todo
    end
    self:executeGuide()
end

return UpgradeLayer
