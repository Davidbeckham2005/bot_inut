--[[
    文件名：GuildBossLayer.lua
    描述：公会妖王
    创建人：yuechunlin
    创建时间：2016....
-- ]]

require("Data.Rule")
local TabView = require("Common.TabView")

local TagEnum = {
    eGuild      = 1,
    eBody       = 2,
    eFullServer = 3,
}

local GuildBossLayer = class("GuildBossLayer", function( params )
  local layer
    layer = CCLayerExtend.extend(require("Common.ModalColorLayer").new({
            bgImage         = "phb_7.jpg",
            needDealMargin  = true,
            closeBtnImage   = "c_15.png",
        }))
    layer.mNodeRoot = layer.mBgSprite

    local function onNodeEvent(event)
        if "enter" == event then
            if layer.onEnter then
                layer:onEnter()
            end
        elseif ("enterTransitionFinish" == event) and (layer.onEnterTransitionFinish) then
            layer:onEnterTransitionFinish()
        end
    end
    layer:registerScriptHandler(onNodeEvent)
    return layer
end)

function GuildBossLayer:ctor( params )
    self.mCurTag = TagEnum.eGuild
    self.mBaseInfo = {}     -- 公会boss基本信息
    self.mRankList = {}       -- 排行数据
    self.mMyRankInfo = {}     -- 自己的排名信息
    
    self:createTopUI()
    self:createButton()
    self:createRightUI()

    self:requestBaseInfo(function ( ... )
        self:createLeftUI(self.mBaseInfo)
        self:requestRankList()
    end)
end

function GuildBossLayer:onEnter( ... )
    Notification:registerAutoObserver(self.mNodeRoot, function ( ... )
        self:requestBaseInfo(function ( ... )
            self._refresh_inspire_info()
        end)
    end, {EventsName.eGuildBossBoost})

    Notification:registerAutoObserver(self.mNodeRoot, function ( ... )
        self:requestRankList()
    end, {EventsName.eGuildBossRank})
end

function GuildBossLayer:createTopUI( ... )
    local tempSprite = ui.newScale9Sprite("phb_6.png")
    tempSprite:setContentSize(cc.size(self.mBgSize.width,66))
    tempSprite:setPosition(cc.p(self.mBgSize.width / 2,607))
    self.mNodeRoot:addChild(tempSprite)

    local tempLabel = ui.newLabel({
        text      = TR("公会妖王"),
        color     = cc.c3b(255,206,85),
        font      = _FONT_PANGWA,
        needOutLine   = true,
        size      = 40,
    })
    tempLabel:setPosition(cc.p(self.mBgSize.width / 2,33))
    tempSprite:addChild(tempLabel)

    local playerInfo = NetworkResData:getPlayerInfo()
    local coinNode = ui.createLabelWithBg({
        bgFilename  = getDaibiImage(ResourcetypeSub.eGold,0),
        labelStr    = NumberToBigUnit(playerInfo.Gold),
        fontSize    = 24,
        fontName    = _FONT_PANGWA,
        offset    = 40,
    })
    coinNode:setPosition(cc.p(self.mBgSize.width * 0.8,33))
    tempSprite:addChild(coinNode)

    local diamondNode = ui.createLabelWithBg({
        bgFilename = getDaibiImage(ResourcetypeSub.eDiamond,0),
        labelStr    = NumberToBigUnit(playerInfo.Diamond),
        fontSize    = 24,
        fontName    = _FONT_PANGWA,
        offset    = 40,
    })
    diamondNode:setPosition(cc.p(self.mBgSize.width * 0.65,33))
    tempSprite:addChild(diamondNode)
end

