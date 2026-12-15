--[[
    文件名：GrabTreasureScene.lua
	描述：夺宝主页面。
	创建人：大黄涛
	创建时间：2014.04.02
-- ]]

require("Config.TreasureDebrisModel")
require("Config.TreasureModel")

local TableType = {
	eBook  = 2,  --兵书
	eHorse = 1,  --战马
--	eEnemy = 3,	 --仇人
}

local GrabTreasureScene = class("GrabTreasureScene", function()
	return ui.newScene("GrabTreasureScene")
end)
--[[
 --pargrams
    {
      onCloseCallback:回调函数
      selectType(2为兵书，1为战马，默认为1)
      treasureId(默认选中的宝物Id)
    }
-- ]]

-- 点击夺宝页面关闭按钮时，回调调用者的回调函数
local grabCloseCallback = nil

function GrabTreasureScene:ctor(pargrams)
    local otherGuideId = GuideMng:getOtherGuideId()  -- 需要进行的非主引导
    if otherGuideId then
        local eventId = GuideMng:getGuideEventID(otherGuideId)
        if eventId == 178 -- 箭头指向空缺的碎片格子
            or eventId == 1781 -- 箭头指向碎片信息框的确定按钮
            or eventId == 180
        then -- 箭头指向合成按钮。
            pargrams = pargrams or {}
            pargrams.selectType = 1
            pargrams.treasureId = 14020501
        end
    end

    if pargrams and pargrams.onCloseCallback then    -- add by liaoyuangang 解决从队伍页面调用夺宝，合成后关闭夺宝页面不能回到队伍页面的问题。
        grabCloseCallback = pargrams.onCloseCallback
    end

    --背景图
    if Adapter and type(Adapter.refreshSafeArea) == "function" then
        Adapter.refreshSafeArea()
    end
    local safeLeft = Adapter.SafeLeft or 0
    local safeRight = Adapter.SafeRight or display.width
    local safeBottom = Adapter.SafeBottom or 0
    local safeTop = Adapter.SafeTop or display.height
    local uiScale = Adapter.MinScale

    self.bgLayer = require("Common.CommonBgLayer").new({
        title = "",
        closeBtnImage = "c_15.png",
        closeBtnPos = cc.p(safeRight - 58 * uiScale, safeTop - 58 * uiScale),
        bgSprite = "",
        needDealMargin = false,
        showPlayerAttrs = {},
        returnAction=function()
            --- 新手引导逻辑
            local otherGuideId = GuideMng:getOtherGuideId()
            if otherGuideId then
                local eventId = GuideMng:getGuideEventID(otherGuideId)  -- 需要进行的非主引导
                if eventId == 181 then -- 箭头指向宝物界面右上方的关闭按钮
                    self:nextStep(eventId, otherGuideId)
                end
            end
            --- 新手引导逻辑结束

            if grabCloseCallback then  -- modify by liaoyuangang 解决从队伍页面调用夺宝，合成后关闭夺宝页面不能回到队伍页面的问题。
                grabCloseCallback()
                grabCloseCallback = nil
            else
    			game.replaceRootScene(require("Home.HomeScene").new(), "CCtransitionCrossFade", 0.3)
            end
    		end})
    if self.bgLayer.mCloseButton and not tolua.isnull(self.bgLayer.mCloseButton) then
        self.bgLayer.mCloseButton:setScale(uiScale)
    end
    self:addChild(self.bgLayer)

    local backdrop = cc.Sprite:create("db_2.jpg")
    local dbSize = ui.getImageSize("db_2.jpg")
    backdrop:setPosition(cc.p(display.cx, display.cy))
    if dbSize and dbSize.width > 0 and dbSize.height > 0 then
        backdrop:setScaleX(display.width / dbSize.width)
        backdrop:setScaleY(display.height / dbSize.height)
    end
    self.bgLayer:addChild(backdrop, -1)

    self.mParentSprite = cc.Node:create()
    self.mParentSprite:setContentSize(dbSize)
    self.mParentSprite:setAnchorPoint(cc.p(0.5, 0.5))
    self.mParentSprite:ignoreAnchorPointForPosition(false)
    local parentBottom = math.min(safeBottom, 8)
    local sy = math.min(Adapter.MinScale, (safeTop - parentBottom) / math.max(1, dbSize.height))
    local sx = math.min((safeRight - safeLeft) / math.max(1, dbSize.width), sy * 1.12)
    self.mParentSprite:setPosition(cc.p((safeLeft + safeRight) * 0.5, (parentBottom + safeTop) * 0.5))
    self.mParentSprite:setScaleX(sx)
    self.mParentSprite:setScaleY(sy)
    self.bgLayer:addChild(self.mParentSprite)
    self.mPargrams = pargrams


