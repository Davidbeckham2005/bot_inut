--[[
    文件名: GuildFBChallengeLayer.lua
    描述：公会副本挑战界面
    创建人：yuechunlin
    创建时间：2017.02.20
-- ]]

local GuildFBChallengeLayer = class("GuildFBChallengeLayer", function ( ... )
	-- 创建背景
    return require("Common.ModalColorLayer").new({
        bgImage         = "ghfb_20.jpg",
        needDealMargin  = true,
        showPlayerAttrs = {ResourcetypeSub.eGold, ResourcetypeSub.eDiamond},
    })
end)

function GuildFBChallengeLayer:ctor( cacheData )
    self.mFBCacheData = cacheData

    local chapterInfo = self.mFBCacheData:getChapterInfo()
    --创建章节信息
    local tempSprite = ui.newSprite("ghfb_3.png")
    tempSprite:setPosition(cc.p(120, 580))
    self.mBgSprite:addChild(tempSprite)

    local chapterLabel = ui.newLabel({
        text        = string.format(TR("第%d章"), chapterInfo.ChapterId),
        font        = _FONT_PANGWA,
        size        = 32,
        color       = cc.c3b(232, 190, 65),
        needOutLine = true,
    })
    chapterLabel:setAnchorPoint(cc.p(0, 0.5))
    chapterLabel:setPosition(cc.p(60, 580))
    self.mBgSprite:addChild(chapterLabel)

    local progressLabel = ui.newLabel({
        text        = string.format(TR("章节进度: %d%%"), math.floor(chapterInfo.percent * 100)),
        size        = 26,
        font        = _FONT_PANGWA,
        needOutLine = true,
    })
    progressLabel:setPosition(cc.p(250, 580))
    self.mBgSprite:addChild(progressLabel)

    self:createOpreateBtn()
	self:createListView()
    self:reloadData()

    Notification:registerAutoObserver(self.mBgSprite, function ( ... )
        self.mFBCacheData:requestBaseInfo(function ( ... )
            chapterInfo = self.mFBCacheData:getChapterInfo()
            if chapterInfo.percent >= 1 then
                self:removeFromParent()
                return
            end

            -- 更新下章节的进度
            progressLabel:setString(string.format(TR("章节进度: %d%%"), math.floor(chapterInfo.percent * 100)))

            self:reloadData()
        end)
    end, EventsName.eGuildFBChallenge)
end

function GuildFBChallengeLayer:startBattle( chapterId, nodeId, fightInfo )
    local display = getBattleDisplayInfo(BattleType.eGuildFB)
    require("ComBattle.BattleEntry"):startBattle({
        data        = fightInfo,
        skip        = display.skip,
        tuoguan     = display.tuoguan,
        skill       = display.skill,
        mapId       = GuildFbNodeModel.items[chapterId][nodeId].battlePic,
        callback    = function(result, layer)
            local scene = cc.Director:getInstance():getRunningScene()
            if scene then
                scene:addChild(require("Adventure.BattleSettleLayer").new(result, BattleType.eGuildFB, function ( response )
                    local guildfb = require("Guild.GuildFB.GuildFBScene").new(true)
                    game.replaceScene(guildfb)
                end, {
                    chapterId = chapterId,
                    nodeId    = nodeId,
                }), 255)
            end
        end
    })
end

function GuildFBChallengeLayer:createOpreateBtn( ... )
    local btnInfo = {
        {
            normalImage = "c_154.png",
            position    = cc.p(780, 100),
            clickAction = function ( ... )
                local tempLayer = require("Formation.EmbattleLayer").new({})
                self:addChild(tempLayer)
            end
        },
        {
            normalImage = "ghfb_4.png",
            position    = cc.p(980, 100),
            clickAction = function ( ... )
                if not self.mSelectedInfo then
                    ui.showFlashView{parent = self, text = TR("当前章节已通关或无可挑战关卡")}
                    return
                end
                local chapterInfo = self.mFBCacheData:getChapterInfo()
                self.mFBCacheData:requestFightInfo(chapterInfo.ChapterId, self.mSelectedInfo.NodeId, function ( response )
                    self:startBattle(chapterInfo.ChapterId, self.mSelectedInfo.NodeId, response.Value.FightInfo)
                end)
            end
        },
    }

    for i,v in ipairs(btnInfo) do
        local tempBtn = ui.newButton(v)
        self.mBgSprite:addChild(tempBtn)
    end
