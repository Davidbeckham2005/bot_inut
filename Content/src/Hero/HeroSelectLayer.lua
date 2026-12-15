--[[
    文件名：HeroSelectLayer
	描述：学员选择页面
	创建人：黄涛（大）
	创建时间：2014.04.14
-- ]]

--local sortType = {
--    eSortByLv = 1, --等级排序
--    eSortByStar = 2, --星级排序
--    eSortByStep = 3  --突破次数排序
--}

require("Config.QualityModel")
require("Config.HeroModel")


local HeroSelectLayer = class("HeroSelectLayer", function()
    return CCLayerExtend.extend(require("Common.ModalColorLayer").new({
        bgImage         = "c_25.jpg",
        title           = "rw_3.png",
        showPlayerAttrs = {ResourcetypeSub.eDiamond, ResourcetypeSub.eGold},
        closeBtnImage   = "c_15.png",
    }))
end)

--[[
-- 参数
    selectMax:  可以选择的最大个数, 如果为1表示单选，如果大于1表示多选
    exceptIdList: 需要排除的学员Id列表
    exceptModelIdList: 需要排除的学员模型Id列表
    returnCallback: 返回事件回调, 返回选中的学员
    currentChangeHeroId: 当前需要替换得学员Id
--]]
function HeroSelectLayer:ctor(selectMax, exceptIdList, exceptModelIdList, returnCallback, currentChangeHeroId)
    local function onNodeEvent(event)
        if "exitTransitionStart" == event then
            self:onExitTransitionStart()
        end
    end
    self:registerScriptHandler(onNodeEvent)

    self.mExceptIdList = exceptIdList
    self.mExceptModelIdList = exceptModelIdList
    self.mSelectMax = selectMax or 1
    self.mReturnCallback = returnCallback
    self.mCurrentChangeHeroId = currentChangeHeroId

    -- 组织列表中选择按钮列表，用于新手引导
    self.mSelectBtnList = {}

    --以上阵的人物(包含小伙伴): O(12) direct lookup from formation instead of cloning entire hero bag
    self.mbattleHeroList = {} --包含小伙伴的列表
    self.mHeroListNotFriend = {} --不包含小伙伴的列表
    self.mModelIdList = {}
    self._heroPrCache = {}
    local formInfo = NetworkResData:getFormationInfo(false) or {}
    for _, slot in pairs(formInfo.SlotInfos or {}) do
        if slot and IdIsValid(slot.HeroId) then
            local h = NetworkResData:getHero(slot.HeroId)
            if h and h.HeroModelId ~= self.mCurrentChangeHeroId then
                table.insert(self.mbattleHeroList, h)
                table.insert(self.mModelIdList, h.HeroModelId)
                table.insert(self.mHeroListNotFriend, h)
            end
        end
    end
    for _, mate in pairs(formInfo.MateInfos or {}) do
        if mate and IdIsValid(mate.HeroId) then
            local h = NetworkResData:getHero(mate.HeroId)
            if h and h.HeroModelId ~= self.mCurrentChangeHeroId then
                table.insert(self.mbattleHeroList, h)
                table.insert(self.mModelIdList, h.HeroModelId)
            end
        end
    end

    --上阵武将的羁绊ID列表
    self.mHeroProList = {}
    for i, v1 in pairs(self.mHeroListNotFriend) do
        local heroPrTable = HeroPrRelation.items[v1.HeroModelId] or {}
        for j ,v2 in pairs(heroPrTable) do
            local  PRType = PrModel.items[v2.PRModelId].typeID
            if  PRType == ResourcetypeSub.eHero then
                local tableMemberIdList = splitStrBySep(PrModel.items[v2.PRModelId].member, ",")
                table.insert(self.mHeroProList, tableMemberIdList)
            end
        end
    end

    --是否隐藏同名
    self.mIsHideSameName = false
    --获得可选择的角色列表
    self.mHeroList = self:getHeroList()

    --底图
    local bgLayer2 = cc.Sprite:create("c_50.jpg")
    bgLayer2:setPosition(cc.p(568, 10))
    bgLayer2:setAnchorPoint(cc.p(0.5, 0))
    self.mBgSprite:addChild(bgLayer2)


    --还没有可选人物提示图
    self.mEmptyHintSprite = cc.Sprite:create("c_136.png")
    self.mEmptyHintSprite:setPosition(cc.p(self.mBgSprite:getContentSize().width * 0.5, self.mBgSprite:getContentSize().height * 0.5))
    self.mBgSprite:addChild(self.mEmptyHintSprite)
    local lableNoBossHint = ui.newLabel({
        text        = TR("还没有可选人物哦！"),
        x           = 435,
        y           = 120,
        font        = _FONT_TITLE,
        size        = 32,
        needOutLine = true,
        align       = ui.TEXT_ALIGN_CENTER,
        valign      = ui.TEXT_ALIGN_CENTER
    })
    self.mEmptyHintSprite:addChild(lableNoBossHint)

    --页签父节点
    self.mPageViewParentNode = cc.Node:create()
    self.mBgSprite:addChild(self.mPageViewParentNode)

    --隐藏同名人物复选框
    local hideSameNameCheckBox = ui.newCheckBox{
        normalImage     = "c_48.png",
        selectedImage   = "c_47.png",
        crossNormal = "c_47.png",
        crossDisabled = "c_47.png",
        tapHandler      = function (sender, event)
            if event == "selected" or event == 0 then
                self.mIsHideSameName = true
            else
                self.mIsHideSameName = false
            end
            self.mHeroList = self:getHeroList()
            self:refreshLayer()
        end
    }
    hideSameNameCheckBox:setScale(0.8)
    hideSameNameCheckBox:setPosition(940, 555)
    self.mBgSprite:addChild(hideSameNameCheckBox)

    --隐藏同名人物标签
    local hideSameNameLabel = ui.newLabel({
        text = TR("隐藏同名人物"),
        font = _FONT_TITLE,
        size = 22,
        needOutLine = true,
    })
    hideSameNameLabel:setPosition(1040, 555)
    self.mBgSprite:addChild(hideSameNameLabel)

    self:refreshLayer()

    -- 执行当前页面的新手引导
    self:executeGuide()
