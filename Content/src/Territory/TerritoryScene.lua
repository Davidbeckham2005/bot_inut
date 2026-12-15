--[[
-- 文件名：TerritoryScene.lua
-- 描述：领地(征讨|镇守)
-- 创建人：杨科
-- 创建时间：2015.05.19
--]]

local TerritoryScene = class("TerritoryScene", function()
return ui.newScene("TerritoryScene")
end)

--[[ 外部接口
@刷新页面
TerritoryScene:refeshViewByInfo(ndoeID, info)
ndoeID:显示的节点ID
info:所有领地信息(见params.territoryInfo)

--]]

--[[
<params>:
{
[closeCallback]:    关闭回调
[viewNodeID]:       显示的节点ID
[territoryInfo]:    GetInfo所有数据
{
CrusadeInfo:玩家领地征伐信息
{
TowerCount:层数
OutfireCount:灭火次数
OutfireRecoverDate:下次灭火次数恢复时间
}
CrusadeEventInfo:玩家BOSS节点占领事件信息
[
{
NodeId:节点ID
HeroModelId:学员模型Id
EndDate:巡逻结束时间
EventInfo:事件列表
[
Crdate:创建时间
NodeId:节点Id
Type:事件类型(0:未掉落1:起火2:掉落10:其他玩家灭火11:主将碎片掉落)
EventId:事件Id
SerialNumber:描述序号Id
IsFire:是否是着火状态
Reward:奖励字符串
OutFireTime:灭火时间
OutFirePlayerId:灭火玩家Id
Name:灭火玩家名称
]
}
]
}
}
--]]
function TerritoryScene:ctor(params)
    self.mParams = params
    params = self:confirmParams(params)

    self:createUI(params)
end

function TerritoryScene:confirmParams(params)
    params = params or {}

    params.closeCallback = params.closeCallback or function ()
    game.replaceRootScene(require("Home.HomeScene").new({}), "CCtransitionCrossFade", 0.3)
end

return params
end

function TerritoryScene:createUI(params)
    self.mBgLayer = require("Common.CommonBgLayer").new({
    title           = TR("领地征讨"),
    bgSprite        = "c_25.jpg",
    closeBtnImage   = "c_15.png",
    useBgAsParent   = true,
    --showPlayerAttrs = {ResourcetypeSub.eVIT},
    returnAction    = params.closeCallback,
    })
    self.mBgLayer:setPosition(0, 0)
    self:addChild(self.mBgLayer)

    local bgSize = self.mBgLayer.mBgSprite:getContentSize()
    self.mContainnerSize = bgSize

    -- 控件容器
    local containner = cc.Node:create()
    containner:setAnchorPoint(cc.p(0.5, 0.5))
    containner:setPosition(display.cx, display.cy)
    containner:setContentSize(self.mContainnerSize)
    containner:setScaleX(self.mBgLayer.mBgSprite:getScaleX())
    containner:setScaleY(self.mBgLayer.mBgSprite:getScaleY())
    self.mContainner = containner
    self.mBgLayer:addChild(containner)

    -- 背景
    local bgnSprite = cc.Sprite:create("ldzt_12.jpg")
    bgnSprite:setAnchorPoint(cc.p(0.5, 0))
    bgnSprite:setPosition(bgSize.width / 2, 10)
    containner:addChild(bgnSprite)


    --显示玩家的体力
    local vitLabel = ui.newLabel({
    text = "{f5c535}" .. TR("体力:") .. "{ffffff}" .. NumberToBigUnit(NetworkResData:getPlayerInfo().VIT),
    size = 25,
    needOutLine = true,
    })
    vitLabel:setPosition(900,610)
    self.mBgLayer.mBgSprite:addChild(vitLabel)

    --刷新体力显示数量
    self.updateVitLabel = function()
    vitLabel:setString("{f5c535}" .. TR("体力:") .. "{ffffff}" .. NumberToBigUnit(NetworkResData:getPlayerInfo().VIT))
end

end

function TerritoryScene:onEnterTransitionFinish()
    if not self.mOnEnterTransitionFinished then
        self.mOnEnterTransitionFinished = true

        if self.mParams.viewNodeID and self.mParams.territoryInfo then
            -- 使用数据刷新页面
            self:refeshViewByInfo(self.mParams.viewNodeID, self.mParams.territoryInfo)
        end
    end
end

-- @设置数据并更新页面
function TerritoryScene:refeshViewByInfo(nodeID, info)
    local dataHelper = require("Territory.TerritoryDataHelper")
    dataHelper:setTerritoryInfo(info)

    self:refreshLayers(nodeID)
end

-- 根据节点状态创建页面
function TerritoryScene:refreshLayers(nodeID)
    self.mBgLayer:refreshPlayerAttrs({ResourcetypeSub.eVIT})

    local dataHelper = require("Territory.TerritoryDataHelper")
    local status, isFire = dataHelper:getNodeStatus(nodeID)

    if isFire then
        self:createFireView(nodeID)
    else
    if self.mFireViewLayer then
        self.mFireViewLayer:removeFromParent()
        self.mFireViewLayer = nil
    end
end

if status == dataHelper.eBossHave then
    -- 未占领
    print("未占领")
    self.mBgLayer.mTitleLabel:setString(TR("领地征讨"))
    self:createBossViewLayer(nodeID)
    self:createRewardsViewLayer(nodeID)
    self:createFightButton(nodeID)