function GuildBossLayer:createButton( ... )
  local buttonInfo = {
    [1] = {
        normalImage = "zh_4.png",
        position = cc.p(220,530),
        visible = true,
        clickAction = function()
            ui.showRole(RuleDescription.eGuildBoss.desInfor)
        end
    },
    [2] = {
        normalImage = "ghboss_1.png",
        position = cc.p(150,80),
        visible = true,
        clickAction = function()
            if self.mBaseInfo.InspireBuffOpenState == 1 then
                ui.showFlashView({parent = self,text = TR("你已经鼓舞了!")})
                return
            end
            local layer
            layer = require("Common.MessageBoxLayer").new({
                bgImage     = "c_43.png",
                title       = TR("提示"),
                leftBtnTitle  = TR("确定"),
                rightBtnTitle   = TR("取消"),
                content     = string.format(TR("鼓舞将提高公会成员打公会妖王{06FF00}%d%%{000000}伤害,需要花费{%s}{06FF00}%d{000000},你确定要鼓舞吗?"),
                    GuildConfig.items[1].addAttack / 100,getDaibiImage(ResourcetypeSub.eDiamond),GuildConfig.items[1].buffUseDimonds),
                leftBtnCallback = function ( ... )
                    layer:removeFromParent()
                    if NetworkResData:getPlayerAttr(ResourcetypeSub.eDiamond) < GuildConfig.items[1].buffUseDimonds then
                        ShowBuyDiamondHint()
                        return
                    end
                    self:requestInspire()
                end,
                rightBtnCallback = function ( ... )
                    layer:removeFromParent()
                end
            })
            self:addChild(layer)
        end,
    },
    [3] = {
        normalImage = "ghboss_2.png",
        position = cc.p(465,80),
        visible = true,
        clickAction = function()
            if GuildConfig.items[1].bossBattleNum <= self.mBaseInfo.FightCount then
                ui.showFlashView({parent = self,text = TR("今日挑战次数已用完!")})
                return
            end
            self:requestFightInfo()
        end,
    },
  }

  for i,v in ipairs(buttonInfo) do
      local button = ui.newButton(v)
      self.mNodeRoot:addChild(button)
  end
end

