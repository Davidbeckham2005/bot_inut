--[[
    文件名: DafuWengScene.lua
    描述: 大富翁活动
    创建人: wangzhi
    创建时间: 2017.5.2
-- ]]

-- 右边背景大小
local rightBgSize = cc.size(880, 440)

local DafuWengScene = class("DafuWengScene", function()
    return ui.newScene("DafuWengScene")
end)

function DafuWengScene:ctor(params)
    self.mGoodsNodeList   = {}  -- 道具控件集合
    self.mBiankuang       = nil -- 边框精灵代表当前所在格子
    self.mLatticeID       = 1   -- 当前所在格子id
    self.mInfo            = {}  -- 页面信息
    self.mCircleInfo      = {}  -- 宝箱列表信息
    self.mChargeMoney     = 0   -- 充值金额
    self.mCircleNum       = -1  -- 当前圈数
    self.mLatticeRelation = {}  -- 奖励关系表

    local activityInfo       = NetworkResData:getTimedActivityOpenInfo(true, true)
    local activityMuduleId   = ModuleSub.eTheMillionaire
    self.mTheMillionaireInfo = activityInfo[activityMuduleId] and activityInfo[activityMuduleId][1]
    self.mActivityId         = self.mTheMillionaireInfo.ActivityId -- 活动id

    -- 创建控件
    self:setUI()

    -- 获取数据
    self:getData()
end

