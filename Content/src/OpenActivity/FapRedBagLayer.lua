--[[
文件名：FapRedBagLayer
文件描述：战力红包和普天同庆
创建人:ydl
创建时间:2016.10.9
]]

local FapRedBagLayer = class("FapRedBagLayer",function ()
return ui.newScene("FapRedBagLayer")
end)

function FapRedBagLayer:ctor()
    self.mBkgLayer = require("Common.CommonBgLayer").new({
    bgSprite = "wxhb_2.jpg",
    useBgAsParent = true,
    title = "",
    showPlayerAttrs = {ResourcetypeSub.eDiamond, ResourcetypeSub.eGold},
    returnAction=function()
    if onCloseCallback then
        onCloseCallback()
    else
    game.replaceRootScene(require("Home.HomeScene").new(), "CCtransitionCrossFade", 0.3)
end
end})
self:addChild(self.mBkgLayer)
self.mBgSprite = self.mBkgLayer:getBackgroundSprite()
self.mBgSize = self.mBgSprite:getContentSize()
self:requestRedBagTime(3)
self:requestWechatInfo()
self:createUI()
end

--创建UI
function FapRedBagLayer:createUI()
    --添加顶部
    local titleBg = ccui.Scale9Sprite:create("c_233.png")
    titleBg:setPreferredSize(cc.size(900,50))
    titleBg:setPosition(cc.p(self.mBgSize.width / 2, self.mBgSize.height - 25))
    self.mBgSprite:addChild(titleBg, 0)

    local titleLabel = ui.newLabel{
    text = TR("微信红包"),
    size = 30,
    color = ColorList.ccGold,
    }

    titleLabel:setPosition(cc.p(self.mBgSize.width / 2, self.mBgSize.height - 25))
    self.mBgSprite:addChild(titleLabel)


    --创建倒计时
    self.mLeftTime = ui.newLabel{
    text = TR("00:00:00后活动结束"),
    size = 30,
    color = ColorList.ccGold,
    needOutLine = true,
    needShadow = true,
    }
    self.mLeftTime:setAnchorPoint(cc.p(0,0.5))
    self.mLeftTime:setPosition(cc.p(750, self.mBgSize.height - 80))
    self.mBgSprite:addChild(self.mLeftTime)

    self.mCurrentType = 1
    local posList = {
    [1] = {
    type = 1,
    bgPng = "wxhb_18.png",
    pos = cc.p(85,535),
    image1 = "wxhb_10.png",
    image2 = "wxhb_9.png",
    modelType = 3     --黄涛修改
    },
    [2] = {
    type = 2,
    bgPng = "wxhb_18.png",
    pos = cc.p(195,535),
    image1 = "wxhb_11.png",
    image2 = "wxhb_8.png",
    modelType = 2
    },

    }
    self.mBtnList = {}
    for i,v in ipairs(posList) do
        --按钮背景
        local btnBg = ui.newSprite(v.bgPng)
        btnBg:setPosition(v.pos)
        self.mBgSprite:addChild(btnBg)

        --添加按钮
        local tmpData = posList[i]
        local btn = ui.newButton({
        normalImage = v.image1,
        lightedImage = v.image2,
        position = v.pos,
        clickAction = function()
        self:setBtnType(tmpData.type)
        self:requestRedBagTime(v.modelType)
        if i == 1 then
            self:createSendWeiXinRedBagUI()

        else
        self:createFapRedBagUI()
    end
end,
})
btn.type = v.type
table.insert(self.mBtnList,btn)
self.mBgSprite:addChild(btn)
end
--添加容器
self.mWidgetContainer = ccui.Widget:create()
self.mWidgetContainer:setAnchorPoint(cc.p(0, 0))
self.mWidgetContainer:setPosition(cc.p(0, 0))
self.mBgSprite:addChild(self.mWidgetContainer)

--设置默认的点击普天同庆
self:setBtnType(1)
self:createSendWeiXinRedBagUI()

end

--设置按钮类型
function FapRedBagLayer:setBtnType(type)
    self.mCurrentType = type
    for k,v in pairs(self.mBtnList) do
        v:setHighlighted(false)
    end
    if self.mCurrentType == type then
        for k,v in pairs(self.mBtnList) do
            if v.type == self.mCurrentType then
                v:setHighlighted(true)
            end
        end
        return
    end
    for k,v in pairs(self.mBtnList) do
        v:setHighlighted(v.type == self.mCurrentType)
    end

end

