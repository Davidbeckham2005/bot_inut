--[[
-- 文件名：TimedSmashEggLayer.lua
-- 描述：砸金蛋
-- 创建人：yuechunlin
-- 创建时间：2016.03.02
--]]

local TimedSmashEggLayer = class("TimedSmashEggLayer", function(params)
    --return cc.Node:create()
    return require("Common.Ctrl").newNode()
end)

function TimedSmashEggLayer:ctor(params)
    self.params = params
    self.sender = params.parent
    self.activityId = params.enumId

    self.mData = {}
    self.mSmashPropsModel = 16050061  -- 砸金蛋道具Id

    self.mBgSize = self:getContentSize()
    self:createUI(params)

    -- 检查有没有获取过砸蛋记录
    if not self.mData.TimedSmashingRecord then
        self:requestSmashingRecord()
    else
        self:refreshRecordPlayer()
    end
    -- 检查有没有获取过配置信息
    if not self.mData.RewardList then
        self:requestRewardList()
    end
end

function TimedSmashEggLayer:createUI(params)
    -- 小圆点
    local timeSpot = ui.newSprite("jchd_4.png")
    timeSpot:align(display.LEFT_CENTER, 30, params.size.height - 30)
    self:addChild(timeSpot)

    -- 活动结束倒计时标题
    local timeLabel = ui.newLabel({
        text        = TR("活动倒计时："),
        needOutLine = true,
        font        = _FONT_PANGWA,
        size        = 25,
        color       = ColorList.ccGold,
    })
    timeLabel:align(display.LEFT_CENTER, 54, params.size.height - 30)
    self:addChild(timeLabel)

    -- 黑色底图
    local timeSprite = ui.newScale9Sprite("jchd_5.png")
    timeSprite:setContentSize(cc.size(215, 36))
    timeSprite:align(display.LEFT_CENTER, 215, params.size.height - 30)
    self:addChild(timeSprite)

    -- 具体的倒计时间
    local timeValue = ui.newLabel({
        text  = "00:00:00",
        font  = _FONT_PANGWA,
        color = cc.c3b(90, 230, 230),
        size  = 25,
    })
    timeValue:align(display.LEFT_BOTTOM, 14, 3)
    timeSprite:addChild(timeValue)
    schedule(timeValue, function() 
        if not self.mData.RewardList then
            return
        end

        local time = self.mData.RewardList.EndDate - NetworkResData:getCurrentTime()
        local d,h,m,s = getDateFromSeconds(time, false)

        local resultStr = tostring(d)..TR("天")..(h > 9 and tostring(h) or "0"..tostring(h))..":"
        resultStr = resultStr..(m > 9 and tostring(m) or "0"..tostring(m))..":"
        resultStr = resultStr..(s > 9 and tostring(s) or "0"..tostring(s))
        --timeValue:setString(string.format("%d%s%2d:%2d:%2d",d,TR("天"),h,m,s))
        timeValue:setString(resultStr)
    end, 1.0)

    -- 充值按钮
    local rechargeBtn = ui.newButton({
        normalImage = "c_77.png",
        text        = TR("立即充值"),
        clickAction = function()
            self.params.rechargeHandler()
        end
    })
    rechargeBtn:setPosition(params.size.width - 120, params.size.height - 25)
    self:addChild(rechargeBtn)

    -- 拥有
    --local tempLabel = ui.newLabel({
        --text = TR("拥有:"),      
    --})
    --tempLabel:setPosition(485, 190)
    --self:addChild(tempLabel)

    local leftBgSprite = ui.newSprite("xshd_74.png")
    leftBgSprite:setAnchorPoint(cc.p(0,0))
    leftBgSprite:setPosition(cc.p(0,20)) 
    self:addChild(leftBgSprite)

    --砸蛋道具数量显示
    local smashCard = createCardNode({
            resourceTypeSub = ResourcetypeSub.eFunctionProps,
            modelId = self.mSmashPropsModel,
            num = NetworkResData:getGoodsCountByModelId(self.mSmashPropsModel),
            cardShowAttrs = {CardShowAttr.eBorder, CardShowAttr.eName, CardShowAttr.eNum},
            isTouch = true
        })
    smashCard:setScale(0.7)
    smashCard:setPosition(490, 190)
    leftBgSprite:addChild(smashCard)

    -- 砸一次按钮
    local smashOneBtn = ui.newButton({
        text = TR("砸1次"),
        fontSize = 20,
        normalImage = "xshd_73.png",
        fixedSize = true,
        titlePosRateX = 0.68,
        titlePosRateY = 0.42,
        clickAction = function()
            local tempCount = NetworkResData:getGoodsCountByModelId(self.mSmashPropsModel)
            if tempCount == 0 then
                local tempModel = GoodsModel.items[self.mSmashPropsModel]
                local tempStr = string.format(TR("没有%s了"), tempModel and tempModel.name or TR("金锤"))
                ui.showFlashView({text = tempStr})
                return
            end

            self:requestSmashingEggs(1)
        end
    })
    smashOneBtn:setPosition(80, 320)
    leftBgSprite:addChild(smashOneBtn)

    -- 砸一次隐藏按钮,用于点击金蛋也能砸蛋
    local smashOneExBtn = ui.newButton({
        normalImage = "xshd_76.png",
        fixedSize = true,
        clickAction = function()
            local tempCount = NetworkResData:getGoodsCountByModelId(self.mSmashPropsModel)
            if tempCount == 0 then
                local tempModel = GoodsModel.items[self.mSmashPropsModel]
                local tempStr = string.format(TR("没有%s了"), tempModel and tempModel.name or TR("金锤"))
                ui.showFlashView({text = tempStr})
                return
            end
            self:requestSmashingEggs(1)
        end
    })
    smashOneExBtn:setPosition(280, 260)
    smashOneExBtn:setOpacity(0)
    leftBgSprite:addChild(smashOneExBtn)

    -- 砸n次按钮
    local smashMultiBtn = ui.newButton({
        text = TR("砸100次"),
        fontSize = 20,
        normalImage = "xshd_72.png",
        fixedSize = true,
        titlePosRateX = 0.68,
        titlePosRateY = 0.42,
        clickAction = function()
            local tempCount = NetworkResData:getGoodsCountByModelId(self.mSmashPropsModel)
            if tempCount == 0 then
                local tempModel = GoodsModel.items[self.mSmashPropsModel]
                local tempStr = string.format(TR("没有%s了"), tempModel and tempModel.name or TR("金锤"))
                ui.showFlashView({text = tempStr})
                return
            end

            self:requestSmashingEggs(tempCount > 100 and 100 or tempCount)
        end
    })
    smashMultiBtn:setPosition(80, 250)
    leftBgSprite:addChild(smashMultiBtn)

    -- 金蛋状态
    self.mEggSprite = ui.newSprite("xshd_76.png")
    self.mEggSprite:setPosition(280, 260)
    leftBgSprite:addChild(self.mEggSprite)

    -- 砸蛋道具数量改变后事件处理
    local function smashPropsChange()
        local tempCount = NetworkResData:getGoodsCountByModelId(self.mSmashPropsModel)
        -- 改变砸金蛋道具
        smashCard:setGoods({GoodsModelId = self.mSmashPropsModel, Num = tempCount}, {CardShowAttr.eBorder, CardShowAttr.eNum})
        -- 砸n次按钮
        smashMultiBtn:setTitleText(string.format(TR("砸%d次"), tempCount < 10 and 10 or tempCount > 100 and 100 or tempCount))
    end

    Notification:registerAutoObserver(self.mEggSprite, function()
        smashPropsChange()
    end, {EventsName.ePropRedDotPrefix .. tostring(self.mSmashPropsModel)})

    smashPropsChange()

    -- 列表标题
    local listTitleLabel = ui.newLabel({
        text = TR("概率掉落"),    
        size = 20,
        font = _FONT_PANGWA,
        needOutLine = true,
        --color = cc.c3b(0xD3, 0x40, 0x0C),    
    })
    listTitleLabel:setPosition(75, 143)
    leftBgSprite:addChild(listTitleLabel)

    -- 创建概率掉落奖励预览列表
    self:createListView()

    -- 创建开奖记录列表
    self.mRecordList = self:createRecordPlayer(cc.size(245, 255))
    self.mRecordList:setPosition(550, 20)
    self:addChild(self.mRecordList)