end

function GuildFBChallengeLayer:selectedNode( node, nodeInfo, modelInfo )
    if self.mSelectedInfo and self.mSelectedInfo.NodeId == nodeInfo.NodeId then
        dump("selected the same node")
        return
    end

    if nodeInfo.percent >= 1 then
        ui.showFlashView({text = TR("已经通关了,请选择其他关卡")})
        return
    end

    -- 保存下当前选中的信息
    self.mSelectedInfo = nodeInfo

    -- 创建当前的骨骼
    if not tolua.isnull(self.mSkeletonNode) then
        self.mSkeletonNode:runAction(cc.Sequence:create(cc.FadeOut:create(0.1), cc.RemoveSelf:create()))
    end

    self.mSkeletonNode = figure.createFigure({
        heroModelID = modelInfo.npc,
        parent      = self.mBgSprite,
        scale       = 1,
        position    = cc.p(880, 200),
        shadow      = true,
    })
    self.mSkeletonNode:setOpacity(0)
    self.mSkeletonNode:runAction(cc.FadeIn:create(0.2))

    -- 如果有人物的提示语,加上
    if modelInfo.levelFeatures == "" then
        if not tolua.isnull(self.mHeroEffectSprite) then
            self.mHeroEffectSprite:setVisible(false)
        end
    else
        if tolua.isnull(self.mHeroEffectSprite) then
            self.mHeroEffectSprite = cc.Sprite:create("dw_15.png")
            self.mHeroEffectSprite:setAnchorPoint(cc.p(0, 0))
            self.mHeroEffectSprite:setPosition(cc.p(950, 450))
            self.mBgSprite:addChild(self.mHeroEffectSprite, 5)
        end

        if tolua.isnull(self.mHeroEffectLabel) then
            local tempSize = ui.getImageSize("dw_15.png")
            self.mHeroEffectLabel = ui.newLabel({
                text        = "",
                font        = _FONT_DEFAULT,
                size        = 14,
                color       = ColorList.ccBlack,
                align       = ui.TEXT_ALIGN_LEFT,
                valign      = ui.TEXT_VALIGN_CENTER,
                dimensions  = cc.size(tempSize.width * 0.75, tempSize.height * 0.75)
            })
            self.mHeroEffectLabel:setPosition(cc.p(tempSize.width * 0.53, tempSize.height * 0.6))
            self.mHeroEffectSprite:addChild(self.mHeroEffectLabel)
        end

        self.mHeroEffectLabel:setString("    " .. modelInfo.levelFeatures)
        self.mHeroEffectSprite:stopAllActions()
        self.mHeroEffectSprite:setOpacity(255)
        self.mHeroEffectSprite:setScale(0.1)

        local array = {
            cc.Show:create(),
            cc.ScaleTo:create(0.2, 1.2),
            cc.ScaleTo:create(0.1, 0.8),
            cc.ScaleTo:create(0.1, 1),
            cc.DelayTime:create(2),
            cc.FadeOut:create(0.5),
            cc.Hide:create(),
        }
        self.mHeroEffectSprite:runAction(cc.Sequence:create(array))
    end

    -- 设置当前选中的标记
    if tolua.isnull(self.mSelectedSprite) then
        self.mSelectedSprite = ui.newScale9Sprite("ghfb_25.png")
        self.mSelectedSprite:setContentSize(self.mCellSize)
        self.mSelectedSprite:setPosition(cc.p(node:getContentSize().width / 2, node:getContentSize().height / 2))
        node:addChild(self.mSelectedSprite)
    else
        self.mSelectedSprite:retain()
        self.mSelectedSprite:removeFromParent()
        node:addChild(self.mSelectedSprite)
        self.mSelectedSprite:release()
    end
end

function GuildFBChallengeLayer:createListView( ... )
	local tempSprite = ui.newSprite("ghfb_8.png")
	tempSprite:setPosition(cc.p(315, self.mBgSize.height * 0.5))
	self.mBgSprite:addChild(tempSprite)

	self.mListSize = cc.size(600, 450)
    self.mCellSize = cc.size(self.mListSize.width, 130)

    self.mListView = ccui.ListView:create()
    self.mListView:setDirection(ccui.ScrollViewDir.vertical)
    self.mListView:setBounceEnabled(true)
    self.mListView:setContentSize(self.mListSize)
    self.mListView:setPosition(cc.p(15, 95))
    self.mBgSprite:addChild(self.mListView)
