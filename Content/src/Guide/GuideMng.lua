--[[
    文件名：GuideMng
	描述：新手引导管理对象
	创建人：liaoyuangang
	创建时间：2014.10.08
-- ]]

require("Config.GuideRelation")

GUIDEOFF = false

GuideMng = {}
GuideMng.LimittedBounty = 10000000
GuideMng.TimedSpike     = 20000000
GuideMng.mainGuideId = 1  -- 强制引导的引导Id

GuideMng.statisticsGuideId = 999999 -- 统计引导步骤，主要用于主引导之前的一些玩家操作。
-- 统计引导步骤枚举，主要用于主引导之前的一些玩家操作。
StatisticsGuide = {
    ePlayAnimation = 1, -- 进入开场动画
    eFirstFight = 2, -- 进入第一场战斗
}

-- 初始化新手引导管理对象
function GuideMng:initGuidMng()
    -- 引导中EventId对应的引导步骤对照表
    if not self.mEventIdMap then
        self.mEventIdMap = {}
        for guideId, guideItem in pairs(GuideRelation.items) do
            self.mEventIdMap[guideId] = {}
            for index, item in pairs(guideItem) do
                if GuideEventModel.items[item.eventID] then
                    GuideEventModel.items[item.eventID].step = item
                end
                self.mEventIdMap[guideId][item.eventID] = item.ordinal
            end
        end
    end

    local pInfo = NetworkResData:getPlayerInfo()
    if not pInfo or not pInfo.Lv then
        return
    end
    local playerLv = pInfo.Lv
    -- 等级对应的引导Id表
    if not self.mLevelGuideIdMap then
        self.mLevelGuideIdMap = {}
        self.mAppendGuideIdMap = {}
        for guideId, item in pairs(GuideRelation.items) do
            local tempType = item[1] and item[1].triggerTypeEnum or 0
            local tempConfig = item[1] and item[1].triggerConfig or ""
            if tempType == GuideTriggerType.eLv and tempConfig ~= "" then
                local tempLv = tonumber(tempConfig)
                if playerLv <= tempLv then
                    self.mLevelGuideIdMap[tempLv] = guideId
                end
            elseif tempType == GuideTriggerType.eAppend and tempConfig ~= "" then
                local tempLv = tonumber(tempConfig)
                if playerLv <= tempLv then
                    self.mLevelGuideIdMap[tempLv] = guideId
                else
                    self.mAppendGuideIdMap[tempLv] = guideId
                end
            end
        end
    end

    -- 特殊引导表
    if not self.mSpecialGuideMap then
        self.mSpecialGuideMap = {}
        for guideId, item in pairs(GuideRelation.items) do
            local tempType = item[1] and item[1].triggerTypeEnum or 0
            if tempType == GuideTriggerType.eSpecial then
                table.insert(self.mSpecialGuideMap, guideId)
            end
        end
    end

    local playerId = NetworkResData:getPlayerInfo().PlayerId
    self.mGuideData = {}

    local serverData = NetworkResData:getGuideInfo() or {}
    local localData = LocalData:getGuideData(playerId) or {}

    for _, item in pairs(localData) do
        local tempItem = {}
        tempItem.guideId = item.guideId
        tempItem.ordinal = item.ordinal
        self.mGuideData[tempItem.guideId] = tempItem
    end

    for guideId, ordinal in pairs(serverData) do
        local tempItem = self.mGuideData[guideId]
        if not tempItem then
            local tempItem = {}
            tempItem.guideId = guideId
            tempItem.ordinal = ordinal
            self.mGuideData[guideId] = tempItem
        else
            tempItem.ordinal = math.max(tempItem.ordinal, ordinal)
        end
    end

    local mainEntry = self.mGuideData[self.mainGuideId]
    self.mAllSkipped = (GUIDEOFF == true) or (mainEntry and (tonumber(mainEntry.ordinal) or 0) >= 999) or false
end

function GuideMng:isAllSkipped()
    if GUIDEOFF == true or self.mAllSkipped then
        return true
    end
    local mainEntry = self.mGuideData and self.mGuideData[self.mainGuideId]
    if mainEntry and (tonumber(mainEntry.ordinal) or 0) >= 999 then
        self.mAllSkipped = true
        return true
    end
    return false
end

function GuideMng:skipAllGuides()
    self.mAllSkipped = true
    self.mGuideData = self.mGuideData or {}
    local pInfo = NetworkResData and NetworkResData:getPlayerInfo()
    local playerId = pInfo and pInfo.PlayerId

    local function markDone(gid)
        if not gid then return end
        self.mGuideData[gid] = { guideId = gid, ordinal = 999 }
        if playerId and LocalData and LocalData.saveGuideData then
            LocalData:saveGuideData(playerId, gid, 999)
        end
    end

    markDone(self.mainGuideId)
    markDone(self.statisticsGuideId)
    if GuideRelation and GuideRelation.items then
        for gid, _ in pairs(GuideRelation.items) do
            markDone(gid)
        end
    end

    if playerId then
        AddCommitGuideData(self.mainGuideId, 999)
        HttpRequest("Player", "AlterPlayerStepCount", {self.mainGuideId, 999}, function() end)
    end
end

-- 引导步骤移到下一步
function GuideMng:addGuideOrdinal(guideId)
    local tempGuide = self.mGuideData[guideId]
    local newOrdinal = tempGuide and tempGuide.ordinal and tempGuide.ordinal + 1 or 2
    self:setGuideOrdinal(guideId, newOrdinal)
end

-- 把引导指定到某一步
function GuideMng:setGuideOrdinal(guideId, ordinal)
    local tempGuide = self.mGuideData[guideId]
    if tempGuide then
        tempGuide.ordinal = ordinal
    else
        tempGuide = {}
        tempGuide.guideId = guideId
        tempGuide.ordinal = ordinal
        self.mGuideData[guideId] = tempGuide
    end

    -- 保持引导步骤
    self:saveGuideOrdinal(guideId, ordinal)
end

-- 保存引导步骤
function GuideMng:saveGuideOrdinal(guideId, ordinal)
    local playerId = NetworkResData:getPlayerInfo().PlayerId
    -- 保存到本地文件
    LocalData:saveGuideData(playerId, guideId, ordinal)
    -- 不需立即提交到服务器，等下一次请求服务器接口是，顺带把数据传递上去。
    AddCommitGuideData(guideId, ordinal)
    if self.mGuideData then
        self.mGuideData[guideId] = {
            guideId = guideId,
            ordinal = ordinal,
        }
    end

    -- 保存到服务器
    -- 主引导之前的引导步骤和特殊引导立即上传到服务器
    if guideId == GuideMng.statisticsGuideId or self:isSpecialGuide(guideId) then
        HttpRequest("Player", "AlterPlayerStepCount", {guideId, ordinal}, function(retValue)
            -- Todo
        end)
    else
        AddCommitGuideData(guideId, ordinal)
    end
end

-- 通过事件Id把引导指定到某一步
function GuideMng:setGuideOrdinalByEventId(guideId, eventId)
    local newOrdinal = self.mEventIdMap[guideId] and self.mEventIdMap[guideId][eventId] or nil

    if newOrdinal then
        self:setGuideOrdinal(guideId, newOrdinal)
    end
