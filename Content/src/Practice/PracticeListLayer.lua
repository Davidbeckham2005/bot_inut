--[[
    文件名：PracticeListLayer
	描述：修炼导航列表页面
	创建人：liaoyuangang
	创建时间：2014.09.17
-- ]]


--[[
-- 从ModalColorLayer继承
-- 参数
    onCloseCallback: 关闭该窗体时通知调用者的回调函数
--]]
local ROW_COUNT = 3

local PracticeListLayer = class("PracticeListLayer", function(onCloseCallback)
    return require("Common.ModalColorLayer").new({
--        color4B = cc.c4b(0, 0, 0, 180),
        bgImage = "c_37.png",
        title = TR("修炼"),
        closeBtnImage = "c_15.png",
        onCloseCallback = function(self)
            if self.onCloseCallback then
                self.onCloseCallback(self)
            else
                self:removeFromParent()
            end
        end,
        isEnterAction = true,
        enterActionFunc = function(self)
            self:executeGuide()
        end,
    })
end)

local sharedDirector = cc.Director:getInstance()
local shareTextureCache = cc.Director:getInstance():getTextureCache()

--[[
-- 参数
    onCloseCallback: 关闭该窗体时通知调用者的回调函数
--]]
function PracticeListLayer:ctor(onCloseCallback)
    self.onCloseCallback = onCloseCallback  -- 关闭该窗体时通知调用者的回调函数
    -- 模块入口按钮列表，其中的每项为：[moduleId] = button
    self.mModuleButtonList = {}

    -- 重新设置基类中控件的位置
    if self.mTitleSprite then
        self.mTitleSprite:setAnchorPoint(cc.p(0.5, 0.5))
        self.mTitleSprite:setPosition(cc.p(self.mBgSize.width / 2, self.mBgSize.height * 0.86))
    end
    if self.mTitleLabel then
        --
        local tempSprite = cc.Sprite:create("c_20.png")
        tempSprite:setPosition(cc.p(self.mBgSize.width / 2, self.mBgSize.height * 0.84))
        self.mBgSprite:addChild(tempSprite)

        self.mTitleLabel:setAnchorPoint(cc.p(0.5, 0.5))
        self.mTitleLabel:setPosition(cc.p(self.mBgSize.width / 2, self.mBgSize.height * 0.86))
        self.mTitleLabel:setColor(ColorList.ccWhite)
    end
    if self.mCloseButton then
        self.mCloseButton:setPosition(cc.p(self.mBgSize.width * 0.92, self.mBgSize.height * 0.9))
    end

    --纪录itemList
    self.mItemList ={}

    --
    self:createTableView()

    -- 执行该页面打新手引导
--    self:executeGuide()
end

