--[[
-- 文件名：TreasureEnhanceLayer.lua
-- 描述：装备模块-宝物强化
-- 创建人：zhangwei
-- 创建时间：2014.07.31
--]]

require("Config.QualityModel")
require("Config.TreasureModel")
local Ctrl = require("Common.Ctrl")
local Equipment = require("Equipment.EquipmentCommon")


-- 检查数字是否小于0，是则：返回0
local checkNumber = Equipment.checkNumber
local FightattrKey = Equipment.FightattrKey

local TreasureEnhanceLayer = class("TreasureEnhanceLayer", function()
    return Ctrl.newNode()
end)

--[[
-- @param params= {
-- parent,
-- data,
-- enhancehandler,
-- }
--]]
function TreasureEnhanceLayer:ctor(params)
    self.parent = params.parent
    self.enhancehandler = params.enhancehandler
    self.data = params.data
    self.mEnhanceData = {data= NULL, totalExp = 0, goldCostVal= 0}


    -- 玩家基本信息
    self.mPlayerInfo = NetworkResData:getPlayerInfo()
    self.margin = 10

    local nodeSize = cc.size(550, 500)
    self:setContentSize(nodeSize)
    self.size = nodeSize

    self:initUI(self.data)
end

function TreasureEnhanceLayer:initUI(treasureObj)
    local parent = self
    local parentSize = parent:getContentSize()


    local titleNode = self:createTitleNode(treasureObj)
    titleNode:align(display.LEFT_TOP, 26, parentSize.height-4)
    parent:addChild(titleNode)


    -- 宝物基本属性
    local baseNode = self:createBaseNode(treasureObj)
    if baseNode then
        baseNode:align(display.LEFT_TOP, 18, parentSize.height - 90)
        parent:addChild(baseNode)
    end

    local relationInfo = ConfigFunc:getTreasureLvItem(treasureObj.TreasureModelId,treasureObj.Lv+1)
    if relationInfo then
        local actionNode = self:createActionNode(treasureObj)
        actionNode:align(display.LEFT_BOTTOM, 20, 10)
        parent:addChild(actionNode)
    else
        local actionNode = ui.newLabel({
            text= TR("已达最高等级"), font= _FONT_PANGWA, color= cc.c3b(0x83, 0x00, 0x0A), size= 28,
        })
        actionNode:setPosition(parentSize.width/2, 180)
        parent:addChild(actionNode)
    end
end

function TreasureEnhanceLayer:createTitleNode(treasureObj)
    local container = Ctrl.newNode()
    local nodeSize = cc.size(self.size.width, 90)
    container:setContentSize(nodeSize)

    -- 头像
    local equipNode = require("Common.CardNode").new({
        isBigCard = false,
        isTouchEnabled = false,
    })
    equipNode:setTreasure(treasureObj, {CardShowAttr.eBorder})
    equipNode:setPosition(50, 50)
    container:addChild(equipNode)

--    -- 星级
--    local starLvNode = Ctrl.newStarNode(treasureObj.quality)
--    starLvNode:setPosition(200, 30)
--    container:addChild(starLvNode)

    -- 名字
    local nameLabel = Ctrl.newNameLabel(treasureObj)
    nameLabel:setPosition(220, 70)
    container:addChild(nameLabel)
    self.mNameLabel = nameLabel

    -- 类型
    local typeLabel = ui.newLabel({
        text= ResourcetypeSubName[treasureObj.typeID],
        size= 22,
        color= cc.c3b(255, 255, 75),
        font= _FONT_PANGWA,
        needOutLine= true,
    })
    typeLabel:align(display.LEFT_CENTER, 340, 70)
    container:addChild(typeLabel)


    local currLvInfo = ConfigFunc:getTreasureLvItem(treasureObj.TreasureModelId, treasureObj.Lv)
    local nextLvInfo = ConfigFunc:getTreasureLvItem(treasureObj.TreasureModelId, treasureObj.Lv + 1)

    local value, max = 0, 0
    if nextLvInfo then
        value = treasureObj.EXP-currLvInfo.EXPTotal
        max = nextLvInfo.EXPTotal-currLvInfo.EXPTotal
    else
        value = treasureObj.EXP-currLvInfo.EXPTotal
        max = value
    end
    local expProgress = self:newProgressBar({value= value, max= max})
    expProgress:align(display.LEFT_BOTTOM, 240, 15)
    container:addChild(expProgress)
    self.mExpProgress = expProgress

    return container
