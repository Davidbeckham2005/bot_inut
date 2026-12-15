--[[
    文件名：GuildPvpRankLayer.lua
	描述：公会跨服战
	创建人：yuechunlin
	创建时间：2017.4.21
-- ]]

local GuildPvpRankLayer = class("GuildPvpRankLayer", function(params)
    return CCLayerExtend.extend(require("Common.ModalColorLayer").new({
        bgImage         = "c_37.png",
        closeBtnImage   = "c_15.png",
        onCloseCallback = function(self)
            self:removeFromParent()
        end
    }))
end)

function GuildPvpRankLayer:ctor(params)
    self.mCellSize = cc.size(self.mBgSize.width - 100, 143)
    local listSize = cc.size(self.mCellSize.width, self.mBgSize.height - 130)

    self.mListView = ccui.ListView:create()
    self.mListView:setDirection(ccui.ScrollViewDir.vertical)
    self.mListView:setBounceEnabled(true)
    self.mListView:setContentSize(listSize)
    self.mListView:setPosition(cc.p((self.mBgSize.width - listSize.width) / 2 - 10, 50))
    self.mBgSprite:addChild(self.mListView)

    self:requestRankList()
end

-- 重新刷新列表数据显示
function GuildPvpRankLayer:refreshList()
    if #self.mRankList > 0 then
        for index = 1, #self.mRankList do
            local lvItem = ccui.Layout:create()
            lvItem:setContentSize(self.mCellSize)
            self.mListView:pushBackCustomItem(lvItem)
            self:refreshListItem(lvItem,index)
        end
        self.mListView:forceDoLayout()
    elseif #self.mRankList == 0 then
        local emptyHintSprite =  ui.createLabelWithBg{
            bgFilename  = "c_136.png",
            labelStr    = TR("暂无排行"),
            fontSize    = 32,
            fontName    = _FONT_PANGWA,
            needOutLine = true,
            offsetY     = -30,
            offset      = 300,
        }
        emptyHintSprite:setPosition(cc.p(self.mBgSize.width / 2, 350))
        self.mBgSprite:addChild(emptyHintSprite)
    end
end

-- 刷新列表中的一条记录
function GuildPvpRankLayer:refreshListItem( lvItem, index )
    local player = NetworkResData:getPlayerInfo()

    -- 当前cell需要显示的数据
    local tempData = self.mRankList[index] or nil

    local cellBgList = {"jd_9.png", "jd_10.png", "jd_11.png"}
    -- cell 的背景
    local tempSprite = ui.newSprite(cellBgList[index] or "c_80.png")
    tempSprite:setPosition(cc.p(self.mCellSize.width / 2, self.mCellSize.height / 2))
    lvItem:addChild(tempSprite)

    if tempData then
        -- 卡牌
        tempSprite = ui.newSprite("c_60.png")
        tempSprite:setScale(0.7)
        tempSprite:setPosition(cc.p(self.mCellSize.width * 0.15, self.mCellSize.height / 2))
        lvItem:addChild(tempSprite)

        local tempLabel = ui.newLabel({
            text        = tostring(index),
            font        = _FONT_TITLE,              
            size        = 40,                       
            color       = cc.c3b(0xFB, 0xFE, 0x00),
            needOutLine = true,               
            x           = self.mCellSize.width * 0.14, 
            y           = self.mCellSize.height / 2, 
        })
        tempLabel:setAnchorPoint(cc.p(0.5, 0.5))
        lvItem:addChild(tempLabel)

        -- 角色名
        tempLabel = ui.newLabel({
            text        = tempData.Name or "",
            size        = 28,                     
            color       = ColorList.ccBlack,     
            align       = ui.TEXT_ALIGN_LEFT,    
            valign      = ui.TEXT_VALIGN_CENTER,
        })
        tempLabel:setAnchorPoint(cc.p(0, 0.5))
        tempLabel:setPosition(cc.p(self.mCellSize.width * 0.3, self.mCellSize.height * 0.7))
        lvItem:addChild(tempLabel)

        local labelData = {
            {
                title = TR("公会:"),
                value = tempData.GuildName, -- ,
                pos = cc.p(self.mCellSize.width * 0.2,self.mCellSize.height * 0.3)
            },
            {
                title = TR("会长:"),
                value = tempData.LeaderName,
                pos = cc.p(self.mCellSize.width * 0.2,self.mCellSize.height * 0.7)
            },
            {
                title = TR("服务器:"),
                value = tempData.Zone or 0,
                pos = cc.p(self.mCellSize.width * 0.5,self.mCellSize.height * 0.5)
            },
        }

        for i,v in ipairs(labelData) do
            tempLabel = ui.newLabel({
                text        = v.title .. ColorList.black .. v.value,
                font        = _FONT_DEFAULT,
                size        = 24,
                color       = ColorList.ccBlack,
                font        = _FONT_PANGWA,
            })
            tempLabel:setAnchorPoint(cc.p(0, 0.5))
            tempLabel:setPosition(v.pos)
            lvItem:addChild(tempLabel)
        end

        ---- 查看其他玩家阵容按钮
        --local tempBtn = ui.newButton({
        --    normalImage = "c_8.png",
        --    text        = TR("查 看"),
        --    position    = cc.p(self.mCellSize.width - 140, self.mCellSize.height / 2),
        --    clickAction = function()
        --        
        --    end,
        --})
        --lvItem:addChild(tempBtn)
    end
end

--- 获取排行榜前X位玩家的信息
function GuildPvpRankLayer:requestRankList( )
    LoadingWait:begin(self)    --
    HttpRequest("GlobalGuildWarfareRank", "GetGuildBattleRank", {0}, function(retVal)
        LoadingWait:ends()
        if retVal and retVal.Status == 0 then
            self.mRankList = retVal.Value.Rank
            self:refreshList()
        end
    end)
end

--- 查看其他玩家的阵容
function GuildPvpRankLayer:requestOtherFormation(playerId, playerLv)
    LoadingWait:begin(self)
    HttpRequest("PVPinter", "GetSlotFormations", {playerId}, function(retVal)
        LoadingWait:ends()
        if retVal and retVal.Status == 0 then
            if NetworkResData:getPlayerInfo().PlayerId == playerId then
                local tempLayer = require("Formation.MyFormationLayer").new({
                    isMyself      =  true,-- 是不是玩家自己
                })
                self:addChild(tempLayer)
            else
                if not retVal.Value.Formation.PlayerInfo.Vip then
                    retVal.Value.Formation.PlayerInfo.Vip = retVal.Value.Vip or 0
                end

                local tempLayer = require("Formation.PlayerFormationLayer").new({
                    isMyself      = false,
                    formationInfo = retVal.Value.Formation,
                    battleSkills  = retVal.Value.SkillInfos,
                    combatPet     = retVal.Value.CombatPet,
                    playerLv      = playerLv,
                })
                self:addChild(tempLayer)
            end
        end
    end)
end

return GuildPvpRankLayer