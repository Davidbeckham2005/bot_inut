--[[
-- 文件名：TimedTaskListLayer.lua
-- 描述：限时任务
-- 创建人：杨科
-- 创建时间：2015.06.05
--]]

local Ctrl = require("Common.Ctrl")

local table_insert = table.insert

local TimedTaskListLayer = class("TimedTaskListLayer", function()
return Ctrl.newFrame({
name        = "TimedTaskListLayer",
background  = "c_25.jpg",
enterAction = true,
attrs       = {ResourcetypeSub.eGold, ResourcetypeSub.eDiamond},
})
end)


--[[
[params]:
{
isNotice            为true时,模块跳转关闭后进入主界面
onCloseCallback     关闭响应函数
}
--]]
function TimedTaskListLayer:ctor(params)
    self.mParams = params or {}

    -- 清除标识避免再次触发弹窗
    local cache = require("Common.PlayerCacheData")
    cache:set("TimedTask.isNotice", nil)

    self:createUI(params)

    self:runAction(cc.CallFunc:create(function()
    if not tolua.isnull(self) then
        self:requestTaskInfo()
    end
end))

-- onTimer
self:runAction(cc.RepeatForever:create(
cc.Sequence:create(
cc.DelayTime:create(1),
cc.CallFunc:create(
function()
self:onTimer()
end
)
)
))
end

function TimedTaskListLayer:onEnterTransitionFinish()
    if not self.mOnEnterTransitionFinished then
        self.mOnEnterTransitionFinished = true
    end
end

function TimedTaskListLayer:onClose()
    if self.mParams.onCloseCallback then
        return self.mParams.onCloseCallback(self)
    else
    return self:removeFromParent(true)
end
end

function TimedTaskListLayer:createUI(params)
    local bgSize = self.mBgSize
    local containner = cc.Node:create()
    self.mBgSprite:addChild(containner)
    self.mContainner = containner
    containner:setContentSize(bgSize)

    local bgSprite = cc.Sprite:create("xsrw_1.jpg")
    bgSprite:setAnchorPoint(cc.p(0.5, 0))
    bgSprite:setPosition(bgSize.width / 2, 2)
    containner:addChild(bgSprite)

    local girlSprite = cc.Sprite:create("xsrw_4.png")
    girlSprite:setAnchorPoint(cc.p(0, 0))
    bgSprite:addChild(girlSprite)

    local titleSprite = cc.Sprite:create("xsrw_3.png")
    titleSprite:setPosition(bgSize.width * 0.7, bgSize.height - 90)
    containner:addChild(titleSprite, 5)

    local label = ui.createLabelWithBg{
    bgFilename  = "c_136.png",
    labelStr    = TR("没有任务哟！"),
    fontSize    = 32,
    fontName    = _FONT_PANGWA,
    needOutLine = true,
    offsetY     = -30,
    offset      = 300,
    }
    label:setPosition(800, 260)
    self.mEmptyTip = label
    self.mContainner:addChild(label)

    if params and params.isNotice then
        local tmpLabel = ui.newLabel{
        text       = TR("有新的任务哟!"),
        size       = 21,
        needShadow = true,
        }
        tmpLabel:setPosition(bgSize.width * 0.7, bgSize.height - 125)
        containner:addChild(tmpLabel)
    end

    self.mTaskList = self:createTaskList()
end

function TimedTaskListLayer:createTaskList()
    -- "xsrw_2.png"
    local viewSize = cc.size(720, 500)

    local list = ccui.ListView:create()
    list:setBounceEnabled(true)
    list:setContentSize(viewSize)
    list:setAnchorPoint(cc.p(0.5, 0.5))
    list:setPosition(viewSize.width / 2, viewSize.height / 2 )
    list:setItemsMargin(0)

    list:setAnchorPoint(cc.p(1, 0))
    list:setPosition(self.mBgSize.width * 0.98, 5)

    self.mContainner:addChild(list)

    return list
end

pcall(require, "Config.CriticalTasksTypeRelation")
local CriticalTasksTypeRelationItems = (CriticalTasksTypeRelation and CriticalTasksTypeRelation.items) or {}
function TimedTaskListLayer:setTasks(tasks)
    --[[
    {
    Name：任务名字
    TasksDescription：任务描述
    TasksReward：奖励
    CompleteComplete：总共需要完成次数
    DoneNum：当前完成数量
    IfDraw：是否领取奖励
    ExpireTime：任务过期时间
    TaskType：任务枚举
    }
    --]]

    if not tasks or #tasks == 0 then
        self.mEmptyTip:setVisible(true)
    else
    self.mEmptyTip:setVisible(false)