end

function TreasureEnhanceLayer:newAttrLabel(treasureObj, key)
    local name = FightattrKey[key]
    local currinfo = ConfigFunc:getTreasureLvItem(treasureObj.TreasureModelId, treasureObj.Lv)
    local extraAttr = ConfigFunc:getTreasureExtraAttr(treasureObj.TreasureModelId)
--    local currinfo = ConfigFunc:getTreasureBaseViewItem(treasureObj.TreasureModelId, treasureObj.Lv)
    -- 基础属性显示内容为 模型表中的 属性于升级表中的属性和
    local value = (extraAttr[name] or 0) + (currinfo[name] or 0)
    if not value or value == 0 then
        return
    end

    name, value = Equipment.formatFightAttr(key, value)
    local container = Equipment.newAttr(name, value)

    container.key = key
    container.model = treasureObj
--    container.dataset = treasureObj:getLvRelation()

    function container:setPreview(level)
        if not level then
            self:setPlus()
            return
        end

        local key = self.key
        local name = FightattrKey[key]
        local value = 0

        local model = self.model
        local from, to = model.Lv, level

        from = ConfigFunc:getTreasureLvItem(treasureObj.TreasureModelId, from)[name]
        to = ConfigFunc:getTreasureLvItem(treasureObj.TreasureModelId, to)[name]

        if from and to then
            name, value = Equipment.formatFightAttr(key, to-from, true)
            self:setPlus(value)
        end
    end


    return container
end

--[[
-- @function 宝物-基础属性
--]]
function TreasureEnhanceLayer:createBaseNode(treasureObj)
    local margin = self.margin
    local container = Ctrl.newNode()
    local nodeSize = cc.size(self.size.width, 150)
    container:setContentSize(nodeSize)

    -- 分隔线
    local tempSprite = ui.newScale9Sprite("c_19.png")
    tempSprite:setContentSize(cc.size(nodeSize.width, 7))
    tempSprite:align(display.CENTER_TOP, nodeSize.width/2 - 14, nodeSize.height - 7)
    container:addChild(tempSprite)

    -- 基础属性Title
    local tempLabel = ui.newLabel({
        text = TR("基础属性:"),
        size = 22,
        font = _FONT_DEFAULT,
        align = ui.TEXT_ALIGN_LEFT,
        valign = ui.TEXT_VALIGN_CENTER,
    })
    tempLabel:setAnchorPoint(cc.p(0, 1))
    tempLabel:setPosition(cc.p(10, nodeSize.height - 15))
    container:addChild(tempLabel)

    -- 等级
    self.mLevelLabel = ui.newLabel({
        text= string.format(TR("等级：{06FF00}%d"), treasureObj.Lv),
        font= _FONT_DEFAULT,
        size= 20,
        needOutLine= true,
        align = ui.TEXT_ALIGN_CENTER,
        valign = ui.TEXT_VALIGN_CENTER,
--        dimensions = cc.size(nodeSize.width * 0.4, 30),
    })
    self.mLevelLabel:setAnchorPoint(cc.p(0, 0.5))

    -- 属性列表控件
    local attrlist = {
        Fightattr.eHP, Fightattr.eAP, Fightattr.eDEF, Fightattr.eHIT, Fightattr.eDOD, Fightattr.eCRI, Fightattr.eTEN,
        Fightattr.eBLO, Fightattr.eBOG, Fightattr.eCRID, Fightattr.eTEND, Fightattr.eAPR, Fightattr.eHPR,
    }

    self.mAttrNodes = {}
    for i, v in ipairs(attrlist) do
        local item = self:newAttrLabel(treasureObj, v)
        if item then
            table.insert(self.mAttrNodes, item)
        end
    end

    local tempList = clone(self.mAttrNodes)
    table.insert(tempList, 1, self.mLevelLabel)
    local baseNode = Ctrl.tableLayout({
        nodes= tempList, size= cc.size(nodeSize.width - 50, 0),
        padding= {left= 0, top=0, right= 0, bottom = -3},
        row= 0, col= 2, align= display.LEFT_CENTER,
    })
    baseNode:align(display.LEFT_TOP, 30, nodeSize.height - 40)
    container:addChild(baseNode)

    -- 解锁属性
    local tempActiveAttr = ConfigFunc:getTreasureLvActiveItem(treasureObj.TreasureModelId, treasureObj.Lv)
    if #tempActiveAttr ~= 0 then
        -- 解锁属性Title
        tempLabel = ui.newLabel({
            text = TR("解锁属性:"),
            size = 22,
            font = _FONT_DEFAULT,
            align = ui.TEXT_ALIGN_LEFT,
            valign = ui.TEXT_VALIGN_CENTER,
        })
        tempLabel:setAnchorPoint(cc.p(0, 1))
        tempLabel:setPosition(cc.p(10, nodeSize.height - 110))
        container:addChild(tempLabel)

        -- 解锁属性内容
        local unlockLabelList = {}
        for index, itemV in pairs(tempActiveAttr) do
            local isUnlock = treasureObj.Lv >= itemV.needLV
            local tempFormatStr = isUnlock and "{FFFFFF}%s:{00FF00}%s" or "{585045}%s:%s"
            local tempList = ConfigFunc:getTreasureLvActiveViewItem(itemV)

            local tempAttr = ""
            for i, item in pairs(tempList) do
                local tempStr = string.format(tempFormatStr, item.name, item.value)
                tempAttr = tempAttr .. tempStr
            end
            local lockHint = isUnlock and string.format(TR("{FFFFFF}(%d级 已解锁)"), itemV.needLV) or string.format(TR("{585045}(%d级解锁)"), itemV.needLV)
            local tempLabel = ui.newLabel({
                text = string.format("%s  %s", tempAttr, lockHint),
                font = _FONT_DEFAULT,
                size = 20,
                align = ui.TEXT_ALIGN_LEFT,
                valign = ui.TEXT_VALIGN_CENTER,
                dimensions = cc.size(nodeSize.width, 30)
            })
            table.insert(unlockLabelList, tempLabel)
        end

        local unlockNode = Ctrl.linearLayout({nodes= unlockLabelList, direction= "vertical", margin= -2})
        unlockNode:align(display.LEFT_TOP, 30, nodeSize.height - 135)
        container:addChild(unlockNode)
    end

    return container
