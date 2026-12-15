--[[
    文件名：RewardCenterLayer
	描述：领奖中心页面
	创建人：liaoyuangang
	创建时间：2014.06.19
-- ]]

--[[
-- 参数
    onCloseCallback: 关闭该窗体时通知调用者的回调函数
--]]
local RewardCenterLayer = class("RewardCenterLayer", function()
    return CCLayerExtend.extend(require("Common.ModalColorLayer").new({
--        color4B = cc.c4b(0, 0, 0, 180),
        bgImage = "c_36.png",
        title = TR("领奖中心"),
        closeBtnImage = "c_15.png",
        onCloseCallback = function(self)
            if self.onCloseCallback then
                self.onCloseCallback(self)
            else
                self:removeFromParent()
            end
        end
    }))
end)

--
local shareTextureCache = cc.Director:getInstance():getTextureCache()

--[[
-- 参数
    onCloseCallback: 关闭该窗体时通知调用者的回调函数
--]]
function RewardCenterLayer:ctor(onCloseCallback)
    self.onCloseCallback = onCloseCallback  -- 关闭该窗体时通知调用者的回调函数
  
    if self.mTitleLabel then
        --
        local tempSprite = cc.Sprite:create("c_20.png")
        tempSprite:setPosition(cc.p(self.mBgSize.width / 2, self.mBgSize.height * 0.84))
        self.mBgSprite:addChild(tempSprite)

        --
        tempSprite = cc.Sprite:create("c_72.png")
        tempSprite:setPosition(cc.p(self.mBgSize.width / 2, self.mBgSize.height * 0.9))
        self.mBgSprite:addChild(tempSprite)
    end

    -- 列表中每个Cell的大小
    self.mCellSize = cc.size(self.mBgSize.width * 0.9, 200)

    -- 领奖中心可以领取的记录
    self.mRewardList = {}

    -- 创建一键领取按钮
   local tempButton = ui.newButton({
       normalImage = "c_7.png",
       text = TR("一键领取"),
       fontSize = 24,
       textColor = ColorList.ccBtnText,
       outlineColor = ColorList.ccOutline,
       outlineSize = 2,
       position = cc.p(self.mBgSize.width * 0.5, 72),
       clickAction = function()
           print("点击一键领取按钮")
           if not self.mRewardList or #self.mRewardList == 0 then
               if NetworkResData and NetworkResData.setRedDotInfo then
                   NetworkResData:setRedDotInfo({ ["2400"] = 0 })
               end
               ui.showFlashView("Hiện không có phần quà nào để nhận")
               return
           end
           if checkBagSpace() == true then
               local tempIdList = {}
               for index, item in ipairs(self.mRewardList) do
                   if item and item.Id then
                       table.insert(tempIdList, item.Id)
                   end
               end
               if #tempIdList == 0 then
                   ui.showFlashView("Hiện không có phần quà nào để nhận")
                   return
               end
               self:drawGiftBagsRequest(tempIdList)
           end
       end,
   })
   self.mBgSprite:addChild(tempButton)
    -- 奖励失效时间
    local tempLabel = ui.newLabel({
        text = string.format(TR("奖励最多保留%s15%s天"), "{6C0101}", ColorList.black),
        size = 24,
        color = ColorList.ccBlack,
--        outlineColor = ColorList.ccOutline,
        align = ui.TEXT_ALIGN_LEFT,
        valign = ui.TEXT_VALIGN_CENTER,
        x = self.mBgSize.width * 0.90,
        y = 65,
    })
    tempLabel:setAnchorPoint(cc.p(1, 0.5))
    self.mBgSprite:addChild(tempLabel)

    local function onNodeEvent(event)
        if "enter" == event or "enterTransitionFinish" == event then
            if self.firstEnter ~= true then
                self.firstEnter = true
                -- 创建显示等级礼包的列表
                self:createListView()
                -- 从服务器获取领奖中心的记录
                self:getRewardRequest()
            end
        elseif "exit" == event then
            -- Todo
        end
    end
    self:registerScriptHandler(onNodeEvent)
