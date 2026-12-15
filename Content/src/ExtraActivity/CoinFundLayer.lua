--[[
-- 文件名：CoinFundLayer.lua
-- 描述：银币投资(天天基金)
-- 创建人：杨科
-- 创建时间：2015.06.1
--]]

local Ctrl = require("Common.Ctrl")
local cache = require("Common.PlayerCacheData")

local CoinFundLayer = class("CoinFundLayer", function(params)
    return ui.newSprite(params.background)
end)

function CoinFundLayer:ctor(params)
    self.mParams = params
    local bgSize = ui.getImageSize(params.background)
    self:setContentSize(bgSize)
    self:createUI(params)
end

function CoinFundLayer:createUI(params)
    local bgSize = ui.getImageSize(params.background)
    local backSprite = ui.newSprite(params.background)
    backSprite:setPosition(bgSize.width / 2, bgSize.height / 2)
    self:addChild(backSprite)

    -- 裁剪视图
    local tempNode = cc.Scale9Sprite:create("kfhd_24.png")
    tempNode:setPreferredSize(cc.size(419, 247))
    tempNode:setAnchorPoint(cc.p(0, 0))
    tempNode:setPosition(cc.p(193, 159))
    local viewSize = tempNode:getContentSize()
    local clipping = cc.ClippingNode:create(tempNode)
    self:addChild(clipping)

    local tmpLabel = ui.newLabel{
        text        = TR("倍"),
        font        = _FONT_PANGWA,
        size        = 50,
        x           = 645,
        y           = 280,
        needOutLine = true,
    }
    self:addChild(tmpLabel)

    local tmpLabel = ui.newLabel{
        text       = TR("尾号为8可获得额外") .. GetResourceName(ResourcetypeSub.eDiamond, 0),
        color      = ColorList.ccGold,
        size       = 21,
        x          = 810,
        y          = 140,
        needShadow = true,
        dimensions = cc.size(230, 0)
    }
    self:addChild(tmpLabel)

    require("Config.DaydayfundModel")
    local tmpLabel = ui.newLabel{
        text       = string.format(TR("每天投入{06F206}%s{FFFFFF}金币,次日领取最低{06F206}%s{FFFFFF}倍收益"),
                        DaydayfundModel.items[1].baseFund, DaydayfundModel.items[1].multipleMin * NetworkResData:getPlayerInfo().Lv),
        size       = 26,
        x          = bgSize.width / 2,
        y          = bgSize.height - 40,
        needShadow = true,
    }
    self:addChild(tmpLabel)

    require("Config.DaydayfundModel")
    local tmpLabel = ui.newLabel{
        text       = string.format(TR("等级和{06F206}会员{FFFFFF}等级越高,收益越高,快来试试手气吧!")),
        size       = 26,
        x          = bgSize.width / 2,
        y          = bgSize.height - 70,
        needShadow = true,
    }
    self:addChild(tmpLabel)

    -- 老虎机节点(中间方框)
    self.mSlotBaseNode = cc.Node:create()
    self.mSlotBaseNode:setPosition(193, 159)
    self.mSlotBaseNode:setContentSize(viewSize)
    clipping:addChild(self.mSlotBaseNode)

    self.mSlotMachine = self:createSlotMachine()
    self.mSlotMachine:setPosition(0, 0)
    self.mSlotBaseNode:addChild(self.mSlotMachine)

    local label = ui.newLabel {
        text        = TR("开奖记录"),
        font        = _FONT_PANGWA,
        size        = 30,
        color       = ColorList.ccGold,
        x           = 810,
        y           = 425,
        needOutLine = true,
    }
    self:addChild(label)

    -- 开奖记录
    self.mInfoList = self:createInfoList(cc.size(220, 240))
    self.mInfoList:setPosition(696, 165)
    self:addChild(self.mInfoList)

    -- 投入金币按钮
    self.mBtnSet = ui.newButton{
        normalImage = "c_7.png",
        text        = TR("投入金币"),
        position    = cc.p(bgSize.width / 2, 55),
        clickAction = function()
            self:requesetSetFund()
        end,
    }
    self:addChild(self.mBtnSet)
    self.mBtnSet:setVisible(false)

    -- 收获金币按钮
    self.mBtnGet = ui.newButton{
        normalImage = "c_7.png",
        text        = TR("收获金币"),
        position    = cc.p(bgSize.width / 2, 55),
        clickAction = function()
            local tickCache = require("Common.TimeTickCache")
            local tick = tickCache:getTick("CoinFundLayer.CooledTime")
            if tick ~= -1 and tick > 0 then
                -- local str = formatTime(tick)
                -- return ui.showFlashView{parent = self.mParams.parent, text = str .. TR("后才能赎回哟")}
                return ui.showFlashView{parent = self.mParams.parent, text = TR("时间未到")}
            end
            self:requesetGetFund()
        end,
    }
    self:addChild(self.mBtnGet)
    self.mBtnGet:setVisible(false)

    -- 金币底图
    local bgnSprite = cc.Sprite:create("gh_24.png")
    bgnSprite:setAnchorPoint(cc.p(0, 0.5))
    bgnSprite:setPosition(bgSize.width / 2 + 90, 50)
    self:addChild(bgnSprite)

    -- 金币数量
    self.mCoinCountNode = Ctrl.newCountNode{
        type  = ResourcetypeSub.eGold,
        font  = _FONT_PANGWA,
        id    = 0,
        value = 0,
        carry = 999999,
    }
    self.mCoinCountNode:setAnchorPoint(cc.p(0, 0.5))
    self.mCoinCountNode:setPosition(bgSize.width / 2 + 100, 50)
    self:addChild(self.mCoinCountNode)

    -- 金币数量
    self.mDiamondCountNode = Ctrl.newCountNode{
        type  = ResourcetypeSub.eDiamond,
        font  = _FONT_PANGWA,
        id    = 0,
        value = 0,
    }
    self.mDiamondCountNode:setAnchorPoint(cc.p(0, 0.5))
    self.mDiamondCountNode:setPosition(bgSize.width / 2 + 280, 50)
    self:addChild(self.mDiamondCountNode)
    self.mDiamondCountNode:loadValue(false)

    -- 钻石底图
    local bgnSprite = cc.Sprite:create("gh_24.png")
    bgnSprite:setAnchorPoint(cc.p(0, 0.5))
    bgnSprite:setPosition(-10, 20)
    self.mDiamondCountNode:addChild(bgnSprite, -1)

    self.mSlotMachine:set_number(9999)

    local tipLabel = ui.newLabel{
        text       = TR("每天14点后可领奖"),
        color      = ColorList.ccGreen,
        size       = 28,
        x          = bgSize.width / 2 - 100,
        y          = 55,
        needShadow = true,
    }
    tipLabel:setAnchorPoint(cc.p(1, 0.5))
    self:addChild(tipLabel)

    -- 请求数据
    self:requestInfo()
