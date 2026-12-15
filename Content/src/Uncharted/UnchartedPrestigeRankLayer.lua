--[[
    文件名：UnchartedPrestigeRankLayer.lua
    描述： 秘境威望排行榜
    创建人：yejiyun
    创建时间：2017.8.23
-- ]]

local UnchartedPrestigeRankLayer = class("UnchartedPrestigeRankLayer", function(params)
    local layer = require("Common.ModalColorLayer").new({
        bgImage = "c_36.png",     
        closeBtnImage = "c_15.png",
        title = TR("威望排行"),
        returnAction = function()
            if params and params.returnCallback then
                params.returnCallback(layer)
            else
                layer:removeFromParent()
            end
        end
    })
    return layer
end)

function UnchartedPrestigeRankLayer:ctor(params)
    --赛季类型0为当前赛季,1为上一个赛季
    self.mSeasonType = params and params.seasonType or 0
    self:initData()
    self:createUI()
    self:requestTotalInfo()
end

--初始数据
function UnchartedPrestigeRankLayer:initData()
    self.mRankListViewSize = cc.size(940, 370)
    self.mCurPageIndex = 0
end

--创建UI
function UnchartedPrestigeRankLayer:createUI()
    --属性
    local attrNames = {
        TR("名次"), 
        TR("名字"), 
        TR("威望"), 
        TR("战区"),
    }
    local attrLabelsBeginX = 150
    local attrLabelSpaceX = 250
    for i, attrName in ipairs(attrNames) do 
      local attrLabel = ui.newLabel({
            text = attrName,
            size = 40,
            x = attrLabelsBeginX + (i - 1) * attrLabelSpaceX,
            y = 490,
            needOutLine = true,
        })
        attrLabel:setAnchorPoint(cc.p(0, 0.5))
        self.mBgSprite:addChild(attrLabel)
    end

    --排行列表
    self:createRankListView()

    --创建自己的信息界面
    self:createSelfInfoView()

    --暂无人员上榜提示
    self.mEmptyHintSprite =  ui.createLabelWithBg{
        bgFilename = "c_136.png",
        labelStr = TR("暂无人员上榜"),
        fontSize = 32,
        fontName = _FONT_DEFAULT,
        needOutLine = true,
        offsetY = -30,
        offset = 300,
    }
    self.mEmptyHintSprite:setPosition(cc.p(self.mBgSize.width / 2, 290))
    self.mEmptyHintSprite:setVisible(false)
    self.mBgSprite:addChild(self.mEmptyHintSprite)
end

--创建排行列表
function UnchartedPrestigeRankLayer:createRankListView()
    self.mRankListView = ccui.ListView:create()
    self.mRankListView:setContentSize(self.mRankListViewSize)
    self.mRankListView:setDirection(ccui.ScrollViewDir.vertical)
    self.mRankListView:setBounceEnabled(true)
    self.mRankListView:setAnchorPoint(cc.p(0.5, 1))
    self.mRankListView:setPosition(self.mBgSize.width / 2, 470)
    self.mRankListView:setChildrenActionType(ui.LISTVIEW_ACTION_NONE)
    self.mBgSprite:addChild(self.mRankListView)
end

--插入一个排行条目
function UnchartedPrestigeRankLayer:createRankItem(itemInfo)
    local itemSize = cc.size(self.mRankListViewSize.width, 140)
    local itemNode = ccui.Widget:create()
    itemNode:setContentSize(itemSize)

    --条目背景图
    local itemBgSprite = ui.newScale9Sprite("c_80.png")
    itemBgSprite:setContentSize(itemSize)
    itemBgSprite:setPosition(itemSize.width / 2, itemSize.height / 2)
    itemNode:addChild(itemBgSprite)

    --名次背景名称
    local rankIndexBgSprite = ui.newSprite("dwdh_16.png")
    local rankIndexBgSize = rankIndexBgSprite:getContentSize()
    rankIndexBgSprite:setPosition(90, itemSize.height / 2 + 10)
    itemNode:addChild(rankIndexBgSprite)

    --名次图名
    local rankPicNames = {
        "dwdh_3.png",
        "dwdh_4.png",
        "dwdh_5.png",
    }

    --名次图或名次标签
    local rankIndexNode
    if rankPicNames[itemInfo.Rank] then 
        rankIndexNode = ui.newSprite(rankPicNames[itemInfo.Rank])
    else
        rankIndexNode = ui.newLabel({
            text = tostring(itemInfo.Rank),
            size = 40,
            needOutLine = true,
            align = ui.TEXT_ALIGN_CENTER
        })
    end
    rankIndexNode:setPosition(rankIndexBgSize.width / 2, rankIndexBgSize.height / 2 - 5)
    rankIndexBgSprite:addChild(rankIndexNode)

    --名字与服务器标签
    local nameAndServerNameLabel = ui.newLabel({
        text = string.format("%s%s%s(%s)", ColorList.green, itemInfo.PlayerName, ColorList.white, itemInfo.Zone),
        size = 24,
        needOutLine = true,
        align = ui.TEXT_ALIGN_CENTER
    })
    nameAndServerNameLabel:setPosition(350, itemSize.height / 2)
    itemNode:addChild(nameAndServerNameLabel)

    --威望值背景图
    local prestigeValueBgSize = cc.size(130, 30)
    local prestigeValueBgSprite = ui.newScale9Sprite("dz_4.png")
    prestigeValueBgSprite:setContentSize(prestigeValueBgSize)
    prestigeValueBgSprite:setPosition(600, itemSize.height / 2)
    itemNode:addChild(prestigeValueBgSprite)

    --威望值标签
    local prestigeValueLabel = ui.newLabel({
        text = NumberToBigUnit(itemInfo.Prestige),
        size = 24,
        x = prestigeValueBgSize.width / 2,
        y = prestigeValueBgSize.height / 2,
        align = ui.TEXT_ALIGN_CENTER,
        color = ColorList.ccGreen,
    })
    prestigeValueBgSprite:addChild(prestigeValueLabel)

    --战区名称标签
    local warZoneNameLabel = ui.newLabel({
        text = itemInfo.Layer,
        size = 26,
        x = 840,
        y = itemSize.height / 2,
        needOutLine = true,
        align = ui.TEXT_ALIGN_CENTER,
    })
    itemNode:addChild(warZoneNameLabel)

    return itemNode
