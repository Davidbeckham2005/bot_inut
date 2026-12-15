--[[
-- 文件名: UnchartedTerritoryMainScene.lua
-- 描述: 领地争夺入口页面
-- 创建人: wangzhi
-- 创建时间: 2017.08.10
--]]
require("Data.Rule")

-- 阵容位置
local FormationPos = {
    cc.p(640, 420), 
    cc.p(580, 310), 
    cc.p(520, 200),
    cc.p(420, 420), 
    cc.p(360, 310), 
    cc.p(300, 200),
    cc.p(210, 420), 
    cc.p(150, 310), 
    cc.p(90, 200)
}

-- 掠夺位置
local AttributePos = {
    cc.p(200, 360),
    cc.p(350, 360), 
    cc.p(500, 360),
    cc.p(650, 360), 
    cc.p(800, 360),
    cc.p(950, 360),  
}

local AttributePos3ge = {
    cc.p(200, 140),
    cc.p(350, 140), 
    cc.p(500, 140),
}

-- 阵容zoder
local FormationZoder = {1, 2, 3, 1, 2, 3, 1, 2, 3}

local UnchartedTerritoryMainScene = class("UnchartedTerritoryMainScene", function()
    return ui.newScene("UnchartedTerritoryMainScene")
end)

-- params:pageInfo -- 页面信息 请求完再进入
function UnchartedTerritoryMainScene:ctor(params)
	self.mMatchTime      = 0     -- 已经匹配时长
    self.mFormationItems = {}    -- 阵型节点
    self.mPageInfo       = params.pageInfo           -- 页信息
    self.mFormation      = params.pageInfo.Formation -- 布阵信息
    self.mStatus         = (params.pageInfo and (params.pageInfo.Status or (params.pageInfo.Info and params.pageInfo.Info.Status))) or 0    -- 玩家状态 0：初始状态 1：匹配状态 2：正在据守中
    self.AttributeItems  = {}    -- 拷贝人员节点 （拷贝弹窗里）
    self.mQuanList       = {}    -- 地上的圈
    self.mHeroInfoList   = {}    -- 人物信息列表

    dump(self.mPageInfo, "self.mPageInfo")

    -- 创建控件
    self:setUI()

    self:setInfoNodes()
    self:showTeamItems()

    if self:haveAttribute() then
        self:showAttribute()
    end
end

function UnchartedTerritoryMainScene:onEnter( ... )
    -- 注册匹配通知
    local event_node_1 = cc.Node:create()
    self:addChild(event_node_1)

    Notification:registerAutoObserver(event_node_1, function (node, info)
        self:getFightData(info)
    end, {EventsName.eUncharted})
end

function UnchartedTerritoryMainScene:setUI()
    -- 创建背景
    local layer = require("Common.ModalColorLayer").new({
        bgImage         = "ghfb_20.jpg",
        needDealMargin  = true,
        onCloseCallback = function ( ... )
            game.replaceScene(require("Home.HomeScene").new())
        end
    })
    self:addChild(layer)

    self.mBgLayer  = layer
    self.mBgSprite = layer.mBgSprite
    self.mBgSize   = layer.mBgSize
    local closeBtn = layer.mCloseButton

    -- 顶部标题
    local titleBgFrame = ui.newScale9Sprite("xshd_35.png")
    titleBgFrame:setContentSize(cc.size(self.mBgSize.width, 60))
    titleBgFrame:setPosition(cc.p(self.mBgSize.width / 2, self.mBgSize.height * 0.95))
    self.mBgSprite:addChild(titleBgFrame)

    -- 规则按钮
    local helpBtn = ui.newButton({
        normalImage = "ldzd_11.png",
        position    = cc.p(self.mBgSize.width * 0.9, self.mBgSize.height * 0.7),
        clickAction = function()
            ui.showRole(RuleDescription.eUncharted)
        end
    })
    self.mBgSprite:addChild(helpBtn)

    -- 关闭按钮
    if not tolua.isnull(closeBtn) then
        closeBtn:setClickAction(function()
            if self.mStatus == 1 then
                local messageBox = require("Common.MessageBoxLayer").new({
                    bgImage       = "c_43.png",
                    closeBtnImage = "c_15.png",
                    content       = TR("匹配中，退出页面将自动取消匹配"),
                    title         = TR("提示"),
                    leftBtnTitle  = TR("确认"),
                    rightBtnTitle = TR("取消"),
                    leftBtnCallback = function()
                        -- 取消匹配
                        self:matchBtnClicked(function()
                            game.replaceScene(require("Home.HomeScene").new())
                            end)
                    end,
                    rightBtnCallback = function(target)
                        target:removeFromParent()
                    end,
                })
                self:addChild(messageBox)
            else
                game.replaceScene(require("Home.HomeScene").new())
            end
        end)
    end

    -- 商店按钮
    local storeBtn = ui.newButton({
        normalImage = "ldzd_10.png",
        position    = cc.p(self.mBgSize.width * 0.9, self.mBgSize.height * 0.5),
        clickAction = function()
            print("商店按钮")
            self:addChild(require("Uncharted.UnchartedShopLayer").new())
        end
    })
    self.mBgSprite:addChild(storeBtn)

    -- 排行榜按钮
    local rankBtn = ui.newButton({
        normalImage = "ldzd_13.png",
        position    = cc.p(self.mBgSize.width * 0.7, self.mBgSize.height * 0.2),
        clickAction = function()
            print("排行榜按钮")
            self:addChild(require("Uncharted.UnchartedPrestigeRankLayer").new())
        end
    })
    self.mBgSprite:addChild(rankBtn)

    -- 眼睛按钮
    local checkBox = ccui.CheckBox:create()
    checkBox:loadTextureBackGround("ldzd_26.png")
    checkBox:loadTextureBackGroundSelected("ldzd_26.png")
    checkBox:loadTextureFrontCross("ldzd_27.png")
    checkBox:setPosition(self.mBgSize.width * 0.9, self.mBgSize.height * 0.33)
    self.mBgSprite:addChild(checkBox)

    checkBox:addEventListener(function( instance,event )
        -- body
        if event == 0 then
            for k, v in ipairs(self.mHeroInfoList) do
                if not tolua.isnull(v) then
                    v:setVisible(false)
                end
            end
        else
            for k, v in ipairs(self.mHeroInfoList) do
                if not tolua.isnull(v) then
                    v:setVisible(true)
                end
            end
        end
    end)