end

function GrabTreasureScene:onEnterTransitionFinish()

    if not self.mIsFirst then
        self:createUi()
    else
        self:refreshUi()
    end
    self:requestProtectTime()

    -- 执行该页面当前的新手引导
    self:executeGuide()
end

local function fitLabelWidth(label, maxWidth)
    if not label or tolua.isnull(label) then return end
    local w = label:getContentSize().width
    label:setScaleX(math.min(1, maxWidth / math.max(1, w)))
end

function GrabTreasureScene:createUi()

    self.mIsFirst = true
    --获取宝物碎片数据
    self:initData()
    --免战结束时间
    self.mProtectTime = 0

    --创建免战时间lable
    self.mProtectTimeLable =  ui.newLabel({
        text = "",
        size = 25,
        color = ColorList.ccBlack,
        outlineColor = nil,
        outlineSize = 0,
    })
    self.mParentSprite:addChild(self.mProtectTimeLable)
    self.mProtectTimeLable:setAnchorPoint(cc.p(0, 0.5))
    self.mProtectTimeLable:setPosition(cc.p(450, 600))

    --耐力STA
    self.STATTF = ui.newLabel({
        text = string.format(TR("耐力:").."{6c0101,%s}%d/%d", _FONT_DEFAULT, NetworkResData:getPlayerInfo().STA, NetworkResData:getPlayerInfo().STAMaxNum),
        size = 25,
    })
    self.STATTF:setPosition(cc.p(820, 600))
    self.STATTF:setAnchorPoint(cc.p(0, 0.5))
    fitLabelWidth(self.STATTF, 190)
    self.mParentSprite:addChild(self.STATTF)


    self.mMiddleIndex = 0

    self:createStaticBg(self)

    --创建tableList
    local function cellOfPage(parent, idx)
        self.mBaseNode:removeAllChildren()
        if idx == TableType.eBook then
            self.mCurTable = TableType.eBook
            local bookLayer = require("Grab.TreasureDebrisLayer").new({treasureList = self.bookList, treasureId = self.mPargrams and self.mPargrams.treasureId})
            self.mBaseNode:addChild(bookLayer, 1, 1)
        elseif idx == TableType.eHorse then
            self.mCurTable = TableType.eHorse
            local bookLayer = require("Grab.TreasureDebrisLayer").new({treasureList = self.horseList, treasureId =  self.mPargrams and self.mPargrams.treasureId})
            self.mBaseNode:addChild(bookLayer, 1, 1)
            --        elseif idx == TableType.eEnemy then
            --            local bookLayer = require("Grab.EnemyListLayer").new()
            --            self.mBaseNode:addChild(bookLayer)
        end

    end

    self.mTabLayer = require("Common.TabView").new({
        normalImage = "db_9.png",
        selectedImage = "db_8.png",
        cellSize  = cc.size(0, 0),
        default = self.mPargrams and self.mPargrams.selectType or 1,
        isVert = false,
        normalColor = ColorList.ccWhite,
        selectedColor = cc.c3b(251,254,0),
        titlePosRateX = 0.5,
        titlePosRateY = 0.55,
        fontSize = 20,
        tabList = {
            { x = 50, y = 0, text = TR("御驾寻宝")},
            { x = 58 + ui.getImageSize("db_9.png").width, y = 0, text = TR("妖笺寻宝")},
        },
        cellHandler = cellOfPage,
        changedHandler = function()
        end
    })
    self.mTabLayer:setPosition(cc.p(0, 544))
    self.mParentSprite:addChild(self.mTabLayer)
    if self.mTabLayer.getTabs then
        for _, tab in pairs(self.mTabLayer:getTabs() or {}) do
            if tab and tab.mTitleLabel then
                fitLabelWidth(tab.mTitleLabel, math.max(60, tab:getContentSize().width - 16))
            end
        end
    end
