--[[
    文件名：UnchartedTerritoryFigthReportLayer.lua
    描述： 秘境领地战报界面
    创建人：yejiyun
    创建时间：2017.9.12
-- ]]

local FightReportType = {
    eUnchartedTerritory = 2, --领地
}

local UnchartedTerritoryFigthReportLayer = class("UnchartedTerritoryFigthReportLayer", function(params)
    local layer = require("Common.ModalColorLayer").new({
        bgImage = "c_43.png",     
        closeBtnImage = "c_15.png",
        title = TR("战报"),
        returnAction = function()
            if params and params.returnCallback then
                params.returnCallback(layer)
            else
                layer:removeFromParent()
            end
        end
    })
    return layer
end)

function UnchartedTerritoryFigthReportLayer:ctor(params)
    --领土ID
    self.mMapId = params and params.mapId
    self:createUI()
	self:requestFightReportInfo()
end

--创建UI
function UnchartedTerritoryFigthReportLayer:createUI()
    self:createFightReportListView()
end

--创建战报列表
function UnchartedTerritoryFigthReportLayer:createFightReportListView()
    local listViewSize = cc.size(self.mBgSize.width - 100, 355)
    local itemSize = cc.size(listViewSize.width, 190)
    self.mFightReportListView = ui.newListView({
        direction   = "vertical",
        viewSize    = listViewSize,
        itemSize    = itemSize,
        dataset     = {},
        cellHandler = handler(self, self.createFightReportListViewItem),
    })
    self.mFightReportListView:setAnchorPoint(cc.p(0.5, 1))
    self.mFightReportListView:setPosition(self.mBgSize.width / 2, 430)
    self.mFightReportListView:setChildrenActionType(ui.LISTVIEW_ACTION_NONE)
    self.mBgSprite:addChild(self.mFightReportListView)
end

--创建一个战报条目
function UnchartedTerritoryFigthReportLayer:createFightReportListViewItem(parent, index, model)
    local itemSize = parent:getContentSize()
    local itemNode = parent
    --自己是否是攻击者
    local selfIsAttacker
    if model.AttackerId == NetworkResData:getPlayerInfo().PlayerId then 
        selfIsAttacker = true
    else
        selfIsAttacker = false
    end
    --攻打者的战斗结果,这里之所有要转换,因为服务器给的结果总是自己的战斗结果
    local attackerFightResult
    if selfIsAttacker then 
        attackerFightResult = model.FightResult
    else
        if model.FightResult == FightResultType.eWin then 
            attackerFightResult = FightResultType.eLose
        else
            attackerFightResult = FightResultType.eWin
        end
    end
    --攻打者头像Id
    local attackerHeadImageId 
    --攻打者名字
    local attackerName 
    --攻打者时装Id
    local attackerFashionModelId
    --攻打者主宰争霸等级
    local attackerPVPLv
    --防守者头像Id
    local defenerHeadImageId 
    --防守者名称
    local defenderName
    --防守者时装模型Id
    local defenerFashionModelId
    --防守者主宰争霸等级
    local defenderPVPLv
    if selfIsAttacker then 
        attackerHeadImageId = NetworkResData:getPlayerInfo().HeadImageId
        attackerName = NetworkResData:getPlayerInfo().PlayerName
        attackerFashionModelId = NetworkResData:getPlayerInfo().FashionModelId
        attackerPVPLv = NetworkResData:getPlayerInfo().PVPInterLv

        defenderName = model.TargetName
        defenerHeadImageId = model.TargetHeadImageId
        defenerFashionModelId = model.TargetFashionModelId
        defenderPVPLv = model.TargetPVPInterLv
    else
        attackerHeadImageId = model.TargetHeadImageId
        attackerName = model.TargetName
        attackerFashionModelId = model.TargetFashionModelId
        attackerPVPLv = model.TargetPVPInterLv

        defenerHeadImageId = NetworkResData:getPlayerInfo().HeadImageId
        defenderName = NetworkResData:getPlayerInfo().PlayerName
        defenerFashionModelId = NetworkResData:getPlayerInfo().FashionModelId
        defenderPVPLv = NetworkResData:getPlayerInfo().PVPInterLv
    end
    --头像Y坐标
    local headCardPosY = itemSize.height / 2 + 10
    --名字Y坐标
    local namePosY = 40
    --条目背景图
    local itemBgSprite = ui.newScale9Sprite("c_80.png")
    itemBgSprite:setContentSize(itemSize)
    itemBgSprite:setPosition(itemSize.width / 2, itemSize.height / 2)
    itemNode:addChild(itemBgSprite)

    --战斗时间标签
    local fightTimeLabel = ui.newLabel({
        text = formatTimeFull(model.FightTime),
        x = 20,
        y = 30,
        color = ColorList.ccBlack,
    })
    fightTimeLabel:align(display.LEFT_CENTER, 20, 165)
    itemNode:addChild(fightTimeLabel)

    --攻打者头像
    local attackerHeadCard = createCardNode({
        resourceTypeSub = ResourcetypeSub.eHero,
        modelId = attackerHeadImageId,
        fashionModelId = attackerFashionModelId,
        PVPInterLv = attackerPVPLv,
        cardShowAttrs = {CardShowAttr.eBorder},
        isTouch = false
    })
    attackerHeadCard:setPosition(70, headCardPosY)
    itemNode:addChild(attackerHeadCard)

    --攻打者战斗结果图
    local attackerHeadCardSize = attackerHeadCard:getContentSize()
    local attackerFightResultPicName = attackerFightResult == FightResultType.eWin and "kfpw_17.png" or "kfpw_18.png"
    local attackerFightResultSprite = ui.newSprite(attackerFightResultPicName)
    attackerFightResultSprite:setAnchorPoint(cc.p(1, 1))
    attackerFightResultSprite:setPosition(attackerHeadCardSize.width, attackerHeadCardSize.height)
    attackerHeadCard:addChild(attackerFightResultSprite)

    --攻打者名字标签
    local attackerNameLabel = ui.newLabel({
        text = attackerName,
        needOutLine = true,
        color = GetColorByQuality(HeroModel.items[attackerHeadImageId].quality, 1),
    })
    attackerNameLabel:align(display.CENTER, 70, namePosY)
    itemNode:addChild(attackerNameLabel)

    --攻打字标签
    local attackWordLabel = ui.newLabel({
        text = TR("攻打"),
        size = 30,
        needOutLine = true,
        color = ColorList.ccRed,
    })
    attackWordLabel:align(display.CENTER, 160, itemSize.height / 2)
    itemNode:addChild(attackWordLabel)

    --防守者头像
    local defenderHeadCard = createCardNode({
        resourceTypeSub = ResourcetypeSub.eHero,
        modelId = defenerHeadImageId,
        fashionModelId = defenerFashionModelId,
        PVPInterLv = defenderPVPLv,
        cardShowAttrs = {CardShowAttr.eBorder},
        isTouch = false
    })
    defenderHeadCard:setPosition(250, headCardPosY)
    itemNode:addChild(defenderHeadCard)

    --防守者战斗结果图
    local defenderHeadCardSize = attackerHeadCard:getContentSize()
    local defenderFightResultPicName = attackerFightResult == FightResultType.eWin and "kfpw_18.png" or "kfpw_17.png"
    local defenderFightResultSprite = ui.newSprite(defenderFightResultPicName)
    defenderFightResultSprite:setAnchorPoint(cc.p(1, 1))
    defenderFightResultSprite:setPosition(defenderHeadCardSize.width, defenderHeadCardSize.height)
    defenderHeadCard:addChild(defenderFightResultSprite)

    --防守者名字标签
    local defenderNameLabel = ui.newLabel({
        text = string.format("%s%s(%s)", defenderName, ColorList.green, TR("领主")),
        needOutLine = true,
        color = GetColorByQuality(HeroModel.items[defenerHeadImageId].quality, 1),
    })
    defenderNameLabel:align(display.CENTER, 250, namePosY)
    itemNode:addChild(defenderNameLabel)

    --回放按钮
    local playbackBtn = ui.newButton({
        normalImage = "c_8.png",
        text = TR("回放"),
        position = cc.p(400, itemSize.height / 2),
        clickAction = function()
            self:requestFightInfo(model)
        end
    })
    itemNode:addChild(playbackBtn)