end

-- 设置页面信息
function UnchartedTerritoryMainScene:setInfoNodes()
    local info     = (self.mPageInfo and self.mPageInfo.Info) or {}
    local mapId    = info.MapId or 1
    local mapModel = (UnchartedMapModel and UnchartedMapModel.items and UnchartedMapModel.items[mapId]) or {}
    local mapPic   = (mapModel.pic and string.len(mapModel.pic) ~= 0) and mapModel.pic or "xshd_37.jpg"
    local matchBtnName = {TR("搜索"), TR("取消搜索"), TR("据守中")} -- self.mStatus 0：初始状态 1：匹配状态 2：正在据守中
    local goalstr  = self:getGoalStr()

    -- 背景图
    if not tolua.isnull(self.mBgSprite) then
        self.mBgSprite:setTexture(mapPic)
        self.mBgSprite:setTextureRect(cc.rect(0, 0, 1136, 640))
    end

    -- 匹配按钮
    self.mMatchBtn = ui.newButton({
        normalImage = "c_7.png",
        text        = matchBtnName[self.mStatus+1] or "",
        position    = cc.p(self.mBgSize.width * 0.9, self.mBgSize.height * 0.2),
        clickAction = function()
            self:matchBtnClicked()
        end
    })
    self.mBgSprite:addChild(self.mMatchBtn)

    -- 匹配时间
    if self.mStatus == 1 then
        self:showMatchTimeNode()
    end

    -- 据守中
    if self.mStatus == 2 then
        self.mMatchBtn:setEnabled(false)
    end

    -- 标题文字
    local titleLabel = ui.newLabel{
        text        = mapModel.name or "",
        x           = self.mBgSize.width * 0.45,
        y           = titleBgPosY,
        font        = _FONT_PANGWA,
        size        = 30,
        color       = ColorList.ccGold,
        needOutLine = true,
    }
    titleLabel:setPosition(cc.p(self.mBgSize.width / 2, self.mBgSize.height * 0.95))
    self.mBgSprite:addChild(titleLabel)

    -- 当前威望
    local prestigeSprite = cc.Scale9Sprite:create("dwdh_19.png")
    prestigeSprite:setPreferredSize(cc.size(270, 50))
    prestigeSprite:setPosition(cc.p(self.mBgSize.width * 0.7, self.mBgSize.height * 0.33))
    self.mBgSprite:addChild(prestigeSprite)

    local curPrestige = tonumber(info.Prestige) or 0
    local curStar     = tonumber(info.Star) or 0
    local upLvStars   = tonumber(mapModel.upLvStarsNum) or 0
    local territoryN  = tonumber(mapModel.territoryNum) or -1

    -- 当前威望
    local prestigeLabel = ui.newLabel({
        text        = string.format(TR("当前威望:{FBFE00}%d"), curPrestige),
        x           = self.mBgSize.width * 0.7,
        y           = self.mBgSize.height * 0.33,
        font        = _FONT_PANGWA,
        size        = 26,
        color       = ColorList.ccWhite,
        needOutLine = true,
    })
    self.mBgSprite:addChild(prestigeLabel)

    -- 当前星星
    for k = 1, upLvStars do
        local star
        if k <= curStar then
            star = cc.Sprite:create("star1.png")
        else
            star = cc.Sprite:create("star2.png")
        end
        star:setPosition(cc.p(k*50+250, self.mBgSize.height * 0.1))
        self.mBgSprite:addChild(star)
    end

    -- 领地争夺按钮
    if territoryN >= 0 then
        local mapBtn = ui.newButton({
            normalImage = "ldzd_12.png",
            position    = cc.p(self.mBgSize.width * 0.58, self.mBgSize.height * 0.2),
            clickAction = function()
                if self.mStatus == 1 then
                    local messageBox = require("Common.MessageBoxLayer").new({
                        bgImage       = "c_43.png",
                        closeBtnImage = "c_15.png",
                        content       = TR("匹配中，退出页面将自动取消匹配"),
                        title         = TR("提示"),
                        leftBtnTitle  = TR("确认"),
                        rightBtnTitle = TR("取消"),
                        leftBtnCallback = function()
                            -- 取消匹配
                            self:matchBtnClicked(function()
                                print("前往领地map")
                                game.replaceScene(require("Uncharted.UnchartedTerritoryMapScene").new({mapId=mapId}), "CCtransitionCrossFade", 0.15)
                            end)
                        end,
                        rightBtnCallback = function(target)
                            target:removeFromParent()
                        end,
                    })
                    self:addChild(messageBox)
                else
                    print("前往领地map")
                    game.replaceScene(require("Uncharted.UnchartedTerritoryMapScene").new({mapId=mapId}), "CCtransitionCrossFade", 0.15)
                end
            end
        })
        self.mBgSprite:addChild(mapBtn)
    end

    -- 胜场宝箱
    if true then
        self.mRewardBtn = ui.newButton({
            normalImage = "c_262.png",
            position    = cc.p(self.mBgSize.width * 0.77, self.mBgSize.height * 0.72),
            clickAction = handler(self, self.rewardBtnClicked),
        })
        self.mBgSprite:addChild(self.mRewardBtn)

        local redDot = ui.createBubble({
            hintStr = "",
            needFlash = true,
        })
        redDot:setPosition(Adapter.AutoPos(65, 60))

        self.mRewardBtn:addChild(redDot)
        self.mRewardBtn.redDot = redDot

        self.mRewardBtn.refresh = function()
            local curInfo  = (self.mPageInfo and self.mPageInfo.Info) or {}
            local doneid   = tostring(curInfo.Reward or "")
            local winNum   = tonumber(curInfo.WinNum) or 0
            local donelist = string.split(doneid, ",")
            local rewardRelation  = {}
            local rewardRelation2 = {}
            local nowNeed  = 0

            for k, v in pairs(UnchartedNumRewardRelation.items) do
                table.insert(rewardRelation, v)
            end

            table.sort(rewardRelation, function(a, b)
                return a.num < b.num
                end)

            for k, v in ipairs(rewardRelation) do
                local done = false

                for _, value in ipairs(donelist) do
                    if tonumber(value) == v.num then
                        done = true
                    end
                end

                if not done then
                    table.insert(rewardRelation2, v)
                end
            end

            table.sort(rewardRelation2, function(a, b)
                return a.num < b.num
                end)

            if next(rewardRelation2) ~= nil then
                nowNeed  = rewardRelation2[next(rewardRelation2)].num
                titleStr = string.format(TR("%d胜宝箱"), nowNeed)

                if winNum < nowNeed then
                    if not tolua.isnull(self.mRewardBtn.redDot) then
                        self.mRewardBtn.redDot:setVisible(false)
                    end
                else
                    if not tolua.isnull(self.mRewardBtn.redDot) then
                        self.mRewardBtn.redDot:setVisible(true)
                    end
                end
            else
                if not tolua.isnull(self.mRewardBtn) then
                    self.mRewardBtn:setVisible(false)
                end
            end
        end

        self.mRewardBtn.refresh()
    end

    -- 再获胜xx场领取宝箱 9.13添加
    self.mGoalSprite = cc.Scale9Sprite:create("dwdh_19.png")
    self.mGoalSprite:setPreferredSize(cc.size(290, 35))
    self.mGoalSprite:setPosition(cc.p(self.mBgSize.width * 0.77, self.mBgSize.height * 0.8))
    self.mBgSprite:addChild(self.mGoalSprite)

    if string.len(goalstr) > 0 then
        -- 当前威望 
        self.mGoalLabel = ui.newLabel({
            text        = goalstr,
            x           = self.mBgSize.width * 0.77,
            y           = self.mBgSize.height * 0.8,
            font        = _FONT_PANGWA,
            size        = 24,
            color       = ColorList.ccWhite,
            needOutLine = true,
        })
        self.mBgSprite:addChild(self.mGoalLabel)
    else
        self.mGoalSprite:setVisible(false)
    end