function GuildBossLayer:createLeftUI( data )
    local inspireLabel = ui.newLabel({
        text    = TR("鼓舞时限"),
        font    = _FONT_PANGWA,
        size    = 24,
        needOutLine = true,
    })
    inspireLabel:setPosition(cc.p(295,155))
    self.mNodeRoot:addChild(inspireLabel)

    local inspireTimeLabel = ui.newLabel({
        text    = (data.InspireBuffOpenState == 1) and formatTime(GuildConfig.items[1].seconds - NetworkResData:getCurrentTime() + data.InspireBuffOpenTime) or TR("暂未鼓舞"),
        font    = _FONT_PANGWA,
        size    = 22,
        needOutLine = true,
    })
    inspireTimeLabel:setPosition(cc.p(295,120))
    self.mNodeRoot:addChild(inspireTimeLabel)

    local damageLabel = ui.newLabel({
        text    = TR("伤害增加"),
        font    = _FONT_PANGWA,
        size    = 24,
        needOutLine = true,
    })
    damageLabel:setPosition(cc.p(295,80))
    self.mNodeRoot:addChild(damageLabel)

    local damageValueLabel = ui.newLabel({
        text    = (data.InspireBuffOpenState == 1) and string.format("%d%%",GuildConfig.items[1].addAttack / 100) or "0%",
        font    = _FONT_PANGWA,
        size    = 22,
        needOutLine = true,
    })
    damageValueLabel:setPosition(cc.p(295,45))
    self.mNodeRoot:addChild(damageValueLabel)

    -- 刷新鼓舞信息
    local function refreshInspireInfo( ... )
        inspireTimeLabel:stopAllActions()
        schedule(inspireTimeLabel,function ( ... )
            local openTime = (self.mBaseInfo and self.mBaseInfo.InspireBuffOpenTime) or data.InspireBuffOpenTime or 0
            local endTime = GuildConfig.items[1].seconds - NetworkResData:getCurrentTime() + openTime
            if endTime <= 0 then
                endTime = 0
                inspireTimeLabel:setString(TR("暂未鼓舞"))
                damageValueLabel:setString("0%")
                inspireTimeLabel:stopAllActions()
                -- 鼓舞时间到
                if self.mBaseInfo then
                    self.mBaseInfo.InspireBuffOpenState = 0
                end
            else
                inspireTimeLabel:setString(formatTime(endTime))
                damageValueLabel:setString(string.format("%d%%",GuildConfig.items[1].addAttack / 100))
            end
        end,1)
    end

    if data.InspireBuffOpenState == 1 then
        refreshInspireInfo()
    end
    self._refresh_inspire_info = refreshInspireInfo

    local challengeTimesLabel = ui.newLabel({
        text    = TR("剩余挑战次数:")..tostring(GuildConfig.items[1].bossBattleNum - data.FightCount),
        font    = _FONT_PANGWA,
        size    = 24,
        needOutLine = true,
    })
    challengeTimesLabel:setPosition(cc.p(475,155))
    self.mNodeRoot:addChild(challengeTimesLabel)

    local figureBoss = figure.createFigure({
        heroModelID = data.BossModelId,
        parent    =  self.mNodeRoot,
        position  = cc.p(350, 190),
        scale     = (data.BossModelId == 12015021) and 0.4 or 0.8,
    })

    local skillInfoBgSprite = ui.newSprite("sz_11.png")
    skillInfoBgSprite:setPosition(cc.p(140,465))
    skillInfoBgSprite:setVisible(false)
    skillInfoBgSprite:setAnchorPoint(cc.p(0,0.5))
    self.mNodeRoot:addChild(skillInfoBgSprite,5)

    local skillTypeSprite = ui.newSprite("c_97.png")
    skillTypeSprite:setPosition(cc.p(60,190))
    skillInfoBgSprite:addChild(skillTypeSprite)

    local skillNameLabel = ui.newLabel({
        text    = "",
        color   = ColorList.ccBlack,
        size    = 22,
    })
    skillNameLabel:setAnchorPoint(cc.p(0,0.5))
    skillNameLabel:setPosition(cc.p(110,190))
    skillInfoBgSprite:addChild(skillNameLabel)

    local skillInfoLabel = ui.newLabel({
        text        = "",
        size        = 20,
        color       = ColorList.ccBlack,
        align       = ui.TEXT_ALIGN_LEFT,
        valign      = ui.TEXT_VALIGN_CENTER,
        dimensions  = cc.size(220,0),
    })
    skillInfoLabel:setPosition(145,75)
    skillInfoBgSprite:addChild(skillInfoLabel)

    local function showSkillInfo( infoStr,textureName,name,posY )
        if not tolua.isnull(skillInfoLabel) then
            skillInfoLabel:setString(infoStr)
        end

        skillTypeSprite:setTexture(textureName)
        skillNameLabel:setString(name)

        skillInfoBgSprite:setPositionY(posY)
        skillInfoBgSprite:setOpacity(0)
        skillInfoBgSprite:setScale(0.2)
        skillInfoBgSprite:setVisible(true)
        skillInfoBgSprite:stopAllActions()

        local eventLayout = ccui.Layout:create()
        eventLayout:setContentSize(display.size)
        eventLayout:setTouchEnabled(true)
        self:addChild(eventLayout,256)

        eventLayout:addTouchEventListener(function(sender, event)
            if event == ccui.TouchEventType.ended then
                skillInfoBgSprite:setVisible(false)
                eventLayout:removeFromParent()
            end
        end)

        local actions = {
            [1] = cc.FadeIn:create(0.1),
            [2] = cc.DelayTime:create(3),
            [3] = cc.FadeOut:create(0.1),
            [4] = cc.CallFunc:create(function( ... )
                if not tolua.isnull(eventLayout) then
                    eventLayout:removeFromParent()
                end

                skillInfoBgSprite:setVisible(false)
            end),
        }
        skillInfoBgSprite:runAction(cc.Sequence:create(actions))
        skillInfoBgSprite:runAction(cc.ScaleTo:create(0.15,1.0))
    end

    -- 创建三个技能图标,以及简介
    local tempButton = ui.newButton({
        normalImage = "ghboss_7.png",
        position  = cc.p(80,465),
        clickAction = function()
            local NAID = HeroModel.items[self.mBaseInfo.BossModelId].NAID
            local AttackInfo = AttackModel.items[NAID]
            showSkillInfo(AttackInfo.intro,"c_97.png",AttackInfo.name,465)
        end,
    })
    self.mNodeRoot:addChild(tempButton)

    local skillMarkSprite = ui.newSprite("c_97.png")
    skillMarkSprite:setPosition(cc.p(70,70))
    tempButton:addChild(skillMarkSprite)

    tempButton = ui.newButton({
        normalImage = "ghboss_5.png",
        position  = cc.p(80,345),
        clickAction = function()
            local RAID = HeroModel.items[self.mBaseInfo.BossModelId].RAID
            local AttackInfo = AttackModel.items[RAID]
            showSkillInfo(AttackInfo.intro,"c_98.png",AttackInfo.name,345)
        end,
    })
    self.mNodeRoot:addChild(tempButton)

    skillMarkSprite = ui.newSprite("c_98.png")
    skillMarkSprite:setPosition(cc.p(70,70))
    tempButton:addChild(skillMarkSprite)

    tempButton = ui.newButton({
        normalImage = "ghboss_6.png",
        position  = cc.p(80,225),
        clickAction = function()
            local bossInfo = GuildBossModel.items[self.mBaseInfo.BossModelId]
            local str = string.gsub(bossInfo.des,"LB","\n")
            showSkillInfo(str,"c_249.png",TR("特性"),225)
        end,
    })
    self.mNodeRoot:addChild(tempButton)

    skillMarkSprite = ui.newSprite("c_249.png")
    skillMarkSprite:setPosition(cc.p(70,70))
    tempButton:addChild(skillMarkSprite)
