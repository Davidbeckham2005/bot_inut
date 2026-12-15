--[[
    文件名：CrossSeverRankLayer.lua
	描述：跨服战排行榜
	创建人：yuechunlin
	创建时间：2016.3.22
-- ]]

-- 每次登陆后只拉取一次
local rankList = {} 
local curPage = 0
-- 一共5页,总共50名
local totalPage = 5

local CrossServerRankLayer = class("CrossServerRankLayer", function(params)
    return CCLayerExtend.extend(require("Common.ModalColorLayer").new({
        bgImage = "c_37.png",
        closeBtnImage = "c_15.png",
        onCloseCallback = function(self)
            self:removeFromParent()
        end
    }))
end)

function CrossServerRankLayer:ctor(params)
    rankList = {}
    curPage = 0
    self.mRankList = rankList  -- 排行榜数据列表

    -- 创建背景控件
    --self:createBg(params.bgFile,params.titleFile,params.bgSize)
    self.mCellSize = cc.size(self.mBgSize.width - 100, 143)
    local listSize = cc.size(self.mCellSize.width, self.mBgSize.height - 130)

    self.mListView = ccui.ListView:create()
    self.mListView:setDirection(ccui.ScrollViewDir.vertical)
    self.mListView:setBounceEnabled(true)
    self.mListView:setContentSize(listSize)
    self.mListView:setPosition(cc.p((self.mBgSize.width - listSize.width) / 2 - 10, 50))
    self.mBgSprite:addChild(self.mListView)

    self.mListView:addScrollViewEventListener(function(pSender,event)
            if event == ccui.ScrollviewEventType.scrollToBottom and not self.mIsLoading then       
                if curPage + 1 < totalPage then
                    curPage = curPage + 1
                    self:topRankListRequest(curPage)
                end
            end
        end)

    if #self.mRankList > 0 then
        self:refreshList()
    else
        self:topRankListRequest(0)
    end
end

-- 创建背景控件
function CrossServerRankLayer:createBg( bgFile,titleFile,bgSize)
    
end

-- 重新刷新列表数据显示
function CrossServerRankLayer:refreshList()
    --self.mListView:removeAllItems()
    if #self.mRankList > 0 then
        for index = 1, #self.mRankList do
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
            fontName    = _FONT_PANGWA,
            needOutLine = true,
            offsetY     = -30,
            offset      = 300,
        }
        emptyHintSprite:setPosition(cc.p(self.mBgSize.width / 2, 350))
        self:addChild(emptyHintSprite)
    end
end