end

-- 创建奖励预览列表
function TimedSmashEggLayer:createListView()
    self.mListView = ccui.ListView:create()
    self.mListView:setDirection(ccui.ScrollViewDir.horizontal)
    self.mListView:setBounceEnabled(true)
    self.mListView:setContentSize(cc.size(485, 120))
    self.mListView:setPosition(20, 35)
    self:addChild(self.mListView,10)

    self:refreshListView()
end

-- 重新刷新列表数据显示
function TimedSmashEggLayer:refreshListView()
    self.mListView:removeAllItems()
    if not self.mData.RewardList then
        return
    end

    for _, item in ipairs(self.mData.RewardList.TimedSmashingReward or {}) do
        local tempList = AnalysisStrResList(item.OutResource or "")
        if #tempList > 0 then
            local lvItem = ccui.Layout:create()
            lvItem:setContentSize(cc.size(120, 100))
            self.mListView:pushBackCustomItem(lvItem)
            local tempCard = createCardNode({
                resourceTypeSub = tempList[1].resourcetypeSub,
                modelId = tempList[1].modelId,
                num = tempList[1].count,
                cardShowAttrs = {CardShowAttr.eBorder, CardShowAttr.eName, CardShowAttr.eNum},
                isTouch = true
            })
            tempCard:setPosition(60, 70)
            lvItem:setScale(0.9)
            lvItem:addChild(tempCard)
        end
    end