end

function GrabTreasureScene:initData()
    local treasureDebrisList = NetworkResData:getTreasureDebrisInfo(false, false)
    --兵书碎片列表
    local bookDebrisList = treasureDebrisList.BookDebris
    --战马碎片列表
    local horseDebrisList = treasureDebrisList.HorseDebris
    --兵书列表
    self.bookList = self:manageData(bookDebrisList, ResourcetypeSub.eBook)
    --战马列表
    self.horseList = self:manageData(horseDebrisList, ResourcetypeSub.eHorse)

end

--[[
--将碎片列表处理为宝物列表
-- ]]
function GrabTreasureScene:manageData(tableList, resourceType)
    --宝物种类列表
    local treasureList = {}
    --将宝物碎片按照modelID从小到大排序
    table.sort(tableList,function(n1, n2)
        return n1.TreasureDebrisModelId < n2.TreasureDebrisModelId
    end)

    --宝物modelID
    local templeID = #tableList > 0 and TreasureDebrisModel.items[tableList[1]] or 0
    --将同一个宝物的不同碎片整理在一起
    for i, IV in pairs(tableList) do
        if templeID ~= TreasureDebrisModel.items[IV.TreasureDebrisModelId].treasureModelID then
            local oneBook = {}
            local ID =  TreasureDebrisModel.items[IV.TreasureDebrisModelId].treasureModelID
            for j, JV in pairs(tableList) do
                if TreasureDebrisModel.items[JV.TreasureDebrisModelId].treasureModelID == ID then
                    table.insert(oneBook, JV)
                end
            end
            templeID = TreasureDebrisModel.items[IV.TreasureDebrisModelId].treasureModelID
            table.insert(treasureList,oneBook)
        end
    end
    --查找基本的宝物表
    local baseTreasure = {}
    local allTreasureTable = TreasureModel.items
    for i, v1 in pairs(allTreasureTable) do
        if v1.ifBase and v1.typeID == resourceType then
            --判断找到的基本宝物是否重复，如过不重复，则加入到宝物列表中
            local isRepeat = false
            for j, v2 in pairs(treasureList) do
                if TreasureDebrisModel.items[v2[1].TreasureDebrisModelId].treasureModelID == v1.ID then
                    isRepeat = true
                    break
                end
            end
            if  isRepeat == false then
                table.insert(baseTreasure, v1)
            end
        end
    end

    --插入基本的宝物表
    for i, v in pairs(baseTreasure) do
        local oneTreasure = { }
        local baseTreasureDebris = v.debrisModelIds
        for j = 1, #baseTreasureDebris do
            local debrisInfor = {}
            debrisInfor.Id = baseTreasureDebris[j]
            debrisInfor.Num = 0
            debrisInfor.TreasureDebrisModelId = baseTreasureDebris[j]
            table.insert(oneTreasure, debrisInfor)
        end
        table.insert(treasureList, oneTreasure)
    end

    table.sort(treasureList, function(n1, n2)

        local treasureDebris1 = TreasureDebrisModel.items[n1[1].TreasureDebrisModelId]
        local treasure1 = TreasureModel.items[treasureDebris1.treasureModelID]

        local treasureDebris2 = TreasureDebrisModel.items[n2[1].TreasureDebrisModelId]
        local treasure2 = TreasureModel.items[treasureDebris2.treasureModelID]

        local a = treasure1.ifBase == true and 1 or 0
        local b = treasure2.ifBase == true and 1 or 0

        if a == b then
            local temp1 = 0
            local temp2 = 0
            if treasure1.ID ==  14011304 or treasure1.ID == 14010803 or  treasure1.ID == 14021304 or treasure1.ID == 14020803 then
                temp1 = 1
            end
            if treasure2.ID ==  14011304 or treasure1.ID == 14010803 or  treasure1.ID == 14021304 or treasure1.ID == 14020803 then
                temp2 = 1
            end
            if temp1 == temp2 then
                return treasure1.quality > treasure2.quality
            else
                return temp1 > temp2
            end
        else
            return a > b
        end
    end )
    return  treasureList