-- 创建活动大厅列表的tableview
function PracticeListLayer:createTableView()
    self.mWrestleSingupStatus = false
    require("Config.XxbzConfig")
    -- 列表中的条目信息
    local listItemInfo = {
        {   -- 白灵悟道（点星）
            normalImage = "xx_6.png",
            title = TR("白灵悟道"),
            intro = TR("通过冒险获得的星星增加属性"),
            muduleId = ModuleSub.ePracticeLightenStar,
            clickAction = function()
                print("点击白灵悟道按钮")
                if not NetworkResData:moduleIsOpenInServer(ModuleSub.ePracticeLightenStar) then
                    ui.showFlashView({parent = self, text = TR("暂时未开放"),})
                    return
                end

                --需要判定开放等级
                local isOpen, retInfo = NetworkResData:modulePlayerIsOpen(ModuleSub.ePracticeLightenStar)
                if not isOpen then
                    ui.showFlashView({parent = self, text = retInfo.openMessage})
                    return
                end
                --- 新手引导逻辑
--                local otherGuideId = GuideMng:getOtherGuideId()
--                if otherGuideId then
--                    local eventId = GuideMng:getGuideEventID(otherGuideId)  -- 需要进行的非主引导
--                    if eventId == 223 then -- 箭头指向“鸣动之釜”
--                        self:nextStep(eventId, otherGuideId)
--                    end
--                end
                --- 新手引导逻辑结束

                --cc.Director:getInstance():pushScene(require("Practice/LightenStarScene").new())
                game.replaceScene(require("Practice.LightenStarScene").new(), "CCtransitionCrossFade", 0.15)
            end,
        },
        {   -- 四魂神龛()
            normalImage = "xx_7.png",
            title = TR("四魂神龛"),
            intro = TR("通过消耗灵魄增加属性"),
            muduleId = ModuleSub.ePracticeShrine,
            clickAction = function()
                print("点击按下四魂神龛按钮")
                -- 判断服务器是否已开启了该模块
                if not NetworkResData:moduleIsOpenInServer(ModuleSub.ePracticeShrine) then
                    ui.showFlashView({parent = self, text = TR("暂时未开放"),})
                    return
                end

                local isOpen, retInfo = NetworkResData:modulePlayerIsOpen(ModuleSub.ePracticeShrine)
                if not isOpen then
                    ui.showFlashView({parent = self, text = retInfo.openMessage})
                    return
                end
                --- 新手引导逻辑
                local otherGuideId = GuideMng:getOtherGuideId()
                if otherGuideId then
                    local eventId = GuideMng:getGuideEventID(otherGuideId)  -- 需要进行的非主引导
                    if eventId == 219 then -- 箭头指向“四魂神龛”。
                        self:nextStep(eventId, otherGuideId)
                    end
                end
                --- 新手引导逻辑结束

                game.replaceScene(require("Practice.ShrineScene").new(), "CCtransitionCrossFade", 0.15)
            end,
        },
        {   -- 寻玉之愿
            normalImage = "xx_5.png",
            title = TR("许愿"),
            intro = TR("可获得珍贵道具和项链碎片"),
            muduleId = ModuleSub.ePracticeKiss,
            clickAction = function()
                print("点击许愿按钮")
                -- 判断服务器是否已开启了该模块
                if not NetworkResData:moduleIsOpenInServer(ModuleSub.ePracticeKiss) then
                    ui.showFlashView({parent = self, text = TR("暂时未开放"),})
                    return
                end

                local isOpen, retInfo = NetworkResData:modulePlayerIsOpen(ModuleSub.ePracticeKiss)
                if not isOpen then
                    ui.showFlashView({parent = self, text = retInfo.openMessage,})
                    return
                end

                --- 新手引导逻辑
                local otherGuideId = GuideMng:getOtherGuideId()
                if otherGuideId then
                    local eventId = GuideMng:getGuideEventID(otherGuideId)  -- 需要进行的非主引导
                    if eventId == 237 then -- 箭头指向寻玉之愿按钮
                        self:nextStep(eventId, otherGuideId)
                    end
                end
                --- 新手引导逻辑结束

                --
                game.replaceScene(require("Practice.GoddessKissScene").new(), "CCtransitionCrossFade", 0.15)
            end,
        },
        -- {   -- 领地征讨
        --     normalImage = "xx_9.png",
        --     title = TR("领地征讨"),
        --     intro = TR("产出人物碎片，大量珍稀资源"),
        --     muduleId = ModuleSub.eCrusade,
        --     clickAction = function()
        --         --- 新手引导逻辑
        --         local otherGuideId = GuideMng:getOtherGuideId()
        --         if otherGuideId then
        --             local eventId = GuideMng:getGuideEventID(otherGuideId)  -- 需要进行的非主引导
        --             if eventId == 263 then -- 箭头指向领地征讨按钮
        --                 self:nextStep(eventId, otherGuideId)
        --             end
        --         end
        --         --- 新手引导逻辑结束


        --         if not NetworkResData:moduleIsOpenInServer(ModuleSub.eCrusade) then
        --             ui.showFlashView({parent = self, text = TR("暂时未开放"),})
        --             return
        --         end

        --         local isOpen, retInfo = NetworkResData:modulePlayerIsOpen(ModuleSub.eCrusade)
        --         if not isOpen then
        --             ui.showFlashView({parent = self, text = retInfo.openMessage,})
        --             return
        --         end
        --         game.replaceScene(require("Territory.TerritoryMapScene").new({}), "CCtransitionCrossFade", 0.15)
        --     end,
        -- },
        {   -- 组队副本
            normalImage = "xx_8.png",
            title = TR("组队副本"),
            intro = TR("获得各种等级灵石"),
            muduleId = ModuleSub.eTeambattle,
            clickAction = function()
                --- 新手引导逻辑
                local otherGuideId = GuideMng:getOtherGuideId()
                if otherGuideId then
                    local eventId = GuideMng:getGuideEventID(otherGuideId)  -- 需要进行的非主引导
                    if eventId == 263 then -- 箭头指向领地征讨按钮
                        self:nextStep(eventId, otherGuideId)
                    end
                end
                --- 新手引导逻辑结束

            -- 判断服务器是否已开启了该模块
                if not NetworkResData:moduleIsOpenInServer(ModuleSub.eTeambattle) then
                    ui.showFlashView({parent = self, text = TR("暂时未开放"),})
                    return
                end

                local isOpen, retInfo = NetworkResData:modulePlayerIsOpen(ModuleSub.eTeambattle)
                if not isOpen then
                    ui.showFlashView({parent = self, text = retInfo.openMessage,})
                    return
                end
                game.replaceScene(require("InstanceZones.InstanceNewMainScene").new(), "CCtransitionCrossFade", 0.15)
            end,
        },
        {   -- 神秘宝藏
            normalImage = "xx_10.png",
            title = TR("神秘宝藏"),
            intro = TR("获取突破石，金币，魂晶，勾玉，妖灵经验"),
--            timeIntro = string.format("活动时间: %s ~ %s",floatDayTimeToStr(XxbzConfig.items[1].copyBeginTime),formatTime(math.ceil(XxbzConfig.items[1].copyEndTime * 24 * 60 * 60) - 1)),
            muduleId = ModuleSub.eXXBZ,
            clickAction = function()
                --- 新手引导逻辑
                local otherGuideId = GuideMng:getOtherGuideId()
                if otherGuideId then
                    local eventId = GuideMng:getGuideEventID(otherGuideId)  -- 需要进行的非主引导
                    if eventId == 283 then -- 箭头指向神秘宝藏按钮
                        self:nextStep(eventId, otherGuideId)
                    end
                end
                --- 新手引导逻辑结束

                local isOpen, retInfo = NetworkResData:modulePlayerIsOpen(ModuleSub.eXXBZ)
                if not isOpen then
                    ui.showFlashView({parent = self, text = retInfo.openMessage,})
                    return
                end
                game.replaceScene(require("Practice.TimedTreasure").new(), "CCtransitionCrossFade", 0.15)
            end,
        },
    }

    local isOpen = NetworkResData:moduleIsOpenInServer(ModuleSub.eTeamhunt)
    if isOpen then
        table.insert(listItemInfo,{   
        --组队狩猎
            normalImage = "xx_11.png",
            title       = TR("组队狩猎"),
            intro       = TR("可获得宠物"),
            muduleId    = ModuleSub.eTeamhunt,
            clickAction = function()
                local isOpen, retInfo = NetworkResData:modulePlayerIsOpen(ModuleSub.eTeamhunt)
                if not isOpen then
                    ui.showFlashView({parent = self, text = retInfo.openMessage,})
                    return
                end
                game.replaceScene(require("Pet.PetTeamHuntScene").new())  
           end,
        })
    else
        table.insert(listItemInfo,{   -- 宠物熔岩
            normalImage = "xx_1.png",
            title       = TR("敬请期待..."),
            intro       = TR(""),
            muduleId    = ModuleSub.eTeamhunt,
            clickAction = function()
           end,
        })
    end

    -- 更具开放等级自动排序
    table.sort(listItemInfo, function(item1, item2)
        local openLv1 = ModuleSubModel.items[item1.muduleId or -1] and ModuleSubModel.items[item1.muduleId or -1].openLv or 1000
        local openLv2 = ModuleSubModel.items[item2.muduleId or -1] and ModuleSubModel.items[item2.muduleId or -1].openLv or 1000
        return openLv1 < openLv2
    end)

    local listSize = cc.size(self.mBgSize.width * 0.83, self.mBgSize.height * 0.7)
    local itemBgSize = ui.getImageSize("xx_1.png")
    self.mListCellSize = cc.size((itemBgSize.width + 6) * ROW_COUNT, itemBgSize.height + 6)

    self.mListView = ccui.ListView:create()
    self.mListView:setDirection(ccui.ScrollViewDir.vertical)
    self.mListView:setBounceEnabled(true)
    self.mListView:setContentSize(listSize)
    self.mListView:setPosition(cc.p(self.mBgSize.width * 0.08, self.mBgSize.height * 0.1))
    self.mBgSprite:addChild(self.mListView)

    local cellCount = math.ceil(table.maxn(listItemInfo) / ROW_COUNT)
    for cellIndex = 1, cellCount do
        local tempLvItem = ccui.Layout:create()
        tempLvItem:setCascadeOpacityEnabled(true)
        tempLvItem:setContentSize(self.mListCellSize)


        local tempNode = cc.Node:create()
        tempNode:setCascadeOpacityEnabled(true)
        tempNode:setPosition(cc.p(0, 0))
        tempLvItem:addChild(tempNode)


        for i = 1, ROW_COUNT do
            local index = ROW_COUNT * (cellIndex - 1) + i
            local itemInfo = listItemInfo[index]

            itemInfo.position = cc.p((self.mListCellSize.width / 3) * (2 * i - 1) / 2, self.mListCellSize.height / 2)
            local pButton = ui.newButton(itemInfo)
            tempNode:addChild(pButton)
            pButton:setCascadeOpacityEnabled(true)
            table.insert(self.mItemList, pButton)

            -- 创建泡泡
            if itemInfo.muduleId then
                self.mModuleButtonList[itemInfo.muduleId] = pButton

                -- 小红点逻辑
                local function dealRedDotVisible(redDotSprite)
                    local isOpen = NetworkResData:modulePlayerIsOpen(itemInfo.muduleId)
                    if not isOpen then
                        redDotSprite:setVisible(false)
                        return
                    end

                    local redDotData = NetworkResData:getRedDotInfoById(itemInfo.muduleId)
                    redDotSprite:setVisible(redDotData == 1)
                end
                local tempSprite = ui.createBubble({position = cc.p( 30, itemBgSize.height - 30)})
                pButton:addChild(tempSprite)
                local eventNames = {EventsName.eRedDotPrefix .. tostring(itemInfo.muduleId) }
                Notification:registerAutoObserver(tempSprite, dealRedDotVisible, eventNames)
                dealRedDotVisible(tempSprite)
            end

            -- 名称
            local tempLabel = ui.newLabel({
                text        = itemInfo.title,
                font        = _FONT_TITLE,
                size        = 30,
                align       = ui.TEXT_ALIGN_CENTER,
                valign      = ui.TEXT_ALIGN_CENTER,
                color       = ColorList.ccGold,
                needOutLine = true,                  -- 是否需要描边
            })
            tempLabel:setPosition(cc.p(itemBgSize.width / 2, itemBgSize.height * 0.55))
            pButton:addChild(tempLabel)

            --
            if itemInfo.intro then
                local introLabel = ui.newLabel({
                    text        = itemInfo.intro,
                    font        = _FONT_PANGWA,
                    size        = 20,
                    align       = ui.TEXT_ALIGN_LEFT,
                    valign      = ui.TEXT_ALIGN_TOP,
                    color       = ColorList.ccWhite,
                    needOutLine = true,                  -- 是否需要阴影
                    dimensions  = cc.size(itemBgSize.width * 0.8, 100)
                })
                introLabel:setPosition(cc.p(itemBgSize.width / 2, itemBgSize.height * 0.3))
                pButton:addChild(introLabel)
            end

            -- 如果未开启，标记开启等级
            if itemInfo.muduleId and NetworkResData:moduleIsOpenInServer(itemInfo.muduleId) then
                local isOpen, retInfo = NetworkResData:modulePlayerIsOpen(itemInfo.muduleId)
                if not isOpen then
                    local tempLabel = ui.newLabel({
                        text        = string.format(TR("%d级开启"), retInfo.openLv),
                        font        = _FONT_PANGWA,
                        size        = 20,
                        align       = ui.TEXT_ALIGN_CENTER,
                        valign      = ui.TEXT_ALIGN_CENTER,
                        color       = ColorList.ccGold,
                        needOutLine = true,                  -- 是否需要阴影
                    })
                    tempLabel:setPosition(cc.p(itemBgSize.width / 2, itemBgSize.height * 0.12))
                    pButton:addChild(tempLabel)
                end
            end

            -- 创建开启时间
            if itemInfo.timeIntro then
                local tempLabel = ui.newLabel({
                    text        = itemInfo.timeIntro,
                    font        = _FONT_PANGWA,
                    size        = 20,
                    align       = ui.TEXT_ALIGN_CENTER,
                    valign      = ui.TEXT_ALIGN_CENTER,
                    color       = ColorList.ccWhite,
                    needOutLine = true,                  -- 是否需要阴影
                })
                tempLabel:setPosition(cc.p(itemBgSize.width / 2, itemBgSize.height * 0.8))
                pButton:addChild(tempLabel)
            end
        end

        self.mListView:pushBackCustomItem(tempLvItem)
    end
    self.mListView:setItemsMargin(6)
    self.mListView:setTouchEnabled(false)

   for i ,v in pairs(self.mItemList) do
       local x,y = v:getPosition()
       if i<=3 then
           v:setPosition(cc.p(-150, y))
       else
           v:setPosition(cc.p(1100, y))
       end
       v:setOpacity(0)
       local moveTime = i<=3 and 0.3 + 0.05 * i or 0.3 + 0.05 * (i -3)
       v:runAction(cc.Sequence:create(cc.DelayTime:create( math.floor( (i-1) /3 ) * 0.2), cc.Spawn:create({
           cc.MoveTo:create(moveTime, cc.p(x + 40 -  math.floor( (i-1) /3 ) * 80, y)),
           cc.FadeTo:create(moveTime, 255),
       }),cc.MoveTo:create(0.05, cc.p(x, y)),cc.CallFunc:create(function()
           if i== #self.mItemList then
                self:executeGuide(true)
           end
       end)
       ))
   end