end

--请求战斗信息
function UnchartedTerritoryFigthReportLayer:requestFightInfo(fightReportItemInfo)
    LoadingWait:begin(self)
    HttpRequest("Uncharted", "GetFightInfo", {fightReportItemInfo.Id}, function(result)
        LoadingWait:ends()
        if result and result.Status == 0 then
            local fightInfo = cjson.decode(result.Value.FightInfo)
            fightInfo.IsWinFight = fightReportItemInfo.FightResult
            local display = getBattleDisplayInfo(BattleType.eUnchartedTerritory)
            local mapId = self.mMapId
            require("ComBattle.BattleEntry"):startBattle({
            data = fightInfo,
            skip = display.skip,
            tuoguan = display.tuoguan,
            skill = display.skill,
            mapId = ConfigFunc:getBattleNodeBgList(),
            callback = function(result)
                local layer = require("Grab.FightBalanceLayer").new({
                    type = BattleType.eUnchartedTerritory,
                    enemyName = fightReportItemInfo.TargetName,
                    enemyFap = fightReportItemInfo.FAP,
                    enemyId = fightReportItemInfo.TargetId,
                    fightValue = fightInfo,
                    buttonFunc = function(layer)
                        game.replaceScene(require("Uncharted.UnchartedTerritoryMapScene").new({mapId = mapId}))
                    end
                })
                cc.Director:getInstance():getRunningScene():addChild(layer, 100)
            end
            })
        end
    end) 
end

--请求战报信息
function UnchartedTerritoryFigthReportLayer:requestFightReportInfo()
    LoadingWait:begin(self)
    HttpRequest("Uncharted", "GetReportList", {}, function(result)
        LoadingWait:ends()
        if result and result.Status == 0 then
            self:loadServerData(result.Value.FightLog)
            self:refreshLayer()
        end
    end)
end

--加载服务器数据
function UnchartedTerritoryFigthReportLayer:loadServerData(fightReport)
    self.mFightReport = {}
    for i, fightReportItem in ipairs(fightReport) do
        if fightReportItem.Type == FightReportType.eUnchartedTerritory then
            table.insert(self.mFightReport, fightReportItem)
        end
    end
end

--刷新图层
function UnchartedTerritoryFigthReportLayer:refreshLayer()
    self.mFightReportListView:reloadData(self.mFightReport)
end 

return UnchartedTerritoryFigthReportLayer