--[[
    文件名：GodDomainDayBoxLayer.lua
    描述：每日宝箱奖励
    创建人：yuechunlin
    创建时间：2017.01.09
-- ]]

local RewardType = {
    eWinCount = 1,      -- 胜场宝箱
    eScore    = 2,      -- 战绩奖励
}

local GodDomainDayBoxLayer = class("GodDomainDayBoxLayer", function(pageInfo, callback)
    local layer 
    layer = require("Common.ModalColorLayer").new({
        bgImage         = "c_181.png",
        bgSize          = cc.size(773, 515),
        title           = TR("天空之城奖励"),
        onCloseCallback = function ( ... )
            if callback then
                callback()
            end
            layer:removeFromParent()
        end
    })
    return layer
end)

function GodDomainDayBoxLayer:ctor( pageInfo, callback )
    --领取状态
    self.PageInfo     = pageInfo
    
    self.mRewardState = string.split(pageInfo.RewardState, ",")
    self.mWinNum      = pageInfo.WinNum

    self.mScoreCnt    = pageInfo.GainNum
    self.mScoreRewardState = string.split(pageInfo.GainReward, ",")

    -- 背景图
    local mountainSprite = cc.Sprite:create(getRandomSeasonImage())
    mountainSprite:setPosition(self.mBgSize.width / 2, self.mBgSize.height)
    self.mBgSprite:addChild(mountainSprite)

    local tmpSprite = cc.Sprite:create("c_20.png")
    tmpSprite:setPosition(self.mBgSize.width / 2, self.mBgSize.height - 40)
    self.mBgSprite:addChild(tmpSprite)

    self.mTipsLabel = ui.newLabel({
        text        = "",
        font        = _FONT_PANGWA,
        size        = 24,
        needOutLine = true,
    })
    self.mTipsLabel:setAnchorPoint(cc.p(0, 0.5))
    self.mTipsLabel:setPosition(cc.p(335, self.mBgSize.height * 0.8))
    self.mBgSprite:addChild(self.mTipsLabel)

    -- 创建ListView列表
    self.mListView = ccui.ListView:create()
    self.mListView:setDirection(ccui.ScrollViewDir.vertical)
    self.mListView:setContentSize(cc.size(self.mBgSize.width * 0.95, 370))
    self.mListView:setGravity(ccui.ListViewGravity.centerVertical)
    self.mListView:setBounceEnabled(true)
    self.mListView:setItemsMargin(5)
    self.mListView:setPosition(cc.p(self.mBgSize.width * 0.025, 15))
    self.mBgSprite:addChild(self.mListView)

    -- 创建页签控制
    self:showTabLayer()
end

function GodDomainDayBoxLayer:showTabLayer()
    local tabItems = {{tag  = RewardType.eWinCount, text = TR("参与奖励")},
                      {tag  = RewardType.eScore, text = TR("战绩奖励")}}

    -- 默认选中的页签
    self.mCurrTag = 0

    -- 创建tab
    self.tabLayer = require("Common.TabView").new({
        selectedImage       = "c_9.png",
        normalImage         = "c_10.png",
        cellSize            = cc.size(0, 0),
        tabMargin           = 0,
        tabAlign            = 4,
        default             = RewardType.eWinCount,
        tabList             = tabItems,
        cellHandler         = function ( parent, tag )
            if self.mCurrTag == tag then
                return
            end
            self.mCurrTag = tag

            self:showReward()
        end
    })
    self.tabLayer:setPosition(cc.p(40, self.mBgSize.height * 0.76))
    self.mBgSprite:addChild(self.tabLayer)

    local lineSprite = ui.newScale9Sprite("c_19.png")
    lineSprite:setContentSize(cc.size(self.mBgSize.width * 0.95, 6))
    lineSprite:setPosition(cc.p(self.mBgSize.width / 2, self.mBgSize.height * 0.76))
    self.mBgSprite:addChild(lineSprite)
end

