--[[
    文件名：TaskRewardPreviewLayer
	描述：  宝箱奖励预览
	创建人：yangke (大)
	创建时间：2014.09.16
-- ]]

local Ctrl = require("Common.Ctrl")

local TaskRewardPreviewLayer = class("TaskRewardPreviewLayer", function()
    return CCLayerExtend.extend(require("Common.MessageBoxLayer").new{
        bgImage         = "c_43.png",
        closeBtnImage   = "c_15.png",
        title           = TR("宝箱奖励"),
    })
end)

local colorRedWine = "{8A0604}"

--[[
-- <params>:
--  {
        into        每日任务奖励
--      rewards     奖励列表
--      status      领取状态 0:不可领取  1:可领取   2:已领取
--      score       领取需要积分
--      level       领取需要等级
--      layer       任务列表页面
--      callback    确定
--  }
-- ]]
function TaskRewardPreviewLayer:ctor(params)
    self.mTaskLayer = params.layer

    self:createUI(params)
end

function TaskRewardPreviewLayer:createUI(params)
    local status = params.status
    local bgSprite = self.mBgSprite
    local bgSize = self.mBgSize

    if params.score then
        -- 积分提示
        local label = ui.newLabel{
            text = string.format(params.fmt or TR("达到%s%d积分%s可领取:"), colorRedWine, params.score, ColorList.black),
            size = 26,
            color= ColorList.ccBlack,
            x    = 70,
            y    = bgSize.height - 160,
        }
        label:setAnchorPoint(cc.p(0,0.5))
        bgSprite:addChild(label)
    else
        local label = ui.newLabel{
            text = TR("超值月卡奖励激活可领取:"),
            size = 26,
            color= ColorList.ccBlack,
            x    = 70,
            y    = bgSize.height - 160,
        }
        label:setAnchorPoint(cc.p(0,0.5))
        bgSprite:addChild(label)
    end

    local tempTab = {}
    if params.info then
        if params.info.outputGuildFund then
            table.insert(tempTab,string.format(TR("公会资金:%s%d"),ColorList.green,params.info.outputGuildFund))
        end

        if params.info.outputContribution then
            table.insert(tempTab,string.format(TR("个人贡献:%s%d"),ColorList.green,params.info.outputContribution))
        end
    end

    local posX = 70
    for i,v in ipairs(tempTab) do
        local label = ui.newLabel({
            text = v,
            color = ColorList.ccBlack,
            size = 22,
        })
        label:setAnchorPoint(cc.p(0,0.5))
        label:setPosition(cc.p(posX,340))
        bgSprite:addChild(label)

        posX = posX + label:getContentSize().width + 10
    end

    -- 领奖按钮
    local btnGetReward = ui.newButton{
        normalImage = status == 1 and "c_7.png" or "c_84.png",
        text        = TR("立即领取"),
        outlineColor= ColorList.ccOutline,
        position    = cc.p(bgSize.width / 2, 130),
        clickAction = function ()
            if params.level then
                if params.level > NetworkResData:getPlayerInfo().Lv then
                    return ui.showFlashView{parent = self, text = string.format(TR("%s级开启"), params.level)}
                end
            end
            if status == 0 then
                ui.showFlashView{parent = self, text = TR("未达到领取要求"), }
            elseif status == 1 then
                if checkBagSpace() == true then
                    if params.callback then
                        params.callback(params.score)
                    else
                        -- 请求领取奖励
                        self:requestGetReward(params.score)
                    end
                end
            elseif status == 2 then
                ui.showFlashView{parent = self, text = TR("该奖励已经领取"),}
            end
        end, -- End of clickAction
    }

    if params.level then
        if params.level > NetworkResData:getPlayerInfo().Lv then
            btnGetReward:setTitleText(string.format(TR("%s级开启"), params.level))
        end
    end

    bgSprite:addChild(btnGetReward)

    if status == 2 then
        btnGetReward:setVisible(false)
    end

    local list = self:createRewardsList(cc.size(bgSize.width - 107, 180), params.rewards)
    list:setPosition(53, 170)
    bgSprite:addChild(list)
end

-- 创建奖励列表
function TaskRewardPreviewLayer:createRewardsList(size, rewards)
    local listView = ccui.ListView:create()
    listView:setContentSize(size)
    listView:setDirection(ccui.ScrollViewDir.horizontal)
    listView:setBounceEnabled(true)

    for i, v in ipairs(rewards) do
        local cellSize = cc.size(120, 150)
        local cell = ccui.Layout:create()
        cell:setContentSize(cellSize)

        local v = clone(v)

        v.cardShowAttrs = {
            CardShowAttr.eBorder,
            CardShowAttr.eName,
            -- CardShowAttr.eStar,
            CardShowAttr.eLevel,
            CardShowAttr.eDebris,
            CardShowAttr.eNum,
        }
        v.num = v.count
        v.isTouch = true
        v.resourceTypeSub = v.resourcetypeSub or v.resourceTypeSub
        local card = createCardNode(v)
        cell:addChild(card)
        card:setPosition(cc.p(cellSize.width / 2, cellSize.height / 2))

        listView:pushBackCustomItem(cell)
    end

    return listView
end

--[[-- * * * * * * * * * * * * 网络 * * * * * * * * * * * * --]]--

-- 请求领取奖励
function TaskRewardPreviewLayer:requestGetReward(ID)
    LoadingWait:begin()

    HttpRequest(
        "DailyTaskInfo",
        "DrawReward",
        {ID},
        handler(self, self.responseGetReward))
end

function TaskRewardPreviewLayer:responseGetReward(result)
    LoadingWait:ends()
    if result and result.Status == 0 then
        ui.showFlashView{parent = display.getRunningScene(), text = TR("领取成功") }

        -- 刷新数据
        if self.mTaskLayer then
            self.mTaskLayer:requestTaskInfo()
        end

        -- 检查升级
        NetworkResData:showUpdateLayer(function()
            -- 检查是否有新功能开始，如果有显示跳转页面
            GuideMng:checkModuleJump()
        end)
        self:removeFromParent()
    end
end

return TaskRewardPreviewLayer