end


-- 列表的tableview
function RewardCenterLayer:createListView()
    self.mListView = ccui.ListView:create()
    self.mListView:setDirection(ccui.ScrollViewDir.vertical)
    self.mListView:setBounceEnabled(true)
    self.mListView:setContentSize(cc.size(self.mCellSize.width, self.mBgSize.height * 0.63))
    self.mListView:setPosition(cc.p((self.mBgSize.width - self.mCellSize.width) / 2, 115))
    self.mBgSprite:addChild(self.mListView)
    --
    self:refreshList()
end

-- 重新刷新列表数据显示
function RewardCenterLayer:refreshList()
    if self.mEmptyLabel and not tolua.isnull(self.mEmptyLabel) then
        self.mEmptyLabel:removeFromParent()
        self.mEmptyLabel = nil
    end
    self.mListView:removeAllItems()
    if not self.mRewardList or #self.mRewardList == 0 then
        if self.mLoadedOnce then
            self.mEmptyLabel = ui.newLabel({
                text = "Hiện chưa có phần quà nào để nhận",
                size = 26,
                color = ColorList.ccBlack,
                x = self.mBgSize.width * 0.5,
                y = self.mBgSize.height * 0.5,
            })
            self.mBgSprite:addChild(self.mEmptyLabel)
        end
        return
    end
    for index = 1, #self.mRewardList do
--    for index = 1, 10 do
        local lvItem = ccui.Layout:create()
        lvItem:setContentSize(self.mCellSize)
        self.mListView:pushBackCustomItem(lvItem)
        --
        self:refreshListItem(index)
    end
end

-- 刷新列表中的一条记录
function RewardCenterLayer:refreshListItem(index)
    if index < 1 then
        return
    end
    local lvItem = self.mListView:getItem(index - 1)
    if not lvItem then
        lvItem = ccui.Layout:create()
        lvItem:setContentSize(self.mCellSize)
        self.mListView:insertCustomItem(lvItem, index - 1)
    end
    lvItem:removeAllChildren()

    -- cell 的背景
    local tempSprite = cc.Sprite:create("c_81.png")
    tempSprite:setPosition(cc.p(self.mCellSize.width / 2, self.mCellSize.height * 0.38))
    lvItem:addChild(tempSprite)

    -- 奖励数据
    local tempItem = self.mRewardList[index]
    --测试数据
--    local tempItem = {
--        Title = "标题标题标题标题",
--        Content = "描述描述",
--        SendTime = 10000000,
--        ResourceList = {
--            {
--                ResourceTypeSub = 1111, -- 资源类型
--                ModelId = 0,  -- 模型Id
--                Count = 1000, -- 资源数量
--            },
--            {
--                ResourceTypeSub = 1111, -- 资源类型
--                ModelId = 0,  -- 模型Id
--                Count = 1000, -- 资源数量
--            },
--            {
--                ResourceTypeSub = 1111, -- 资源类型
--                ModelId = 0,  -- 模型Id
--                Count = 1000, -- 资源数量
--            },
--            {
--                ResourceTypeSub = 1111, -- 资源类型
--                ModelId = 0,  -- 模型Id
--                Count = 1000, -- 资源数量
--            },
--            {
--                ResourceTypeSub = 1111, -- 资源类型
--                ModelId = 0,  -- 模型Id
--                Count = 1000, -- 资源数量
--            },
--            {
--                ResourceTypeSub = 1111, -- 资源类型
--                ModelId = 0,  -- 模型Id
--                Count = 1000, -- 资源数量
--            },
--            {
--                ResourceTypeSub = 1111, -- 资源类型
--                ModelId = 0,  -- 模型Id
--                Count = 1000, -- 资源数量
--            }
--        },
--    }
    if tempItem then
        -- 奖励的标题
        local tempSprite, tempLabel = ui.createLabelWithBg({
            bgFilename = "ljzx_1.png",
            labelStr = tempItem.Title,
            fontSize = 24,
            color = cc.c3b(0xFB, 0xFE, 0x00),
            alignType = ui.TEXT_ALIGN_LEFT,
            needOutLine = true,
            offset = 20,
            offsetRateY = 0.3,
        })
        tempSprite:setPosition(cc.p(55, self.mCellSize.height * 0.77))
        tempSprite:setAnchorPoint(cc.p(0, 0.5))
        lvItem:addChild(tempSprite)

        -- 奖励的描述
        tempLabel = ui.newLabel({
            text = tempItem.Content or "",
            font = _FONT_DEFAULT,
            size = 22,
            color = ColorList.ccBlack, --cc.c3b(0xFB, 0xFE, 0x00),
            --needShadow = true,                  -- 是否需要阴影
            align = ui.TEXT_ALIGN_LEFT,
            valign = ui.TEXT_VALIGN_BOTTOM,
            x = self.mCellSize.width * 0.4,
            y = self.mCellSize.height * 0.76,
            dimensions = cc.size(self.mCellSize.width * 0.55, 80),
        })
        tempLabel:setAnchorPoint(cc.p(0, 0))
        lvItem:addChild(tempLabel)

        -- 发奖时间
        local sendTime = getFormatCountDownTime(NetworkResData:getCurrentTime() - tempItem.SendTime)
        tempLabel = ui.newLabel({
            text = sendTime,
            font = _FONT_TITLE,
            size = 24,
            color = ColorList.ccWhite,
            needOutLine = true,
            align = ui.TEXT_ALIGN_LEFT,
            valign = ui.TEXT_VALIGN_CENTER,
            x = self.mCellSize.width - 175,
            y = self.mCellSize.height * 0.55,
        })