end

function GuildBossLayer:createRightUI( ... )
    local tabList = {
        [1] = {
            text = TR("玩家排行"),
            tag  = TagEnum.eBody,
        },
        [2] = {
            text = TR("公会排行"),
            tag  = TagEnum.eGuild,
        },
        [3] = {
            text = TR("全服排行"),
            tag  = TagEnum.eFullServer,
        }
    }

    local tabListNode = TabView.new({
        normalImage    = "c_10.png",
        selectedImage  = "c_9.png",
        disabledImage  = "c_10.png",
        default        = self.mCurTag,
        tabList        = tabList,
        tabMargin      = 10,
        tabPosition    = TabView.eTop,
        tabAlign       = TabView.eLeft,
        cellSize       = cc.size(0,0),
        changedHandler = function ( tag, index )
            self.mCurTag = tag
            if self.mRankListView then
                self.mRankListView._reload_data(self.mRankList[tag],tag)
            end
        end
    })
    tabListNode:setPosition(cc.p(595,490))
    self.mNodeRoot:addChild(tabListNode)

    local tempSprite = ui.newScale9Sprite("c_19.png")
    tempSprite:setAnchorPoint(cc.p(0,0.5))
    tempSprite:setContentSize(cc.size(505,7))
    tempSprite:setPosition(cc.p(595,487))
    self.mNodeRoot:addChild(tempSprite,5)

    local listViewBgSprite = ui.newScale9Sprite("ghboss_3.png")
    listViewBgSprite:setContentSize(cc.size(510,460))
    listViewBgSprite:setPosition(cc.p(850,255))
    self.mNodeRoot:addChild(listViewBgSprite)

    local listViewSize = cc.size(500,410)
    local cellSize = cc.size(listViewSize.width,30)
    self.mRankListView = ccui.ListView:create()
    self.mRankListView:setDirection(ccui.ScrollViewDir.vertical)
    self.mRankListView:setBounceEnabled(true)
    self.mRankListView:setContentSize(listViewSize)
    self.mRankListView:setPosition(cc.p(600, 35))
    self.mNodeRoot:addChild(self.mRankListView)
  
    local function cellFor_Guild( data, isTitle )
        local layout = ccui.Layout:create()
        layout:setContentSize(cellSize)

        local fontSize = (isTitle and 24 or 20)
        local tempLabelInfo = {
            {x = 40,  text = tostring(data.Rank)},
            {x = 120, text = tostring(data.Lv)},
            {x = 250, text = data.GuildName},
            {x = 400, text = (type(data.Score) == "string" and data.Score or NumberToBigUnit(data.Score, 2))}
        }
        for _, v in ipairs(tempLabelInfo) do
            local tempLabel = ui.newLabel({
                text = v.text,
                font = _FONT_PANGWA,
                size = fontSize,
            })
            tempLabel:setPosition(cc.p(v.x, cellSize.height / 2))
            layout:addChild(tempLabel)
        end
        return layout
    end

    local function cellFor_Body( data,isTitle )
        local layout = ccui.Layout:create()
        layout:setContentSize(cellSize)

        local fontSize = (isTitle and 24 or 20)
        local tempLabelInfo = {
            {x = 40,  text = tostring(data.Rank)},
            {x = 120, text = tostring(data.Lv)},
            {x = 210, text = data.Name},
            {x = 340, text = data.GuildName},
            {x = 450, text = (type(data.Score) == "string" and data.Score or NumberToBigUnit(data.Score, 2))}
        }
        for _, v in ipairs(tempLabelInfo) do
            local tempLabel = ui.newLabel({
                text = v.text,
                font = _FONT_PANGWA,
                size = fontSize,
            })
            tempLabel:setPosition(cc.p(v.x, cellSize.height / 2))
            layout:addChild(tempLabel)
        end
        return layout
    end

    local function cellFor_FullServer( data, isTitle )
        local layout = ccui.Layout:create()
        layout:setContentSize(cellSize)

        local fontSize = (isTitle and 24 or 20)
        local tempLabelInfo = {
            {x = 40,  text = tostring(data.Rank)},
            {x = 120, text = tostring(data.GuildLv)},
            {x = 210, text = data.GuildName},
            {x = 340, text = data.Zone},
            {x = 450, text = (type(data.TotalHurt) == "string" and data.TotalHurt or NumberToBigUnit(data.TotalHurt, 2))}
        }
        for _, v in ipairs(tempLabelInfo) do
            local tempLabel = ui.newLabel({
                text = v.text,
                font = _FONT_PANGWA,
                size = fontSize,
            })
            tempLabel:setPosition(cc.p(v.x, cellSize.height / 2))
            layout:addChild(tempLabel)
        end
        return layout
    end

    local function createTitleLayout( func, tag )
        if not tolua.isnull(self.titleLayout) then
          self.titleLayout:removeFromParent()
        end

        if tag == TagEnum.eFullServer then
            self.titleLayout =  func({
                Rank      = TR("排名"),
                GuildLv   = TR("等级"),
                GuildName = TR("公会"),
                Zone      = TR("服务器"),
                TotalHurt = TR("伤害")
            }, true)
        else
            self.titleLayout =  func({
                Rank      = TR("排名"),
                Name      = TR("玩家"),
                Lv        = TR("等级"),
                Score     = TR("伤害"),
                GuildName = TR("公会")
            }, true)
        end
      self.titleLayout:setPosition(cc.p(0, 425))
      listViewBgSprite:addChild(self.titleLayout)
    end

    local function reloadData( data, tag )
        local func = {
            [TagEnum.eBody] = cellFor_Body,
            [TagEnum.eGuild] = cellFor_Guild,
            [TagEnum.eFullServer] = cellFor_FullServer,
        }
        -- 创建标题文字
        createTitleLayout(func[tag], tag)
  
        self.mRankListView:removeAllItems()
        for _, v in ipairs(data or {}) do
            local tempItem = func[tag](v, false)
            if not tolua.isnull(tempItem) then
                self.mRankListView:pushBackCustomItem(tempItem)
            end
        end
    end
    self.mRankListView._reload_data = reloadData