elseif status == dataHelper.eEmpty then
-- 未镇守
print("未镇守")
self.mBgLayer.mTitleLabel:setString(TR("我的领地"))
self:createMayorSelectButton(nodeID)
self:createRewardsViewLayer(nodeID)
self:createBeginMayorViewLayer(nodeID)
elseif status == dataHelper.eMayoring then
-- 镇守中
print("镇守中")
self.mBgLayer.mTitleLabel:setString(TR("我的领地"))
self:createMayorViewLayer(nodeID)
self:createMayorEventsViewLayer(nodeID)
self:createDrawRewardsLayer(nodeID)
else
-- 镇守结束
print("镇守结束")
self.mBgLayer.mTitleLabel:setString(TR("我的领地"))
self:createMayorViewLayer(nodeID)
self:createMayorEventsViewLayer(nodeID)
self:createDrawRewardsLayer(nodeID)
end
end

-- 创建火焰效果
function TerritoryScene:createFireView(nodeID)
    if self.mFireViewLayer then
        return
    end

    self.mFireViewLayer = cc.Node:create()
    self.mFireViewLayer:setPosition(275, 345)
    self.mContainner:addChild(self.mFireViewLayer)

    local fire = cc.ParticleFire:create()
    fire:setTexture(CCTextureCache:sharedTextureCache():addImage("ldzt_1.png"))
    fire:setEmissionRate(100)
    fire:setLife(1.5)
    fire:setLifeVar(0.3)
    fire:setStartSize(40)
    fire:setStartSizeVar(5)
    fire:setPosition(30, 140)
    fire:setPosVar(cc.p(180, 10))
    self.mFireViewLayer:addChild(fire)

    local fire = cc.ParticleFire:create()
    fire:setTexture(CCTextureCache:sharedTextureCache():addImage("ldzt_1.png"))
    fire:setEmissionRate(100)
    fire:setLife(1.5)
    fire:setLifeVar(0.3)
    fire:setStartSize(40)
    fire:setStartSizeVar(5)
    fire:setPosition(30, 140)
    fire:setPosVar(cc.p(180, 10))
    self.mFireViewLayer:addChild(fire)
end

-- 创建镇守妖将形象
function TerritoryScene:createBossViewLayer(nodeID)
    require("Config.HeroModel")

    local dataHelper = require("Territory.TerritoryDataHelper")
    local nodeModel = dataHelper:getNodeModel(nodeID)
    if not nodeModel then
        print("cannot found nodeModel:", nodeID)
        return
    end

    local data = {
    bossModelID = nodeModel.heroId,
    bossName    = HeroModel.items[nodeModel.heroId].name,
    tipString   = TR("镇\n守\n妖\n将"),
    bossWords   = nodeModel.heroWords,
    }
    self:do_createBossViewLayer(data)
end

-- 创建镇守将领形象
function TerritoryScene:createMayorViewLayer(nodeID)
    require("Config.HeroModel")

    local dataHelper = require("Territory.TerritoryDataHelper")
    local nodeInfo = dataHelper:getNodeInfo(nodeID)
    if not nodeInfo then
        print("cannot found nodeInfo:", nodeID)
        return
    end

    local words = HeroModel.items[nodeInfo.HeroModelId].chatText
    if words and words == "" then
        words = nil
    end
    local data = {
    bossModelID = nodeInfo.HeroModelId,
    bossName    = HeroModel.items[nodeInfo.HeroModelId].name,
    tipString   = TR("镇\n守\n主\n将"),
    bossWords   = words
    }
    self:do_createBossViewLayer(data)
end

-- 创建左边主将形象
function TerritoryScene:do_createBossViewLayer(data)
    if self.mLeftViewLayer then
        self.mLeftViewLayer:removeFromParent(true)
        self.mLeftViewLayer = nil
    end
    self.mLeftViewLayer = require("Territory.TerritoryBossViewLayer").new{
    size = cc.size(450, 450),
    data = data,
    }
    self.mLeftViewLayer:setAnchorPoint(cc.p(0.5, 0.5))
    self.mLeftViewLayer:ignoreAnchorPointForPosition(false)
    self.mLeftViewLayer:setPosition(275, 345)
    self.mContainner:addChild(self.mLeftViewLayer, 1)

    return self.mLeftViewLayer
end

-- 创建镇守奖励预览
local ldzt_4_size = ui.getImageSize("ldzt_4.png")
local rewardsViewLayerSize = cc.size(ldzt_4_size.width, ldzt_4_size.height + ldzt_4_size.height + 10)
function TerritoryScene:createRewardsViewLayer(nodeID)
    if self.mRightViewLayer then
        self.mRightViewLayer:removeFromParent(true)
        self.mRightViewLayer = nil
    end
    self.mRightViewLayer = require("Territory.TerritoryRewardsLayer").new{
    size = rewardsViewLayerSize,
    data = {
    nodeID = nodeID,
    },
    }
    self.mRightViewLayer:setAnchorPoint(cc.p(1, 1))
    self.mRightViewLayer:ignoreAnchorPointForPosition(false)
    self.mRightViewLayer:setPosition(self.mContainnerSize.width - 70, 525)
    self.mContainner:addChild(self.mRightViewLayer)
end