end

self.mTimeLabel = {}
self.mTaskList:removeAllItems()

local CANREWARD = 0   -- 可领取
local UNDONE    = 1   -- 未完成
local REWARDED  = 2   -- 已领取
for i, v in ipairs(tasks) do
    if v["DoneNum"] < v["CompleteComplete"] then
        v.status = UNDONE
    elseif v["IfDraw"] == false then
    v.status = CANREWARD
else
v.status = REWARDED
end
end

table.sort(tasks, function(a, b)
return a.status < b.status
end)

for i, v in ipairs(tasks) do
    local taskModel = CriticalTasksTypeRelationItems[v["TaskType"]]
    if not taskModel then
        return
    end
    local item = ccui.Widget:create()
    local imgSize = ui.getImageSize("xsrw_2.png")
    item:setContentSize(cc.size(imgSize.width, imgSize.height + 50)) -- 加标题高度
    self.mTaskList:pushBackCustomItem(item)

    -- cell背景
    local bgnSprite = cc.Sprite:create("xsrw_2.png")
    bgnSprite:setPosition(imgSize.width / 2, imgSize.height / 2)
    item:addChild(bgnSprite)

    ------------------ 任务名 ------------------
    local title = ui.newLabel{
    text        = v["Name"],
    size        = 30,
    color       = ColorList.ccGold,
    font        = _FONT_PANGWA,
    x           = 5,
    y           = imgSize.height + 20,
    needOutLine = true,
    }
    title:setAnchorPoint(cc.p(0, 0.5))
    item:addChild(title)

    ------------------ 任务介绍 ------------------
    local intro = ui.newLabel{
    text       = v["TasksDescription"],
    x          = 30,
    y          = imgSize.height - 25,
    needShadow = true,
    }
    intro:setAnchorPoint(cc.p(0, 0.5))
    item:addChild(intro)

    ------------------ 结束时间 ------------------
    local tmpLabel = ui.newLabel{
    text        = TR("结束时间:"),
    font        = _FONT_PANGWA,
    x           = 400,
    y           = imgSize.height + 15,
    needOutLine = true,
    }
    tmpLabel:setAnchorPoint(cc.p(0, 0.5))
    item:addChild(tmpLabel)

    local tmpSprite = cc.Sprite:create("jchd_5.png")
    tmpSprite:setScale(0.8)
    tmpSprite:setPosition(590, imgSize.height + 15)
    item:addChild(tmpSprite)

    local timeLabel = ui.newLabel{
    x     = 535,
    y     = imgSize.height + 15,
    font  = _FONT_PANGWA,
    color = cc.c3b(0, 255, 255),
    }
    timeLabel:setAnchorPoint(cc.p(0, 0.5))
    item:addChild(timeLabel)

    table_insert(self.mTimeLabel, {
    tick = v["ExpireTime"] - NetworkResData:getCurrentTime(),
    start = os.time(),
    label = timeLabel,
    })

    ------------------ 完成度 ------------------
    local color = v["DoneNum"] >= v["CompleteComplete"] and ColorList.green or ColorList.red
    local doneTip = ui.newLabel{
    text       = string.format(TR("当前完成:%s%s/%s"), color, v["DoneNum"], v["CompleteComplete"]),
    x          = imgSize.width - 200,
    y          = imgSize.height - 25,
    needShadow = true,
    }
    doneTip:setAnchorPoint(cc.p(0, 0.5))
    item:addChild(doneTip)

    ------------------ 按钮 ------------------
    local btnText = (v.status == UNDONE and TR("去完成")) or (v.status == CANREWARD) and TR("领取") or TR("已完成")
    local btnGo = ui.newButton{
    text        = btnText,
    normalImage = "c_8.png",
    position    = cc.p(imgSize.width - 75, imgSize.height / 2),
    clickAction = function()
    if v.status == UNDONE then
        ShowSubModule({
        subModuleId = taskModel.moduleID,
        callBack = function()
        dump(self.mParams.isNotice, "self.mParams.isNotice ")
        if tolua.isnull(self) or self.mParams.isNotice then
            game.replaceRootScene(require("Home.HomeScene").new(), "CCtransitionCrossFade", 0.3)
            return true
        else
        self:requestTaskInfo()
    end
end,
})
elseif v.status == CANREWARD then
self:requestReward(v["TaskType"])
else
ui.showFlashView{parent = self, text = TR("已完成")}
end
end,
}
item:addChild(btnGo)