end

-- 显示队伍
function UnchartedTerritoryMainScene:showTeamItems(needAction, reBuild)
    if reBuild then
        for k, v in ipairs(self.mFormationItems) do
            if not tolua.isnull(v) then
                v:removeFromParent()
            end
        end

        self.mFormationItems = {}

        for k, v in ipairs(self.mQuanList) do
            if not tolua.isnull(v) then
                v:removeFromParent()
            end
        end

        self.mQuanList = {}
    end

    -- 阵容
    for formationIndex = 1, 9 do
        local slotId      = self.mFormation["Formation"..formationIndex]  -- 阵容id
        local item        = self.mFormationItems[formationIndex]          -- 阵容节点控件
        local pos         = FormationPos[formationIndex]                  -- 位置
        local PosName     = formationIndex <= 6 and formationIndex .. TR("号位") or TR("佣兵") 

        if not item then
            ---------------- 不加入item容器 ----------------
            -- 地上的圈
            local quanSprite = ui.newSprite("bz_1.png")
            quanSprite:setScale(0.7)
            quanSprite:setAnchorPoint(0.5, 0)
            quanSprite:setPosition(pos.x, pos.y-90)
            self.mBgSprite:addChild(quanSprite)

            -- 圈上的字
            local indexLabel = ui.newLabel({
               text         = PosName,
               size         = 28,
               outlineColor = ColorList.ccOutline,
               outlineSize  = 2,
               font         = _FONT_BUTTON,
               needOutLine  = true,
            })
            indexLabel:setPosition(113, 42)
            quanSprite:addChild(indexLabel)

            table.insert(self.mQuanList, quanSprite)
            ------------------------------------------------
            -- 人
            item = self:createItem(formationIndex)
            item:setPosition(pos.x, pos.y)
            self.mBgSprite:addChild(item, 2)
            self.mFormationItems[formationIndex] = item

            -- 触摸
            item.formationIndex = formationIndex
            item.slotIndex      = slotId
            self:registerDragTouch(item, self.mBgSprite)
        else
            if item.refresh then
                item.refresh(formationIndex)
            end

            if needAction then
                local moveAction = cc.MoveTo:create(0.1, cc.p(pos.x, pos.y))
                item:runAction(cc.EaseSineOut:create(moveAction))
            end
        end
    end
