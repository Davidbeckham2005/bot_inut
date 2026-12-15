--[[
    文件名：BattleDataCache.lua
	描述：战役数据缓存
	创建人：shuaixitao
	创建时间：2014.05.28
-- ]]
local BattleDataCache = {}

--- 战役基本信息的读取和写入
function BattleDataCache:init()
    local currentDay = NetworkResData:getServerData()
    if (not self.mServerDay)
        or (self.mServerDay and currentDay.yday ~= self.mServerDay.yday)
        or (not self.mChapterList)
        or (table.maxn(self.mChapterList) == 0) then
        self.mServerDay = currentDay
        self.mBattleInfo = {}
        self.mChapterList = {}
        self.mBattleNodeList = {}
        return false
    end
    return true
end

function BattleDataCache:clear()
    self.mBattleInfo = nil
    self.mChapterList = nil
    self.mBattleNodeList = nil
    self.mFightInfo = nil
    self.mEliteFightId = nil
    self.mFightBossInfo = nil
    self.mTriggerBossId = nil
    self.mNextChapter = nil
    self.mSelectBattleNodeIndex = nil
    self.mVolume = nil
    self.mNormalOffsetX = nil
    self.mSelectEliteIndex = 0
    self.mServerDay = nil
end

-- 战役基本信息的读写
function BattleDataCache:writeBattleInfo(battleInfo)
    self.mBattleInfo = clone(battleInfo)
end
function BattleDataCache:readBattleInfo()
    return self.mBattleInfo
end

-- 战役章节列表信息的读写
function BattleDataCache:readChapterList()
    if table.maxn(self.mChapterList) > 0 then 
        return self.mChapterList
    end
end
function BattleDataCache:writeChapterList(chapterList)
    self.mChapterList = clone(chapterList)
end

-- 根据章节模型ID读取章节信息
function BattleDataCache:readChapter(chapterId)
	for _, v in pairs(self.mChapterList) do
		if v.ChapterModelId == chapterId then
			return v
		end
	end
end
---更新章节相关数据
function BattleDataCache:updateChapterInfo(chapter)
    for _, v in pairs(self.mChapterList) do
        if v.ChapterModelId == chapter.ChapterModelId then
            v.IfDrawBoxA  = chapter.IfDrawBoxA
            v.IfDrawBoxB  = chapter.IfDrawBoxB
            v.IfDrawBoxC  = chapter.IfDrawBoxC
            v.CanDrawRoadBoxA  = chapter.CanDrawRoadBoxA
            v.CanDrawRoadBoxB  = chapter.CanDrawRoadBoxB
            v.CanDrawRoadBoxC  = chapter.CanDrawRoadBoxC
            v.IfPass      = chapter.IfPass
            v.StarCount   = chapter.StarCount
            break
        end
    end
end
-- 插入新的章节信息
function BattleDataCache:insertChapter(chapter)
    if self.mChapterList and chapter then
        local exists = false
        for i, v in ipairs(self.mChapterList) do
            if v.ChapterModelId == chapter.ChapterModelId then
                self.mChapterList[i] = chapter
                exists = true
                break
            end
        end
        if not exists then
            table.insert(self.mChapterList, chapter)
        end
        if self.mBattleInfo then
            self.mBattleInfo.MaxChapterId = math.max(self.mBattleInfo.MaxChapterId or 0, chapter.ChapterModelId)
        end
    end
end

-- 战役节点信息的读取和写入
-- @ chaptreID: 章节模型ID
function BattleDataCache:readBattleNodes(chaptreID)
    local result = true

    local currentDay = NetworkResData:getServerData()
    if currentDay.yday ~= self.mServerDay.yday then
        result = false
    end
	return result, self.mBattleNodeList[chaptreID]
end

-- @ chaptreID: 章节模型ID
-- @ nodeList: 章节模型ID下对应的节点列表
function BattleDataCache:writeBattleNodes(chaptreID, nodeList)
    self.mBattleNodeList[chaptreID] = clone(nodeList)
end

