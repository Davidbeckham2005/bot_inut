--[[
    文件名：ArenaRankLayer
	描述：竞技场排行榜
	创建人：liaoyuangang
	创建时间：2014.07.14
-- ]]

--[[
-- 参数 params中各个字段为：
    {
        playerRank: 玩家自己的排名
        currentReward: 当前排名可获得的奖励
        onCloseCallback: 关闭该窗体时通知调用者的回调函数
    }
--]]
local ArenaRankLayer = class("ArenaRankLayer", function(params)
    return CCLayerExtend.extend(require("Common.ModalColorLayer").new({
--        color4B = cc.c4b(0, 0, 0, 120),
        bgImage = "c_37.png",
        closeBtnImage = "c_15.png",
        onCloseCallback = function(self)
            if self.onCloseCallback then
                self.onCloseCallback(self)
            else
                self:removeFromParent()
            end
        end
    }))
end)

--[[
-- 参数 params 中各个字段为：
    {
        playerStep: 玩家自己的阶数
        playerRank: 玩家自己的排名
        currentReward: 当前排名可获得的奖励
        onCloseCallback: 关闭该窗体时通知调用者的回调函数
    }
--]]
function ArenaRankLayer:ctor(params)
    self.mPlayerStep = params.playerStep or 1
    self.mPlayerRank = params.playerRank    -- 玩家当前排名
    self.mCurrentReward = params.currentReward or {}  -- 玩家当前排名可以获得的奖励
    self.onCloseCallback = params.onCloseCallback  -- 关闭该窗体时通知调用者的回调函数
    self.mRankList = {}   -- 排行榜数据列表

    self.mCellSize = cc.size(self.mBgSize.width - 100, 143)
    -- 创建排行榜列表控件
    self:createListView()
    self:topRankListRequest()

    -- 玩家自己排名、当前排名可获得奖励的 Y 坐标
    local rankPosY = 70
    -- 显示玩家自己的排名
    local tempLabel = ui.newLabel({
        text = string.format(TR("我的排名：%d"), tonumber(self.mPlayerRank) or 0),
        font = _FONT_TITLE,
        size = 24,
        color = ColorList.ccWhite,
        needOutLine = true,                  -- 是否需要描边
        align = ui.TEXT_ALIGN_LEFT,
        valign = ui.TEXT_VALIGN_CENTER,
        x = 120,
        y = rankPosY,
    })
    tempLabel:setAnchorPoint(cc.p(0, 0.5))
    self.mBgSprite:addChild(tempLabel)

    local tempStep = math.max(1, math.min(self.mPlayerStep, PvpRankRewardRelation.items_count))
    local stepRows = PvpRankRewardRelation.items[tempStep] or PvpRankRewardRelation.items[1]
    local maxCount = stepRows and #stepRows or 0
    local rawSelfRank = tonumber(self.mPlayerRank)
    local tempRank = (rawSelfRank and rawSelfRank >= 1) and math.min(math.floor(rawSelfRank), math.max(1, maxCount)) or math.max(1, maxCount)
    local tempRewardItem = stepRows and stepRows[tempRank]
    if not rawSelfRank or rawSelfRank < 1 or rawSelfRank > maxCount or not tempRewardItem then
        tempLabel = ui.newLabel({
            text = string.format(TR("%d名以内可获得每日奖励"), maxCount),
            size = 24,
            color = ColorList.ccGold,
            align = ui.TEXT_ALIGN_LEFT,
            valign = ui.TEXT_VALIGN_CENTER,
            x = self.mBgSize.width * 0.5,
            y = rankPosY,
            needShadow = true,                  -- 是否需要阴影
        })
        tempLabel:setAnchorPoint(cc.p(0, 0.5))
        self.mBgSprite:addChild(tempLabel)
    else
        -- 玩家当前排名可获得的奖励
        tempLabel = ui.newLabel({
            text = TR("可获奖励："),
            font = _FONT_TITLE,
            size = 24,
            color = ColorList.ccWhite,
            needOutLine = true,                  -- 是否需要描边
            align = ui.TEXT_ALIGN_RIGHT,
            valign = ui.TEXT_VALIGN_CENTER,
            x = self.mBgSize.width * 0.55,
            y = rankPosY,
        })
        tempLabel:setAnchorPoint(cc.p(1, 0.5))
        self.mBgSprite:addChild(tempLabel)
        --
        local rewardStartPosX = self.mBgSize.width * 0.58
        local player = NetworkResData:getPlayerInfo()
        require("Config.PvpRankRewardRelation")

        -- 可获得奖励
        -- 可获得 声望值和背景
        local tempSprite, tempLabel = ui.createLabelWithBg({
            bgFilename = GetPlayerAttrImage(ResourcetypeSub.ePVPCoin),
            labelStr = tostring(tempRewardItem.PVPCoin),
            fontName = _FONT_DEFAULT,
            fontSize = 24,
            color = ColorList.ccBlack,
            alignType = ui.TEXT_ALIGN_LEFT,
            offsetRate = 1.1,
        })
        tempSprite:setPosition(cc.p(rewardStartPosX, rankPosY))
        self.mBgSprite:addChild(tempSprite)

        -- 可获得 金币值和背景
        tempSprite, self.mRewardGoldLabel = ui.createLabelWithBg({
            bgFilename = GetPlayerAttrImage(ResourcetypeSub.eGold),
            labelStr = tostring(tempRewardItem.rawGold * player.Lv),
            fontName = _FONT_DEFAULT,
            fontSize = 24,
            color = ColorList.ccBlack,
            alignType = ui.TEXT_ALIGN_LEFT,
            offsetRate = 1.1,
        })
        tempSprite:setPosition(cc.p(rewardStartPosX + 200, rankPosY))
        self.mBgSprite:addChild(tempSprite)
    end