end

-- 为拖动注册触摸事件
function UnchartedTerritoryMainScene:registerDragTouch(node, parent)
    local posOffset = {}
    node:addTouchEventListener(function(sender, eventType)
        local index = node.formationIndex

        if eventType == ccui.TouchEventType.moved then
            -- 正在拖动
            local touchPos = sender:getTouchMovePosition()
            touchPos = parent:convertToNodeSpace(touchPos)
            node:setPosition(touchPos.x - posOffset.x, touchPos.y - posOffset.y)
        elseif eventType == ccui.TouchEventType.began then
            -- 开始拖动
            local touchPos = sender:getTouchBeganPosition()
            touchPos = parent:convertToNodeSpace(touchPos)
            posOffset.x = touchPos.x - FormationPos[index].x
            posOffset.y = touchPos.y - FormationPos[index].y

            node:setLocalZOrder(4)
        else
            -- 拖动结束
            local touchPos = sender:getTouchEndPosition()
            touchPos = parent:convertToNodeSpace(touchPos)

            local x = touchPos.x - posOffset.x - FormationPos[index].x
            local y = touchPos.y - posOffset.y - FormationPos[index].y
            local square = x*x + y*y

            local index1 = index
            local index2 = index

            local doChange = false
            if square > 8100 then
                -- 生成中心点
                local centerPos = {
                    x = touchPos.x - posOffset.x,
                    y = touchPos.y - posOffset.y,
                }
                -- 判断当前阵型中的位置
                for i, config in ipairs(FormationPos) do
                    if i ~= index then
                        local boundingBox = self.mFormationItems[i]:getBoundingBox()
                        if cc.rectContainsPoint(boundingBox, centerPos) then
                            -- 进行交换
                            index2 = i

                            if self:exchangeFormation(index, i) then
                                self:showTeamItems(true)
                                return
                            else
                                doChange = true
                                self:requestFormationChange(index, i)
                                break
                            end
                        end
                    end
                end
            elseif node.click and square < 36 then
                node.click()
            end

            if not doChange then
                self:showTeamItems(true)
            end
        end
    end)
    node:setTouchEnabled(true)
end

-- 阵型节点
function UnchartedTerritoryMainScene:createItem(formationIndex)
    local slotInfo      = NetworkResData:getFormationInfo(true).SlotInfos
    local slotModelList = {}
    local width, height = 150, 160
    local pos           = FormationPos[formationIndex]
    local slotId        = self.mFormation["Formation"..formationIndex] -- 阵容id
    local heroModelId   = 0                                            -- 英雄模型id
    local step          = 0
    local isShiHun      = false                                        -- 失魂的人？

    if slotId <= 6 then
        local heroId   = slotInfo[slotId].HeroId
        local heroInfo = NetworkResData:getHero(heroId)

        heroModelId = slotInfo[slotId].HeroModelId
        step        = heroInfo.Step
    else
        for _, bute in ipairs(self.mPageInfo.Attribute) do
            if bute.Formation == slotId then
                heroModelId = bute.HeroModelId
                step        = bute.Step
                isShiHun    = true
            end
        end
    end

    -- 创建Item容器
    local item = ccui.Layout:create()
    item:setAnchorPoint(cc.p(0.5, 0.5))

    if heroModelId == 0 then
        return item
    end

    -- 设置大小
    item:setContentSize(width, height)

    -- 配置
    local model = HeroModel.items[heroModelId]

    -- 英雄
    local hero = figure.createFigure({
        heroModelID = model.ID,
        parent      = item,
        position    = cc.p(width*0.5, 20),
        scale       = 0.4
        })

    item.refresh = function(index)
        item:setLocalZOrder(FormationZoder[index])
    end

    -- 名称
    local bgSprite = cc.Sprite:create("jchd_5.png")
    bgSprite:setPosition(50, 400)
    bgSprite:setScale(0.8)
    bgSprite:setPosition(width/2, height)
    item:addChild(bgSprite)

    local namelabel = ui.newLabel({
       text  = model.name .. string.format("+%s", step),
       size  = 26,
       color = GetColorByQuality(model.quality, 1,true),
    })
    namelabel:setPosition(bgSprite:getContentSize().width/2, bgSprite:getContentSize().height/2)
    bgSprite:addChild(namelabel)

    -- 失魂
    if isShiHun then 
        local sprite = cc.Sprite:create("ldzd_28.png")
        sprite:setScale(0.85)
        sprite:setPosition(bgSprite:getContentSize().width/2, bgSprite:getContentSize().height + 15)
        bgSprite:addChild(sprite)
    end

    table.insert(self.mHeroInfoList, bgSprite)

    item.refresh(formationIndex)

    return item
end

-- 位置互换
function UnchartedTerritoryMainScene:exchangeFormation(formationIndex1, formationIndex2)
    local item1 = self.mFormationItems[formationIndex1]
    local item2 = self.mFormationItems[formationIndex2]

    if self.mStatus == 1 then
        ui.showFlashView({parent = self, text = TR("匹配中不能布阵")})
        return true
    end

    if (item1.slotIndex == 1 and formationIndex2 >= 7)
        or (item2.slotIndex == 1 and formationIndex1 >= 7) then
        ui.showFlashView({parent = self, text = TR("主角不能下阵")})
        return true
    end

    --
    self.mFormationItems[formationIndex1] = item2
    self.mFormationItems[formationIndex2] = item1

    --
    self.mFormation["Formation"..formationIndex1] = item2.slotIndex
    self.mFormation["Formation"..formationIndex2] = item1.slotIndex

    --
    item1.formationIndex = formationIndex2
    item2.formationIndex = formationIndex1

    return
