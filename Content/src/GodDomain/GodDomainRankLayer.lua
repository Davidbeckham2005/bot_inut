--[[
    文件名：GodDomainRankLayer.lua
    描述：神域争霸排行榜
    创建人：yuechunlin
    创建时间：2017.01.09
-- ]]

local GodDomainRankLayer = class("GodDomainRankLayer", function(pageType)
    return require("Common.ModalColorLayer").new({
        bgImage         = "c_181.png",
        bgSize          = cc.size(773, 515),
        title           = TR("排行榜"),
    })
end)

local pageType = {
    eThisSeason = 0,   -- 本赛季
    eLastSeason = 1,   -- 上赛季
}

function GodDomainRankLayer:ctor( page )
    self.showTag = page or pageType.eThisSeason

    -- 初始化数据(当前页)
    self.curIndex = 1

    -- 初始化页面
    self:initLayer()
end

function GodDomainRankLayer:initLayer()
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
    
    -- 创建分页
    self:showTabLayer()
end

function GodDomainRankLayer:showTabLayer()
    local tabItems = {
        {
            tag          = pageType.eThisSeason,
            text         = TR("本赛季"),
        },
        {
            tag          = pageType.eLastSeason,
            text         = TR("上赛季"),
        }
    }

    local function cellOfPage(parent, tag)
        parent:removeAllChildren()
        if tag == pageType.eThisSeason then
            -- 获取本赛季排行榜的总页数
            self:getTotalPage(parent, pageType.eThisSeason)

        elseif tag == pageType.eLastSeason then
            -- 获取上赛季排行榜的总页数
            self:getTotalPage(parent, pageType.eLastSeason)
        end
     end

    self.mListViewSize = cc.size(740, 330)

    -- 创建tab
    self.tabLayer = require("Common.TabView").new({
        selectedImage       = "c_9.png",
        normalImage         = "c_10.png",
        cellSize            = cc.size(740, 370),
        tabMargin           = 0,
        tabAlign            = 4,
        default             = self.showTag,
        cellHandler         = cellOfPage,
        tabList             = tabItems,
    })
    self.tabLayer:setPosition(cc.p(20, self.mBgSize.height * 0.03))
    self.mBgSprite:addChild(self.tabLayer)
end

function GodDomainRankLayer:thisSeasonLayer(parent)
    -- 初始化数据(当前页)
    self.mThisCurIndex = 1

    -- 创建排行榜ListView
    self.thisSeasonlistView = ccui.ListView:create()
    self.thisSeasonlistView:setDirection(ccui.ScrollViewDir.vertical)
    self.thisSeasonlistView:setBounceEnabled(true)
    self.thisSeasonlistView:setGravity(ccui.ListViewGravity.centerVertical)
    self.thisSeasonlistView:setContentSize(self.mListViewSize)
    self.thisSeasonlistView:setPosition(cc.p(0, 35))
    parent:addChild(self.thisSeasonlistView)

    -- 初始化listView
    self:refreshList(self.mThisCurIndex, pageType.eThisSeason)

    self.thisSeasonlistView:addScrollViewEventListener(function(sender, eventType)
        if eventType == ccui.ScrollviewEventType.bounceBottom then
            if self.mIsRequest == true then return end
            -- 判断是否已全部加载完所有数据
            if self.mThisCurIndex > self.mThisTotalPage then
                if self.infoItem then
                    return
                else
                    self.infoItem = self:createInfoItem()
                    self.thisSeasonlistView:pushBackCustomItem(self.infoItem)
                end
            else
                self:refreshList(self.mThisCurIndex, pageType.eThisSeason)
            end
        end
    end)
end