end

function GrabTreasureScene:createStaticBg(target)
    --背景方框
--    self.bgSprite = cc.Sprite:create("db_2.jpg")
--    self.bgSprite:setAnchorPoint(cc.p(0.5, 0))
--    self.bgSprite:setPosition(cc.p(CONFIG_SCREEN_WIDTH * 0.5, 10))
--    self.mParentSprite:addChild(self.bgSprite)

    --内容节点
    self.mBaseNode = cc.Node:create()
    self.mParentSprite:addChild(self.mBaseNode)

    --免战按钮
    local btInfo = {
        {
            normalImage   = "db_4.png",
            scaleX = 0.7,
            scaleY = 0.7,
            clickAction = function()
                local tempLayer = require("Common.CommonPopLayer").new({
                    Title = TR("免战"),
                    DIYCallback = function(target,BgSprite,mBgSize)  -- DIY 函数

                        require("Config.TreasureLootConfig")
                        local useTable = TreasureLootConfig.items[1]
                        local material = splitStrBySep(useTable.protectUseResource, ",")

                        --消耗
                        local buttons = {
                            {
                                normalImage = "c_7.png",
                                anchorPoint = cc.p(0.5, 0.5),
                                text = TR("确定"),
                                fontSize = 26,
                                scale  = 0.9,
                                textColor = ColorList.ccBtnText,
                                outlineColor = ColorList.ccOutline,
                                clickAction = function()
                                    if NetworkResData:getGoodsCountByModelId(tonumber(material[2])) >= tonumber(material[3]) then
                                        self:requestLootProtect(1,target)
                                    else
                                        if  NetworkResData:getPlayerAttr(ResourcetypeSub.eDiamond) >= useTable.protectUseDiamond then
                                            self:requestLootProtect(2,target)
                                        else
                                         --todo
                                            ui.showFlashView({parent = self, text = TR("钻石数量不足！")})
                                            --注销对话框
                                            target:removeFromParent()
                                        end
                                    end
                                end,
                                position = cc.p(mBgSize.width * 0.7, mBgSize.height * 0.15),
                            },
                            {
                                normalImage = "c_7.png",
                                text = TR("取消"),
                                fontSize = 26,
                                scale  = 0.9,
                                textColor = ColorList.ccBtnText,
                                outlineColor = ColorList.ccOutline,
                                anchorPoint = cc.p(0.5, 0.5),
                                clickAction = function()
                                    --注销对话框
                                    target:removeFromParent()
                                end,
                                position = cc.p(mBgSize.width * 0.3, mBgSize.height * 0.15),
                            },
                        }
                        for i, var in ipairs(buttons) do
                            local pButton = ui.newButton(var)
                            BgSprite:addChild(pButton)
                        end

                        --消耗
                        local useLable  = ui.newLabel({
                            text = TR("消耗"),
                            size = 24,
                            color = ColorList.ccBlack,
                            outlineColor = nil,
                            outlineSize = 0,
                        })
                        useLable:setPosition(cc.p( mBgSize.width * 0.18, mBgSize.height * 0.58))
                        useLable:setAnchorPoint(cc.p(0, 0.5))
                        BgSprite:addChild(useLable)

                        local count = NetworkResData:getGoodsCountByModelId(tonumber(material[2]))
                        local card = createCardNode({resourceTypeSub = material[1],  modelId = material[2], num = count, cardShowAttrs = {}})
                        card:setPosition(cc.p(mBgSize.width * 0.38, mBgSize.height * 0.58))
                        BgSprite:addChild(card)

                        --具体的数值
                        local battleValue = ui.newLabel({
                            text = string.format("{6c0101}X%d{000000}"..TR("或").."{%s}{6c0101}x%d", material[3], GetPlayerAttrImage(ResourcetypeSub.eDiamond) ,useTable.protectUseDiamond),
                            size = 24,
                            color = ColorList.ccBlack,
                            outlineColor = nil,
                            outlineSize = 0,
                        })
                        battleValue:setPosition(cc.p(mBgSize.width * 0.46, mBgSize.height * 0.58))
                        battleValue:setAnchorPoint(cc.p(0, 0.5))
                        BgSprite:addChild(battleValue)

                        --拥有
                        local useLable  = ui.newLabel({
                            text = TR("拥有"),
                            size = 24,
                            color = ColorList.ccBlack,
                            outlineColor = nil,
                            outlineSize = 0,
                        })
                        useLable:setPosition(cc.p( mBgSize.width * 0.18, mBgSize.height * 0.42))
                        useLable:setAnchorPoint(cc.p(0, 0.5))
                        BgSprite:addChild(useLable)

                        local card = createCardNode({resourceTypeSub = material[1],  modelId = material[2], num = count, cardShowAttrs = {}})
                        card:setPosition(cc.p(mBgSize.width * 0.38, mBgSize.height * 0.42))
                        BgSprite:addChild(card)

                        --具体的数值
                        local battleValue = ui.newLabel({
                            text = string.format("{6c0101}X%d", NetworkResData:getGoodsCountByModelId(tonumber(material[2]))),
                            size = 26,
                            color = ColorList.ccBlack,
                            outlineColor = nil,
                            outlineSize = 0,
                        })
                        battleValue:setPosition(cc.p(mBgSize.width * 0.46, mBgSize.height * 0.42))
                        battleValue:setAnchorPoint(cc.p(0, 0.5))
                        BgSprite:addChild(battleValue)

                        local  waringLable = ui.newLabel({
                            text = string.format(TR("单次可免战").."{6c0101}%d{000000}"..TR("小时,可叠加"),useTable.perProtectTime / 3600),
                            size = 24,
                            color = ColorList.ccBlack,
                            outlineColor = nil,
                            outlineSize = 0,
                        })
                        waringLable:setPosition(cc.p(mBgSize.width * 0.5, mBgSize.height * 0.85))
                        waringLable:setAnchorPoint(cc.p(0.5, 0.5))
                        BgSprite:addChild(waringLable)

                        local  tishiLable = ui.newLabel({
                            text = TR("免战期间内寻宝其他玩家将解除免战"),
                            size = 24,
                            color = ColorList.ccBlack,
                            outlineColor = nil,
                            outlineSize = 0,
                        })
                        tishiLable:setPosition(cc.p(mBgSize.width * 0.5, mBgSize.height * 0.78))
                        tishiLable:setAnchorPoint(cc.p(0.5, 0.5))
                        BgSprite:addChild(tishiLable)
                    end
                })
                tempLayer:setPosition(cc.p(0, 0))
                cc.Director:getInstance():getRunningScene():addChild(tempLayer)
            end,
            position = cc.p(220, 500),
        },
    }

    for i, var in ipairs(btInfo) do
        local pButton = ui.newButton(var)
        self.mParentSprite:addChild(pButton)
    end