-- 创建底部挑战按钮
function TerritoryScene:createFightButton(nodeID)
    if self.mBottomViewLayer then
        self.mBottomViewLayer:removeFromParent(true)
        self.mBottomViewLayer = nil
    end
    self.mBottomViewLayer = cc.Node:create()
    self.mBottomViewLayer:setPosition(self.mContainnerSize.width - 200, 100)
    self.mContainner:addChild(self.mBottomViewLayer)

    local bgnSprite = cc.Sprite:create("jd_1.png")
    bgnSprite:setPosition(-285, 0)
    self.mBottomViewLayer:addChild(bgnSprite)

    -- "推荐战力:"
    local tmpLabel = ui.newLabel{
    text        = TR("推荐战力:"),
    font        = _FONT_PANGWA,
    size        = 28,
    color       = ColorList.ccGold,
    needOutLine = true,
    }
    tmpLabel:setAnchorPoint(cc.p(1, 0.5))
    tmpLabel:setPosition(-260, 0)
    self.mBottomViewLayer:addChild(tmpLabel)

    -- 推荐战力数值
    local dataHelper = require("Territory.TerritoryDataHelper")
    local nodeModel = dataHelper:getNodeModel(nodeID)
    local proposeFAPLabel = ui.newLabel{
    text       = tostring(nodeModel.proposeFAP),
    color      = ColorList.ccWhite,
    size       = 28,
    needShadow = true,
    }
    proposeFAPLabel:setAnchorPoint(cc.p(0, 0.5))
    proposeFAPLabel:setPosition(-250, -3)
    self.mBottomViewLayer:addChild(proposeFAPLabel)

    -- 挑战按钮
    local btnFight = ui.newButton{
    text        = TR("挑战"),
    fontSize    = 26,
    normalImage = "c_7.png",
    position    = cc.p(0, 0),
    clickAction = function()
    print("fight:", nodeID)
    self:requestFight(nodeID)
end,
}
self.mBottomViewLayer:addChild(btnFight)

--显示消耗体力的数量
--[[  local cost = ui.newLabel{
text       = TR("消耗体力"),
color      = ColorList.ccWhite,
size       = 28,
needShadow = true,
}
cost:setAnchorPoint(cc.p(0, 0.5))
cost:setPosition(100, -3)
self.mBottomViewLayer:addChild(cost)]]

end

-- 创建主将选择按钮
function TerritoryScene:createMayorSelectButton(nodeID)
    if self.mLeftViewLayer then
        self.mLeftViewLayer:removeFromParent(true)
        self.mLeftViewLayer = nil
    end

    local btnAction
    btnAction = function()
    local layer
    layer = require("Territory.MayorSelectLayer").new{
    selectHeroCb = function(heroModelID)
    require("Config.HeroModel")
    local data = {
    bossModelID = heroModelID,
    bossName    = HeroModel.items[heroModelID].name,
    tipString   = TR("镇\n守\n主\n将"),
    clickAction = btnAction,
    }
    -- 刷新主将视图
    self:do_createBossViewLayer(data)
    -- 刷新开始镇守按钮
    self:createBeginMayorViewLayer(nodeID, heroModelID)
    layer:removeFromParent(true)
end
}
self:addChild(layer)
end

-- 按钮
self.mLeftViewLayer = ui.newButton{
text        = "",
normalImage = "null.png",
size        = cc.size(200, 200),
clickAction = btnAction,
}
self.mLeftViewLayer:setPosition(240, 345)
self.mContainner:addChild(self.mLeftViewLayer)

-- 加号
local xSpriteGreen = cc.Sprite:create("ldzt_7.png")
xSpriteGreen:setPosition(100, 100)
self.mLeftViewLayer:addChild(xSpriteGreen)
local xSpriteWhite = cc.Sprite:create("ldzt_6.png")
xSpriteWhite:setPosition(100, 100)
self.mLeftViewLayer:addChild(xSpriteWhite)

local fadeAction = cc.Sequence:create(
cc.FadeOut:create(1),
cc.FadeIn:create(1))

xSpriteWhite:runAction(cc.RepeatForever:create(fadeAction:reverse()))
xSpriteWhite:runAction(cc.RepeatForever:create(fadeAction))

-- 阴影
local tmpSprite = cc.Sprite:create("ldzt_5.png")
tmpSprite:setPosition(100, -100)
self.mLeftViewLayer:addChild(tmpSprite)

local newLabel = require("System.AnnouncementLayer"):getNewLabel()


local tmpLabel = newLabel{
text  = TR("点击添加镇守人物"),
x     = 100,
y     = -100,
align = ui.TEXT_ALIGN_CENTER,
size = 25,
}
tmpLabel:setAnchorPoint(cc.p(0.5,0))
self.mLeftViewLayer:addChild(tmpLabel)
tmpLabel = newLabel{
text  = TR("每次镇守都可获得{f5c535}镇守人物碎片"),
x     = 100,
y     = -100,
align = ui.TEXT_ALIGN_CENTER,
size = 25,
}
tmpLabel:setAnchorPoint(cc.p(0.5,1))
self.mLeftViewLayer:addChild(tmpLabel)



end

-- 创建镇守发生的事件页面
local ldzt_2_size = ui.getImageSize("ldzt_2.png")
local ldzt_3_size = ui.getImageSize("ldzt_3.png")
local mayorInfoViewLayerSize = cc.size(ldzt_2_size.width, ldzt_2_size.height + ldzt_3_size.height + 40)
function TerritoryScene:createMayorEventsViewLayer(nodeID)
    if self.mRightViewLayer then
        self.mRightViewLayer:removeFromParent(true)
        self.mRightViewLayer = nil
    end

    local dataHelper = require("Territory.TerritoryDataHelper")
    local data = dataHelper:getNodeInfo(nodeID)
    self.mRightViewLayer = require("Territory.MayorInfoViewLayer").new{
    size = mayorInfoViewLayerSize,
    data = data and data.EventInfo,
    }
    self.mRightViewLayer:ignoreAnchorPointForPosition(false)
    self.mRightViewLayer:setAnchorPoint(cc.p(1, 1))
    self.mRightViewLayer:setPosition(self.mContainnerSize.width - 70, 525)
    self.mContainner:addChild(self.mRightViewLayer)

    local function updateNodeInfo()
    HttpRequest("CrusadeInfo", "RefreshInfoForOne", {nodeID}, function(ret)
    if ret and ret.Status == 0 then
        dataHelper:updateNodeInfo(ret.Value.CrusadeEventInfo, nodeID)
        self.mRightViewLayer:refreshView(ret.Value.CrusadeEventInfo.EventInfo)
    end
end)
end

