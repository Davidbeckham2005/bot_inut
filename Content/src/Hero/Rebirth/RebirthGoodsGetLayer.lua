--[[
文件名：RebirthGoodsGetLayer.lua
描述： 转生道具获取
创建人：yejiyun
创建时间：2016.12.13
--]]
local NightmareDataCache = require("Adventure.NightmareDataCache")

local RebirthGoodsGetLayer = class("RebirthGoodsGetLayer",function ( callback )
local layer
layer = require("Common.ModalColorLayer").new({
bgImage         = "c_64.png",
title           = TR("获取"),
closeBtnImage   = "c_15.png",
returnAction    = function()
if callback then
    callback()
end

layer:removeFromParent()
end
})
return layer
end)

function RebirthGoodsGetLayer:ctor(params)
    --获取道具的模型ID
    self.mGetModelId        = params and params.modelId
    --合成物品数据表
    self.mGoodsDataModel    = RebornGoodsModel
    --当前获得道具模型
    self.mCurGoodsModel     = self.mGoodsDataModel.items[self.mGetModelId]
    --掉落数据表
    self.mDropDataModel     = NightmareNodeDropModel
    --掉落节点数据表
    self.mDropNodeDataModel = NightmareNodeModel
    --获得掉落数据
    self.mDropNodeList      = self:getNodeDropData(self.mGetModelId)
    --创建界面
    self:createUI()
    --请求噩梦副本章节信息
    self:requestBattleInfo()
end

--创建界面
function RebirthGoodsGetLayer:createUI()
    --石头图片
    local stoneSprite = ui.newSprite("zsx_24.png")
    stoneSprite:setScaleX(0.88)
    stoneSprite:setScaleY(0.95)
    stoneSprite:setPosition(self.mBgSize.width / 2, self.mBgSize.height / 2 - 24)
    self.mBgSprite:addChild(stoneSprite)

    --道具卡牌
    local goodsCard = createCardNode({
    resourceTypeSub = self.mCurGoodsModel.typeID,
    modelId         = self.mCurGoodsModel.ID,
    cardShowAttrs   = {CardShowAttr.eName, CardShowAttr.eBorder},
    isTouch         = true,
    })
    goodsCard:setPosition(self.mBgSize.width / 2, 500)
    self.mBgSprite:addChild(goodsCard)

    --列表
    local viewSize = cc.size(self.mBgSize.width - 160, 370)
    local cellSize = cc.size(viewSize.width, 100)

    local function cellHandler(parent, index, model)
    --背景图
    local bgSprite = ui.newScale9Sprite("zsx_12.png")
    bgSprite:setContentSize(cellSize)
    bgSprite:setPosition(cellSize.width / 2, cellSize.height / 2)
    parent:addChild(bgSprite)

    --章数描述标签
    local desLabel = ui.newLabel({
    text            = string.format(TR("第%d章   %s%s"), model.chapterModelID - 10, ColorList.green, model.name),
    color           = ColorList.ccWhite,
    size            = 24,
    needOutLine     = true,
    font            = _FONT_PANGWA,
    outlineColor    = ColorList.ccBlack,
    dimensions      = cc.size(300, 0),
    valign          = ui.TEXT_ALIGN_CENTER,
    })
    desLabel:setAnchorPoint(cc.p(0, 0.5))
    desLabel:setPosition(cc.p(30, cellSize.height / 2))
    bgSprite:addChild(desLabel)

    --前往按钮
    local goBtn = ui.newButton({
    normalImage     = "c_8.png",
    text            = TR("扫荡"),
    fontSize        = 25,
    textColor       = ColorList.ccBtnText,
    outlineColor    = ColorList.ccOutline,
    outlineSize     = 2,
    scale           = 0.8,
    needOutLine     = true,
    })
    bgSprite:addChild(goBtn)

    if self.mBattleInfo and self.mBattleInfo.MaxNodeId >= model.ID then
        local fightCoutLabel = ui.newLabel({
        text        = string.format(TR("扫荡#00FF00%d#FFFFFF次"),1),
        font        = _FONT_PANGWA,
        size        = 20,
        needOutLine = true,
        })
        fightCoutLabel:setPosition(cc.p(bgSprite:getContentSize().width - 80, 75))
        bgSprite:addChild(fightCoutLabel)

        -- 设置坐标
        goBtn:setPosition(cc.p(bgSprite:getContentSize().width - 80, 35))

        goBtn:setClickAction(function ()
        local getChapterInfo = function(chapterId)
        for _, v  in pairs(NightmareDataCache:readChapterList()) do
            if v.ChapterModelId == chapterId then
                return v
            end
        end
    end

    local chapter = getChapterInfo(model.chapterModelID)
    self:requestNodeList(model.chapterModelID,function ( ... )
    local nodeInfo = table.foreach(self.mBattleNodeList,function ( k,v )
    if model.ID == v.NodeModelId then
        return v
    end
end)

if nodeInfo.StarCount < 6 then
    ui.showFlashView({text = string.format(TR("需要6星通过此关"))})
    return
end

if self:isGoFight( nodeInfo ) then
    local params = {
    ChapterModelId  = model.chapterModelID,
    NodeModelId     = model.ID,
    fightCount      = 1
    }
    self:requestConFight(params)
end
end)
end)
else
-- 设置坐标
goBtn:setPosition(cc.p(bgSprite:getContentSize().width - 80, bgSprite:getContentSize().height * 0.5))