end

function GrabTreasureScene:protectTime()
    self.mProtectTimeLable:setVisible(true)
    self.mProtectTimeLable:scheduleUpdateWithPriorityLua(function()
        self.STATTF:setString(string.format("{000000}"..TR("耐力:").."{6c0101,%s}%d/%d", _FONT_DEFAULT, NetworkResData:getPlayerInfo().STA, NetworkResData:getPlayerInfo().STAMaxNum))
        fitLabelWidth(self.STATTF, 190)
        local serverTime = NetworkResData:getCurrentTime()
        local time = self.mProtectTime - serverTime
        if time <= 0 then
            self.mProtectTimeLable:setVisible(false)
        else
            local h,m,s = getDateFromSeconds(time, true)
            self.mProtectTimeLable:setString(string.format(TR("免战剩余时间:").."%02d:%02d:%02d",h,m,s))
            fitLabelWidth(self.mProtectTimeLable, 350)
        end
    end, 0)

end

--[[
--免战网络请求
-- ]]
function GrabTreasureScene:requestLootProtect(typeID,target)
    self.mMianLayer = target
    LoadingWait:begin(self)
    HttpRequest("TreasureLootProtect","TreasureLootProtect", {typeID}, handler(self, self.responseProtectTime))

end

--请求免战时间网络函数(刚开始进入界面的时候调用)
function GrabTreasureScene:requestProtectTime()
    LoadingWait:begin(self)
    HttpRequest("TreasureLootProtect","GetTreasureLootProtectInfo", {}, handler(self, self.responseProtectTime))
