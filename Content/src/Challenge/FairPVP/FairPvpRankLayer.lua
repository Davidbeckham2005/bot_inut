--[[
	文件名：FairPvpRankLayer.lua
	描述：万古大会排行榜
	创建人：yuechunlin
	创建时间：2017.05.17
-- ]]
local FairPvpRankLayer = class("FairPvpRankLayer", function(pageType)
    return require("Common.ModalColorLayer").new({
        bgImage         = "c_181.png",
        bgSize          = cc.size(773, 515),
        title           = TR("排行榜"),
    })
end)

local RankType = {
    eThisSeason = 0,   -- 本赛季
    eLastSeason = 1,   -- 上赛季
}

function FairPvpRankLayer:ctor( )
    self.mData = {
    	[RankType.eThisSeason] = {
    		TotalPage = 0,
    		CurrPage  = 1,
    		RankData  = {},
    		MyRank    = {},
    		Requested = false,
    	},
    	[RankType.eLastSeason] = {
    		TotalPage = 0,
    		CurrPage  = 1,
    		RankData  = {},
    		MyRank    = {},
    		Requested = false,
    	},
	}
    -- 初始化页面
    self:initLayer()
end

function FairPvpRankLayer:initLayer()
    -- 背景图
    local mountainSprite = cc.Sprite:create(getRandomSeasonImage())
    mountainSprite:setPosition(self.mBgSize.width / 2, self.mBgSize.height)
    self.mBgSprite:addChild(mountainSprite)

    local tmpSprite = cc.Sprite:create("c_20.png")
    tmpSprite:setPosition(self.mBgSize.width / 2, self.mBgSize.height - 40)
    self.mBgSprite:addChild(tmpSprite)

    local listBgSprite = ui.newScale9Sprite("c_42.png")
    listBgSprite:setContentSize(cc.size(740, 380))
    listBgSprite:setPosition(cc.p(self.mBgSize.width * 0.5, 200))
    self.mBgSprite:addChild(listBgSprite)
    
    self.mListViewSize = cc.size(730, 330)
    -- 创建排行榜ListView
    self.mListView = ccui.ListView:create()
    self.mListView:setDirection(ccui.ScrollViewDir.vertical)
    self.mListView:setBounceEnabled(true)
    self.mListView:setGravity(ccui.ListViewGravity.centerVertical)
    self.mListView:setContentSize(self.mListViewSize)
    self.mListView:setPosition(cc.p(21, 50))
    self.mBgSprite:addChild(self.mListView)

    self.mListView:addScrollViewEventListener( function(sender, eventType)
        if eventType == ccui.ScrollviewEventType.bounceBottom then
            -- 判断是否已全部加载完所有数据
            local tempInfo = self.mData[self.mSelectedTag]
            if tempInfo.CurrPage > tempInfo.TotalPage then

            else
            	self:requestGetRankData(self.mSelectedTag)
            end
        end
    end)

    -- 底部信息栏
    local BottomUI = ui.newScale9Sprite("c_20.png")
    BottomUI:setContentSize(cc.size(600, 30))
    BottomUI:setPosition(cc.p(self.mBgSize.width / 2, 33))
    self.mBgSprite:addChild(BottomUI)

    -- 我的排行
    self.mMyRankLabel = ui.newLabel({
        text            = "",
        size            = 24,
        needOutLine     = true,
        font            = _FONT_PANGWA,
        x               = BottomUI:getContentSize().width * 0.5,
        y               = BottomUI:getContentSize().height * 0.5
    })
    self.mMyRankLabel:setPosition(cc.p(self.mBgSize.width / 2, 33))
    self.mBgSprite:addChild(self.mMyRankLabel)

    -- 创建分页
    self:showTabLayer()
end