-- 每30秒刷新一次节点信息
local delayAction = cc.Sequence:create(
cc.DelayTime:create(30),
cc.CallFunc:create(updateNodeInfo))
self.mRightViewLayer:runAction(cc.RepeatForever:create(delayAction))
end

-- 创建奖励领取按钮
function TerritoryScene:createDrawRewardsLayer(nodeID)
    if self.mBottomViewLayer then
        self.mBottomViewLayer:removeFromParent(true)
        self.mBottomViewLayer = nil
    end
    self.mBottomViewLayer = cc.Node:create()
    self.mBottomViewLayer:setPosition(self.mContainnerSize.width - 200, 100)
    self.mContainner:addChild(self.mBottomViewLayer)

    -- 领取按钮
    local btnFight = ui.newButton{
    text        = TR("领取"),
    fontSize    = 26,
    normalImage = "c_7.png",
    position    = cc.p(0, 0),
    clickAction = function()
    print("领取奖励 - ", nodeID)
    local timeCache = require("Common.TimeTickCache")
    local tick = timeCache:getTick("TerritoryScene:createDrawRewardsLayer")
    if tick > 0 then
        return ui.showFlashView{parent = self, text = TR("镇守中")}
    end
    if not checkBagSpace() then
        return
    end
    self:requestDrawRewards(nodeID)
end,
}
self.mBottomViewLayer:addChild(btnFight)

-- 倒计时
local dataHelper = require("Territory.TerritoryDataHelper")
local nodeModel = dataHelper:getNodeModel(nodeID)
local timeLabel = ui.newLabel{
text       = "",
color      = ColorList.ccWhite,
size       = 28,
needShadow = true,
}
timeLabel:setAnchorPoint(cc.p(0, 0.5))
timeLabel:setPosition(-300, -3)
self.mBottomViewLayer:addChild(timeLabel)

-- 获取节点信息
local nodeInfo = dataHelper:getNodeInfo(nodeID)
if nodeInfo then
    -- 结束时间戳
    local endTimeStamp = nodeInfo.EndDate
    -- 当前时间戳
    local nowTimeStamp = NetworkResData:getCurrentTime()

    local function setTimeLabel(tick)
    if tick > 0 then
        timeLabel:setString(string.format(TR("镇守中:%s"), formatTime(tick)))
        btnFight:loadTextureNormal("c_84.png")
        btnFight:loadTexturePressed("c_84.png")
    else
    timeLabel:setString(TR("镇守完成"))
    btnFight:loadTextureNormal("c_7.png")
    btnFight:loadTexturePressed("c_7.png")
end
end
local timeCache = require("Common.TimeTickCache")
timeCache:setTick("TerritoryScene:createDrawRewardsLayer", endTimeStamp - nowTimeStamp)

local function updateLabel()
local tick = timeCache:getTick("TerritoryScene:createDrawRewardsLayer")
if  tick ~= -1 then
    setTimeLabel(tick)
end
-- 结束
if tick == -1 or tick == 0 then
    timeLabel:stopAllActions()
end
end
-- 界面创建时先更新一次
updateLabel()

local delayAction = cc.Sequence:create(
cc.DelayTime:create(1),
cc.CallFunc:create(updateLabel))
timeLabel:runAction(cc.RepeatForever:create(delayAction))
end
end

-- 创建开始镇守按钮
function TerritoryScene:createBeginMayorViewLayer(nodeID, heroModelID)
    if self.mBottomViewLayer then
        self.mBottomViewLayer:removeFromParent(true)
        self.mBottomViewLayer = nil
    end
    self.mBottomViewLayer = cc.Node:create()
    self.mBottomViewLayer:setPosition(self.mContainnerSize.width - 350, 100)
    self.mContainner:addChild(self.mBottomViewLayer)

    pcall(require, "Config.CrusadeModel")
    local costVIT = (CrusadeModel and CrusadeModel.items and CrusadeModel.items[1] and CrusadeModel.items[1].crusadeVIT) or 10
    local staText = string.format(TR("体%s/%s"), NetworkResData:getPlayerInfo().STA, costVIT)

    -- 领取按钮
    local btnFight = ui.newButton{
    text        = TR("开始镇守"),
    fontSize    = 26,
    normalImage = heroModelID and "c_7.png" or "c_84.png",
    position    = cc.p(0, 0),
    clickAction = function()
    if heroModelID then
        if costVIT > NetworkResData:getPlayerInfo().VIT then
            showStaOrVitNotEnough(ResourcetypeSub.eVIT)
            return
        end
        self:requestMayorNode(nodeID, heroModelID)
    else
    ui.showFlashView{parent = self, text = TR("请选择主将")}
end
end,
}
self.mBottomViewLayer:addChild(btnFight)