end

function GuildBossLayer:startBattle( data )
    local display = getBattleDisplayInfo(BattleType.eGuildBoss)
    require("ComBattle.BattleEntry"):startBattle({
        data        = data,
        skip        = display.skip,
        tuoguan     = display.tuoguan,
        skill       = display.skill,
        mapId       = ConfigFunc:getBattleNodeBgList(),
        callback    = function(result,layer)
            local scene = cc.Director:getInstance():getRunningScene()
            if scene then
                scene:addChild(require("Adventure.BattleSettleLayer").new(result, BattleType.eGuildBoss,function ( response )
                    local guildHome = require("Guild.GuildHomeScene").new()
                    game.replaceScene(guildHome)

                    guildHome:addChild(require("Guild.GuildBossLayer").new(),5)
                end), 255)
            end
        end})
end

-- 请求公会boss 基本信息
function GuildBossLayer:requestBaseInfo( callback )
    LoadingWait:begin(self)
    HttpRequest("GuildBossInfo", "GetGuildBoss", {}, function( retVal )
        LoadingWait:ends()
        if retVal and retVal.Status == 0 and retVal.Value and retVal.Value.PlayerGuildBossInfo then
            -- 保存下基本数据
            self.mBaseInfo = retVal.Value.PlayerGuildBossInfo

            if callback then
                callback()
            end
        end
    end)