function FairPvpRankLayer:showTabLayer()
    local tabItems = {
        {
            tag  = RankType.eThisSeason,
            text = TR("本赛季"),
        },
        {
            tag  = RankType.eLastSeason,
            text = TR("上赛季"),
        }
    }

    local function reloadData( tag )
    	self.mListView:removeAllItems()
    	if not tolua.isnull(self.mEmptyHintSprite) then
    		self.mEmptyHintSprite:removeFromParent()
    		self.mEmptyHintSprite = nil
    	end
    	self.mListView:forceDoLayout()
    	self.mListView:jumpToBottom()

    	if self.mData[tag].TotalPage == 0 then
    		local emptyHintSprite = ui.createLabelWithBg{
    		    bgFilename  = "c_136.png",
    		    labelStr    = TR("暂无排行"),
    		    fontSize    = 32,
    		    fontName    = _FONT_PANGWA,
    		    needOutLine = true,
    		    offsetY     = -30,
    		    offset      = 300,
    		}
    		emptyHintSprite:setScale(0.8)
    		emptyHintSprite:setPosition(cc.p(self.mListViewSize.width / 2, self.mListViewSize.height / 2))
    		self.mListView:addChild(emptyHintSprite)
    		self.mEmptyHintSprite = emptyHintSprite

    		self.mMyRankLabel:setString(TR("暂无排名"))
    	else
    		for i, v in ipairs(self.mData[tag].RankData) do
        		local tempItem = self:createListCell(i, v, tag)
        		if not tolua.isnull(tempItem) then
        			self.mListView:pushBackCustomItem(tempItem)
        		end
        	end

        	local myRankInfo = self.mData[tag].MyRank
        	if myRankInfo and (myRankInfo.Rank or 0) > 0 then
        		local winRatio = math.floor(100 * (myRankInfo.WinRatio or 0) + 0.5)

        		self.mMyRankLabel:setString(string.format(TR("我的排名:#00FF00%d #FFFFFF胜率:#00FF00%s%%#FFFFFF 积分:#00FF00%d#FFFFFF"), 
        			myRankInfo.Rank or 0, tostring(winRatio), myRankInfo.FightScore or myRankInfo.Score or myRankInfo.Point or 0))
        	else
        		self.mMyRankLabel:setString(TR("暂无排名"))
        	end
    	end
    end

    local function cellOfPage(parent, tag)
    	if self.mSelectedTag == tag then
    		return
    	end
    	self.mSelectedTag = tag

        if not self.mData[tag].Requested then
        	self:requestGetTotalPage(tag, function ( ... )
        		reloadData(tag)
        		if self.mData[tag].TotalPage > 0 then
        			self:requestGetRankData(tag)
        		end
        	end)
        else
        	reloadData(tag)
        end
     end

    self.mSelectedTag = -1
    -- 创建tab
    self.tabLayer = require("Common.TabView").new({
        selectedImage       = "c_9.png",
        normalImage         = "c_10.png",
        cellSize            = cc.size(0, 0),
        tabMargin           = 5,
        tabAlign            = 4,
        default             = RankType.eThisSeason,
        cellHandler         = cellOfPage,
        tabList             = tabItems,
    })
    self.tabLayer:setPosition(cc.p(20, 385))
    self.mBgSprite:addChild(self.tabLayer)
end

