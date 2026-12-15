--[[
    文件名：GodDomainChipBuffCalc.lua
    描述：天空之城飞行器技能的cd和持续时间的计算
    创建人：yuechunlin
    创建时间：2017.04.17
-- ]]

--[[
    playerInfo:   玩家信息的引用
    buffInfo:     要使用的技能的引用
    {
		"SkillId": "技能id (int)"
		"CdTime": "冷却时间	(int)"
		"ValidTime": "有效时间 (int)"
	}
    isAffect:   是否需要使用完成就移除
]]

local GodDomainChipBuffCalc = class("GodDomainChipBuffCalc", {})

function GodDomainChipBuffCalc:ctor( args )
	self.mPlayerInfo = args.playerInfo
	self.mBuffInfo = args.buffInfo --not args.isAffect and clone(buffInfo) or args.buffInfo
	self.mUsePlayerId = args.usePlayerId
	self.mIsAffect = args.isAffect

	self.mStatus = GodDomainHelper.BuffStatus.eReady
	self:dealBuffStatus()

	self.mUpdateCallback = nil
	self.mRefreshCallback = nil

	if self.mBuffInfo and (self.mBuffInfo.ValidTime or 0) > 0 then
		self:modifyBuffChangeVal(1)
	end
end

function GodDomainChipBuffCalc:update( dt )
	if self.mBuffInfo.ValidTime > 0 then
		self.mBuffInfo.ValidTime = self.mBuffInfo.ValidTime - 1
		if self.mBuffInfo.ValidTime <= 0 then
			self:modifyBuffChangeVal(-1)
			local _ = self.mRefreshCallback and self.mRefreshCallback(self, self.mPlayerInfo)
		end
	end

	if self.mBuffInfo.CdTime > 0 then
		self.mBuffInfo.CdTime = self.mBuffInfo.CdTime - 1
	end

	self:dealBuffStatus()

	local _ = self.mUpdateCallback and self.mUpdateCallback(self, self.mBuffInfo)
	return self.mStatus
end

function GodDomainChipBuffCalc:dealBuffStatus( ... )
	if self.mBuffInfo.ValidTime > 0 then
		self.mStatus = GodDomainHelper.BuffStatus.eInUse
	else
		if self.mIsAffect == true then
			self.mStatus = GodDomainHelper.BuffStatus.eRemove
		else
			if self.mBuffInfo.CdTime > 0 then
				self.mStatus = GodDomainHelper.BuffStatus.eInCD
			else
				self.mStatus = GodDomainHelper.BuffStatus.eReady
			end
		end
	end
end

function GodDomainChipBuffCalc:setUpdaterCallBack( updateCallback )
	self.mUpdateCallback = updateCallback
end

function GodDomainChipBuffCalc:setRefreshCallBack( refreshCallback )
	self.mRefreshCallback = refreshCallback
end

function GodDomainChipBuffCalc:compare( playerId, skillId, usePlayerId )
	return playerId == self.mPlayerInfo.PlayerId and self.mBuffInfo.SkillId == skillId and self.mUsePlayerId == usePlayerId
end

function GodDomainChipBuffCalc:getBuffStatus(  )
	return self.mStatus
end

function GodDomainChipBuffCalc:getCdTime(  )
	return self.mBuffInfo.CdTime
end

function GodDomainChipBuffCalc:getValidTime(  )
	return self.mBuffInfo.ValidTime
end

-- 在技能开始使用或者结束使用,需要修改因为buff所加成的属性
function GodDomainChipBuffCalc:modifyBuffChangeVal( diffDir )
	local buffModel = GoddomainChipbuffModel.items[self.mBuffInfo.SkillId]

	if buffModel.buffEffectType == GoddomainChipbuff.eSpeed then
		self.mPlayerInfo.Speed = self.mPlayerInfo.Speed + buffModel.changeValue * diffDir
	else
	end
end

return GodDomainChipBuffCalc