function DafuWengScene:setUI()
    -- 创建背景
    local layer = require("Common.ModalColorLayer").new({
        bgImage         = "ghfb_20.jpg",
        needDealMargin  = true,
        showPlayerAttrs = {ResourcetypeSub.eGold, ResourcetypeSub.eDiamond},
        onCloseCallback = function ( ... )
            game.replaceScene(require("Home.HomeScene").new())
        end
    })
    self:addChild(layer)

    layer.mBgSprite:setTexture("xshd_37.jpg")
    layer.mBgSprite:setTextureRect(cc.rect(0, 120, 1136, 640))

    self.mBgLayer  = layer
    self.mNodeRoot = layer.mBgSprite
    self.mBgSize   = layer.mBgSize

    -- 顶部标题
    local titleBgFrame = ui.newScale9Sprite("xshd_35.png")
    titleBgFrame:setContentSize(cc.size(self.mBgSize.width, 60))
    titleBgFrame:setPosition(cc.p(self.mBgSize.width / 2, self.mBgSize.height * 0.95))
    self.mNodeRoot:addChild(titleBgFrame)

    -- 标题文字
    local titleLabel = ui.newLabel{
        text        = TR("大富豪"),
        x           = self.mBgSize.width * 0.45,
        y           = titleBgPosY,
        font        = _FONT_PANGWA,
        size        = 30,
        color       = ColorList.ccGold,
        needOutLine = true,
    }
    titleLabel:setPosition(cc.p(self.mBgSize.width / 2, self.mBgSize.height * 0.95))
    self.mNodeRoot:addChild(titleLabel)

    -- 调整顶部数字位置
    for _, v in pairs(self.mBgLayer.mPlayerAttrNodes) do
        v.sprite:setPositionY(self.mBgSize.height * 0.95)
    end

    -- 充值按钮
    local chargeBtn = ui.newButton({
        normalImage     = "sy_99.png",
        position        = cc.p(self.mBgSize.width * 0.75, self.mBgSize.height * 0.84),
        textureResType  = ccui.TextureResType.plistType,
        texturePlist    = "homeNaviBtn.plist",
        clickAction     = function()
            game.replaceScene(require("Store.RechargeScene").new(), "CCTransitionShrinkGrow", 0.2);
        end
    })
    self.mNodeRoot:addChild(chargeBtn)

    -- 规则按钮
    local helpBtn = ui.newButton({
        normalImage = "zh_4.png",
        position    = cc.p(self.mBgSize.width * 0.85, self.mBgSize.height * 0.84),
        clickAction = function()
            require("Data.Rule")
            ui.showRole(RuleDescription.eDaFuWeng)
        end
    })
    self.mNodeRoot:addChild(helpBtn)

    -- 活动时间
    self.mTimeLabel = ui.newLabel({
        text        = "",
        size        = 24,
        font        = _FONT_PANGWA,
        anchorPoint = cc.p(0, 0.5),
        needOutLine = true
    })
    self.mTimeLabel:setPosition(cc.p(self.mBgSize.width * 0.25, self.mBgSize.height * 0.84 + 15))
    self.mNodeRoot:addChild(self.mTimeLabel)

    -- 剩余时间
    self.mRemainTimeLabel = ui.newLabel({
        text        = string.format(TR("{7rdj_20.png}{FBFE00}剩余时间:{00FF00}%s"), ""),
        size        = 24,
        font        = _FONT_PANGWA,
        anchorPoint = cc.p(0, 0.5),
        needOutLine = true
    })
    self.mRemainTimeLabel:setPosition(cc.p(self.mBgSize.width * 0.25, self.mBgSize.height * 0.84 - 20))
    self.mNodeRoot:addChild(self.mRemainTimeLabel)

    -- 底部背景
    local bottomBgFrame = ui.newScale9Sprite("xshd_35.png")
    bottomBgFrame:setContentSize(cc.size(self.mBgSize.width, 40))
    bottomBgFrame:setPosition(cc.p(self.mBgSize.width / 2, self.mBgSize.height * 0.03))
    self.mNodeRoot:addChild(bottomBgFrame)

    -- 完成圈数
    self.mBottomLabel_1 = ui.newLabel({
        text        = "",
        x           = self.mBgSize.width * 0.15,
        y           = 20,
        size        = 24,
        font        = _FONT_PANGWA,
        needOutLine = true
        })
    bottomBgFrame:addChild(self.mBottomLabel_1)

    -- 已投掷:
    self.mBottomLabel_2 = ui.newLabel({
        text        = "",
        x           = self.mBgSize.width * 0.35,
        y           = 20,
        size        = 24,
        font        = _FONT_PANGWA,
        needOutLine = true
        })
    bottomBgFrame:addChild(self.mBottomLabel_2)

    -- 已充值:
    self.mBottomLabel_3 = ui.newLabel({
        text        = "",
        x           = self.mBgSize.width * 0.55,
        y           = 20,
        size        = 24,
        font        = _FONT_PANGWA,
        needOutLine = true
        })
    bottomBgFrame:addChild(self.mBottomLabel_3)

    -- 拥有骰子X
    self.mBottomLabel_4 = ui.newLabel({
        text        = "",
        x           = self.mBgSize.width * 0.75,
        y           = 20,
        size        = 24,
        font        = _FONT_PANGWA,
        needOutLine = true
        })
    bottomBgFrame:addChild(self.mBottomLabel_4)

    -- 右边的框框
    self.mRightBgSprite = cc.Scale9Sprite:create("bb_3.png")
    self.mRightBgSprite:setPreferredSize(rightBgSize)
    self.mRightBgSprite:setPosition(cc.p(self.mBgSize.width - rightBgSize.width / 2 - 18, rightBgSize.height / 2 + 50))
    self.mRightBgSprite:setOpacity(100)
    self.mNodeRoot:addChild(self.mRightBgSprite)

    -- 右边框里的字
    local label = ui.newLabel({
        text        = string.format(TR("每充值%d元即可获得一张投掷票"), 6),
        size        = 24,
        font        = _FONT_PANGWA,
        color       = ColorList.ccGold,
        needOutLine = true,
        anchorPoint = cc.p(0, 0.5),
    })
    label:setPosition(cc.p(rightBgSize.width  * 0.32, rightBgSize.height * 0.9))
    self.mRightBgSprite:addChild(label)

    -- 空的骰子框
    local kongSprite = ui.newSprite("dfw_9.png")
    kongSprite:setPosition(cc.p(rightBgSize.width * 0.9, rightBgSize.height * 0.92))
    kongSprite:setVisible(false)
    self.mRightBgSprite:addChild(kongSprite, 10)

    -- 右边框上的投掷按钮
    self.mTouZiBtn = ui.newButton({
        normalImage = "dfw_2.png",
        scale       = 0.85,
        position    = cc.p(rightBgSize.width * 0.78, rightBgSize.height * 0.92),
        clickAction = function(obj)
            -- 请求投掷
            self:requestDice(1)
        end
    })
    self.mRightBgSprite:addChild(self.mTouZiBtn, 5)

     -- 右边框上的投掷按钮
    self.mTouZiBtnTen = ui.newButton({
        normalImage = "dfw_10.png",
        scale       = 0.85,
        position    = cc.p(rightBgSize.width * 0.93, rightBgSize.height * 0.92),
        clickAction = function(obj)
            -- 请求投掷
            self:requestDice(10)
        end
    })
    self.mRightBgSprite:addChild(self.mTouZiBtnTen, 5)