end

-- 开始匹配时间
function UnchartedTerritoryMainScene:showMatchTimeNode( ... )
    if not tolua.isnull(self.mMatchTimeNode) then
        self.mMatchTimeNode:removeFromParent()
        self.mMatchTimeNode = nil
    end

    -- 匹配时间
    self.mMatchTimeNode = cc.Scale9Sprite:create("dwdh_19.png")
    self.mMatchTimeNode:setPreferredSize(cc.size(250, 80))
    self.mMatchTimeNode:setAnchorPoint(1, 0)
    self.mMatchTimeNode:setPosition(cc.p(self.mBgSize.width + 250, 10))
    self.mBgSprite:addChild(self.mMatchTimeNode)

    -- 匹配时间label
    local matchTimeLabel = ui.newLabel{
        text   = string.format(TR("匹配中%s\n已匹配时间:%s"), ".", formatTime(self.mMatchTime)),
        align  = ui.TEXT_ALIGN_CENTER,
        valign = ui.TEXT_VALIGN_CENTER,
        size   = 24,
        font   = _FONT_PANGWA,
        x      = 125, 
        y      = 40
    }
    self.mMatchTimeNode:addChild(matchTimeLabel, 1 , 1)

    -- 开始计时
    schedule(self.mMatchTimeNode, function(target)
        self.mMatchTime = self.mMatchTime + 1
        local dotList = {".", "..", "..."}
        local label   = target:getChildByTag(1)

        if not tolua.isnull(label) then
            label:setString(string.format(TR("匹配中%s\n已匹配时间:%s"), dotList[self.mMatchTime%3+1], formatTime(self.mMatchTime)))
        end
    end, 1.0)

    -- 出场效果
    local actionArray = {
        cc.MoveTo:create(0.2, cc.p(self.mBgSize.width, 10)),
        cc.CallFunc:create(function(target)
            self.mMatchBtn:setEnabled(true)
        end)
    }

    self.mMatchTimeNode:runAction(cc.Sequence:create(actionArray))
end

-- 是否有可拷贝队员
function UnchartedTerritoryMainScene:haveAttribute( ... )
    -- body
    local list = self.mPageInfo.Attribute

    if next(list) == nil then return end

    for k, v in ipairs(list) do
        if v.Formation<=0 then
            return true
        end
    end

    return
end

-- 展示可拷贝队员弹窗
function UnchartedTerritoryMainScene:showAttribute( ... )
    local layer  = CCLayerExtend.extend(require("Common.ModalColorLayer").new({
        bgImage       = "c_36.png",
        title         = TR("失败了！没关系，请大佬来帮忙"),
        useBgAsParent = true,
    }))
    self:addChild(layer)

    -- 背景图
    local bgSprite = layer.mBgSprite
    self.mPopBgSprite = bgSprite

    self.mPopLayer = layer

    -- 胜利队伍
    local tempSprite, tempLabel = ui.createLabelWithBg({
        bgFilename = "c_20.png",
        labelStr   = TR("胜利队伍"),
        fontSize   = 28,
        color      = cc.c3b(0xFF, 0xFF, 0xFF),
        alignType  = ui.TEXT_ALIGN_CENTER,
        valignType = ui.TEXT_VALIGN_BOTTOM,
        offsetRateY = 0.4,
        needOutLine = true,
    })
    tempSprite:setPosition(cc.p(250, 440))
    bgSprite:addChild(tempSprite)

    -- 拖动可选择抢夺目标
    local tempSprite, tempLabel = ui.createLabelWithBg({
        bgFilename = "c_20.png",
        labelWidth = 300,
        labelStr   = TR("拖动可选择抢夺目标"),
        fontSize   = 28,
        color      = cc.c3b(0xFF, 0xFF, 0xFF),
        alignType  = ui.TEXT_ALIGN_CENTER,
        valignType = ui.TEXT_VALIGN_BOTTOM,
        offsetRate = 0.4,
        offsetRateY = 0.4,   
        needOutLine = true,
    })
    tempSprite:setPosition(cc.p(250, 240))
    bgSprite:addChild(tempSprite)
    
    for k=1, 3, 1 do 
        local heroModelId
        local tempHeroNode = require("Common.CardNode").new({})
        tempHeroNode:setPosition(AttributePos3ge[k])
        bgSprite:addChild(tempHeroNode)

        for _, v in ipairs(self.mPageInfo.Attribute) do
            if v.Formation == k+6 then
                heroModelId = v.HeroModelId
            end
        end

        if not heroModelId then
            tempHeroNode:setEmpty({CardShowAttr.eBorder}, "c_1.png", "c_58.png")
        else
            tempHeroNode:setHero({HeroModelId = heroModelId}, {CardShowAttr.eBorder})
        end
    end

    self:showAttributeItems()
end

