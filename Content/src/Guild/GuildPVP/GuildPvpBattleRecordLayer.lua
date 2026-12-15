--[[
    文件名: GuildPvpBattleRecordLayer.lua
    描述: 对战记录
    创建人：yuechunlin
    创建时间：2017.04.25
-- ]]

local GuildPvpBattleRecordLayer = class("GuildPvpBattleRecordLayer", function ( ... )
	local layer = require("Common.ModalColorLayer").new({
        bgImage         = "c_43.png",
        bgSize          = cc.size(482, 515),
        title           = TR("对战记录"),
        onCloseCallback = function ( layer )
            layer:runAction(cc.FadeTo:create(0.1, 0))
            layer:runAction(cc.Sequence:create(cc.ScaleTo:create(0.1, 1.2), cc.RemoveSelf:create()))
        end
    })
    layer.mActuallySize = needScale9List["c_43.png"].originalSize
    layer.mTitleLabel:setPosition(cc.p(layer.mActuallySize.width * 0.5, layer.mBgSize.height * 0.99))
    layer.mCloseButton:setPosition(cc.p(layer.mBgSize.width * 1.1, layer.mBgSize.height * 1.03))
    
    layer:setOpacity(0)
    layer:setScale(1.2)
    layer:setLocalZOrder(10)

    layer:runAction(cc.Spawn:create(cc.ScaleTo:create(0.1, 1.0), cc.FadeTo:create(0.1, 180)))
    return layer
end)

function GuildPvpBattleRecordLayer:ctor( args )
    self.mGuildId = args and args.GuildId
    self.mFightRound = args and args.FightRound

	local listViewSize = cc.size(self.mBgSize.width * 0.95, 435)
    self.cellSize = cc.size(listViewSize.width, 120)

    self.mListView = ccui.ListView:create()
    self.mListView:setDirection(ccui.ScrollViewDir.vertical)
    self.mListView:setBounceEnabled(true)
    self.mListView:setItemsMargin(5)
    self.mListView:setContentSize(listViewSize)
    self.mListView:setPosition(cc.p((self.mActuallySize.width - listViewSize.width) / 2, self.mBgSize.height * 0.08))
    self.mBgSprite:addChild(self.mListView)

    self.mData = require("Guild.GuildPVP.GuildPvpCacheData")
    self.mData:requestGuildInfoInBattle(self.mFightRound, self.mGuildId, function ( isSuccess, response )
        if isSuccess then
            -- 处理下数据
            self:dealResponse(response)

            self:loadListView(response)
        else
            self:removeFromParent()
        end
    end)
end

function GuildPvpBattleRecordLayer:dealResponse( response )
    self.mGuildInfo = {}    -- 公会的信息
    self.mBattleRecord = {}   -- 玩家的信息

    -- 处理数据
    for _, v in ipairs(response.GuildMembersInfo or {}) do
        local tempMembers = cjson.decode(v.Member or "[]")
        for _, playerInfo in ipairs(tempMembers) do
            -- 根据不同的军团类型
            self.mBattleRecord[playerInfo.ArmyType] = self.mBattleRecord[playerInfo.ArmyType] or {}

            -- 找到当前公会Id的列表
            local tempInfo = table.foreach(self.mBattleRecord[playerInfo.ArmyType], function ( idx, info )
                if info.GuildId == v.GuildId then
                    return info
                end
            end)

            -- 新建一组数据
            if not tempInfo then
                tempInfo = {}
                tempInfo.GuildId = v.GuildId
                tempInfo.Member = {}
                -- 保存
                table.insert(self.mBattleRecord[playerInfo.ArmyType], tempInfo)
            end
            table.insert(tempInfo.Member, playerInfo)
        end
        --  清空公会成员的json数据
        v.Member = nil
        self.mGuildInfo[v.GuildId] = v
    end

    -- 排序
    for _, v in pairs(self.mBattleRecord) do
        for _, record in pairs(v) do
            table.sort(record.Member, function ( l, r )
                return l.LocationId < r.LocationId
            end)
        end
    end

    self.mBattleInfo = response.BattleInfo or {}

    -- 判断两个玩家之间的战斗是否成功或者胜利
    local function checkFightResult( lPlayer, rPlayer )
        for _, v in ipairs(self.mBattleInfo) do
            if v.AttackerId == lPlayer.PlayerId and v.DefenderId == rPlayer.PlayerId then
                return v.IsWin, not v.IsWin
            elseif v.DefenderId == lPlayer.PlayerId and v.AttackerId == rPlayer.PlayerId then
                return not v.IsWin, v.IsWin
            end
        end
        return false, false
    end

    -- 判断当前军团的战斗是否胜利
    for k, v in pairs(self.mBattleRecord) do
        local lPlayers = v[1].Member
        local rPlayers = v[2].Member
        local lIdx, rIdx = 1, 1
        
        local tempLPlayer = lPlayers[lIdx]
        local tempRPlayer = rPlayers[rIdx]
        while(tempLPlayer and tempRPlayer) do
            local lIsWin, rIsWin = checkFightResult(tempLPlayer, tempRPlayer)
            -- 战斗结果
            tempLPlayer.Result = tempLPlayer.Result or {}
            table.insert(tempLPlayer.Result, lIsWin)

            -- 战斗结果
            tempRPlayer.Result = tempRPlayer.Result or {}
            table.insert(tempRPlayer.Result, rIsWin)

            if lIsWin then rIdx = rIdx + 1 end
            if rIsWin then lIdx = lIdx + 1 end

            tempLPlayer = lPlayers[lIdx]
            tempRPlayer = rPlayers[rIdx]
        end

        -- 当前此军团战斗结果
        v[1].IsWin = (tempLPlayer ~= nil)
        v[2].IsWin = (tempRPlayer ~= nil)
    end
