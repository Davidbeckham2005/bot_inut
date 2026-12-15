--[[
文件名：RebirthComposeLayer.lua
描述：转生合成
创建人：yejiyun
创建时间：2016.12.13
--]]
local NightmareDataCache = require("Adventure.NightmareDataCache")

local RebirthComposeLayer = class("RebirthComposeLayer",function ( params )
local layer
layer = require("Common.ModalColorLayer").new({
bgImage         = "c_64.png",
title           = TR("合成"),
closeBtnImage   = "c_15.png",
onCloseCallback = function()
if params and params.callback then
    params.callback()
end
layer:removeFromParent()
end
})
return layer
end)

function RebirthComposeLayer:ctor(params)
    --合成的模型ID
    self.mCurComposeModelId    = params and params.modelId
    --合成物品数据表
    self.mGoodsDataModel       = RebornGoodsModel
    --掉落数据表
    self.mDropDataModel        = NightmareNodeDropModel
    --掉落节点数据表
    self.mDropNodeDataModel    = NightmareNodeModel
    --当前合成道具
    self.mCurComposeModel      = self.mGoodsDataModel.items[self.mCurComposeModelId]
    --合成模型列表
    self.mComposeModelList     = {}
    table.insert(self.mComposeModelList, self.mCurComposeModel)
    --合成消耗列表
    self.mComposeUseList       = {}
    --需要获取的个数
    self.mGetGoodsCount        = 1

    --创建界面
    self:createUI()
    --加载合成当前所需数据
    self:loadComposeData()
    --请求噩梦副本章节信息
    self:requestBattleInfo()
end

--加载合成所需数据
function RebirthComposeLayer:loadComposeData()
    self.mComposeUseList = {}
    --合成所需资源列表
    local strList = AnalysisStrResList(self.mCurComposeModel.compoundUse)
    for i, v in ipairs(strList) do
        table.insert(self.mComposeUseList, {
        model = self.mGoodsDataModel.items[v.modelId],
        num   = v.count
        })
    end
end

--创建界面
function RebirthComposeLayer:createUI()
    --石头图片
    local stoneSprite = ui.newSprite("zsx_24.png")
    stoneSprite:setScaleX(0.88)
    stoneSprite:setScaleY(0.95)
    stoneSprite:setPosition(self.mBgSize.width / 2, self.mBgSize.height / 2 - 24)
    self.mBgSprite:addChild(stoneSprite)

    --合成列表
    self.mComposeListView = ccui.ListView:create()
    self.mComposeListView:setDirection(ccui.ScrollViewDir.horizontal)
    self.mComposeListView:setBounceEnabled(true)
    self.mComposeListView:setAnchorPoint(cc.p(0, 0.5))
    self.mComposeListView:setContentSize(cc.size(self.mBgSize.width - 140, 150))
    self.mComposeListView:setPosition(cc.p(70, 500))
    self.mBgSprite:addChild(self.mComposeListView)

    --创建获取界面容器
    self.mGetView = ccui.Widget:create()
    self.mBgSprite:addChild(self.mGetView)

    --创建合成界面容器
    self.mComposeView = ccui.Widget:create()
    self.mBgSprite:addChild(self.mComposeView)
end

