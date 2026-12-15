--[[
	文件名：FairPvpRewardLayer.lua
	描述：万古大会奖励领取界面
	创建人：yuechunlin
	创建时间：2017.05.17
-- ]]

local FairPvpRewardLayer = class("FairPvpRewardLayer", function(callback)
    local layer 
    layer = require("Common.ModalColorLayer").new({
        bgImage         = "c_181.png",
        bgSize          = cc.size(773, 515),
        title           = TR("奖励"),
        onCloseCallback = function ( ... )
            if callback then
                callback()
            end
            layer:removeFromParent()
        end
    })
    return layer
end)

function FairPvpRewardLayer:ctor( callback )
    --领取状态
    self.mInfo = require("Challenge.FairPVP.FairCacheData"):getInfo()
    
    self.mRewardState = string.split(self.mInfo.RewardState, ",")
    self.mWinNum      = self.mInfo.WinNum

    -- 背景图
    local mountainSprite = cc.Sprite:create(getRandomSeasonImage())
    mountainSprite:setPosition(self.mBgSize.width / 2, self.mBgSize.height)
    self.mBgSprite:addChild(mountainSprite)

    local tmpSprite = cc.Sprite:create("c_20.png")
    tmpSprite:setPosition(self.mBgSize.width / 2, self.mBgSize.height - 40)
    self.mBgSprite:addChild(tmpSprite)

    self.mTipsLabel = ui.newLabel({
        text        = string.format(TR("今日战斗已获胜#00FF00%d#FFFFFF场"), self.mWinNum),
        font        = _FONT_PANGWA,
        size        = 24,
        needOutLine = true,
    })
    self.mTipsLabel:setPosition(cc.p(self.mBgSize.width / 2, self.mBgSize.height * 0.85))
    self.mBgSprite:addChild(self.mTipsLabel)

    -- 创建ListView列表
    self.mListView = ccui.ListView:create()
    self.mListView:setDirection(ccui.ScrollViewDir.vertical)
    self.mListView:setContentSize(cc.size(self.mBgSize.width * 0.95, 400))
    self.mListView:setGravity(ccui.ListViewGravity.centerVertical)
    self.mListView:setBounceEnabled(true)
    self.mListView:setItemsMargin(5)
    self.mListView:setPosition(cc.p(self.mBgSize.width * 0.025, 15))
    self.mBgSprite:addChild(self.mListView)

    -- 创建页签控制
    --self:showTabLayer()
    self:showReward()
end

function FairPvpRewardLayer:showTabLayer()
    local tabItems = {{tag  = RewardType.eWinCount, text = TR("胜场奖励")},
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

function FairPvpRewardLayer:showReward()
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
        tempListView:setContentSize(cc.size(310, cellSize.height))
        tempListView:setChildrenActionType(ui.LISTVIEW_ACTION_NONE)
        tempListView:setAnchorPoint(cc.p(0, 0))
        tempListView:setPosition(14, 0)
        tempListView:setPropagateTouchEvents(true)
        custom_item:addChild(tempListView)
    
        for i,v in ipairs(reward) do
            local item_layout = ccui.Layout:create()
            item_layout:setContentSize(98, cellSize.height)
    
            local tempCardNode = createCardNode({
                resourceTypeSub = v.resourcetypeSub,
                modelId         = v.modelId,
                num             = v.count,
                cardShowAttrs   = {CardShowAttr.eBorder, CardShowAttr.eName, CardShowAttr.eNum},
                isTouch         = true,
            })
            tempCardNode:setScale(0.84)
            tempCardNode:setPosition(cc.p(49, cellSize.height * 0.60))
            item_layout:addChild(tempCardNode)
    
            tempListView:pushBackCustomItem(item_layout)
        end
        return custom_item
    end

    local function cellForListView( index, data )
        local custom_item = cellForListView_Common(index, AnalysisStrResList(data.reward))
        local cellSize = custom_item:getContentSize()
    
        local desLabel = ui.newLabel({
            text        = string.format(TR("每日获胜#00FF00%s#FFFFFF场,可领取奖励"), data.winNum),
            font        = _FONT_PANGWA,
            size        = 20,
            needOutLine = true,
            dimensions  = cc.size(210, 0),
        })
        desLabel:setAnchorPoint(cc.p(0, 0.5))
        desLabel:setPosition(cc.p(334, cellSize.height * 0.55))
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
                self:requestDrawReward(data.winNum)
            end
        })
        receviveBtn:setPosition(cc.p(cellSize.width * 0.87, cellSize.height / 2))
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

    self.mListView:removeAllItems()
    self.mListView:forceDoLayout()
    self.mListView:jumpToBottom()

    local tempList = {}
    for k, v in pairs(FairpvpBoxRelation.items) do
        table.insert(tempList, v)
    end
    table.sort(tempList, function ( l, r )
        return l.winNum < r.winNum
    end)

    for i, v in ipairs(tempList) do
        local tempItem = cellForListView(i, v)
        if not tolua.isnull(tempItem) then
            self.mListView:pushBackCustomItem(tempItem)
        end
    end
end

function FairPvpRewardLayer:requestDrawReward( winNum )
    LoadingWait:begin(self)
    HttpRequest("Fairpvp", "DrawChallengeReward", { winNum }, function( retVal )
        LoadingWait:ends()
        if retVal and retVal.Status == 0 then
            --展示获得的奖励
            ShowRewardGoods(retVal.Value.BaseGetGameResourceList)
            
            self.mInfo.RewardState = retVal.Value.RewardState or ""
            self.mRewardState = string.split(self.mInfo.RewardState, ",")

            self:showReward()
        end
    end)
end

return FairPvpRewardLayer