--        tempLabel:setAnchorPoint(cc.p(0, 0.5))
        lvItem:addChild(tempLabel)

        -- 当每条中奖励个数超过5个时需要每个条目左右滑动
        local resList = type(tempItem.ResourceList) == "table" and tempItem.ResourceList or {}
        if #resList > 5  then
            local subCellSize = cc.size(130, self.mCellSize.height * 0.85)
            local subListView = ccui.ListView:create()
            subListView:setDirection(ccui.ScrollViewDir.horizontal)
            subListView:setBounceEnabled(true)
            subListView:setContentSize(cc.size(self.mCellSize.width * 0.63, subCellSize.height))
            subListView:setPosition(cc.p(self.mCellSize.width * 0.106, (self.mCellSize.height - subCellSize.height) / 2))
            lvItem:addChild(subListView)
            for index, item in ipairs(resList) do
                local subLvItem = ccui.Layout:create()
                subLvItem:setContentSize(subCellSize)
                subListView:pushBackCustomItem(subLvItem)
                -- 创建卡牌
                local tempCard = require("Common.CardNode").new({isBigCard = false, isTouchEnabled = false,})
                tempCard:setCardData({
                    resourceTypeSub = item.ResourceTypeSub, -- 资源类型
                    modelId = item.ModelId,  -- 模型Id
                    num = item.Count, -- 资源数量
                    cardShowAttrs = {CardShowAttr.eBorder, CardShowAttr.eName, CardShowAttr.eNum, CardShowAttr.eDebris}, -- 卡牌上需要显示的属性，枚举 CardShowAttr 值的集合
                })
                local cardSize = tempCard:getContentSize()
                tempCard:setPosition(cc.p(cardSize.width / 2, cardSize.height / 2 + 30))
                subLvItem:addChild(tempCard)
            end
        else
            local cardStartPosX = self.mCellSize.width * 0.15
            for index, item in ipairs(resList) do
                -- 创建卡牌
                local tempCard = require("Common.CardNode").new({isBigCard = false, isTouchEnabled = false,})
                tempCard:setCardData({
                    resourceTypeSub = item.ResourceTypeSub, -- 资源类型
                    modelId = item.ModelId,  -- 模型Id
                    num = item.Count, -- 资源数量
                    cardShowAttrs = {CardShowAttr.eBorder, CardShowAttr.eName, CardShowAttr.eNum, CardShowAttr.eDebris}, -- 卡牌上需要显示的属性，枚举 CardShowAttr 值的集合
                })
                tempCard:setPosition(cc.p(cardStartPosX + (index - 1) * 130, self.mCellSize.height * 0.43))
                lvItem:addChild(tempCard)
            end
        end
    end

    -- 领取按钮
    local tempButton = ui.newButton({
        normalImage = "c_7.png",
        text = TR("领取"),
        fontSize = 24,
        textColor = ColorList.ccWhite,
        outlineColor = ColorList.ccOutline,
        outlineSize = 2,
        position = cc.p(self.mCellSize.width - 175, self.mCellSize.height * 0.3),
        clickAction = function()
            print("点击领取按钮")
            if checkBagSpace() == true then
                if tempItem then
                    local tempIdList = {}
                    table.insert(tempIdList, tempItem.Id)
                    self:drawGiftBagsRequest(tempIdList)
                end
            end
        end,
    })
    lvItem:addChild(tempButton)