-- 根据返回值更新所有缓存数据
function BattleDataCache:udpateCacheData(value)
    local function getNodeInfo(modelId)
        local nodeOfChapterId = self:getChapterModelIdByNodeId(modelId)
        if nodeOfChapterId > 0 then
            local curNodeList = self.mBattleNodeList[nodeOfChapterId]
            if curNodeList then
                for _, v in pairs(curNodeList) do
                    if v.NodeModelId == modelId then
                        return v
                    end
                end
            end
        end
        return nil
    end

    ---更新章节信息数据
    if value.CurrentChapter then
        self:updateChapterInfo(value.CurrentChapter)
    end
    -- 插入新章节
    if value.NextChapter then
        self:insertChapter(value.NextChapter)
    end
    -- 更新节点信息数据
    if value.CurrentNode then
        self:udpateNodeInfo(value.CurrentNode)
    end
    -- 插入新节点
    if value.NextNode then
        local nextNode = getNodeInfo(value.NextNode.NodeModelId)
        if not nextNode then
            dump("有新节点了")
            local chapterId = self:getChapterModelIdByNodeId(value.NextNode.NodeModelId)
            if chapterId > 0 then
                if not self.mBattleNodeList[chapterId] then
                    self.mBattleNodeList[chapterId] = {}
                end
                table.insert(self.mBattleNodeList[chapterId], value.NextNode)
            end
            self.mBattleInfo.MaxNodeId = value.NextNode.NodeModelId
            self.mNewBattleNode = clone(value.NextNode)
        end
    end

    if value.BossId and value.BossId > 0 then
        if not self.mBattleInfo then self.mBattleInfo = {} end
        self.mBattleInfo.HasBoss = "True"
        self.mBattleInfo.BossId = value.BossId
    end
end

--- 更新一个指定节点的信息
-- @ newNode: 新节点信息
function BattleDataCache:udpateNodeInfo(newNode)
    local nodeOfChapterId = self:getChapterModelIdByNodeId(newNode.NodeModelId)
    if nodeOfChapterId > 0 then 
        local nodeList = self.mBattleNodeList[nodeOfChapterId]
        if nodeList then
            for _, node in pairs(nodeList) do
                if (node.NodeModelId == newNode.NodeModelId) then
                    node.NodeModelId = newNode.NodeModelId
                    node.Flag           = newNode.Flag
                    node.FightCount     = newNode.FightCount
                    node.FightTime      = newNode.FightTime
                    node.ResetFightCount= newNode.ResetFightCount
                    node.ResetFightTime = newNode.ResetFightTime
                    if newNode.StarCount > node.StarCount then
                        if not self.mNewStarNum then 
                            self.mNewStarNum = {} 
                        end
                        self.mNewStarNum[newNode.NodeModelId] = newNode.StarCount
                    end
                    node.StarCount = newNode.StarCount
                    break
                end
            end 
        end
    end  
end

function BattleDataCache:updateBossInfo(param)
    if self.mBattleInfo then
         if param == true then
             print(" self.mBattleInfo.HasBoss = True")
             self.mBattleInfo.HasBoss = "True"
         else
             print(" self.mBattleInfo.HasBoss = False")
             self.mBattleInfo.HasBoss = "False"
         end
    end
end

function BattleDataCache:udpateNodeFightCount(modelId, count)
    local nodeOfChapterId = self:getChapterModelIdByNodeId(modelId)
    if nodeOfChapterId > 0 then
        local nodeList = self.mBattleNodeList[nodeOfChapterId]
        if nodeList then
            for _, node in pairs(nodeList) do
                if (node.NodeModelId == modelId) then
                    node.FightCount = count
                    break
                end
            end
        end
    end
end

function BattleDataCache:getChapterModelIdByNodeId(modelId)
    if not BattleNodeModel then 
        require("Config.BattleNodeModel")
    end

    local nodeModel = BattleNodeModel.items[modelId]
    if nodeModel then 
        return nodeModel.chapterModelID
    end

    return 0
end

--其他战役需要缓存的数据
function BattleDataCache:setFightInfo(info)
   self.mFightInfo  = clone(info)
end

function BattleDataCache:getFightInfo()
    return self.mFightInfo
end

function BattleDataCache:setEliteNodeId(id)
    self.mEliteFightId = id
end

function BattleDataCache:getEliteNodeId()
    return self.mEliteFightId
end

function BattleDataCache:setFightBossInfo(info)
    self.mFightBossInfo = clone(info)
end

function BattleDataCache:getFightBossInfo()
    return self.mFightBossInfo
end

function BattleDataCache:setTriggerBossId(bossId)
    self.mTriggerBossId = bossId
end

function BattleDataCache:getTriggerBossId()
    local bossId = self.mTriggerBossId
    self.mTriggerBossId = nil
    return bossId
end

function BattleDataCache:setNextChapter(value)
    self.mNextChapter = clone(value)
end

function BattleDataCache:getNextChapter()
    return clone(self.mNextChapter)
end

function BattleDataCache:clearNewChapter()
    self.mNextChapter = nil
end

function BattleDataCache:setBattleNodeOffset(offset)
    self.mNodeOffset = offset
end

function BattleDataCache:getBattleNodeOffset()
    local offset = 1
    if self.mNodeOffset then
        offset = self.mNodeOffset
        self.mNodeOffset = 1
    end
    return offset