goBtn:setClickAction(function ()
ui.showFlashView{text = TR("关卡暂未开启")}
end)
goBtn:loadTextures("c_183.png", "c_183.png")
end
end
--列表
self.mListView = ui.newListView({
direction   = "vertical",
viewSize    = viewSize,
margin      = 5,
itemSize    = cellSize,
cellHandler = cellHandler,
})
self.mListView:setAnchorPoint(cc.p(0.5, 0))
self.mListView:setPosition(self.mBgSize.width / 2, 40)
self.mBgSprite:addChild(self.mListView)
end

--刷新界面
function RebirthGoodsGetLayer:refreshLayer()
    if #self.mDropNodeList > 0 then
        self.mListView:reloadData(self.mDropNodeList)
    else
    local tempLabel = ui.newLabel({
    text        = TR("珍贵材料无法通过副本获取哦~~"),
    needOutLine = true,
    font        = _FONT_PANGWA,
    size        = 26,
    })
    tempLabel:setPosition(cc.p(self.mBgSize.width / 2,self.mBgSize.height / 2))
    self.mBgSprite:addChild(tempLabel)
end
end

--获得掉落数据
function RebirthGoodsGetLayer:getNodeDropData(modelId)
    local dropNodeIdList = {}
    local dropNodeList = {}
    for i, node in ipairs(self.mDropDataModel.items) do
        if node.modelID == modelId then
            dropNodeIdList[node.nodeModelID] = true
        end
    end
    for nodeId, _ in pairs(dropNodeIdList) do
        table.insert(dropNodeList, self.mDropNodeDataModel.items[nodeId])
    end
    table.sort(dropNodeList, function (node1, node2)
    return node1.ID < node2.ID
end)
return dropNodeList
end

function RebirthGoodsGetLayer:isGoFight( nodeInfo )
    local playerInfo = NetworkResData:getPlayerInfo()

    local nodeModel = BattleNodeModel.items[nodeInfo.NodeModelId]
    --- 挑战次数是否足够
    if nodeInfo.FightCount >= nodeModel.fightNumMax then
        local resetUseItem =  NightmareResetUseRelation.items[nodeInfo.ResetFightCount + 1]
        if not resetUseItem then
            ui.showFlashView({parent = self, text = TR("今天的重置次数已达到上限！")})
            return false
        end

        local resdata = AnalysisStrResList(resetUseItem.nodeUseResource)
        local resetTokenCount = NetworkResData:getGoodsCountByModelId(resdata[1].modelId)
        local hintStr = string.format(TR("冒险挑战次数不足是否花费%d钻石重置冒险挑战?"),resetUseItem.nodeUseDiamond)

        local messageLayer
        messageLayer = require("Common.MessageBoxLayer").new({
        bgImage             = "c_43.png",
        content             = hintStr,
        title               = TR("提示"),
        leftBtnTitle        = TR("取消"),
        rightBtnTitle       = TR("确定"),
        rightBtnCallback    = function()
        if NetworkResData:getPlayerInfo().Diamond < resetUseItem.nodeUseDiamond then
            self:addChild(require("Store.RechargeHintLayer").new())
            return
        end
        messageLayer:removeFromParent()

        self:requestResetFightCount(nodeModel,3)
    end,
    leftBtnCallback = function()
    messageLayer:removeFromParent()
end
})
self:addChild(messageLayer)
return false
end

--- 检查体力是否足够
if playerInfo.VIT < NightmareConfig.items[1].perUseNum then
    showStaOrVitNotEnough(ResourcetypeSub.eVIT, function()end)
    return false
end

-- 检查背包
local bagSpace = checkBagSpace()
if not bagSpace or bagSpace == false then
    return false
end
return true
end

--请求噩梦副本章节信息
function RebirthGoodsGetLayer:requestBattleInfo()
    local inited = NightmareDataCache:init()
    if inited then
        local charpterList = NightmareDataCache:readChapterList()
        if charpterList then
            self.mBattleInfo = NightmareDataCache:readBattleInfo()
            self:refreshLayer()
            return
        end
    end
    LoadingWait:begin(self)
    HttpRequest("Nightmare", "GetNightmareInfo", {1, 1}, function(result)
    self:responseBattleData(result)
end)
end