end

function GuildFBChallengeLayer:reloadData( ... )
	local function cellForList( nodeInfo, modelInfo )
		local layout = ccui.Layout:create()
        layout:setContentSize(self.mCellSize)

        -- 卡牌头像
        local tempCard = createCardNode({
            resourceTypeSub = ResourcetypeSub.eHero,
            modelId         = modelInfo.npc,
            cardShowAttrs   = {CardShowAttr.eBorder},
        })
        tempCard:setPosition(cc.p(75, self.mCellSize.height * 0.55))
        layout:addChild(tempCard)

        local nodeNameLabel = ui.newLabel({
            text        = modelInfo.name,
            color       = GetColorByQuality(HeroModel.items[modelInfo.npc].quality, 1, true),
            font        = _FONT_PANGWA,
            size        = 20,
        })
        nodeNameLabel:setPosition(cc.p(75, 15))
        layout:addChild(nodeNameLabel)

        -- 推荐战力
        local proposeFAPLabel = ui.newLabel({
            text        = string.format(TR("推荐战力:%s%s"), ColorList.gold, NumberToBigUnit(tonumber(modelInfo.proposeFAP), 1)),
            font        = _FONT_PANGWA,
            needOutLine = true,
        })
        proposeFAPLabel:setAnchorPoint(cc.p(0, 0.5))
        proposeFAPLabel:setPosition(cc.p(150, self.mCellSize.height * 0.75))
        layout:addChild(proposeFAPLabel)

        -- 通过过后积分获得
        local getScoreLabel = ui.newLabel({
            text        = string.format(TR("通过积分:+%s%d"), ColorList.green, modelInfo.points),
            font        = _FONT_PANGWA,
            needOutLine = true,
        })
        getScoreLabel:setAnchorPoint(cc.p(0, 0.5))
        getScoreLabel:setPosition(cc.p(150, self.mCellSize.height * 0.5))
        layout:addChild(getScoreLabel)

        local hpProgressNode = require("Common.ProgressBar").new({
            barImage    = "xyzy_17.png",
            bgImage     = "xyzy_16.png",
            currValue   = 100 * (1 - nodeInfo.percent),
            maxValue    = 100,
            barType     = ProgressBarType.eHorizontal,
        })
        hpProgressNode:setAnchorPoint(cc.p(0, 0.5))
        hpProgressNode:setScale(0.7)
        hpProgressNode:setPosition(cc.p(150, self.mCellSize.height * 0.25))
        layout:addChild(hpProgressNode)

        local progressLabel = ui.newLabel({
            text        = string.format(TR("剩余血量:%.f%%"), 100 - nodeInfo.percent * 100),
            size        = 30,
            font        = _FONT_PANGWA,
            needOutLine = true,
        })
        local progressSize = hpProgressNode:getContentSize()
        progressLabel:setPosition(cc.p(progressSize.width / 2, progressSize.height / 2))
        hpProgressNode:addChild(progressLabel)

        layout:setTouchEnabled(true)
        layout:addTouchEventListener(function ( pSender, eventType )
            if eventType == ccui.TouchEventType.ended then
                self:selectedNode(layout, nodeInfo, modelInfo)
            end
        end)

        return layout
	end

    -- 移除已经添加的了item
    self.mListView:removeAllItems()

    local chapterInfo = self.mFBCacheData:getChapterInfo()
    local tempChapter = GuildFbNodeModel.items[chapterInfo.ChapterId]

    local tempTable = {}
    for k,v in pairs(chapterInfo.NodeInfo) do
        table.insert(tempTable, v)
    end

    table.sort(tempTable, function ( l, r )
        return l.NodeId < r.NodeId
    end)

    local isInit = false
    local jumpIdx = 0
    for i, v in ipairs(tempTable) do
        local tempItem = cellForList(v, tempChapter[v.NodeId])
        if not tolua.isnull(tempItem) then
            self.mListView:pushBackCustomItem(tempItem)
        end

        if v.percent < 1 and not isInit then
            self:selectedNode(tempItem, v, tempChapter[v.NodeId])
            isInit = true
            jumpIdx = i - 1
        end
    end
    self.mListView:jumpToItem(jumpIdx,cc.p(0,0),cc.p(0,0))
end

return GuildFBChallengeLayer