end

function DafuWengScene:createCellMap( ... )
    local appearDir     = {3,3,3,2,3,3,3,3,3,3,3,2,2,2,1,1,4,1,1,1,1,2,1,1,1,4,4,4,4}
    local defaultOffset = cc.p(90, 90)
    
    local function calcCellPointOffset( dir )
        local tempOffset = cc.p(0, 0)
        if dir == 1 then
            tempOffset = cc.p(-defaultOffset.x, 0)
        elseif dir == 2 then
            tempOffset = cc.p(0, -defaultOffset.y)
        elseif dir == 3 then
            tempOffset = cc.p(defaultOffset.x, 0)
        elseif dir == 4 then
            tempOffset = cc.p(0, defaultOffset.y)
        end
        return tempOffset
    end

    -- 计算下整个Map的大小
    local MapSize = cc.size(0, 0)
    for i, v in ipairs(appearDir) do
        if v == 3 then
            MapSize.width = MapSize.width + defaultOffset.x
        elseif v == 2 then
            MapSize.height = MapSize.height + defaultOffset.y
        end
    end

    -- 装载cell的layout
    local tempMapLayout = ccui.Layout:create()
    tempMapLayout:setAnchorPoint(cc.p(0.5, 0.5))
    tempMapLayout:setContentSize(MapSize)
    tempMapLayout:setScale(0)
    tempMapLayout:setPosition(cc.p(self.mBgSize.width - rightBgSize.width / 2 - 18, rightBgSize.height / 2 + 50))
    self.mNodeRoot:addChild(tempMapLayout, 50)

    -- 坐标开始位置
    local tempPoint    = cc.p(-defaultOffset.x * 0.5, MapSize.height - defaultOffset.y * 0.5)
    for i, v in ipairs(MillionaireModel.items) do
        local tempCell = nil
        if v.latticeID == 1 then
            tempCell = ui.newSprite(v.latticePic .. ".png")
        else
            local rewardStr  = ""
            local rewardList = {}
    
            -- 组装字符串
            for k, item in ipairs(self.mLatticeRelation) do
                if item.ID == v.latticeRewardID then
                    rewardStr = rewardStr.."||"..item.Reward
                end
            end
    
            -- 去掉开头的下划线  ||
            rewardStr  = string.sub(rewardStr, 3)
            rewardList = AnalysisStrResList(rewardStr)

            tempCell = ui.newButton({
                normalImage = v.latticePic..".png",
                clickAction = function ( ... )
                    self:showMaybeGet({rewardList = rewardList})
                end
            })
        end

        tempPoint = cc.pAdd(tempPoint, calcCellPointOffset(appearDir[i]))
        tempCell:setPosition(tempPoint)
        tempMapLayout:addChild(tempCell)

        tempCell.latticeID = v.latticeID
        table.insert(self.mGoodsNodeList, tempCell)
    end

    local tempX, tempY = self.mGoodsNodeList[1]:getPosition()
    -- 当前格子id
    self.mBiankuang = ui.newSprite("c_34.png")
    self.mBiankuang:setPosition(cc.p(tempX, tempY))
    tempMapLayout:addChild(self.mBiankuang, 1)

    tempMapLayout:runAction(cc.Spawn:create(
            cc.RotateTo:create(0.5, 1080),
            cc.ScaleTo:create(0.5, 0.95)
        ))
end