--刷新合成列表
function RebirthComposeLayer:refreshComposeLitView()
    self.mComposeListView:removeAllItems()

    local itemSize = cc.size(100, self.mComposeListView:getContentSize().height)
    --刷新合成列表
    for i, model in ipairs(self.mComposeModelList) do
        --卡牌
        local lvItem = ccui.Layout:create()
        lvItem:setContentSize(itemSize)
        self.mComposeListView:pushBackCustomItem(lvItem)

        local composeCard   = createCardNode({
        resourceTypeSub = model.typeID,
        modelId         = model.ID,
        cardShowAttrs   = {CardShowAttr.eName, CardShowAttr.eBorder},
        isTouch         = true,
        callFunc        = function ()
        if model == self.mCurComposeModel then
            return
        end

        local count = #self.mComposeModelList - i
        while count > 0 do
            table.remove(self.mComposeModelList, #self.mComposeModelList)
            count = count - 1
        end

        self.mCurComposeModel = model

        self:loadComposeData()
        self:refreshLayer()
    end
    })
    composeCard:setPosition(itemSize.width / 2, itemSize.height / 2)
    lvItem:addChild(composeCard)

    --箭头
    if i < #self.mComposeModelList then
        local lvItem = ccui.Layout:create()
        lvItem:setContentSize(itemSize)
        self.mComposeListView:pushBackCustomItem(lvItem)

        local arrowSprite = ui.newSprite("c_29.png")
        arrowSprite:setPosition(itemSize.width / 2, itemSize.height / 2)
        lvItem:addChild(arrowSprite)
    end
end

local listSize = self.mComposeListView:getContentSize()
local containerInner = self.mComposeListView:getInnerContainer()
local innerWidth = itemSize.width * 2 * #self.mComposeModelList - itemSize.width

performWithDelay(containerInner,function ( ... )
if innerWidth > listSize.width then
    containerInner:setPositionX(listSize.width - innerWidth)
end
end,0)
end

--创建合成界面
function RebirthComposeLayer:createComposeView()
    --花图片
    local flowerSprite = ui.newSprite("zsx_15.png")
    flowerSprite:setPosition(self.mBgSize.width / 2, 350)
    self.mComposeView:addChild(flowerSprite)

    --有掉落地点显示去获取图片
    local dropNodeList = self:getNodeDraopData(self.mCurComposeModel.ID)
    if #dropNodeList > 0 then
        local getBtn = ui.newButton({
        normalImage = "zsx_25.png",
        position    = cc.p(self.mBgSize.width / 2 - 80, 350),
        clickAction = function()
        local layer = require("Hero.Rebirth.RebirthGoodsGetLayer").new({
        modelId = self.mCurComposeModel.ID,
        })
        self:addChild(layer)
    end
    })
    getBtn:setAnchorPoint(cc.p(1, 0.5))
    self.mComposeView:addChild(getBtn)
end

--4个合成卡牌坐标信息
local posInfos =
{
cc.p(self.mBgSize.width / 2, 350),
cc.p(150, 200),
cc.p(270, 200),
cc.p(390, 200),
cc.p(510, 200),
}

--创建合成卡牌
self.mComposeCard = createCardNode({
resourceTypeSub     = self.mCurComposeModel.typeID,
modelId             = self.mCurComposeModel.ID,
cardShowAttrs       = {CardShowAttr.eName, CardShowAttr.eBorder},
isTouch             = #dropNodeList > 0,
callFunc            = function ()
local layer = require("Hero.Rebirth.RebirthGoodsGetLayer").new({
modelId = self.mCurComposeModel.ID,
})
self:addChild(layer)
end
})
self.mComposeCard:setPosition(posInfos[1])
self.mComposeView:addChild(self.mComposeCard)

--创建消耗道具
for i, v in ipairs(self.mComposeUseList) do
    local useCard = createCardNode({
    resourceTypeSub = v.model.typeID,
    modelId         = v.model.ID,
    num             = 0,
    cardShowAttrs   = {CardShowAttr.eNum, CardShowAttr.eName, CardShowAttr.eBorder},
    isTouch         = true,
    callFunc        = function ()
    self.mCurComposeModel = v.model
    table.insert(self.mComposeModelList, self.mCurComposeModel)

    -- 需要获取的数量
    self.mGetGoodsCount = v.num

    self:loadComposeData()
    self:refreshLayer()
end
})
useCard.mShowAttrControl[CardShowAttr.eNum].label:setString(string.format("%d/%d",
NetworkResData:getRebornCountByModelId(v.model.ID), v.num))

if NetworkResData:getRebornCountByModelId(v.model.ID) >= v.num then
    useCard.mShowAttrControl[CardShowAttr.eNum].label:setColor(ColorList.ccGreen)
else
useCard.mShowAttrControl[CardShowAttr.eNum].label:setColor(ColorList.ccRed)
end

useCard:setPosition(posInfos[i + 1])
self.mComposeView:addChild(useCard)
end

--合成按钮
local composeBtn = ui.newButton({
normalImage     = "c_76.png",
text            = TR("合成"),
fontSize        = 25,
textColor       = ColorList.ccBtnText,
outlineColor    = ColorList.ccOutline,
outlineSize     = 2,
position        = cc.p(self.mBgSize.width / 2, 80),
clickAction     = function()
local result, msgText = self:isCanCompose()
if result then
    self:requsetCompose(self.mCurComposeModel.ID)
else
ui.showFlashView{text = msgText}
end
end,
})
self.mComposeView:addChild(composeBtn)
end

--创建获取界面
function RebirthComposeLayer:createGetView()
    local viewSize = cc.size(self.mBgSize.width - 160, 370)
    local cellSize = cc.size(viewSize.width, 100)
    local dropNodeList = self:getNodeDraopData(self.mCurComposeModel.ID)

    local function cellHandler(parent, index, model)
    --背景图
    local bgSprite = ui.newScale9Sprite("zsx_12.png")
    bgSprite:setContentSize(cellSize)
    bgSprite:setPosition(cellSize.width / 2, cellSize.height / 2)
    parent:addChild(bgSprite)

    --章数描述标签
    local desLabel = ui.newLabel({
    text         = string.format(TR("第%d章   %s%s"), model.chapterModelID - 10, ColorList.green, model.name),
    color        = ColorList.ccWhite,
    size         = 24,
    font         = _FONT_PANGWA,
    needoutline  = true,
    outlineColor = ColorList.ccBlack,
    dimensions   = cc.size(300, 0),
    valign       = ui.TEXT_ALIGN_CENTER,
    })
    desLabel:setAnchorPoint(cc.p(0, 0.5))
    desLabel:setPosition(cc.p(30, cellSize.height / 2))
    bgSprite:addChild(desLabel)

    --前往按钮
    local goBtn = ui.newButton({
    normalImage        = "c_8.png",
    text               = TR("扫荡"),
    fontSize           = 25,
    textColor          = ColorList.ccBtnText,
    outlineColor       = ColorList.ccOutline,
    outlineSize        = 2,
    scale              = 0.8,
    })
    bgSprite:addChild(goBtn)

    if self.mBattleInfo and self.mBattleInfo.MaxNodeId >= model.ID then
        -- 材料每次有几率获得一个
        local needCount = self.mGetGoodsCount - NetworkResData:getRebornCountByModelId(self.mCurComposeModel.ID)
        local fightCount = math.min(needCount,model.conFightNumMax)
        fightCount = math.max(fightCount,1)

        local fightCoutLabel = ui.newLabel({
        text        = string.format(TR("扫荡#00FF00%d#FFFFFF次"),fightCount),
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
    fightCount      = fightCount,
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
local listview = ui.newListView({
direction   = "vertical",
viewSize    = viewSize,
margin      = 5,
itemSize    = cellSize,
cellHandler = cellHandler,
})
listview:setAnchorPoint(cc.p(0.5, 0))
listview:setPosition(self.mBgSize.width / 2, 40)
listview:reloadData(dropNodeList)
self.mGetView:addChild(listview)
end

--获得掉落数据
function RebirthComposeLayer:getNodeDraopData(modelId)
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

--是否可以合成
function RebirthComposeLayer:isCanCompose()
    for i, v in ipairs(self.mComposeUseList) do
        if NetworkResData:getRebornCountByModelId(v.model.ID) < v.num then
            return false , string.format(TR("%s不足"), self.mGoodsDataModel.items[v.model.ID].name)
        end
    end
    return true
end

--刷新界面
function RebirthComposeLayer:refreshLayer()
    --刷新合成列表
    self:refreshComposeLitView()

    self.mComposeView:removeAllChildren()
    self.mGetView:removeAllChildren()

    if #self.mComposeUseList == 0 then
        self:createGetView()
    else
    self:createComposeView()
end
end

function RebirthComposeLayer:isGoFight( nodeInfo )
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

-----------网络交互---------------
--请求合成
function RebirthComposeLayer:requsetCompose(modelId)
    LoadingWait:begin(self)
    HttpRequest("RebornInfo", "RebornGoodsCompose", {modelId}, function(result)
    LoadingWait:ends()
    if result and result.Status == 0 then
        result.Value.BaseGetGameResourceList = result.Value.BaseGetGameResourceList or {{}}
        if table.nums(result.Value.BaseGetGameResourceList[1] or {}) > 0 then
            ShowRewardGoods(result.Value.BaseGetGameResourceList)
        end
        self:refreshLayer()
    end
end)
end

function RebirthComposeLayer:requestResetFightCount( nodeInfo,useType )
    LoadingWait:begin(self)
    HttpRequest("Nightmare", "ResetCount", {nodeInfo.chapterModelID, nodeInfo.ID, useType},function ( response )
    LoadingWait:ends()
    if response.Status == 0 then
        NightmareDataCache:udpateNodeInfo(response.Value)
    end
end)
end

--请求噩梦副本章节信息
function RebirthComposeLayer:requestBattleInfo()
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
function RebirthComposeLayer:requestNodeList( chapterModelId, callback )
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

function RebirthComposeLayer:requestConFight(params)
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

function RebirthComposeLayer:responseConFight(response)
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

        local layer = require("Adventure.BatchRewardLayer").new(response.Value.BaseGetGameResourceList,function ( ... )
        self:refreshLayer()
    end )
    display.getRunningScene():addChild(layer, 128)
end
end

return RebirthComposeLayer