end

-- 列表的tableview
function ArenaRankLayer:createListView()
    local listSize = cc.size(self.mCellSize.width, self.mBgSize.height - 180)

    self.mListView = ccui.ListView:create()
    self.mListView:setDirection(ccui.ScrollViewDir.vertical)
    self.mListView:setBounceEnabled(true)
    self.mListView:setContentSize(listSize)
    self.mListView:setPosition(cc.p((self.mBgSize.width - listSize.width) / 2 - 10, 100))
    self.mBgSprite:addChild(self.mListView)
    --
    self:refreshList()
end

-- 重新刷新列表数据显示
function ArenaRankLayer:refreshList()
    self.mListView:removeAllItems()
    for index = 1, #self.mRankList do
        local lvItem = ccui.Layout:create()
        lvItem:setContentSize(self.mCellSize)
        self.mListView:pushBackCustomItem(lvItem)
        --
        self:refreshListItem(index)
    end
    --self.mListView:forceDoLayout()
    self.mListView:jumpToTop()
end

-- 刷新列表中的一条记录
function ArenaRankLayer:refreshListItem(index)
    if index < 1 then
        return
    end
    local player = NetworkResData:getPlayerInfo()
    local lvItem = self.mListView:getItem(index - 1)
    if not lvItem then
        lvItem = ccui.Layout:create()
        lvItem:setContentSize(self.mCellSize)
        self.mListView:insertCustomItem(lvItem, index - 1)
    end
    lvItem:removeAllChildren()

    local cellBgList = {"jd_9.png", "jd_10.png", "jd_11.png"}
    -- cell 的背景
    local tempSprite = cc.Sprite:create(cellBgList[index] or "c_80.png")
    tempSprite:setPosition(cc.p(self.mCellSize.width / 2, self.mCellSize.height / 2))
    lvItem:addChild(tempSprite)

    -- 当前cell需要显示的数据
    local tempData = self.mRankList[index] or nil
    if tempData and IdIsValid(tempData.PlayerId) then
        -- 排名
        local tempSprite = cc.Sprite:create("c_60.png")
        tempSprite:setScale(0.5)
        tempSprite:setPosition(cc.p(self.mCellSize.width * 0.1, self.mCellSize.height / 2))
        lvItem:addChild(tempSprite)
        --
        local tempLabel = ui.newLabel({
            text = tostring(tempData.Rank),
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
        -- 卡牌
        local heroModelId = 12010001
        if tempData.SlotHeroModelIdList and #tempData.SlotHeroModelIdList > 0 then
            -- 创建主角小卡
            heroModelId = tempData.SlotHeroModelIdList[1].HeroModelId
            local tempCard = require("Common.CardNode").new({isBigCard = false, isTouchEnabled = false,})
            tempCard:setHero({HeroModelId = heroModelId}, {CardShowAttr.eBorder,CardShowAttr.eRank}, false, nil, tempData.FashionModelId,tempData.PVPInterLv)
            lvItem:addChild(tempCard)
            tempCard:setPosition(cc.p(self.mCellSize.width * 0.18, self.mCellSize.height * 0.6))
        end

        local tempModel = HeroModel and HeroModel.items and HeroModel.items[heroModelId]
        local heroColor = GetColorByQuality(tempModel and tempModel.quality or 1, 1)
        -- 等级、
        local tempLabel = ui.newLabel({
            text = string.format(TR("等级.%d"), tonumber(tempData.Lv) or 1),
            font = _FONT_DEFAULT,                 -- 显示的字体, 默认为 _FONT_DEFAULT
            size = 24,                          -- 显示字体的大小,默认为24号字
            color = heroColor,           -- 显示的颜色，默认为 ColorList.ccWhite
            needShadow = true,                  -- 是否需要阴影
            align = ui.TEXT_ALIGN_CENTER,         -- 水平对齐方式, 默认为 ui.TEXT_ALIGN_LEFT
            valign = ui.TEXT_VALIGN_CENTER,     -- 垂直对齐方式，默认为 ui.TEXT_VALIGN_CENTER
            x = self.mCellSize.width * 0.18,           -- x坐标， 默认为0
            y = self.mCellSize.height * 0.2,            -- y坐标，默认为0
        })
        lvItem:addChild(tempLabel)
        -- 角色名
        local tempLabel = ui.newLabel({
            text = tempData.Name,
            font = _FONT_DEFAULT,                 -- 显示的字体, 默认为 _FONT_DEFAULT
            size = 24,                          -- 显示字体的大小,默认为24号字
            color = heroColor,           -- 显示的颜色，默认为 ColorList.ccWhite
            needShadow = true,                  -- 是否需要阴影
            align = ui.TEXT_ALIGN_CENTER,         -- 水平对齐方式, 默认为 ui.TEXT_ALIGN_LEFT
            valign = ui.TEXT_VALIGN_CENTER,     -- 垂直对齐方式，默认为 ui.TEXT_VALIGN_CENTER
            x = self.mCellSize.width * 0.3,           -- x坐标， 默认为0
            y = self.mCellSize.height * 0.65,            -- y坐标，默认为0
        })
        lvItem:addChild(tempLabel)

        -- 工会
        local tempGuild = tempData.Guild
        if not tempGuild or tempGuild == "" then
            tempGuild = TR("无公会")
        end
        tempLabel = ui.newLabel({
            text = string.format("Bang: %s", tempGuild) ,
            font = _FONT_DEFAULT,                 -- 显示的字体, 默认为 _FONT_DEFAULT
            size = 24,                          -- 显示字体的大小,默认为24号字
            color = ColorList.ccGold,           -- 显示的颜色，默认为 ColorList.ccWhite
            needShadow = true,                  -- 是否需要阴影
            align = ui.TEXT_ALIGN_CENTER,         -- 水平对齐方式, 默认为 ui.TEXT_ALIGN_LEFT
            valign = ui.TEXT_VALIGN_CENTER,     -- 垂直对齐方式，默认为 ui.TEXT_VALIGN_CENTER
            x = self.mCellSize.width * 0.47,           -- x坐标， 默认为0
            y = self.mCellSize.height * 0.65,            -- y坐标，默认为0
        })
        lvItem:addChild(tempLabel)

        -- 战力
        local tempLabel = ui.newLabel({
            text = string.format(TR("战力:%d"), tonumber(tempData.FAP) or 0),
            font = _FONT_DEFAULT,                 -- 显示的字体, 默认为 _FONT_DEFAULT
            size = 24,                          -- 显示字体的大小,默认为24号字
            color = heroColor,           -- 显示的颜色，默认为 ColorList.ccWhite
            needShadow = true,                  -- 是否需要阴影
            align = ui.TEXT_ALIGN_CENTER,         -- 水平对齐方式, 默认为 ui.TEXT_ALIGN_LEFT
            valign = ui.TEXT_VALIGN_CENTER,     -- 垂直对齐方式，默认为 ui.TEXT_VALIGN_CENTER
            x = self.mCellSize.width * 0.67,           -- x坐标， 默认为0
            y = self.mCellSize.height * 0.65,            -- y坐标，默认为0
        })
        lvItem:addChild(tempLabel)

        require("Config.PvpRankRewardRelation")
        local tempStep = math.max(1, math.min(self.mPlayerStep, PvpRankRewardRelation.items_count))
        local stepRows = PvpRankRewardRelation.items[tempStep] or PvpRankRewardRelation.items[1]
        local maxCount = stepRows and #stepRows or 0
        local rawItemRank = tonumber(tempData.Rank)
        local tempRank = (rawItemRank and rawItemRank >= 1) and math.min(math.floor(rawItemRank), math.max(1, maxCount)) or math.max(1, maxCount)
        local rankReward = (rawItemRank and rawItemRank >= 1 and rawItemRank <= maxCount and stepRows) and stepRows[tempRank] or nil
        local rewardPosY = self.mCellSize.height * 0.35
        -- 当前排名获得奖励标题
        tempLabel = ui.newLabel({
            text = TR("获得奖励"),
            font = _FONT_TITLE,
            size = 24,
            color = ColorList.ccWhite,
--            needShadow = true,                  -- 是否需要阴影
            needOutLine = true,                  -- 是否需要描边
            align = ui.TEXT_ALIGN_LEFT,
            valign = ui.TEXT_VALIGN_CENTER,
            x = self.mCellSize.width * 0.24,
            y = rewardPosY,
        })
        tempLabel:setAnchorPoint(cc.p(0, 0.5))
        lvItem:addChild(tempLabel)

        -- 当前排名可获得声望
        -- 声望图标
        tempSprite = cc.Sprite:create(GetPlayerAttrImage(ResourcetypeSub.ePVPCoin))
        tempSprite:setPosition(cc.p(self.mCellSize.width * 0.4, rewardPosY))
        lvItem:addChild(tempSprite)
        -- 声望值和背景
        tempSprite, tempLabel = ui.createLabelWithBg({
            bgFilename = "c_63.png",
            labelStr = string.format("%d", rankReward and rankReward.PVPCoin or 0),
            fontName = _FONT_DEFAULT,
            fontSize = 22,
            color = ColorList.ccWhite,
            alignType = ui.TEXT_ALIGN_LEFT,
            offsetRate = 0.1,
            needShadow = true,                  -- 是否需要阴影
        })
        tempSprite:setPosition(cc.p(self.mCellSize.width * 0.42, rewardPosY))
        tempSprite:setAnchorPoint(cc.p(0, 0.5))
        lvItem:addChild(tempSprite)

        -- 当前排名可获得金币
        -- 金币图标
        tempSprite = cc.Sprite:create(GetPlayerAttrImage(ResourcetypeSub.eGold))
        tempSprite:setPosition(cc.p(self.mCellSize.width * 0.6, rewardPosY))
        lvItem:addChild(tempSprite)
        -- 金币值和背景
        tempSprite, tempLabel = ui.createLabelWithBg({
            bgFilename = "c_63.png",
            labelStr = string.format(TR("%d"), rankReward and rankReward.rawGold * tempData.Lv or 0),
            fontName = _FONT_DEFAULT,
            fontSize = 22,
            color = ColorList.ccWhite,
            alignType = ui.TEXT_ALIGN_LEFT,
            offsetRate = 0.1,
            needShadow = true,                  -- 是否需要阴影
        })
        tempSprite:setPosition(cc.p(self.mCellSize.width * 0.62, rewardPosY))
        tempSprite:setAnchorPoint(cc.p(0, 0.5))
        lvItem:addChild(tempSprite)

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
                self:otherFormationRequest(tempData.PlayerId, tempData.Lv)
            end,
        })
        lvItem:addChild(tempBtn)
    else  -- 空位
        -- 排名
        local tempSprite = cc.Sprite:create("c_60.png")
        tempSprite:setScale(0.5)
        tempSprite:setPosition(cc.p(self.mCellSize.width * 0.1, self.mCellSize.height / 2))
        lvItem:addChild(tempSprite)
        --
        local tempLabel = ui.newLabel({
            text = tempData and tostring(tempData.Rank) or "",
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
function ArenaRankLayer:topRankListRequest()
    LoadingWait:begin(self)    --
    HttpRequest("PVP", "GetPVPTopRankList", {}, function(retVal)
        LoadingWait:ends()
        if retVal and retVal.Status == 0 then
            local tempList = retVal.Value and retVal.Value.TopRankList and retVal.Value.TopRankList[self.mPlayerStep]
            if tempList then
                self.mRankList = tempList.RankList or {}
            else
                self.mRankList = {}
            end
            self:refreshList()
        end
    end)
end

--- 查看其他玩家的阵容
function ArenaRankLayer:otherFormationRequest(playerId, playerLv)
    LoadingWait:begin(self)    --
    HttpRequest("Slot", "SlotFormations", {playerId}, -- {PlayerId = playerId}
        function(retVal)
        LoadingWait:ends()
        if retVal and retVal.Status == 0 and type(retVal.Value) == "table" then
            local tempLayer = require("Formation.PlayerFormationLayer").new({
                isMyself = false,        -- 是不是玩家自己
                formationInfo = retVal.Value, -- 阵容信息
                battleSkills = retVal.Value.SkillInfos or retVal.SkillInfos or {},     -- 上阵的主角技能
                combatPet = retVal.Value.CombatPet,
                playerLv = playerLv,           -- 玩家等级
            })
            self:addChild(tempLayer)
            tempLayer:setPosition(cc.p(0, 0))
        end
    end)
end

return ArenaRankLayer
