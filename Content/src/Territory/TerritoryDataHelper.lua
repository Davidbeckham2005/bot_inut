--[[
-- 文件名：TerritoryDataHelper.lua
-- 描述：领地奖励
-- 创建人：杨科
-- 创建时间：2015.05.25
--]]
local Ctrl = require("Common.Ctrl")

local TerritoryDataHelper = {}

-- @根据节点ID获取该节点掉落数据
function TerritoryDataHelper:getDropRelation(id)
    local data = self:initDropRelationData()

    return data[id]
end

-- @获取节点模型
function TerritoryDataHelper:getNodeModel(id)
    local data = self:initCrusadeNodeModelData()
    return data[id]
end

-- @根据节点ID获取该节点首通掉落数据
function TerritoryDataHelper:getFirstRewards(id)
    local data = self:getNodeModel(id)
    return data and data.firstReward
end

-- @判读该将是否可以参与镇守
function TerritoryDataHelper:isHeroCanBeMayor(heroModelID)
    local isTaleHero = Ctrl.isHeroTale(heroModelID) -- 是否神将
    local isMayoring = self:isHeroMayoring(heroModelID)  -- 是否镇守中
    -- local isPlayer = Ctrl.isPlayerModel(heroModelID) -- 是否主角
    local isQualityOK = self:isHeroQualityOK(heroModelID) -- 是否在产出资质里

    if isTaleHero then
        return false, TR("神将无法镇守")
    elseif isMayoring then
    return false, TR("该主将正在镇守其他领地")
    -- elseif isPlayer then
    --     return false, TR("主角不能用于镇守")
elseif not isQualityOK then
return false, TR("橙色人物才能镇守哦")
end
return true
end

--
function TerritoryDataHelper:isHeroQualityOK(heroModelID)
    pcall(require, "Config.CrusadeNodeDropHeroRelation")
    require("Config.HeroModel")
    local heroCfg = HeroModel and HeroModel.items and HeroModel.items[heroModelID]
    if not heroCfg or not CrusadeNodeDropHeroRelation or not CrusadeNodeDropHeroRelation.items then
        return false
    end
    local quality = heroCfg.quality
    for _, v in ipairs(CrusadeNodeDropHeroRelation.items) do
        if v.heroQuality == quality then
            return true
        end
    end
    return false
end

-- @设置领地数据
--[[
{
CrusadeInfo:玩家领地征伐信息
{
TowerCount:层数
OutfireCount:灭火次数
OutfireRecoverDate:下次灭火次数恢复时间
}
CrusadeEventInfo:玩家BOSS节点占领事件信息
[
{
NodeId:节点ID
HeroModelId:学员模型Id
EndDate:巡逻结束时间
EventInfo:事件列表
[
Crdate:创建时间
NodeId:节点Id
Type:事件类型(0:未掉落1:起火2:掉落10:其他玩家灭火11:主将碎片掉落)
EventId:事件Id
SerialNumber:描述序号Id
IsFire:是否是着火状态
Reward:奖励字符串
OutFireTime:灭火时间
OutFirePlayerId:灭火玩家Id
Name:灭火玩家名称
]
}
]
}
--]]
function TerritoryDataHelper:setTerritoryInfo(data)
    data = clone(data)
    local tmpNodeEventInfo = {}
    local mayoringHero = {}
    for _, v in pairs(data.CrusadeEventInfo) do
        tmpNodeEventInfo[v.NodeId] = v
        mayoringHero[v.HeroModelId] = true
    end
    data.CrusadeEventInfo = tmpNodeEventInfo

    self.mTerritoryInfo = data
    self.mMayoringHero = mayoringHero
end

-- 更新CrusadeInfo
function TerritoryDataHelper:updateMyTerritoryInfo(info)
    if not self.mTerritoryInfo then
        return nil
    end
    self.mTerritoryInfo.CrusadeInfo = info
end

-- 获取节点数据
function TerritoryDataHelper:getNodeInfo(nodeID)
    if not self.mTerritoryInfo then
        return nil
    end
    return self.mTerritoryInfo.CrusadeEventInfo[nodeID]
end