-------------网络交互---------------
--请求噩梦副本章节信息回复
function RebirthGoodsGetLayer:responseBattleData(result)
    LoadingWait:ends()
    if result and result.Status == 0 then
        -- 缓存数据
        NightmareDataCache:writeBattleInfo(result.Value.NightmareInfo)
        NightmareDataCache:writeChapterList(result.Value.ChapterList)

        self.mBattleInfo = clone(result.Value.NightmareInfo)
        self:refreshLayer()
    end
end

function RebirthGoodsGetLayer:requestResetFightCount( nodeInfo,useType )
    LoadingWait:begin(self)
    HttpRequest("Nightmare", "ResetCount", {nodeInfo.chapterModelID, nodeInfo.ID, useType},function ( response )
    LoadingWait:ends()
    if response.Status == 0 then
        NightmareDataCache:udpateNodeInfo(response.Value)
    end
end)
end

--请求噩梦副本章节信息
function RebirthGoodsGetLayer:requestBattleInfo()
    local inited = NightmareDataCache:init()
    if inited then
        local charpterList = NightmareDataCache:readChapterList()
        if charpterList then
            self.mBattleInfo = NightmareDataCache:readBattleInfo()
            --刷新界面
            self:refreshLayer()
            return
        end
    end

    LoadingWait:begin(self)
    HttpRequest("Nightmare", "GetNightmareInfo", {1, 1}, function(result)
    LoadingWait:ends()
    if result.Status == 0 then
        -- 缓存数据
        NightmareDataCache:writeBattleInfo(result.Value.NightmareInfo)
        NightmareDataCache:writeChapterList(result.Value.ChapterList)

        self.mBattleInfo = clone(result.Value.NightmareInfo)
        self:refreshLayer()
    end
end)
end

-- 请求噩梦副本节点信息
function RebirthGoodsGetLayer:requestNodeList( chapterModelId, callback )
    local ret, nodeList = NightmareDataCache:readBattleNodes(chapterModelId)
    if ret and nodeList then
        self.mBattleNodeList = nodeList

        if callback then
            callback()
        end
        return
    end

    LoadingWait:begin(self)
    HttpRequest("Nightmare","GetNodeList", {chapterModelId}, function ( response )
    LoadingWait:ends()
    if response.Status == 0 then
        NightmareDataCache:writeBattleNodes(chapterModelId, response.Value)
        self.mBattleNodeList = response.Value

        if callback then
            callback()
        end
    end
end)
end

function RebirthGoodsGetLayer:requestConFight(params)
    --[[
    --@参数顺序说明:
    Int32：章节模型Id
    Int32：节点模型Id
    Int32：连战次数
    --]]

    LoadingWait:begin(self)

    local fightCount = params.fightCount
    if NetworkResData:getPlayerInfo().VIT < NightmareConfig.items[1].perUseNum * params.fightCount then
        fightCount = math.floor(NetworkResData:getPlayerInfo().VIT / NightmareConfig.items[1].perUseNum)
    end

    self.mCurFightCount = fightCount
    self.mSelectModelId = params.NodeModelId
    self.mSelectChapterId = params.ChapterModelId

    HttpRequest("Nightmare","ConFight",{params.ChapterModelId, params.NodeModelId, params.fightCount}, handler(self, self.responseConFight))
end

function RebirthGoodsGetLayer:responseConFight(response)
    LoadingWait:ends()
    if response and response.Status == 0 then
        ---保存触发的BOSS ID信息
        if  response.Value.BossId then
            NightmareDataCache:setTriggerBossId(response.Value.BossId)
        end

        -- 保存是否触发了限时商店
        if response.Value.IsTriggerTrader then
            NightmareDataCache:setIsTriggerTrader(response.Value.IsTriggerTrader)
        end

        --计算fightcount前 更新下nodelist的数据
        local ret, nodeList = NightmareDataCache:readBattleNodes(self.mSelectChapterId)
        self.mBattleNodeList = nodeList

        for _, v in pairs(self.mBattleNodeList) do
            if v.NodeModelId == self.mSelectModelId then
                v.FightCount = v.FightCount + self.mCurFightCount
                NightmareDataCache:udpateNodeFightCount(v.NodeModelId, v.FightCount)
                break
            end
        end

        local layer = require("Adventure.BatchRewardLayer").new(response.Value.BaseGetGameResourceList )
        display.getRunningScene():addChild(layer, 128)
    end
end

return RebirthGoodsGetLayer