end

function HeroSelectLayer:onExitTransitionStart()
    NetworkResData:clearNewHeroId()
end

--刷新界面
function HeroSelectLayer:refreshLayer()
    if #self.mHeroList == 0 then
        self.mEmptyHintSprite:setVisible(true)
        self.mPageViewParentNode:setVisible(false)
    else
        self.mEmptyHintSprite:setVisible(false)
        self.mPageViewParentNode:setVisible(true)
        self:createTableView()
    end
end

--获得可选择的角色列表
function HeroSelectLayer:getHeroList()
    -- O(1) exclusion lookup sets + deduplicate identical unupgraded Lv.1/+0 fodder copies
    -- so choosing a replacement hero doesn't clone/sort/paginate 1,000+ duplicate fodder heroes.
    local exceptIdSet = {}
    if self.mExceptIdList then
        for _, exceptItem in pairs(self.mExceptIdList) do
            exceptIdSet[exceptItem] = true
            exceptIdSet[tostring(exceptItem)] = true
        end
    end
    local activeGuideEv = GuideMng and GuideMng.mainGuideId and GuideMng:getGuideEventID(GuideMng.mainGuideId) or 0
    local isTutorialDeploy = (activeGuideEv == 109 or activeGuideEv == 1092)
    local exceptModelSet = {}
    if (self.mIsHideSameName or isTutorialDeploy) and self.mExceptModelIdList then
        for _, exceptItem in pairs(self.mExceptModelIdList) do
            exceptModelSet[exceptItem] = true
            exceptModelSet[tonumber(exceptItem) or exceptItem] = true
        end
    end

    local PROTAGONIST_IDS = {
        [12010001] = true, [12010002] = true, [12010003] = true, [12010004] = true,
        [12010005] = true, [12010006] = true, [12010007] = true, [12010008] = true,
        [12010009] = true, [12010010] = true, [12010018] = true, [12010019] = true,
    }

    local heroList = {}
    local seenCleanModel = {}
    local bestByModel = {}
    local function heroUpgradeScore(h)
        local rbNum = (h.RebornId or 0) % 1000
        return (h.Lv or 1) * 10000
            + (h.Step or 0) * 1000
            + rbNum * 500
            + (h.DemonLv or 0) * 200
            + (h.WarfareLv or 0) * 50
    end
    local tempHeroList = NetworkResData:getHeroList(false)
    for _, item in ipairs(tempHeroList) do
        local modelNum = item and tonumber(item.HeroModelId) or nil
        local hModelCfg = item and HeroModel and HeroModel.items and (HeroModel.items[item.HeroModelId] or (modelNum and HeroModel.items[modelNum]))
        local isProtagonist = (hModelCfg and hModelCfg.specialType == 255) or (modelNum and PROTAGONIST_IDS[modelNum]) or false
        if item and not isProtagonist and not exceptIdSet[item.Id] and not exceptIdSet[tostring(item.Id)] and not exceptModelSet[item.HeroModelId] and not (modelNum and exceptModelSet[modelNum]) then
            if self.mIsHideSameName then
                -- Hide duplicate heroes with the same HeroModelId: keep only the strongest 1 copy per model
                local prev = bestByModel[item.HeroModelId]
                if not prev or heroUpgradeScore(item) > heroUpgradeScore(prev) then
                    bestByModel[item.HeroModelId] = item
                end
            else
                -- Note: base RebornId is rebornClassID*1000 (e.g. 13000), so rebornNum == 0 means RebornId % 1000 == 0
                local isCleanFodder = ((item.Lv or 1) <= 1)
                    and ((item.Step or 0) == 0)
                    and (((item.RebornId or 0) % 1000) == 0)
                    and ((item.DemonLv or 0) == 0)
                    and ((item.WarfareLv or 0) == 0)
                if isCleanFodder then
                    local existing = seenCleanModel[item.HeroModelId]
                    if not existing then
                        local copy = {}
                        for k, val in pairs(item) do
                            copy[k] = val
                        end
                        copy._stackCount = 1
                        seenCleanModel[item.HeroModelId] = copy
                        table.insert(heroList, copy)
                    else
                        existing._stackCount = (existing._stackCount or 1) + 1
                    end
                else
                    table.insert(heroList, item)
                end
            end
        end
    end
    if self.mIsHideSameName then
        for _, bestItem in pairs(bestByModel) do
            table.insert(heroList, bestItem)
        end
    end

    -- Precompute PR score once per unique HeroModelId (eliminates O(N log N * M^2) freeze)
    self._heroPrCache = self._heroPrCache or {}
    for _, h in ipairs(heroList) do
        if self._heroPrCache[h.HeroModelId] == nil then
            self._heroPrCache[h.HeroModelId] = self:isHeroPr(h.HeroModelId)
        end
    end

    -- 对可以显示的数据排序
    local prCache = self._heroPrCache
    table.sort(heroList, function(hero1, hero2)
        local heroTable1 = HeroModel.items[hero1.HeroModelId]
        local heroTable2 = HeroModel.items[hero2.HeroModelId]
        if not heroTable1 or not heroTable2 then
            return false
        end

        local heroPro1 = prCache[hero1.HeroModelId] or 0
        local heroPro2 = prCache[hero2.HeroModelId] or 0
        if heroPro1 == heroPro2 then
            if heroTable1.quality == heroTable2.quality then
                if hero1.HeroModelId == hero2.HeroModelId then
                    return (hero1.Lv or 1) > (hero2.Lv or 1)
                else
                    return hero1.HeroModelId > hero2.HeroModelId
                end
            else
                return heroTable1.quality > heroTable2.quality
            end
        else
            return heroPro1 > heroPro2
        end
    end)
    return heroList
