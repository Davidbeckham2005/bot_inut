--[[
    文件名：DailyTasksLayer
    描述：  每日任务
    创建人：yangke (大)
    创建时间：2014.09.16
-- ]]

local Ctrl = require("Common.Ctrl")

require("Config.DailytaskModel")
require("Config.DailytaskConfig")
require("Config.DailytaskRewardModel")
require("Config.DailytaskExpRelation")

local colorRed = "{E71312}"
local RewardModel = {}
-- 为顺序遍历准备
for _, v in pairs(DailytaskRewardModel.items) do
    table.insert(RewardModel, clone(v))
end
table.sort(RewardModel, function(a, b)
    return a.needCredit < b.needCredit
end)

-- 所有任务
local TaskModelItems = {}
for _, v in pairs (DailytaskModel.items) do
    table.insert(TaskModelItems, v)
end

-- 按开放等级排序
table.sort(TaskModelItems, function(a, b)
    -- 检查是开启等级
    local _, ret1 = NetworkResData:modulePlayerIsOpen(a.moduleID)
    local _, ret2 = NetworkResData:modulePlayerIsOpen(b.moduleID)
    return ret1.openLv < ret2.openLv
end)

local TASK_LEVEL_ADDITION = 2

local DailyTasksLayer = class("DailyTasksLayer", function()
    return require("Common.ModalColorLayer").new{
        bgImage = "c_36.png",
        title   = TR("每日任务"),
        onCloseCallback = function(self)
            if self.onCloseCallback then
                self.onCloseCallback(self)
            else
                self:removeFromParent()
            end
        end,
        isEnterAction = true,
        enterActionFunc = function ( self )
            if self.onEnterTransitionFinish then
                self:onEnterTransitionFinish()
            end
        end
    }
end)

--[[
-- 调用DailyTasksLayer:requestTaskInfo()可刷新信息   创建时无需调用
-- 参数 params 中各项为：
    onCloseCallback: 关闭窗体时的回调函数
-- ]]
function DailyTasksLayer:ctor(params)
    self.mCurLevel = NetworkResData:getPlayerInfo().Lv

    self.onCloseCallback = params and params.onCloseCallback

    -- create UI
    self:createUI()

    self:runAction(cc.CallFunc:create(function()
        if not tolua.isnull(self) then
            self:requestTaskInfo()
        end
    end))
end

function DailyTasksLayer:onEnterTransitionFinish( )
    if not self.mOnEnterTransitionFinished then
        self.mOnEnterTransitionFinished = true

        -- 执行该页面当前的新手引导
        self:executeGuide()
    end
end

