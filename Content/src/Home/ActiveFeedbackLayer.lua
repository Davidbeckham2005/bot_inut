--[[
    文件名: ActiveFeedbackLayer.lua
    描述: 活跃回馈
    创建人: wangzhi
    创建时间: 2017.07.19
-- ]]
local Ctrl = require("Common.Ctrl")

local ActiveFeedbackLayer = class("ActiveFeedbackLayer", function ( ... )
    local layer = require("Common.ModalColorLayer").new({
    	bgImage         = "ghfb_20.jpg",
        needDealMargin  = true,
        useBgAsParent   = true,
        enterAction     = true,
        showPlayerAttrs = {ResourcetypeSub.eGold, ResourcetypeSub.eDiamond},
        onCloseCallback = function (target)
            target:removeFromParent()
        end
    })
    return layer
end)

function ActiveFeedbackLayer:ctor( ... )
    -- 动态节点
    self.mInfoNode = cc.Node:create()
    self.mBgSprite:addChild(self.mInfoNode, 2)

    -- 获取活动信息
    local activityInfo = NetworkResData:getTimedActivityOpenInfo(true, true) or {}
    local actList      = activityInfo[ModuleSub.eActiveFeedback]
    local firstAct     = (type(actList) == "table") and actList[1] or nil
    local actId        = (firstAct and firstAct.ActivityId) or ModuleSub.eActiveFeedback
    local endDate      = (firstAct and tonumber(firstAct.EndDate)) or (NetworkResData:getCurrentTime() + 86400)
    
    self.mActId        = actId    -- 活动id
    self.mEndDate      = endDate  -- 结束时间
    self.mPageInfo     = {}       -- 页面信息
    self.mSeleRewardId = {}       -- 当前选中要领奖的buffId
    self.mRefreshFlag  = 0        -- 定时刷新标识
    self.mRefreshSchedule = nil   -- 定时器

    -- ui
    self:setUI()
    -- 获取数据
    self:getData()
end

function ActiveFeedbackLayer:setUI()
	local bgSize   = self.mBgSize       -- 背景图大小
	local bgSprite = self.mBgSprite

	-- 背景图
	bgSprite:setTexture("xshd_37.jpg")
	bgSprite:setTextureRect(cc.rect(0, 120, 1136, 640))

    -- 顶部标题
    local titleBgFrame = ui.newScale9Sprite("xshd_35.png")
    titleBgFrame:setContentSize(cc.size(bgSize.width, 60))
    titleBgFrame:setPosition(cc.p(bgSize.width / 2, bgSize.height * 0.95))
    bgSprite:addChild(titleBgFrame)

    -- 标题文字
    local titleLabel = ui.newLabel{
        text        = TR("活跃回馈"),
        x           = bgSize.width * 0.5,
        y           = bgSize.height * 0.95,
        font        = _FONT_PANGWA,
        size        = 30,
        color       = ColorList.ccGold,
        needOutLine = true,
    }
    bgSprite:addChild(titleLabel)

    -- 剩余时间
    local remainSec = math.max(0, (tonumber(self.mEndDate) or 0) - NetworkResData:getCurrentTime())
    self.mRemainTimeLabel = ui.newLabel({
        text        = string.format(TR("{7rdj_20.png}{FBFE00}活动倒计时:{00FF00}%s"), formatTime(remainSec)),
        size        = 30,
        font        = _FONT_PANGWA,
        anchorPoint = cc.p(0, 0.5),
        needOutLine = true
    })
    self.mRemainTimeLabel:setPosition(cc.p(420, 520))
    bgSprite:addChild(self.mRemainTimeLabel)

    -- 开始计时
    schedule(self, self.upTime, 1.0)

    -- 女孩图
    local girlSprite = ui.newSprite("wxhb_6.png")
    girlSprite:setAnchorPoint(cc.p(0, 0))
    girlSprite:setPosition(cc.p(0, 0))
    bgSprite:addChild(girlSprite)

    -- 右边的背景
    local rightBgFrame = ui.newScale9Sprite("xshd_3.png")
    rightBgFrame:setAnchorPoint(cc.p(0, 0))
    rightBgFrame:setContentSize(cc.size(720, 420))
    rightBgFrame:setPosition(cc.p(girlSprite:getContentSize().width, 40))
    bgSprite:addChild(rightBgFrame)

    -- 黑底1
    local blackLine_1 = ui.newSprite("blwd_14.png")
    blackLine_1:setPosition(cc.p(570, 420))
    bgSprite:addChild(blackLine_1)

    -- "累计在线时长" 字
    local label_1 = ui.newLabel{
        text = TR("累计在线时长"),
        x    = 410,
        y    = 420,
        font = _FONT_PANGWA,
        anchorPoint = cc.p(0, 0.5)
    }
    bgSprite:addChild(label_1)

    -- 黑底2
    local blackLine_2 = ui.newSprite("blwd_14.png")
    blackLine_2:setPosition(cc.p(570, 300))
    bgSprite:addChild(blackLine_2)

    -- 规则按钮
    local ruleBtn = ui.newButton({
        normalImage = "zh_4.png",
        position    = cc.p(80, 500),
        clickAction = function ()
            require("Data.Rule")
            ui.showRole(RuleDescription.eActiveFeedback)
        end
    })
    bgSprite:addChild(ruleBtn)