--创建战力红包界面
function FapRedBagLayer:createFapRedBagUI()
    if self.mWidgetContainer then
        self.mWidgetContainer:removeAllChildren()
        local label1 = ui.newLabel{
        text = TR("微信现金红包大派送!"),
        size = 38,
        color = ColorList.ccGold,
        needOutLine = true,
        needShadow = true,
        }
        label1:setAnchorPoint(cc.p(0,0.5))
        label1:setPosition(280,self.mBgSize.height - 80)
        self.mWidgetContainer:addChild(label1)

        local label2 = ui.newLabel{
        text = TR("你冲的越多我送的更多"),
        size = 30,
        color = ColorList.ccGold,
        needOutLine = true,
        needShadow = true,
        }
        label2:setAnchorPoint(cc.p(0,0.5))
        label2:setPosition(420,self.mBgSize.height - 130)
        self.mWidgetContainer:addChild(label2)

        --创建右侧人物背景
        local rightPng = ui.newSprite("wxhb_5.png")
        rightPng:setPosition(cc.p(self.mBgSize.width - 240,self.mBgSize.height / 2 - 50))
        self.mWidgetContainer:addChild(rightPng)

        local label3 = ui.newLabel{
        text = TR("此次活动只限首次单笔充值：充值返微信现金红包，奖励将通\n过游戏内邮件发放；更多活动详情请关注微信号“qycsy520”"),
        size = 26,
        color = ColorList.ccGold,
        needOutLine = true,
        needShadow = true,
        }
        label3:setAnchorPoint(cc.p(0, 0.5))
        label3:setPosition(80, 50)
        self.mWidgetContainer:addChild(label3)

        self:createListView()
    end
end

--创建普天同庆界面
function FapRedBagLayer:createSendWeiXinRedBagUI()
    -- body
    if self.mWidgetContainer then
        self.mWidgetContainer:removeAllChildren()

        --添加左部人物背景
        local leftPng = ui.newSprite("wxhb_7.png")
        leftPng:setPosition(cc.p(120,self.mBgSize.height / 2 - 75))
        self.mWidgetContainer:addChild(leftPng)

        --添加右部人物背景
        local rightPng = ui.newSprite("wxhb_6.png")
        rightPng:setPosition(cc.p(self.mBgSize.width - 170,self.mBgSize.height / 2 - 60))
        self.mWidgetContainer:addChild(rightPng)

        local Label1 = ui.newLabel{
        text = TR("普天同庆"),
        size = 36,
        color = ColorList.ccGold,
        needOutLine = true,
        needShadow = true,
        }
        Label1:setPosition(cc.p(self.mBgSize.width / 2 - 100,self.mBgSize.height - 120))
        self.mWidgetContainer:addChild(Label1)

        local Label2 = ui.newLabel{
        text = TR("现金红包快来抢!"),
        size = 30,
        color = ColorList.ccGold,
        needOutLine = true,
        needShadow = true,
        }
        Label2:setPosition(cc.p(self.mBgSize.width / 2 + 100,self.mBgSize.height - 160))
        self.mWidgetContainer:addChild(Label2)

        --创建文本框背景
        local fontBg = ccui.Scale9Sprite:create("c_26.png")
        fontBg:setPreferredSize(cc.size(540, 378))
        fontBg:setOpacity(150)
        fontBg:setPosition(cc.p(self.mBgSize.width / 2, self.mBgSize.height / 2 - 50))
        self.mWidgetContainer:addChild(fontBg)

        --创建文本
        local labelInfo = ui.newLabel{
        text = TR("  每当有玩家单笔充值648元及以上档位，就可\n进行抢红包。\n抢到红包的玩家会收到包含微信领取码的邮件。\n\n  玩家们可根据邮件内的兑换码前往官方微信：\n“qycsy520”进行抢红包。\n\n  邮件将保留30分钟，30分钟仍未查看将自动\n销毁，还请各位玩家时刻留意哦！"),
        size = 26,
        color = ColorList.ccWhite,
        needShadow = true,
        needOutLine = true,
        }
        labelInfo:setAnchorPoint(cc.p(0,0.5))
        labelInfo:setPosition(self.mBgSize.width / 2 - 265, self.mBgSize.height / 2 - 50)
        self.mWidgetContainer:addChild(labelInfo)

        --添加按钮
        local sendBtn = ui.newButton({
        normalImage = "c_77.png",
        text = TR("发红包"),
        fontSize = 26,
        position = cc.p(self.mBgSize.width / 2, 40),
        textColor = ColorList.ccWhite,
        outlineColor = ColorList.ccOutline,
        clickAction = function()
        game.replaceScene(require("Store.RechargeScene").new(function()
        game.replaceScene(require("OpenActivity.FapRedBagLayer").new(), "CCtransitionCrossFade", 0.15)
    end), "CCtransitionCrossFade", 0.3)
end,
})
self.mWidgetContainer:addChild(sendBtn)
end
end

--刷新时间
function FapRedBagLayer:refreshTimeView()
    local strLeftTime = string.format("%s%s", formatTime(self.mEndTime - NetworkResData:getCurrentTime()),TR("后活动结束"))
    self.mLeftTime:setString(strLeftTime)
    if self.mBeginTime - NetworkResData:getCurrentTime() > 0 then
        if self.mLeftTime then
            self.mLeftTime:setString(string.format(TR("活动未开始")))
        end
    else
    if self.mEndTime - NetworkResData:getCurrentTime() > 0 then
        if self.mLeftTime then
            schedule(self.mLeftTime, function()
            local strLeftTime = string.format("%s%s", formatTime(math.round(self.mEndTime - NetworkResData:getCurrentTime())),TR("后活动结束"))
            self.mLeftTime:setString(strLeftTime)
        end, 1,false)
    end