end

-- =============================== 新手引导相关逻辑 ============================
--- 该页面新手引导现场恢复
function PracticeListLayer:restoreGuide()
    local otherGuideId = GuideMng:getOtherGuideId()  -- 需要进行的非主引导
    if otherGuideId then
        local eventId = GuideMng:getGuideEventID(otherGuideId)
        if eventId == 220 then -- 箭头指向第一个冥魄图标
            game.replaceScene(require("Practice.ShrineScene").new(), "CCtransitionCrossFade", 0.15)
        elseif eventId == 2241 -- 箭头指向加成数值
                or eventId == 2242 -- 箭头指向“再悟道X次，可以开启一个小伙伴位置”的介绍文本
                or eventId == 2243 then-- 箭头指向“悟道”按钮
            cc.Director:getInstance():pushScene(require("Practice/LightenStarScene").new())
        elseif eventId == 238 -- 箭头指向抽取礼物按钮
                or eventId == 239 -- 无箭头提示
                or eventId == 240 then -- 箭头指向“领取奖励”按钮。
            game.replaceScene(require("Practice.GoddessKissScene").new(), "CCtransitionCrossFade", 0.15)
        else
            self:executeGuide()
        end
    end
end

--- 执行该页面当前的引导步骤
function PracticeListLayer:executeGuide(isActionDone)
    local function createGuideLayer(eventId)
        if self.mGuideLayer then
            self.mGuideLayer:removeFromParent()
            self.mGuideLayer = nil
        end
        self.mGuideLayer = require("Guide.GuideLayer").new({
            eventID = eventId,
            getCrystalRectCb = handler(self, self.getGuideCrystalRect),
            getClickRectCb = handler(self, self.getClickRect),
            nextStepCb = handler(self, self.nextStep),
        })
        self.mGuideLayer:setPosition(cc.p(0, 0))
        self:addChild(self.mGuideLayer)
    end

    local otherGuideId = GuideMng:getOtherGuideId()  -- 需要进行的非主引导
    if otherGuideId then
        local eventId = GuideMng:getGuideEventID(otherGuideId)
        if eventId == 219 -- 箭头指向“四魂神龛”。