end

-- 刷新动态节点
function ActiveFeedbackLayer:refreshNodes()
    if not tolua.isnull(self.mInfoNode) then
        self.mInfoNode:removeAllChildren()
        self.mSeleRewardId = {} -- 至空选择列表
    end

    local info      = (self.mPageInfo and type(self.mPageInfo.Info) == "table") and self.mPageInfo.Info or {} -- 玩家活动信息
    local cofig     = (self.mPageInfo and type(self.mPageInfo.Relation) == "table") and self.mPageInfo.Relation or {} -- 活动配置

    local toDayInfo = (#info > 0 and type(info[#info]) == "table") and info[#info] or {} -- 今日活动信息(取最新一条)
    local cur, max  = self:figureProgValue()                 -- 计算进度条值
    local cellbgImg = {"xshd_52.png", "xshd_53.png", "xshd_54.png"}  -- 奖励栏位背景图
    local str, lnum, remainTime = self:figureRewarValue()    -- 计算计时显示与奖励条数

    -- 进度条
    local prog = require("Common.ProgressBar").new({
        bgImage   = self:figureProgBgPic(),
        barImage  = "c_50061.png",
        currValue = cur,
        maxValue  = max,
        barType   = ProgressBarType.eHorizontal,
        color     = ColorList.ccWhite,
        outlineColor = ColorList.ccBlack
    })
    prog:setScale(0.7)
    prog:setPosition(cc.p(720, 350))
    self.mInfoNode:addChild(prog)

    -- 如果是3段的图片
    if self:figureProgBgPic() == "c_50062.png" then
        -- 层数label
        for day=1, 3, 1 do
            local label = ui.newLabel{
                text        = string.format(TR("第%d层"), day),
                x           = 300+210*day,
                y           = 380,
                font        = _FONT_PANGWA,
                color       = ColorList.ccBlack,
            }
            self.mInfoNode:addChild(label)
        end
    end

    -- 黑底2上的字
    local label_2 = ui.newLabel{
        text = str,
        x    = 410,
        y    = 300,
        font = _FONT_PANGWA,
        anchorPoint = cc.p(0, 0.5)
    }
    self.mInfoNode:addChild(label_2)

    -- 奖励列表
    local listView = ccui.ListView:create()
    listView:setBounceEnabled(true)
    listView:setContentSize(cc.size(600, 150))
    listView:setAnchorPoint(0, 0)
    listView:setPosition(cc.p(410, 120))
    self.mInfoNode:addChild(listView)

    -- 创建
    for bid = 1 , lnum, 1 do
        local lvConfig         = {} -- 栏位配置
        local rewardListPointX = 0
        local nodelist         = {}

        for k, v in ipairs(cofig) do
            if v.BufId == bid then
                lvConfig = v
            end
        end

        local rewardTable = (type(lvConfig.Reward) == "string" and lvConfig.Reward ~= "") and AnalysisStrResList(lvConfig.Reward) or {}
        local lvItem = ccui.Layout:create()
        lvItem:setContentSize(cc.size(600, 140))

        -- 背景
        local bgImgName = cellbgImg[bid] or cellbgImg[#cellbgImg]
        local cellBkg = cc.Scale9Sprite:create(bgImgName)
        cellBkg:setAnchorPoint(0.5, 0.5)
        cellBkg:setPreferredSize(cc.size(600, 140))
        cellBkg:setPosition(cc.p(300, 70))
        lvItem:addChild(cellBkg)

        -- 奖励
        for index, item in ipairs(rewardTable) do
            local tempCard = require("Common.CardNode").new({})
            tempCard:setScale(0.9)
            tempCard:setCardData({modelId = item.modelId, num = item.count, resourceTypeSub = item.resourcetypeSub,
                cardShowAttrs = {CardShowAttr.eBorder, CardShowAttr.eName, CardShowAttr.eNum}})
            tempCard:setPosition(cc.p(index*110 - 30, 85))

            table.insert(nodelist, tempCard)
        end

        if #nodelist > 3 then
            local needListView = ccui.ListView:create()
            needListView:setDirection(ccui.ScrollViewDir.horizontal)
            needListView:setBounceEnabled(true)
            needListView:setTouchEnabled(true)
            needListView:setPosition(cc.p(32, 20))
            needListView:setContentSize(cc.size(300, 130))
            needListView:setPropagateTouchEvents(true)
            lvItem:addChild(needListView)

            for i,v in ipairs(nodelist) do
                needListView:pushBackCustomItem(v)
            end
        else
            local node = Ctrl.linearLayout({
                nodes       = nodelist, 
                direction   = "horizontal", 
                margin      = 10
            })
            node:align(display.LEFT_CENTER, 35, 85)
            lvItem:addChild(node)
        end

        -- 选择
        if self:ifDrawdReward(bid) then -- 如果领取过这一条了
            -- 蒙版
            local tempNode = cc.LayerColor:create(cc.c4b(0, 0, 0, 70))
            tempNode:setContentSize(cc.size(590, 130))
            tempNode:setPosition(cc.p(5, 10))
            lvItem:addChild(tempNode)

            -- 已领取
            local label = ui.newLabel{
                text  = TR("已领取"),
                size  = 26,
                x     = 500,
                y     = 75,
                font  = _FONT_PANGWA,
                color = ColorList.ccBlack,
            }
            lvItem:addChild(label)
        else
            if (bid == lnum) and (remainTime > 0)then -- 最新一条还在计时
                -- 蒙版
                local tempNode = cc.LayerColor:create(cc.c4b(0, 0, 0, 70))
                tempNode:setContentSize(cc.size(590, 130))
                tempNode:setPosition(cc.p(5, 10))
                lvItem:addChild(tempNode)

                -- 已领取
                local label = ui.newLabel{
                    text  = string.format(TR("%d分钟后解锁"), remainTime),
                    size  = 26,
                    x     = 500,
                    y     = 75,
                    font  = _FONT_PANGWA,
                    color = ColorList.ccBlack,
                }
                lvItem:addChild(label)
            else
                local checkBox = ui.newCheckBox({
                    normalImage     = "c_48.png",
                    selectedImage   = "c_47.png",
                    crossNormal     = "c_47.png",
                    tapHandler      = function (target, event)
                        if event == "selected" then
                            local have = false
                            -- 没有就插入
                            for k, v in ipairs(self.mSeleRewardId) do 
                                if v ==  bid then
                                    have = true
                                end
                            end

                            if not have then
                                table.insert(self.mSeleRewardId, bid)
                            end
                        else
                            local tempKey = 0
                            -- 删
                            for k, v in ipairs(self.mSeleRewardId) do
                                if v == bid then
                                    tempKey = k
                                end
                            end

                            table.remove(self.mSeleRewardId, tempKey)
                        end
                    end
                    })
                checkBox:setPosition(cc.p(500, 75))
                lvItem:addChild(checkBox)
            end
        end

        listView:pushBackCustomItem(lvItem)
    end

    -- 领取按钮
    local darwBtn = ui.newButton({
        normalImage = "c_77.png",
        text        = TR("立即领取"),
        position    = cc.p(720, 85),
        clickAction = function()
            if (tonumber(toDayInfo.Charge) or 0) <= 0 then
                local director = cc.Director:getInstance()
                local scene = require("Store.RechargeScene").new(function()
                        director:popScene()
                        self:getData()
                    end)
                director:pushScene(scene)
            else
                if next(self.mSeleRewardId) == nil then
                    ui.showFlashView({parent = self, text = TR("请选择一条奖励")})
                end

                if table.getn(self.mSeleRewardId) > 1 then
                    ui.showFlashView({parent = self, text = TR("只能选择一条奖励")})
                end

                if table.getn(self.mSeleRewardId) == 1 then
                    self:darwReward(self.mSeleRewardId[1])
                end
            end
        end
    })
    self.mInfoNode:addChild(darwBtn)

    if remainTime > 0 then -- 还在计时.
        darwBtn:setEnabled(false)
    else
        -- 光效
        ui.newEffect({
            parent     = darwBtn,
            effectName = "effect_ui_baoxiangxingxing",
            animation  = "zhong",
            loop       = true,
            position   = cc.p(75, 21),
            endRelease = true,
        })

        if (tonumber(toDayInfo.Charge) or 0) <= 0 then
            darwBtn:setTitleText(TR("立即充值"))
        end

        if toDayInfo.RewardId and string.len(toDayInfo.RewardId)~=0 then
            darwBtn:setEnabled(false)
            darwBtn:setTitleText(TR("已经领取"))
        end
    end
end

-------------------------------- 辅助函数 -------------------------------------------
-- 计算进度条值
function ActiveFeedbackLayer:figureProgValue()
    local cur, max  = 1, 1
    local info      = (self.mPageInfo and type(self.mPageInfo.Info) == "table") and self.mPageInfo.Info or {} -- 玩家活动信息
    local cofig     = (self.mPageInfo and type(self.mPageInfo.Relation) == "table") and self.mPageInfo.Relation or {} -- 活动配置
    local toDayInfo = (#info > 0 and type(info[#info]) == "table") and info[#info] or {} -- 今日活动信息(取最新一条)
    local toDayId   = tonumber(toDayInfo.Id) or 1            -- 今日id（即buffid）
    local online    = tonumber(toDayInfo.Online) or 0        -- 累计时长（本日）
    local dayConfig = {}                                     -- 主键为buffid的配置表

    for k, v in ipairs(cofig) do
        if type(v) == "table" and v.BufId then
            dayConfig[v.BufId] = v
        end
    end

    local d1Online = (dayConfig[1] and tonumber(dayConfig[1].Online)) or 30
    local d2Online = (dayConfig[2] and tonumber(dayConfig[2].Online)) or 60
    local d3Online = (dayConfig[3] and tonumber(dayConfig[3].Online)) or 120
    local info1Online = (info[1] and tonumber(info[1].Online)) or online
    local info2Online = (info[2] and tonumber(info[2].Online)) or info1Online

    -- 第一天
    if toDayId == 1 then
        if online < d1Online then -- 第一天时间没够
            cur, max = online, math.max(1, d1Online)
        else -- 累够了第一天的时间
            cur, max = 1, 3
        end
    -- 第二天
    elseif toDayId == 2 then
        if info1Online < d1Online then -- 第一天没有累计够第一天的时间
            cur = (online >= d1Online) and 1 or online
            max = (online >= d1Online) and 3 or math.max(1, d1Online)
        else -- 第一天累计够了第一天的时间
            local needTime  = math.max(1, d2Online - d1Online)
            local toDayTime = math.max(0, online - info1Online)

            cur = (online >= d2Online) and 2 or (needTime + toDayTime)
            max = (online >= d2Online) and 3 or (needTime * 3)
        end
    elseif toDayId >= 3 then
        if info2Online < d1Online then -- 前两天没有累计够第一天的时间
            cur = (online >= d1Online) and 1 or online
            max = (online >= d1Online) and 3 or math.max(1, d1Online)
        else -- 前两天累计够了第一天的时间
            if info2Online < d2Online then -- 前两天没有累计够第二天的时间
                local needTime  = math.max(1, d2Online - d1Online)
                local toDayTime = math.max(0, online - info2Online)

                cur = (online >= d2Online) and 2 or (needTime + toDayTime)
                max = (online >= d2Online) and 3 or (needTime * 3)
            else -- 前两天累计够了第二天的时间
                local needTime  = math.max(1, d3Online - d2Online)
                local toDayTime = math.max(0, online - info2Online)

                cur = (online >= d3Online) and 3 or (needTime * 2 + toDayTime)
                max = (online >= d3Online) and 3 or (needTime * 3)
            end
        end
    end

    return cur, math.max(1, max)
end

-- 计算进度条图片
function ActiveFeedbackLayer:figureProgBgPic()
    local info      = (self.mPageInfo and type(self.mPageInfo.Info) == "table") and self.mPageInfo.Info or {} -- 玩家活动信息
    local cofig     = (self.mPageInfo and type(self.mPageInfo.Relation) == "table") and self.mPageInfo.Relation or {} -- 活动配置
    local pic       = "c_50062.png"

    local toDayInfo    = (#info > 0 and type(info[#info]) == "table") and info[#info] or {} -- 今日活动信息(取最新一条)
    local online       = tonumber(toDayInfo.Online) or 0        -- 累计时长（本日）
    local dayOneConfig = {}                                     -- 第一天配置

    for k, v in ipairs(cofig) do
        if type(v) == "table" and v.BufId == 1 then
            dayOneConfig = v
        end
    end

    local d1Online = tonumber(dayOneConfig.Online) or 30
    -- 只有 还没有累计够第一天时间时间的情况下 显示这张图
    if online < d1Online then
        pic = "c_55.png"
    end

    return pic 
end

-- 计算计时显示,奖励条数,剩余时间
function ActiveFeedbackLayer:figureRewarValue()
    local str, listCount, remainTime = "", 1, 0

    local info      = (self.mPageInfo and type(self.mPageInfo.Info) == "table") and self.mPageInfo.Info or {} -- 玩家活动信息
    local cofig     = (self.mPageInfo and type(self.mPageInfo.Relation) == "table") and self.mPageInfo.Relation or {} -- 活动配置
    local toDayInfo = (#info > 0 and type(info[#info]) == "table") and info[#info] or {} -- 今日活动信息(取最新一条)
    local toDayId   = tonumber(toDayInfo.Id) or 1            -- 今日id（即buffid）
    local online    = tonumber(toDayInfo.Online) or 0        -- 累计时长（本日）
    local dayConfig = {}                                     -- 主键为buffid的配置表

    for k, v in ipairs(cofig) do
        if type(v) == "table" and v.BufId then
            dayConfig[v.BufId] = v
        end
    end

    local d1Online = (dayConfig[1] and tonumber(dayConfig[1].Online)) or 30
    local d2Online = (dayConfig[2] and tonumber(dayConfig[2].Online)) or 60
    local d3Online = (dayConfig[3] and tonumber(dayConfig[3].Online)) or 120
    local info1Online = (info[1] and tonumber(info[1].Online)) or online
    local info2Online = (info[2] and tonumber(info[2].Online)) or info1Online

    -- 第一天
    if toDayId == 1 then
        if online < d1Online then -- 第一天时间没够
            remainTime = d1Online - online
            str = string.format(TR("还差%d分钟即可选择下列奖励"), remainTime)
        else -- 累够了第一天的时间
            str = TR("立即充值即可选择下列奖励")
        end
    -- 第二天
    elseif toDayId == 2 then
        if info1Online < d1Online then -- 第一天没有累计够第一天的时间
            if online >= d1Online then
                str = TR("立即充值即可选择下列奖励")
            else
                remainTime = d1Online - online
                str = string.format(TR("还差%d分钟即可选择下列奖励"), remainTime)
            end
        else -- 第一天累计够了第一天的时间
            local needTime  = math.max(0, d2Online - d1Online)
            local toDayTime = math.max(0, online - info1Online)

            if online >= d2Online then
                str = TR("立即充值即可选择下列奖励")
            else
                remainTime = math.max(0, needTime - toDayTime)
                str = string.format(TR("还差%d分钟即可选择下列奖励"), remainTime)
            end
            
            listCount = 2
        end
    elseif toDayId >= 3 then
        if info2Online < d1Online then -- 前两天没有累计够第一天的时间
            if online >= d1Online then
                str = TR("立即充值即可选择下列奖励")
            else
                remainTime = d1Online - online
                str = string.format(TR("还差%d分钟即可选择下列奖励"), remainTime)
            end
        else -- 前两天累计够了第一天的时间
            if info2Online < d2Online then -- 前两天没有累计够第二天的时间
                local needTime  = math.max(0, d2Online - d1Online)
                local toDayTime = math.max(0, online - info2Online)

                if online >= d2Online then
                    str = TR("立即充值即可选择下列奖励")
                else
                    remainTime = math.max(0, needTime - toDayTime)
                    str = string.format(TR("还差%d分钟即可选择下列奖励"), remainTime)
                end

                listCount = 2
            else -- 前两天累计够了第二天的时间
                local needTime  = math.max(0, d3Online - d2Online)
                local toDayTime = math.max(0, online - info2Online)

                if online >= d3Online then
                    str = TR("立即充值即可选择下列奖励")
                else
                    remainTime = math.max(0, needTime - toDayTime)
                    str = string.format(TR("还差%d分钟即可选择下列奖励"), remainTime)
                end

                listCount = 3
            end
        end
    end

    return str, listCount, remainTime
end

-- 根据buffid判断是否领取过此奖励
function ActiveFeedbackLayer:ifDrawdReward(buffId)
    local info = (self.mPageInfo and type(self.mPageInfo.Info) == "table") and self.mPageInfo.Info or {}

    for k, v in ipairs(info) do
        if type(v) == "table" and v.RewardId and string.len(v.RewardId)~=0 then
            local list = string.split(v.RewardId, ",")
            for k, v in ipairs(list) do
                if tonumber(v) == buffId then
                    return true
                end
            end
        end
    end

    return
end

-- 定时器
function ActiveFeedbackLayer:upTime()
    if not tolua.isnull(self.mRemainTimeLabel) then
        local remainSec = math.max(0, (tonumber(self.mEndDate) or 0) - NetworkResData:getCurrentTime())
        self.mRemainTimeLabel:setString(string.format(TR("{7rdj_20.png}{FBFE00}活动倒计时:{00FF00}%s"), formatTime(remainSec)))
    end
end

-- 定时器
function ActiveFeedbackLayer:refreshTime()
    self.mRefreshFlag = self.mRefreshFlag + 1

    if self.mRefreshFlag >= 60 then
        self.mRefreshFlag = 0
        -- 刷新一次
        self:getData()
    end
end

-------------------------------- 网络相关 -------------------------------------------
-- 获取页面信息
function ActiveFeedbackLayer:getData()
    LoadingWait:begin(self)
    HttpRequest("TimedBuf", "GetInfo", {self.mActId}, function(retVal)
        LoadingWait:ends()
        if retVal then
            if retVal.Status == 0 then
                self.mPageInfo = (type(retVal.Value) == "table") and retVal.Value or {}
                if self.mPageInfo.EndDate and tonumber(self.mPageInfo.EndDate) then
                    self.mEndDate = tonumber(self.mPageInfo.EndDate)
                end

                -- 请求成功后开启每分钟定时刷新
                if not self.mRefreshSchedule then
                    self.mRefreshSchedule = schedule(self, self.refreshTime, 1.0)
                end

                -- 刷新页面
                self:refreshNodes()
            end
        else
            print("[error] no response")
        end
    end)
end

function ActiveFeedbackLayer:darwReward(buffId)
    LoadingWait:begin(self)
    HttpRequest("TimedBuf", "Reward", {self.mActId, buffId}, function(retVal)
        LoadingWait:ends()
        if retVal then
            if retVal.Status == 0 then
                dump(retVal, "retVal")
                if retVal.Value and retVal.Value.Info then
                    self.mPageInfo.Info = retVal.Value.Info
                end

                -- 展示掉落
                self.mMessageBoxLayer = require("Common.MessageBoxLayer").new({
                    bgImage        = "c_43.png",
                    title          = TR("获得奖励"),
                    closeBtnImage  = "",
                    middleBtnTitle = TR("确定"),
                    middleBtnCallback = function(target)
                        if self.mMessageBoxLayer then
                            self.mMessageBoxLayer:removeFromParent()
                            self.mMessageBoxLayer = nil
                        end
                    end,
                })
                self:addChild(self.mMessageBoxLayer)
                self.mMessageBoxLayer:showGetGameResoureList(retVal.Value.BaseGetGameResourceList, nil, nil,
                    function( ... )
                        -- body
                    end
                )
                
                -- 刷新页面
                self:refreshNodes()
            end
        else
            print("[error] no response")
        end
    end)
end

return ActiveFeedbackLayer