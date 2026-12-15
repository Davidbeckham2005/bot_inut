--[[
-- 文件名：WelfareData.lua
-- 描述：福利多多活动数据
-- 创建人：杨科
-- 创建时间：2015.06.10
--]]

local Ctrl = require("Common.Ctrl")
local WelfareData = {}

-- 福利多多活动
local WelfareActivity = {
-- 福利多多-竞技场
[ModuleSub.eTimedWelfareMaxJJC]           = function(extraInfo)
local times = extraInfo["RefNum"]
return times * 100
end,
-- 福利多多-斗武大会
[ModuleSub.eTimedWelfareMaxDWDH]          = function(extraInfo)
local times = extraInfo["RefNum"]
return times * 100
end,
-- 福利多多-勇闯金库
[ModuleSub.eTimedWelfareMaxYCJK]          = function(extraInfo)
local times = extraInfo["RefNum"]
return times
end,
-- 福利多多-装备召唤打折
[ModuleSub.eTimedWelfareMaxEquip]         = function(extraInfo)
local times = extraInfo["RefNum"]
return times
end,
-- 福利多多-主将召唤打折
[ModuleSub.eTimedWelfareMaxHero]          = function(extraInfo)
local times = extraInfo["RefNum"]
return times
end,
-- 福利多多-装备合成暴击
[ModuleSub.eTimedWelfareEquipCompareCrid] = function(extraInfo)
return 100
end,
-- 福利多多-装备召唤暴击
[ModuleSub.eTimedWelfareEquipCallCrid]    = function(extraInfo)
return 100
end,
}

function WelfareData:isModuleOpen(moduleID)
    local activityInfo = NetworkResData:getTimedActivityOpenInfo(true, true)
    if activityInfo[moduleID] then
        local endDate = activityInfo[moduleID][1]["EndDate"]
        if endDate > NetworkResData:getCurrentTime() then
            return true, activityInfo[moduleID][1]
        end
    end
    return false
end

-- 获取竞技场声望加成百分数(双倍时返回200,无活动时无返回)
function WelfareData:getJJC()
    return self:do_GetData(ModuleSub.eTimedWelfareMaxJJC)
end

-- 获取斗武大会武勋加成百分数(双倍时返回200,无活动时无返回)
function WelfareData:getDWDH()
    return self:do_GetData(ModuleSub.eTimedWelfareMaxDWDH)
end

-- 获取勇闯金库金币加成(双倍时返回200,无活动时无返回)
function WelfareData:getGGZJ()
    return self:do_GetData(ModuleSub.eTimedWelfareMaxYCJK)
end

-- 福利多多-装备召唤打折系数(五折时返回50)
function WelfareData:getRecruitEquip()
    return self:do_GetData(ModuleSub.eTimedWelfareMaxEquip)
end

-- 福利多多-主将召唤打折(五折时返回50)
function WelfareData:getRecruitHero()
    return self:do_GetData(ModuleSub.eTimedWelfareMaxHero)
end

function WelfareData:do_GetData(moduleID)
    local isOpen, info = self:isModuleOpen(moduleID)
    if isOpen then
        if info["ExtraInfo"] and info["ExtraInfo"]["RefNum"] then
            return WelfareActivity[moduleID](info["ExtraInfo"])
        end
    end
end

return WelfareData
