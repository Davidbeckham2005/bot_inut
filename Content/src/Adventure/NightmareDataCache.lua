--[[
文件名：NightmareDataCache.lua
描述：噩梦副本数据缓存
创建人：黄涛
创建时间：2016.06.07
-- ]]
local NightmareDataCache = {}

--- 战役基本信息的读取和写入
function NightmareDataCache:init()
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

function NightmareDataCache:clear()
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
function NightmareDataCache:writeBattleInfo(battleInfo)
    self.mBattleInfo = clone(battleInfo)
    dump(self.mBattleInfo,"狗日的数据")
end
function NightmareDataCache:readBattleInfo()
    return self.mBattleInfo
end

-- 战役章节列表信息的读写
function NightmareDataCache:readChapterList()
    if table.maxn(self.mChapterList) > 0 then
        return self.mChapterList
    end
end
function NightmareDataCache:writeChapterList(chapterList)
    self.mChapterList = clone(chapterList)
end

-- 根据章节模型ID读取章节信息
function NightmareDataCache:readChapter(chapterId)
    for _, v in pairs(self.mChapterList) do
        if v.ChapterModelId == chapterId then
            return v
        end
    end
end
---更新章节相关数据
function NightmareDataCache:updateChapterInfo(chapter)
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
function NightmareDataCache:insertChapter(chapter)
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
function NightmareDataCache:readBattleNodes(chaptreID)
    local result = true

    local currentDay = NetworkResData:getServerData()
    if currentDay.yday ~= self.mServerDay.yday then
        result = false
    end
    return result, self.mBattleNodeList[chaptreID]
end

-- @ chaptreID: 章节模型ID
-- @ nodeList: 章节模型ID下对应的节点列表
function NightmareDataCache:writeBattleNodes(chaptreID, nodeList)
    self.mBattleNodeList[chaptreID] = clone(nodeList)
end

-- 根据返回值更新所有缓存数据
function NightmareDataCache:udpateCacheData(value)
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

dump(self.mBattleInfo,"数据")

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
            self.mBattleNodeList[chapterId] = self.mBattleNodeList[chapterId] or {}
            table.insert(self.mBattleNodeList[chapterId], value.NextNode)
        end
        if self.mBattleInfo then
            self.mBattleInfo.MaxNodeId = value.NextNode.NodeModelId
        end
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
function NightmareDataCache:udpateNodeInfo(newNode)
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

function NightmareDataCache:updateBossInfo(param)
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

function NightmareDataCache:udpateNodeFightCount(modelId, count)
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

function NightmareDataCache:getChapterModelIdByNodeId(modelId)

    local nodeModel = NightmareNodeModel.items[modelId]
    if nodeModel then
        return nodeModel.chapterModelID
    end

    return 0
end

--其他战役需要缓存的数据
function NightmareDataCache:setFightInfo(info)
    dump("写入战斗数据")
    self.mFightInfo  = clone(info)
end

function NightmareDataCache:getFightInfo()
    dump("读出战斗数据")
    return self.mFightInfo
end

function NightmareDataCache:setEliteNodeId(id)
    self.mEliteFightId = id
end

function NightmareDataCache:getEliteNodeId()
    return self.mEliteFightId
end

function NightmareDataCache:setFightBossInfo(info)
    self.mFightBossInfo = clone(info)
end

function NightmareDataCache:getFightBossInfo()
    return self.mFightBossInfo
end

function NightmareDataCache:setTriggerBossId(bossId)
    self.mTriggerBossId = bossId
end

function NightmareDataCache:getTriggerBossId()
    local bossId = self.mTriggerBossId
    self.mTriggerBossId = nil
    return bossId
end

function NightmareDataCache:setNextChapter(value)
    self.mNextChapter = clone(value)
end

function NightmareDataCache:getNextChapter()
    return clone(self.mNextChapter)
end

function NightmareDataCache:clearNewChapter()
    self.mNextChapter = nil
end

function NightmareDataCache:setBattleNodeOffset(offset)
    self.mNodeOffset = offset
end

function NightmareDataCache:getBattleNodeOffset()
    local offset = 1
    if self.mNodeOffset then
        offset = self.mNodeOffset
        self.mNodeOffset = 1
    end
    return offset
end

function NightmareDataCache:setVolume(volume)
    self.mVolume = volume
end

function NightmareDataCache:getVolume()
    return self.mVolume
end

function NightmareDataCache:getNormalOffsetX(id)
    if not self.mNormalOffsetX then
        self.mNormalOffsetX = {}
        return
    end
    return self.mNormalOffsetX[id]
end

function NightmareDataCache:setNormalOffsetX(id, x)
    if not self.mNormalOffsetX then
        self.mNormalOffsetX = {}
    end
    self.mNormalOffsetX[id] = x
end

function  NightmareDataCache:setSelectEliteIndex(index)
    self.mSelectEliteIndex = index
end

function NightmareDataCache:getSelectEliteIndex()
    return self.mSelectEliteIndex
end

function  NightmareDataCache:getFightRetryCount()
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

function NightmareDataCache:resetFightRetryCount()
    self.mFightRetryCount = 0
end

function NightmareDataCache:setShowHand(needShowHand)
    self.mShowHand = needShowHand
end

function NightmareDataCache:getShowHand()
    return self.mShowHand
end

function NightmareDataCache:getNewStar(modelId)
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
function NightmareDataCache:setCallback(callback)
    self.mBattleCallback = callback
end

function NightmareDataCache:getCallback()
    local callback = self.mBattleCallback
    self.mBattleCallback = nil
    return callback
end

function NightmareDataCache:getIsTriggerTrader()
    local v = self.mIsTriggerTrader
    self.mIsTriggerTrader = nil
    return v
end

function NightmareDataCache:setIsTriggerTrader(value)
    self.mIsTriggerTrader = value
end

-- 保存当前的战役场景状态
function NightmareDataCache:saveBattleStatus(chapter)
    self.mBattleChapter = chapter
end

function NightmareDataCache:recoverBattleStatus()
    local chapter = nil
    if self.mBattleChapter then
        chapter = clone(self.mBattleChapter)
        self.mBattleChapter = nil
    end
    return chapter
end

function NightmareDataCache:getNewBattleNode()
    local newNode = clone(self.mNewBattleNode)
    if newNode then
        self.mNewBattleNode = nil
        return newNode
    end
    return nil
end

--设置自动战斗的标志状态,在进入主界面时会使用
function NightmareDataCache:setAutoBackFlag( flag )
    -- body
    self.autoBackFlag = flag
end

function NightmareDataCache:isAutoFightFlag()
    return self.autoBackFlag
end

function NightmareDataCache:clearAutoFightFlag()
    self.autoBackFlag = false
end


return NightmareDataCache