end

function GrabTreasureScene:responseProtectTime(event)
    LoadingWait:ends()
    if event and event.Status == 0 then
        self.mProtectTime = event.Value.EndTime
        if self.protectTime then
            self:protectTime()
        end
        --刷新钻石
        self.bgLayer:refreshPlayerAttrs({ResourcetypeSub.eDiamond})
        if self.mMianLayer then
            self.mMianLayer:removeFromParent()
            self.mMianLayer = nil
        end
    end
end

--[[
-- 刷新界面
--]]
function GrabTreasureScene:refreshUi()
    --获取宝物碎片数据
    self:initData()
    if self.mBaseNode:getChildByTag(1) then
        if self.mCurTable == TableType.eBook  then
            self.mBaseNode:getChildByTag(1):refreshScroview(self.bookList)
        elseif self.mCurTable == TableType.eHorse then
            self.mBaseNode:getChildByTag(1):refreshScroview(self.horseList)
        end
    end

end

function GrabTreasureScene:getTime()
    return self.mProtectTime
end

-- =============================== 新手引导相关逻辑 ============================
--- 执行该页面当前的引导步骤
function GrabTreasureScene:executeGuide()
    local function createGuideLayer(eventId)
        if self.mGuideLayer then
            self.mGuideLayer:setGuideInfo({
                eventID = eventId,
                getCrystalRectCb = handler(self, self.getGuideCrystalRect),
                getClickRectCb = handler(self, self.getClickRect),
                nextStepCb = handler(self, self.nextStep),
            })
        else
            self.mGuideLayer = require("Guide.GuideLayer").new({
                eventID = eventId,
                getCrystalRectCb = handler(self, self.getGuideCrystalRect),
                getClickRectCb = handler(self, self.getClickRect),
                nextStepCb = handler(self, self.nextStep),
            })
            self.mGuideLayer:setPosition(cc.p(0, 0))
            self:addChild(self.mGuideLayer)
        end
    end

    local otherGuideId = GuideMng:getOtherGuideId()  -- 需要进行的非主引导
    if otherGuideId then
        local eventId = GuideMng:getGuideEventID(otherGuideId)
        if eventId == 181 -- 箭头指向宝物界面右上方的关闭按钮
                or eventId == 190 then -- 第二次进入夺宝页面 无箭头提示
            createGuideLayer(eventId)
            return
        end
    end

    -- 如果当前步骤没有在该页面内，则不需要引导页面对象了
    if self.mGuideLayer then
        self.mGuideLayer:removeFromParent()
        self.mGuideLayer = nil
    end
end

--- 获取引导的透明区域
--[[
-- 参数：
    eventId：事件ID
 ]]
function GrabTreasureScene:getGuideCrystalRect(eventId)
    if eventId == 181 then -- 箭头指向宝物界面右上方的关闭按钮
        return getControlWorldSpaceRect(self.bgLayer.mCloseButton)
    elseif eventId == 190 then -- 第二次进入夺宝页面 无箭头提示
        return cc.rect(0, 0, 0, 0)
    end

    return cc.rect(0, 0, 0, 0)
end

--- 获取引导的点击区域
--[[
-- 参数：
    eventId：事件ID
 ]]
function GrabTreasureScene:getClickRect(eventId)
    if eventId == 181 then -- 箭头指向宝物界面右上方的关闭按钮
        return getControlWorldSpaceRect(self.bgLayer.mCloseButton)
    elseif eventId == 190 then -- 第二次进入夺宝页面 无箭头提示
        return cc.rect(0, 0, 0, 0)
    end

    return cc.rect(0, 0, 0, 0)
end

--- 执行下一步引导
--[[
-- 参数：
    eventId：事件ID
 ]]
function GrabTreasureScene:nextStep(eventId, guideId)
    if eventId == 181 -- 箭头指向宝物界面右上方的关闭按钮
            or eventId == 190 then -- 第二次进入夺宝页面 无箭头提示
        local otherGuideId = guideId or GuideMng:getOtherGuideId()  -- 需要进行的非主引导
        GuideMng:addGuideOrdinal(otherGuideId)
    end

    self:executeGuide()
end


return GrabTreasureScene