end

--[[
--判断memberId是激活还是可搭配还是无(0:无羁绊，1:可搭配，2:可激活)
-- ]]
function HeroSelectLayer:isHeroPr(memberId)
    if self._heroPrCache and self._heroPrCache[memberId] ~= nil then
        return self._heroPrCache[memberId]
    end
    for i ,v in pairs(self.mModelIdList) do
        if memberId == v or memberId == self.mCurrentChangeHeroId then
            if self._heroPrCache then self._heroPrCache[memberId] = 0 end
            return 0
        end
    end

    table.insert(self.mModelIdList, memberId)
    local heroProIndex = 0
    for i ,v in pairs(self.mHeroProList) do
        local ismember = false
        local index = 0
        for j, v2 in pairs(v) do
            local tempDat = splitStrBySep(v2, "|")
            for k,v3 in pairs(tempDat) do
                if tonumber(v3) == memberId then
                    ismember = true
                end


                for l,v4 in pairs(self.mModelIdList) do
                    if v4 == tonumber(v3) then
                        index = index + 1
                        break
                    end
                end
            end

        end

        if ismember == true  then
            if index > 0 and index < #v and heroProIndex == 0 then
                heroProIndex = 1
            elseif index == #v then
                heroProIndex = 2
            end
        end
    end
    table.remove(self.mModelIdList, #self.mModelIdList)
    if self._heroPrCache then self._heroPrCache[memberId] = heroProIndex end
    return heroProIndex
end

function HeroSelectLayer:createTableView()
    self.mPageViewParentNode:removeAllChildren()
    self.pageView = require("Common.PageView").new{
        pageSize        = cc.size(1050, 550),
        pageCount       = self:totalPageCount(),
        cellHandler     = handler(self, self.createSlideCellView),
        changedHandler  = handler(self, self.curPageChanged),
    }
    self.pageView:setAnchorPoint(cc.p(0, 0))
    self.pageView:setPosition(40, 20)
    self.mPageViewParentNode:addChild(self.pageView)
    self.pageView:setCustomScrollThreshold(50)
end

function HeroSelectLayer:totalPageCount()
    return #self.mHeroList > 0 and math.ceil(#self.mHeroList / 8 ) or 0
end
--- 当前页改变
-- @param curIndex 现在显示的页
--
function HeroSelectLayer:curPageChanged(curIndex)
    print("change the page !")
end

function HeroSelectLayer:createSlideCellView(cell, page)
    local pageRow = 2
    local pageColumn = 4

    --当前页数显示的个数
    local currentPageShowCount = #self.mHeroList - ((page >= 1) and page - 1 or 0) * pageRow * pageColumn
    currentPageShowCount = math.abs(currentPageShowCount) < pageRow *pageColumn and math.abs(currentPageShowCount) or pageRow *pageColumn

    for i = 1, currentPageShowCount do
        local heroInfoIndex = i + (page - 1) * pageRow * pageColumn
        local currentHero = self.mHeroList[heroInfoIndex]
        local heroTable = HeroModel.items[currentHero.HeroModelId]

        --学员头像
        local goodsCard = createCardNode({
            resourceTypeSub = ResourcetypeSub.eHero, 
            modelId         = currentHero.HeroModelId,  
            cardShowAttrs   = {CardShowAttr.eBorder, CardShowAttr.eHeroRace}, 
            isTouch         = true
        })
        goodsCard:setPosition(cc.p(80 + 540 * ((i-1) % pageRow), 480 - 135  * (math.ceil(i / pageRow) - 1)))
        cell:addChild(goodsCard)

        --判断该武将是否为新的武将
        if NetworkResData:heroInNewHeroIdList(currentHero.Id) == true then
            local newSprite = ui.createNewSprite({parent = goodsCard})
            newSprite:setPosition(cc.p(15, 80))
        end

        --名字和进阶等级
        if heroTable then
            local tempStr = string.format("%s+%d", heroTable.name, currentHero.Step)
            if (currentHero._stackCount or 1) > 1 then
                tempStr = tempStr .. string.format(" (x%d)", currentHero._stackCount)
            end
            if currentHero.RebornId then
                local tempModel = RebornLvModel.items[currentHero.RebornId]
                tempStr = tempStr .. string.format("+%d", tempModel.rebornNum)
            end

            if currentHero.DemonLv then
                tempStr = tempStr .. string.format("+%d", currentHero.DemonLv)
            end

            if i == 1 then
                tempStr = tempStr .. ColorList.white .. "(Đột Phá"
                if currentHero.RebornId then
                    tempStr = tempStr .. ", Chuyển Sinh"
                end

                if currentHero.DemonLv then
                    tempStr = tempStr .. ", Yêu Hóa"
                end
                tempStr = tempStr .. ")"
            end

            local nameLable  = ui.newLabel({
                text        = tempStr,
                font        = _FONT_PANGWA,
                size        = 24,
                color       = GetColorByQuality(heroTable.quality, 1, true),
                needOutLine = true,
            })
            nameLable:setPosition(cc.p(135 + 540 * ((i-1) % pageRow), 510 - 135  * (math.ceil(i / pageRow) - 1)))
            nameLable:setAnchorPoint(cc.p(0, 0.5))
            cell:addChild(nameLable)
        end

        --资质
        local qualityLable = ui.newLabel({
            text        = TR("资质:"),
            font        = _FONT_PANGWA,
            size        = 24,
            needOutLine = true
        })
        qualityLable:setPosition(cc.p(135 + 540 * ((i-1) % pageRow), 475 - 135  * (math.ceil(i / pageRow) - 1)))
        qualityLable:setColor(ColorList.ccWhite)
        qualityLable:setAnchorPoint(cc.p(0, 0.5))
        cell:addChild(qualityLable)

        local quality = ui.createLabelWithBg({
            bgFilename  = "dz_4.png",   -- 背景图片的文件名
            labelStr    = string.format("%d", heroTable and heroTable.quality or 10),       -- 需要显示的字符串
            fontSize    = 24,              -- 字体大小(可选参数), 默认为24
            fontName    = _FONT_PANGWA,     -- 显示文字的字体(可选参数), 默认为_FONT_DEFAULT
            labelWidth  = 200,           --  显示label的宽度(可选参数)，默认为背景图的宽度
            color       = cc.c3b(0xf5,0xc5,0x35),  --  label显示的颜色(可选参数)， 默认为 display.COLOR_WHITE
            alignType   = ui.TEXT_ALIGN_LEFT,    --  label X 方向与背景图的对齐方式(可选参数)，默认为左对齐(ui.TEXT_ALIGN_LEFT)
            offsetRate  = 0.1,   --  如果offset为nil，那么偏移为bgWidth * offsetRate，(可选参数)
            needOutLine = true, -- 描边的颜色，可选设置
        })
        quality:setAnchorPoint(cc.p(0, 0.5))
        quality:setPosition(cc.p(200 + 540 * ((i-1) % pageRow), 475 - 135  * (math.ceil(i / pageRow) - 1)))
        cell:addChild(quality)

        --等级
        local lvLable = ui.newLabel({
            text        = TR("等级:"),
            font        = _FONT_PANGWA,
            size        = 24,
            needOutLine = true,
        })
        lvLable:setPosition(cc.p(135 + 540 * ((i-1) % pageRow), 440 - 135  * (math.ceil(i / pageRow) - 1)))
        lvLable:setColor(ColorList.ccWhite)
        lvLable:setAnchorPoint(cc.p(0, 0.5))
        cell:addChild(lvLable)

        local lv = ui.createLabelWithBg({
            bgFilename  = "dz_4.png",   -- 背景图片的文件名
            labelStr    = string.format("%d", currentHero.Lv),       -- 需要显示的字符串
            fontSize    = 24,              -- 字体大小(可选参数), 默认为24
            fontName    = _FONT_PANGWA,     -- 显示文字的字体(可选参数), 默认为_FONT_DEFAULT
            labelWidth  = 100,           --  显示label的宽度(可选参数)，默认为背景图的宽度
            color       = cc.c3b(0xf5,0xc5,0x35),  --  label显示的颜色(可选参数)， 默认为 display.COLOR_WHITE
            alignType   = ui.TEXT_ALIGN_LEFT,    --  label X 方向与背景图的对齐方式(可选参数)，默认为左对齐(ui.TEXT_ALIGN_LEFT)
            offsetRate  = 0.1,   --  如果offset为nil，那么偏移为bgWidth * offsetRate，(可选参数)
            needOutLine = true, -- 描边的颜色，可选设置
        })
        lv:setAnchorPoint(cc.p(0, 0.5))
        lv:setPosition(cc.p(200 + 540 * ((i-1) % pageRow), 440 - 135  * (math.ceil(i / pageRow) - 1)))
        cell:addChild(lv)

        --选择按钮
        local button = ui.newButton({
            normalImage = "c_8.png",
            text        = TR("上 阵"),
            position    = (cc.p(400 + 540 * ((i-1) % pageRow), 460 - 135  * (math.ceil(i / pageRow) - 1))),
            clickAction = function()
                if IdIsValid(currentHero.Id) then
                    -- Guard: avoid advancing tutorial step 109/1092 if hero conflicts with an already-deployed same-name model
                    local hasSameNameConflict = false
                    if self.mExceptModelIdList then
                        local curMid = tonumber(currentHero.HeroModelId) or currentHero.HeroModelId
                        for _, exMid in pairs(self.mExceptModelIdList) do
                            if (tonumber(exMid) or exMid) == curMid then
                                hasSameNameConflict = true
                                break
                            end
                        end
                    end
                    if not hasSameNameConflict then
                        --- 新手引导逻辑
                        local eventId = GuideMng:getGuideEventID(GuideMng.mainGuideId)
                        if eventId == 109  -- 箭头指向蓝色战将对应的上阵按钮
                            or eventId == 1092 then -- 箭头指向战将对应的上阵按钮（135）
                            --or eventId == 135 then -- 箭头指向紫色战将对应的上阵按钮
                            self:nextStep(eventId)
                        end
                        --- 新手引导逻辑结束
                    end
                    if self.mReturnCallback then
                        self.mReturnCallback(currentHero.Id)
                    end
                end
            end,
        })
        cell:addChild(button)

        local index = self:isHeroPr(currentHero.HeroModelId)
        local tempImgStr
        if index == 1 then
            tempImgStr = "c_157.png"
        elseif index == 2 then
            tempImgStr = "c_159.png"
        end
        
        if tempImgStr then
            local tempSprite = ui.newSprite(tempImgStr)
            tempSprite:setScale(0.8)
            tempSprite:setPosition(cc.p(button:getContentSize().width * 0.9, button:getContentSize().height * 0.9))
            button:addChild(tempSprite)
        end

        -- 用于新手引导
        self.mSelectBtnList[heroInfoIndex] = button

        --横线
        local lineSprite = cc.Sprite:create("c_40.png")
        lineSprite:setPosition(cc.p(260 + 540 * ((i-1) % pageRow), 410 - 135  * (math.ceil(i / pageRow) - 1)))
        lineSprite:setScaleX(2)
        cell:addChild(lineSprite)
    end
end

-- =============================== 新手引导相关逻辑 ============================
--- 执行该页面当前的引导步骤
function HeroSelectLayer:executeGuide()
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
    local otherGuideId = GuideMng:getOtherGuideId()  -- 需要进行的非主引导
    print("eventId:", eventId)
    if eventId == 109  -- 箭头指向蓝色战将对应的上阵按钮
            or eventId == 1092 then -- 箭头指向战将对应的上阵按钮（135）
        if self.mSelectBtnList and self.mSelectBtnList[1] then
            createGuideLayer(eventId)
            return
        else
            -- Không còn tướng khả dụng để ra trận -> bỏ qua bước 109/110 (chuyển về 111 hoặc 103) và đóng modal để tránh kẹt màn hình
            local totalHeroes = #(NetworkResData:getHeroList(false) or {})
            local targetEv = (totalHeroes <= 1) and 103 or 111
            if GuideMng and type(GuideMng.setGuideOrdinalByEventId) == "function" then
                GuideMng:setGuideOrdinalByEventId(GuideMng.mainGuideId, targetEv)
            else
                GuideMng:addGuideOrdinal(GuideMng.mainGuideId)
            end
            if ui and ui.showFlashView then
                ui.showFlashView({ text = "Chưa có Tướng mới khả dụng để ra trận, hãy vào Triệu Hồi trước!" })
            end
            if self.mGuideLayer then
                self.mGuideLayer:removeFromParent()
                self.mGuideLayer = nil
            end
            if performWithDelay then
                performWithDelay(self, function()
                    if not tolua.isnull(self) then
                        self:removeFromParent()
                    end
                end, 0.05)
            end
            return
        end
    elseif otherGuideId then
        eventId = GuideMng:getGuideEventID(otherGuideId)
        if eventId == 1904 then -- 无箭头提示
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
function HeroSelectLayer:getGuideCrystalRect(eventId)
    if eventId == 109 then -- 箭头指向蓝色战将对应的上阵按钮
        return getControlWorldSpaceRect(self.mSelectBtnList[1])
    elseif eventId == 1092 then -- 箭头指向战将对应的上阵按钮（135）
--    elseif eventId == 135 then -- 箭头指向紫色战将对应的上阵按钮
        return getControlWorldSpaceRect(self.mSelectBtnList[1])
    elseif eventId == 1904 then -- 无箭头提示
        -- Todo
    end

    return cc.rect(0, 0, 0, 0)
end

--- 获取引导的点击区域
--[[
-- 参数：
    eventId：事件ID
 ]]
function HeroSelectLayer:getClickRect(eventId)
    if eventId == 109 then -- 箭头指向蓝色战将对应的上阵按钮
        return getControlWorldSpaceRect(self.mSelectBtnList[1])
    elseif eventId == 1092 then -- 箭头指向战将对应的上阵按钮（135）
--    elseif eventId == 135 then -- 箭头指向紫色战将对应的上阵按钮
        return getControlWorldSpaceRect(self.mSelectBtnList[1])
    elseif eventId == 1904 then -- 无箭头提示
        -- Todo
    end

    return cc.rect(0, 0, 0, 0)
end

--- 执行下一步引导
--[[
-- 参数：
    eventId：事件ID
 ]]
function HeroSelectLayer:nextStep(eventId, guideId)
    if eventId == 1904 then -- 无箭头提示
        local otherGuideId = guideId or GuideMng:getOtherGuideId()  -- 需要进行的非主引导
        GuideMng:addGuideOrdinal(otherGuideId)
    else
        GuideMng:addGuideOrdinal(GuideMng.mainGuideId)
    end

    self:executeGuide()
end

return HeroSelectLayer