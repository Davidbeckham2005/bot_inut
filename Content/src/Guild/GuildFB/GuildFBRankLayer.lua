--[[
    文件名: GuildFBRankLayer.lua
    描述：工会副本排行
    创建人：yuechunlin
    创建时间：2017.02.20
-- ]]

local GuildFBRankLayer = class("GuildFBRankLayer", function ( callback )
	return require("Common.CommonPopLRLayer").new({
        title = TR("公\n会\n排\n行"),
        closeCallback = function ( self )
            if callback then 
                callback()
            end
            self:removeFromParent()
        end
    })
end)

function GuildFBRankLayer:ctor( ... )
	self.mRankInfo = {}

    local tempLabel = ui.newLabel({
        text        = TR("公会排行越靠前,获得的奖励越丰厚!"),
        color       = ColorList.ccBlack,
        font        = _FONT_PANGWA,
        size        = 20,
    })
    tempLabel:setPosition(cc.p(self.mBgSize.width * 0.5, self.mBgSize.height - 20))
    self.mBgSprite:addChild(tempLabel)

	self:creaetListView()
	self:requestGuildFBRank()
end

function GuildFBRankLayer:creaetListView( ... )
	self.mListSize = cc.size(self.mBgSize.width * 0.9, self.mBgSize.height * 0.9)
    self.mCellSize = cc.size(self.mListSize.width,self.mListSize.height * 0.33)

    self.mListView = ccui.ListView:create()
    self.mListView:setDirection(ccui.ScrollViewDir.vertical)
    self.mListView:setBounceEnabled(true)
    self.mListView:setContentSize(self.mListSize)
    self.mListView:setPosition(cc.p(self.mBgSize.width * 0.07, 10))
    self.mBgSprite:addChild(self.mListView)
end

function GuildFBRankLayer:reloadData( ... )
	local function cellForList( data )
		local layout = ccui.Layout:create()
		layout:setContentSize(self.mCellSize)

		local rankBgSprite = ui.newSprite("c_138.png")
        rankBgSprite:setScale(0.7)
        rankBgSprite:setPosition(75, self.mCellSize.height / 2)
        layout:addChild(rankBgSprite)

        local rankLabel = ui.newLabel{
            text        = data.Rank,
            color       = ColorList.ccGold,
            font        = _FONT_PANGWA,
            size        = 40,
            needOutLine = true,
        }
        rankLabel:setPosition(cc.p(65, self.mCellSize.height / 2))
        layout:addChild(rankLabel)

        local lineSprite = ui.newSprite("c_19.png")
        lineSprite:setPosition(self.mCellSize.width / 2, 3)
        lineSprite:setScale(0.9)
        layout:addChild(lineSprite)

        local labelInfo = {
        	{
        		text = string.format(TR("名字: %s%s"), "#96340F", data.GuildName),
        		y 	 = self.mCellSize.height * 0.8,
        	},
        	{
        		text = string.format(TR("等级: %s%s"), "#00FF00", data.GuildLv),
        		y 	 = self.mCellSize.height * 0.6,
        	},
        	{
        		text = string.format(TR("区服: %s%s"), "#A213AE", data.Zone),
        		y 	 = self.mCellSize.height * 0.4,
        	},
            {
                text = string.format(TR("积分: %s%s"), ColorList.gold, data.Score),
                y    = self.mCellSize.height * 0.2,
            }
    	}

    	for _, v in ipairs(labelInfo) do
    		v.font 			= _FONT_PANGWA
    		v.x				= 120
            v.color         = ColorList.ccBlack

    		local tempLabel = ui.newLabel(v)
    		tempLabel:setAnchorPoint(cc.p(0, 0.5))
    		layout:addChild(tempLabel)
    	end

    	local rankRewards = {}
    	for k, v in pairs(GuildFbRankingRelation.items) do
    		local _, tempTable = next(v)
    		if data.Rank >= tempTable.rankMin and data.Rank <= tempTable.rankMax then
    			rankRewards = tempTable
    			break
    		end
    	end

    	if next(rankRewards) then
    		local tempListView = ccui.ListView:create()
            tempListView:setDirection(ccui.ScrollViewDir.horizontal)
            tempListView:setBounceEnabled(true)
            tempListView:setTouchEnabled(true)
            tempListView:setPosition(cc.p(320, 0))
            tempListView:setContentSize(cc.size(250, self.mCellSize.height))
            tempListView:setPropagateTouchEvents(true)
            layout:addChild(tempListView)

            for i,v in ipairs(AnalysisStrResList(rankRewards.reward)) do
            	local tempLayout = ccui.Layout:create()
            	tempLayout:setContentSize(cc.size(110, self.mCellSize.height))

            	local tempCard = createCardNode({
            		resourceTypeSub = v.resourcetypeSub,
        			modelId 		= v.modelId,
        			num 			= v.count,
        			cardShowAttrs 	= {CardShowAttr.eNum, CardShowAttr.eName, CardShowAttr.eBorder},
        			isTouch 		= true,
            	})
            	tempCard:setPosition(cc.p(55, self.mCellSize.height * 0.6))
            	tempLayout:addChild(tempCard)

                tempListView:pushBackCustomItem(tempLayout)
            end
    	else
    		local tempLabel = ui.newLabel({
    			text 		= TR("暂无排行奖励"),
    			font 		= _FONT_PANGWA,
    			needOutLine = true,
    			size 		= 22,
    		})
    		tempLabel:setPosition(cc.p(450, self.mCellSize.height / 2))
    		layout:addChild(tempLabel)
    	end
        return layout
	end

    if not next(self.mRankInfo.GuildFbFullRank) then
        local emptyHintSprite =  ui.createLabelWithBg{
            bgFilename      = "c_136.png",
            labelStr        = TR("暂无排行"),
            fontSize        = 32,
            fontName        = _FONT_PANGWA,
            needOutLine     = true,
            offsetY         = -30,
            offset          = 300,
        }
        emptyHintSprite:setScale(0.8)
        emptyHintSprite:setPosition(cc.p(self.mBgSize.width / 2, 250))
        self.mBgSprite:addChild(emptyHintSprite)
    else
    	for i,v in ipairs(self.mRankInfo.GuildFbFullRank) do
    		local tempItem = cellForList(v)
    		if not tolua.isnull(tempItem) then
    			self.mListView:pushBackCustomItem(tempItem)
    		end
    	end
    end
end

function GuildFBRankLayer:requestGuildFBRank( callback )
	LoadingWait:begin()
    HttpRequest("GlobalGuildFbFullRank", "GetGuildFbFullRankList", {}, function ( response )
        LoadingWait:ends()
        if response.Status == 0 then
            self.mRankInfo = response.Value
            self:reloadData()
        end
    end)
end

return GuildFBRankLayer