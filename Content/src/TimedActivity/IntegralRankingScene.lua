--[[
    文件名: IntegralRankingScene.lua
    描述: 新积分排行
    创建人: wangzhi
    创建时间: 2017.9.13
-- ]]
local TabView     = require("Common.TabView")
local tabViewSize = cc.size(1050, 400)
local maxDayNum   = 7 -- 活动最多7天

local IntegralRankingScene = class("IntegralRankingScene", function()
    return ui.newScene("IntegralRankingScene")
end)

function IntegralRankingScene:ctor(params)
    local activityInfo        = NetworkResData:getTimedActivityOpenInfo(true, true)
    local activityMuduleId    = ModuleSub.eIntegralRanking
    local integralRankingInfo = (activityInfo and activityInfo[activityMuduleId] and activityInfo[activityMuduleId][1]) or {}
    local curNow              = NetworkResData:getCurrentTime()
    self.mActivityId          = integralRankingInfo.ActivityId or 11201 -- 活动id
    self.mEndTime             = tonumber(integralRankingInfo.EndDate) or (curNow + 7 * 86400)    -- 活动结束时间

    -- 计算 当前天数 决定哪些天数标签能点进去看
    local startTs        = tonumber(integralRankingInfo.StartDate) or math.max(0, curNow - 86400)
    local passTime       = math.max(0, curNow - startTs)
    self.mCurrentDay     = math.floor(passTime / 86400) > maxDayNum and maxDayNum or math.ceil(passTime / 86400)
    self.mShowCurrentDay = 0 -- 天数大于总天数时 取总天数

    self.mBoxBgList      = {} -- 宝箱背景控件列表 key值=天数

	-- 创建控件
    self:setUI()

    -- 
    self:getData()
end

function IntegralRankingScene:setUI()
    -- 创建背景
    local layer = require("Common.ModalColorLayer").new({
        bgImage         = "ghfb_20.jpg",
        needDealMargin  = true,
        showPlayerAttrs = {ResourcetypeSub.eGold, ResourcetypeSub.eDiamond},
        onCloseCallback = function ( ... )
            game.replaceScene(require("Home.HomeScene").new())
        end
    })
    self:addChild(layer)

    layer.mBgSprite:setTexture("xshd_37.jpg")
    layer.mBgSprite:setTextureRect(cc.rect(0, 120, 1136, 640))

    self.mBgLayer  = layer
    self.mNodeRoot = layer.mBgSprite
    self.mBgSize   = layer.mBgSize

    -- 顶部标题
    local titleBgFrame = ui.newScale9Sprite("xshd_35.png")
    titleBgFrame:setContentSize(cc.size(self.mBgSize.width, 60))
    titleBgFrame:setPosition(cc.p(self.mBgSize.width / 2, self.mBgSize.height * 0.95))
    self.mNodeRoot:addChild(titleBgFrame)

    -- 标题文字
    local titleLabel = ui.newLabel{
        text        = TR("积分排行榜"),
        x           = self.mBgSize.width / 2,
        y           = self.mBgSize.height * 0.95,
        font        = _FONT_PANGWA,
        size        = 30,
        color       = ColorList.ccGold,
        needOutLine = true,
    }
    self.mNodeRoot:addChild(titleLabel)

    -- 剩余时间
    local remainTimeLabel = ui.newLabel({
        text        = string.format(TR("{7rdj_20.png}{FBFE00}剩余时间:{00FF00}%s"), formatTime(self.mEndTime - NetworkResData:getCurrentTime())),
        size        = 28,
        font        = _FONT_PANGWA,
        anchorPoint = cc.p(0, 0.5),
        needOutLine = true
    })
    remainTimeLabel:setPosition(cc.p(self.mBgSize.width * 0.1, self.mBgSize.height * 0.82))
    self.mNodeRoot:addChild(remainTimeLabel)

    -- 倒计时
    schedule(remainTimeLabel, function (obj)
        local remainTime = (self.mEndTime or 0) - NetworkResData:getCurrentTime()
        if remainTime <= 0 then
            remainTimeLabel:setString(string.format(TR("{7rdj_20.png}{FBFE00}剩余时间:{00FF00}%s"), formatTime(0)))
            remainTimeLabel:stopAllActions()
            return
        end
        remainTimeLabel:setString(string.format(TR("{7rdj_20.png}{FBFE00}剩余时间:{00FF00}%s"), formatTime(remainTime)))
    end, 1.0)

    -- 规则按钮
    local helpBtn = ui.newButton({
        normalImage = "zh_4.png",
        position    = cc.p(self.mBgSize.width * 0.85, self.mBgSize.height * 0.82),
        clickAction = function()
            require("Data.Rule")
            ui.showRole(RuleDescription.eIntegralRanking)
        end
    })
    self.mNodeRoot:addChild(helpBtn)

    -- 今日排行按钮
    local jrBtn = ui.newButton({
        normalImage = "xssj_21.png",
        position    = cc.p(self.mBgSize.width * 0.6, self.mBgSize.height * 0.82),
        clickAction = function()
            self:showRankLayer(true)
        end
    })
    self.mNodeRoot:addChild(jrBtn)

    -- 总榜按钮
    local zbBtn = ui.newButton({
        normalImage = "jfbp2.png",
        position    = cc.p(self.mBgSize.width * 0.73, self.mBgSize.height * 0.82),
        clickAction = function()
            self:showRankLayer()
        end
    })
    self.mNodeRoot:addChild(zbBtn)

    -- 框背景
    local bottomBgFrame = ui.newScale9Sprite("xshd_3.png")
    bottomBgFrame:setContentSize(tabViewSize)
    bottomBgFrame:setPosition(cc.p(self.mBgSize.width / 2, self.mBgSize.height * 0.32))
    self.mNodeRoot:addChild(bottomBgFrame)