function DailyTasksLayer:createTaskListOnce( taskInfo )
    self.mTasksInfo = {}

    for _, v in pairs(taskInfo) do
        self.mTasksInfo[v.Id] = v
    end

    -- 加载已开放的任务
    local function loadOpennedTasks()
        self.mOpennedTask = {}

        local addtionCnt = 0
        for _, v in ipairs(TaskModelItems) do
            if self.mTasksInfo[v.ID] ~= nil then -- 判断服务端是否有这个任务
                local isOpen = NetworkResData:modulePlayerIsOpen(v.moduleID)
                if isOpen then -- 判断模块是否开放
                    table.insert(self.mOpennedTask, v)

                    if self.mTasksInfo[v.ID].Status == 0 then
                        haveTask = true
                    end
                elseif addtionCnt < 2 then
                    table.insert(self.mOpennedTask, v)
                    addtionCnt = addtionCnt + 1
                else
                    break
                end
            end
        end
    end

    -- 判断是否需要重新加载任务
    if not self.mOpennedTask then
        loadOpennedTasks()
    elseif not self.mCheckedLv then
        loadOpennedTasks()
    elseif self.mCheckedLv ~= NetworkResData:getPlayerInfo().Lv then
        loadOpennedTasks()
    end
    self.mCheckedLv = NetworkResData:getPlayerInfo().Lv

    if self.mBtnDoneAll then -- 全部完成按钮
        self.mBtnDoneAll:setVisible(false)
        for i, v in ipairs(self.mOpennedTask) do
            local isOpen = NetworkResData:modulePlayerIsOpen(v.moduleID)
            if isOpen then
                if self.mTasksInfo[v.ID].Status == 0 then
                    self.mBtnDoneAll:setVisible(true)
                    break
                end
            end
        end
    end

    table.sort(self.mOpennedTask, function(a, b)
        local taskA = self.mTasksInfo[a.ID]
        local taskB = self.mTasksInfo[b.ID]
        if taskA.CanDrawCredit ~= taskB.CanDrawCredit then
            -- 可领取排前面
            return taskA.CanDrawCredit
        elseif taskA.Status ~= taskB.Status then
            -- 已完成排最后
            return taskA.Status ~= 1
        else
            -- 检查是开启等级
            local _, ret1 = NetworkResData:modulePlayerIsOpen(a.moduleID)
            local _, ret2 = NetworkResData:modulePlayerIsOpen(b.moduleID)
            if ret1.openLv ~= ret2.openLv then
                return ret1.openLv < ret2.openLv
            else
                return a.ID < b.ID
            end
        end
    end)

    if not self.mTaskList then
        -- 任务列表
        local itemSize = Ctrl.getImageSize("c_81.png")
        local listSize = cc.size(itemSize.width, itemSize.height + itemSize.height + 2)
        -- self.mTaskList = self:createTaskList(size, taskInfo)
        local sliderView = require("Common.SliderTableView").new({
            width           = listSize.width,
            height          = listSize.height,
            isVertical      = true,
            selectIndex     = 1,
            selItemOnMiddle = false,
            itemCountOfSlider = function(sliderView)
                return #self.mOpennedTask
            end,
            itemSizeOfSlider = function(sliderView)
                return itemSize.width, itemSize.height
            end,
            sliderItemAtIndex = function(sliderView, itemNode, index, isSelected)
                if itemNode and self.mOpennedTask[index + 1] then
                    self:createTaskItem(self.mOpennedTask[index + 1], itemSize, itemNode)
                    itemNode:setInfo(self.mTasksInfo[self.mOpennedTask[index + 1].ID])
                end
            end,
            selectItemChanged = function(sliderView, selectIndex)

            end,
        })

        sliderView:setAnchorPoint(cc.p(0.5, 0))
        sliderView:setPosition(self.mBgSize.width/2, 45)
        self.mBgSprite:addChild(sliderView)

        self.mTaskList = sliderView
    else
        -- 玩家升级可能开放显示其他任务
        self.mTaskList:reloadData()

        if self.mJump2 then
            if self.mTasksInfo[self.mJump2] and self.mTasksInfo[self.mJump2].CanDrawCredit then
                self.mTaskList:minContainerOffset()
            end
        end
    end
end

function DailyTasksLayer:createUI()
    local tmpSprite = cc.Sprite:create("c_20.png")
    tmpSprite:setPosition(self.mBgSize.width / 2, self.mBgSize.height - 100)
    self.mBgSprite:addChild(tmpSprite)

    local mountainSprite = cc.Sprite:create(getRandomSeasonImage())
    mountainSprite:setPosition(self.mBgSize.width / 2, self.mBgSize.height - 65)
    self.mBgSprite:addChild(mountainSprite)

    -- 顶部奖励进度（包括进度条和宝箱）
    self.mProgressNode = self:ceateScoreProcess()
    self.mProgressNode:setAnchorPoint(cc.p(0, 0.5))
    self.mProgressNode:setPosition(80, self.mBgSize.height - 215)
    self.mBgSprite:addChild(self.mProgressNode)

    -- 一键完成按钮
    if NetworkResData:moduleIsOpenInServer(ModuleSub.eVIP) and NetworkResData:moduleIsOpenInServer(ModuleSub.eOneKeyAllDaliyTask) then
        local palyerInfo = NetworkResData:getPlayerInfo()
        local isOpen, retInfo = NetworkResData:modulePlayerIsOpen(ModuleSub.eOneKeyAllDaliyTask)
        if isOpen or palyerInfo.Vip >= retInfo.advancedOpenVIPLv - 3 then
            self.mBtnDoneAll = ui.newButton{
                normalImage = "c_77.png",
                text        = TR("全部完成"),
                position    = cc.p(self.mBgSize.width / 2, 40),
                clickAction = handler(self, self.onOneKeyDoneBtnClicked)
            }
            self.mBgSprite:addChild(self.mBtnDoneAll, 2)
            self.mBtnDoneAll:setVisible(false)
        end
    end
