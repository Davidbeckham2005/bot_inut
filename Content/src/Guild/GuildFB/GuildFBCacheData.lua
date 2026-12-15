--[[
    文件名: GuildFBCacheData.lua
    描述：公会副本数据缓存
    创建人：yuechunlin
    创建时间：2017.02.20
-- ]]

local GuildFBCacheData = class("GuildFBCacheData", {})

function GuildFBCacheData:ctor(  )
	self.mFBInfo 	 = {} 		-- 副本的基本信息
	self.mFBNodeInfo = {} 		-- 副本的节点信息
end

-- 获取公会副本章节信息
function GuildFBCacheData:getChapterInfo( ... )
    return self.mFBNodeInfo
end

function GuildFBCacheData:getFBInfo( ... )
    return self.mFBInfo
end

--获取当前最多可购买的次数
function GuildFBCacheData:getMaxBuyCount( ... )
    local vipLv = NetworkResData:getPlayerInfo().Vip
    local canBuyCount = VipModel.items[vipLv].buyGuildFBNum

    -- 今天已经购买的次数
    local canBuyCount = canBuyCount - self.mFBInfo.DailyBuyCount
    return canBuyCount
end

-- 获取当前还有多少次的挑战次数
function GuildFBCacheData:getChallengeCount( ... )
    local defaultCount = GuildFbConfig.items[1].dayDekaronNum
    return math.max(defaultCount + self.mFBInfo.DailyBuyCount - self.mFBInfo.DailyFightCount, 0)
end

-- 获取首通奖励的领取状态 1,不能领取;2可以领取;3已经领取
function GuildFBCacheData:getFirstPassReward( chatperId )
    local tips = {
        [1] = TR("你还没有首次通过此章节,还不能领取奖励!"),
        [3] = TR("你已经领取了奖励"),
    }



    local ret = 1
    for _, v in ipairs(self.mFBInfo.FirstReward) do
        if tonumber(v) == chatperId then
            ret = 3
            return ret, tips[ret]
        end
    end

    if chatperId > self.mFBNodeInfo.ChapterId then
        ret = 1
    elseif chatperId < self.mFBNodeInfo.ChapterId then
        -- 看是否已经领取了奖励
        ret = 2
    else
        -- 需要查看当前是不是已经通关了
        if self.mFBNodeInfo.percent < 1 then
            ret = 1
        else
            ret = 2
        end
    end
    return ret, tips[ret]
end

-- 获取通关奖励的领取状态 1,不能领取;2可以领取;3已经领取
function GuildFBCacheData:getPassReward( chatperId )
    local tips = {
        [1] = TR("你还没有通过此章节,还不能领取奖励!"),
        [3] = TR("你已经领取了奖励"),
    }

    local ret = 1
    for _, v in ipairs(self.mFBInfo.ChapterReward) do
        if tonumber(v) == chatperId then
            ret = 3
            return ret, tips[ret]
        end
    end

    if chatperId > self.mFBNodeInfo.ChapterId then
        ret = 1
    elseif chatperId < self.mFBNodeInfo.ChapterId then
        -- 看是否已经领取了奖励
        ret = 2
    else
        -- 需要查看当前是不是已经通关了
        if self.mFBNodeInfo.percent < 1 then
            ret = 1
        else
            ret = 2
        end
    end
    return ret, tips[ret]
end

-- 获取下来的副本信息，处理下。
function GuildFBCacheData:setFBNodeInfo( nodeInfo )
    -- 计算关卡中每个人物的血量
    local function calcNodeTotalHp( nodeID )
        local tempModel = GuildFbNpcRelation.items[nodeID]
        local ret = 0
        for _, v in pairs(tempModel) do
            for _, o in pairs(v) do
                ret = ret + o.HP
            end
        end
        return ret
    end

    -- 计算当前每关的剩余血量
    local function calcNodeResidueHp( nodeInfo )
        local ret = 0
        for _, v in pairs(nodeInfo.HeroHpDic) do
            ret = ret + v
        end
        return ret
    end
    
    -- 当前章节的血量百分比
    local totalPercent = 0
    local nodeCount = 0

    for k, v in pairs(nodeInfo.NodeInfo or {}) do
        local totalHP = calcNodeTotalHp(tonumber(k))
        local residueHp = calcNodeResidueHp(v)

        -- 保存到每一个节点信息中
        local percent = (totalHP > 0) and (1 - residueHp / totalHP) or (tonumber(v.percent) or 0)
        v.percent = math.max(0, math.min(1, percent))

        totalPercent = totalPercent + v.percent

        nodeCount = nodeCount + 1
    end

    -- 保存到当前的章节信息当中
    nodeInfo.percent = (nodeCount > 0) and (totalPercent / nodeCount) or (tonumber(nodeInfo.percent) or 0)

    -- 缓存到当前对象中
    self.mFBNodeInfo = nodeInfo
end

-- 获取下来的副本基本信息处理下。
function GuildFBCacheData:setFBInfo( fbInfo )
    -- 把当前可以领取奖励的关卡处理下
    self.mFBInfo = fbInfo
end

---- 网络请求 获取工会副本基本信息 ----
function GuildFBCacheData:requestBaseInfo( callBack )
	LoadingWait:begin()
    HttpRequest("GuildFb", "GetInfo", {}, function ( response )
        LoadingWait:ends()
        if response.Status == 0 then
            self:setFBNodeInfo(response.Value.GlobalGuildFbInfo)
            self:setFBInfo(response.Value.GuildFbInfo)
            
            if callBack then
            	callBack(response)
            end
        end
    end)
end

-- 获取公会副本的节点信息 --
function GuildFBCacheData:requestFightInfo( chapterID, nodeID, callBack )
	LoadingWait:begin()
    HttpRequest("GuildFb", "GetFightInfo", {chapterID, nodeID}, function ( response )
        LoadingWait:ends()
        if response.Status == 0 then
            if callBack then
            	callBack(response)
            end
        end
    end)
end

-- 购买公会副本挑战次数
function GuildFBCacheData:requestBuyCount( times, callBack )
    LoadingWait:begin()
    HttpRequest("GuildFb", "BuyCount", {times}, function ( response )
        LoadingWait:ends()
        if response.Status == 0 then
            
            self:setFBInfo(response.Value.GuildFbInfo)
            if callBack then
                callBack(response)
            end
        end
    end)
end

-- 领取首次通关奖励
function GuildFBCacheData:requestGetPassReward( nodeId, rewardType, callBack )
    LoadingWait:begin()
    HttpRequest("GuildFb", "Reward", {nodeId, rewardType}, function ( response )
        LoadingWait:ends()
        if response.Status == 0 then
            -- 奖励展示
            ShowRewardGoods(response.Value.BaseGetGameResourceList)

            if rewardType == 1 then
                table.insert(self.mFBInfo.FirstReward, nodeId)
            else
                table.insert(self.mFBInfo.ChapterReward, nodeId)
            end

            if callBack then
                callBack(response)
            end
        end
    end)
end

return GuildFBCacheData