-- 可拷贝item
function UnchartedTerritoryMainScene:showAttributeItems(needAction, ignoreIndex)
    local posIndex = 1

    for index = 1, 6 do
        local item        = self.AttributeItems[index]    -- 阵容节点控件
        local heroModelId -- 英雄模型id
        local step        = 0

        for k, v in ipairs(self.mPageInfo.Attribute) do
            if -(v.Formation) == index then
                heroModelId = v.HeroModelId
                step        = v.Step
            end
        end

        if not item then
            local heroModel = HeroModel.items[heroModelId]

            if heroModel then 
                local params = {
                    resourceTypeSub = ResourcetypeSub.eHero,
                    modelId       = heroModelId,
                    cardShowAttrs = {CardShowAttr.eName, CardShowAttr.eBorder}, -- 卡牌上需要显示的属性，枚举 CardShowAttr 值的集合
                    isTouch       = false
                }
                local item, card = createCardNode(params)
                item:setCardStep(step)

                self.AttributeItems[index] = item
                item:setPosition(AttributePos[posIndex])
                self.mPopBgSprite:addChild(item)

                -- 触摸
                item.formationIndex = posIndex
                item.heroModel      = heroModelId
                item.step           = step
                self:registerDragTouch2(item, self.mPopBgSprite)

                posIndex = posIndex + 1
            end
        else
            if item.refresh then
                item.refresh(formationIndex)
            end

            if needAction then
                local moveAction = cc.MoveTo:create(0.1, AttributePos[posIndex])
                posIndex = posIndex + 1
                item:runAction(cc.EaseSineOut:create(moveAction))
            end
        end
    end
end

-- 判断是不是 不能拷贝
function UnchartedTerritoryMainScene:CanntCopy(heroModel, formationIndex)
    if HeroModel.items[heroModel].quality < 15 then
        ui.showFlashView({parent = self, text = TR("资质15以上的英雄才能掠夺")})
        return true
    end

    local attribute = self.mPageInfo and self.mPageInfo.Attribute
    for k, v in ipairs(attribute) do
        if (v.Formation >= 0) and 
            (v.Formation ~= formationIndex) and
            (v.HeroModelId == heroModel) then
            
            ui.showFlashView({parent = self, text = TR("不能上阵相同的人物")})
            return true            
        end
    end

    return
end

-- 为拖动注册触摸事件
function UnchartedTerritoryMainScene:registerDragTouch2(node, parent)
    local posOffset = {}
    node:addTouchEventListener(function(sender, eventType)
        local index = node.formationIndex

        if eventType == ccui.TouchEventType.moved then
            -- 正在拖动
            local touchPos = sender:getTouchMovePosition()
            touchPos = parent:convertToNodeSpace(touchPos)
            node:setPosition(touchPos.x - posOffset.x, touchPos.y - posOffset.y)
        elseif eventType == ccui.TouchEventType.began then
            -- 开始拖动
            local touchPos = sender:getTouchBeganPosition()
            touchPos = parent:convertToNodeSpace(touchPos)
            posOffset.x = touchPos.x - AttributePos[index].x
            posOffset.y = touchPos.y - AttributePos[index].y

            node:setLocalZOrder(4)
        else
            -- 拖动结束
            local touchPos = sender:getTouchEndPosition()
            touchPos = parent:convertToNodeSpace(touchPos)

            local x = touchPos.x - posOffset.x - AttributePos[index].x
            local y = touchPos.y - posOffset.y - AttributePos[index].y
            local square = x*x + y*y

            if square > 8100 then
                -- 生成中心点
                local centerPos = {
                    x = touchPos.x - posOffset.x,
                    y = touchPos.y - posOffset.y,
                }
                -- 判断当前阵型中的位置
                for i, config in ipairs(AttributePos3ge) do
                    local boundingBox = cc.rect(config.x-50, config.y-50, 100, 100)

                    if cc.rectContainsPoint(boundingBox, centerPos) then
                        if self:CanntCopy(node.heroModel, i+6) then
                            self:showAttributeItems(true)
                            return
                        else
                            local name = HeroModel.items[node.heroModel].name
                            local step = node.step

                            self.mMessageBoxLayer = require("Common.MessageBoxLayer").new({
                                bgImage = "c_43.png",
                                title   = TR("提示"),
                                closeBtnImage  = "",
                                leftBtnTitle   = TR("确定"),
                                rightBtnTitle  = TR("取消"),
                                content        = string.format(TR("确定要掠夺：%s+%d?"), name, step),
                                leftBtnCallback = function(target)
                                    if self.mMessageBoxLayer then
                                        self.mMessageBoxLayer:removeFromParent()
                                        self.mMessageBoxLayer = nil
                                    end

                                    self:requestFormationCopy(node.heroModel, i+6)
                                end,
                                rightBtnCallback = function(target)
                                    if self.mMessageBoxLayer then
                                        self.mMessageBoxLayer:removeFromParent()
                                        self.mMessageBoxLayer = nil
                                    end
                                end,
                            })
                            self:addChild(self.mMessageBoxLayer)
                            break
                        end
                    end
                end
            elseif node.click and square < 36 then
                node.click()
            end

            self:showAttributeItems(true)
        end
    end)
    node:setTouchEnabled(true)
end