end

function DailyTasksLayer:ceateScoreProcess()
    local totalScore = self:getTasksTotalScore()

    local node = require("Common.ProgressBar").new({
        barImage    = "c_56.png",
        bgImage     = "c_55.png",
        currValue   = 0,
        maxValue    = totalScore,
        barType     = ProgressBarType.eHorizontal,
        needLabel   = true,
    })

    local boxWidth = 80
    local barWidth = Ctrl.getImageSize("c_56.png").width - boxWidth -- 减boxWidth为两段留空位
    local boxCnt = DailytaskRewardModel.items_count     -- 宝箱数量
    local boxBtns, boxStatus = {}, {}                  -- 保存宝箱按钮和宝箱状态

    if boxCnt > 0 then
        -- local xPos, xOffset = boxWidth, (barWidth - boxWidth) / (boxCnt - 1)
        for _, v in ipairs(RewardModel) do
            -- 小三角
            local percent = v.needCredit / totalScore
            local x =  barWidth * percent * 1.09
            local trangle = cc.Sprite:create("mrrw_8.png")
            trangle:setPosition(x, 32)
            node.mBgSprite:addChild(trangle)

            -- 创建宝箱
            local boxBtn = ui.newButton{
                normalImage = self:getBoxImageByStatus(v.needCredit, 0),
                position    = cc.p(x, 82),
                clickAction = handler(self, self.onBtnBoxesClicked)
            }
            boxBtn:setTag(v.needCredit)
            node:addChild(boxBtn, 1)

            -- 可领取发光
            boxBtn.flash = ui.newEffect({
                parent     = node,
                effectName = "effect_ui_meirihuodong",
                position   = cc.p(x, 80),
                loop       = true,
            })
            boxBtn.flash:setAnchorPoint(cc.p(0.5, 0.5))
            boxBtn.flash:setVisible(false)

            boxBtns[v.needCredit] = boxBtn  -- 以积分为键值
            boxStatus[v.needCredit] = 0

            -- 积分描述
            local label = ui.newLabel{
                text    = string.format(TR("%d积分"), v.needCredit),
                color   = ColorList.ccBlack,
                x       = x,
                y       = 43,
                -- outlineColor = ColorList.ccOutline,
            }
            node:addChild(label, 1)
            boxBtn.label = label
        end
    end

    -- 设置宝箱状态(0:不可领取  1:可领取   2:已领取)
    function node.setBoxStatus(_, score, status)
        local btn = boxBtns[score]
        if tolua.isnull(btn) then
            return
        end

        local model = DailytaskRewardModel.items[score]
        if model then
            if model.needLV > NetworkResData:getPlayerInfo().Lv then
                btn.label:setString(string.format(TR("%s级开启"), model.needLV))
                status = 0
            else
                btn.label:setString(string.format(TR("%d积分"), model.needCredit))
            end
        end

        boxStatus[score] = status

        btn:loadTextureNormal(self:getBoxImageByStatus(score, status))
        btn:loadTexturePressed(self:getBoxImageByStatus(score, status))

        btn:stopAllActions()

        btn.flash:setVisible(status == 1)
        if status == 1 then -- 可领取
            local digress = 5
            local rotateLeft = cc.RotateTo:create(0.1, -digress)
            local rotateRight= cc.RotateTo:create(0.1, digress)

            local act = cc.Sequence:create(
                rotateLeft,
                rotateRight,
                rotateLeft,
                rotateRight,
                rotateLeft,
                cc.RotateTo:create(0.05, 0),
                cc.DelayTime:create(1.2))

            btn:runAction(cc.RepeatForever:create(act))
        end
    end

    -- 获得宝箱状态
    function node.getBoxStatus(_, score)
        return boxStatus[score]
    end

    return node
end