-- 刷新列表中的一条记录
function CrossServerRankLayer:refreshListItem( lvItem,index )
    local player = NetworkResData:getPlayerInfo()

    -- 当前cell需要显示的数据
    local tempData = self.mRankList[index] or nil
    local tempIndex = index + #rankList

    local cellBgList = {"jd_9.png", "jd_10.png", "jd_11.png"}
    -- cell 的背景
    local tempSprite = cc.Sprite:create(cellBgList[tempIndex] or "c_80.png")
    tempSprite:setPosition(cc.p(self.mCellSize.width / 2, self.mCellSize.height / 2))
    lvItem:addChild(tempSprite)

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
            tempCard:setHero({HeroModelId = heroModelId}, {--[[CardShowAttr.eBorder]]})
            lvItem:addChild(tempCard)
            tempCard:setPosition(cc.p(self.mCellSize.width * 0.22, self.mCellSize.height * 0.5))

            -- 段位框
            local danLv = tonumber(tempData.PVPInterLv) or 1
            if danLv == 100 then danLv = 8
            elseif danLv > 20 then danLv = danLv - 20 end
            if danLv < 1 or danLv > 8 or not PvpinterLvRelation.items[danLv] then danLv = 1 end
            local lvCfg = PvpinterLvRelation.items[danLv]
            local frameImg = (lvCfg and lvCfg.rankHeadFrame) or string.format("kfpw_%02d.png", danLv + 8)
            tempSprite = ui.newSprite(frameImg)
            tempSprite:setPosition(cc.p(tempCard:getContentSize().width / 2,tempCard:getContentSize().height / 2 + 10))
            tempCard:addChild(tempSprite)

            -- 段位
            tempLabel = ui.newLabel({
                text = (lvCfg and lvCfg.name) or "",
                font = _FONT_PANGWA,
                color = ColorList.ccGold,
                size = 24,
                needOutLine = true,
            })
            tempLabel:setPosition(cc.p(tempSprite:getContentSize().width / 2,15))
            tempSprite:addChild(tempLabel)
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

        local labelData = {
            -- 战力
            [1] = {
                    title = TR("战力:"),
                    value = tempData.FAP or 0,
                    pos = cc.p(self.mCellSize.width * 0.3,self.mCellSize.height * 0.3)
                },
            -- 胜率
            [2] = {
                    title = TR("胜率:"),
                    value = string.format("%d%%",tempData.WinRate or 0) ,
                    pos = cc.p(self.mCellSize.width * 0.6,self.mCellSize.height * 0.3)
                },
            -- 积分
            [3] = {
                    title = TR("积分:"),
                    value = tempData.Rate or 0,
                    pos = cc.p(self.mCellSize.width * 0.6,self.mCellSize.height * 0.7)
                },
        }

        for i,v in ipairs(labelData) do
            tempLabel = ui.newLabel({
                text = v.title,
                font = _FONT_DEFAULT,               -- 显示的字体, 默认为 _FONT_DEFAULT
                size = 24,                          -- 显示字体的大小,默认为24号字
                color = ColorList.ccBlack,          -- 显示的颜色，默认为 ColorList.ccWhite
                align = ui.TEXT_ALIGN_LEFT,         -- 水平对齐方式, 默认为 ui.TEXT_ALIGN_LEFT
                valign = ui.TEXT_VALIGN_CENTER,     -- 垂直对齐方式，默认为 ui.TEXT_VALIGN_CENTER
            })
            tempLabel:setAnchorPoint(cc.p(0, 0.5))
            tempLabel:setPosition(v.pos)
            lvItem:addChild(tempLabel)

            local bgSprite,lab = ui.createLabelWithBg({
                bgFilename = "c_63.png", 
                bgSize = cc.size(117,33),     
                labelStr = v.value,   
                fontSize = 24,   
                fontName = _FONT_DEFAULT,      
                alignType = ui.TEXT_ALIGN_CENTER,  
                color = ColorList.ccGreen,
            })
            bgSprite:setPosition(cc.p(v.pos.x + 125,v.pos.y))
            lvItem:addChild(bgSprite)
        end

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
                self:otherFormationRequest(tempData.PlayerId or tempData.Id, tempData.Lv)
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
function CrossServerRankLayer:topRankListRequest( page )
    if self.mIsLoading then return end
    self.mIsLoading = true
    LoadingWait:begin(self)    --
    HttpRequest("PVPinter", "GetPVPInterTopRank", { page }, function(retVal)
        self.mIsLoading = false
        LoadingWait:ends()
        if retVal and retVal.Status == 0 and type(retVal.Value) == "table" then
            totalPage = retVal.Value.TotalPage or 1
            self.mRankList = retVal.Value.PVPinterTopRank or {}
            self:refreshList()
            for i,v in ipairs(self.mRankList) do
                table.insert(rankList,v)
            end
        end
    end)
end

--- 查看其他玩家的阵容
function CrossServerRankLayer:otherFormationRequest(playerId, playerLv)
    LoadingWait:begin(self)    --
    HttpRequest("PVPinter", "GetSlotFormations", {playerId}, function(retVal)
        LoadingWait:ends()
        if retVal and retVal.Status == 0 and type(retVal.Value) == "table" then
            if NetworkResData:getPlayerInfo().PlayerId == playerId then
                local tempLayer = require("Formation.MyFormationLayer").new({
                    isMyself      =  true,-- 是不是玩家自己
                })
                self:addChild(tempLayer)
            else
                local formation = retVal.Value.Formation or retVal.Value
                formation.PlayerInfo = formation.PlayerInfo or {}
                if not formation.PlayerInfo.Vip then
                    formation.PlayerInfo.Vip = retVal.Value.Vip or 0
                end

                local tempLayer = require("Formation.PlayerFormationLayer").new({
                    isMyself      = false,-- 是不是玩家自己
                    formationInfo = formation,          -- 阵容信息
                    battleSkills  = retVal.Value.SkillInfos or {},         -- 上阵的主角技能
                    combatPet     = retVal.Value.CombatPet,
                    playerLv      = playerLv,                        -- 玩家等级
                })
                self:addChild(tempLayer)
            end
        end
    end)
end

return CrossServerRankLayer