-- 赛季排名cell
function FairPvpRankLayer:createListCell(index, data, tag)
    -- 创建layout
    local custom_item = ccui.Layout:create()
    
    local cellSize = cc.size(self.mListViewSize.width, 140)
    custom_item:setContentSize(cellSize)

    local bgList = {"jd_9.png", "jd_10.png", "jd_11.png"}
    local bgIdx = index % 3 == 0 and 3 or index % 3

    local cellBgSprite = ui.newScale9Sprite(bgList[bgIdx])
    cellBgSprite:setPreferredSize(cellSize)
    cellBgSprite:setPosition(cc.p(cellSize.width / 2 - 4,cellSize.height / 2))
    custom_item:addChild(cellBgSprite)

    -- 头像
    local header = createCardNode({
        resourceTypeSub     = ResourcetypeSub.eHero,
        modelId             = data.HeadImageId,
        cardShowAttrs       = {CardShowAttr.eBorder},
        fashionModelId      = data.FashionModelId,
        PVPInterLv          = data.PVPInterLv,
        isTouch             = true,
        callFunc            = function()
            self:getSquadDaTa(data.PlayerId, tag)
        end
    })
    header:setPosition(cc.p(190, 65))
    cellBgSprite:addChild(header)

    -- 冠亚季军标志
    local rankImage = {"syzb_18.png", "syzb_19.png"}

    local rankSprite
    if not rankImage[data.Rank] then
        local rankSprite = ui.newSprite("c_60.png")
        rankSprite:setPosition(cc.p(80, cellSize.height / 2))
        rankSprite:setScale(0.6)
        cellBgSprite:addChild(rankSprite)
    else
        local rankSprite = ui.newSprite(rankImage[data.Rank])
        rankSprite:setPosition(cc.p(70, cellSize.height / 2 - 5))
        cellBgSprite:addChild(rankSprite)
    end

    -- 排名
    local rankLabel = ui.newLabel({
        text        = string.format(TR("%s"),data.Rank or 1),
        size        = 40,
        color       = ColorList.ccGold,
        font        = _FONT_PANGWA,
        needOutLine = true,
    })
    rankLabel:setPosition(cc.p(70, cellSize.height / 2))
    cellBgSprite:addChild(rankLabel)

    -- 名字
    local nameLabel = ui.newLabel({
        text        = string.format("%s",data.PlayerName),
        size        = 22,
        font        = _FONT_PANGWA,
        color       = cc.c3b(0xFF, 0x78, 0x00),
        needOutLine = true,
    })
    nameLabel:setAnchorPoint(cc.p(0, 0.5))
    nameLabel:setPosition(cc.p(250, cellSize.height * 0.75))
    cellBgSprite:addChild(nameLabel)

    -- 所在区
    local guildLabel = ui.newLabel({
        text        = string.format("%s", data.Zone or data.ServerName or "S1"),
        size        = 22,
        font        = _FONT_PANGWA,
        needOutLine = true,
    })
    guildLabel:setAnchorPoint(cc.p(0, 0.5))
    guildLabel:setPosition(cc.p(250, cellSize.height * 0.5))
    cellBgSprite:addChild(guildLabel)

    -- 积分
    local integralLabel = ui.newLabel({
        text        = string.format(TR("积分：#00FF00%s"), data.FightScore or data.Score or data.Point or 0),
        size        = 22,
        font        = _FONT_PANGWA,
        needOutLine = true,
    })
    integralLabel:setAnchorPoint(cc.p(0, 0.5))
    integralLabel:setPosition(cc.p(250, cellSize.height * 0.25))
    cellBgSprite:addChild(integralLabel)

    -- 胜率
    local winRatio = math.floor((data.WinRatio or 0) * 100 + 0.5)
    local oddsLabel = ui.newLabel({
        text        = string.format(TR("胜率:%s%%"), winRatio),
        size        = 24,
        color       = ColorList.ccGold,
        needOutLine = true,
        font        = _FONT_PANGWA,
    })
    oddsLabel:setPosition(cc.p(450, cellSize.height / 2))
    cellBgSprite:addChild(oddsLabel)

    return custom_item
end

-- 获取排行榜信息
function FairPvpRankLayer:requestGetRankData( tag )
    LoadingWait:begin(self)
    HttpRequest("Fairpvp", "GetFairpvpRankData", {self.mData[tag].CurrPage, tag}, function( retVal )
        LoadingWait:ends()
        if retVal and retVal.Status == 0 then
        	local tempRankList = retVal.Value.RankInfo
        	table.sort(tempRankList, function ( l, r )
        		return l.Rank < r.Rank
        	end)

        	local RankList = self.mData[tag].RankData
        	local oldRankCnt = #(RankList)

        	for i, v in ipairs(tempRankList) do
        		local tempIdx = i + oldRankCnt
        		local tempItem = self:createListCell(tempIdx, v, tag)
        		if not tolua.isnull(tempItem) then
        			self.mListView:pushBackCustomItem(tempItem)
        		end
        		table.insert(RankList, v)
        	end

        	self.mData[tag].CurrPage = self.mData[tag].CurrPage + 1
        end
    end)
end

-- 获取排行榜的总页数
function FairPvpRankLayer:requestGetTotalPage( tag, callback )
    LoadingWait:begin(self)
    HttpRequest("Fairpvp", "GetFairpvpRankTotalPage", {tag}, function( retVal )
        LoadingWait:ends()
        if retVal and retVal.Status == 0 then
            self.mData[tag].MyRank = retVal.Value.MyRank
            self.mData[tag].TotalPage = retVal.Value.TotalPage
            self.mData[tag].Requested = true

            local _ = callback and callback()
        end
    end)
end

-- 查看玩家阵容
function FairPvpRankLayer:getSquadDaTa(PlayerId, tag)
    LoadingWait:begin(self)
    HttpRequest("Fairpvp", "GetFormationForRank", {tag, PlayerId}, function( retVal )
        LoadingWait:ends()
        if retVal and retVal.Status == 0 then
            
        end
    end)
end

return FairPvpRankLayer