--                or eventId == 223 -- 箭头指向“鸣动之釜”
                or eventId == 237 -- 箭头指向寻玉之愿按钮
                or eventId == 263 -- 箭头指向领地征讨按钮
                or eventId == 283 -- 神秘宝藏
                then

            if isActionDone then
                createGuideLayer(eventId)
            else
                self.mGuideLayer = cc.Layer:create()
                self.mGuideLayer:setContentSize(cc.Director:getInstance():getWinSizeInPixels())
                self.mGuideLayer:setTouchEnabled(true)
                self.mGuideLayer:registerScriptTouchHandler(function( ... )
                    return true
                end)
                self:addChild(self.mGuideLayer)
            end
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
function PracticeListLayer:getGuideCrystalRect(eventId)
    if eventId == 219 then -- 箭头指向“四魂神龛”。
        return getControlWorldSpaceRect(self.mModuleButtonList[ModuleSub.ePracticeShrine])
--    elseif eventId == 223 then -- 箭头指向“鸣动之釜”
--        return getControlWorldSpaceRect(self.mModuleButtonList[ModuleSub.ePracticeLightenStar])
    elseif eventId == 237 then -- 箭头指向寻玉之愿按钮
        return getControlWorldSpaceRect(self.mModuleButtonList[ModuleSub.ePracticeKiss])
    elseif eventId == 263 then -- 箭头指向领地征讨按钮
        return getControlWorldSpaceRect(self.mModuleButtonList[ModuleSub.eTeambattle])
    elseif eventId == 283 then -- 神秘宝藏
        return getControlWorldSpaceRect(self.mModuleButtonList[ModuleSub.eXXBZ])
    end

    return cc.rect(0, 0, 0, 0)