end


-- 获取领奖中心记录的数据请求
--[[
-- 领奖中心数据的格式为:
    {
        {
            Id:奖励id
            Title:奖励标题
            Content:奖励内容
            SendTime:发奖时间
            ExpireTime:过期时间
            ResourceList = {
                {
                    ResourceTypeSub:资源类型
                    ModelId:模型Id
                    Count:数量
                }
                ......
            }
        },
        ......
    }
 ]]
function RewardCenterLayer:getRewardRequest()
    LoadingWait:begin(self)    --
    HttpRequest("Reward", "Rewars", {}, function(retVal)
            LoadingWait:ends()
            if retVal and retVal.Status == 0 then
                self.mLoadedOnce = true
                self.mRewardList = type(retVal.Value) == "table" and retVal.Value or {}
                if #self.mRewardList == 0 and NetworkResData and NetworkResData.setRedDotInfo then
                    NetworkResData:setRedDotInfo({ ["2400"] = 0 })
                end
                -- 刷新页面
                self:refreshList()
            end
        end)
end

-- 领取奖励
--[[
-- 参数
    IdList: 奖励的Id列表，格式为：{Id1, Id2, ...}
-- 返回值：
    BaseGetGameResourceList:基础掉落资源
 ]]
function RewardCenterLayer:drawGiftBagsRequest(IdList)
    LoadingWait:begin(self)    --
    HttpRequest("Reward", "DrawGiftBags", {IdList}, function(retVal) -- {Ids = IdList}
            LoadingWait:ends()
            if retVal and retVal.Status == 0 then
                local claimedSet = {}
                for _, rewardId in ipairs(IdList or {}) do
                    claimedSet[rewardId] = true
                end
                for index = #self.mRewardList, 1, -1 do
                    local item = self.mRewardList[index]
                    if item and claimedSet[item.Id] then
                        table.remove(self.mRewardList, index)
                        self.mListView:removeItem(index - 1)
                    end
                end

                -- 提示获得的物品
                if retVal.Value then
                    local messageBoxLayer = require("Common.MessageBoxLayer").new({
                        bgImage = "c_43.png",
                        title = TR("奖励"),
                        closeBtnImage = "",
                        middleBtnTitle = TR("确定"),
                        middleBtnCallback = function(msgLayer)
                            if msgLayer then
                                self:removeChild(msgLayer)
                            end
                            if #self.mRewardList == 0 then
                                if self.onCloseCallback then
                                    self.onCloseCallback(self)
                                else
                                    self:removeFromParent(true)
                                end
                            end
                        end,
                        DIYUiCallback = function(target, BgSprite, mBgSize)
                            -- Todo
                        end
                    })
                    self:addChild(messageBoxLayer)
                    messageBoxLayer:showGetGameResoureList(retVal.Value.BaseGetGameResourceList)

                    -- 检查升级情况
                    NetworkResData:showUpdateLayer(function()
                    -- 检查是否有新功能开始，如果有显示跳转页面
                        GuideMng:checkModuleJump()
                    end)
                end
            end
        end)
end

return RewardCenterLayer