-- 创建ListView中的任务项
function DailyTasksLayer:createTaskItem(task, size, item)
    if not item then
        item = ccui.Widget:create()
        item:setContentSize(cc.size(size.width, size.height))
    end

    local bgSprite = cc.Sprite:create("c_81.png")
    bgSprite:setPosition(size.width / 2, size.height / 2)
    item:addChild(bgSprite)

    -- 标题背景
    local titleHeight = size.height - 55
    local titleBgSprite = cc.Sprite:create("zy_4.png")
    titleBgSprite:setAnchorPoint(cc.p(0, 0.5))
    titleBgSprite:setPosition(35, titleHeight)
    item:addChild(titleBgSprite)

    -- 任务名称
    local titleLabel = ui.newLabel{
        text    = task.name,
        size    = 30,
        font    = _FONT_PANGWA,
        color   = ColorList.ccGold,
        x       = 50,
        y       = titleHeight,
        needOutLine = true,
        outlineColor = ColorList.ccOutline,
    }
    titleLabel:setAnchorPoint(cc.p(0, 0.5))
    item:addChild(titleLabel)

    -- 进度
    local progressLabel = ui.newLabel{
        text    = string.format(TR("进度：%s%d/%d"), colorRed, 0, task.loopNum),
        size    = 30,
        color   = ColorList.ccWhite,
        x       = 360,
        y       = titleHeight,
    }
    progressLabel:setAnchorPoint(cc.p(0, 0.5))
    item:addChild(progressLabel)

    -- 描述
    local introLabel = ui.newLabel{
        text    = task.intro,
        size    = 30,
        color   = ColorList.ccBlack,
        x       = 50,
        y       = 65,
    }
    introLabel:setAnchorPoint(cc.p(0, 0.5))
    item:addChild(introLabel)

    -- 获得积分
    local label = ui.newLabel{
        text    = TR("获得积分:"),
        size    = 26,
        color   = ColorList.ccBlack,
        x       = 550,
        y       = 80,
    }
    label:setAnchorPoint(cc.p(1, 0.5))
    item:addChild(label)
    -- 积分数量
    local scroeLabel = ui.createLabelWithBg{
        bgFilename = "c_63.png",
        labelStr = task.outputCredit,
        fontSize = 28,
        fontName = _FONT_DEFAULT,
        alignType = ui.TEXT_ALIGN_LEFT,
        offset = 10,
    }
    scroeLabel:setPosition(550, 80)
    scroeLabel:setAnchorPoint(cc.p(0, 0.5))
    item:addChild(scroeLabel)

    -- 获得金币
    local label = ui.newLabel{
        text    = TR("获得金币:"),
        size    = 26,
        color   = ColorList.ccBlack,
        x       = 550,
        y       = 50,
    }
    label:setAnchorPoint(cc.p(1, 0.5))
    item:addChild(label)
    -- 金币数量
    local scroeLabel = ui.createLabelWithBg{
        bgFilename = "c_63.png",
        labelStr = task.goldFactor * NetworkResData:getPlayerInfo().Lv,
        fontSize = 28,
        fontName = _FONT_DEFAULT,
        alignType = ui.TEXT_ALIGN_LEFT,
        offset = 10,
    }
    scroeLabel:setPosition(550, 50)
    scroeLabel:setAnchorPoint(cc.p(0, 0.5))
    item:addChild(scroeLabel)

    -- 立即前往按钮
    local btnGo
    -- “一键完成”按钮
    local btnDoneThisTask
    if task.moduleID > 0 then
        local text = TR("立即前往")

        local playerInfo = NetworkResData:getPlayerInfo()
        -- 检查是否开启一键完成
        local isOpen, retInfo = NetworkResData:modulePlayerIsOpen(ModuleSub.eOneKeySingleDaliyTask)
        local isVisible = playerInfo.Vip >= (retInfo.advancedOpenVIPLv - 3)

        -- 检查是否开启
        local isOpen, retInfo = NetworkResData:modulePlayerIsOpen(task.moduleID)
        if not isOpen then
            text = string.format(TR("%s级开启"), retInfo.openLv)
        end

        -- 是否开启VIP功能
        local isVipOpen = NetworkResData:moduleIsOpenInServer(ModuleSub.eVIP)
        if  NetworkResData:moduleIsOpenInServer(ModuleSub.eOneKeySingleDaliyTask) and isVisible and isOpen and isVipOpen then
            btnDoneThisTask = ui.newButton {
                normalImage = "c_7.png",
                text        = TR("一键完成"),
                position    = cc.p(size.width - 120, size.height * 0.69),
                clickAction = function()
                    -- 检查是否开启一键完成
                    local isOpen, retInfo = NetworkResData:modulePlayerIsOpen(ModuleSub.eOneKeySingleDaliyTask)
                    if not isOpen then
                        return ui.showFlashView{parent = self, text = retInfo.openMessage }
                    end

                    local messageBox = require("Common.MessageBoxLayer").new({
                        bgImage         = "c_43.png",
                        closeBtnImage   = "c_15.png",
                        title           = TR("一键完成任务"),
                        leftBtnTitle    = TR("取消"),
                        rightBtnTitle   = TR("确定"),
                        rightBtnCallback = function(target)
                            local consume = AnalysisStrResList(task.oneKeySingleTask)[1]
                            if not Ctrl.isItemEnough{type = consume.resourcetypeSub, modelId = consume.modelId, value = consume.count,} then
                                return
                            end
                            self:requestDoneOneTask(task.ID)
                            target:removeFromParent(true)
                        end,
                        DIYUiCallback   = function(target, bgSprite, bgSize)
                            -- 消耗
                            local consume = AnalysisStrResList(task.oneKeySingleTask)[1]
                            local img = Ctrl.getItemImage{type = consume.resourcetypeSub, modelId = consume.modelId, size = "icon"}
                            local label = ui.newLabel{
                                text       = string.format(TR("是否使用{%s}{8A0604}%s{000000}完成该任务"), img, consume.count),
                                size       = 30,
                                color      = ColorList.ccBlack,
                                x          = bgSize.width / 2,
                                y          = bgSize.height / 2 + 50,
                                dimensions = cc.size(bgSize.width - 200, bgSize.height - 200),
                            }
                            bgSprite:addChild(label)
                        end,
                    })
                    self:addChild(messageBox)
                end,
            }
            item:addChild(btnDoneThisTask)
        end

        btnGo = ui.newButton{
            normalImage     = "c_77.png",
            text            = text,
            position        = cc.p(size.width - 120, size.height / 2 * (isVisible and isOpen and isVipOpen and 0.68 or 1)),
            outlineColor    = ColorList.ccOutline,
            clickAction     = function()
                local isOpen, retInfo = NetworkResData:modulePlayerIsOpen(task.moduleID)
                if not isOpen then
                    return ui.showFlashView{parent = self, text = retInfo.openMessage, }
                end

                -- 保存跳转到的任务
                self.mJump2 = task.ID

                ShowSubModule({
                    subModuleId = task.moduleID,
                    callBack = function()
                        if tolua.isnull(self) then
                            game.replaceRootScene(require("Home.HomeScene").new(), "CCtransitionCrossFade", 0.3)
                            return true
                        else
                            self:requestTaskInfo()
                        end
                    end
                })
            end,
        }
        item:addChild(btnGo)
    end

    -- “领取”按钮
    local btnGet = ui.newButton{
        normalImage     = "c_7.png",
        text            = TR("领取奖励"),
        position        = cc.p(size.width - 120, size.height / 2),
        outlineColor    = ColorList.ccOutline,
        clickAction     = function()
            self:requestGetCredit(task.ID)
        end,
    }
    item:addChild(btnGet)

    -- “已完成”
    local doneSprite = cc.Sprite:create("mrrw_1.png")
    doneSprite:setPosition(size.width - 100, size.height / 2)
    item:addChild(doneSprite)

    doneSprite:setVisible(false)

    item.taskStatus = 0

    -- 设置任务状态
    function item.setInfo(_, info)
        if info.Id ~= task.ID then
            return
        end
        item.taskStatus = info.Status

        btnGet:setVisible(info.CanDrawCredit == true)
        doneSprite:setVisible(info.Status == 1 and info.CanDrawCredit == false)     -- Statu->1:已完成
        if not tolua.isnull(btnGo) then
            btnGo:setVisible(info.Status ~= 1)
        end

        if not tolua.isnull(btnDoneThisTask) then
            btnDoneThisTask:setVisible(info.Status == 0)   -- Statu->0:未完成
        end

        if info.CanDrawCredit == true then
            btnGo:setPositionY(size.height / 2)
        end

        local color = info.Status == 1 and ColorList.green or ColorList.gold
        progressLabel:setString(string.format(TR("进度：%s%s/%s"), color, info.Num, (task.loopNum or 0)))
    end

    return item