else
if self.mLeftTime then
    self.mLeftTime:setString(string.format(TR("已结束")))
end
end
end
end

-- 创建listView
function FapRedBagLayer:createListView()
    --创建奖励
    self.mListView = ccui.ListView:create()
    self.mListView:setContentSize(cc.size(720,401))
    self.mListView:setPosition(cc.p(70, 80))
    self.mListView:setDirection(ccui.ScrollViewDir.vertical)
    -- listView:setTouchEnabled(true)
    -- listView:setBounceEnabled(true)
    if self.mWidgetContainer then
        self.mWidgetContainer:addChild(self.mListView)
    end
    self:refreshListView()
end

--刷新listView
function FapRedBagLayer:refreshListView()
    if self.mListView then
        self.mListView:removeAllItems()
        for i = 1, 4 do
            local cellSize = cc.size(701, 98)
            local cell = ccui.Layout:create()
            cell:setContentSize(cellSize)
            self:createItem(cell,cellSize,i)
            self.mListView:pushBackCustomItem(cell)
        end
    end
end

--创建listView子项
function FapRedBagLayer:createItem(item,size,index)
    --添加背景显示的
    local cellBgList = {"jd_9.png", "jd_10.png", "jd_11.png"}
    local itemBgSprite = nil
    if index <= 3 then
        itemBgSprite = ccui.Scale9Sprite:create(cellBgList[index])
        itemBgSprite:setPreferredSize(cc.size(701, 98))
        itemBgSprite:setPosition(cc.p(size.width / 2, size.height / 2))
        item:addChild(itemBgSprite)
    else
    itemBgSprite = ccui.Scale9Sprite:create("jd_11.png")
    itemBgSprite:setPreferredSize(cc.size(701, 98))
    itemBgSprite:setPosition(cc.p(size.width / 2, size.height / 2))
    item:addChild(itemBgSprite)
end

--花图片
local flowerPng = ui.newSprite("c_60.png")
flowerPng:setScale(0.5)
flowerPng:setPosition(cc.p(size.width * 0.12, size.height / 2 + 5))
item:addChild(flowerPng)

local chargeList = {"98","198","328","648"}
local chargeLabel = ui.newLabel{
text = string.format(TR("%s元"),chargeList[index]),
size = 36,
color = ColorList.ccWhite,
needOutLine = true,
needShadow = true,
}
chargeLabel:setPosition(cc.p(size.width * 0.11, size.height / 2 + 5))
item:addChild(chargeLabel)


local rewardList = {199,299,499,999}
--最高可获得
local highGetLabel = ui.newLabel{
text = string.format(TR("最高可获得%d元现金红包"),rewardList[index] or 0),
size = 26,
color = ColorList.ccWhite,
needOutLine = true,
needShadow = true,
}
highGetLabel:setAnchorPoint(cc.p(0,0.5))
highGetLabel:setPosition(cc.p(size.width * 0.25, size.height * 0.7))
item:addChild(highGetLabel)

local fapList = {}
if self.mRedBagFapList then
    for i,v in ipairs(self.mRedBagFapList) do
        if v.Lv == tonumber(chargeList[index]) then
            table.insert(fapList,v.NeedFAP)
        end
    end
end
table.sort(fapList,function (a,b)
return a < b
end)
--战力目标
local fightGoal = ui.newLabel{
text = string.format(TR("战力目标:%s,%s,%s,%s,%s"),NumberToBigUnit(fapList[1] or 0),NumberToBigUnit(fapList[2] or 0),NumberToBigUnit(fapList[3] or 0),NumberToBigUnit(fapList[4] or 0),NumberToBigUnit(fapList[5] or 0)),
size = 26,
color = ColorList.ccWhite,
needOutLine = true,
needShadow = true,
}
fightGoal:setAnchorPoint(cc.p(0,0.5))
fightGoal:setPosition(cc.p(size.width * 0.25, size.height * 0.35))
item:addChild(fightGoal)
end

--网络相关
--活动开始和结束
function FapRedBagLayer:requestRedBagTime(type)
    LoadingWait:begin(self)
    HttpRequest("GlobalWechatDate", "GetInfo", {type}, function(result)
    LoadingWait:ends()
    if result and result.Status == 0 then
        -- dump(result.Value)
        self.mBeginTime = result.Value.BeginDate
        self.mEndTime = result.Value.EndDate
        self:refreshTimeView()
    end
end)
end

--请求档位信息
function FapRedBagLayer:requestWechatInfo()
    LoadingWait:begin(self)
    HttpRequest("WechatInfo", "GetInfo", {}, function(result)
    LoadingWait:ends()
    if result and result.Status == 0 then
        dump(result.Value)
        self.mRedBagFapList = result.Value
        self:refreshListView()
    end
end)
end

return FapRedBagLayer