end

-- 创建获奖记录列表
function TimedSmashEggLayer:createRecordPlayer(viewSize)
    local retNode = cc.Node:create()
    retNode:setContentSize(viewSize)

    -- 背景图
    local bgSprite = cc.Scale9Sprite:create("xshd_33.png")
    bgSprite:setPreferredSize(cc.size(275,405))
    bgSprite:setAnchorPoint(cc.p(0, 0))
    bgSprite:setPosition(cc.p(0, 0))
    retNode:addChild(bgSprite)

    -- 获奖记录
    local rewardRecordLabel = ui.newLabel({
            text = TR("获奖记录"),
            size = 28,
            color = ColorList.ccGold,
            --font = _FONT_PANGWA,
            needOutLine = true,
        })
    rewardRecordLabel:setPosition(cc.p(136,375))
    bgSprite:addChild(rewardRecordLabel,10)

    -- 箭头
    local arrowSprite = ui.newSprite("c_29.png")
    arrowSprite:setRotation(90)
    arrowSprite:setPosition(cc.p(136,75))
    retNode:addChild(arrowSprite,10)
    
    -- 裁剪视图
    local tempSprite = cc.Scale9Sprite:create("c_1.png")
    tempSprite:setPreferredSize(viewSize)
    tempSprite:setAnchorPoint(cc.p(0, 0))
    tempSprite:setPosition(cc.p(0, 0))
    local clippNode = cc.ClippingNode:create(tempSprite)
    clippNode:setPosition(cc.p(20,80))
    retNode:addChild(clippNode,1)

    -- 单挑记录的显示尺寸
    local oneRecordHeight = 50
    -- 可显示最大数量
    local maxViewCount = math.ceil(viewSize.height / oneRecordHeight)
    -- 所有记录列表
    local allRecordNode = {}

    -- 添加一条显示记录
    function retNode:addRecord(oneItemInfo)
        local oldCount = #allRecordNode

        local tempNode = cc.Node:create()
        tempNode:setContentSize(cc.size(viewSize.width, oneRecordHeight))
        tempNode:setPosition(0, viewSize.height - (oldCount + 1) * oneRecordHeight)
        clippNode:addChild(tempNode)
        table.insert(allRecordNode, tempNode)

        -- 描述
        local tempLabel = ui.newLabel({
            text = string.format(TR("%s{FFDC51}获得:"), oneItemInfo.Name),
            align = ui.TEXT_ALIGN_LEFT,
            size = 18,
        })
        tempLabel:setAnchorPoint(cc.p(0, 0.5))
        tempLabel:setPosition(0, oneRecordHeight / 2)
        tempNode:addChild(tempLabel)

        -- 获得的物品
        local startPosX = tempLabel:getContentSize().width + 40
        local tempList = AnalysisStrResList(oneItemInfo.Reward)
        for index, item in pairs(tempList) do
            local tempCard = createCardNode({
                resourceTypeSub = item.resourcetypeSub,
                modelId = item.modelId,
                num = item.count,
                cardShowAttrs = {CardShowAttr.eBorder, CardShowAttr.eName, CardShowAttr.eNum},
            })
            tempCard:setScale(0.4)
            tempCard:setPosition(startPosX + (index - 1) * oneRecordHeight, oneRecordHeight / 2)
            tempNode:addChild(tempCard)
        end
    end 

    -- 清空显示记录
    function retNode:clearRecord()
        clippNode:removeAllChildren()
        allRecordNode = {}
    end

    -- 播放记录事件触发器
    schedule(retNode, function()
        local recordCount = #allRecordNode
        if recordCount > maxViewCount then
            for index, node in ipairs(allRecordNode) do
                node:stopAllActions()
                node:setPosition(0, viewSize.height - index * oneRecordHeight)
                local actionArray = {
                    cc.MoveBy:create(0.5, cc.p(0, oneRecordHeight)),
                    cc.CallFunc:create(function()
                        if index == 1 then
                            table.remove(allRecordNode, 1)
                            table.insert(allRecordNode, node)
                            node:setPosition(0, viewSize.height - recordCount * oneRecordHeight)
                        end
                    end)
                }
                node:runAction(cc.Sequence:create(actionArray))
            end
        end
    end, 1.0)  -- 时间间隔不能小于每个条目执行action的时间

    return retNode