function GodDomainRankLayer:lastSeasonLayer(parent)
    -- 初始化数据(当前页)
    self.mLastCurIndex = 1

    -- 创建排行榜ListView
    self.lastSeasonlistView = ccui.ListView:create()
    self.lastSeasonlistView:setDirection(ccui.ScrollViewDir.vertical)
    self.lastSeasonlistView:setBounceEnabled(true)
    self.lastSeasonlistView:setGravity(ccui.ListViewGravity.centerVertical)
    self.lastSeasonlistView:setContentSize(self.mListViewSize)
    self.lastSeasonlistView:setPosition(cc.p(0, 35))
    parent:addChild(self.lastSeasonlistView)

    -- 初始化listView
    self:refreshList(self.mLastCurIndex, pageType.eLastSeason)

    self.lastSeasonlistView:addScrollViewEventListener(function(sender, eventType)
        if eventType == ccui.ScrollviewEventType.bounceBottom then
            if self.mIsRequest == true then return end
            if self.mLastCurIndex > self.mLastTotalPage then
                if self.infoItem ~= nil then
                    return
                else
                    self.infoItem = self:createInfoItem()
                    self.lastSeasonlistView:pushBackCustomItem(self.infoItem)
                end
            else
                self:refreshList(self.mLastCurIndex, pageType.eLastSeason)
            end
        end
    end)
end

-- 赛季排名cell
function GodDomainRankLayer:createSeasonView(index, data, tag)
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
        text        = string.format("%s",data.Zone),
        size        = 22,
        --color       = ColorList.ccGold,
        font        = _FONT_PANGWA,
        needOutLine = true,
    })
    guildLabel:setAnchorPoint(cc.p(0, 0.5))
    guildLabel:setPosition(cc.p(250, cellSize.height * 0.5))
    cellBgSprite:addChild(guildLabel)

    -- 积分
    local integralLabel = ui.newLabel({
        text        = string.format(TR("积分：#00FF00%s"),data.FightScore or 0),
        size        = 22,
        --color       = ColorList.ccGreen,
        font        = _FONT_PANGWA,
        needOutLine = true,
    })
    integralLabel:setAnchorPoint(cc.p(0, 0.5))
    integralLabel:setPosition(cc.p(250, cellSize.height * 0.25))
    cellBgSprite:addChild(integralLabel)

    -- 飞行器头像
    local MountModelId = (data.MountModelId and data.MountModelId ~= 0) and data.MountModelId or 26010001
    local baseInfo = GoddomainMountModel.items[MountModelId] or GoddomainMountModel.items[26010001]
    if baseInfo and baseInfo.pic then
        local btnEffect = ui.newEffect({
            effectName  = baseInfo.pic,
            scale       = 0.6,
            loop        = true,
            endRelease  = false,
        })
        btnEffect:setPosition(620, cellSize.height / 2)
        cellBgSprite:addChild(btnEffect)
    end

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

--添加下拉结束的说明
function GodDomainRankLayer:createInfoItem()
    --容器
    local layout = ccui.Layout:create()
    layout:setContentSize(cc.size(608, 50))

    self.infoLabel =  ui.newLabel({
        text        = TR("没有更多数据"),
        font        = _FONT_PANGWA,
        color       = ColorList.ccBlack,
        size        = 24,
        x           = self.mListViewSize.width / 2,
        y           = 25,
    })
    layout:addChild(self.infoLabel)
    return layout
end

function GodDomainRankLayer:NoDataLayer( parent )
    local emptyHintSprite =  ui.createLabelWithBg{
        bgFilename  = "c_136.png",
        labelStr    = TR("暂无排行"),
        fontSize    = 32,
        fontName    = _FONT_PANGWA,
        needOutLine = true,
        offsetY     = -30,
        offset      = 300,
    }
    emptyHintSprite:setPosition(cc.p(parent:getContentSize().width / 2, parent:getContentSize().height / 2))
    parent:addChild(emptyHintSprite)
end

