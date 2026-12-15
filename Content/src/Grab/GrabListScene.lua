--[[
    文件名：GrabListScene.lua
	描述：掠夺列表面。
	创建人：huangtaos
	创建时间：2014.04.03
-- ]]
require("Config.StaConfig")
local CELLSIZE = 6 --每页显示的个数
local GrabListScene = class("GrabListScene", function()
	return ui.newScene("GrabListScene")
end)

local PercentEnum = {
    TR("极高几率"),
    TR("较高几率"),
    TR("一般几率"),
    TR("较低几率"),
    TR("极低几率")
}

local  grabData = { }

--方法
--抢夺列表创建
local createTableUi
--[[
--treasureModelId为宝物ID
--treasureDebrisModelId为宝物碎片ID
--time免战倒计时时间
--callBackFunc:关闭回调函数
-- ]]
function GrabListScene:ctor(treasureModelId, treasureDebrisModelId, time, callBackFunc)
    self.mTreasureModelId = treasureModelId
    self.mTreasureDebrisModelId = treasureDebrisModelId
    self.time = time
    self.isProtect = true
    self.mCallBackFunc = callBackFunc

    grabData.buttonFunc =  handler(self, self.requestCapture)
    grabData.httpCallFunc = handler(self, self.responseCapture)
    grabData.callBackFunc = self.mCallBackFunc
    grabData.treasureDebrisId= treasureDebrisModelId
    grabData.treasureId = treasureModelId


    self:scheduleUpdateWithPriorityLua(function()
        if self.STATTF then
            self.STATTF:setString(string.format("{000000}"..TR("耐力:").."{6c0101,%s}%d/%d", _FONT_DEFAULT, NetworkResData:getPlayerInfo().STA, NetworkResData:getPlayerInfo().STAMaxNum))
        end
        if self.bgLayer then
            self.bgLayer:refreshPlayerAttrs({ResourcetypeSub.eDiamond})
        end
        local serverTime = NetworkResData:getCurrentTime()
        local time = self.time - serverTime
        if time <= 0 then
            self.isProtect = false
        end
    end, 0)
    --背景图
    self.bgLayer = require("Common.CommonBgLayer").new({
            title = "db_1.png",
            closeBtnImage = "c_15.png",
            useBgAsParent = true,
            showPlayerAttrs = {ResourcetypeSub.eDiamond, ResourcetypeSub.eGold},
    		returnAction=function()
                if self.mCallBackFunc then
                    self.mCallBackFunc()
                end
    		end})
    self:addChild(self.bgLayer)

    self.mParentSprite = self.bgLayer:getBackgroundSprite()
    self.mTeamNum = 0
    self.mNetCount = 0
    --抢夺列表
    self.mGrabListInfo  = {}


end

function GrabListScene:responseCapture(event)
end

function GrabListScene:init()
    self:createStaticBg(self.mParentSprite)
end

function GrabListScene:onEnterTransitionFinish()
    if not self.mIsFirst then
        self:init()
    end
    --获取抢夺列表
    self:requestTargetList()
end

