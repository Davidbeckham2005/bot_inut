--[[
	文件名:NightmareRankLayer.lua
	描述:噩梦副本排行榜
	创建人:ydl
	创建时间:2016.6.21
]]
local rankList = {} 

local NightmareRankLayer = class("NightmareRankLayer",function()
		return require("Common.ModalColorLayer").new{
		bgImage = "c_36.png",
        title   = TR("排行榜"),
        onCloseCallback = function(self)    	
            self:removeFromParent()
        end,
	}	
end)

function NightmareRankLayer:ctor(params)
    rankList = {}
    self.mRankList = rankList  -- 排行榜数据列表


    -- 创建背景控件
    --self:createBg(params.bgFile,params.titleFile,params.bgSize)
    self.mCellSize = cc.size(self.mBgSize.width - 100, 143)
    local listSize = cc.size(self.mCellSize.width, self.mBgSize.height - 220)

    self.mListView = ccui.ListView:create()
    self.mListView:setDirection(ccui.ScrollViewDir.vertical)
    self.mListView:setBounceEnabled(true)
    self.mListView:setContentSize(listSize)
    self.mListView:setPosition(cc.p((self.mBgSize.width - listSize.width) / 2, 100))
    self.mBgSprite:addChild(self.mListView)
	self:topRankListRequest()
    if #self.mRankList > 0 then
        self:refreshList()
    end

    --我的星星
    local straCount = 0
    for i ,v in pairs(require("Adventure.NightmareDataCache"):readChapterList() or {}) do
        straCount = straCount + v.StarCount
    end
    local star = ui.newLabel({
        text = string.format(TR("我的{c_30.png}:%d"),straCount),
        size = 28,                          -- 显示字体的大小,默认为24号字
        font = _FONT_PANGWA,
        needOutLine = true
    })

    star:setPosition(cc.p(self.mBgSize.width * 0.5, 80))
    self:addChild(star)

end

-- 重新刷新列表数据显示
function NightmareRankLayer:refreshList()
    --self.mListView:removeAllItems()
    if #self.mRankList > 0 then
        for index = 1, #self.mRankList  do
            local lvItem = ccui.Layout:create()
            lvItem:setContentSize(self.mCellSize)
            self.mListView:pushBackCustomItem(lvItem)
            self:refreshListItem(lvItem,index)
        end
        self.mListView:forceDoLayout()
    elseif #rankList == 0 then
        self.mListView:setTouchEnabled(false)
        local emptyHintSprite =  ui.createLabelWithBg{
            bgFilename  = "c_136.png",
            labelStr    = TR("暂无排行"),
            fontSize    = 32,
            fontName    = _FONT_DEFAULT,
            needOutLine = true,
            offsetY     = -30,
            offset      = 300,
        }
        emptyHintSprite:setPosition(cc.p(self.mBgSize.width / 2, 350))
        self:addChild(emptyHintSprite)
    end
end