end

function BattleDataCache:setVolume(volume)
    self.mVolume = volume
end

function BattleDataCache:getVolume()
    return self.mVolume
end

function BattleDataCache:getNormalOffsetX(id)
    if not self.mNormalOffsetX then
        self.mNormalOffsetX = {}
        return
    end
    return self.mNormalOffsetX[id]
end

function BattleDataCache:setNormalOffsetX(id, x)
    if not self.mNormalOffsetX then
        self.mNormalOffsetX = {}
    end
    self.mNormalOffsetX[id] = x
end

function  BattleDataCache:setSelectEliteIndex(index)
    self.mSelectEliteIndex = index
end

function BattleDataCache:getSelectEliteIndex()
    return self.mSelectEliteIndex
end

function  BattleDataCache:getFightRetryCount()
    if not self.mFightRetryCount then 
        self.mFightRetryCount = 0
    end
    self.mFightRetryCount = self.mFightRetryCount + 1
    if self.mFightRetryCount > 3 then
        self.mFightRetryCount = 0
        return -1
    end
    return self.mFightRetryCount
end

function BattleDataCache:resetFightRetryCount()
    self.mFightRetryCount = 0
end

function BattleDataCache:setShowHand(needShowHand)
    self.mShowHand = needShowHand
end

function BattleDataCache:getShowHand()
    return self.mShowHand
end

function BattleDataCache:getNewStar(modelId)
    if not self.mNewStarNum then 
        return 0 
    end
    if not self.mNewStarNum[modelId] then 
        return 0 
    end
    local star = self.mNewStarNum[modelId]
    self.mNewStarNum[modelId] = 0
    return star
end

-- 用于保存从战役返回出去的回调地址
function BattleDataCache:setCallback(callback)
    self.mBattleCallback = callback
end

function BattleDataCache:getCallback()
    local callback = self.mBattleCallback
    self.mBattleCallback = nil
    return callback
end

function BattleDataCache:getIsTriggerTrader()
    local v = self.mIsTriggerTrader
    self.mIsTriggerTrader = nil 
    return v
end 

function BattleDataCache:setIsTriggerTrader(value)
    self.mIsTriggerTrader = value
end

-- 保存当前的战役场景状态
function BattleDataCache:saveBattleStatus(chapter)
    self.mBattleChapter = chapter
end

function BattleDataCache:recoverBattleStatus()
    local chapter = nil
    if self.mBattleChapter then
        chapter = clone(self.mBattleChapter)
        self.mBattleChapter = nil
    end
    return chapter
end

function BattleDataCache:getNewBattleNode()
    local newNode = clone(self.mNewBattleNode)
    if newNode then 
        self.mNewBattleNode = nil 
        return newNode
    end
    return nil
end

-- 保存妖灵塔信息 (黄涛)
function BattleDataCache:setTowerInfo(value)
    self.mTowerInfor = value
end
-- 获取妖灵塔信息
function BattleDataCache:getTowerInfor()
    local v = self.mTowerInfor
    self.mTowerInfor = nil
    return v
end

--设置自动战斗的标志状态,在进入主界面时会使用
function BattleDataCache:setAutoBackFlag( flag )
    -- body
    self.autoBackFlag = flag
end

function BattleDataCache:isAutoFightFlag()
    return self.autoBackFlag
end 

function BattleDataCache:clearAutoFightFlag()
    self.autoBackFlag = false
end

--设置血战妖域数据
function BattleDataCache:setXZYYData(value)
    self.mXZYYData = value
end

--获取血战妖域数据
function BattleDataCache:getXZYYData()
    local v = self.mXZYYData
    self.mXZYYData = nil
    return v
end
--设置神秘宝藏数据
function BattleDataCache:setXSBZData(value)
    self.mXSBZData = value
end
--获取神秘宝藏数据
function BattleDataCache:getXSBZData()
    local v =  self.mXSBZData
    self.mXSBZData = nil
    return v
end

function BattleDataCache:setXSBZSkip(skip)
    self.mXSBZSkip = skip
end
function BattleDataCache:getXSBZSkip()
    return self.mXSBZSkip
end
--组队副本数据
function BattleDataCache:setTeamData(value)
    self.mTeamData = value
end

function BattleDataCache:getTeamData()
    local v = self.mTeamData
    self.mTeamData = nil
    return v
end

-- 是否跳过
function BattleDataCache:setIsSkip( isSkip )
    self.mIsSkip = isSkip
end

function BattleDataCache:getIsSkip( ... )
    local tempVal = self.mIsSkip or false
    self.mIsSkip = nil
    return tempVal
end

return BattleDataCache