end

-- 刷新获奖记录列表
function TimedSmashEggLayer:refreshRecordPlayer()
    self.mRecordList:clearRecord()
    for _, item in ipairs(self.mData.TimedSmashingRecord or {}) do
        self.mRecordList:addRecord(item)
    end
end

-- ==================== 网络相关 ==============================
-- 请求砸金蛋记录信息
--[[
-- 服务器返回数据为：
    SmashingRecordInfo: 砸金蛋记录
    {
        Type：奖励类型
        PlayerId：玩家ID
        Name: 玩家名
        Reward: 获得奖励
    }
]]
function TimedSmashEggLayer:requestSmashingRecord()
    HttpRequest("TimedSmashingeggsInfo", "GetSmashingRecord", {}, function(retVal)
        if retVal and retVal.Status == 0 then
            self.mData.TimedSmashingRecord = retVal.Value and retVal.Value.TimedSmashingRecord or {}
            self:refreshRecordPlayer()
        end
    end)
end

-- 获取砸蛋奖励配置信息
function TimedSmashEggLayer:requestRewardList()
    HttpRequest("TimedSmashingeggsInfo", "GetRewardList", {}, function(retVal)
        if retVal and retVal.Status == 0 then
            self.mData.RewardList = retVal.Value
            self:refreshListView()
        end
    end)
end

-- 砸蛋 数据请求
--[[
-- 参数
    count: 砸蛋次数
]]
function TimedSmashEggLayer:requestSmashingEggs(count)
    local function  showRewardList( val )
        ShowRewardGoods(val)
        --[[if table.nums(val) > 0 then
            local messageBoxLayer = require("Common.MessageBoxLayer").new({
                bgImage         = "c_43.png",
                closeBtnImage   = "c_15.png",
                title           = TR("奖励"),
                middleBtnTitle  = TR("确定"),
            })
            self.params.parent:addChild(messageBoxLayer)
            messageBoxLayer:showGetGameResoureList(val)
        end]]
    end

    if self.mShowEffect then
        return
    end

    self.mShowEffect = true
    LoadingWait:begin(self)
    HttpRequest("TimedSmashingeggsInfo", "SmashingEggs", {count}, function(retVal)
        LoadingWait:ends()
        if tolua.isnull(self) then return end
        if retVal and retVal.Status == 0 then
            --if self.mShowEffect then
            --    showRewardList(retVal.Value.BaseGetGameResourceList)
            --else
                self.mShowEffect = true
                if self.mEggSprite and not tolua.isnull(self.mEggSprite) then
                    self.mEggSprite:setVisible(false)
                end
                local effect = ui.newEffect({
                    parent = self,
                    effectName = "effect_ui_zajingdan",
                    animation = "zajingdan",
                    position = cc.p(280, 170),
                    loop = false,
                    completeListener = function()
                        if tolua.isnull(self) then return end
                        self.mShowEffect = false
                        if self.mEggSprite and not tolua.isnull(self.mEggSprite) then
                            self.mEggSprite:setVisible(true)
                        end
                        showRewardList(retVal.Value and retVal.Value.BaseGetGameResourceList or {})
                    end,
                    endRelease = true,
                })
            --end
        else
            self.mShowEffect = false
        end
    end)
end

return TimedSmashEggLayer