end

-- 获取宝箱图片
function DailyTasksLayer:getBoxImageByStatus(score, status)
    status = status or 0

    local info = DailytaskRewardModel.items[score]

    local idx = 1
    for i, v in ipairs(RewardModel) do
        if v.needCredit == score then
            idx = i
            break
        end
    end

    local img = {
        [1]  = "dj_20005",
        [2]  = "dj_20003",
        [3] = "dj_20001",
        [4] = "c_105",
        [5] = "c_106",
    }

    local imgOpen = {
        [1]  = "c_101",
        [2]  = "c_100",
        [3] = "c_102",
        [4] = "c_103",
        [5] = "c_104",
    }

    if status == 2 then -- 已领取
        return imgOpen[idx] .. ".png"
    else
        -- Todo:图片(应使用配置图片)
        return (info.piccc or img[idx]) .. ".png"
    end

    return "dj_20005.png"
end

-- 获取领取宝箱总积分
function DailyTasksLayer:getTasksTotalScore()
    local sum = 0
    for _, v in pairs(DailytaskModel.items) do
        sum = sum + v.outputCredit
    end

    return sum
end

--[[ 事件 ]]--
-- 点击宝箱
function DailyTasksLayer:onBtnBoxesClicked(btn)
    local score = btn:getTag()
    local info = DailytaskRewardModel.items[score]
    local rewards = AnalysisStrResList(info.resourceList)

    -- 可获得金币数量
    local goldCount = (info.goldFactor  or 0) * self.mRPlayerLv

    local expModel = DailytaskExpRelation.items[self.mRPlayerLv]
    if not expModel then
        local maxLv = 0
        for lvKey, _ in pairs(DailytaskExpRelation.items) do
            if type(lvKey) == "number" and lvKey > maxLv then
                maxLv = lvKey
            end
        end
        expModel = DailytaskExpRelation.items[maxLv] or { baseEXP = 0 }
    end
    -- 可获得经验数量
    local expCount = (expModel.baseEXP or 0) * (info.playerEXPFactor or 0)

    if goldCount > 0 then
        table.insert(rewards, {
            count = goldCount,
            resourcetypeSub = ResourcetypeSub.eGold,
        })
    end

    -- 经验放第一
    if expCount > 0 then
        table.insert(rewards, 1, {
            count = expCount,
            resourcetypeSub = ResourcetypeSub.eEXP,
        })
    end

    -- 获取宝箱状态
    local status = self.mProgressNode:getBoxStatus(score)

    local layer = require("Task.TaskRewardPreviewLayer").new{
        rewards = rewards,
        info    = info,
        status  = status,
        score   = score,
        level   = info.needLV,
        layer   = self,
    }
    self:getParent():addChild(layer)