-- 更新节点信息
-- nodeInfo为单个节点信息时传入nodeID
-- nodeInfo为所有节点信息时不传nodeID
function TerritoryDataHelper:updateNodeInfo(nodeInfo, nodeID)
    if not self.mTerritoryInfo then
        return
    end

    if not self.mTerritoryInfo.CrusadeEventInfo then
        self.mTerritoryInfo.CrusadeEventInfo = {}
    end

    if nodeID then
        if not nodeInfo then
            -- 删除节点信息
            local nodeInfo = self.mTerritoryInfo.CrusadeEventInfo[nodeID]
            if nodeInfo then
                self.mMayoringHero[nodeInfo.HeroModelId] = nil
                self.mTerritoryInfo.CrusadeEventInfo[nodeID] = nil
                -- table.remove(self.mTerritoryInfo.CrusadeEventInfo, nodeID)
            end
        else
        self.mTerritoryInfo.CrusadeEventInfo[nodeID] = nodeInfo
    end
else
self.mTerritoryInfo.CrusadeEventInfo = nodeInfo
end
end

-- 主将模型是否镇守中
function TerritoryDataHelper:isHeroMayoring(heroModelID)
    if not self.mMayoringHero then
        return nil
    end
    return self.mMayoringHero[heroModelID] or false
end

-- @领地状态
-- 1:未占领、2:未巡逻、3:巡逻中、4:可领取奖励
TerritoryDataHelper.eBossHave = 1
TerritoryDataHelper.eEmpty    = 2
TerritoryDataHelper.eMayoring = 3
TerritoryDataHelper.eMayorEnd = 4
function TerritoryDataHelper:getNodeStatus(nodeID)
    if not self.mTerritoryInfo then
        return nil
    end

    if nodeID >= self.mTerritoryInfo.CrusadeInfo.TowerCount then
        return TerritoryDataHelper.eBossHave
    elseif not self.mTerritoryInfo.CrusadeEventInfo[nodeID] then
    return TerritoryDataHelper.eEmpty
elseif self.mTerritoryInfo.CrusadeEventInfo[nodeID].EndDate > NetworkResData:getCurrentTime() then
local nodeInfo = self:getNodeInfo(nodeID)
local isFire = nodeInfo.EventInfo and nodeInfo.EventInfo[#nodeInfo.EventInfo] and nodeInfo.EventInfo[#nodeInfo.EventInfo].IsFire or 0
isFire = tonumber(isFire) > 0
return TerritoryDataHelper.eMayoring, isFire
else
return TerritoryDataHelper.eMayorEnd
end
end


-- 清除数据
function TerritoryDataHelper:clear()
    self.mTerritoryInfo = nil
    self.mMayoringHero = nil
end

--[[-- * * * * * * * * * * * * * * * * * * * * * * * * * * * --]]--
function TerritoryDataHelper:initDropRelationData()
    if not self.mNodeDropRelationData then
        self:do_initDropRelationData()
    end

    return self.mNodeDropRelationData
end

function TerritoryDataHelper:do_initDropRelationData()
    pcall(require, "Config.CrusadeNodeDropRelation")
    local nodeDropRelationData = {}
    for _, v in ipairs((CrusadeNodeDropRelation and CrusadeNodeDropRelation.items) or {}) do
        local nodeID = v.nodeModelID
        if not nodeDropRelationData[nodeID] then
            nodeDropRelationData[nodeID] = {}
        end

        -- 解析资源字符串
        local rewards = AnalysisStrResList(v.dropResource)
        local v = clone(v)
        v.dropResource = rewards

        table.insert(nodeDropRelationData[nodeID], v)
    end

    self.mNodeDropRelationData = nodeDropRelationData
end

function TerritoryDataHelper:initCrusadeNodeModelData()
    if not self.mCrusadeNodeModelData then
        self:do_initCrusadeNodeModelData()
    end

    return self.mCrusadeNodeModelData
end

function TerritoryDataHelper:do_initCrusadeNodeModelData()
    pcall(require, "Config.CrusadeNodeModel")
    local crusadeNodeModelData = {}
    local crusadeItems = (CrusadeNodeModel and CrusadeNodeModel.items) or {}
    for i = 1, #crusadeItems do
        local mapNodeData = crusadeItems[i]
        for _, v in pairs(mapNodeData) do
            -- 解析资源字符串
            local rewards = AnalysisStrResList(v.firstReward)
            local v = clone(v)
            v.firstReward = rewards

            crusadeNodeModelData[_] = v
        end
    end

    self.mCrusadeNodeModelData = crusadeNodeModelData
end

return TerritoryDataHelper