-- 时长
pcall(require, "Config.CrusadeModel")
local crusadeSec = (CrusadeModel and CrusadeModel.items and CrusadeModel.items[1] and CrusadeModel.items[1].crusadeTime) or 14400
local hour = (crusadeSec / 3600) .. TR("小时")
local dataHelper = require("Territory.TerritoryDataHelper")
local nodeModel = dataHelper:getNodeModel(nodeID)
local timeLabel = ui.newLabel{
text       = TR("镇守") .. hour,
color      = ColorList.ccGold,
font       = _FONT_PANGWA,
size       = 24,
needOutLine = true,
}
--timeLabel:setAnchorPoint(cc.p(0, 0.5))
timeLabel:setPosition(0, 50)
self.mBottomViewLayer:addChild(timeLabel)

--体力消耗
local costLabel = ui.newLabel{
text       = TR("体力消耗:") .. CrusadeModel.items[1].crusadeVIT,
--color      = ColorList.ccGold,
--font       = _FONT_PANGWA,
size       = 24,
--needOutLine = true,
needShadow = true,
}
costLabel:setAnchorPoint(cc.p(0, 0.5))
costLabel:setPosition(100, 0)
self.mBottomViewLayer:addChild(costLabel)

end


--[[-- * * * * * * 网络 * * * * * * --]]--
-- 请求战斗
function TerritoryScene:requestFight(nodeID)
    LoadingWait:begin(self)
    HttpRequest("CrusadeInfo", "GetFightInfo", {nodeID}, function(ret)
    LoadingWait:ends()
    if ret and ret.Status == 0 then
        -- 获取节点模型数据、获取镇守主将名
        local dataHelper = require("Territory.TerritoryDataHelper")
        local nodeModel = dataHelper:getNodeModel(nodeID)
        local bossName = HeroModel.items[nodeModel.heroId].name

        -- 进入战斗
        require("ComBattle.BattleEntry"):startBattle{
        data            = ret.Value.FightInfo,
        nameRight       = bossName,
        display         = getBattleDisplayInfo(BattleType.eGGZJ),
        callback        = function(battleData)

        local responseBattleResult = function(isWin, res)
        if res and res.Status == 0 then
            if res.Value.IsSuccess == "True" and isWin then
                TerritoryScene:initRewardList(res)
                TerritoryScene:battleWinLayer(nodeID)
            else
            --战斗验证失败
            TerritoryScene:battleLoseLayer(nodeID)
        end

    else
    --战斗验证失败
    TerritoryScene:battleLoseLayer(nodeID)
end
end
-- 验证数据
LoadingWait:begin()
HttpRequest("CrusadeInfo", "Fight", {nodeID, battleData.result, battleData.data}, function(res)
LoadingWait:ends()
responseBattleResult(battleData.result, res)
end)
end, -- end of callback
} -- end of 'BattleEntry:startBattle'
end -- end of 'if ret and ret.Status == 0 then'
end)
end

-- 请求镇守
function TerritoryScene:requestMayorNode(nodeID, heroModelID)
    LoadingWait:begin(self)
    HttpRequest("CrusadeInfo", "HeroPatrol", {nodeID, heroModelID}, function(ret)
    LoadingWait:ends()
    if ret and ret.Status == 0 then
        -- 显示
        local messageBoxLayer = require("Common.MessageBoxLayer").new({
        bgImage         = "c_43.png",
        closeBtnImage   = "c_15.png",
        title           = TR("奖励"),
        middleBtnTitle  = TR("确定"),
        })
        self:addChild(messageBoxLayer)

        messageBoxLayer:showGetGameResoureList(ret.Value.BaseGetGameResourceList)

        local dataHelper = require("Territory.TerritoryDataHelper")
        dataHelper:setTerritoryInfo({
        CrusadeInfo = ret.Value.CrusadeInfo,
        CrusadeEventInfo = ret.Value.CrusadeEventInfo,
        })

        self:refreshLayers(nodeID)

        -- 检查升级情况
        NetworkResData:showUpdateLayer(function()
        -- 检查是否有新功能开始，如果有显示跳转页面
        GuideMng:checkModuleJump()
    end)

    --更新界面上的体力显示
    self.updateVitLabel()
end
end)
end

-- 请求领取奖励
function TerritoryScene:requestDrawRewards(nodeID)
    LoadingWait:begin(self)
    HttpRequest("CrusadeInfo", "ReceiveEventReward", {nodeID}, function(ret)
    LoadingWait:ends()
    if ret and ret.Status == 0 then
        -- 显示
        local messageBoxLayer = require("Common.MessageBoxLayer").new({
        bgImage         = "c_43.png",
        closeBtnImage   = "c_15.png",
        title           = TR("奖励"),
        middleBtnTitle  = TR("确定"),
        })
        self:addChild(messageBoxLayer)

        messageBoxLayer:showGetGameResoureList(ret.Value.BaseGetGameResourceList)

        local dataHelper = require("Territory.TerritoryDataHelper")
        -- 更新我的领地信息
        dataHelper:updateMyTerritoryInfo(ret.Value.CrusadeInfo)
        -- 删除节点数据
        dataHelper:updateNodeInfo(nil, nodeID)
        self:refreshLayers(nodeID)
    end
end)
end

--获取掉落数据
function TerritoryScene:initRewardList(rewards)
    self.mGoodsList = {}
    if not rewards then return end
        self.mRawRewards = rewards.Value.BaseGetGameResourceList
        for k, list in pairs(rewards.Value.BaseGetGameResourceList[1]) do
            if k == "PlayerAttr" then
                for _, v in pairs(list) do
                    if v.ResourceTypeSub == ResourcetypeSub.eEXP then
                        self.mExp = v.Num
                    elseif v.ResourceTypeSub == ResourcetypeSub.eGold then
                    self.mGood = v.Num
                elseif v.ResourceTypeSub == ResourcetypeSub.eHeroExp then
                self.mHeroExp = v.Num
                v.Num = v.Num
                v.quality = 17
                v.propsModelId = 0
                v.ResourceTypeSub = ResourcetypeSub.eHeroExp
                table.insert(self.mGoodsList, v)
            elseif v.ResourceTypeSub == ResourcetypeSub.eDiamond then
            v.type = "PlayerAttr"
            v.quality = 18
            table.insert(self.mGoodsList, v)
        end
    end