end

function GuildPvpBattleRecordLayer:loadListView( response )
    local function cellForListView( armyType, data )
        local tempLayout = ccui.Layout:create()
        tempLayout:setContentSize(self.cellSize)

        local tempSprite = ccui.Scale9Sprite:create("c_42.png")
        tempSprite:setContentSize(cc.size(self.cellSize.width, self.cellSize.height - 30))
        tempSprite:setAnchorPoint(cc.p(0.5, 0))
        tempSprite:setPosition(cc.p(self.cellSize.width / 2, 0))
        tempLayout:addChild(tempSprite)

        local armyStr = {
            [self.mData.ArmyType.eTopArmy]    = TR("上军之战"),
            [self.mData.ArmyType.eMiddleArmy] = TR("中军之战"),
            [self.mData.ArmyType.eDownArmy]   = TR("下军之战")
        }
        local tempSprite, tempLabel = ui.createLabelWithBg({
            bgFilename  = "ghfb_3.png",
            labelStr    = armyStr[armyType],
            fontSize    = 24,
            fontName    = _FONT_PANGWA,
            needOutLine = true,
            alignType   = ui.TEXT_ALIGN_CENTER,
        })
        tempSprite:setScale(0.8)
        tempSprite:setAnchorPoint(cc.p(0, 0.5))
        tempSprite:setPosition(cc.p(20, self.cellSize.height - 15))
        tempLayout:addChild(tempSprite)

        local tempXPoints = {self.cellSize.width * 0.17, self.cellSize.width * 0.63}
        for i, v in ipairs(data) do
            local tempLabel = ui.newLabel({
                text        = v.GuildInfo.GuildName,
                font        = _FONT_PANGWA,
                needOutLine = true,
            })
            tempLabel:setPosition(cc.p(tempXPoints[i], self.cellSize.height * 0.55))
            tempLayout:addChild(tempLabel)

            tempLabel = ui.newLabel({
                text        = v.GuildInfo.Zone,
                font        = _FONT_PANGWA,
                needOutLine = true,
            })
            tempLabel:setPosition(cc.p(tempXPoints[i], self.cellSize.height * 0.25))
            tempLayout:addChild(tempLabel)

            if v.IsWin == true then
                local winSprite = ui.newSprite("kfpw2_9.png")
                winSprite:setPosition(cc.p(tempXPoints[i] + (1.5 - i) * 100, self.cellSize.height * 0.6))
                winSprite:setScale(0.8)
                tempLayout:addChild(winSprite)
            end
        end

        local vsSprite = ui.newSprite("ggzj_2.png")
        vsSprite:setPosition(cc.p(self.cellSize.width * 0.4, self.cellSize.height * 0.4))
        vsSprite:setScale(0.8)
        tempLayout:addChild(vsSprite,5)

        local tempCheckBtn = ui.newButton({
            normalImage = "c_8.png",
            scale       = 0.8,
            text        = TR("查 看"),
            clickAction = function ( ... )
                local tempLayer = require("Guild.GuildPVP.GuildPvpFightReplayLayer").new({
                    GuildInfo = self.mGuildInfo,
                    BattleRecord = self.mBattleRecord[armyType]
                })
                self:addChild(tempLayer)
            end
        })
        tempCheckBtn:setPosition(cc.p(self.cellSize.width - 50, self.cellSize.height * 0.4))
        tempLayout:addChild(tempCheckBtn)

        return tempLayout
    end

    for k, v in ipairs(self.mBattleRecord) do
        local tempData = {
            {
                GuildInfo = self.mGuildInfo[v[1].GuildId],
                IsWin     = v[1].IsWin,
            },
            {
                GuildInfo = self.mGuildInfo[v[2].GuildId],
                IsWin     = v[2].IsWin,
            }
        }
        local tempItem = cellForListView(k, tempData)
        if not tolua.isnull(tempItem) then
             self.mListView:pushBackCustomItem(tempItem)
        end
    end
end

return GuildPvpBattleRecordLayer