end

-- 点击 全部完成
function DailyTasksLayer:onOneKeyDoneBtnClicked()
    local isOpen, retInfo = NetworkResData:modulePlayerIsOpen(ModuleSub.eOneKeyAllDaliyTask)
    if not isOpen then
        return ui.showFlashView{parent = self, text = retInfo.openMessage, }
    end

    local consume = AnalysisStrResList(DailytaskConfig.items[1].oneKeyAllDaliyTask)[1]

    local messageBox = require("Common.MessageBoxLayer").new({
        bgImage         = "c_43.png",
        closeBtnImage   = "c_15.png",
        title           = TR("立即完成任务"),
        leftBtnTitle    = TR("取消"),
        rightBtnTitle   = TR("确定"),
        rightBtnCallback = function(target)
            if not Ctrl.isItemEnough{type = consume.resourcetypeSub, modelId = consume.modelId, value = consume.count,} then
                return
            end

            self:requestDoneAllTask()
            target:removeFromParent(true)
        end,
        DIYUiCallback   = function(target, bgSprite, bgSize)
            -- 消耗
            local img = Ctrl.getItemImage{type = consume.resourcetypeSub, modelId = consume.modelId, size = "icon"}
            local label = ui.newLabel{
                text       = string.format(TR("是否使用{%s}{8A0604}%s{000000}完成{8A0604}所有任务"), img, consume.count),
                size       = 30,
                color      = ColorList.ccBlack,
                x          = bgSize.width / 2,
                y          = bgSize.height / 2 + 50,
                align      = ui.TEXT_VALIGN_CENTER,
                dimensions = cc.size(bgSize.width - 160, bgSize.height - 200),
            }
            bgSprite:addChild(label)
        end,
    })
    self:addChild(messageBox)