-- 胜利宝箱
function UnchartedTerritoryMainScene:rewardBtnClicked()
    local doneid   = self.mPageInfo.Info.Reward
    local winNum   = self.mPageInfo.Info.WinNum
    local donelist = string.split(doneid, ",")
    local rewardRelation  = {}
    local rewardRelation2 = {}
    local nowNeed  = 0
    local boxMess  = ""
    local titleStr = ""

    for k, v in pairs(UnchartedNumRewardRelation.items) do
        table.insert(rewardRelation, v)
    end

    table.sort(rewardRelation, function(a, b)
        return a.num < b.num
        end)

    for k, v in ipairs(rewardRelation) do
        local done = false

        for _, value in ipairs(donelist) do
            if tonumber(value) == v.num then
                done = true
            end
        end

        if not done then
            table.insert(rewardRelation2, v)
        end
    end

    table.sort(rewardRelation2, function(a, b)
        return a.num < b.num
        end)

    if next(rewardRelation2)~= nil then
        nowNeed  = rewardRelation2[next(rewardRelation2)].num
        titleStr = string.format(TR("%d胜宝箱"), nowNeed)

        if winNum < nowNeed then
            boxMess = string.format(TR("再获胜%d场，可领取奖励"), nowNeed-winNum)
        else
            boxMess = TR("点击领取")
        end

        local reward   = AnalysisStrResList(UnchartedNumRewardRelation.items[nowNeed].reward)
        local useTabel = {}
        useTabel.BaseGetResource = {}

        -- 偷懒 构造BaseGetGameResourceList格式 暂时就添加个道具类型
        for k, v in ipairs(reward) do
            if v.resourcetypeSub == ResourcetypeSub.eFunctionProps then
                if not useTabel.BaseGetResource.Goods then useTabel.BaseGetResource.Goods = {} end

                local item = {}
                item.ResourceTypeSub = v.resourcetypeSub
                item.GoodsModelId = v.modelId
                item.Num = v.count

                table.insert(useTabel.BaseGetResource.Goods, item)
            end
        end

        local MessageBoxLayer
        MessageBoxLayer = require("Common.MessageBoxLayer").new({
            bgImage = "c_43.png",
            title   = titleStr,
            closeBtnImage = "",
            middleBtnTitle = TR("确定"),
            middleBtnCallback = function(target)
                if winNum < nowNeed then
                    if MessageBoxLayer then
                        MessageBoxLayer:removeFromParent()
                        MessageBoxLayer = nil
                    end
                else
                    if MessageBoxLayer then
                        MessageBoxLayer:removeFromParent()
                        MessageBoxLayer = nil
                    end

                    self:requestReward(nowNeed)
                end
            end,
        })
        self:addChild(MessageBoxLayer)
        MessageBoxLayer:showGetGameResoureList(useTabel, boxMess, nil,
            function( ... )
                -- body
            end
        )
    end
end

-- 目标字符串
function UnchartedTerritoryMainScene:getGoalStr()
    local doneid   = self.mPageInfo.Info.Reward
    local winNum   = self.mPageInfo.Info.WinNum
    local donelist = string.split(doneid, ",")
    local rewardRelation  = {}
    local rewardRelation2 = {}
    local nowNeed  = 0
    local goalStr  = ""

    for k, v in pairs(UnchartedNumRewardRelation.items) do
        table.insert(rewardRelation, v)
    end

    table.sort(rewardRelation, function(a, b)
        return a.num < b.num
        end)

    for k, v in ipairs(rewardRelation) do
        local done = false

        for _, value in ipairs(donelist) do
            if tonumber(value) == v.num then
                done = true
            end
        end

        if not done then
            table.insert(rewardRelation2, v)
        end
    end

    table.sort(rewardRelation2, function(a, b)
        return a.num < b.num
        end)

    if next(rewardRelation2)~= nil then
        nowNeed  = rewardRelation2[next(rewardRelation2)].num
        if winNum < nowNeed then
            goalStr = string.format(TR("再获胜%d场，可领取奖励"), nowNeed-winNum)
        else
            goalStr = TR("点击领取")
        end
    end

    return goalStr
end

