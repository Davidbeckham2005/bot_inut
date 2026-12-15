--[[
    文件名: GuildPvpChangePlayerLayer.lua
    描述：公会跨服战公会军团更换公会成员
    创建人：yuechunlin
    创建时间：2017.04.25
-- ]]

local GuildPvpChangePlayerLayer = class("GuildPvpChangePlayerLayer", function ( ... )
	local layer 
    layer = require("Common.ModalColorLayer").new({
        bgImage         = "c_181.png",
        bgSize          = cc.size(773, 515),
        title           = TR("选择公会成员"),
        onCloseCallback = function ( ... )
            layer:removeFromParent()
        end
    })
    return layer
end)

--[[
	comBatList = {}
	callback = func
]]

function GuildPvpChangePlayerLayer:ctor( args )
	self.mComBatList = args and args.comBatList
	self.mCallBack = args and args.callback

	-- 背景图
    local mountainSprite = cc.Sprite:create(getRandomSeasonImage())
    mountainSprite:setPosition(self.mBgSize.width / 2, self.mBgSize.height)
    self.mBgSprite:addChild(mountainSprite)

    local tmpSprite = cc.Sprite:create("c_20.png")
    tmpSprite:setPosition(self.mBgSize.width / 2, self.mBgSize.height - 40)
    self.mBgSprite:addChild(tmpSprite)

    -- 创建ListView列表
    self.mListView = ccui.ListView:create()
    self.mListView:setDirection(ccui.ScrollViewDir.vertical)
    self.mListView:setContentSize(cc.size(self.mBgSize.width * 0.95, 430))
    self.mListView:setGravity(ccui.ListViewGravity.centerVertical)
    self.mListView:setBounceEnabled(true)
    self.mListView:setItemsMargin(5)
    self.mListView:setPosition(cc.p(self.mBgSize.width * 0.025, 15))
    self.mBgSprite:addChild(self.mListView)

    self:requestGuildMembers()
end

function GuildPvpChangePlayerLayer:loadListView( ... )
	local function cellForListView( data )
		local tempLayout = ccui.Layout:create()
    
    	local cellSize = cc.size(self.mBgSize.width * 0.95, 130)
    	tempLayout:setContentSize(cellSize)
		
		local cellBgSprite = ui.newScale9Sprite("c_80.png")
    	cellBgSprite:setPreferredSize(cellSize)
    	cellBgSprite:setPosition(cc.p(cellSize.width / 2,cellSize.height / 2))
    	tempLayout:addChild(cellBgSprite)

    	local tempCard = require("Common.CardNode").new()
        tempCard:setHero({HeroModelId = data.HeadImageId}, 
            {CardShowAttr.eBorder},
            false, nil, data.FashionModelId)
        tempCard:setPosition(70, cellSize.height * 0.6)
        tempCard:setScale(0.85)
        tempLayout:addChild(tempCard)

        local vipStr = data.Vip > 10 and string.format("Siêu VIP%d", data.Vip - 10) or string.format("VIP%d", data.Vip)
        local vipLv = ui.newLabel({
            text        = vipStr,
            size        = 18,
            needOutLine = true,
            outlineColor = cc.c3b(50, 50, 50),
            font        = _FONT_PANGWA,
        })
        vipLv:setPosition(cc.p(70, 30))
        tempLayout:addChild(vipLv)

        local nameLabel = ui.newLabel({
            text        = data.Name,
            size        = 24,
            color 		= GetColorByQuality(HeroModel.items[data.HeadImageId].quality, 1, true),
            font        = _FONT_PANGWA,
            needOutLine = true,
        })
        nameLabel:align(display.LEFT_CENTER, 145, cellSize.height * 0.77)
        tempLayout:addChild(nameLabel)

        local lvLabel = ui.newLabel({
        	text        = string.format(TR("等级:%d"), data.Lv),
            size        = 22,
            font        = _FONT_PANGWA,
            needOutLine = true,
        })
        lvLabel:align(display.LEFT_CENTER, 145, cellSize.height * 0.52)
        tempLayout:addChild(lvLabel)

        local fapLabel = ui.newLabel({
            text        = string.format(TR("战力:#00FF00%s"), NumberToBigUnit(data.FAP, 1)),
            size        = 22,
            font        = _FONT_PANGWA,
            needOutLine = true,
        })
        fapLabel:align(display.LEFT_CENTER, 145, cellSize.height * 0.27)
        tempLayout:addChild(fapLabel)

        local postLabel = ui.newLabel({
            text        = string.format(TR("职位:%s%s"), ColorList.gold, GuildPostModel.items[data.PostId].name), 
            size        = 22, 
            font        = _FONT_PANGWA,
            needOutLine = true,
        })
        postLabel:align(display.LEFT_CENTER, 350, cellSize.height * 0.67)
        tempLayout:addChild(postLabel)

        local fundTotalLabel = ui.newLabel({
            text        = string.format(TR("贡献:%s%s"), ColorList.green, data.FundTotal), 
            size        = 22, 
            font        = _FONT_PANGWA,
            needOutLine = true,
        })
        fundTotalLabel:align(display.LEFT_CENTER, 350, cellSize.height * 0.37)
        tempLayout:addChild(fundTotalLabel)

        local comBatBtn = ui.newButton({
        	normalImage = "c_8.png",
        	text 		= TR("上 阵"),
        	scale 		= 0.85,
        	clickAction = function ( ... )
        		local _ = self.mCallBack and self.mCallBack(data.Id)
        		self:removeFromParent()
        	end
        })
        comBatBtn:setPosition(cc.p(620, cellSize.height * 0.5))
        tempLayout:addChild(comBatBtn)

    	return tempLayout
	end

 	if #self.mCanComBatList > 0 then
 		for i, v in ipairs(self.mCanComBatList) do
 			local tempItem = cellForListView(v)
 			if not tolua.isnull(tempItem) then
 				self.mListView:pushBackCustomItem(tempItem)
 			end
 		end
 	else
 		local emptyHintSprite =  ui.createLabelWithBg{
            bgFilename  = "c_136.png",
            labelStr    = TR("暂无公会成员可以选择"),
            fontSize    = 32,
            fontName    = _FONT_PANGWA,
            needOutLine = true,
            offsetY     = -30,
            offset      = 300,
        }
        emptyHintSprite:setPosition(cc.p(self.mBgSize.width / 2, 250))
        self.mBgSprite:addChild(emptyHintSprite)
 	end
end

function GuildPvpChangePlayerLayer:requestGuildMembers( ... )
	LoadingWait:begin()
    HttpRequest("Guild", "GetGuildMembers", {}, function ( response )
        LoadingWait:ends()
        if response.Status == 0 then
            self.mGuildMembers = response.Value.GuildMembersInfo

            -- 可以上阵的列表
            self.mCanComBatList = {}
            for i, v in ipairs(self.mGuildMembers) do
            	if v.IsCanCombat and not self.mComBatList[v.Id] then
            		table.insert(self.mCanComBatList, v)
            	end
            end
            table.sort(self.mCanComBatList, function ( l, r )
            	return l.FAP > r.FAP
            end)

            self:loadListView()
        end
    end)
end

return GuildPvpChangePlayerLayer