end

function CoinFundLayer:createSlotMachine()
    local machine = cc.Node:create()
    local viewSize = self.mSlotBaseNode:getContentSize()

    local xOffset = 107
    local nodesList = {}
    for i = 1, 4 do
        local node = self:createSlotOne(viewSize.height, i == 1)

        node:setAnchorPoint(cc.p(0.5, 0.5))
        node:setPosition(48 + (i - 1) * xOffset, viewSize.height / 2)
        machine:addChild(node)

        nodesList[i] = node
    end

    local multiple = 0

    -- 设置倍数
    function machine:set_number(num)
        multiple = num

        local fmt = string.format("%%0%dd", #nodesList)
        local s = string.format(fmt, num)

        for idx = 1, #nodesList do
            local index = tonumber(string.sub(s, idx, idx))
            nodesList[idx]:setIndex(index)
        end
    end

    -- 所有数字开始滚动
    function machine:start(callback)
        for i = 1, #nodesList do
            if i == #nodesList then
                nodesList[i]:start(callback)
            else
                nodesList[i]:start()
            end
        end
    end

    -- 获取当前倍数
    function machine:get_num()
        return multiple
    end

    -- 停止滚动
    function machine:stop_at(count, callback)
        multiple = count

        local fmt = string.format("%%0%dd", #nodesList)
        local s = string.format(fmt, count)

        for idx = #nodesList, 1, -1 do
            local actionList = {}
            table.insert(actionList, cc.DelayTime:create((#nodesList - idx) * 0.8 + 0.1))
            table.insert(actionList, cc.CallFunc:create(function()
                local index = tonumber(string.sub(s, idx, idx))
                nodesList[idx]:stop_at(index, function()
                    if idx == 1 then
                        local _ = callback and callback()
                    end
                end)
            end))
            nodesList[idx]:runAction(cc.Sequence:create(unpack(actionList)))
        end

        -- local function stop(idx)
        --     if nodesList[idx] then
        --         local actionList = {}
        --         table.insert(actionList, cc.DelayTime:create(math.random(0, 50) / 100))
        --         table.insert(actionList, cc.CallFunc:create(function()
        --             local index = tonumber(string.sub(s, idx, idx))
        --             nodesList[idx]:stop_at(index, function()
        --                 stop(idx - 1)
        --             end)
        --         end))
        --         machine:runAction(cc.Sequence:create(unpack(actionList)))
        --     else
        --         local _ = callback and callback()
        --     end
        -- end
        -- stop(#nodesList)
    end

    return machine
end

function CoinFundLayer:createSlotOne(height, ifMusic)
    local slot = cc.Node:create()

    local cardSize = ui.getImageSize("kfhd_24.png")
    local yOffset = cardSize.height + 40

    slot:setContentSize(cardSize.width, height)

    -- 初始化
    local data = {}
    for i = 0, 9 do
        data[i] = {
            value  = i,
            sprite = nil,
            posY   = (yOffset * i + height / 2) % (yOffset * 10),
        }
        -- 方框
        data[i].sprite = cc.Sprite:create("kfhd_24.png")
        data[i].sprite:setPosition(cardSize.width / 2, data[i].posY)
        slot:addChild(data[i].sprite)

        -- 数字
        local label = ui.newLabel{
            text        = tostring(i),
            font        = _FONT_PANGWA,
            size        = 38,
            needOutLine = true,
        }
        label:setPosition(cardSize.width / 2, cardSize.height / 2)
        data[i].sprite:addChild(label)
    end

    local totalC = yOffset * 10     --周长

    local math_abs = math.abs
    -- 更新位置
    local function distanceUpdate(distance)
        local middleOneOffset = 99999999
        local middleOneIndex = 0
        local halfCardHeight = cardSize.height / 2
        for i = 0, 9 do
            local y = data[i].posY
            y = (y - distance + totalC + halfCardHeight) % totalC - halfCardHeight

            data[i].posY = y

            local offset = math_abs(y - (height / 2))
            if offset < middleOneOffset then
                middleOneIndex = i
                middleOneOffset = offset
            end
        end

        return middleOneIndex
    end

    -- 运动模型
    local motionModel = require("TimedActivity.MovingModel").new()
    local stop_at_index = -1
    local stopped_callback = nil
    local check_index = -1
    local last_middle_index = -1
    local function onUpdate(delta)
        motionModel:time_passed(delta)
        local moved_distance = motionModel:get_distance()
        motionModel:set_distance(0)
        local middleOneIndex = distanceUpdate(moved_distance)

        -- 有变化时播放音效
        if last_middle_index ~= middleOneIndex and ifMusic then
            last_middle_index = middleOneIndex
            playEffect("sound_nuji_ok.mp3")
        end

        -- 上两个
        local frontOne = (middleOneIndex + 9) % 10
        data[frontOne].sprite:setPositionY(data[frontOne].posY)
        local frontTwo = (middleOneIndex + 8) % 10
        data[frontTwo].sprite:setPositionY(data[frontTwo].posY)

        -- 当前
        data[middleOneIndex].sprite:setPositionY(data[middleOneIndex].posY)

        -- 下一个
        local nextOne = (middleOneIndex + 1) % 10
        data[nextOne].sprite:setPositionY(data[nextOne].posY)
        local nextTwo = (middleOneIndex + 2) % 10
        data[nextTwo].sprite:setPositionY(data[nextTwo].posY)

        -- 别的
        -- ...已经移出视图范围不管

        if check_index ~= -1 then
            slot:setIndex(check_index)
            check_index = -1
            if ifMusic then
                playEffect("sound_nuji_ok.mp3")
            end
            if stopped_callback then
                stopped_callback()
                stopped_callback = nil
            end
        end

        -- 减速停止
        if stop_at_index >= 0 then
            local wait_check_index = stop_at_index

            local S = (data[stop_at_index].posY + totalC - height / 2) % totalC
            print("减速阶段 to:", wait_check_index)
            if S < 3 * yOffset then
                S = S + totalC
            end
            local a = motionModel:try_stop_at(S, 0)
            motionModel:ajust_speed(0, a, function()
                check_index = wait_check_index
            end)

            stop_at_index = - 1
        end
    end

    -- 运转
    function slot:start(callback)
        local vMax = yOffset * 5 -- 最大速度
        local a = yOffset * 6  -- 加速度

        slot:scheduleUpdateWithPriorityLua(onUpdate, 1)
        print("加速阶段")
        motionModel:ajust_speed(vMax, a, callback)
    end

    -- 停止
    function slot:stop_at(index, callback)
        stop_at_index = index
        stopped_callback = function()
            slot:unscheduleUpdate()
            local _ = callback and callback()
        end
    end

    -- 设置显示数字
    function slot:setIndex(index)
        for i = 0, 9 do
            data[i].posY = (((yOffset * (i - index)) + (height / 2) + totalC) % totalC)
            data[i].sprite:setPositionY(data[i].posY)
        end
        slot:unscheduleUpdate()
    end

    return slot
end

-- 创建记录列表
function CoinFundLayer:createInfoList(viewSize)
    local node = cc.Node:create()
    node:setContentSize(viewSize)

    -- 裁剪视图
    local tempNode = cc.Scale9Sprite:create("kfhd_24.png")
    tempNode:setPreferredSize(viewSize)
    tempNode:setAnchorPoint(cc.p(0, 0))
    tempNode:setPosition(cc.p(0, 0))
    local clipping = cc.ClippingNode:create(tempNode)
    node:addChild(clipping)

    -- 所有labelItem放在此节点上
    local labelParent = cc.Node:create()
    clipping:addChild(labelParent)

    -- 单条记录尺寸
    local labelSize = cc.size(viewSize.width, 30)
    -- 可显示最大数量
    local maxLabelInView = math.ceil(viewSize.height / labelSize.height)

    -- 获取保存保存的记录
    local allRecords_name = cache:get("CoinFundLayer.all_records_name") or {}
    local allRecords_indexByName = cache:get("CoinFundLayer.all_index_by_name") or {}

    -- 获取一条记录
    local function popOne()
        local name = allRecords_name[1]
        if name then
            table.remove(allRecords_name, 1)

            -- 如果剩余记录不多,重新将记录插入到最后
            if #allRecords_name < maxLabelInView * 3 then
                table.insert(allRecords_name, name)
            else
                allRecords_indexByName[name] = nil
            end
        end
        return name, allRecords_indexByName[name]
    end

    -- 保存所有label
    local allLabels = {}
    -- 是否正在滚动信息
    local running = false
    local function showOneRecord(initName, initMultiple)
        running = true
        cache:set("CoinFundLayer.last_time", os.time(), 0)

        -- 如果记录比label多则滚动
        if #allRecords_name > #allLabels then
            local name, multiple
            if initName and initMultiple then
                name, multiple = initName, initMultiple
            else
                name, multiple = popOne()
            end
            if name and multiple then
                -- PlayerName:玩家名,
                -- Multiple:收益倍数
                local label = ui.newLabel{
                    text = string.format(TR("{8A0604}%s{000000}获得{8A0604}%s{000000}倍收益"), name, multiple),
                    size = 18,
                }
                table.insert(allLabels, label)
                label:setAnchorPoint(cc.p(0, 0))
                labelParent:addChild(label)
                --[[
                -- 当#allLabels比maxLabelInView大时,将会被放置在视图之下
                -- 然后调用MoveBy移动到视图内
                --]]
                label:setPosition(0, (maxLabelInView - #allLabels) * labelSize.height)

                if not initName then
                    local actions = {}
                    if #allLabels > maxLabelInView then
                        -- 向上移动
                        table.insert(actions, cc.MoveBy:create(0.5, cc.p(0, labelSize.height)))
                    else
                        cache:set("CoinFundLayer.records_showing", #allLabels, 0)
                    end
                    -- 等待一秒
                    table.insert(actions, cc.DelayTime:create(1))
                    table.insert(actions, cc.CallFunc:create(function()
                        if #allLabels > maxLabelInView then
                            -- 删除移出视图外的label
                            while #allLabels > maxLabelInView do
                                allLabels[1]:removeFromParent(true)
                                table.remove(allLabels, 1)
                            end

                            -- 重设位置
                            labelParent:setPosition(0, 0)
                            local y = maxLabelInView * labelSize.height - labelSize.height
                            for i = 1, #allLabels do
                                allLabels[i]:setPosition(0, y)
                                y = y - labelSize.height
                            end
                        end
                        -- 显示下一条记录
                        cache:set("CoinFundLayer.records_showing", #allLabels, 0)
                        showOneRecord()
                    end))
                    labelParent:runAction(cc.Sequence:create(unpack(actions)))
                else
                    -- 初始化无动作
                    running = false
                end
            end -- End of 'if r'

            -- 返回,避免running被置为false
            return
        end -- End of 'if #allRecords_name > #allLabels'
        running = false
    end -- End of 'showOneRecord()'

    local lastTime = cache:get("CoinFundLayer.last_time")
    if lastTime then
        local timepassed = os.time() - lastTime
        local releave = cache:get("CoinFundLayer.records_showing") or 0
        -- 模拟后台滚动
        if timepassed < 300 then
            for i = 1, timepassed do
                popOne()
            end
        else
            while #allRecords_name > maxLabelInView * 3 do
                popOne()
            end
        end

        -- 需要直接显示的数量
        local shouldShow = releave + timepassed
        if shouldShow > maxLabelInView then
            shouldShow = maxLabelInView
        end

        for i = shouldShow-1, 0, -1 do
            local index = #allRecords_name - i
            if index > 0 then
                name = allRecords_name[index]
                showOneRecord(name, allRecords_indexByName[name])
            end
        end
    end
    cache:set("CoinFundLayer.all_records_name", allRecords_name, 0)
    cache:set("CoinFundLayer.all_index_by_name", allRecords_indexByName, 0)

    local isFirst = true
    -- 添加记录
    function node:appendInfo(infos)
        local myInfo = nil

        for i, v in ipairs(infos) do
            if not allRecords_indexByName[v.PlayerName] then
                allRecords_indexByName[v.PlayerName] = v.Multiple
                table.insert(allRecords_name, v.PlayerName)
            else
                -- 更新数据
                allRecords_indexByName[v.PlayerName] = v.Multiple
            end

            if (not isFirst) and (v.PlayerName == NetworkResData:getPlayerInfo().PlayerName) then
                -- 缓存自己的数据
                isFirst = false
                myInfo = v
            end
        end
        if myInfo ~= nil then
            -- 删除旧数据
            for i, name in ipairs(allRecords_name) do
                if name == myInfo.PlayerName then
                    table.remove(allRecords_name, i)
                    break
                end
            end

            -- 将自己的数据插入到最前面
            allRecords_indexByName[myInfo.PlayerName] = myInfo.Multiple
            table.insert(allRecords_name, 1, myInfo.PlayerName)
        end
        if not running then
            showOneRecord()
        end
    end

    return node
end

--[[-- * * * * * * 网络 * * * * * * --]]--
--[[
    Multiple:收益倍数,
    CoolTime:可收取时间,
    IfDraw:是否已领取收益,
    HarvestList:开奖(收获)记录
    {
        PlayerName:玩家名,
        Multiple:收益倍数
    }
--]]
function CoinFundLayer:refreshAllInfo(content, isAction, curMultiple)
    local function refreshInfo()
        local serverTime = NetworkResData:getCurrentTime()
        if content["CooledTime"] and serverTime < content["CooledTime"] then
            self.mBtnSet:setVisible(false)
            self.mBtnGet:setVisible(true)

            local tickCache = require("Common.TimeTickCache")

            tickCache:setTick("CoinFundLayer.CooledTime", content["CooledTime"] - serverTime)
        else
            self.mBtnSet:setVisible(content["IfDraw"])
            self.mBtnGet:setVisible(not content["IfDraw"])
        end

        -- 开奖记录
        if content["HarvestList"] then
            self.mInfoList:appendInfo(content["HarvestList"])
        end

        -- 是否有奖励
        local coinCount = 0
        local otherRewards = {}
        for _, v in pairs(content.BaseGetGameResourceList or {}) do
            for type, rewards in pairs(v) do
                for _, r in ipairs(rewards) do
                    if r.ResourceTypeSub == ResourcetypeSub.eGold then
                        coinCount = coinCount + r.Num
                    else
                        table.insert(otherRewards, r)
                    end
                end
            end
        end

        -- 展示奖励
        if coinCount > 0 or #otherRewards > 0 then
            local cardNodes = {}

            local coinCard = createCardNode({
                resourceTypeSub = ResourcetypeSub.eGold,
                modelId         = 0,
                num             = coinCount,
                cardShowAttrs   = {CardShowAttr.eNum, CardShowAttr.eBorder, },
            })
            table.insert(cardNodes, coinCard)

            for i, v in ipairs(otherRewards) do
                local card = createCardNode({
                    resourceTypeSub = v.ResourceTypeSub,
                    cardShowAttrs   = {CardShowAttr.eNum, CardShowAttr.eBorder, },
                    num             = v.Num,
                    modelId         = tonumber(v.ModelId)
                        or tonumber(v.modelId)
                        or tonumber(v.GoodsModelId)
                        or tonumber(v.HeroModelId)
                        or tonumber(v.EquipModelId)
                        or tonumber(v.TreasureModelId)
                        or tonumber(v.NewWraithModelId)
                        or tonumber(v.TreasureDebrisModelId)
                        or 0,
                })
                table.insert(cardNodes, card)
            end

            local messageBox = require("Common.MessageBoxLayer").new{
                bgImage        = "c_43.png",
                closeBtnImage  = "c_15.png",
                title          = TR("奖励"),
                middleBtnTitle = TR("确定"),
                DIYUiCallback  = function(target, bgSprite, bgSize)
                    -- 放置奖励
                    local xPos = bgSize.width / 2 - ((110 * #cardNodes) / 2) + 50
                    local xOffset = 110
                    for _, node in ipairs(cardNodes) do
                        node:setPosition(xPos, 230)
                        bgSprite:addChild(node)
                        xPos = xPos + xOffset
                    end

                    if curMultiple then
                        -- 获得收益倍数
                        local text = string.format(TR("恭喜获得{8A0604}%s{000000}倍收益"), curMultiple)
                        local label = ui.newLabel{
                            text  = text,
                            color = ColorList.ccBlack,
                            size  = 26,
                            x     = 130,
                            y     = 360,
                        }
                        label:setAnchorPoint(cc.p(0, 0.5))
                        bgSprite:addChild(label)
                    end

                    -- vip加成
                    local vipLv = NetworkResData:getPlayerInfo().Vip
                    local vipStr = vipLv > 10 and TR("超级会员") or TR("会员")
                    vipStr = vipStr.."{8A0604}"..tostring(vipLv > 10 and vipLv - 10 or vipLv)
                    require("Config.DaydayfundVipRelation")
                    if DaydayfundVipRelation.items[vipLv] and DaydayfundVipRelation.items[vipLv].mutipleR > 100 then
                        local text = string.format(TR("%s{000000}加成{8A0604}%s%%"), vipStr, (DaydayfundVipRelation.items[vipLv].mutipleR - 100))
                        local label = ui.newLabel{
                            text  = text,
                            color = ColorList.ccBlack,
                            size  = 26,
                            x     = 130,
                            y     = 310,
                        }
                        label:setAnchorPoint(cc.p(0, 0.5))
                        bgSprite:addChild(label)
                    end
                end,
            }
            self.mParams.parent:addChild(messageBox)
        end

        -- 刷新金币数量
        self.mParams.updateHandler()
        -- 刷新小红点
        self.mParams.bubbleHandler()
    end

    -- 收益倍数
    require("Config.DaydayfundModel")
    if content["Multiple"] then
        -- 倍数
        local multiple = tonumber(content["Multiple"])
        if multiple == 0 then
            multiple = 1
        end

        -- 金币数量
        local coinCount = DaydayfundModel.items[1].baseFund * multiple

        local diamondCount = 0
        if multiple % 10 == 8 then -- 末尾为8
            local otherRewardsList = AnalysisStrResList(DaydayfundModel.items[1].specialReward)
            for _, v in ipairs(otherRewardsList) do
                if v.resourcetypeSub == ResourcetypeSub.eDiamond then
                    diamondCount = diamondCount + v.count
                end
            end
        end
        self.mDiamondCountNode:setVisible(diamondCount > 0 and not content["IfDraw"])

        if not isAction then
            refreshInfo()
            self.mCoinCountNode:setValue(coinCount, false)
            self.mDiamondCountNode:setValue(diamondCount, false)
            self.mSlotMachine:set_number(tonumber(content["Multiple"]))
        else
            self.mSlotMachine:start()
            self.mSlotMachine:stop_at(tonumber(content["Multiple"]), function()
                refreshInfo()
                self.mCoinCountNode:setValue(coinCount)
                self.mDiamondCountNode:setValue(diamondCount)

                -- 提示获得的倍数
                local tickCache = require("Common.TimeTickCache")
                local tick = tickCache:getTick("CoinFundLayer.CooledTime")
                if tick ~= -1 and tick > 0 then
                    local str = formatTime(tick)
                    ui.showFlashView{
                        parent = self.mParams.parent,
                        text = string.format(TR("%s后可领取%s倍收益"), str, multiple)
                    }
                end
                Ctrl.blockTouch(false)
            end)
        end
    else
        refreshInfo()
    end
end

-- 请求当前信息
function CoinFundLayer:requestInfo()
    self.mParams.parent:newRequest({
        module   = "Daydayfund",
        method   = "GetInfo",
        callback = self.responseInfo,
        context  = self,
    })
end

function CoinFundLayer:responseInfo(ok, content)
    if not ok then return end

    self:refreshAllInfo(content)
end

-- 请求投入基金
function CoinFundLayer:requesetSetFund()
    local speed_ok = false
    self.mSlotMachine:start(function()
        speed_ok = true
    end)

    HttpRequest("Daydayfund", "Invest", nil, function(ret)
        if tolua.isnull(self) then
            return
        end
        if ret and ret.Status == 0 and ret.Value then
            -- 刷新金币数量
            self.mParams.updateHandler()
            -- 刷新小红点
            self.mParams.bubbleHandler()

            local function stop_slotmachine()
                if speed_ok then
                    -- isAction = true
                    self:refreshAllInfo(ret.Value, true)
                else
                    self:runAction(cc.Sequence:create(
                        cc.DelayTime:create(0.5),
                        cc.CallFunc:create(stop_slotmachine)
                    ))
                end
            end
            stop_slotmachine()
        else
            self.mSlotMachine:stop_at(0)
        end
    end)
end

-- 请求领取基金
function CoinFundLayer:requesetGetFund()
    self.mParams.parent:newRequest({
        module   = "Daydayfund",
        method   = "Harvest",
        callback = self.responseGetFund,
        context  = self,
    })
end

--
function CoinFundLayer:responseGetFund(ok, content)
    if not ok then return end

    self:refreshAllInfo(content, nil, self.mSlotMachine:get_num())
    self.mSlotMachine:set_number(0)
end

return CoinFundLayer