-- 显示对阵信息动画
function UnchartedTerritoryMainScene:showFightInfo(left, right, callback)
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
            text        = TR("战斗力"),
            size        = 22,
            font        = _FONT_PANGWA,
            needOutLine = true,
        }
        tempLabel:setAnchorPoint(cc.p(0, 0.5))
        tempLabel:setPosition(cc.p(70 + offsetX, tempSize.height * 0.2))
        parent:addChild(tempLabel)

        tempSprite = ui.createLabelWithBg{
            bgFilename  = "c_12.png",
            labelStr    = info.FAP,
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
        local tempHeroModel = HeroModel.items[info.HeroModelId] or HeroModel.items[12011004]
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

--------------------网络相关--------------------------------- 
-- 匹配按钮点击事件
function UnchartedTerritoryMainScene:matchBtnClicked(callback)
    local mapId = self.mPageInfo.Info and self.mPageInfo.Info.MapId

    if self.mStatus ~= 1 then
        LoadingWait:begin(self)
        HttpRequest("Uncharted", "Match", {mapId}, function( response )
            LoadingWait:ends()
            if response and response.Status == 0 then
                dump(response, "response")
                if not tolua.isnull(self.mMatchBtn) then
                    self.mMatchBtn:setTitleText(TR("取消搜索"))
                    self.mMatchBtn:setEnabled(false)
                end

                -- 修改状态
                self.mStatus = 1 

                -- 匹配计时
                self:showMatchTimeNode()

                if callback then
                    callback()
                end
            end        
        end)
    else
        HttpRequest("Uncharted", "CancelMatch", params, function(response)
            LoadingWait:ends()
            dump(response, "response")
            if response and response.Status == 0 then
                if not tolua.isnull(self.mMatchBtn) then
                    self.mMatchBtn:setTitleText(TR("搜索"))
                    self.mMatchBtn:setEnabled(false)
                end

                -- 修改状态
                self.mStatus = 0 

                if not tolua.isnull(self.mMatchTimeNode) then
                    local actionArray = {
                        cc.MoveTo:create(0.2, cc.p(self.mBgSize.width + 250, 10)),
                        cc.CallFunc:create(function(target)
                            self.mMatchTimeNode:removeFromParent()
                            self.mMatchTimeNode=nil
                            self.mMatchBtn:setEnabled(true)
                        end)
                    }

                    self.mMatchTimeNode:runAction(cc.Sequence:create(actionArray))
                end

                self.mMatchTime  = 0
            end

            if callback then
                callback()
            end
        end)
    end
end

-- 布阵
function UnchartedTerritoryMainScene:requestFormationChange(formationIndex1, formationIndex2)
    local params = {}

    -- 组装参数
    for i = 1, 9, 1 do
        table.insert(params, self.mFormation["Formation"..i])
    end

    LoadingWait:begin(self)
    HttpRequest("Uncharted", "Formation", params, function(response)
        LoadingWait:ends()
        if response and response.Status == 0 then
            self.mFormation = response.Value.Formation

            self:showTeamItems(true)
        else
            -- 换回来
            self:exchangeFormation(formationIndex1, formationIndex2)
            self:showTeamItems(true)
        end        
    end)
end

-- 查战报
function UnchartedTerritoryMainScene:getFightData(info)

    LoadingWait:begin(self)
    HttpRequest("Uncharted", "GetFightInfo", {info.BattleReportId}, function(response)
        LoadingWait:ends()
        if response and response.Status == 0 then
            local playerInfo = NetworkResData:getPlayerInfo()
            local serverInfo = NetworkResData:getServerInfo()
            self:showFightInfo(
                {   -- 左边信息
                    ServerName  = serverInfo["ServerName"],
                    FAP         = playerInfo["FAP"],
                    Name        = playerInfo["PlayerName"],
                    Lv          = playerInfo["Lv"],
                    HeroModelId = playerInfo["HeadImageId"],
                    FashionModelId = playerInfo["FashionModelId"],
                },
                {
                    ServerName  = info.TargetZone,
                    FAP         = info.FAP,
                    Name        = info.TargetName,
                    Lv          = info.TargetLv,
                    HeroModelId = info.TargetHeadImageId,
                    FashionModelId = info.TargetFashionModelId,
                },
                function ( ... )
                    local fightInfo  = cjson.decode(response.Value.FightInfo)
                    local isWinFight = response.Value.GameResult
                    local mapId_     = self.mPageInfo.Info and self.mPageInfo.Info.MapId

                    local display = getBattleDisplayInfo(BattleType.eUncharted)
                    require("ComBattle.BattleEntry"):startBattle({
                        data        = fightInfo,
                        mapId       = ConfigFunc:getBattleNodeBgList(),
                        skip        = display.skip,
                        tuoguan     = display.tuoguan,
                        skill       = display.skill,
                        callback    = function(result)
                            -- 根据本地结果设置下胜利或者失败
                            info.IsWinFight = isWinFight
                            -- 重播信息
                            info.FightInfo  = fightInfo
                            -- 地图id
                            info.MapId      = mapId_

                            -- 弹出结算界面
                            local layer = require("Grab.FightBalanceLayer").new({
                                type            = BattleType.eUncharted,
                                enemyName       = info.TargetName,
                                enemyFap        = info.TargetFap,
                                fightValue      = info,
                                buttonFunc      = function(layer)
                                    LoadingWait:begin(self)
                                    HttpRequest("Uncharted", "GetInfo", {}, function( response )
                                        LoadingWait:ends()
                                        if response and response.Status == 0 then
                                            game.replaceScene(require("Uncharted.UnchartedTerritoryMainScene").new({pageInfo = response.Value}), "CCtransitionCrossFade", 0.15)
                                        else
                                            game.replaceScene(require("Home.HomeScene").new(), "CCtransitionCrossFade", 0.15)
                                        end        
                                    end)
                                end
                            })
                            cc.Director:getInstance():getRunningScene():addChild(layer, 100)
                        end
                    })
                end)
        end        
    end)
end

--
function UnchartedTerritoryMainScene:requestFormationCopy( heroModel, pos )
    LoadingWait:begin(self)
    HttpRequest("Uncharted", "Copy", {heroModel, pos}, function(response)
        LoadingWait:ends()
        if response and response.Status == 0 then
            if self.mPopLayer then
                self.mPopLayer:removeFromParent()
                self.mPopLayer=nil
            end

            self.mFormation          = response.Value.Formation
            self.mPageInfo.Attribute = response.Value.Attribute

            self:showTeamItems(false, true)
        end
    end)
end

function UnchartedTerritoryMainScene:requestReward( num )
    LoadingWait:begin(self)
    HttpRequest("Uncharted", "Reward", {num}, function(response)
        LoadingWait:ends()
        if response and response.Status == 0 then
            self.mPageInfo.Info = response.Value.Info

            if self.mRewardBtn and self.mRewardBtn.refresh then
                self.mRewardBtn.refresh()
            end

            -- 展示
            local str = self:getGoalStr()
    
            if string.len(str) > 0 and not tolua.isnull(self.mGoalLabel) then
                self.mGoalLabel:setString(str)
            else
                if not tolua.isnull(self.mGoalSprite) then
                    self.mGoalSprite:setVisible(false)
                end
            end

            ShowRewardGoods(response.Value.BaseGetGameResourceList)
        end
    end)
end

return UnchartedTerritoryMainScene