end

--- 获取引导的点击区域
--[[
-- 参数：
    eventId：事件ID
 ]]
function PracticeListLayer:getClickRect(eventId)
    if eventId == 219 then -- 箭头指向“四魂神龛”。
        return getControlWorldSpaceRect(self.mModuleButtonList[ModuleSub.ePracticeShrine])
--    elseif eventId == 223 then -- 箭头指向“鸣动之釜”
--        return getControlWorldSpaceRect(self.mModuleButtonList[ModuleSub.ePracticeLightenStar])
    elseif eventId == 237 then -- 箭头指向寻玉之愿按钮
        return getControlWorldSpaceRect(self.mModuleButtonList[ModuleSub.ePracticeKiss])
    elseif eventId == 263 then -- 箭头指向领地征讨按钮
        return getControlWorldSpaceRect(self.mModuleButtonList[ModuleSub.eTeambattle])
    elseif eventId == 283 then -- 神秘宝藏
        return getControlWorldSpaceRect(self.mModuleButtonList[ModuleSub.eXXBZ])
    end

    return cc.rect(0, 0, 0, 0)
end

--- 执行下一步引导
--[[
-- 参数：
    eventId：事件ID
 ]]
function PracticeListLayer:nextStep(eventId, guideId)
    if eventId == 219 -- 箭头指向“四魂神龛”。
--            or eventId == 223 -- 箭头指向“鸣动之釜”
            or eventId == 237 -- 箭头指向寻玉之愿按钮
            or eventId == 263 -- 箭头指向领地征讨按
            or eventId == 283 -- 箭头指向神秘宝藏讨按
            then
        local otherGuideId = guideId or GuideMng:getOtherGuideId()  -- 需要进行的非主引导
        GuideMng:addGuideOrdinal(otherGuideId)
    end

    self:executeGuide()
end

return PracticeListLayer