else
for _, v in pairs(list) do
    if k == "Hero" then
        v.propsModelId = v.HeroModelId
        v.quality = GetResourceQuality(ResourcetypeSub.eHero, v.HeroModelId) or 1
    elseif k == "Goods" then
    v.propsModelId = v.GoodsModelId
    v.quality = GetResourceQuality(v.ResourceTypeSub, v.GoodsModelId) or 1
elseif k == "Equip" then
v.propsModelId = v.EquipModelId
v.quality = GetResourceQuality(Resourcetype.eEquipment, v.EquipModelId) or 1
elseif k == "TreasureDebris" then
v.propsModelId = v.TreasureDebrisModelId
v.quality = GetResourceQuality(ResourcetypeSub.eBookDebris, v.TreasureDebrisModelId) or 1
elseif k == "Treasure" then
v.propsModelId = v.TreasureModelId
v.quality = GetResourceQuality(Resourcetype.eTreasure, v.TreasureModelId) or 1
elseif k == "Gem" then
v.propsModelId = v.ModelId
v.quality = GetResourceQuality(Resourcetype.eGem, v.ModelId) or 1
end
v.type = k
table.insert(self.mGoodsList, v)
end
end
end
table.sort(self.mGoodsList, function(v1,v2)
return v1.quality > v2.quality
end)

end

--- 添加获取的战利品(道具)显示
function TerritoryScene:addPropsListView()
    local splitStats = (TerritoryScene.mTerritorySplitStats == true)
    local leftX = splitStats and Adapter.SafePosX(275) or display.cx
    local textStr = TR("恭喜开启新的领地,可以前往镇魔")
    local txtSize = splitStats and 22 or 26
    local txtPosY = 350
    if table.maxn(self.mGoodsList) == 0 then
        self.mCloseBtn:setVisible(true)
        textStr =  TR("没有战利品掉落!")
        txtSize = splitStats and 24 or 30
        txtPosY = 300
    end
    local titleLabel = ui.newLabel({
    text = textStr,
    x = leftX,
    y = Adapter.AutoPosY(txtPosY),
    size = txtSize,
    color = ColorList.ccBlack,
    align = ui.TEXT_ALIGN_CENTER,
    valign = ui.TEXT_VALIGN_CENTER,
    })
    titleLabel:setScale(Adapter.MinScale)
    self.mParentLayer:addChild(titleLabel)

    self.mListView = ccui.ListView:create()
    self.mListView:setDirection(ccui.ScrollViewDir.horizontal)
    self.mListView:setBounceEnabled(true)
    if self.mListView.setScrollBarEnabled then self.mListView:setScrollBarEnabled(false) end
    self.mListView:setContentSize(splitStats and Adapter.SafeSize(440, 128) or Adapter.AutoSize(480, 128))
    self.mListView:setPosition(splitStats and Adapter.SafePos(55, 180) or Adapter.AutoPos(330, 180))
    self.mParentLayer:addChild(self.mListView)

    local function getFirstPositionX( ... )
    -- body
    local x = 60
    local dropsCount = table.maxn(self.mGoodsList)
    if dropsCount < 4 then
        x = 60 * (5 - dropsCount)
    end
    return x
end

local firstStartX = getFirstPositionX()
local index = 1

local function createDropCrad()
local data = self.mGoodsList[index]
local lvItem = ccui.Layout:create()
lvItem:setContentSize(Adapter.AutoSize(120, 120))
local v = {
resourceTypeSub = data.ResourceTypeSub,
modelId = data.propsModelId,
num = data.Num,
cardShowAttrs = {CardShowAttr.eNum, CardShowAttr.eName, CardShowAttr.eBorder},
isTouch = true, --是否可点击
target = self
}
local tempCard = createCardNode(v)
tempCard:setScale(Adapter.MinScale)
tempCard:setPosition(Adapter.AutoPos(firstStartX, 70))
lvItem:addChild(tempCard)
tempCard:setScale(1.5 * Adapter.MinScale)
local scaleAction = cc.Sequence:create(cc.ScaleTo:create(1/30 * 7, 0.8 * Adapter.MinScale), cc.ScaleTo:create(1/30 * 2, 1.0 * Adapter.MinScale),
cc.CallFunc:create(function()
index = index + 1
if index > table.maxn(self.mGoodsList) then
    self.mCloseBtn:setVisible(true)
    return
end
if index > 4 and not self.mLeftArrows then
    self.mLeftArrows = cc.Sprite:create("c_59.png")
    self.mLeftArrows:setPosition(Adapter.AutoPos(310, 195))
    self.mParentLayer:addChild(self.mLeftArrows)
end
self.mListView:getInnerContainer():setPosition(cc.p(-120 * math.max(index - 4, 0), 0))
createDropCrad()
end))
tempCard:runAction(scaleAction)
print("add index = ", index)
self.mListView:pushBackCustomItem(lvItem)
end
if table.maxn(self.mGoodsList) > 0 then
    createDropCrad()
end
end