end

-- 获取某引导的当前步骤
function GuideMng:getGuideOrdinal(guideId)
    if guideId == self.mainGuideId then
        if NetworkResData:getPlayerInfo().Lv >= 7 then
            GuideMng:setGuideOrdinal(1, 919)   -- Todo
            return nil
        end
    end

    local tempGuide = self.mGuideData and self.mGuideData[guideId]

    return tempGuide and tempGuide.ordinal or 1
end

--  获取某事件Id对应的步骤
function GuideMng:getEventIdOrdinal(guideId, eventId)
    return self.mEventIdMap[guideId] and self.mEventIdMap[guideId][eventId] or 0
end

-- 纠正强制引导的引导步骤
function GuideMng:correctMainGuideOrdinal()
    local function nodeIsPassed(nodeIndex)
        if type(self.mNodeList) ~= "table" or #self.mNodeList == 0 then
            return false
        end
        local nodeID = nodeIndex
        local maxData = self.mNodeList[#self.mNodeList]
        if maxData and (maxData.NodeModelId or 0) > nodeID then
            return true
        end
        local tempData = self.mNodeList[nodeIndex]
        return tempData and tempData.Flag == 2
    end

    -- 上阵学员的数量
    local heroCount = #NetworkResData:getHeroList()

    local eventId = self:getGuideEventID(self.mainGuideId)
    local newEventId = eventId
    --- 战斗关卡相关
    if eventId == 10213
        or eventId == 10212
        or eventId == 113   -- 箭头指向第1关
        or eventId == 1132 -- 无箭头，小精灵展示
        or eventId == 114  --  箭头指向结算界面的确定按钮
        or eventId == 115 -- 箭头指向恭喜升级的确定按钮（2级）
        or eventId == 1231 -- 箭头指向“队伍”快捷按钮，默认处于装备页面（主角）
        or eventId == 1232 -- 箭头指向武器装备位
        or eventId == 1233 -- 箭头指向获得武器后方的穿戴按钮
        or eventId == 1234 -- 箭头指向“强化”按钮
        or eventId == 1235 -- 箭头指向下方的装备“强10次”按钮
        or eventId == 1236 --	指头装备界面右上角的关闭按钮，返回节点选择界面
      then
        if nodeIsPassed(1111) then
            newEventId = 103
        else
            newEventId = 10211
        end
    elseif eventId == 116 -- 箭头指向第2关战斗按钮
            or eventId == 117 -- 箭头指向结算界面的确定按钮
            or eventId == 118 -- 箭头指向恭喜升级的确定按钮（3级）
            or eventId == 1182 then -- 点击宝箱界面的确定按钮（新增）
        if nodeIsPassed(1112) then
            newEventId = 1181
        else
            newEventId = 116
        end
    elseif eventId == 1237 -- 箭头指向“队伍”快捷按钮，默认锁定在主角页面
            or eventId == 1238 -- 箭头指向头部装备位
            or eventId == 1239 -- 箭头指向获得头部装备后方的穿戴按钮
            or eventId == 1242 then -- 指头装备界面右上角的关闭按钮，返回节点选择界面

        if nodeIsPassed(1112) then
            if eventId == 1242 then
                newEventId = 119
            else
                newEventId = 1237
            end
        else
            newEventId = 116
        end
    elseif eventId == 119       -- 箭头指向第3关战斗按钮
            or eventId == 7600 then --  箭头指向结算界面的确定按钮。
        if nodeIsPassed(1113) then
            local tempCount = NetworkResData:getRedDotInfoById(ModuleSub.eEquip)
            if tempCount == 1 then
                -- 如果第三关已通过，有可合成的装备
                newEventId = 7601
            else
                -- 如果第三关已通过，但没有可合成的装备
                newEventId = 76001
            end
        else
            newEventId = 119
        end
    elseif eventId == 76001 then --  给予玩家五个白色品质项链
        if not nodeIsPassed(1113) then
            -- 如果第三关没有通过
            newEventId = 119
        end
    elseif eventId == 7601  --	箭头指向“锻造”快捷按钮，进入“合成”页面。
            or eventId == 7602  --	箭头指向“一键放入”按钮。
            or eventId == 7603  --	箭头指向“合成”按钮
            or eventId == 7604  --	箭头指向弹出的确认框中的“确定”按钮
            or eventId == 7605  --	箭头指向合成面板上的“装备”快捷按钮，进入装备页面。
            or eventId == 7606  --	箭头指向“一键装备”按钮
            or eventId == 76061 --  箭头指向“一键强化”按钮
            or eventId == 7607  then --	箭头指向“关闭”按钮，返回战斗节点界面
        local tempCount = NetworkResData:getRedDotInfoById(ModuleSub.eEquip)
        if tempCount == 1 then
                if eventId == 7601
                    or eventId == 7602
                    or eventId == 7603 then
                newEventId = 7601
            else
                newEventId = 7608
            end
        else
            -- 如果没有可合成的装备，则跳过合成的引导的步骤
            newEventId = 7608
        end
    elseif eventId == 7609 then
        if not nodeIsPassed(1114) then
            -- 如果第三关没有通过
            newEventId = 7608
        else
            newEventId = 7610
        end
    elseif eventId == 7611
        or eventId == 7612
      then
        if not nodeIsPassed(1115) then
            -- 如果第三关没有通过
            newEventId = 7610
        else
            newEventId = 7613
        end
    elseif eventId == 7613
        or eventId == 7614
      then
        if not nodeIsPassed(1211) then
            -- 如果第三关没有通过
            newEventId = 7613
        else
            newEventId = 7615
        end
    elseif eventId == 7615
        or eventId == 7616
      then
        if not nodeIsPassed(1212) then
            -- 如果第三关没有通过
            newEventId = 7615
        else
            newEventId = 0
        end
    --- 招募相关
    elseif eventId == 104 -- 箭头指向梦境召唤
            or eventId == 105 -- 箭头指向召唤结算界面的关闭按钮
            or eventId == 1051 -- 精灵引导指向宿命召唤模块（130）
            or eventId == 1052 -- 精灵引导指向宿命召唤模块（130）
            or eventId == 106 then -- 箭头指向召唤界面的关闭按钮
        local inFormCnt = NetworkResData:getInFormationHeroCount(true) or 0
        if inFormCnt >= 2 then
            newEventId = 111
        elseif heroCount >= 2 then
            newEventId = 107
        else
            newEventId = 103
        end
    --- 队伍上阵相关 (tránh kẹt acc mới ở bước 107/1071/109 khi ô 2 đã có tướng hoặc không có tướng dự bị)
    elseif eventId == 107
            or eventId == 1071
            or eventId == 109
            or eventId == 1091
            or eventId == 1092
            or eventId == 110 then
        local inFormCnt = NetworkResData:getInFormationHeroCount(true) or 0
        if inFormCnt >= 2 or heroCount <= 1 then
            newEventId = 111
        end
    else
        --- todo 其他模块
    end

    if newEventId ~= eventId then
        if newEventId == 0 then
            self:setGuideOrdinal(self.mainGuideId, 999)
        else
            self:setGuideOrdinalByEventId(self.mainGuideId, newEventId)
            eventId = newEventId
        end
    end
end

-- 纠正非主引导的引导步骤
function GuideMng:correctOtherGuideOrdinal()
    local function nodeIsPassed(nodeIndex)
        if type(self.mNodeList) ~= "table" or #self.mNodeList == 0 then
            return false
        end
        local nodeID = nodeIndex
        local maxData = self.mNodeList[#self.mNodeList]
        if maxData and (maxData.NodeModelId or 0) > nodeID then
            return true
        end
        local tempData = self.mNodeList[nodeIndex]
        return tempData and tempData.Flag == 2
    end

    -- 如果玩家等级超过了引导的等级，那么就直接跳过该引导的所有步骤
    local pInfo = NetworkResData:getPlayerInfo()
    if not pInfo or not pInfo.Lv then
        return
    end
    local playerLv = pInfo.Lv
    if self.mLevelGuideIdMap then
        for lv, guideId in pairs(self.mLevelGuideIdMap) do
            if playerLv > lv then
                local maxOrdinal = #GuideRelation.items[guideId]
                local tempOrdinal = self:getGuideOrdinal(guideId)
                if tempOrdinal <= maxOrdinal then
                    self:setGuideOrdinal(guideId, maxOrdinal + 1)
                end
            end
        end
    end

    local guideId = self:getOtherGuideId()
    if not guideId then
        return
    end

    local guideMaxOrdinal = #GuideRelation.items[guideId]
    local currOrdinal = self:getGuideOrdinal(guideId)
    if currOrdinal > guideMaxOrdinal then
        return
    end
    -- 如果当前等级对应的引导没有完成，那么需要做引导步骤修正
    local eventId = self:getGuideEventID(guideId, currOrdinal)
    local newEventId = eventId
    local newOrdinal = currOrdinal
    dump(eventId, "eventId - core")
    if eventId == 162 then-- 升到8级，触发新功能开启提示，跳转到大厅，开始上阵装备引导
        newEventId = 1621
    elseif eventId == 1651 -- 箭头指向第一个装备栏
            or eventId == 166 -- 箭头指向第一件装备后方的“装备”按钮
            or eventId == 1661 -- 箭头指向“强化”按钮
            or eventId == 167 then -- 箭头指向下方的装备“强10次”按钮
        newEventId = 165
    elseif eventId == 168 -- 指头装备界面右上角的关闭按钮
            or eventId == 169 then -- 指头指向队伍界面右上角的关闭按钮
        newOrdinal = guideMaxOrdinal + 1
    elseif eventId == 1901 then -- 升到12级，第四个卡槽开启，跳转到大厅
        newEventId = 1902
    elseif eventId == 1904 then -- 无箭头提示
        newOrdinal = guideMaxOrdinal + 1
    elseif eventId == 174 -- 升到10级，触发新功能开启提示，跳转到大厅, 引导夺宝
            or eventId == 175 -- 触发大厅对话
            or eventId == 176 -- 箭头指向大厅中的“挑战”模块
            or eventId == 1761 -- 给予玩家武器 -- 请求服务器接口
            or eventId == 177 -- 箭头指向“夺宝”
            or eventId == 178 -- 箭头指向空缺的碎片格子
            or eventId == 1781 -- 箭头指向碎片信息框的确定按钮
            or eventId == 179 -- 箭头指向第一个对手后方的“抢夺”按钮。
            or eventId == 1790
            or eventId == 1791 -- 箭头指向翻牌界面中的第一张牌
            or eventId == 1792 -- 箭头指向翻牌界面中的确定按钮
            or eventId == 180 then-- 箭头指向合成按钮
        local treasureCount = #NetworkResData:getTreasureList()
        if treasureCount > 0 then -- 说明已合成了宝物
            newEventId = 185
        else
            if eventId == 174 then-- 升到10级，触发新功能开启提示，跳转到大厅, 引导夺宝
                -- newEventId = 175 -- 此步骤已删
                newEventId = 176
            elseif eventId == 1781 -- 箭头指向碎片信息框的确定按钮
                    or eventId == 179 then-- 箭头指向第一个对手后方的“抢夺”按钮。
                newEventId = 178
            elseif eventId == 1791 or eventId == 1790 then-- 箭头指向翻牌界面中的第一张牌
                local tempList = NetworkResData:getTreasureDebrisInfo(false, false, ResourcetypeSub.eBookDebris)
                if #tempList < 3 then
                    newEventId = 178
                else
                    newEventId = 180
                end
            elseif eventId == 1792 then-- 箭头指向翻牌界面中的确定按钮
                newEventId = 180
            end
        end
    elseif eventId == 11860 -- 人物升级开启
        or eventId == 11862 -- 人物升级 —>点击升十次
      then
        newEventId = 11861 -- 人物升级 -> 点击队伍按钮
    elseif eventId == 11863 then -- 人物升级 -> 升级界面点击"强10次"
        -- 获取人物列表，判断是否有已升级过的人物
        local heroData = NetworkResData:getHeroList()
        local Ctrl = require("Common.Ctrl")
        local haveHeroLvUp = false
        for _, v in pairs(heroData) do
            if not Ctrl.isPlayerModel(v.HeroModelId) then  -- 排除主角
                if v.Lv > 1 then
                    haveHeroLvUp = true
                    break
                end
            end
        end
        if haveHeroLvUp then
            -- 已升级则跳过
            newOrdinal = guideMaxOrdinal + 1
        else
            newEventId = 11861 -- 人物升级 -> 点击队伍按钮
        end
    elseif eventId == 11864  -- 人物升级 -> 升级界面点击关闭按钮
      then
        newEventId = 11865
    elseif eventId == 11865
        or eventId == 11866
      then
        if not nodeIsPassed(1213) then
            -- 如果第三关没有通过
            newEventId = 11865
        else
            newEventId = 11867
        end
    elseif eventId == 11867
        or eventId == 11868
      then
        if not nodeIsPassed(1214) then
            -- 如果第三关没有通过
            newEventId = 11867
        else
            newEventId = 11868
        end
    elseif eventId == 162 -- 人物突破开启
        or eventId == 1622 -- 人物突破 -> 点击队伍界面“突破”
      then
        newEventId = 1621 -- 人物突破 -> 点击队伍按钮
    elseif eventId == 1626
        or eventId == 16261
      then
        if not nodeIsPassed(1215) then
            -- 如果第三关没有通过
            newEventId = 1626
        else
            newEventId = 16262
        end
    elseif eventId == 16262
        or eventId == 16263
      then
        if not nodeIsPassed(1216) then
            -- 如果第三关没有通过
            newEventId = 16262
        else
            newEventId = 16264
        end
    elseif eventId == 16264
        or eventId == 16265
      then
        if not nodeIsPassed(1217) then
            -- 如果第三关没有通过
            newEventId = 16264
        else
            newEventId = 16266
        end
    elseif eventId == 16266
        or eventId == 16267
      then
        if not nodeIsPassed(1311) then
            -- 如果第三关没有通过
            newEventId = 16266
        else
            newOrdinal = guideMaxOrdinal + 1
        end
    elseif eventId == 1623 then -- 人物图片 -> 点击突破界面“开始突破”
        -- 获取人物列表，判断是否有已升级过的人物
        local heroData = NetworkResData:getHeroList()
        local Ctrl = require("Common.Ctrl")
        local playerStepUp = false
        for _, v in pairs(heroData) do
            if Ctrl.isPlayerModel(v.HeroModelId) then  -- 找到主角
                if v.Step > 0 then
                    playerStepUp = true
                end
                break
            end
        end
        if playerStepUp then
            -- 已突破则跳过
            newOrdinal = guideMaxOrdinal + 1
        else
            newEventId = 1621 -- 人物突破 -> 点击队伍按钮
        end
    elseif eventId == 1624 then -- 人物突破 -> 点击突破界面关闭按钮
        newOrdinal = guideMaxOrdinal + 1
    elseif eventId == 1801 then -- 箭头指向显示合成宝物信息的关闭按钮
        newEventId = 185
    elseif eventId == 187 then  -- 箭头指向队伍界面的右上角关闭按钮
        newOrdinal = guideMaxOrdinal + 1
    elseif eventId == 190 then -- 无箭头提示
        newOrdinal = guideMaxOrdinal + 1
    elseif eventId == 191 then-- 升到13级，触发新功能开启提示，跳转到大厅, 引导每日签到
        newEventId = 192
    elseif eventId == 1931 -- 箭头指向奖励展示界面右上角的关闭按钮
           or eventId == 194 then-- 箭头指向每日签到界面右上角的关闭按钮
        newEventId = 195
    elseif eventId == 198 -- 无箭头提示
            or eventId == 199  -- 箭头指向充值界面右上角的关闭按钮
            or eventId == 200 -- 箭头指向VIP页签
            or eventId == 201 then
        if NetworkResData:moduleIsOpenInServer(ModuleSub.eVIP) then
            newEventId = 200
        else
            newOrdinal = guideMaxOrdinal + 1
        end

    elseif eventId == 202 then -- 升到14级，触发新功能开启提示，跳转到大厅, 引导决斗
        newEventId = 203
    elseif eventId == 206 then -- 无箭头提示
        newOrdinal = guideMaxOrdinal + 1
    elseif eventId == 207 then -- 升到15级，触发新功能开启提示，跳到大厅
        newEventId = 208
    elseif eventId == 2082 then -- 箭头指向“转化”按钮
        newEventId = 2081
    elseif eventId == 2083 -- 箭头指向转化成功界面的确定按钮
            or eventId == 209 then -- 进入炼化页，无箭头提示
        newEventId = 210
    elseif eventId == 211 then -- 无箭头提示
        newOrdinal = guideMaxOrdinal + 1
    elseif eventId == 212 then -- 升到17级，触发新功能开启提示，跳到大厅, 引导去做精英战役
        newEventId = 213
    elseif eventId == 215 then -- 箭头指向第一关
        newEventId = 214
    elseif eventId == 216 then -- 箭头指向关卡预览菜单的“战斗”按钮
        newOrdinal = guideMaxOrdinal + 1
    elseif eventId == 217 then -- 升到18级，触发新功能开启提示，跳到大厅
        newEventId = 218
    elseif eventId == 220 then -- 箭头指向第一个冥魄图标
        newEventId = 219
    elseif eventId == 221  -- 升到9级，白灵悟道开启，转跳至节点选择界面
            or eventId == 223 -- 箭头指向战斗节点界面的“白灵悟道”
            or eventId == 2241 -- 箭头指向加成数值
            or eventId == 2242 -- 箭头指向“再悟道X次，可以开启一个小伙伴位置”的介绍文本
            or eventId == 2243 then-- 箭头指向“悟道”按钮
        newEventId = 2241
    elseif eventId == 225 -- 升到26级，每日任务开启
            or eventId == 227 then -- 无箭头提示
        newEventId = 226
    elseif eventId == 228  -- 升到24级，公会开启
            or eventId == 230 then -- 无箭头提示
        newEventId = 229
    elseif eventId == 231 then -- 升到28级，决战妖域开启
        newEventId = 232
    elseif eventId == 234 then -- 无箭头提示
        newOrdinal = guideMaxOrdinal + 1
    elseif eventId == 235 -- 升到32级，寻玉之愿开启
        or eventId == 236
        or eventId == 237
        or eventId == 238
        or eventId == 239
        or eventId == 240
      then
        newOrdinal = guideMaxOrdinal + 1
    elseif eventId == 241 then -- 升到30级，斗武大会开启
        newEventId = 242
    elseif eventId == 7500 then -- 升到30级，抽装备系统开启
        newEventId = 7501
    elseif eventId == 7503 then  -- 箭头指向“抽一次”按钮
        newEventId = 7502
    elseif eventId == 1631  -- 升到10级，触发新功能开启提示，跳转到大厅, 升到10级
        or eventId == 1633 then -- 触发新功能开启提示，跳转到大厅
        newEventId = 1632
    elseif eventId == 311 -- 升到24级，神兵地穴开始
        then
        newEventId = 312
    elseif eventId == 313 then   -- 跳过神兵地穴引导最后一步
        newOrdinal = guideMaxOrdinal + 1
    elseif eventId == 261 -- 升到40级，领地征讨开始
        then
        newEventId = 262
    elseif eventId == 271 -- 升到15级，挂机开启
        or eventId == 273
        then
        newEventId = 272
    elseif eventId == 1641 or eventId == 1643 then
        newEventId = 1642
    elseif eventId == 281 -- 【神秘宝藏】开启。
        then
        newEventId = 282 -- 指向修炼（神秘宝藏触发）
    elseif eventId == 301 then -- 31级【宝物合成】开启。
        newEventId = 302
    elseif eventId == 321 then -- 7日大奖开启
        newEventId = 322
    elseif eventId == 331 then -- 神器开启
        newEventId = 332
    elseif eventId == 341 then
        newEventId = 342
    end

    if newOrdinal ~= currOrdinal then
        self:setGuideOrdinal(guideId, newOrdinal)
    elseif newEventId ~= eventId then
        self:setGuideOrdinalByEventId(guideId, newEventId)
    end
end

-- 获取战役信息
function GuideMng:requestBattleInfo(isOtherGuide)
    LoadingWait:begin()
    HttpRequest("Battle", "GetBattleInfo", {1, 1}, function(response)
        if response.Status == 0 then
            self.mBattleInfo = response.Value.BattleInfo
            self.mChapterList = response.Value.ChapterList
            --- 缓存数据
            local battleCache = require("Adventure.BattleDataCache")
            battleCache:init() --- 缓存信息初始化
            battleCache:writeBattleInfo(self.mBattleInfo)
            battleCache:writeChapterList(self.mChapterList)

            -- 获取最大通关章节的关卡列表
            self:requestChapterNodeList(self.mBattleInfo.MaxChapterId, isOtherGuide)
        else
            LoadingWait:ends()
        end
    end)
end

-- 获取节点列表
function GuideMng:requestChapterNodeList(chapterModelId, isOtherGuide)
    HttpRequest("Battle","GetNodeList", {chapterModelId}, function(response)
        LoadingWait:ends()
        if response.Status == 0 then
            self.mNodeList = response.Value

            -- 服务器节点数据写入缓存
            local battleCache = require("Adventure.BattleDataCache")
            battleCache:writeBattleNodes(chapterModelId, self.mNodeList)

            if not isOtherGuide then
                -- 先纠正引导步骤
                self:correctMainGuideOrdinal()
                -- 跳转到引导步骤所在的页面
                self:restoreMainGuide()
            else
                -- 先纠正引导步骤
                self:correctOtherGuideOrdinal()
                -- 跳转到引导步骤所在的页面
                self:restoreOtherGuide()
            end
        else
            -- todo
        end
    end)
end

-- 主引导的现场恢复
function GuideMng:restoreMainGuide()
    local eventId = self:getGuideEventID(self.mainGuideId)
    if eventId == 101 then  -- 新手关卡演示完毕，直接跳转到大厅
        self:playFirstBattle()
    elseif eventId == 102 then
        playGameBackgroundMusic("music_battle_common.mp3")
        local scene = cc.Scene:create()
        local guideLayer = require("Guide.GuideLayer").new({
            eventID = 102,
            nextStepCb = function()
                GuideMng:addGuideOrdinal(GuideMng.mainGuideId)
                game.replaceRootScene(require("Home.HomeScene").new(), "CCtransitionCrossFade", 0.1)
            end,
        })
        guideLayer:setPosition(cc.p(0, 0))
        scene:addChild(guideLayer)

        game.replaceScene(scene)
    elseif eventId == 104 -- 箭头指向宿命召唤
            or eventId == 1051 then -- 精灵引导指向宿命召唤模块（130）
        -- 进入召唤页面
        game.replaceScene(require("Store.RecruitScene").new(), "CCtransitionCrossFade", 0.0);
    elseif eventId == 113 -- 箭头指向第1关
        or eventId == 1181 -- 箭头指向节点宝箱ICON（新增）
        or eventId == 1231 -- 箭头指向“队伍”快捷按钮，默认处于装备页面（主角）
        or eventId == 116  -- 箭头指向第2关战斗按钮
        or eventId == 1237 -- 箭头指向“队伍”快捷按钮，默认锁定在主角页面
        or eventId == 119  -- 箭头指向第3关战斗按钮
        or eventId == 76001 -- 给予玩家五个白色品质项链
        or eventId == 7601  --	箭头指向“锻造”快捷按钮，进入“合成”页面。
        or eventId == 7608  --  箭头指向第4关战斗按钮
        or eventId == 7610
        or eventId == 7613
        or eventId == 7615
      then
        -- 调转到战斗关卡页面中去
        local chapterInfo = self.mChapterList[1]
        if eventId == 7613
            or eventId == 7615
          then
            chapterInfo = self.mChapterList[2]
        end
        require("Config.BattleChapterModel")
        chapterInfo.ModelData = clone(BattleChapterModel.items[chapterInfo.ChapterModelId])
        game.replaceScene(require("Adventure.AdventureScene").new(BattleType.eNormal), "CCtransitionCrossFade",0.1)
    else
        game.replaceRootScene(require("Home.HomeScene").new(), "CCtransitionCrossFade", 0.1)
    end
end

-- 非主引导的现场恢复
function GuideMng:restoreOtherGuide()
    local otherGuideId = self:getOtherGuideId()  -- 需要进行的非主引导
    if otherGuideId then
        local eventId = self:getGuideEventID(otherGuideId)
        if eventId == 196 -- 进入商城页面 无箭头提示
                or eventId == 197 -- 箭头指向“立即充值”按钮
                or eventId == 200 -- 箭头指向VIP页签
                or eventId == 201 then -- 箭头指向VIP1的礼包图标
            game.replaceScene(require("Store.StoreScene").new(), "CCtransitionCrossFade", 0.15)
        elseif eventId == 2081 -- 箭头指向“一键放入”按钮
                or eventId == 2082 -- 箭头指向“转化”按钮
                or eventId == 2083 -- 箭头指向转化成功界面的确定按钮
                or eventId == 209 -- 进入炼化页，无箭头提示
                or eventId == 210 then -- 箭头指向神秘商店按钮
            game.replaceScene(require("Disassemble.DisassembleNewScene").new(), "CCtransitionCrossFade", 0.1)
        elseif  eventId == 7502 -- 箭头指向“装备”页签
                or eventId == 7503 then -- 箭头指向“抽一次”按钮
            -- 进入召唤页面
            game.replaceScene(require("Store.RecruitScene").new(), "CCtransitionCrossFade", 0.0)
        elseif eventId == 2241 then -- 箭头指向加成数值
            -- 进入百灵悟道页面
            game.replaceScene(require("Practice.LightenStarScene").new(), "CCtransitionCrossFade", 0.0)
        elseif eventId == 178 then -- 夺宝引导 -> 指向缺失的宝物碎片
            game.replaceScene(require("Grab.GrabTreasureScene").new(), "CCtransitionCrossFade", 0.0);
        elseif eventId == 1642 -- 挂机->指向挂机按钮
            or eventId == 11861 -- 人物升级引导 -> 指向队伍按钮
            or eventId == 1621 -- 人物突破 -> 点击队伍按钮
            or eventId == 11865
            or eventId == 11866
            or eventId == 11867
            or eventId == 11868
            or eventId == 1621
            or eventId == 1626
            or eventId == 16262
            or eventId == 16264
            or eventId == 16266
            or eventId == 272
          then
            if self.mBattleInfo == nil then
                self:requestBattleInfo(true)
                return
            end

            local battleCache = require("Adventure.BattleDataCache")
            local chapterInfo = battleCache:readChapter(self.mBattleInfo.MaxChapterId)
            chapterInfo.ModelData = clone(BattleChapterModel.items[chapterInfo.ChapterModelId])
            game.replaceScene(require("Adventure.AdventureScene").new(
                BattleType.eNormal,
                chapterInfo,
                self.mBattleInfo), "CCtransitionCrossFade", 0.1)
            -- 进入战役场景
        elseif eventId == 303 then -- 宝物合成 -> 指向宝物页签
            game.replaceScene(require("Equipment.EquipmentScene").new({
                currLayerFlag = EquipPageFlag.eComposePage
            }), "CCTransitionShrinkGrow", 0.2)
        else
            game.replaceRootScene(require("Home.HomeScene").new(), "CCtransitionCrossFade", 0.1)
        end
    else
        game.replaceRootScene(require("Home.HomeScene").new(), "CCtransitionCrossFade", 0.1)
    end
end

--- 进入游戏页面
function GuideMng:enterGamePage()
    launchStepInfo(10, 0, "step end")
    -- crash
    local scheduler = cc.Director:getInstance():getScheduler()
    local timerHanlerCrashInfo
    timerHanlerCrashInfo = scheduler:scheduleScriptFunc(function()
        scheduler:unscheduleScriptEntry(timerHanlerCrashInfo)

        local errorLv = NetworkResData:getPlayerInfo().AppErrorLevel
        if errorLv and errorLv > 0 then
            local crashInfoMgr = require("CrashInfo.CrashInfoMgr")
            crashInfoMgr:start()
        end
    end, 0.1, false)

    -- 初始化引导管理对象
    self:initGuidMng()

    if NetworkResData:getPlayerInfo().Lv >= 7 then
        GuideMng:setGuideOrdinal(1, 997)   -- Todo
    end

    -- 跳过ID为21的特殊引导(勇闯金库战斗失败触发招神将引导)
    local specialGuideId, ordianl = self:getSpecialGuide()
    if specialGuideId and specialGuideId == 21 then
        local maxOrdinal = #GuideRelation.items[specialGuideId]
        if ordianl <= maxOrdinal then
            GuideMng:setGuideOrdinal(specialGuideId, maxOrdinal + 1)
        end
    end

    local function goon()
        local tempGuide = self.mGuideData[self.mainGuideId]
        if not tempGuide or not tempGuide.ordinal then  -- 第一场战斗没有完成
            self:playFirstBattle()
        elseif tempGuide.ordinal < #GuideRelation.items[self.mainGuideId] then -- 还处于强制引导内
            local eventId = self:getGuideEventID(self.mainGuideId)
            if eventId == 113 --    箭头指向第1关
                or eventId == 10212
                or eventId == 10213
                or eventId == 1132 --   无箭头，小精灵展示
                or eventId == 114 --    箭头指向结算界面的确定按钮
                or eventId == 115 --    箭头指向恭喜升级的确定按钮（2级）
                or eventId == 1231 --   箭头指向“队伍”快捷按钮，默认处于装备页面（主角）
                or eventId == 1232 --   箭头指向武器装备位
                or eventId == 1233 --   箭头指向获得武器后方的穿戴按钮
                or eventId == 1234 --   箭头指向“强化”按钮
                or eventId == 1235 --   箭头指向下方的装备“强10次”按钮
                or eventId == 1236 --   指头装备界面右上角的关闭按钮，返回节点选择界面
                or eventId == 116 --    箭头指向第2关战斗按钮
                or eventId == 1161 --   无箭头，小精灵展示
                or eventId == 117 --    箭头指向结算界面的确定按钮
                or eventId == 118 --    箭头指向恭喜升级的确定按钮（3级）
                or eventId == 1181 --   箭头指向节点宝箱ICON（新增）
                or eventId == 1182 --   点击宝箱界面的确定按钮（新增）
                or eventId == 1237 --   箭头指向“队伍”快捷按钮，默认锁定在主角页面
                or eventId == 1238 --   箭头指向头部装备位
                or eventId == 1239 --   箭头指向获得头部装备后方的穿戴按钮
                or eventId == 1242 --   指头装备界面右上角的关闭按钮，返回节点选择界面
                or eventId == 119  --   箭头指向第3关战斗按钮
                or eventId == 7600  --  箭头指向结算界面的确定按钮。
                or eventId == 76001 --  给予玩家五个白色品质项链
                or eventId == 7601  --  箭头指向“锻造”快捷按钮，进入“合成”页面。
                or eventId == 7602  --  箭头指向“一键放入”按钮。
                or eventId == 7603  --  箭头指向“合成”按钮
                or eventId == 7604  --  箭头指向弹出的确认框中的“确定”按钮
                or eventId == 7605  --  箭头指向合成面板上的“装备”快捷按钮，进入装备页面。
                or eventId == 7606  --  箭头指向“一键装备”按钮
                or eventId == 76061 --  箭头指向“一键强化”按钮
                or eventId == 7607   -- 箭头指向“关闭”按钮，返回战斗节点界面
                or eventId == 7608 -- 箭头指向第4关战斗按钮
                or eventId == 7609 -- 箭头指向第4关战斗按钮
                or eventId == 7610
                or eventId == 7611
                or eventId == 7612
                or eventId == 7613
                or eventId == 7614
                or eventId == 7615
              then

                -- 需要先获取战斗章节和战斗节点的缓存数据，再做引导步骤纠正处理，然后跳转到对应页面
                self:requestBattleInfo()
            else
                -- 先纠正引导步骤
                self:correctMainGuideOrdinal()
                -- 跳转到引导步骤所在的页面
                self:restoreMainGuide()
            end
        elseif self:getOtherGuideId()  then -- 有非主引导
            if self:getOtherGuideId() == 17 or self:getOtherGuideId() == 2 then
                self:requestBattleInfo(true)
                return
            end
            -- 纠正非主引导到引导步骤
            self:correctOtherGuideOrdinal()
            -- 恢复非主引导的页面
            self:restoreOtherGuide()
        else
            game.replaceRootScene(require("Home.HomeScene").new(), "CCtransitionCrossFade", 0.1)
        end

        -- 广告推送
        if NetworkResData:moduleIsOpenInServer(ModuleSub.eAd) then
            IPlatform:getInstance():advertise()
        end
    end

    -- 优先触发战斗后剧情
    for k, v in pairs(GuideRelation.items) do
        if v[1].triggerTypeEnum == GuideTriggerType.eBattleNodeOrdinalEnd then
            if NetworkResData:getGuideInfo()[k] == 1 then
                playGameBackgroundMusic("music_battle_common.mp3")
                display.getRunningScene():removeAllChildren()
                local inGuide = self:showAfterBattleGuide(display.getRunningScene(), tonumber(v[1].triggerConfig), function()
                    goon()
                end)
                return
            end
        end
    end

    goon()
end

--- 获取某引导当前步骤的事件Id
--[[
-- 参数
    guideId: 引导Id
    ordinal: 事件序号，如果为nil，则使用该引导的当前序号
 ]]
function GuideMng:getGuideEventID(guideId, ordinal)
    if self:isAllSkipped() then
        return 0
    end
    if guideId == self.mainGuideId then
        if NetworkResData:getPlayerInfo().Lv >= 7 then
            GuideMng:setGuideOrdinal(1, 919)   -- Todo
            return 0
        end
    end

    local tempOrdinal = ordinal or GuideMng:getGuideOrdinal(guideId)
    local tempGuide = GuideRelation.items[guideId] and GuideRelation.items[guideId][tempOrdinal]
    if tempGuide then
        return tempGuide.eventID
    end
    return 0
end

--- 获取某引导的某步骤是否已触发
--[[
-- 参数
    guideId: 引导Id
    ordinal: 事件序号如果为nil，则使用该引导的当前序号
-- 返回值
    第一个值：true表示已触发；false表示未触发或需要进一步判断
    第二个值：true表示需要进一步判断；false表示不需要进一步判断，直接用第一个返回值的结果
 ]]
function GuideMng:ordinalIsTouchOff(guideId, ordinal)
    local tempOrdinal = ordinal or GuideMng:getGuideOrdinal(guideId)
    local tempGuide = GuideRelation.items[guideId] and GuideRelation.items[guideId][tempOrdinal]
    if not tempGuide then
        return false, false
    end
    local triggerType = tempGuide.triggerTypeEnum
    local triggerConfig = tempGuide.triggerConfig

    if triggerType == GuideTriggerType.ePre then    -- "前置触发"
        local currOrdinal = GuideMng:getGuideOrdinal(guideId)

        return tempOrdinal == currOrdinal, false
    elseif triggerType == GuideTriggerType.eLv then -- "等级触发"
        local currPlayerLv = NetworkResData:getPlayerInfo().Lv
        local tempLv = tonumber(triggerConfig)

        return currPlayerLv == tempLv, false
    else
        return false, true

--        eBattleNodeOpen = 30,    -- "战役节点开启触发"
--        eBattleOpen = 40,    -- "战役章节开启触发"
--        eBattleNodeOrdinalStart = 50,    -- "战役关卡进入触发"
--        eBattleNodeOrdinalEnd = 51,    -- "战役关卡战斗结束触发"
    end
end

--- 调用第一场战斗
--[[
    调用战斗网路接口参数顺序说明:
        Int32:章节模型Id
        Int32:节点模型Id
        Byte:节点星数难度
]]
function GuideMng:playFirstBattle()
    -- 把该步骤保持到服务器，用于玩家数据统计
    self:saveGuideOrdinal(self.statisticsGuideId, StatisticsGuide.eFirstFight)
--    HttpRequest("Battle", "GetSays", {}, function(response)
--        local tempMessage = nil
--        if response and response.Status == 0 then
--            tempMessage = response.Value
--        end
--        -- Todo
--    end)
    local display = getBattleDisplayInfo(BattleType.eNormal)
    display.skip.display = false
    display.skill.state = true
--    display.tuoguan.state = false
    display.tuoguan.display = false

    require("ComBattle.BattleEntry"):startBattle({
        data = require("ComBattle.Script.BattleScript0000"),
        --isFirstFight = true,
        skip = display.skip,
        tuoguan = display.tuoguan,
        skill = display.skill,
        message = nil,
        --display = {
        --    skip = false, -- 是否可以跳过战斗
        --    skill = true, -- 是否可以使用技能
        --    touguan = false, -- 是否可以托管
        --},
        forceSkip = true,
        callback = function(result, layer)
            self:addGuideOrdinal(self.mainGuideId)
            if NetworkResData:moduleIsOpenInServer(ModuleSub.eCartoonSwitch) then 
                game.replaceScene(require("Login.CgScene").new({playPart = "2"}), "CCtransitionCrossFade", 0)
            else
                GuideMng:enterGamePage()
            end
        end
    })
end

-- 检查是否有新模块开启需要引导
--[[
-- 参数：
    parent: 跳转页面的parent，如果为nil，则取当前的 RunningScene
    closeCallback: 关闭跳转页面的回调
-- 返回值
    返回true表示有模块开启引导提示，否则表示没有
 ]]
function GuideMng:checkModuleJump(parent, closeCallback)
    if self:haveNewModuleOpen() then
        local scene = parent or cc.Director:getInstance():getRunningScene()
        local tempLayer = require("Common.ModuleJumpLayer").new(closeCallback)
        tempLayer:setPosition(cc.p(0, 0))
        scene:addChild(tempLayer, 256)

        self.moduelOpenLayer_ = tempLayer
        return true
    end
end

-- 判断是否有新模块开启
function GuideMng:haveNewModuleOpen()
    require("Config.GuideEventModel")

    local guideId = self:getOtherGuideId()
    if guideId then
        local tempOrdinal = self:getGuideOrdinal(guideId)
        if tempOrdinal == 1 then
            return true
        end
    end

    local eventId = GuideMng:getGuideEventID(GuideMng.mainGuideId)
    local tempEvent = GuideEventModel.items[eventId]
    if tempEvent and tempEvent.eventTypeEnum == GuideEventType.eGoto then  -- 主要引导的判断方式
        return true
    end
end

-- 获取当前需要执行的非主引导
--[[
-- 返回值：如果为nil，表示当前没有非主引导需要执行，否则返回需要执行引导的Id
 ]]
function GuideMng:getOtherGuideId()
    if self:isAllSkipped() then
        return
    end
    local pInfo = NetworkResData:getPlayerInfo()
    if not pInfo or not pInfo.Lv then
        return
    end
    local playerLv = pInfo.Lv
    if self.mLevelGuideIdMap then
        local tempGuideId = self.mLevelGuideIdMap[playerLv]
        if tempGuideId and tempGuideId ~= self.mainGuideId then
            return tempGuideId
        end
    end
end


-- 获取追加引导
function GuideMng:getAppendGuideInfo()
    if self:isAllSkipped() then
        return
    end
    local pInfo = NetworkResData:getPlayerInfo()
    if not pInfo or not pInfo.Lv then
        return
    end
    local playerLv = pInfo.Lv
    if self.mAppendGuideIdMap then
        for lv, guideID in pairs(self.mAppendGuideIdMap) do
            if playerLv >= lv then
                local ordinal = self:getGuideOrdinal(guideID)
                if ordinal then
                    local eventID = self:getGuideEventID(guideID, ordinal)
                    if eventID and eventID ~= 0 then
                        return guideID, ordinal, eventID
                    end
                end
            end
        end
    end
end

-- 判断当前是否有需要执行的新手引导
function GuideMng:haveGuide()
    if not self.mGuideData then  -- 说明还没有进入游戏
        return
    end

    local pInfo = NetworkResData:getPlayerInfo()
    if not pInfo or not pInfo.Lv then
        return
    end
    local playerLv = pInfo.Lv
    if playerLv <= 6 then
        -- 判断主引导
        local maxOrdinal = #GuideRelation.items[GuideMng.mainGuideId]
        local tempOrdinal = self:getGuideOrdinal(GuideMng.mainGuideId)
        if tempOrdinal <= maxOrdinal then
            return true
        end
    end

    -- 判断是否有未完成的非主引导
    local otherGuideId = GuideMng:getOtherGuideId()
    if otherGuideId then
        local maxOrdinal = #GuideRelation.items[otherGuideId]
        local tempOrdinal = self:getGuideOrdinal(otherGuideId)
        if tempOrdinal < maxOrdinal then
            return true
        end
    end
end

-- 手动触发某些特殊引导
function GuideMng:activeSpecialEvent(guideId)
    local tempOrdinal = self:getGuideOrdinal(guideId)
    if tempOrdinal ~= 1 then
        return false
    end

    -- 保存引导
    GuideMng:setGuideOrdinal(guideId, 1)
    return true
end

-- 获取正在进行的特殊引导
-- 存在引导返回引导ID和步骤ID,否则nil
function GuideMng:getSpecialGuide()
    if self:isAllSkipped() then
        return
    end
    for _, guideId in ipairs(self.mSpecialGuideMap) do
        if self.mGuideData[guideId] then
            local curOrdinal = self:getGuideOrdinal(guideId)
            local maxOrdinal = #GuideRelation.items[guideId]
            if curOrdinal <= maxOrdinal then
                return guideId, curOrdinal
            end
        end
    end
end

-- 检查某个GuideID是否是特殊引导
function GuideMng:isSpecialGuide(guideId)
    for _, v in ipairs(self.mSpecialGuideMap) do
        if v == guideId then
            return true
        end
    end
end

function GuideMng:checkActivity()
    ---- 判断限时赏金和限时秒杀活动
    local guideStep = NetworkResData:getGuideInfo()
    local pInfo = NetworkResData:getPlayerInfo()
    if not pInfo or not pInfo.Lv then
        return
    end
    local playerLv = pInfo.Lv
    -- 限时赏金
    local curBountyLv = NetworkResData:getLimitedBountyTriggerLv()
    if curBountyLv == playerLv
        and (not guideStep[GuideMng.LimittedBounty + curBountyLv])
      then
        for k, v in pairs(LimitthebountyModel.items) do
            if v.triggerLV == curBountyLv then
                -- 保存到服务器
                LoadingWait:begin()
                HttpRequest("Player", "AlterPlayerStepCount", {GuideMng.LimittedBounty + curBountyLv, 998}, function(retValue)
                    LoadingWait:ends()
                    if retValue.Status == 0 then
                        NetworkResData:updateGuideInfo({[GuideMng.LimittedBounty + curBountyLv] = 998})
                        cc.Director:getInstance():getRunningScene():addChild(require("TimedActivity.LimitthebountyLayer").new())
                    end
                end)

                --local tempLayer
                --tempLayer = require("TimedActivity.LimittedBountyTipLayer").new({
                --    rewards = AnalysisStrResList(v.reward),
                --    jump    = function()
                --        tempLayer:removeFromParent()
                --
                --    end,
                --    })
                --cc.Director:getInstance():getRunningScene():addChild(tempLayer)
                --return true
                break
            end
        end
    end

    -- 限时秒杀
    local curSpikeLv = NetworkResData:getTimedSpikeTriggerLv()
    if playerLv == curSpikeLv
        and (not guideStep[GuideMng.TimedSpike + curSpikeLv])
      then
          for k, v in pairs(TimespikeModel.items) do
            if v.triggerLV == curSpikeLv then
                -- 保存到服务器
                LoadingWait:begin()
                HttpRequest("Player", "AlterPlayerStepCount", {GuideMng.TimedSpike + curSpikeLv, 998}, function(retValue)
                    LoadingWait:ends()
                    if retValue.Status == 0 then
                        NetworkResData:updateGuideInfo({[GuideMng.TimedSpike + curSpikeLv] = 998})
                        cc.Director:getInstance():getRunningScene():addChild(require("TimedActivity.TimeSpikeLayer").new())
                    end
                end)

                --local tempLayer
                --tempLayer = require("TimedActivity.TimeSpikeTipLayer").new({
                --        bgFile  = "xshd_80.png",
                --        rewards = AnalysisStrResList(v.reward),
                --        jump    = function()
                --            tempLayer:removeFromParent()
                --            cc.Director:getInstance():getRunningScene():addChild(require("TimedActivity.TimeSpikeLayer").new())
                --        end,})
                --cc.Director:getInstance():getRunningScene():addChild(tempLayer)
                --return true
                break
            end
        end
    end
end


-- 播放音效
function GuideMng:playSound(file)
    self:stopSound()
    if file then
        self.soundID_ = playEffect(file)
    end
end

-- 停止音效
function GuideMng:stopSound()
    if self.soundID_ then
        stopEffect(self.soundID_)
        self.soundID_ = nil
    end
end


----------------- 剧情对话触发 -----------------
-- 触发章节剧情
function GuideMng:showChapterGuide(parent, charpterID, __callback)
    return self:showDialogGuide(parent, GuideTriggerType.echapteropen, charpterID, __callback)
end

-- 触发战斗前剧情
function GuideMng:showBeforeBattleGuide(parent, nodeID, __callback)
    return self:showDialogGuide(parent, GuideTriggerType.eBattleNodeOrdinalStar, nodeID, __callback)
end

-- 触发战斗后剧情
function GuideMng:showAfterBattleGuide(parent, nodeID, __callback)
    return self:showDialogGuide(parent, GuideTriggerType.eBattleNodeOrdinalEnd, nodeID, __callback)
end

-- 显示剧情对话
function GuideMng:showDialogGuide(parent, type, config, __callback)
    -- 是否屏蔽新手引导
    if GUIDEOFF then
        return __callback and __callback(true)
    end

    local guideID, ordinal, eventID = self:getBattleDialog(config, type)

    if not eventID then
        local _ = __callback and __callback(false)
        return false
    end

    -- 标记为已触发
    self:saveGuideOrdinal(guideID, ordinal)

    -- 真正的显示剧情
    self:doShowDialogGuide(parent, guideID, ordinal, eventID, __callback)

    return true
end

function GuideMng:doShowDialogGuide(parent, guideID, ordinal, eventID, __callback)
    if eventID and (not guideID) then
        guideID = GuideEventModel.items[eventID].step.ID
        ordinal = GuideEventModel.items[eventID].step.ordinal
    end
    self:saveGuideOrdinal(guideID, ordinal)

    -- 有的剧情没有选择奖励，需要在结束时上传引导步骤
    local needSave = true

    if not tolua.isnull(self.talkLayer_) then
        self.talkLayer_:removeFromParent()
        self.talkLayer_ = nil
    end
    self.talkLayer_ = require("Guide.TalkView.Layer").new{
        map = tostring(eventID),
        pickedCB = function(id, cb)
            needSave = false
            -- 领取选项奖励
            self:getGift{
                eventID    = id,
                showReward = true,
                guideInfo  = self:makeExtentionData(guideID, ordinal + 1),
                callback   = function()
                    needSave = false
                    local _ = cb and cb()
                end,
            }
        end,
        closedCB = function(isSkip)
            isSkip = isSkip or false
            if needSave and guideID ~= GuideMng.mainGuideId then
                self:saveGuideOrdinal(guideID, ordinal + (isSkip and 3 or 2))
            end

            return __callback and __callback(true)
        end,
    }
    parent:addChild(self.talkLayer_, 80)
end

-- 领取奖励
function GuideMng:getGift(params)
    LoadingWait:begin()
    HttpRequest("Player", "GetStepCountReward", {params.eventID}, function(response)
        LoadingWait:ends()
        if response and (response.Status == 0 or response.Status == -1136) then
            if response.Value and response.Value.BaseGetGameResourceList then
                ShowRewardGoods(response.Value.BaseGetGameResourceList)
            end
            local _ = params.callback and params.callback(true)
        else
            local _ = params.callback and params.callback(false)
        end
    end, nil, params.guideInfo)
end


--
function GuideMng:makeExtentionData(guideID, ordinal)
    if not guideID then
        return
    end

    if not ordinal then
        return
    end

    return {
        {
            GuideId = tostring(guideID),
            Ordinal = ordinal,
        },
    }
end


function GuideMng:getBattleDialog(fightNodeId, type)
    for k, v in pairs(GuideRelation.items) do
        if v[1].triggerConfig == tostring(fightNodeId) then
            if type == v[1].triggerTypeEnum then
                if self:getGuideOrdinal(k) == 1 then
                    return k, 1, v[1].eventID
                end
                break
            end
        end
    end
    return nil
end

return GuideMng