end

--创建自己的信息界面
function UnchartedPrestigeRankLayer:createSelfInfoView()
    self.mSelfInfoView = cc.Node:create()
    self.mSelfInfoView:setAnchorPoint(cc.p(0.5, 0.5))
    self.mSelfInfoView:setPosition(self.mBgSize.width / 2, 70)
    self.mBgSprite:addChild(self.mSelfInfoView)

    --自己的信息背景图
    local selfInfoBgSize = cc.size(500, 30)
    local selfInfoBgSprite = ui.newScale9Sprite("dwdh_8.png")
    selfInfoBgSprite:setContentSize(selfInfoBgSize)
    self.mSelfInfoView:addChild(selfInfoBgSprite)

    --是否上榜标签
    local isInRankLabel = ui.newLabel({
        text = "",
        size = 24,
        x = 100,
        y = selfInfoBgSize.height / 2,
        align = ui.TEXT_ALIGN_CENTER,
        color = isInRank and ColorList.ccGreen or ColorList.ccRed,
        needOutLine = true,
    })
    selfInfoBgSprite:addChild(isInRankLabel)

    --自己的名字标签
    local selfNameLabel = ui.newLabel({
        text = NetworkResData:getPlayerInfo().PlayerName,
        size = 24,
        x = selfInfoBgSize.width / 2,
        y = selfInfoBgSize.height / 2,
        align = ui.TEXT_ALIGN_CENTER,
        color = ColorList.ccGreen,
        needOutLine = true,
    })
    selfInfoBgSprite:addChild(selfNameLabel)
    
    --自己的名次标签
    local selfRankIndexLabel = ui.newLabel({
        text = "",
        size = 24,
        x = 400,
        y = selfInfoBgSize.height / 2,
        align = ui.TEXT_ALIGN_CENTER,
        needOutLine = true,
    })
    selfInfoBgSprite:addChild(selfRankIndexLabel)

    self.mSelfInfoView.refresh = function()
        local isInRank = self:getIsInRank()
        isInRankLabel:setString(isInRank and TR("已上榜") or TR("未上榜"))
        selfRankIndexLabel:setString(isInRank and tostring(self.mSelfRankIndex) or TR("暂无"))
    end
end

--获得是否上榜
function UnchartedPrestigeRankLayer:getIsInRank()
    return self.mSelfRankIndex ~= 0
end

--加载服务器信息
function UnchartedPrestigeRankLayer:loadServerData(serverData)
    --自己的排名
    self.mSelfRankIndex = serverData.MyRank.Rank
    --总页数
    self.mTotalPageNum = serverData.TotalPage
end

--刷新图层
function UnchartedPrestigeRankLayer:refreshLayer()
    self.mSelfInfoView.refresh()
    if self.mTotalPageNum > 0 then 
        self.mEmptyHintSprite:setVisible(false)
        self:addRankListViewEventListener()
    else
        self.mEmptyHintSprite:setVisible(true)
    end
end

--添加排行列表事件监听器
function UnchartedPrestigeRankLayer:addRankListViewEventListener()
    --排行列表事件监听器
    local function scrollViewEvent(sender, evenType)
        if evenType == ccui.ScrollviewEventType.scrollToBottom then
            if self.mCurPageIndex < self.mTotalPageNum then 
                --正在请求直接返回,避免事件多次触发时多次请求消息
                if LoadingWait:haveWaitLayer() then 
                    return
                end
                self:requestPageInfo(self.mCurPageIndex + 1)
            else
                ui.showFlashView{text = TR("没有更多数据了哟")}
            end
        end
    end
    self.mRankListView:addScrollViewEventListener(scrollViewEvent)
end

--请求全部信息
function UnchartedPrestigeRankLayer:requestTotalInfo()
    LoadingWait:begin(self)
    HttpRequest("Uncharted", "GetUnchartedRankTotalPage", {self.mSeasonType}, function(result)
        LoadingWait:ends()
        if result and result.Status == 0 then
            self:loadServerData(result.Value)
            self:refreshLayer()
            if self.mTotalPageNum > 0 then 
                self:requestPageInfo(1)
            end
        end
    end)
end

--请求某页信息
function UnchartedPrestigeRankLayer:requestPageInfo(pageIndex)
    LoadingWait:begin(self)
    HttpRequest("Uncharted", "GetUnchartedRankData", {pageIndex, self.mSeasonType}, function(result)
        LoadingWait:ends()
        if result and result.Status == 0 then
            self.mCurPageIndex = pageIndex
            local pageRankInfo = result.Value.UnchartedRankInfo.Rank
            table.sort(pageRankInfo, function(rankInfoItemA, rankInfoItemB)
                return rankInfoItemA.Rank < rankInfoItemB.Rank
            end)
            for index, rankItemInfo in ipairs(pageRankInfo) do
                local rankItem = self:createRankItem(rankItemInfo)
                self.mRankListView:pushBackCustomItem(rankItem)
            end
        end
    end)
end

return UnchartedPrestigeRankLayer