end

function TreasureEnhanceLayer:createActionNode(treasureObj)
    local margin = self.margin
    local container = Ctrl.newNode()
    local nodeSize = cc.size(self.size.width, 0)


    -- 边框
    local frameSize = cc.size(nodeSize.width, 7)
    local frameSprite = ui.newScale9Sprite("c_19.png")
    frameSprite:setContentSize(frameSize)
    nodeSize.height = nodeSize.height + frameSize.height + margin


    local function capPreviewExp(rawExp)
        local expVal = math.max(0, tonumber(rawExp) or 0)
        local pLv = tonumber(NetworkResData:getPlayerAttr(ResourcetypeSub.eLv)) or (treasureObj.maxLV or 0)
        local capLv = math.min(treasureObj.maxLV or 0, pLv)
        if capLv > 0 then
            local maxLvInfo = ConfigFunc:getTreasureLvItem(treasureObj.TreasureModelId, capLv)
            if maxLvInfo and maxLvInfo.EXPTotal then
                local needExp = math.max(0, maxLvInfo.EXPTotal - (treasureObj.EXP or 0))
                if needExp > 0 and expVal > needExp then
                    return needExp
                end
            end
        end
        return expVal
    end

    -- 强化材料宝物
    local nodes = {}
    local choiceConfig = {
        choice = "enhance",
        object = self,
        includeTypes= {treasureObj.typeID},
        excludeList = {treasureObj.Id},
        selectedList = self.mEnhanceData.data,
        returnCallback = function(list, totalExp)
            local cappedExp = capPreviewExp(totalExp)
            self.mEnhanceData.data = list
            self.mEnhanceData.totalExp = cappedExp
            self.mEnhanceData.goldCostVal = cappedExp * 1
            self:reloadData(true)
        end,
    }
    for i=1, 5 do
        local item = Equipment.newPickCard(choiceConfig)
        table.insert(nodes, item)
    end

    local itemList = Ctrl.linearLayout({
        nodes= nodes, direction= "horizontal", margin= 10
    })
    local itemSize = itemList:getContentSize()
    nodeSize.height = nodeSize.height + itemSize.height + margin
    self.mEquipList = nodes


    nodeSize.height = nodeSize.height + 100
    container:setContentSize(nodeSize)


    local offset = nodeSize.height-frameSize.height
    frameSprite:align(display.CENTER_TOP, nodeSize.width/2-14, offset)
    container:addChild(frameSprite)

    offset = offset - itemSize.height - margin
    itemList:align(display.CENTER_BOTTOM, nodeSize.width/2-14, offset)
    container:addChild(itemList)


    -- 消耗
    local consumeLabel = ui.newLabel({
        text = TR("消耗："), size = 22, color= ColorList.ccWhite, needOutLine= true,
    })
    consumeLabel:align(display.LEFT_CENTER, nodeSize.width/2-220, 90)
    container:addChild(consumeLabel)

    -- 金币
    local goldCost = self.mEnhanceData.goldCostVal
    local expValue = self.mEnhanceData.totalExp

    local goldNode = Ctrl.newCountNode({
        type= ResourcetypeSub.eGold,
        value= goldCost,
        size= 22,
        color= ColorList.ccWhite,
        outline = true,
    })
    goldNode:align(display.LEFT_CENTER, nodeSize.width/2-155, 90)
    container:addChild(goldNode)
    self.mGoldNode = goldNode

    -- 获取经验
    local obtainExpLabel = ui.newLabel({
        text = TR("获得经验："), size = 22, color= ColorList.ccWhite, needOutLine= true,
    })
    obtainExpLabel:align(display.LEFT_CENTER, nodeSize.width/2+40, 90)
    container:addChild(obtainExpLabel)

    local expValLabel = ui.newLabel({
        text = expValue, size = 22, color= ColorList.ccGreen, needOutLine= true,
    })
    expValLabel:align(display.LEFT_CENTER, nodeSize.width/2+156, 90)
    container:addChild(expValLabel)
    self.mExpLabel = expValLabel


    -- 一键添加
    local batchAddBtn = ui.newButton({
        normalImage = "c_7.png",
        text = TR("一键添加"),
        clickAction = function()
            if treasureObj.maxLV == 0 then return end
            if treasureObj.Lv >= treasureObj.maxLV then
                ui.showFlashView(TR("已达到最高等级"))
                return
            end
            local explist = {}
            local totalExp = 0
            for _, treasureItem in ipairs(self:getOnekeyList()) do
                if #explist >= 5 then break end
                local isExpBank = (treasureItem.maxLV == 0)
                local stackNum = isExpBank and 1 or math.max(1, tonumber(treasureItem.Num) or 1)
                local take = math.min(5 - #explist, stackNum)
                local expPerCopy = (treasureItem.baseExp or 0) + (treasureItem.EXP or 0)
                for _ = 1, take do
                    totalExp = totalExp + expPerCopy
                    table.insert(explist, treasureItem)
                end
            end

            if totalExp > 0 then
                local cappedExp = capPreviewExp(totalExp)
                self.mEnhanceData.data = explist
                self.mEnhanceData.totalExp = cappedExp
                self.mEnhanceData.goldCostVal = cappedExp * 1
                self:reloadData(true)
            else
                ui.showFlashView(TR("没有可添加的强化材料"))
            end
        end
    })
    batchAddBtn:setPosition(264, 40)
    container:addChild(batchAddBtn)

    -- Cường hóa tối đa (tự động tiêu hao bảo vật EXP & bảo vật sạch Lục/Lam để lên cấp tối đa)
    local enhanceMaxBtn = ui.newButton({
        normalImage = "c_7.png",
        text = "C.Hóa Tối Đa",
        fontSize = 21,
        clickAction = function()
            if treasureObj.maxLV == 0 then
                ui.showFlashView(TR("宝物不能强化"))
                return
            end
            if treasureObj.Lv >= treasureObj.maxLV then
                ui.showFlashView(TR("已达到最高等级"))
                return
            end
            self:requestTreasureEnhanceMax(treasureObj["Id"])
        end
    })
    enhanceMaxBtn:setPosition(92, 40)
    container:addChild(enhanceMaxBtn)

    -- 强化按钮
    local enhanceBtn = ui.newButton({
        normalImage = "c_7.png",
        text = TR("强化"),
        clickAction = function()
            if #self.mEnhanceData.data == 0 then
                return
            end

            local curGold = NetworkResData:getPlayerAttr(ResourcetypeSub.eGold) or 0
            if treasureObj.maxLV == 0 then
                ui.showFlashView(TR("宝物不能强化"))
            elseif treasureObj.Lv >= treasureObj.maxLV  then
                ui.showFlashView(TR("已达到最高等级"))
            elseif (self.mEnhanceData.goldCostVal or 0) > curGold then
                showGoldNotEnough()
            else
                self:enhanceTreasure(treasureObj)
            end
        end
    })
    enhanceBtn:setPosition(436, 40)
    container:addChild(enhanceBtn)

    return container
end

function TreasureEnhanceLayer:newProgressBar(params)
    local container = Ctrl.newNode()
    local nodeSize = cc.size(215, 30)
    container:setContentSize(nodeSize)


    -- 进度条的背景
    local progressBkg = ui.newSprite("dz_2.png")
    local backSize = progressBkg:getContentSize()
    progressBkg:align(display.RIGHT_CENTER, nodeSize.width, nodeSize.height/2-2)
    container:addChild(progressBkg)


    -- 副进度条
    local blinkAction = cc.RepeatForever:create(cc.Sequence:create({
        cc.FadeTo:create(0.6, 80), cc.FadeTo:create(0.6, 255)
    }))


    local progressBar2 = ui.newLoadingBar("dz_1.png")
    progressBar2:setVisible(false)
    progressBar2:setColor(cc.c3b(0, 255, 0))
    progressBar2:align(display.CENTER, backSize.width/2-2, backSize.height/2+2)
    progressBar2:runAction(blinkAction)
    progressBkg:addChild(progressBar2, 1)
    container.bar2 = progressBar2


    -- 主进度条
    local progressBar1 = ui.newLoadingBar("dz_1.png")
    progressBar1:align(display.CENTER, backSize.width/2-2, backSize.height/2+2)
    progressBkg:addChild(progressBar1, 2)
    container.bar1 = progressBar1


    -- 进度标签
    local progressLabel = ui.newLabel({
        text= "0%%", color= ColorList.ccGreen, size= 24, needOutLine= true,
    })
    progressLabel:align(display.LEFT_CENTER, 210, nodeSize.height/2)
    container:addChild(progressLabel, 4)
    container.label = progressLabel


    -- set method
    function container:setValue(value, max, callback)
        if type(max) == "function" then
            callback = max
            max = self.max
        end
        if value > max then max = value end

        if callback then
            local curr = self.value / self.max
            local ratio = value / max
            self.bar1:setVisible(false)

            self.bar2:setPercent(ratio * 100)
            self.bar2:setVisible(true)

            self.label:setString(string.format("%d%%", value/max*100))

            callback()
        else
            local ratio = value / max

            self.bar1:setPercent(ratio * 100)
            self.bar2:setVisible(false)

            self.label:setString(string.format("%d%%", value/max*100))

            self.value = value
            self.max = max
        end
    end

    container:setValue(params.value or 0, params.max or 0)

    return container
end


-- 获取一键添加的宝物集合
function TreasureEnhanceLayer:getOnekeyList()
    local treasureObj = self.data
    local dataset = {}
    local bagObj = self.parent._slotlist

    local filterhandler = Equipment.filter({
        typelist= {treasureObj.typeID},
        -- Chỉ loại trừ chính bảo vật đang cường hóa; cho phép tự động thêm cả Sách/Thú Lục (14010501/02, 14020501/02) & Lam (colorLV < 4)
        excludelist= {treasureObj.Id},
        basis= true,
    })

    -- exp
    for i, v in ipairs(bagObj.explist) do
        if v.typeID == treasureObj.typeID then
            table.insert(dataset, v)
        end
    end

    -- treasure (Lục/Lam sạch)
    for _, v in ipairs(bagObj.baglist) do
        if filterhandler(v) and (v.Step or 0) == 0 and (v.Lv or 0) == 0 then
            table.insert(dataset, v)
        end
    end

    -- Fallback: nếu hết sạch Bảo Vật EXP & Lục/Lam, tự thêm Bảo Vật Tím sạch (colorLV == 4, chưa nâng cấp/bậc)
    -- (nút C.Hóa sẽ hỏi xác nhận trước khi nuốt đồ phẩm chất cao)
    if #dataset == 0 then
        for _, v in ipairs(bagObj.baglist) do
            if v.TreasureModelId and v.typeID == treasureObj.typeID and v.Id ~= treasureObj.Id
                and (v.Step or 0) == 0 and (v.Lv or 0) == 0 then
                local _, colorLV = Equipment.getQualityLevel(v.quality)
                if colorLV == 4 then
                    table.insert(dataset, v)
                end
            end
        end
    end

    if #dataset > 1 then
        table.sort(dataset, function(_a, _b)
            local isExp1 = Equipment.isTreasureExp(_a)
            local isExp2 = Equipment.isTreasureExp(_b)

            if isExp1 or isExp2 then
                if isExp1 and isExp2 then
                    return (_a.quality or 0) > (_b.quality or 0)
                elseif isExp1 then
                    return true
                else
                    return false
                end
            else
                return (_a.quality or 0) > (_b.quality or 0)
            end
        end)
    end

    return dataset
end


function TreasureEnhanceLayer:getMaterialList()
    local treasureObj = self.data
    local dataset = {}
    local bagObj = self.parent._slotlist

    local filterhandler = Equipment.filter({
        typelist= {treasureObj.typeID},
        excludelist= {treasureObj.Id},
        --basis= true,
    })

    -- exp
    for i, v in ipairs(bagObj.explist) do
        if v.typeID == treasureObj.typeID then
            table.insert(dataset, v)
        end
    end

    -- treasure
    for _, v in ipairs(bagObj.baglist) do
        if filterhandler(v) then
            table.insert(dataset, v)
        end
    end

    return dataset
end

function TreasureEnhanceLayer:setPreviewState(toExp)
    local fromLv = self.data.Lv
    local toLv = 0
    local tempEXP = toExp
    local expR =  self.data.expR

    if tempEXP >= ConfigFunc:getTreasureLvItem(self.data.TreasureModelId, self.data.maxLV).EXPTotal then
        toLv = self.data.maxLV
    else
        toLv = fromLv
        for i = self.data.Lv + 1, self.data.maxLV do
            if ConfigFunc:getTreasureLvItem(self.data.TreasureModelId, i).EXPTotal > tempEXP then
                toLv = i - 1
                break
            end
        end
    end

    if toLv >= self.data.maxLV then
        --进度条显示
        self.mExpProgress:setValue(100, 100, nil)
    else
        local curLvExp = ConfigFunc:getTreasureLvItem(self.data.TreasureModelId, toLv).EXPTotal
        local nextLvExp = ConfigFunc:getTreasureLvItem(self.data.TreasureModelId, toLv + 1).EXPTotal
        local curExpValue = math.max(0, tempEXP - curLvExp)
        local nextExpValue = math.max(1, nextLvExp - curLvExp)
        --进度条显示
        self.mExpProgress:setValue(curExpValue, nextExpValue, nil)
    end


    --进度条的设置

    local format = TR("等级：{06FF00}%d")
    if fromLv < toLv then
        local duration = 0.6
        local blinkAction = cc.RepeatForever:create(cc.Sequence:create({
            cc.FadeTo:create(duration, 80),
            cc.CallFunc:create(function()
                self.mLevelLabel:setString(string.format(format, toLv))
            end),
            cc.FadeTo:create(duration, 255), cc.FadeTo:create(duration, 80),
            cc.CallFunc:create(function()
                self.mLevelLabel:setString(string.format(format, fromLv))
            end),
            cc.FadeTo:create(duration, 255),
        }))

        self.mLevelLabel:stopAllActions()
        self.mLevelLabel:runAction(blinkAction)

        for i, v in ipairs(self.mAttrNodes) do
            v:setPreview(toLv)
        end
    else
        self.mLevelLabel:stopAllActions()
        self.mLevelLabel:setString(string.format(format, fromLv))

        for i, v in ipairs(self.mAttrNodes) do
            v:setPreview()
        end
    end
end


function TreasureEnhanceLayer:reloadData(preview)
    if preview then
        local enhanceData = self.mEnhanceData
        --if enhanceData.totalExp > 0 then
            local obtainExp = enhanceData.totalExp
            local enhanceCost = enhanceData.goldCostVal
            local totalExp = self.data.EXP + obtainExp

            self:setPreviewState(totalExp)

            self.mExpLabel:setString(obtainExp)
            self.mGoldNode:setValue(enhanceCost, false)
        --end
        self:loadEnhanceList()
    else
        self.mEnhanceData.data = NULL
        self.mEnhanceData.totalExp = 0
        self.mEnhanceData.goldCostVal = 0

        self:removeAllChildren()
        self:initUI(self.data)
    end
end


function TreasureEnhanceLayer:loadEnhanceList()
    local equipList = self.mEquipList
    local dataset = self.mEnhanceData.data

    for i, v in ipairs(equipList) do
        local model = dataset[i]
        v:setModel(model)
    end
end


--强化宝物
function TreasureEnhanceLayer:enhanceTreasure(treasureObj)
    local treasureId = treasureObj["Id"]

    local notice = false
    for _, item in ipairs(self.mEnhanceData.data) do
        local model = QualityModel.items[item.quality]
        if model and model.colorLV and model.colorLV >= 4 and not Equipment.isTreasureExp(item) then
            notice = true
        end
    end

    if notice then
        Ctrl.showMessageBox({
            text= TR("材料中存在高品质宝物，确认要吞噬吗？"),
            callback= function()
                self:requestTreasureEnhance(treasureId, self.mEnhanceData.data)
            end,
        })
    else
        self:requestTreasureEnhance(treasureId, self.mEnhanceData.data)
    end
end


function TreasureEnhanceLayer:requestTreasureEnhance(entityId, materials)
    self.animateObj = copyTable(self.data)
    self.parent:requestTreasureEnhance(entityId, materials)
end

function TreasureEnhanceLayer:requestTreasureEnhanceMax(entityId)
    self.animateObj = copyTable(self.data)
    self.parent:requestTreasureEnhanceMax(entityId)
end

function TreasureEnhanceLayer:handleRequest(retVal)
    local size = type(self.mEnhanceData.data) == "table" and #self.mEnhanceData.data or 0
    -- Clear selected materials immediately so double-clicking cannot resubmit consumed IDs
    self.mEnhanceData.data = NULL
    self.mEnhanceData.totalExp = 0
    self.mEnhanceData.goldCostVal = 0

    local finished = false
    local function finishReload()
        if finished or tolua.isnull(self) then return end
        finished = true
        self:reloadData()
    end

    if size <= 0 then
        playEffect("sound_zb_jinjie.mp3")
        if self.animateObj and self.data and (self.data.Lv or 0) > (self.animateObj.Lv or 0) then
            Equipment.showEnhanceView(self.animateObj, self.data.Lv - self.animateObj.Lv)
        end
        finishReload()
        return
    end

    local baoStarted = false
    local function playBao()
        if baoStarted or tolua.isnull(self) then return end
        baoStarted = true
        ui.newEffect({
            parent = self,
            effectName = "effect_ui_baowuqianghua",
            animation = "bao",
            position = cc.p(80, 452),
            endRelease = true,
            completeListener = finishReload,
            endListener = finishReload,
        })

        playEffect("sound_zb_jinjie.mp3")
        if self.animateObj and self.data and (self.data.Lv or 0) > (self.animateObj.Lv or 0) then
            Equipment.showEnhanceView(self.animateObj, self.data.Lv - self.animateObj.Lv)
        end
    end

    local trigger = Ctrl.wait("event", size, playBao)

    local x, y = 80, 165
    for i = 1, size do
        local fired = false
        local function onOneDone()
            if fired then return end
            fired = true
            trigger()
        end
        ui.newEffect({
            parent = self,
            effectName = "effect_ui_baowuqianghua",
            animation = "xishou",
            position = cc.p(x, y),
            endRelease = true,
            completeListener = onOneDone,
            endListener = onOneDone,
        })
        x = x + 100
    end

    -- Safety fallback in case Spine effect events are skipped/interrupted
    self:runAction(cc.Sequence:create({
        cc.DelayTime:create(1.2),
        cc.CallFunc:create(finishReload),
    }))
end


return TreasureEnhanceLayer