function GrabListScene:createStaticBg(target)

    self.mIsFirst = true
    self.mBg = cc.Sprite:create("db_7.jpg")
    self.mBg:setPosition(cc.p(CONFIG_SCREEN_WIDTH  * 0.5, 110))
    self.mBg:setAnchorPoint(cc.p(0.5, 0))
    target:addChild(self.mBg)


    self.mBgSize  = self.mParentSprite:getContentSize()

    local originX, originY = 480, 10
    originX = originX - self.mBgSize.width / 2

    --更换按钮
   local button = {
        {
            normalImage   = "c_7.png",
            text = TR("换一批"),
            fontSize = 28,
            textColor = ColorList.ccWhite,
            outlineColor = ColorList.ccOutline,
            anchorPoint = cc.p(0.5, 0),
            clickAction = function()
                self:requestTargetList()
            end,
            position = cc.p(originX + self.mBgSize.width * 0.95, originY + self.mBgSize.height * 0.02),
        },
    }

    for i, var in ipairs(button) do
        local pButton = ui.newButton(var)
        target:addChild(pButton)
    end


    --耐力STA
    self.STATTF = ui.newLabel({
        text = string.format("{000000}"..TR("耐力:").."{6c0101,%s}%d/%d", _FONT_DEFAULT, NetworkResData:getPlayerInfo().STA, NetworkResData:getPlayerInfo().STAMaxNum),
        size = 30,
    })
    self.STATTF:setPosition(cc.p(originX + self.mBgSize.width * 0.4, originY + self.mBgSize.height * 0.05))
    self.STATTF:setAnchorPoint(cc.p(0, 0.5))
    target:addChild(self.STATTF)
    --消耗
    self.usedTTF = ui.newLabel({
        text = string.format("{000000}"..TR("寻宝消耗:").."{6c0101}%d", StaConfig.items[1].perUseNum),
        font = _FONT_DEFAULT,
        size = 30,
    })
    self.usedTTF:setPosition(cc.p(originX + self.mBgSize.width * 0.65, originY + self.mBgSize.height * 0.05))
    self.usedTTF:setAnchorPoint(cc.p(0, 0.5))
    target:addChild(self.usedTTF)
    --战斗力
    self.mAP = ui.newLabel({
        text = string.format("{000000}"..TR("我的战力:").."{6c0101}%d", NetworkResData:getPlayerInfo().FAP),
        font = _FONT_DEFAULT,
        size = 30,
    })
    self.mAP:setPosition(cc.p(originX + self.mBgSize.width * 0.15, originY + self.mBgSize.height * 0.05))
    self.mAP:setAnchorPoint(cc.p(0, 0.5))
    target:addChild(self.mAP)


end

function GrabListScene:createList()
    if self.mListNode then
        self.mListNode:removeAllChildren()
    else
        self.mListNode = cc.Node:create()
        self.mParentSprite:addChild(self.mListNode)
    end

    --- 掠夺按钮列表，用于新手引导
    self.mGrobBtnList = {}
    if self.mGrabListInfo  then
        for i = 1, #self.mGrabListInfo do
            local node = self:createCellNode(self.mGrabListInfo[i])
            self.mListNode:addChild(node)
            node:setPosition(80 + (i + 1) % 2 * 500, 420 - math.floor((i - 1) / 2) * 150)
        end
    end

    -- 执行该页面当前的新手引导
    self:executeGuide()
end