--战斗胜利界面
function TerritoryScene:battleWinLayer( nodeID )
    local layer = require("Common.ModalColorLayer").new({
    bgImage = "zdjs_5.png",
    closeBtnImage = "",
    })

    cc.Director:getInstance():getRunningScene():addChild(layer,100)

    local lastStats = BattleData and BattleData.getLastBattleStats and BattleData:getLastBattleStats()
    local splitStats = (lastStats ~= nil)
    TerritoryScene.mTerritorySplitStats = splitStats
    local leftX = splitStats and Adapter.SafePosX(275) or display.cx
    local effScale = splitStats and (0.84 * (Adapter.SafeMinScale or Adapter.MinScale)) or Adapter.MinScale

    local effect = ui.newEffect({
    parent = layer,
    effectName = "effect_ui_zhandoushengli",
    animation = "xunzhuan",
    position = cc.p(leftX, Adapter.AutoPosY(450)),
    loop = true,
    endRelease = false
    })
    effect:setScale(effScale)

    effect = ui.newEffect({
    parent = layer,
    effectName = "effect_ui_zhandoushengli",
    animation = "zhandoushengli",
    position = cc.p(leftX, Adapter.AutoPosY(450)),
    loop = false,
    endRelease = false
    })
    effect:setScale(effScale)

    local mCloseBtn = ui.newButton({
    normalImage = "c_7.png",
    text = TR("确定"),
    fontSize = 28,
    position = cc.p(leftX, Adapter.AutoPosY(100)),
    textColor = ColorList.ccWhite,
    outlineColor = ColorList.ccOutline,
    clickAction = function( ... )
    -- body
    LoadingWait:begin()
    HttpRequest("CrusadeInfo", "GetInfo", nil, function(ret)
    LoadingWait:ends()
    if ret and ret.Status == 0 then
        local scene = require("Territory.TerritoryScene").new({
        territoryInfo = ret.Value,
        viewNodeID = nodeID,
        closeCallback = function( ... )
        -- body
        game.replaceScene(require("Territory.TerritoryMapScene").new({}), "CCtransitionCrossFade", 0.15)
    end
    })
    game.replaceScene(scene)

    -- 检查限时任务是否触发
    TimedTask:checkForNotice(scene)
end
end)
end
})

mCloseBtn:setScale(Adapter.MinScale)
layer:addChild(mCloseBtn)
self.mCloseBtn = mCloseBtn

pauseGameBackgroundMusic()
local mSoundId = playEffect("music_battle_win.mp3")
layer:registerScriptHandler(function(event)
if "exit" == event then
    resumeGameBackgroundMusic()
    if mSoundId then
        stopEffect(mSoundId)
    end
end
end)

TerritoryScene.mParentLayer = layer
TerritoryScene:addPropsListView()

if splitStats then
    local inlineStats = require("ComBattle.BattleStatsLayer").createInlinePanel({
        stats     = lastStats,
        allyName  = (NetworkResData and NetworkResData:getPlayerInfo() and NetworkResData:getPlayerInfo().PlayerName) or "Phe Ta",
        enemyName = "Đội Địch",
        isWin     = true,
        width     = 626,
        height    = 544,
    })
    inlineStats:setPosition(Adapter.SafePos(816, 326))
    inlineStats:setScale(Adapter.SafeMinScale or Adapter.MinScale)
    layer:addChild(inlineStats, 15)
end

end
--战斗失败界面
function TerritoryScene:battleLoseLayer( nodeID )
    local layer = require("Common.ModalColorLayer").new({
    bgImage = "zdjs_6.png",
    closeBtnImage = "",
    })

    cc.Director:getInstance():getRunningScene():addChild(layer,100)

    local lastStats = BattleData and BattleData.getLastBattleStats and BattleData:getLastBattleStats()
    local splitStats = (lastStats ~= nil)
    local leftX = splitStats and Adapter.SafePosX(275) or display.cx
    local effScale = splitStats and (0.84 * (Adapter.SafeMinScale or Adapter.MinScale)) or Adapter.MinScale

    local effect = ui.newEffect({
    parent = layer,
    effectName = "effect_ui_zhandoushibai",
    animation = "xuanzhuan",
    position = cc.p(leftX, Adapter.AutoPosY(450)),
    loop = true,
    endRelease = false
    })
    effect:setScale(effScale)

    effect = ui.newEffect({
    parent = layer,
    effectName = "effect_ui_zhandoushibai",
    animation = "zi",
    position = cc.p(leftX, Adapter.AutoPosY(450)),
    loop = false,
    endRelease = false
    })
    effect:setScale(effScale)

    local btnClose = ui.newButton({
    normalImage = "c_7.png",
    text = TR("确定"),
    fontSize = 23,
    position = cc.p(leftX, Adapter.AutoPosY(100)),
    textColor = ColorList.ccWhite,
    outlineColor = ColorList.ccOutline,
    clickAction = function()
    LoadingWait:begin()
    HttpRequest("CrusadeInfo", "GetInfo", nil, function(ret)
    LoadingWait:ends()
    if ret and ret.Status == 0 then
        game.replaceScene(require("Territory.TerritoryScene").new({
        territoryInfo = ret.Value,
        viewNodeID = nodeID,
        closeCallback = function( ... )
        local scene = require("Territory.TerritoryMapScene").new({})
        -- body
        game.replaceScene(scene, "CCtransitionCrossFade", 0.15)

        -- 检查限时任务是否触发
        TimedTask:checkForNotice(scene)
    end
    }))
end
end)
end
})
btnClose:setScale(Adapter.MinScale)
layer:addChild(btnClose)