-- 刷新列表中的一条记录
function NightmareRankLayer:refreshListItem( lvItem,index )
    local player = NetworkResData:getPlayerInfo()

    -- 当前cell需要显示的数据
    local tempData = self.mRankList[index] or nil
    local tempIndex = index + #rankList

    local cellBgList = {"jd_9.png", "jd_10.png", "jd_11.png"}
    -- cell 的背景
    local tempSprite = cc.Sprite:create(cellBgList[tempIndex] or "c_80.png")
    tempSprite:setPosition(cc.p(self.mCellSize.width / 2, self.mCellSize.height / 2))
    lvItem:addChild(tempSprite)

    --dump(tempData)

    if tempData then
        -- 卡牌
        local tempSprite = cc.Sprite:create("c_60.png")
        tempSprite:setScale(0.5)
        tempSprite:setPosition(cc.p(self.mCellSize.width * 0.1, self.mCellSize.height / 2))
        lvItem:addChild(tempSprite)

        local tempLabel = ui.newLabel({
            text = tostring(tempIndex),
            font = _FONT_TITLE,                 -- 显示的字体, 默认为 _FONT_DEFAULT
            size = 32,                          -- 显示字体的大小,默认为24号字
            color = cc.c3b(0xFB, 0xFE, 0x00),   -- 显示的颜色，默认为 ColorList.ccWhite
            needOutLine = true,                  -- 是否需要描边
            align = ui.TEXT_ALIGN_CENTER,       -- 水平对齐方式, 默认为 ui.TEXT_ALIGN_LEFT
            valign = ui.TEXT_VALIGN_CENTER,     -- 垂直对齐方式，默认为 ui.TEXT_VALIGN_CENTER
            x = self.mCellSize.width * 0.09,    -- x坐标， 默认为0
            y = self.mCellSize.height / 2,      -- y坐标，默认为0
        })
        tempLabel:setAnchorPoint(cc.p(0.5, 0.5))
        lvItem:addChild(tempLabel)

        if tempData.HeadImageId then
            -- 创建主角小卡
            local heroModelId = tempData.HeadImageId
            local tempCard = require("Common.CardNode").new({isBigCard = false, isTouchEnabled = false,})
            tempCard:setHero({HeroModelId = heroModelId}, {CardShowAttr.eBorder,CardShowAttr.eRank},nil,nil,nil,tempData.PVPInterLv)
            lvItem:addChild(tempCard)
            tempCard:setPosition(cc.p(self.mCellSize.width * 0.22, self.mCellSize.height * 0.5))
        end

        -- 角色名
        tempLabel = ui.newLabel({
            text = tempData.Name or "",
            size = 28,                          -- 显示字体的大小,默认为24号字
            color = ColorList.ccBlack,           -- 显示的颜色，默认为 ColorList.ccWhite
            align = ui.TEXT_ALIGN_LEFT,         -- 水平对齐方式, 默认为 ui.TEXT_ALIGN_LEFT
            valign = ui.TEXT_VALIGN_CENTER,     -- 垂直对齐方式，默认为 ui.TEXT_VALIGN_CENTER
        })
        tempLabel:setAnchorPoint(cc.p(0, 0.5))
        tempLabel:setPosition(cc.p(self.mCellSize.width * 0.3, self.mCellSize.height * 0.7))
        lvItem:addChild(tempLabel)

        --星星图标
        local startSp = cc.Sprite:create("c_30.png")
        startSp:setPosition(cc.p(self.mCellSize.width * 0.3 + 10, self.mCellSize.height * 0.3))
        lvItem:addChild(startSp)

        local bgSprite,lab = ui.createLabelWithBg({
                bgFilename = "c_63.png", 
                bgSize = cc.size(117,33),     
                labelStr = tempData.StarCount or 0,   
                fontSize = 24,   
                fontName = _FONT_DEFAULT,      
                alignType = ui.TEXT_ALIGN_CENTER,  
                color = ColorList.ccWhite,
        })
        bgSprite:setPosition(cc.p(self.mCellSize.width * 0.3 + 120,self.mCellSize.height * 0.3))
        lvItem:addChild(bgSprite)

        --显示服务器
        local tempLabel = ui.newLabel({
            text = string.format(TR("%s"),tempData.Zone),
            font = _FONT_DEFAULT,               -- 显示的字体, 默认为 _FONT_DEFAULT
            size = 24,                          -- 显示字体的大小,默认为24号字
            color = ColorList.ccBlack,          -- 显示的颜色，默认为 ColorList.ccWhite
            align = ui.TEXT_ALIGN_LEFT,         -- 水平对齐方式, 默认为 ui.TEXT_ALIGN_LEFT
            valign = ui.TEXT_VALIGN_CENTER,     -- 垂直对齐方式，默认为 ui.TEXT_VALIGN_CENTER
        })
        tempLabel:setAnchorPoint(cc.p(0, 0.5))
        tempLabel:setPosition(self.mCellSize.width * 0.52,self.mCellSize.height * 0.5)
        lvItem:addChild(tempLabel)


        -- 查看其他玩家阵容按钮
        local tempBtn = ui.newButton({
            normalImage = "c_7.png",
            text = TR("阵容"),
            fontSize = 25,
            textColor = ColorList.ccBtnText,
            needShadow = true,                  -- 是否需要阴影
            position = cc.p(self.mCellSize.width - 140, self.mCellSize.height / 2),
            clickAction = function()
            -- 按下阵容按钮
                self:otherFormationRequest(tempData.Rank)
            end,
        })
        lvItem:addChild(tempBtn)
    else  -- 空位
        local tempLabel = ui.newLabel({
            text = TR("空位"),
            font = _FONT_TITLE,                -- 显示的字体, 默认为 _FONT_DEFAULT
            size = 32,                          -- 显示字体的大小,默认为24号字
            color = ColorList.ccWhite,   -- 显示的颜色，默认为 ColorList.ccWhite
            needOutLine = true,                  -- 是否需要阴影
            align = ui.TEXT_ALIGN_CENTER,         -- 水平对齐方式, 默认为 ui.TEXT_ALIGN_LEFT
            valign = ui.TEXT_VALIGN_CENTER,     -- 垂直对齐方式，默认为 ui.TEXT_VALIGN_CENTER
            x = self.mCellSize.width * 0.47,           -- x坐标， 默认为0
            y = self.mCellSize.height * 0.5,            -- y坐标，默认为0
        })
        lvItem:addChild(tempLabel)
    end
end

--- 获取排行榜前X位玩家的信息
function NightmareRankLayer:topRankListRequest()
    LoadingWait:begin(self)    --
    HttpRequest("Nightmare", "RankList", {}, function(retVal)
        LoadingWait:ends()
        if tolua.isnull(self) then return end
        if retVal and retVal.Status == 0 and retVal.Value then
            self.mRankList = retVal.Value.RankList or {}
            self:refreshList()
            rankList = {}
            for i,v in ipairs(self.mRankList) do
                table.insert(rankList,v)
            end
        end
    end)
end

--- 查看其他玩家的阵容
function NightmareRankLayer:otherFormationRequest(playerRank)
    LoadingWait:begin(self)    --
    HttpRequest("Nightmare", "Formation", {playerRank},
        function(retVal)
        LoadingWait:ends()
        if tolua.isnull(self) then return end
        if retVal and retVal.Status == 0 and retVal.Value and retVal.Value.Formation and retVal.Value.Formation.PlayerInfo then
            -- 需要特殊处理,把Vip 放到PlayerInfo当中去
            if not retVal.Value.Formation.PlayerInfo.Vip then
                retVal.Value.Formation.PlayerInfo.Vip = retVal.Value.Vip or 0
            end

            local tempLayer = require("Formation.PlayerFormationLayer").new({
               	isMyself = false,                           -- 是不是玩家自己
                formationInfo = retVal.Value.Formation,     -- 阵容信息
                combatPet = retVal.Value.CombatPet,
            })
            self:addChild(tempLayer)
            tempLayer:setPosition(cc.p(0, 0))
        end
    end)
end



return NightmareRankLayer