function GrabListScene:createCellNode(itemInfo)

    local node = cc.Node:create()

    local bgSize = cc.size(500, 150)

    local heroCard = require("Common.CardNode").new({isBigCard = false, isTouchEnabled = false})
    heroCard:setHero({Id = itemInfo.HeroModelId, HeroModelId = itemInfo.HeroModelId},{CardShowAttr.eBorder,CardShowAttr.eRank},nil,nil,nil,itemInfo.PVPInterLv)
    heroCard:setPosition(cc.p(bgSize.width * 0.1, bgSize.height * 0.5))
    node:addChild(heroCard)

    --抢夺按钮
    local button = ui.newButton({
        normalImage   = "c_7.png",
        text = TR("寻宝"),
        fontSize = 28,
        textColor = ColorList.ccWhite,
        outlineColor = ColorList.ccOutline,
        anchorPoint = cc.p(0.5, 0.5),
        clickAction = function()
            --判断当前耐力是否足够
            if StaConfig.items[1].perUseNum > NetworkResData:getPlayerInfo().STA then
                showStaOrVitNotEnough(ResourcetypeSub.eSTA)
                return
            end
            --背包是否已满的判断
            if checkBagSpace() == false then
                return
            end
            --被抢夺人的信息
            self.enemyInfor = itemInfo
            grabData.infor = itemInfo

            if itemInfo.IsRobot ==1 then
                self:requestCapture()
                return
            end
            if self.isProtect then
                local messageBox = require("Common.MessageBoxLayer").new({
                    bgImage = "c_43.png",
                    title = TR("寻宝"),
                    closeBtnImage = "c_15.png",
                    leftBtnTitle = TR("取消"),
                    rightBtnTitle = TR("确定"),
                    content = TR("你处于免战状态，寻宝玩家将清除所有免战时间，确定要寻宝吗？"),
                    rightBtnCallback =function(target)
                        target:removeFromParent()
                        self:requestCapture()
                    end
                })
                self:addChild(messageBox)
            else
                self:requestCapture()
            end
        end,
        position = cc.p(bgSize.width * 0.75, bgSize.height * 0.2),
    })
    node:addChild(button)
    table.insert(self.mGrobBtnList, button)
    --- 添加到掠夺按钮列表中，用于新手引导

    --抢夺10次

    local grabTenbutton = ui.newButton({
        normalImage   = "c_151.png",
        text = TR("寻宝10次"),
        fontSize = 28,
        textColor = ColorList.ccWhite,
        outlineColor = ColorList.ccOutline,
        anchorPoint = cc.p(0.5, 0.5),
        clickAction = function()

            local isOpen, retInfo = NetworkResData:modulePlayerIsOpen(ModuleSub.eChallengeGrabForCount)
            if not isOpen then
                ui.showFlashView({parent = self, text = retInfo.openMessage,})
                return
            end

        --判断当前耐力是否足够
            if StaConfig.items[1].perUseNum > NetworkResData:getPlayerInfo().STA then
                showStaOrVitNotEnough(ResourcetypeSub.eSTA)
                return
            end
            --背包是否已满的判断
            if checkBagSpace() == false then
                return
            end

            self.enemyInfor = itemInfo

            self:requestTenCapture()

        end,
        position = cc.p(bgSize.width * 0.75, bgSize.height * 0.65),
    })
    node:addChild(grabTenbutton)

    --------------
    local eventId
    local otherGuideId = GuideMng:getOtherGuideId()
    if otherGuideId then
        eventId = GuideMng:getGuideEventID(otherGuideId)  -- 需要进行的非主引导
    end
    if itemInfo.IsRobot ~= 1 or eventId == 179 then
        grabTenbutton:setVisible(false)
        button:setPositionY(bgSize.height * 0.45)
    else
        button:setVisible(false)
        grabTenbutton:setPositionY(bgSize.height * 0.45)
    end


    local colorList = {ColorList.ccWhite, ColorList.ccGreen, ColorList.ccBlue, ColorList.ccPurple, ColorList.ccGold }
    local nameLable  = ui.newLabel({
        text = itemInfo.Name,
        font = _FONT_DEFAULT,
        size = 24,
        needShadow = true,
    })
    nameLable:setPosition(cc.p(bgSize.width * 0.22, bgSize.height * 0.7))
    nameLable:setAnchorPoint(cc.p(0, 0.5))
    nameLable:setColor(colorList[QualityModel.items[HeroModel.items[itemInfo.HeroModelId].quality].colorLV])
    if itemInfo.IsRobot == 1 then
        nameLable:setColor(ColorList.ccGreen)
    end
    node:addChild(nameLable)


    --资质
    local qualityLable = ui.newLabel({
        text = TR("等级:"),
        font = _FONT_DEFAULT,
        size = 24,
        needShadow = true,
    })
    qualityLable:setPosition(cc.p(bgSize.width * 0.22, bgSize.height * 0.5))
    qualityLable:setColor(ColorList.ccWhite)
    qualityLable:setAnchorPoint(cc.p(0, 0.5))
    node:addChild(qualityLable)

    local quality = ui.createLabelWithBg(
        {
            bgFilename = "dz_4.png",   -- 背景图片的文件名
            labelStr = string.format("%d", itemInfo.Lv),       -- 需要显示的字符串
            fontSize = 24,              -- 字体大小(可选参数), 默认为24
            fontName = __FONT_DEFAULT,     -- 显示文字的字体(可选参数), 默认为_FONT_DEFAULT
            labelWidth = 100,           --  显示label的宽度(可选参数)，默认为背景图的宽度
            color = cc.c3b(0xf5,0xc5,0x35),  --  label显示的颜色(可选参数)， 默认为 display.COLOR_WHITE
            alignType = ui.TEXT_ALIGN_LEFT,    --  label X 方向与背景图的对齐方式(可选参数)，默认为左对齐(ui.TEXT_ALIGN_LEFT)
            offsetRate = 0.1,   --  如果offset为nil，那么偏移为bgWidth * offsetRate，(可选参数)
            needShadow = true,
        }
    )
    quality:setAnchorPoint(cc.p(0, 0.5))
    quality:setPosition(cc.p(bgSize.width * 0.35, bgSize.height * 0.5))
    node:addChild(quality)

    --等级
    local lvLable = ui.newLabel({
        text = TR("战力:"),
        font = _FONT_DEFAULT,
        size = 24,
        needShadow = true,
    })
    lvLable:setPosition(cc.p(bgSize.width * 0.22, bgSize.height * 0.3))
    lvLable:setColor(ColorList.ccWhite)
    lvLable:setAnchorPoint(cc.p(0, 0.5))
    node:addChild(lvLable)

    local lv = ui.createLabelWithBg(
        {
            bgFilename = "dz_4.png",   -- 背景图片的文件名
            labelStr = NumberToBigUnit(itemInfo.FAP),       -- 需要显示的字符串
            fontSize = 24,              -- 字体大小(可选参数), 默认为24
            fontName = __FONT_DEFAULT,     -- 显示文字的字体(可选参数), 默认为_FONT_DEFAULT
            labelWidth = 200,           --  显示label的宽度(可选参数)，默认为背景图的宽度
            color = cc.c3b(0xf5,0xc5,0x35),  --  label显示的颜色(可选参数)， 默认为 display.COLOR_WHITE
            alignType = ui.TEXT_ALIGN_LEFT,    --  label X 方向与背景图的对齐方式(可选参数)，默认为左对齐(ui.TEXT_ALIGN_LEFT)
            offsetRate = 0.1,   --  如果offset为nil，那么偏移为bgWidth * offsetRate，(可选参数)
            needShadow = true,
        }
    )
    lv:setAnchorPoint(cc.p(0, 0.5))
    lv:setPosition(cc.p(bgSize.width * 0.35, bgSize.height * 0.3))
    node:addChild(lv)

    --几率
    local colorList = {ColorList.ccWhite, ColorList.ccWhite, ColorList.ccGreen, ColorList.ccBlue, ColorList.ccPurple}
    local percentLable = ui.newLabel({
        text = PercentEnum[itemInfo.LootProEnum],
        font = _FONT_DEFAULT,
        size = 22,
        needShadow  = true ,
    })
    percentLable:setPosition(cc.p(bgSize.width * 0.35, bgSize.height * 0.12))
    percentLable:setColor(colorList[#PercentEnum - itemInfo.LootProEnum + 1])
    node:addChild(percentLable)

    local isOpen, retInfo = NetworkResData:modulePlayerIsOpen(ModuleSub.eChallengeGrabForCount)
    if not isOpen then
        grabTenbutton:setVisible(false)
        button:setPositionY(bgSize.height * 0.5)
        button:setVisible(true)
        percentLable:setPosition(cc.p(bgSize.width * 0.75, bgSize.height * 0.2))

    end

--    --工会
--    if itemInfo.Guild and itemInfo.Guild ~= "" then
--        local lm = ui.newLabel({
--            text = "公会："..itemInfo.Guild,
--            font = _FONT_DEFAULT,
--            size = 24,
--            needShadow = true,
--            color = ColorList.ccGold
--        })
--        lm :setPosition(cc.p(bgSize.width * 0.75, bgSize.height * 0.75))
--        lm :setColor(colorList[itemInfo.LootProEnum])
--        node:addChild(lm )
--    end


    --横线
    local lineSprite = cc.Sprite:create("c_40.png")
    lineSprite:setPosition(cc.p(bgSize.width * 0.45, - bgSize.height * 0.05))
    lineSprite:setScaleX(2)
    node:addChild(lineSprite)

    return node

end

--获取抢夺列表
function GrabListScene:requestTargetList()
    LoadingWait:begin(self)
    HttpRequest("TreasureLoot","TreasureDebrisTargetList", {self.mTreasureModelId, self.mTreasureDebrisModelId}, handler(self, self.responseTargetList))
end

function GrabListScene:responseTargetList(event)
    LoadingWait:ends()
    if event and event.Status == 0 then
        self.mGrabListInfo = event.Value.TreasureLootTeamInfo
--        local grabList = { }
--        local count = math.ceil(#event.Value.TreasureLootTeamInfo / CELLSIZE) --(每页显示6个)
--        for i = 1, count do
--            local list = {}
--            local current = i<count and CELLSIZE or (#event.Value.TreasureLootTeamInfo - (i - 1) * CELLSIZE)
--            for j = 1, current do
--                table.insert(list, event.Value.TreasureLootTeamInfo[CELLSIZE * (i - 1) + j])
--            end
--            table.insert(self.mGrabListInfo, list)
--        end
        self:createList()
    end
end

--抢夺网络接口
function GrabListScene:requestCapture(target)


    grabData.target = target
    LoadingWait:begin(target or cc.Director:getInstance():getRunningScene())
    HttpRequest("TreasureLoot","TreasureLoot", {grabData.infor.LootPlayerId, grabData.treasureId, grabData.treasureDebrisId}, grabData.httpCallFunc)
end

function GrabListScene:responseCapture(event)
    LoadingWait:ends()
    if event and event.Status == 0 then
        if event.Value.IfTargetCanLoot == 0 then
            ui.showFlashView({parent = cc.Director:getInstance():getRunningScene(), text = TR("该玩家碎片已经被寻宝！")})
            return
        end

        if not (event.Value and event.Value.FightInfo) then
            ui.showFlashView({parent = cc.Director:getInstance():getRunningScene(), text = TR("Không thể tải dữ liệu chiến đấu!")})
            return
        end

        if grabData.target and not tolua.isnull(grabData.target) then
            grabData.target:removeFromParent()
            grabData.target = nil
        end

        --- 新手引导逻辑
        local needSkipGuider = false
        local otherGuideId = GuideMng:getOtherGuideId()
        if otherGuideId then
            local eventId = GuideMng:getGuideEventID(otherGuideId)  -- 需要进行的非主引导
            if eventId == 179 then -- 箭头指向第一个对手后方的“抢夺”按钮。
                needSkipGuider = true
                self:nextStep(eventId, otherGuideId)
            end
        end
        --- 新手引导逻辑结束

        local scene = cc.Director:getInstance():getRunningScene()

        if not tolua.isnull(scene) then
            scene:removeAllChildren()
        end

        if event.Value and event.Value.FightInfo then
            local display = getBattleDisplayInfo(BattleType.eGrab)
            --display.skip.display = event.Value.FightInfo.IsWinFight ~= 0
            require("ComBattle.BattleEntry"):startBattle({
                data = event.Value.FightInfo,
                skip = display.skip,
                tuoguan = display.tuoguan,
                skill = display.skill,
                --display = getBattleDisplayInfo(BattleType.eGrab),
                --nameLeft = NetworkResData:getPlayerInfo().PlayerName,
                --nameRight =	grabData.infor.Name,
                mapId = ConfigFunc:getBattleNodeBgList(),
                --fastSkip = ,
                --skipGuider = needSkipGuider,
                callback = function(result)
--                    -- 前后端计算战斗不一致时，提交服务器计算的的战斗数据到错误信息中
--                    local serverRes, clientRes = event.Value.FightInfo.IsWinFight ~= 0, result.result
--                    print("serverFightRes, clientFightRes:", serverRes, clientRes)
--                    if serverRes and not clientRes or not serverRes and clientRes then
--                        local encodeData = json.encode(event.Value.FightInfo)
--                        LocalData:addDebugData(encodeData, DebugInfoLv.lv1)
--                    end

                    local blanceLayer = require("Grab.FightBalanceLayer").new({
                        type = BattleType.eGrab,
                        enemyName = grabData.infor.Name,
                        enemyFap = grabData.infor.FAP,
                        enemyId = grabData.infor.LootPlayerId,
                        fightValue = event.Value,
                        buttonFunc = grabData.buttonFunc,
                        callBackFunc = grabData.callBackFunc,
                        debrisModelId = grabData.treasureDebrisId
                    })
                    cc.Director:getInstance():getRunningScene():addChild(blanceLayer, 256)
                    --升级判断
                    NetworkResData:showUpdateLayer(function()
                        --是否开启新手引导的判断
                        if not GuideMng:checkModuleJump() then
                            TimedTask:checkForNotice()
                        end
                    end)
                end})
        end
    end
end

--抢夺10次的网络接口
function GrabListScene:requestTenCapture()
    local count = math.floor(NetworkResData:getPlayerInfo().STA / StaConfig.items[1].perUseNum)
    if NetworkResData:getPlayerInfo().STA / StaConfig.items[1].perUseNum > 10 then
        count = 10
    end
    LoadingWait:begin(target or cc.Director:getInstance():getRunningScene())
    HttpRequest("TreasureLoot","TreasureLootForCount", {self.enemyInfor.LootPlayerId, self.mTreasureModelId, self.mTreasureDebrisModelId, count}, handler(self, self.responseTenCapture))
end

function GrabListScene:responseTenCapture(event)
    LoadingWait:ends()
    if event and event.Status == 0 then
        local tenlayer = require("Grab.GrabTenLayer").new({reward = event.Value, treasureDebris = self.mTreasureDebrisModelId, onClose = self.mCallBackFunc})
        cc.Director:getInstance():getRunningScene():addChild(tenlayer)

        --升级判断
        NetworkResData:showUpdateLayer(function()
            --是否开启新手引导的判断
            if not GuideMng:checkModuleJump() then
                TimedTask:checkForNotice()
            end
        end)
    end
end

-- =============================== 新手引导相关逻辑 ============================
--- 执行该页面当前的引导步骤
function GrabListScene:executeGuide()
    local function createGuideLayer(parent, eventId)
        if self.mGuideLayer then
            self.mGuideLayer:removeFromParent()
            self.mGuideLayer = nil
        end
        self.mGuideLayer = require("Guide.GuideLayer").new({
            eventID = eventId,
            getCrystalRectCb = handler(self, self.getGuideCrystalRect),
            getClickRectCb = handler(self, self.getClickRect),
            nextStepCb = handler(self, self.nextStep),
        })
        self.mGuideLayer:setPosition(cc.p(0, 0))
        parent:addChild(self.mGuideLayer)
    end

    local otherGuideId = GuideMng:getOtherGuideId()  -- 需要进行的非主引导
    if otherGuideId then
        local eventId = GuideMng:getGuideEventID(otherGuideId)
        if eventId == 179 then -- 箭头指向第一个对手后方的“抢夺”按钮。
            createGuideLayer(self, eventId)
            return
        elseif self.mVictoryLayer then
            if eventId == 1790 then
                GuideMng:addGuideOrdinal(otherGuideId)
                eventId = 1791
            end
            if eventId == 1791 -- 箭头指向翻牌界面中的第一张牌
                    or eventId == 1792 then-- 箭头指向翻牌界面中的确定按钮
                createGuideLayer(self.mVictoryLayer, eventId)
                return
            end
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
function GrabListScene:getGuideCrystalRect(eventId)
    if eventId == 179 then -- 箭头指向第一个对手后方的“抢夺”按钮。
        if self.mGrobBtnList and #self.mGrobBtnList > 0 then
            return getControlWorldSpaceRect(self.mGrobBtnList[#self.mGrobBtnList])
        end
    elseif eventId == 1791 then -- 箭头指向翻牌界面中的第一张牌
        if self.mCardButtonList and #self.mCardButtonList > 0 then
            return getControlWorldSpaceRect(self.mCardButtonList[#self.mCardButtonList])
        end
    elseif eventId == 1792 then -- 箭头指向翻牌界面中的确定按钮
        return getControlWorldSpaceRect(self.mOkBtn)
    end

    return cc.rect(0, 0, 0, 0)
end

--- 获取引导的点击区域
--[[
-- 参数：
    eventId：事件ID
 ]]
function GrabListScene:getClickRect(eventId)
    if eventId == 179 then -- 箭头指向第一个对手后方的“抢夺”按钮。
        if self.mGrobBtnList and #self.mGrobBtnList > 0 then
            return getControlWorldSpaceRect(self.mGrobBtnList[#self.mGrobBtnList])
        end
    elseif eventId == 1791 then -- 箭头指向翻牌界面中的第一张牌
        if self.mCardButtonList and #self.mCardButtonList > 0 then
            return getControlWorldSpaceRect(self.mCardButtonList[#self.mCardButtonList])
        end
    elseif eventId == 1792 then -- 箭头指向翻牌界面中的确定按钮
        return getControlWorldSpaceRect(self.mOkBtn)
    end

    return cc.rect(0, 0, 0, 0)
end

--- 执行下一步引导
--[[
-- 参数：
    eventId：事件ID
 ]]
function GrabListScene:nextStep(eventId, guideId)
    if eventId == 179 -- 箭头指向第一个对手后方的“抢夺”按钮。
            or eventId == 1791 -- 箭头指向翻牌界面中的第一张牌
            or eventId == 1792 then-- 箭头指向翻牌界面中的确定按钮
        local otherGuideId = guideId or GuideMng:getOtherGuideId()  -- 需要进行的非主引导
        GuideMng:addGuideOrdinal(otherGuideId)
    end

    self:executeGuide()
end


return GrabListScene