end

-- 获取排行榜信息
function GuildBossLayer:requestRankList( ... )
    LoadingWait:begin(self)
    HttpRequest("GuildBossInfo", "GetRankList", {}, function( retVal )
        LoadingWait:ends()
        if retVal and retVal.Status == 0 and retVal.Value then
            -- 保存下排行榜数据
            local rankTbl = retVal.Value.Rank or {}
            self.mRankList[TagEnum.eGuild] = rankTbl.GuildBossGuildRank or {}
            self.mRankList[TagEnum.eBody] = rankTbl.GuildBossPlayerRank or {}
            self.mRankList[TagEnum.eFullServer] = retVal.Value.GuildBossFullRank or {}

            self.mMyRankInfo = retVal.Value.MyRank

            if self.mRankListView and self.mRankListView._reload_data then
                self.mRankListView._reload_data(self.mRankList[self.mCurTag], self.mCurTag)
            end
        end
    end)
end

-- 鼓舞
function GuildBossLayer:requestInspire( ... )
    LoadingWait:begin(self)
    HttpRequest("GuildBossInfo", "Inspire", {}, function( retVal )
        LoadingWait:ends()
        if retVal and retVal.Status == 0 and self.mBaseInfo then
            self.mBaseInfo.InspireBuffOpenState = 1
            self.mBaseInfo.InspireBuffOpenTime = (retVal.Value and retVal.Value.InspireBuffOpenTime) or NetworkResData:getCurrentTime()

            -- 刷新鼓舞信息
            self._refresh_inspire_info()
        end
    end)
end

-- 打公会Boss
function GuildBossLayer:requestFightInfo( ... )
    LoadingWait:begin(self)
    HttpRequest("GuildBossInfo", "GetFightInfo", {}, function( retVal )
        LoadingWait:ends()
        if retVal and retVal.Status == 0 then
            self:startBattle(retVal.Value.FightInfo)
        end
    end)
end

-- 调试用,重置战斗次数
function GuildBossLayer:requestResetFightTimes( ... )
    LoadingWait:begin(self)
    HttpRequest("GuildBossInfo", "ResetFightCount", {NetworkResData:getPlayerInfo().PlayerName}, function( retVal )
        LoadingWait:ends()
        if retVal and retVal.Status == 0 then
        end
    end)
end

return GuildBossLayer