--添加跳转按钮
local AdvanceList = {
{type = 0, icon = "c_149.png" },
{type = 1, icon = "c_119.png" },
{type = 2, icon = "c_113.png" },
{type = 3, icon = "c_127.png" },
{type = 4, icon = "c_117.png" },
--{type = 5, icon = "c_123.png" },
--{type = 6, icon = "c_128.png" },
}

self.mListView = ccui.ListView:create()
self.mListView:setDirection(ccui.ScrollViewDir.horizontal)
self.mListView:setBounceEnabled(true)
if self.mListView.setScrollBarEnabled then self.mListView:setScrollBarEnabled(false) end
self.mListView:setContentSize(splitStats and Adapter.SafeSize(450, 120) or Adapter.AutoSize(560, 120))
self.mListView:setPosition(splitStats and Adapter.SafePos(50, 180) or Adapter.AutoPos(290, 180))
layer:addChild(self.mListView)

if NetworkResData:getPlayerInfo().VipEXP > 0 then
    table.remove(AdvanceList, 1)
end
for i = 1, table.maxn(AdvanceList) do
    local data = AdvanceList[i]
    local lvItem = ccui.Layout:create()
    lvItem:setContentSize(Adapter.AutoSize(140, 120))

    local pButton = ui.newButton({
    normalImage = data.icon,
    position = Adapter.AutoPos(70, 60),
    clickAction = function()
    local type = data.type
    if type == 0 then
        local layer = require("Home.FirstRechargeLayer").new()
        self:addChild(layer)
        --game.replaceScene(require("Home.RechargeScene").new(), "CCtransitionCrossFade", 0.0)
    elseif type == 1 then
    local isOpen, retInfo = NetworkResData:modulePlayerIsOpen(ModuleSub.eHeroLvUp)
    if not isOpen then
        ui.showFlashView({parent = self, text = retInfo.openMessage})
        return
    end
    game.replaceScene(require("Hero.HeroListScene").new(), "CCtransitionCrossFade", 0.0)
elseif type == 2 then
local isOpen, retInfo = NetworkResData:modulePlayerIsOpen(ModuleSub.eEquipLvUp)
if not isOpen then
    ui.showFlashView({parent = self, text = retInfo.openMessage,})
    return
end
game.replaceScene(require("Equipment.EquipmentScene").new({currLayerFlag=EquipPageFlag.eEnhancePage}), "CCtransitionCrossFade", 0.0)
elseif type == 3 then
local isOpen, retInfo = NetworkResData:modulePlayerIsOpen(ModuleSub.ePracticeShrine)
if not isOpen then
    ui.showFlashView({parent = self, text = retInfo.openMessage,})
    return
end
game.replaceScene(require("Practice.ShrineScene").new(), "CCtransitionCrossFade", 0.0)
elseif type == 4 then
local isOpen, retInfo = NetworkResData:modulePlayerIsOpen(ModuleSub.ePracticeLightenStar)
if not isOpen then
    ui.showFlashView({parent = self, text = retInfo.openMessage,})
    return
end
game.replaceScene(require("Practice.LightenStarScene").new(), "CCtransitionCrossFade", 0.15)
elseif type == 5 then
local isOpen, retInfo = NetworkResData:modulePlayerIsOpen(ModuleSub.ePracticeCallStar)
if not isOpen then
    ui.showFlashView({parent = self, text = retInfo.openMessage,})
    return
end
ui.showFlashView({parent = self,text = TR("暂未开放"),})
elseif type == 6 then
local isOpen, retInfo = NetworkResData:modulePlayerIsOpen(ModuleSub.ePracticeZB)
if not isOpen then
    ui.showFlashView({parent = self, text = retInfo.openMessage,})
    return
end
ui.showFlashView({parent = self,text = TR("暂未开放"),})
end
end
})
pButton:setScale(Adapter.MinScale)
lvItem:addChild(pButton)

self.mListView:pushBackCustomItem(lvItem)
end
self.mListView:setItemsMargin(2.5)

--tip
local lblLoseHint = ui.newLabel({
text = TR("失败乃兵家常事，可以通过以下方式提升战斗力"),
x = leftX,
y = Adapter.AutoPosY(340),
font = _FONT_TITLE,
size = splitStats and 19 or 24,
color = ColorList.ccWhite,
needOutLine = true,
outlineColor = ColorList.ccOutline,
align = ui.TEXT_ALIGN_CENTER,
valign = ui.TEXT_VALIGN_CENTER,
})
lblLoseHint:setScale(Adapter.MinScale)
if splitStats and lblLoseHint:getContentSize().width > 450 then
    lblLoseHint:setScale((450 / lblLoseHint:getContentSize().width) * Adapter.MinScale)
end
layer:addChild(lblLoseHint)

if splitStats then
    local inlineStats = require("ComBattle.BattleStatsLayer").createInlinePanel({
        stats     = lastStats,
        allyName  = (NetworkResData and NetworkResData:getPlayerInfo() and NetworkResData:getPlayerInfo().PlayerName) or "Phe Ta",
        enemyName = "Đội Địch",
        isWin     = false,
        width     = 626,
        height    = 544,
    })
    inlineStats:setPosition(Adapter.SafePos(816, 326))
    inlineStats:setScale(Adapter.SafeMinScale or Adapter.MinScale)
    layer:addChild(inlineStats, 15)
end
-- 音效
pauseGameBackgroundMusic()
local mSoundId = playEffect("music_battle_lost.mp3")
layer:registerScriptHandler(function(event)
if "exit" == event then
    resumeGameBackgroundMusic()
    if mSoundId then
        stopEffect(mSoundId)
    end
end
end)
end

return TerritoryScene