end

function IntegralRankingScene:createTabView()
    local dailyRelation = {} -- 每日排名奖励配置
    local tabItems      = {} -- tabView配置
    local dayName       = {TR("一"), TR("二"), TR("三"), TR("四"), TR("五"), TR("六"), TR("七")}

    for key, value in pairs(self.mPageInfo.DailyRelation) do
        table.insert(dailyRelation, value)
    end

    table.sort(dailyRelation, function(a, b)
        return a[1].Days < b[1].Days
        end)

    for key, value in ipairs(dailyRelation) do
        local item = {}
        item.text = string.format(TR("第%s天"), dayName[key])
        item.tag  = key
        table.insert(tabItems, item)
    end

    self.mShowCurrentDay = (self.mCurrentDay > #dailyRelation) and #dailyRelation or self.mCurrentDay

    self.mTempTabView = TabView.new({
        normalImage   = "c_10.png",
        selectedImage = "c_9.png",
        disabledImage = "c_10.png",
        default       = self.mShowCurrentDay,
        tabList       = tabItems,
        tabPosition   = TabView.eTop, 			-- tab 按钮相对于cell的位置
        tabAlign      = TabView.eLeft,  		-- tab 按钮相对于cell的排列方式
        cellSize      = tabViewSize,			-- cell 显示区域大小
        cellHandler   = function(parent, index) -- 属性cell页面的回调
            self:createDailyView(parent, index)
        end,
        changedHandler= function(toIndex, fromIndex) -- 切换页面的回调
            -- Todo
        end,
    })
    self.mTempTabView:setPosition(cc.p(42, 4))
    self.mNodeRoot:addChild(self.mTempTabView)

    -- 修改tab按钮
    for k, btn in ipairs(self.mTempTabView._tabs) do
        if self.mCurrentDay < k then
            btn:setClickAction(function()
                ui.showFlashView({parent = self, text = string.format(TR("第%d天再来看吧"), k)})
                end)
        end
    end
end

function IntegralRankingScene:createDailyView(parent, index)
    local toDayRelation = self.mPageInfo and self.mPageInfo.DailyRelation and self.mPageInfo.DailyRelation[tostring(index)]
    if (not toDayRelation) or (next(toDayRelation) == nil) then return end

    local parentSize = parent:getContentSize()
    local cellHeight = 250
    local cellWidth  = 130
    local cellPosX   = 100
    local cellPosY   = 50
    local headPic    = {"xshd_48.png", "xshd_47.png", "xshd_44.png", "xshd_46.png"}
    local playerInfo = (self.mPageInfo and self.mPageInfo.Info) or {}
    local playerRank = 0

    -- 排名区间特殊奖励的展示
    for k, v in ipairs(toDayRelation) do
        -- 柱子
        local cell = ui.newScale9Sprite("jfbp1.png")
        cell:setContentSize(cc.size(cellWidth, cellHeight))
        cell:setPosition(cc.p(cellPosX, cellPosY))
        cell:setAnchorPoint(cc.p(0.5, 0))
        parent:addChild(cell)

        -- 名次区间
        local rankMin = tonumber(v and v.RankMin) or 0
        local rankMax = tonumber(v and v.RankMax) or rankMin
        local rankRegionLabel = ui.newLabel{
            text        = string.format(TR("%d~%d名"), rankMin, rankMax),
            x           = cellWidth * 0.5,
            y           = cellHeight - 30,
            font        = _FONT_PANGWA,
            size        = 24,
            color       = ColorList.ccGold,
            needOutLine = true,
        }
        cell:addChild(rankRegionLabel)

        -- 人物头像装饰
        local headName = headPic[k] or headPic[((k - 1) % #headPic) + 1]
        local headSprite = headName and ui.newSprite(headName)
        if headSprite then
            headSprite:setPosition(cellWidth * 0.5, cellHeight + 50)
            cell:addChild(headSprite)
        end

        -- 奖励物品 确认一定只有一个
        local parsedRewards = (v and type(v.Reward) == "string" and v.Reward ~= "") and AnalysisStrResList(v.Reward) or {}
        local reward = parsedRewards and parsedRewards[1] or nil

        -- 物品
        if reward then
            local rewardCard = require("Common.CardNode").new({
                isBigCard        = false,
                isTouchEnabled   = true,
                nameOutlineColor = ColorList.ccOutline,
                onClickCallback  = function(cardNode, data)
                    showResourceInfo({
                        resourceTypeSub = reward.resourcetypeSub,
                        modelId         = reward.modelId,
                        num             = reward.count,
                        })
                end
            })

            rewardCard:setCardData({
                resourceTypeSub = reward.resourcetypeSub,
                modelId         = reward.modelId,
                num             = reward.count,
                cardShowAttrs   = {CardShowAttr.eNum, CardShowAttr.eBorder}
            })
            rewardCard:setPosition(cellWidth * 0.5, cellHeight - 100)
            cell:addChild(rewardCard)
        end

        cellHeight = cellHeight - 30
        cellPosX   = cellPosX   + 150
    end

    -- 宝箱背景
    local boxBgSprite = ui.newScale9Sprite("gh_9.png")
    boxBgSprite:setContentSize(cc.size(350, 330))
    boxBgSprite:setPosition(cc.p(850, 210))
    parent:addChild(boxBgSprite)

    -- 重载宝箱列表
    boxBgSprite.reLoadBoxes = function(dayKey)
        boxBgSprite:removeAllChildren()

        local boxInfo    = self.mPageInfo and self.mPageInfo.Reward and self.mPageInfo.Reward[tostring(dayKey)]
        local boxPic     = {"c_258.png", "c_260.png", "c_262.png"}
        local boxOpenPic = {"c_259.png", "c_261.png", "c_263.png"}
        local boxList    = {}
        local currentDay = self.mShowCurrentDay or 1

        -- 计算boxList
        if boxInfo and next(boxInfo) ~= nil then
            for k, v in pairs(boxInfo) do
                if type(v) == "table" then
                    table.insert(boxList, v)
                end
            end

            table.sort(boxList, function(a, b)
                return (tonumber(a.Num) or 0) < (tonumber(b.Num) or 0)
                end)
        end

        -- 积分宝箱奖励展示
        local curInfo = (self.mPageInfo and self.mPageInfo.Info) or {}
        local dailyScore = tonumber(curInfo.DailyScore) or 0
        local doneList = tostring(curInfo.Reward or "")
        for k, v in ipairs(boxList) do
            -- 计算宝箱后面字符串 与宝箱状态
            local boxStr   = ""
            local boxState = 0 -- 0:初始状态 1:已过期 2:可以领取 3:已经领取
            local needNum  = tonumber(v.Num) or 0

            if currentDay > (tonumber(dayKey) or currentDay) then
                boxStr   = TR("已过期")
                boxState = 1
            else
                local haveDarw = false

                for _, num in ipairs(splitStrBySep(doneList, ",") or {}) do
                    if tonumber(num) == needNum then
                        haveDarw = true
                        break
                    end
                end

                if haveDarw then
                    boxStr   = TR("已经领取")
                    boxState = 3
                else
                    if dailyScore >= needNum then
                        boxStr   = TR("立即领取")
                        boxState = 2
                    else
                        boxStr = string.format(TR("%d积分即可领取"), needNum)
                    end
                end
            end

            local picIdx = ((k - 1) % #boxPic) + 1
            local boxBtn = ui.newButton({
                normalImage = boxState == 3 and boxOpenPic[picIdx] or boxPic[picIdx],
                position    = cc.p(80, 75+100*(k-1)),
                clickAction = function()
                    local rl = (type(v.Reward) == "string" and v.Reward ~= "") and AnalysisStrResList(v.Reward) or {}
                    self:showBoxPopLayer({rewardList = rl, boxState = boxState, boxNumber = needNum, dayKey = dayKey})
                end
            })
            boxBgSprite:addChild(boxBtn)

            local boxLabel = ui.newLabel({
                text        = boxStr,
                size        = 24,
                color       = ColorList.ccGold,
                font        = _FONT_PANGWA,
                needOutLine = true,
            })
            boxLabel:setAnchorPoint(cc.p(0, 0.5))
            boxLabel:setPosition(140, 65+100*(k-1))
            boxBgSprite:addChild(boxLabel)

            if boxState == 2 then
                local redDot = ui.createBubble({
                    hintStr   = "",
                    needFlash = true,
                })
                redDot:setPosition(70, 60)
                boxBtn:addChild(redDot)
            end
        end
    end

    local firstDays = (toDayRelation[1] and toDayRelation[1].Days) or index
    boxBgSprite.reLoadBoxes(firstDays)

    if self.mBoxBgList[firstDays] then
        self.mBoxBgList[firstDays] = nil
        self.mBoxBgList[firstDays] = boxBgSprite
    else
        self.mBoxBgList[firstDays] = boxBgSprite
    end

    -- 自己的信息背景图
    local selfInfoBgSize   = cc.size(500, 30)
    local selfInfoBgSprite = ui.newScale9Sprite("dwdh_8.png")
    selfInfoBgSprite:setContentSize(selfInfoBgSize)
    selfInfoBgSprite:setPosition(parentSize.width*0.5, 25)
    parent:addChild(selfInfoBgSprite)

    -- 今日积分
    local playerScoreLabel = ui.newLabel({
        text  = string.format(TR("今日积分:{FBFE00}%d"), tonumber(playerInfo.DailyScore) or 0),
        size  = 24,
        x     = 130,
        y     = selfInfoBgSize.height / 2,
        needOutLine = true,
    })
    selfInfoBgSprite:addChild(playerScoreLabel)

    -- 今日我的排名
    for k, v in ipairs(self.mPageInfo.DailyRank) do
        if v.PlayerId == NetworkResData:getPlayerInfo().PlayerId then
            playerRank = k
            break
        end
    end

    -- 今日排名
    local playerRankLabel = ui.newLabel({
        text  = string.format(TR("今日排名:%s"), playerRank == 0 and TR("暂无排名") or playerRank),
        size  = 24,
        x     = 330,
        y     = selfInfoBgSize.height / 2,
        needOutLine = true,
    })
    selfInfoBgSprite:addChild(playerRankLabel)
end

function IntegralRankingScene:showBoxPopLayer(params)
    local layer  = require("Common.ModalColorLayer").new({
        title         = TR("宝箱奖励"),
        bgImage       = "c_43.png",
        closeBtnPos   = cc.p(510, 470)
    })
    local bgSize      = layer.mBgSize
    local bgSprite    = layer.mBgSprite
    local rewardList  = params.rewardList or {}
    local boxState    = params.boxState or 0 -- 0:初始状态 1:已过期 2:可以领取 3:已经领取
    local boxNumber   = params.boxNumber
    local dayKey      = params.dayKey

    self:addChild(layer)

    -- 展示奖励列表
    local tempCount = #rewardList
    if tempCount < 5 then
        local starPosY = bgSize.height * 0.45
        local startPosX = bgSize.width / 2 - (tempCount - 1) / 2 * 120
        for index, item in pairs(rewardList) do
            local tempRow = math.floor((index - 1) / 4)-- 所在行
            local tempCol = math.mod(index - 1, 4)-- 所在列
            local tempPosX = startPosX + tempCol * 120
            local tempPosY = starPosY - tempRow * 120

            local tempCard = require("Common.CardNode").new()
            tempCard:setCardData({
                resourceTypeSub = item.resourcetypeSub, 
                num             = item.count,
                modelId         = item.modelId,
                cardShowAttrs   = {CardShowAttr.eBorder, CardShowAttr.eName, CardShowAttr.eNum}
            })
            tempCard:setPosition(cc.p(tempPosX, tempPosY))
            bgSprite:addChild(tempCard)
        end
    else
        local tempListView = ccui.ListView:create()
        tempListView:setContentSize(cc.size(bgSize.width * 0.8, 180))
        tempListView:setPosition(cc.p(bgSize.width * 0.097, bgSize.height * 0.3))
        tempListView:setDirection(ccui.ScrollViewDir.horizontal)
        tempListView:setTouchEnabled(true)
        tempListView:setBounceEnabled(true)
        bgSprite:addChild(tempListView)

        for index, item in pairs(rewardList) do
            local cellSize = cc.size(120, 180)
            local cell = ccui.Layout:create()
            cell:setContentSize(cellSize)

            local tempCard = require("Common.CardNode").new()
            tempCard:setCardData({
                resourceTypeSub = item.resourcetypeSub, 
                num             = item.count,
                modelId         = item.modelId,
                cardShowAttrs   = {CardShowAttr.eBorder, CardShowAttr.eName, CardShowAttr.eNum}
            })
            local tempSize = tempCard:getContentSize()
            tempCard:setPosition(cc.p(tempSize.width / 2, 90))
            cell:addChild(tempCard)
            tempListView:pushBackCustomItem(cell)
        end
    end

    -- 描述
    local lableText = ui.newLabel{
        text    = string.format(TR("%d积分宝箱奖励"), boxNumber),
        size    = 24,
        color   = ColorList.ccBlack,
    }
    lableText:setPosition(cc.p(bgSize.width / 2, bgSize.height * 0.7))
    bgSprite:addChild(lableText)

    -- 0:初始状态 1:已过期 2:可以领取 3:已经领取
    local btnText = TR("确 定")
    local btnEnab = true
    local btnActi = function(obj) layer:removeFromParent() end

    if boxState == 1 then
        btnText = TR("已过期")
        btnEnab = false
    elseif boxState == 2 then
        btnText = TR("领 取")
        btnActi = function(obj)
            self:requestGetReward(boxNumber, dayKey)
            layer:removeFromParent() 
        end
    elseif boxState == 3 then 
        btnText = TR("已领取")
        btnEnab = false
    end

    -- 自定义按钮
    local tbtn = ui.newButton({
        normalImage = "c_76.png",
        text        = btnText,
        clickAction = btnActi,
        })
    tbtn:setPosition(cc.p(bgSize.width / 2, bgSize.height * 0.2))
    tbtn:setEnabled(btnEnab)
    bgSprite:addChild(tbtn)
end

-- showToDay 展示当日排行 否则 展示总排行
function IntegralRankingScene:showRankLayer(showToDay)
    local layer = require("Common.ModalColorLayer").new({
        bgImage       = "c_36.png",     
        closeBtnImage = "c_15.png",
        title         = showToDay and TR("今日排行") or TR("积分总榜"),
        returnAction  = function()
            layer:removeFromParent()
        end
    })
    self:addChild(layer)

    local bgSprite = layer.mBgSprite
    local bgSize   = bgSprite:getContentSize()
    local dailyRelation = self.mPageInfo.DailyRelation
    local dayKey        = self.mShowCurrentDay
    local rankInfo      = showToDay and self.mPageInfo.DailyRank or self.mPageInfo.Rank
    local relation      = showToDay and dailyRelation[tostring(dayKey)] or self.mPageInfo.Relation
    local myRank        = self.mPageInfo.MyRank

    if not rankInfo or (next(rankInfo) == nil) then
	    --暂无人员上榜提示
	    local emptyHintSprite =  ui.createLabelWithBg{
	        bgFilename  = "c_136.png",
	        labelStr    = TR("暂无人员上榜"),
	        fontSize    = 32,
	        fontName    = _FONT_DEFAULT,
	        needOutLine = true,
	        offsetY     = -30,
	        offset      = 300,
	    }
	    emptyHintSprite:setPosition(cc.p(bgSize.width / 2, 290))
	    bgSprite:addChild(emptyHintSprite)
	    return
	end

    --属性
    local attrNames = {
        TR("名次"), 
        TR("名字"), 
        TR("积分"), 
        TR("奖励"),
    }
    local attrLabelsBeginX = 150
    local attrLabelSpaceX = 200
    for i, attrName in ipairs(attrNames) do 
      local attrLabel = ui.newLabel({
            text = attrName,
            size = 40,
            x = attrLabelsBeginX + (i - 1) * attrLabelSpaceX,
            y = 490,
            needOutLine = true,
        })
        attrLabel:setAnchorPoint(cc.p(0, 0.5))
        bgSprite:addChild(attrLabel)
    end

    -- 排行列表
    local rankListView = ccui.ListView:create()
    rankListView:setContentSize(cc.size(940, 370))
    rankListView:setDirection(ccui.ScrollViewDir.vertical)
    rankListView:setBounceEnabled(true)
    rankListView:setAnchorPoint(cc.p(0.5, 1))
    rankListView:setPosition(bgSize.width / 2, 470)
    rankListView:setChildrenActionType(ui.LISTVIEW_ACTION_NONE)
    bgSprite:addChild(rankListView)

    -- 排行信息
    for k, v in ipairs(rankInfo) do
    	local itemSize = cc.size(940, 140)
	    local itemNode = ccui.Widget:create()
	    itemNode:setContentSize(itemSize)

	    -- 条目背景图
	    local itemBgSprite = ui.newScale9Sprite("c_80.png")
	    itemBgSprite:setContentSize(itemSize)
	    itemBgSprite:setPosition(itemSize.width / 2, itemSize.height / 2)
	    itemNode:addChild(itemBgSprite)

	    -- 名次背景名称
	    local rankIndexBgSprite = ui.newSprite("dwdh_16.png")
	    local rankIndexBgSize = rankIndexBgSprite:getContentSize()
	    rankIndexBgSprite:setPosition(90, itemSize.height / 2 + 10)
	    itemNode:addChild(rankIndexBgSprite)

	    -- 名次图名
	    local rankPicNames = {
	        "dwdh_3.png",
	        "dwdh_4.png",
	        "dwdh_5.png",
	    }

	    -- 名次图或名次标签
	    local rankIndexNode
	    if rankPicNames[k] then 
	        rankIndexNode = ui.newSprite(rankPicNames[k])
	    else
	        rankIndexNode = ui.newLabel({
	            text = tostring(k),
	            size = 40,
	            needOutLine = true,
	            align = ui.TEXT_ALIGN_CENTER
	        })
	    end
	    rankIndexNode:setPosition(rankIndexBgSize.width / 2, rankIndexBgSize.height / 2 - 5)
	    rankIndexBgSprite:addChild(rankIndexNode)

        -- 名字标签
        local nameLabel = ui.newLabel({
            text        = showToDay and v.Name or v.Name.."\n"..v.ServerName,
            size        = 30,
            needOutLine = true,
            align       = ui.TEXT_ALIGN_CENTER,
            valign      = ui.TEXT_VALIGN_CENTER
        })
        nameLabel:setPosition(300, itemSize.height / 2)
        itemNode:addChild(nameLabel)

        -- 积分标签
        local nameLabel = ui.newLabel({
            text        = v.Score,
            size        = 30,
            needOutLine = true,
            align       = ui.TEXT_ALIGN_CENTER
        })
        nameLabel:setPosition(490, itemSize.height / 2)
        itemNode:addChild(nameLabel)

        -- 计算奖励
        local rankReward = ""
        local rewardList = {}
        for _, value in ipairs(relation) do
            if k >= value.RankMin and k <= value.RankMax then
                rankReward = value.Reward
                break
            end
        end

        if string.len(rankReward) >= 0 then
            rewardList = AnalysisStrResList(rankReward)

            local lvSize = cc.size(280, 130)
            local listview = ccui.ListView:create()
            listview:setDirection(ccui.ScrollViewDir.horizontal)
            listview:setBounceEnabled(true)
            listview:setContentSize(lvSize)
            listview:setPosition(cc.p(635, 0))
            listview:setSwallowTouches(false)
            itemNode:addChild(listview)

            for i = 1, table.maxn(rewardList) do
                local data   = rewardList[i]
                local lvItem = ccui.Layout:create()
                lvItem:setContentSize(cc.size(110, 130))

                -- 显示道具头像
                local v = {
                    num     = data.count,
                    isTouch = false,
                    modelId = data.modelId,
                    resourceTypeSub = data.resourcetypeSub
                }
                v.cardShowAttrs = {
                    CardShowAttr.eBorder,
                    CardShowAttr.eName,
                    CardShowAttr.eNum
                }
                local propHead = createCardNode(v)
                propHead:setPosition(cc.p(55, 85))
                propHead:setScale(0.9)
                lvItem:addChild(propHead)
                listview:pushBackCustomItem(lvItem)
            end
        end

	    rankListView:pushBackCustomItem(itemNode)
    end

    if not showToDay then
        for k=1, #self.mPageInfo.Relation, 1 do
            local rInfo  = self.mPageInfo.Relation[k]
            local reward = rInfo.Reward

            if rInfo.RankMin > 10 then -- 10名以后
                local itemSize = cc.size(940, 140)
                local itemNode = ccui.Widget:create()
                itemNode:setContentSize(itemSize)

                -- 条目背景图
                local itemBgSprite = ui.newScale9Sprite("c_80.png")
                itemBgSprite:setContentSize(itemSize)
                itemBgSprite:setPosition(itemSize.width / 2, itemSize.height / 2)
                itemNode:addChild(itemBgSprite)

                -- 名次背景名称
                local rankIndexBgSprite = ui.newSprite("dwdh_16.png")
                local rankIndexBgSize = rankIndexBgSprite:getContentSize()
                rankIndexBgSprite:setPosition(90, itemSize.height / 2 + 10)
                itemNode:addChild(rankIndexBgSprite)

                rankListView:pushBackCustomItem(itemNode)

                -- 排名标签
                local rankIndexNode = ui.newLabel({
                    text = rInfo.RankMin.."~"..rInfo.RankMax,
                    size = 40,
                    needOutLine = true,
                    align = ui.TEXT_ALIGN_CENTER
                })
                rankIndexNode:setPosition(rankIndexBgSize.width / 2, rankIndexBgSize.height / 2 - 5)
                rankIndexBgSprite:addChild(rankIndexNode)

                -- 名字标签
                local nameLabel = ui.newLabel({
                    text        = "--",
                    size        = 30,
                    needOutLine = true,
                    align       = ui.TEXT_ALIGN_CENTER
                })
                nameLabel:setPosition(300, itemSize.height / 2)
                itemNode:addChild(nameLabel)

                -- 积分标签
                local nameLabel = ui.newLabel({
                    text        = "--",
                    size        = 30,
                    needOutLine = true,
                    align       = ui.TEXT_ALIGN_CENTER
                })
                nameLabel:setPosition(490, itemSize.height / 2)
                itemNode:addChild(nameLabel)

                if string.len(reward) >= 0 then
                    rewardList = AnalysisStrResList(reward)

                    local lvSize = cc.size(280, 130)
                    local listview = ccui.ListView:create()
                    listview:setDirection(ccui.ScrollViewDir.horizontal)
                    listview:setBounceEnabled(true)
                    listview:setContentSize(lvSize)
                    listview:setPosition(cc.p(635, 0))
                    listview:setSwallowTouches(false)
                    itemNode:addChild(listview)

                    for i = 1, table.maxn(rewardList) do
                        local data   = rewardList[i]
                        local lvItem = ccui.Layout:create()
                        lvItem:setContentSize(cc.size(110, 130))

                        -- 显示道具头像
                        local v = {
                            num     = data.count,
                            isTouch = false,
                            modelId = data.modelId,
                            resourceTypeSub = data.resourcetypeSub
                        }
                        v.cardShowAttrs = {
                            CardShowAttr.eBorder,
                            CardShowAttr.eName,
                            CardShowAttr.eNum
                        }
                        local propHead = createCardNode(v)
                        propHead:setPosition(cc.p(55, 85))
                        propHead:setScale(0.9)
                        lvItem:addChild(propHead)
                        listview:pushBackCustomItem(lvItem)
                    end
                end
            end
        end
    end

    -- 自己的信息背景图
    local selfInfoBgSize   = cc.size(600, 30)
    local selfInfoBgSprite = ui.newScale9Sprite("dwdh_8.png")
    selfInfoBgSprite:setContentSize(selfInfoBgSize)
    selfInfoBgSprite:setPosition(bgSize.width*0.5, 70)
    bgSprite:addChild(selfInfoBgSprite)

    -- 是否上榜标签
    local isInRankLabel = ui.newLabel({
        text  = (myRank~=0) and TR("已上榜") or TR("未上榜"),
        size  = 24,
        x     = 90,
        y     = selfInfoBgSize.height / 2,
        align = ui.TEXT_ALIGN_CENTER,
        color = isInRank and ColorList.ccGreen or ColorList.ccRed,
        needOutLine = true,
    })
    selfInfoBgSprite:addChild(isInRankLabel)

    -- 自己的名字标签
    local selfNameLabel = ui.newLabel({
        text  = NetworkResData:getPlayerInfo().PlayerName,
        size  = 24,
        x     = 230,
        y     = selfInfoBgSize.height / 2,
        align = ui.TEXT_ALIGN_CENTER,
        color = ColorList.ccGreen,
        needOutLine = true,
    })
    selfInfoBgSprite:addChild(selfNameLabel)

    -- 自己的名次标签
    local selfScoreIndexLabel = ui.newLabel({
        text  = string.format(TR("积分:%d"), self.mPageInfo.Info.Score),
        size  = 24,
        x     = 370,
        y     = selfInfoBgSize.height / 2,
        align = ui.TEXT_ALIGN_CENTER,
        needOutLine = true,
    })
    selfInfoBgSprite:addChild(selfScoreIndexLabel)
    
    -- 自己的名次标签
    local selfRankIndexLabel = ui.newLabel({
        text  = (myRank~=0) and string.format(TR("名次:%d"), myRank) or TR("名次:暂无"),
        size  = 24,
        x     = 490,
        y     = selfInfoBgSize.height / 2,
        align = ui.TEXT_ALIGN_CENTER,
        needOutLine = true,
    })
    selfInfoBgSprite:addChild(selfRankIndexLabel)
end

----------------------------网络相关------------------------------------
-- 页面信息
function IntegralRankingScene:getData()
    LoadingWait:begin(self)
    HttpRequest("TimedScoreNew", "GetInfo", {self.mActivityId}, function( response )
        LoadingWait:ends()
        if response and response.Status == 0 then
            dump(response, "response")
            self.mPageInfo = response.Value

            -- 创建分页
            self:createTabView()
        end        
    end)
end

function IntegralRankingScene:requestGetReward(num, dayKey)
    LoadingWait:begin(self)
    HttpRequest("TimedScoreNew", "GetReward", {self.mActivityId, num}, function( response )
        LoadingWait:ends()
        if response and response.Status == 0 then
            self.mPageInfo.Info = response.Value.Info

            local boxNode = self.mBoxBgList[dayKey]
            if boxNode and not tolua.isnull(boxNode) then
                boxNode.reLoadBoxes(dayKey)
            end

            ShowRewardGoods(response.Value.BaseGetGameResourceList)
        end        
    end)
end

return IntegralRankingScene