-- 奖励
local list = ccui.ListView:create()
list:setBounceEnabled(true)
list:setDirection(ccui.ScrollViewDir.horizontal)
list:setContentSize(cc.size(imgSize.width - 150, imgSize.height - 40))
list:setAnchorPoint(cc.p(0, 0.5))
list:setPosition(2, (imgSize.height - 40) / 2)
list:setItemsMargin(5)
item:addChild(list, 1)

for _, v in ipairs(AnalysisStrResList(v["TasksReward"])) do
    local card = self:createCardNode(v)
    list:pushBackCustomItem(card)
end
end

self.mTaskList:forceDoLayout()
self.mTaskList:jumpToTop()
self:onTimer()
end

-- 创建卡牌
function TimedTaskListLayer:createCardNode(v)
    local cell = ccui.Widget:create()

    local cellSize = cc.size(120, 150)
    local cell = ccui.Widget:create()
    cell:setContentSize(cellSize)

    local v = clone(v)

    v.cardShowAttrs = {
    CardShowAttr.eBorder,
    CardShowAttr.eName,
    CardShowAttr.eLevel,
    CardShowAttr.eDebris,
    CardShowAttr.eNum,
    }
    v.num = v.count
    v.isTouch = true
    v.resourceTypeSub = v.resourcetypeSub or v.resourceTypeSub

    local card = createCardNode(v)
    cell:addChild(card)
    card:setPosition(cc.p(cellSize.width / 2, cellSize.height / 2 + 20))

    return cell
end

function TimedTaskListLayer:onTimer()
    if not self.mTimeLabel or #self.mTimeLabel == 0 then
        return
    end

    for _, v in ipairs(self.mTimeLabel) do
        local tick = v.tick - (os.time() - v.start)
        if tick <= 0 then
            v.label:setString(TR("已超时"))
        else
        v.label:setString(formatTime(tick))
    end
end

for idx, v in ipairs(self.mTimeLabel) do
    local tick = v.tick - (os.time() - v.start)
    if tick <= 0 then
        table.remove(self.mTimeLabel, idx)
        return   -- 就是return，一次remove一个
    end
end
end

--[[-- 网络 --]]--
-- 请求任务信息
function TimedTaskListLayer:requestTaskInfo()
    Ctrl.blockTouch(true)
    HttpRequest("TimedCriticalInfo", "Info", nil, function(ret)
    Ctrl.blockTouch(false)
    if ret and ret.Status == 0 then
        dump(ret)
        local function tryRefresh()
        if not self.mTaskList or not self.mOnEnterTransitionFinished then
            self:runAction(cc.Sequence:create(
            cc.DelayTime:create(0.1),
            cc.CallFunc:create(tryRefresh)
            ))
        else
        self:setTasks(ret.Value)
    end -- End of 'if not self.mTaskList then'
end -- End of 'tryRefresh'
tryRefresh()
end -- End of 'if ret and ret.Status == 0 then'
end) -- End of 'HttpRequest->response-func'
end

-- 请求领取奖励
function TimedTaskListLayer:requestReward(id)
    LoadingWait:begin(self)
    HttpRequest("TimedCriticalInfo", "Reward", {id}, function(ret)
    LoadingWait:ends()
    if ret and ret.Status == 0 then
        dump(ret)
        if ret.Value["Info"] then
            self:setTasks(ret.Value["Info"])
        end

        if ret.Value.BaseGetGameResourceList then
            -- 显示
            local messageBoxLayer = require("Common.MessageBoxLayer").new({
            bgImage         = "c_43.png",
            closeBtnImage   = "c_15.png",
            title           = title or TR("奖励"),
            middleBtnTitle  = TR("确定"),
            })
            self:addChild(messageBoxLayer)

            messageBoxLayer:showGetGameResoureList(ret.Value.BaseGetGameResourceList)
        else
        return ui.showFlashView{parent = self, text = TR("领取成功") }
    end
end -- End of 'if ret and ret.Status == 0 then'
end) -- End of 'HttpRequest->response-func'
end

return TimedTaskListLayer
