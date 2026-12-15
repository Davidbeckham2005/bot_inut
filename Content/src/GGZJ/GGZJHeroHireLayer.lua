--[[
    文件名：GGZJHeroHireLayer
	描述：  招募佣兵页面
	创建人：yangke (大)
	创建时间：2014.09.23
-- ]]

local Ctrl = require("Common.Ctrl")

local cntOfCol, cntOfRow = 2, 3         -- 两列三行
local TabCtrlTag = {
    eGuild      = 1,        -- 公会佣兵
    eSystem     = 2,        -- 系统神兵
    eSuper      = 3,        -- 超级神兵
}

local GGZJHeroHireLayer = class("GGZJHeroHireLayer", function(params)
    local layer = require("Common.ModalColorLayer").new{
        title       = TR("招募佣兵"),
        bgImage     = "c_36.png",
        onCloseCallback = params.onCloseCallback,
    }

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

function GGZJHeroHireLayer:ctor(params)
    self.mSuccessCallback = params.successCallback

    --- 数据
    -- 系统佣兵配置
    require("Config.GgzjSystemHeroRelation")
    local tmpData = GgzjSystemHeroRelation.items[NetworkResData:getPlayerInfo().Lv]
    if not tmpData then
        tmpData = GgzjSystemHeroRelation.items[GgzjSystemHeroRelation.items_count]
    end

    local systemHeroes = {}
    local superHeroes = {}

    for _, v in pairs(tmpData[1]) do
        v.HeroModelId = v.heroModelID
        v.Lv          = v.LV
        table.insert(systemHeroes, v)
    end

    for _, v in pairs(tmpData[2]) do
        v.HeroModelId = v.heroModelID
        v.Lv          = v.LV
        table.insert(superHeroes, v)
    end

    table.sort(systemHeroes, function(a, b)
        return a.FAP > b.FAP
    end)

    table.sort(superHeroes, function ( l, r )
        return l.FAP > l.FAP
    end)

    -- 初始化数据
    self.mData = {
        [TabCtrlTag.eGuild]  = {},
        [TabCtrlTag.eSystem] = systemHeroes,
        [TabCtrlTag.eSuper]  = superHeroes,
    }
    self.mCurTab = params.tag or TabCtrlTag.eGuild

    -- 界面
    self:createUI()
end

function GGZJHeroHireLayer:createUI()
    -- 调整标题位置
    if self.mTitleLabel then
        self.mTitleLabel:setAnchorPoint(cc.p(0.5, 0.5))
        self.mTitleLabel:setPosition(cc.p(self.mBgSize.width / 2, self.mBgSize.height - 90))
        self.mTitleLabel:setColor(ColorList.ccWhite)
    end

    local tmpSprite = cc.Sprite:create("c_20.png")
    tmpSprite:setPosition(self.mBgSize.width / 2, self.mBgSize.height - 100)
    self.mBgSprite:addChild(tmpSprite)

    local mountainSprite = ui.newSprite(getRandomSeasonImage())
    mountainSprite:setPosition(self.mBgSize.width / 2, self.mBgSize.height - 65)
    self.mBgSprite:addChild(mountainSprite)

    -- TabCtrl
    local tabCtrlSize = cc.size(self.mBgSize.width - 162, self.mBgSize.height - 260)
    self.mTabCtrl = self:createTabView(tabCtrlSize)
    self.mTabCtrl:setPosition(84, 65)
    self.mBgSprite:addChild(self.mTabCtrl)

    -- 分割线
    local tmpSprite = cc.Sprite:create("c_19.png")
    tmpSprite:setScaleX(1.6)
    tmpSprite:setAnchorPoint(cc.p(0, 0.5))
    tmpSprite:setPosition(75, tabCtrlSize.height + 65)
    self.mBgSprite:addChild(tmpSprite, 1)
end

function GGZJHeroHireLayer:onEnterTransitionFinish( ... )
    if not self.mOnEnterTransitionFinished then
        self.mOnEnterTransitionFinished = true

        -- 佣兵令数量底图
        local bgSprite = cc.Sprite:create("dz_4.png")
        bgSprite:setPosition(self.mBgSize.width - 270, self.mBgSize.height - 95)
        self.mBgSprite:addChild(bgSprite)

        -- 拥有佣兵令
        require("Config.GgzjConfig")
        local resource = AnalysisStrResList(GgzjConfig.items[1].hireUse)
        local count = Ctrl.getItemCount{type = resource[1].resourcetypeSub, id = resource[1].modelId }
        local label = ui.newLabel{
            text        = string.format("{%s}%s", "db_50016.png", count),
            size        = 26,
            font        = _FONT_PANGWA,
            color       = ColorList.ccGreen,
            needOutLine = true,
        }
        label:setAnchorPoint(cc.p(0, 0.5))
        label:setPosition(self.mBgSize.width - 350, self.mBgSize.height - 95)
        self.mBgSprite:addChild(label)

        self.mLabelGoodsCount = label

        -- 购买按钮
        local btnBuy = ui.newButton{
            normalImage = "dwdh_20.png",
            position    = cc.p(self.mBgSize.width - 200, self.mBgSize.height - 95),
            clickAction = handler(self, self.onBuyBtnClicked)
        }
        self.mBgSprite:addChild(btnBuy)

        local btnViewOut = ui.newButton{
            normalImage = "ggzj_17.png",
            position    = cc.p(self.mBgSize.width - 140, self.mBgSize.height - 160),
            clickAction = handler(self, self.onViewOutBtnClicked)
        }
        self.mBgSprite:addChild(btnViewOut)

        -- "每日可招募一名佣兵"
        local label = ui.newLabel{
            text    = string.format(TR("每日可招募一名佣兵协助作战,最大可雇高自身%s级的佣兵"), GgzjConfig.items[1].hireLVDiffMax),
            color   = ColorList.ccBlack,
            size    = 23,
            x       = 535,
            y       = self.mBgSize.height - 160,
            dimensions = cc.size(410, 0)
        }
        label:setAnchorPoint(cc.p(0, 0.5))
        self.mBgSprite:addChild(label)

        if NetworkResData:getPlayerInfo().GuildId == EMPTY_ENTITY_ID then
            -- 没有公会显示神将
            self.mTabCtrl:switchPage(TabCtrlTag.eSystem)
        else
            self:requestList(self.mCurTab)
        end

        -- 执行新手引导
        self:executeGuide()
    end
end

-- 创建TabCtrl
function GGZJHeroHireLayer:createTabView(viewSize)

    local pageSize = cc.size(viewSize.width - 10, viewSize.height - 10)
    -- 创建PageView
    local pageView = require("Common.PageView").new{
        pageSize    = pageSize,
        numberHandler = function()
            return #self.mData[self.mCurTab] >0 and math.ceil(#self.mData[self.mCurTab] / cntOfCol / cntOfRow) or 1
        end,
        cellHandler = function(cell, page)
            for i = 1, cntOfCol  * cntOfRow do
                if (page - 1) * cntOfCol  * cntOfRow + i <= #self.mData[self.mCurTab] then
                    local cellInfor = self.mData[self.mCurTab][(page - 1) * cntOfCol  * cntOfRow + i]

                    local cellBg = self:createHeroNode(self.mCurTab, cellInfor)
                    cellBg:setPosition(cc.p(250 + (500) * ((i-1) % cntOfCol), 320 - 120 * (math.ceil(i / cntOfCol) - 1)))
                    cell:addChild(cellBg)
                end
            end
        end
    }
    pageView:setPosition(cc.p(90, 45))
    self.mBgSprite:addChild(pageView)

    -- 没有公会
    local label = ui.createLabelWithBg{
        bgFilename  = "c_136.png",
        labelStr    = TR("您没有加入公会,招募系统神将作战吧"),
        fontSize    = 32,
        fontName    = _FONT_PANGWA,
        needOutLine = true,
        offsetY     = -30,
        offset      = 300,
    }
    label:setPosition(viewSize.width / 2, viewSize.height * 0.7)
    self.mBgSprite:addChild(label)
    label:setVisible(false)

    -- TabCtrl回调
    local function tabCellHandler(parent, idx)
        self.mCurTab = idx
        pageView:reloadData()
        if self.mCurTab == TabCtrlTag.eGuild then
            if NetworkResData:getPlayerInfo().GuildId == EMPTY_ENTITY_ID then
                label:setVisible(true)
            else
                if #self.mData[self.mCurTab] < 1 then
                    label:setString("Chưa có lính thuê, hãy chiêu mộ Thần Tướng hệ thống!")
                    label:setVisible(true)
                else
                    label:setVisible(false)
                end
            end
        else
            label:setVisible(false)
        end
    end


    local function tabChangedHandler(parent, idx)
    end

    local tabCtrl = require("Common.TabView").new{
        selectedImage   = "c_9.png",
        normalImage     = "c_10.png",
        cellSize        = viewSize,
        tabAlign        = 4,                    -- 按钮左对齐
        default         = TabCtrlTag.eGuild,    -- 默认选中页
        cellHandler     = tabCellHandler,
        changedHandler  = tabChangedHandler,
        tabList = {
            [1] = {
                text = TR("公会佣兵"),
                tag  = TabCtrlTag.eGuild,
            },
            [2] = {
                text = TR("神将试用"),
                tag  = TabCtrlTag.eSystem,
            },
            [3] = {
                text = TR("毁天灭地"),
                tag  = TabCtrlTag.eSuper,
            },
        },
    }

    return tabCtrl
end

-- 创建PageView页面内容
function GGZJHeroHireLayer:createPageContext(tag, idx, size)
    -- 数据
    local dataset = self.mData[tag]

    if table.maxn(dataset) < 1 then
        local label = ui.createLabelWithBg{
            bgFilename  = "c_136.png",
            labelStr    = TR("Chưa có lính thuê, hãy chiêu mộ Thần Tướng hệ thống!"),
            fontSize    = 32,
            fontName    = _FONT_PANGWA,
            needOutLine = true,
            offsetY     = -30,
            offset      = 300,
        }
        return label
    end

    -- 数量相关
    local cntPerPage = cntOfRow * cntOfCol

    -- 数据索引
    local baseIndex = (idx - 1) * cntOfCol * cntOfRow

    -- 位置相关
    local xOffset   = size.width / cntOfCol - 30
    local xPos      = xOffset / 2 + 50

    -- listview
    local list = ccui.ListView:create()
    list:setContentSize(cc.size(size.width , size.height))

    -- 按行创建
    for row = 1, cntOfRow do
        local listitem = ccui.Widget:create()
        local itemSize = cc.size(size.width, size.height / cntOfRow)
        listitem:setContentSize(itemSize)

        -- 按列创建
        for col = 1, cntOfCol do
            local data = dataset[(row - 1) * cntOfCol + baseIndex + col]
            local node = self:createHeroNode(tag, data)
            node:setPosition(xPos + xOffset * (col - 1), itemSize.height / 2)

            listitem:addChild(node)
        end

        list:pushBackCustomItem(listitem)
    end

    list:forceDoLayout()

    return list
end

-- 创建佣兵信息
function GGZJHeroHireLayer:createHeroNode(tag, data)
    local node = cc.Node:create()

    if data then
        local lineSprite = cc.Sprite:create("dwdh_17.png")
        lineSprite:setPosition(0, -60)
        lineSprite:setScale(1.2, 1.3)
        node:addChild(lineSprite)

        ----------------------------------------
        -- 头像
        local card = require("Common.CardNode").new{
            isTouchEnabled = true,
            onClickCallback = function()
                data.Step = data.step or data.Step
                data.SPEED = data.FSP
                local layer = require("Hero.HeroInforLayer").new{
                    data = data,
                }
                display.getRunningScene():addChild(layer)
            end
        }
        card:setHero(data, {CardShowAttr.eBorder, CardShowAttr.eLevel})
        card:setPosition(-180, 0)
        node:addChild(card)

        require("Config.HeroModel")
        local model = HeroModel.items[data.HeroModelId]

        ----------------------------------------
        -- 卡牌名
        local nameLabel = ui.newLabel{
            text    = model.name .. string.format("+%s", data.Step or data.step),
            size    = 26,
            color   = GetColorByQuality(model.quality, 1,true),
            x       = -130,
            y       = 30,
            --needShadow = true,
        }
        nameLabel:setAnchorPoint(cc.p(0, 0.5))
        node:addChild(nameLabel)

        ----------------------------------------
        -- "战力"
        local label = ui.newLabel{
            text    = TR("战力:"),
            color   = ColorList.ccBlack,
            x       = -130,
            y       = -5,
        }
        label:setAnchorPoint(cc.p(0, 0.5))
        node:addChild(label)

        -- 战力数字底图
        local sprite = cc.Sprite:create("ggzj_8.png")
        sprite:setPosition(-70, -7)
        sprite:setAnchorPoint(cc.p(0, 0.5))
        node:addChild(sprite)

        -- 战力数字
        local powserLabel = ui.newLabel{
            text    = data["FAP"],
            x       = -65,
            y       = -5,
        }
        powserLabel:setAnchorPoint(cc.p(0, 0.5))
        node:addChild(powserLabel)

        ----------------------------------------
        -- "所属"
        local label = ui.newLabel{
            text    = TR("所属:"),
            color   = ColorList.ccBlack,
            x       = -130,
            y       = -38,
        }
        label:setAnchorPoint(cc.p(0, 0.5))
        node:addChild(label)

        -- 所属玩家名底图
        local sprite = cc.Sprite:create("ggzj_8.png")
        sprite:setPosition(-70, -40)
        sprite:setAnchorPoint(cc.p(0, 0.5))
        node:addChild(sprite)

        -- 所属玩家名
        local powserLabel = ui.newLabel{
            text    = data["PlayerName"] or TR("系统"),
            font    = _FONT_DEFAULT,
            color   = ColorList.ccGold,
            x       = -65,
            y       = -38,
        }
        powserLabel:setAnchorPoint(cc.p(0, 0.5))
        node:addChild(powserLabel)

        ----------------------------------------
        -- 招募消耗
        require("Config.GgzjConfig")
        local resource
        if tag == TabCtrlTag.eGuild then
            resource = AnalysisStrResList(GgzjConfig.items[1].hireUse)
        elseif tag == TabCtrlTag.eSystem then
            resource = AnalysisStrResList(GgzjConfig.items[1].highHireUse)
        elseif tag == TabCtrlTag.eSuper then
            resource = AnalysisStrResList(GgzjConfig.items[1].topHireUse)
        end

        -- 图标
        local icon = cc.Sprite:create("db_50016.png" or Ctrl.getItemImage(resource[1]))
        icon:setPosition(105, -38)
        node:addChild(icon)

        -- 数量
        local label = ui.newLabel{
            text        = resource[1].count,
            color       = ColorList.ccBlack,
            size        = 25,
            x           = 125,
            y           = -43,
        }
        label:setAnchorPoint(cc.p(0, 0.5))
        node:addChild(label)

        ----------------------------------------
        -- 招募按钮
        local btnHire = ui.newButton{
            normalImage = "c_8.png",
            text        = TR("招募"),
            position    = cc.p(130, 20),
            outlineColor= ColorList.ccOutline,
            clickAction = function()
                if Ctrl.isItemEnough(resource[1]) then
                    if tag == TabCtrlTag.eGuild then
                        self:requestHire(tag, data["PlayerId"], data.HeroModelId)
                    else
                        --招募系统神将
                        self:requestHire(tag, EMPTY_ENTITY_ID, data.HeroModelId)
                    end
                else
                    local messageBox = require("Common.MessageBoxLayer").new({
                        bgImage         = "c_43.png",
                        closeBtnImage   = "c_15.png",
                        title           = TR("道具不足"),
                        content         = TR("招募所需道具不足,立即购买?"),
                        leftBtnTitle    = TR("取消"),
                        rightBtnTitle   = TR("确定"),
                        rightBtnCallback = function(target)
                            self:onBuyBtnClicked()
                            target:removeFromParent(true)
                        end,
                    })
                    self:addChild(messageBox)
                end
            end
        }
        node:addChild(btnHire)

        if tag == TabCtrlTag.eSystem and data.HeroModelId == 12013004 then
            self.mShenJiuYeAnNiu = btnHire
        end
    end

    return node
end

function GGZJHeroHireLayer:onBuyBtnClicked()
    require("Config.GgzjConfig")
    local goods = AnalysisStrResList(GgzjConfig.items[1].hireUse)

    LoadingWait:begin(self)
    HttpRequest("ShopGoods", "GetShopGoodsInfo", {goods[1].modelId}, function(res)
        LoadingWait:ends()
        if res and res.Status == 0 then
            local price = res.Value[1]["CurrPrice"]
            local currentNUm = res.Value[1]["Num"]
            local maxCount = res.Value[1]["MaxNum"] - currentNUm
            if maxCount < 0 then
                maxCount = 999999
            end

            -- goods.resourcetypeSub
            -- goods.modelId
            -- 选择购买的数量
            local layer = require("Bag.GoodsCountInputLayer").new{
                title = TR("购买") .. ConfigFunc:getGoodsName(goods[1].modelId),
                goodsData = {
                    GoodsModelId = goods[1].modelId,
                },
                maxCount = maxCount,
                show = {
                    price = {
                        type  = ResourcetypeSub.eDiamond,
                        price = price
                    },
                    intro = {},
                },
                callback = function(status, num)
                    if status == 0 and num > 0 then
                        LoadingWait:begin(self)
                        HttpRequest("ShopGoods", "BuyGoods", {goods[1].modelId, num}, function(res)
                            LoadingWait:ends()
                            if res and res.Status == 0 then
                                ui.showFlashView{parent = self, text = TR("购买成功") }
                                local count = Ctrl.getItemCount{type = goods[1].resourcetypeSub, id = goods[1].modelId }
                                self.mLabelGoodsCount:setString(string.format("{%s}%s", "db_50016.png", count))
                            end
                        end)
                    end
                end
            }
            self:addChild(layer)
        end
    end)
end

-- 获得途径
function GGZJHeroHireLayer:onViewOutBtnClicked()
    --require("Config.GgzjConfig")
    --local goods = AnalysisStrResList(GgzjConfig.items[1].hireUse)
--
    --local layer = require("Common.MessageBoxLayer").new{
    --    title   = ConfigFunc:getGoodsName(goods[1].modelId) .. TR("获得途径"),
    --    bgImage = "c_43.png",
    --    DIYUiCallback = function(layer, bgSprite, bgSize)
    --        local scrViewWidth, scrViewHeight = bgSize.width - 100, bgSize.height - 195
    --        local tempScrView = cc.ScrollView:create(cc.size(scrViewWidth, scrViewHeight))
    --        tempScrView:setPosition(cc.p(45, 75));
    --        tempScrView:setDirection(ccui.ScrollViewDir.vertical)
    --        bgSprite:addChild(tempScrView)
--
    --        local tempLabel = ui.newLabel{
    --            text    = TR(),
    --            font    = _FONT_DEFAULT,
    --            size    = 30,
    --            color   = ColorList.ccBlack,
    --            align   = ui.TEXT_ALIGN_LEFT,
    --            valign  = ui.TEXT_VALIGN_TOP ,
    --            dimensions = cc.size(scrViewWidth - 40, 0)
    --        }
    --        tempLabel:setAnchorPoint(cc.p(0, 1))
    --        local tempSize = tempLabel:getContentSize()
--
    --        tempLabel:setPosition(cc.p(20, tempLabel:getContentSize().height))
    --        tempScrView:addChild(tempLabel)
    --        tempScrView:setContentSize(cc.size(tempSize.width,tempSize.height))
    --        tempScrView:setContentOffset(cc.p(0, scrViewHeight - tempLabel:getContentSize().height))
    --    end
    --}
    --self:addChild(layer)

    local goods = AnalysisStrResList(GgzjConfig.items[1].hireUse)
    ui.createVertScrollView(ConfigFunc:getGoodsName(goods[1].modelId) .. TR("获得途径"),function ( parent )
        local strList = {
            [1] = TR("1.直接购买"),
            [2] = TR("2.公会每日使用中级建设和高级建设可获得"),
            [3] = TR("3.每日任务130积分宝箱"),
            [4] = TR("4.公会商城每日购买"),
        }
        ui.createVertListView(strList,parent)
    end)
end

--[[----------------网络----------------]]--

-- 请求佣兵列表
function GGZJHeroHireLayer:requestList(type)
    LoadingWait:begin(self)

    HttpRequest("Guild",
        "GetGuildShare", nil, function(result)
            self:responseList(type, result)
        end)
end

function GGZJHeroHireLayer:responseList(type, result)
    LoadingWait:ends()

    if result and result.Status == 0 then
        self.mData[TabCtrlTag.eGuild] = {}
        for i, v in ipairs(result.Value["GuildShareInfo"] or {}) do
            if v["ShareId"] ~= result.Value["ShareId"] then
                if v.Lv <= NetworkResData:getPlayerInfo().Lv + GgzjConfig.items[1].hireLVDiffMax then
                    table.insert(self.mData[TabCtrlTag.eGuild], v)
                end
            end
        end

        table.sort(self.mData[TabCtrlTag.eGuild], function(a, b)
            return a.FAP > b.FAP
        end)

        self.mTabCtrl:reloadPage()
    end
end

-- 请求招募佣兵
function GGZJHeroHireLayer:requestHire(type, guid, heroId)
    LoadingWait:begin()

    HttpRequest("GGZJ", "Hire", {type, guid, heroId}, function(res)
        LoadingWait:ends()
        if res and res.Status == 0 then
            ------------------------- 引导 -------------------------
            self:nextStep(294)

            -- 是否需要跳过招将引导
            local needJumpOverGGZJSpecialGuide = true

            local specialGuideId, ordinal = GuideMng:getSpecialGuide()
            if specialGuideId then
                local eventId = GuideMng:getGuideEventID(specialGuideId)
                if eventId == 295 then -- 拖动上阵
                    -- 表示当前正在进行该引导
                    needJumpOverGGZJSpecialGuide = false
                end
            end

            if needJumpOverGGZJSpecialGuide then
                -- 跳过战斗失败招将的引导引导
                local maxOrdinal = #GuideRelation.items[21]
                GuideMng:setGuideOrdinal(21, maxOrdinal + 1)
            end
            -----------------------------------------------------

            ui.showFlashView{parent = self, text = TR("雇佣成功"), }
            local _ = self.mSuccessCallback and self.mSuccessCallback()
            self:removeFromParent(true)
        end
    end)
end


-- =============================== 新手引导相关逻辑 ============================
-- 纠正引导
--- 执行该页面当前的引导步骤
function GGZJHeroHireLayer:executeGuide()
    -- 如果当前步骤没有在该页面内，则不需要引导页面对象了
    if self.mGuideLayer then
        self.mGuideLayer:removeFromParent()
        self.mGuideLayer = nil
    end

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

    -- 是否有特殊引导
    local specialGuideId, ordinal = GuideMng:getSpecialGuide()
    if specialGuideId then
        local eventId = GuideMng:getGuideEventID(specialGuideId, ordinal)
        if eventId == 293 then -- 领取十个招募令
            LoadingWait:begin(self)
            HttpRequest("Player","GetStepCountReward", {eventId}, function(response)
                LoadingWait:ends()
                if response and (response.Status == 0 or response.Status == -1136) then   -- -1136表示已经领取过了
                    local tempOrdinal = GuideMng:getEventIdOrdinal(specialGuideId, eventId)
                    GuideMng:setGuideOrdinal(specialGuideId, tempOrdinal + 1)
                    -- 执行下一步
                    self:executeGuide()
                end
            end)
        elseif eventId == 294 then -- 招募神久夜
            if self.mCurTab ~= TabCtrlTag.eSystem then
                self.mTabCtrl:switchPage(TabCtrlTag.eSystem)
            end
            resource = AnalysisStrResList(GgzjConfig.items[1].highHireUse)[1]
            local cnt = NetworkResData:getGoodsCountByModelId(resource.modelId)
            dump(cnt, resource.count)
            if cnt >= resource.count then
                createGuideLayer(eventId)
            else
                -- 跳过该引导
                local maxOrdinal = #GuideRelation.items[specialGuideId]
                GuideMng:setGuideOrdinal(specialGuideId, maxOrdinal + 1)
            end
        end
    end
end

--- 获取引导的透明区域
--[[
-- 参数：
    eventId：事件ID
 ]]
function GGZJHeroHireLayer:getGuideCrystalRect(eventId)
    if eventId == 294 then
        if self.mShenJiuYeAnNiu then
            return getControlWorldSpaceRect(self.mShenJiuYeAnNiu)
        end
    end

    return cc.rect(0, 0, 0, 0)
end

--- 获取引导的点击区域
--[[
-- 参数：
    eventId：事件ID
 ]]
function GGZJHeroHireLayer:getClickRect(eventId)
    if eventId == 294 then
        if self.mShenJiuYeAnNiu then
            return getControlWorldSpaceRect(self.mShenJiuYeAnNiu)
        else
            LocalData:addErrorInfo("新手引导294，没有找到神久夜招募按钮")
        end
    end

    return cc.rect(0, 0, 0, 0)
end

--- 执行下一步引导
--[[
-- 参数：
    eventId：事件ID
 ]]
function GGZJHeroHireLayer:nextStep(eventId, guideId)
    if eventId == 294 then
        local specialGuideId, ordinal = GuideMng:getSpecialGuide()
        if specialGuideId then
            local curEventId = GuideMng:getGuideEventID(specialGuideId, ordinal)
            if eventId == curEventId then
                GuideMng:addGuideOrdinal(specialGuideId)
            end
        end
    end

    self:executeGuide()
end

return GGZJHeroHireLayer