-- 显示玩家自己的信息
function GodDomainRankLayer:showSelfInfo(parent)
    -- 底部信息栏
    local BottomUI = ccui.Scale9Sprite:create("c_20.png")
    BottomUI:setContentSize(cc.size(600, 30))
    BottomUI:setPosition(cc.p(self.mListViewSize.width / 2, 17))
    parent:addChild(BottomUI)

    -- 我的排行
    local myRankLable = ui.newLabel({
        text            = "",
        size            = 24,
        needOutLine     = true,
        font            = _FONT_PANGWA,
        x               = BottomUI:getContentSize().width * 0.5,
        y               = BottomUI:getContentSize().height * 0.5
    })
    BottomUI:addChild(myRankLable)

    if self.rankInfo.Rank == 0 then
        myRankLable:setPosition(240, 18)
        myRankLable:setString(TR("暂无排名"))
    else
        local winRatio = math.floor((self.rankInfo.WinRatio or 0) * 100 + 0.5)
        myRankLable:setString(string.format(TR("我的排名:#00FF00%d #FFFFFF胜率:#00FF00%s%%#FFFFFF 积分:#00FF00%d#FFFFFF"), self.rankInfo.Rank or 0, winRatio, self.rankInfo.FightScore or self.rankInfo.Score or 0))
    end
end

------------------网络相关----------------
--params
--[[
    tag   -- 0:为当前赛季，1为上个赛季
    curIndex   -- 当前页数
-- ]]
function GodDomainRankLayer:refreshList(curIndex, tag)
    self.mIsRequest = true
    LoadingWait:begin(self)
    HttpRequest("GodDomain", "GetGodDomainRankData", {curIndex, tag}, function( retVal )
        LoadingWait:ends()
        if retVal and retVal.Status == 0 then
            if retVal.Value.GodDomainRankInfo.Rank then
                local rankData = retVal.Value.GodDomainRankInfo.Rank

                table.sort(rankData, function(a, b)
                    return a.Rank < b.Rank
                end)

                local tempListView = (tag == pageType.eThisSeason and self.thisSeasonlistView or self.lastSeasonlistView)
                for i, v in ipairs(rankData) do
                    local tempItem = self:createSeasonView(i + 10 * (curIndex - 1), v, tag)
                    if not tolua.isnull(tempItem) then
                        tempListView:pushBackCustomItem(tempItem)
                    end
                end
                if tag == pageType.eThisSeason then
                    self.mThisCurIndex = curIndex + 1
                else
                    self.mLastCurIndex = curIndex + 1
                end
            end
        end
        self.mIsRequest = false
    end)
end

-- 获取排行榜的总页数
function GodDomainRankLayer:getTotalPage(parent, tag)
    LoadingWait:begin(self)
    HttpRequest("GodDomain", "GetGodDomainRankTotalPage", {tag}, function( retVal )
        LoadingWait:ends()
        if retVal and retVal.Status == 0 then
            self.rankInfo = retVal.Value.MyRank

            if tag == pageType.eThisSeason then
                if retVal.Value.TotalPage == 0 then
                    self:NoDataLayer(parent)
                else
                    -- 显示自己的排名信息
                    self:showSelfInfo(parent)

                    self.mThisTotalPage = retVal.Value.TotalPage
                    self.infoItem       = nil

                    self:thisSeasonLayer(parent)
                end
            else
                if retVal.Value.TotalPage == 0 then
                    self:NoDataLayer(parent)
                else
                    -- 显示自己的排名信息
                    self:showSelfInfo(parent)
                    
                    self.mLastTotalPage = retVal.Value.TotalPage
                    self.infoItem       = nil

                    self:lastSeasonLayer(parent)
                end
            end
        end
    end)
end

-- 查看玩家阵容
function GodDomainRankLayer:getSquadDaTa(PlayerId, tag)
    LoadingWait:begin(self)
    HttpRequest("GodDomain", "GetGodDomainPlayerRankData", {tag, PlayerId}, function( retVal )
        LoadingWait:ends()
        if retVal and retVal.Status == 0 and retVal.Value and retVal.Value.Formation and retVal.Value.Formation ~= "" then
            local formation = type(retVal.Value.Formation) == "string" and json.decode(retVal.Value.Formation) or retVal.Value.Formation
            if type(formation) == "table" and not tolua.isnull(self) then
                local tempLayer = require("Formation.PlayerFormationLayer").new({
                    isMyself      = false,
                    formationInfo = formation,
                    battleSkills  = formation.SkillInfos or {},
                    combatPet     = formation.CombatPet,
                })
                self:addChild(tempLayer, 50)
            end
        end
    end)
end

return GodDomainRankLayer