-- n=移动到格子id 
-- noAction=true 不要动画
-- resourceList 奖励列表
function DafuWengScene:moveAction(params)
    local maxlatticeID  = MillionaireModel.items_count
    local gotolatticeID = params.n
    local stepList      = params.stepList
    local noAction      = params.noAction == true
    local resourceList  = params.resourceList
    local posList       = {}

    -- 获取位置
    if not stepList then
        for tempId = 1, gotolatticeID, 1 do
            local tempNode = self.mGoodsNodeList[tempId]
            local x, y = tempNode:getPosition()
            table.insert(posList, cc.p(x, y))
        end
    else
        for _, tempId in pairs(stepList) do
            local tempNode = self.mGoodsNodeList[tempId]
            local x, y = tempNode:getPosition()
            table.insert(posList, cc.p(x, y))
        end
    end

    self.mLatticeID = gotolatticeID
    if noAction then
        self.mBiankuang:setPosition(posList[#posList])
    else
        local tempIdx = 1
        schedule(self.mBiankuang, function()
            if posList[tempIdx] then
                self.mBiankuang:setPosition(posList[tempIdx])
            else
                self.mBiankuang:stopAllActions()

                ShowRewardGoods(resourceList)
                -- 骰子按钮
                self.mTouZiBtnTen:setEnabled(true)
                self.mTouZiBtn:setEnabled(true)
            end
            tempIdx = tempIdx + 1
        end, 0.2)
    end
end

-- 创建骰子的动画
function DafuWengScene:showDiceAction( latticeID, callback )
    -- 骰子图片集合1,2,3,4,5,6
    local dicePic =  {"dfw_3.png", "dfw_4.png", "dfw_5.png", "dfw_6.png","dfw_7.png", "dfw_8.png"}

    local tempLayoutLayer = ccui.Layout:create()
    tempLayoutLayer:setContentSize(self.mBgSize)
    tempLayoutLayer:setTouchEnabled(true)
    tempLayoutLayer:setBackGroundColorType(ccui.LayoutBackGroundColorType.solid)
    tempLayoutLayer:setBackGroundColor(cc.c3b(0, 0, 0))
    tempLayoutLayer:setOpacity(150)
    self.mNodeRoot:addChild(tempLayoutLayer, 50)

    -- 最终骰子数
    local diceNum = 0
    if latticeID > self.mLatticeID then
        diceNum = latticeID - self.mLatticeID
    else
        diceNum = MillionaireModel.items_count - self.mLatticeID + latticeID
    end

    -- 获取一组互不相同的随机数
    local tempList = require("Common.MqMath").createGroupRandom(6, true)
    table.insert(tempList, diceNum)

    local tempIdx = 1
    local tempDiceSprite = ui.newSprite(dicePic[tempList[tempIdx]])
    tempDiceSprite:setPosition(cc.p(self.mBgSize.width * 0.6, self.mBgSize.height * 0.45))
    tempDiceSprite:setScale(2)
    tempLayoutLayer:addChild(tempDiceSprite)

    local delay = 0.25
    schedule(tempDiceSprite, function ( ... )
        if tempList[tempIdx + 1] then
            tempIdx = tempIdx + 1

            tempDiceSprite:setTexture(dicePic[tempList[tempIdx]])
        else
            tempDiceSprite:stopAllActions()
            tempDiceSprite:runAction(cc.Sequence:create(
                cc.ScaleTo:create(0.1, 2.5),
                cc.ScaleTo:create(0.1, 2),
                cc.ScaleTo:create(0.1, 2.5),
                cc.ScaleTo:create(0.1, 2),
                cc.DelayTime:create(1),
                cc.CallFunc:create(function ( ... )
                    tempLayoutLayer:removeFromParent()
                    local _ = callback and callback()
                end)))
        end
    end, delay)
end

-- 一些时间设置
function DafuWengScene:setTimeLabels()
    local theMillionaireInfo = self.mTheMillionaireInfo  -- 大富翁限时活动信息
    local info       = self.mInfo                        -- 活动信息
    local cirInfo    = self.mCircleInfo                  -- 圈数奖励信息
    local curNow     = NetworkResData:getCurrentTime()
    local rawEnd     = tonumber(theMillionaireInfo.EndDate) or (curNow + 7 * 86400)
    local rawStart   = tonumber(theMillionaireInfo.StartDate) or math.max(0, rawEnd - 7 * 86400)
    local remainTime = rawEnd - curNow                                               -- 剩余时间
    local startDate  = os.date("*t", rawStart)                                       -- 开始日期
    local endDate    = os.date("*t", rawEnd)                                         -- 结束日期
    local timeString = string.format(TR("%d/%d-%d/%d"), startDate.month, startDate.day, endDate.month, endDate.day)

    self.mRemainTimeLabel:setString(string.format(TR("{7rdj_20.png}{FBFE00}剩余时间:{00FF00}%s"), formatTime(remainTime)))
    self.mTimeLabel:setString(string.format(TR("{7rdj_20.png}{FBFE00}活动时间:{00FF00}%s"), timeString))

    schedule(self.mRemainTimeLabel, function (obj)
        local remainTime = (theMillionaireInfo.EndDate or 0) - NetworkResData:getCurrentTime()  -- 剩余时间
        if remainTime <= 0 then
            self.mRemainTimeLabel:setString(string.format(TR("{7rdj_20.png}{FBFE00}剩余时间:{00FF00}%s"), formatTime(0)))
            self.mRemainTimeLabel:stopAllActions()
            return
        end
        self.mRemainTimeLabel:setString(string.format(TR("{7rdj_20.png}{FBFE00}剩余时间:{00FF00}%s"), formatTime(remainTime)))
    end, 1.0)
end

-- 刷新
function DafuWengScene:refreshScene()
    local info = self.mInfo -- 活动信息
    local resource   = AnalysisStrResList(MillionaireConfig.items[1].goodID)
    local tokenCount = NetworkResData:getGoodsCountByModelId(resource[1].modelId)
    local goodsName  = GetResourceName(resource[1].resourcetypeSub, resource[1].modelId)

    self.mBottomLabel_1:setString(string.format(TR("已完成:%d圈"), info.CircleNum))
    self.mBottomLabel_2:setString(string.format(TR("已投掷次数:%d次"), info.DiceNum))
    self.mBottomLabel_3:setString(string.format(TR("已充值:%.f元"), self.mChargeMoney))
    self.mBottomLabel_4:setString(string.format(TR("拥有%s:%d"), goodsName, tokenCount))

    -- 圈数改变 刷新圈数列表
    if self.mCircleNum ~= info.CircleNum then
        self:reloadCirReListView()
        self.mCircleNum = info.CircleNum
    end
end

function DafuWengScene:reloadCirReListView()
    local info     = self.mInfo       -- 活动信息
    local cirInfo  = self.mCircleInfo -- 圈数奖励信息
    local darwList = string.split(info.Reward, ",") -- 已经领取列表

    local listSize = cc.size(210, 510)
    local cellSize = cc.size(listSize.width, 90)

    -- 圈数奖励列表
    if self.mCirReListView then
        self.mCirReListView:removeAllItems()
    else
        self.mCirReListView = ccui.ListView:create()
        self.mCirReListView:setBounceEnabled(true)
        self.mCirReListView:setContentSize(listSize)
        self.mCirReListView:setPosition(cc.p(20, 50))
        self.mNodeRoot:addChild(self.mCirReListView)
    end
    
    for k, v in ipairs(cirInfo) do
        local pic    = {"c_262.png", "c_263.png"}
        local haveDarw = false
        local rewardList = AnalysisStrResList(v.Reward)
        local btnText = ""

        local lvItem = ccui.Layout:create()
        lvItem:setContentSize(cellSize)

        local tempSprite = ui.newScale9Sprite("xshd_2.png")
        tempSprite:setPreferredSize(cellSize)
        tempSprite:setPosition(cc.p(cellSize.width / 2, cellSize.height * 0.4))
        lvItem:addChild(tempSprite)

        local circleNumLabel = ui.newLabel({
            text        = string.format(TR("%d圈"), v.CircleNum),
            x           = cellSize.width * 0.75,
            y           = cellSize.height * 0.4,
            size        = 28,
            needOutLine = true,
            font        = _FONT_PANGWA,
        })
        lvItem:addChild(circleNumLabel)

        if v.CircleNum < 5 then
            pic = {"c_258.png", "c_259.png"}
        elseif v.CircleNum >= 5 and v.CircleNum < 20 then
            pic = {"c_260.png", "c_261.png"}
        end

        for k, ids in ipairs(darwList) do
            if v.CircleNum == tonumber(ids) then
                haveDarw = true
            end
        end

        local tempBtn = ui.newButton({
            normalImage = haveDarw and pic[2] or pic[1],
            position    = cc.p(cellSize.width * 0.25, cellSize.height * 0.6),
            scale       = 0.85,
            clickAction = function()
                -- 展示宝箱奖励
                self:showReward({
                    rewardList  = rewardList,
                    title       = TR("宝箱奖励"),
                    contentText = TR("宝箱包含以下奖励:"),
                    btntext     = btnText,
                    circleNum   = v.CircleNum
                })
            end
            })
        lvItem:addChild(tempBtn)

        -- 按钮上的小红点
        if not haveDarw and info.CircleNum >= v.CircleNum then
            local btnSize = ui.getImageSize("c_258.png")
            local pot     = ui.createBubble({
                hintStr   = "",
                needFlash = true,
            })

            pot:setPosition(cc.p(btnSize.width / 2 - 30, btnSize.height / 2 - 30))
            tempBtn:getExtendNode2():addChild(pot)
        end

        self.mCirReListView:pushBackCustomItem(lvItem)
    end
end

-- 展示宝箱奖励
function DafuWengScene:showReward(params)
    local layer  = require("Common.ModalColorLayer").new({
        title         = params.title or TR("宝箱奖励"),
        bgImage       = "c_43.png",
    })

    local bgSize      = layer.mBgSize
    local bgSprite    = layer.mBgSprite
    local contentText = params.contentText or TR("宝箱包含以下奖励:")
    local rewardList  = params.rewardList or {}
    local info        = self.mInfo       -- 活动信息
    local cirInfo     = self.mCircleInfo -- 圈数奖励信息
    local darwList    = string.split(info.Reward, ",") -- 已经领取列表
    local circleNum   = params.circleNum
    local haveDarw    = false

    self:addChild(layer)

    -- 展示奖励列表
    local tempCount = #rewardList
    if tempCount < 5 then
        local starPosY = bgSize.height * 0.45
        local startPosX = bgSize.width / 2 - (tempCount - 1) / 2 * 120
        for index, item in pairs(rewardList) do
            local tempRow = math.floor((index - 1) / 4)-- 所在行
            local tempCol = math.mod(index - 1, 4)-- 所在列
            local tempPosX = startPosX + tempCol * 120
            local tempPosY = starPosY - tempRow * 120

            local tempCard = require("Common.CardNode").new()
            tempCard:setCardData({
                resourceTypeSub = item.resourcetypeSub, 
                num             = item.count,
                modelId         = item.modelId,
                cardShowAttrs   = {CardShowAttr.eBorder, CardShowAttr.eName, CardShowAttr.eNum}
            })
            tempCard:setPosition(cc.p(tempPosX, tempPosY))
            bgSprite:addChild(tempCard)
        end
    else
        local tempListView = ccui.ListView:create()
        tempListView:setContentSize(cc.size(bgSize.width * 0.8, 180))
        tempListView:setPosition(cc.p(bgSize.width * 0.097, bgSize.height * 0.3))
        tempListView:setDirection(ccui.ScrollViewDir.horizontal)
        tempListView:setTouchEnabled(true)
        tempListView:setBounceEnabled(true)
        bgSprite:addChild(tempListView)

        for index, item in pairs(rewardList) do
            local cellSize = cc.size(120, 180)
            local cell = ccui.Layout:create()
            cell:setContentSize(cellSize)

            local tempCard = require("Common.CardNode").new()
            tempCard:setCardData({
                resourceTypeSub = item.resourcetypeSub, 
                num             = item.count,
                modelId         = item.modelId,
                cardShowAttrs   = {CardShowAttr.eBorder, CardShowAttr.eName, CardShowAttr.eNum}
            })
            local tempSize = tempCard:getContentSize()
            tempCard:setPosition(cc.p(tempSize.width / 2, 90))
            cell:addChild(tempCard)
            tempListView:pushBackCustomItem(cell)
        end
    end

    -- 描述
    local lableText = ui.newLabel{
        text        = contentText,
        size        = 24,
        color       = ColorList.ccBlack,
        --font        = _FONT_PANGWA,
    }
    lableText:setPosition(cc.p(bgSize.width / 2, bgSize.height * 0.7))
    bgSprite:addChild(lableText)

    for k, ids in ipairs(darwList) do
        if circleNum == tonumber(ids) then
            haveDarw = true
        end
    end

    -- 弹窗的按钮
    if haveDarw then
        btnText = TR("已领取")
    else
        if info.CircleNum < circleNum then
            btnText = TR("确定")
            btnfunc = function(obj) layer:removeFromParent() end
        else
            btnText = TR("领取")
            btnfunc = function(obj) 
                self:requestCirReward(circleNum) 
                layer:removeFromParent()
            end
        end
    end

    -- 自定义按钮
    local tbtn = ui.newButton({
        normalImage = "c_76.png",
        text        = btnText,
        clickAction = btnfunc,
        })
    tbtn:setEnabled(not haveDarw)
    tbtn:setPosition(cc.p(bgSize.width / 2, bgSize.height * 0.2))
    bgSprite:addChild(tbtn)
end

-- 展示可能获得的
function DafuWengScene:showMaybeGet(params)
    local layer  = require("Common.ModalColorLayer").new({
        title         = TR("概率获得"),
        bgImage       = "c_43.png",
    })
    local bgSize      = layer.mBgSize
    local bgSprite    = layer.mBgSprite
    local rewardList  = params.rewardList or {}

    self:addChild(layer)

    -- 展示奖励列表
    local tempCount = #rewardList
    if tempCount < 5 then
        local starPosY = bgSize.height * 0.45
        local startPosX = bgSize.width / 2 - (tempCount - 1) / 2 * 120
        for index, item in pairs(rewardList) do
            local tempRow = math.floor((index - 1) / 4)-- 所在行
            local tempCol = math.mod(index - 1, 4)-- 所在列
            local tempPosX = startPosX + tempCol * 120
            local tempPosY = starPosY - tempRow * 120

            local tempCard = require("Common.CardNode").new()
            tempCard:setCardData({
                resourceTypeSub = item.resourcetypeSub, 
                num             = item.count,
                modelId         = item.modelId,
                cardShowAttrs   = {CardShowAttr.eBorder, CardShowAttr.eName, CardShowAttr.eNum}
            })
            tempCard:setPosition(cc.p(tempPosX, tempPosY))
            bgSprite:addChild(tempCard)
        end
    else
        local tempListView = ccui.ListView:create()
        tempListView:setContentSize(cc.size(bgSize.width * 0.8, 180))
        tempListView:setPosition(cc.p(bgSize.width * 0.097, bgSize.height * 0.3))
        tempListView:setDirection(ccui.ScrollViewDir.horizontal)
        tempListView:setTouchEnabled(true)
        tempListView:setBounceEnabled(true)
        bgSprite:addChild(tempListView)

        for index, item in pairs(rewardList) do
            local cellSize = cc.size(120, 180)
            local cell = ccui.Layout:create()
            cell:setContentSize(cellSize)

            local tempCard = require("Common.CardNode").new()
            tempCard:setCardData({
                resourceTypeSub = item.resourcetypeSub, 
                num             = item.count,
                modelId         = item.modelId,
                cardShowAttrs   = {CardShowAttr.eBorder, CardShowAttr.eName, CardShowAttr.eNum}
            })
            local tempSize = tempCard:getContentSize()
            tempCard:setPosition(cc.p(tempSize.width / 2, 90))
            cell:addChild(tempCard)
            tempListView:pushBackCustomItem(cell)
        end
    end

    -- 描述
    local lableText = ui.newLabel{
        text    = TR("概率获得以下道具："),
        size    = 24,
        color   = ColorList.ccBlack,
    }
    lableText:setPosition(cc.p(bgSize.width / 2, bgSize.height * 0.7))
    bgSprite:addChild(lableText)

    -- 自定义按钮
    local tbtn = ui.newButton({
        normalImage = "c_76.png",
        text        = TR("确 定"),
        clickAction = function(obj) layer:removeFromParent() end,
        })
    tbtn:setPosition(cc.p(bgSize.width / 2, bgSize.height * 0.2))
    bgSprite:addChild(tbtn)
end

--------------------------网络相关--------------------------------------
function DafuWengScene:getData()
    LoadingWait:begin(self)
    HttpRequest("TimedMillionaire", "GetInfo", {self.mActivityId}, function(retVal)
        LoadingWait:ends()
        if tolua.isnull(self) then return end
        if retVal then
            if retVal.Status == 0 and retVal.Value then
                self.mInfo            = retVal.Value.Info or {}
                self.mLatticeRelation = retVal.Value.LatticeRelation or {}
                self.mChargeMoney     = retVal.Value.ChargeMoney or 0
                self.mCircleInfo      = retVal.Value.CircleRelation or {}
                local currentId       = tonumber(self.mInfo.LatticeNum) or 1

                -- 创建图
                self:createCellMap()
                self:setTimeLabels()
                self:refreshScene()
                self:moveAction({n = currentId, noAction = true})
            else
            end
        else
            print("[error] no response")
        end
    end)
end

function DafuWengScene:requestDice(count)
    if self.mDiceBusy then return end
    local tempCount = math.min(count, GetResourceCount(1605, 16050103))
    if tempCount <= 0  then
        ui.showFlashView({text = TR("你的投掷次数不足哦!")})
        return
    end

    -- 屏蔽摇骰子的事件
    self.mDiceBusy = true
    self.mTouZiBtn:setEnabled(false)
    self.mTouZiBtnTen:setEnabled(false)

    LoadingWait:begin(self)
    HttpRequest("TimedMillionaire", "Dice", {self.mActivityId, tempCount}, function(retVal)
        LoadingWait:ends()
        if tolua.isnull(self) then return end
        self.mDiceBusy = false
        if retVal and retVal.Status == 0 and retVal.Value then
            local currLatticeId = tonumber(self.mInfo and self.mInfo.LatticeNum) or 1
            local stepList = {}
            for _, v in ipairs(retVal.Value.Step or {}) do
                if currLatticeId > v then
                    for tempId = currLatticeId + 1, MillionaireModel.items_count do
                        table.insert(stepList, tempId)
                    end
                    currLatticeId = 0
                end

                for tempId = currLatticeId + 1, v do
                    table.insert(stepList, tempId)
                end
                currLatticeId = v
            end
            self.mInfo = retVal.Value.Info or self.mInfo or {}
            -- 刷线下货币
            self.mBgLayer:refreshPlayerAttrs()
            if tempCount > 1 then
                self:refreshScene()
                self:moveAction({
                        stepList     = stepList,
                        n            = self.mInfo.LatticeNum, 
                        resourceList = retVal.Value.BaseGetGameResourceList, 
                    })
            else
                -- 骰子动画后 播放移动棋盘动画
                self:showDiceAction(self.mInfo.LatticeNum, function ( ... )
                    if tolua.isnull(self) then return end
                    self:refreshScene()
                    self:moveAction({
                        stepList     = stepList,
                        n            = self.mInfo.LatticeNum, 
                        resourceList = retVal.Value.BaseGetGameResourceList, 
                    })
                end)
            end
        else
            if self.mTouZiBtn and not tolua.isnull(self.mTouZiBtn) then self.mTouZiBtn:setEnabled(true) end
            if self.mTouZiBtnTen and not tolua.isnull(self.mTouZiBtnTen) then self.mTouZiBtnTen:setEnabled(true) end
            print("[error] no response")
        end
    end)
end

function DafuWengScene:requestCirReward(id)
    if self.mCirRewardBusy then return end
    self.mCirRewardBusy = true
    LoadingWait:begin(self)
    HttpRequest("TimedMillionaire", "Reward", {self.mActivityId, id}, function(retVal)
        LoadingWait:ends()
        if tolua.isnull(self) then return end
        self.mCirRewardBusy = false
        if retVal then
            if retVal.Status == 0 and retVal.Value then
                if retVal.Value.BaseGetGameResourceList then
                    ShowRewardGoods(retVal.Value.BaseGetGameResourceList)
                end

                self.mInfo = retVal.Value.Info or self.mInfo
                self:reloadCirReListView()

                self.mBgLayer:refreshPlayerAttrs()
            else
            end
        else
            print("[error] no response")
        end
    end)
end

return DafuWengScene