end

--[[ 网络 ]]--

-- 请求每日任务数据
function DailyTasksLayer:requestTaskInfo()
    LoadingWait:begin(self)

    HttpRequest("DailyTaskInfo","GetDaliyTaskInfo",nil,function ( result )
        -- 计算经验奖励的等级以服务器为准
        self.mRPlayerLv = result.Value.RPlayerLv
        self:responseTaskInfo(result)
    end)
end

function DailyTasksLayer:responseTaskInfo(result)
    LoadingWait:ends()

    if result and result.Status == 0 then
        local function tryRefreshView()
            if not self.mOnEnterTransitionFinished then
                self:runAction(cc.Sequence:create(
                    cc.DelayTime:create(0.1),
                    cc.CallFunc:create(tryRefreshView)
                ))
            else
                self:createTaskListOnce(result.Value.TasksInfo)
                self.mProgressNode:setCurrValue(result.Value.TotalCredit)

                -- 更新奖励信息
                if result.Value.RewardInfo then
                    self.mRewardInfo = result.Value.RewardInfo
                end

                if self.mRewardInfo then
                    for _, v in ipairs(self.mRewardInfo) do
                        if v.Status == 0 then -- 不可领取
                            if result.Value.TotalCredit >= v.NeedCredit then
                                v.Status = 1
                            end
                        end
                        self.mProgressNode:setBoxStatus(v.NeedCredit, v.Status)
                    end
                end
            end
        end
        tryRefreshView()
    end
end

-- 请求领取每日任务奖励
function DailyTasksLayer:requestGetCredit(id)
    LoadingWait:begin(self)
    HttpRequest("DailyTaskInfo", "GetCredit", {id}, function ( res )
        LoadingWait:ends()
        if res and res.Status == 0 then
            ui.showFlashView{parent = self, text = TR("领取积分和奖励成功"), }
            self:responseTaskInfo(res)
        end
    end)
end

-- 请求自动完成某项任务
function DailyTasksLayer:requestDoneOneTask(id)
    LoadingWait:begin(self)
    HttpRequest("DailyTaskInfo", "OneKeyDone", {id}, function ( res )
        LoadingWait:ends()
        if res and res.Status == 0 and res.Value then
            self:responseTaskInfo(res)
        end
    end)
end

-- 请求自动完成所有任务
function DailyTasksLayer:requestDoneAllTask()
    LoadingWait:begin(self)
    HttpRequest("DailyTaskInfo", "OneKeyAllDone", nil, function ( res )
        LoadingWait:ends()
        if res and res.Status == 0 and res.Value then
            self:responseTaskInfo(res)
        end
    end)
end

-- =============================== 新手引导相关逻辑 ============================
--- 执行该页面当前的引导步骤
function DailyTasksLayer:executeGuide()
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
        if eventId == 227 then -- 进入每日任务页面 无箭头提示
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
function DailyTasksLayer:getGuideCrystalRect(eventId)
    if eventId == 227 then-- 进入每日任务页面 无箭头提示
        -- Todo
    end

    return cc.rect(0, 0, 0, 0)
end

--- 获取引导的点击区域
--[[
-- 参数：
    eventId：事件ID
 ]]
function DailyTasksLayer:getClickRect(eventId)
    if eventId == 227 then-- 进入每日任务页面 无箭头提示
        -- Todo
    end

    return cc.rect(0, 0, 0, 0)
end

--- 执行下一步引导
--[[
-- 参数：
    eventId：事件ID
 ]]
function DailyTasksLayer:nextStep(eventId, guideId)
    if eventId == 227 then-- 进入每日任务页面 无箭头提示
        local otherGuideId = guideId or GuideMng:getOtherGuideId()  -- 需要进行的非主引导
        GuideMng:addGuideOrdinal(otherGuideId)
    end

    self:executeGuide()
end


return DailyTasksLayer