function GodDomainDayBoxLayer:showReward()
    local function cellForListView_Common( index, reward )
        local custom_item = ccui.Layout:create()
    
        local cellSize = cc.size(self.mBgSize.width * 0.95, 150)
        custom_item:setContentSize(cellSize)
    
        local bgList = {"jd_9.png", "jd_10.png", "jd_11.png"}
    
        local cellBgSprite = ui.newScale9Sprite(bgList[index] or "c_80.png")
        cellBgSprite:setPreferredSize(cellSize)
        cellBgSprite:setPosition(cc.p(cellSize.width / 2,cellSize.height / 2))
        custom_item:addChild(cellBgSprite)
    
        -- 奖励列表
        local tempListView = ccui.ListView:create()
        tempListView:setDirection(ccui.ScrollViewDir.horizontal)
        tempListView:setBounceEnabled(true)
        tempListView:setGravity(ccui.ListViewGravity.centerVertical)
        tempListView:setContentSize(cc.size(260, cellSize.height))
        tempListView:setChildrenActionType(ui.LISTVIEW_ACTION_NONE)
        tempListView:setAnchorPoint(cc.p(0, 0))
        tempListView:setPosition(20, 0)
        tempListView:setPropagateTouchEvents(true)
        custom_item:addChild(tempListView)
    
        for i,v in ipairs(reward) do
            local item_layout = ccui.Layout:create()
            item_layout:setContentSize(120, cellSize.height)
    
            local tempCardNode = createCardNode({
                resourceTypeSub = v.resourcetypeSub,
                modelId         = v.modelId,
                num             = v.count,
                cardShowAttrs   = {CardShowAttr.eBorder, CardShowAttr.eName, CardShowAttr.eNum},
                isTouch         = true,
            })
            tempCardNode:setPosition(cc.p(120 / 2, cellSize.height * 0.62))
            item_layout:addChild(tempCardNode)
    
            tempListView:pushBackCustomItem(item_layout)
        end
        return custom_item
    end

    local function cellForDayBox( index, data )
        local custom_item = cellForListView_Common(index, AnalysisStrResList(data.rewards))
        local cellSize = custom_item:getContentSize()
    
        local desLabel = ui.newLabel({
            text        = string.format(TR("每日参与#00FF00%s#FFFFFF场,可领取奖励"), data.winNum),
            font        = _FONT_PANGWA,
            size        = 22,
            needOutLine = true,
        })
        desLabel:setAnchorPoint(cc.p(0, 0.5))
        desLabel:setPosition(cc.p(290, cellSize.height * 0.55))
        custom_item:addChild(desLabel)
    
        local canDarw = false
        for k, v in ipairs(self.mRewardState) do
            if tonumber(v) == data.winNum then
                canDarw = true
                break
            end
        end
    
        local btnStr = TR("领 取")
        if not canDarw and data.winNum <= self.mWinNum then
            btnStr = TR("已领取")
        end
    
        local receviveBtn = ui.newButton({
            normalImage     = "c_8.png",
            text            = btnStr,
            clickAction     = function ( ... )
                if not canDarw then
                    if data.winNum <= self.mWinNum then
                        ui.showFlashView({text = TR("你已经领取了奖励")})
                    else
                        ui.showFlashView({text = TR("你还不能领取奖励")})
                    end
                    return
                end
                -- 领取奖励
                self:requestDrawBoxReward(data.winNum)
            end
        })
        receviveBtn:setPosition(cc.p(cellSize.width * 0.85, cellSize.height / 2))
        custom_item:addChild(receviveBtn)
    
        if canDarw then
            local effect = ui.newEffect{
                parent          = receviveBtn,
                effectName      = "effect_ui_shouchong",
                position        = cc.p(receviveBtn:getContentSize().width * 0.5, receviveBtn:getContentSize().height * 0.5 + 1),
                loop            = true,
                endRelease      = false,
            }
            effect:setScale(0.55,0.75)
        elseif not canDarw and data.winNum <= self.mWinNum then
            receviveBtn:setEnabled(false)
        end

        return custom_item
    end

    local function cellForScoreReward( index, data )
        local custom_item = cellForListView_Common(index, AnalysisStrResList(data.reward))
        local cellSize = custom_item:getContentSize()

        local desLabel = ui.newLabel({
            text        = string.format(TR("战绩达到#00FF00%d#FFFFFF,可领取奖励"), data.gainNum),
            font        = _FONT_PANGWA,
            size        = 22,
            needOutLine = true,
        })
        desLabel:setAnchorPoint(cc.p(0, 0.5))
        desLabel:setPosition(cc.p(290, cellSize.height * 0.55))
        custom_item:addChild(desLabel)
    
        local hadDarw = false
        for k, v in ipairs(self.mScoreRewardState) do
            if tonumber(v) == data.gainNum then
                hadDarw = true
                break
            end
        end

        local receviveBtn = ui.newButton({
            normalImage     = "c_8.png",
            text            = hadDarw and TR("已领取") or TR("领取"),
            clickAction     = function ( ... )
                if hadDarw then
                    ui.showFlashView({text = TR("你已经领取了奖励")})
                    return
                else
                    if data.gainNum > self.mScoreCnt then
                        ui.showFlashView({text = TR("你还不能领取奖励哦！")})
                        return
                    end
                end
                -- 领取奖励
                self:requestDrawScoreReward(data.gainNum)
            end
        })
        receviveBtn:setPosition(cc.p(cellSize.width * 0.85, cellSize.height / 2))
        custom_item:addChild(receviveBtn)
    
        if not hadDarw and data.gainNum <= self.mScoreCnt then
            local effect = ui.newEffect{
                parent          = receviveBtn,
                effectName      = "effect_ui_shouchong",
                position        = cc.p(receviveBtn:getContentSize().width * 0.5, receviveBtn:getContentSize().height * 0.5 + 1),
                loop            = true,
                endRelease      = false,
            }
            effect:setScale(0.55,0.75)
        elseif hadDarw then
            receviveBtn:setEnabled(false)
        end
        return custom_item
    end

    self.mListView:removeAllItems()
    self.mListView:forceDoLayout()
    self.mListView:jumpToBottom()

    if self.mCurrTag == RewardType.eWinCount then
        self.mTipsLabel:setString(string.format(TR("今日天空之城战斗已参与#00FF00%d#FFFFFF场"), self.mWinNum))

        for i, v in ipairs(GoddomainWinnerboxRelation.items) do
            local tempItem = cellForDayBox(i, v)
            if not tolua.isnull(tempItem) then
                self.mListView:pushBackCustomItem(tempItem)
            end
        end
    elseif self.mCurrTag == RewardType.eScore then
        self.mTipsLabel:setString(string.format(TR("已获得战绩#00FF00%d#FFFFFF"), self.mScoreCnt))

        local ret = {}
        for k, v in pairs(GoddomainGainRelation.items) do
            table.insert(ret, v)
        end
        table.sort(ret, function ( l, r )
            return l.gainNum < r.gainNum
        end)

        for i, v in ipairs(ret) do
            local tempItem = cellForScoreReward(i, v)
            if not tolua.isnull(tempItem) then
                self.mListView:pushBackCustomItem(tempItem)
            end
        end
    end
end

-- 领取每日挑战奖励
function GodDomainDayBoxLayer:requestDrawBoxReward( winNum )
    LoadingWait:begin(self)
    HttpRequest("GodDomain", "DrawChallengeReward", { winNum }, function( retVal )
        LoadingWait:ends()
        if retVal and retVal.Status == 0 then
            --展示获得的奖励
            ShowRewardGoods(retVal.Value.BaseGetGameResourceList)
            
            self.PageInfo.RewardState = retVal.Value.RewardState or ""
            self.mRewardState = string.split(self.PageInfo.RewardState, ",")

            self:showReward()
        end
    end)
end

-- 领取积分奖励
function GodDomainDayBoxLayer:requestDrawScoreReward( gainNum )
    LoadingWait:begin(self)
    HttpRequest("GodDomain", "GainReward", { gainNum }, function( retVal )
        LoadingWait:ends()
        if retVal and retVal.Status == 0 then
            --展示获得的奖励
            ShowRewardGoods(retVal.Value.BaseGetGameResourceList)

            self.PageInfo.GainReward = retVal.Value.RewardState or ""
            self.mScoreRewardState = string.split(self.PageInfo.GainReward, ",")

            self:showReward()
        end
    end)
end

return GodDomainDayBoxLayer