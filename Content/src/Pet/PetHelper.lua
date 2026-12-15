--[[
	文件名: PetHelper.lua
	描述: 战宠辅助函数
	创建人: wangzhi
	创建时间: 2016.11.14
--]]

local Ctrl = require("Common.Ctrl")

PetHelper = {}

PetHelper.mPetTalTree = {}  -- 保存整理战宠天赋树节点信息


-- 灵宠数据说明
--[[
-- 服务器返回的灵宠数据中，每个条目包含的字段如下
    {
        Id：战宠ID
        ModelId：模型ID
        Lv：等级
        CanUseTalNum: 可使用的天赋点数
        TotalNum: 已获取的天赋数
        BuffId: 额外天赋ID
        TalentInfoList : 天赋信息
        {
            {
                TalentID : 天赋ID
                TalentName ：天赋名
                TalentNum : 已点天赋点数
            }
            ...
        }
    },
]]

-- 过滤条件说明
--[[
    { 
        alwaysIdList = {}, -- 始终包含的条目Id列表
        excludeIdList = {}, -- 需要排除掉实体Id
        excludeModelIdList = {}, -- 需要排除掉模型Id

        notInFormation = false, -- 是否需要过滤掉上阵的图腾，默认为false
        petType = nil,  -- 需要获取的灵宠类型, 取值为 PetModel配置表的petType字段, 默认为nil
        colorLv = nil,  -- 需要获取的灵宠的颜色品级
        maxColorLv = nil, -- 最大颜色等级
        minColorLv = nil, -- 最小颜色等级

        Lv = nil, 需要的灵宠等级
        maxLv = nil, 最大等级
        minLv = nil, 最小等级

        activePointsNum,    -- 已激活的天赋点数
        
        isCompare = true,   -- 选择可合成的灵宠
        isRebirth = true,   -- 选择可重生的灵宠
        isResolve = true,   -- 选择可分解的灵宠
    }
]]

-- 检查一个条目是否满足条件
--[[
-- 参数
    petItem: 战宠信息，参考 “战宠数据说明”
    filter: 过滤条件 参考 “过滤条件说明”
]]
function PetHelper.checkOneItem(petItem, filter)
    -- 判断是否是始终需要的记录
    for k, id in ipairs(filter.alwaysIdList or {}) do
        if id == petItem.Id then return true end
    end
    
    -- 判断需要排除的实体Id
    for k, id in ipairs(filter.excludeIdList or {}) do
        if id == petItem.Id then return false end
    end

    -- 判断需要排除的模型Id
    for k, id in ipairs(filter.excludeModelIdList or {}) do
        if id == petItem.ModelId then return false end
    end

    -- 过滤掉已上阵的战宠
    if filter.notInFormation and PetHelper.isPetInTeam(petItem.Id) then  
        return false
    end

    if filter.Lv and filter.Lv ~= petItem.Lv then
        return false
    end
    if filter.maxLv and filter.maxLv < petItem.Lv then
        return false
    end
    if filter.minLv and filter.minLv > petItem.Lv then
        return false
    end

    if filter.activePointsNum and filter.activePointsNum ~= petItem.TotalNum - petItem.CanUseTalNum then
        return false
    end

    local tempModel = PetModel.items[petItem.ModelId]
    if filter.colorLv or filter.maxColorLv or filter.minColorLv then 
        local colorLv = tempModel.valueLv
        if filter.colorLv and colorLv ~= filter.colorLv then
            return false
        end
        if filter.minColorLv and colorLv < filter.minColorLv then
            return false
        end
        if filter.maxColorLv and colorLv > filter.maxColorLv then
            return false
        end
    end
    if filter.petType and filter.petType ~= PetModel.petType then
        return false
    end

    return true
end 

-- 根据战宠信息及天赋ID获取天赋描述
--[[
	params:
    	petInfo 			-- 战宠实例信息 
        petModelId          -- 战宠模型Id，仅当petInfo为空时生效，返回天赋初始描述

    	talentId 			-- 天赋ID
    	isNextLevelDesc 	-- 是否返回下一级天赋的描述，true:返回下一级的描述，false or nil:返回当前等级的描述，仅在当前天赋被激活且不为特技的条件下有效
--]]
function PetHelper.getPetTalentIntroduce(params)
    local petInfo         = params.petInfo
    local talentId        = params.talentId
    local isNextLevelDesc = params.isNextLevelDesc
    local petModelId      = params.petModelId

	local talItem = PetTalTreeModel and PetTalTreeModel.items and PetTalTreeModel.items[talentId]
	if not talItem then
		return ""
	end
	local descStr = nil

	-- 只传了天赋ID没有传战宠信息，默认返回原始描述
	if not petInfo and petModelId then
		descStr = talItem.intro or ""
		if descStr == "" then
			-- 特技只有1级，不可升级
			local buffItem = PetExtraBuffRelation and PetExtraBuffRelation.items and PetExtraBuffRelation.items[petModelId]
			local buffEntry = buffItem and (buffItem[talentId] or buffItem[0])
			descStr = (buffEntry and buffEntry.intro) or talItem.name or ""
		end

		return descStr
	end

	-- 该天赋是否已被激活
	local haveActived, talInfo = false, nil
	for k, v in pairs(petInfo.TalentInfoList or {}) do
		if v.TalentID == talentId then
			haveActived = true
			talInfo = v
			break
		end
	end

	-- 战宠特技，intro字段为空，需读取PetExtraBuffRelation.lua表
	if talItem.intro ~= "" then
		descStr = talItem.intro
		if haveActived then
			-- "人物伤害+600"/"人物PVP伤害+3%"二种情况
			if string.find(descStr, "%%") then
				local tempStr1 = string.split(descStr, "+")
				local tempStr2 = string.split(tempStr1[2], "%")

				local currNum = 0
				if isNextLevelDesc then
					if talInfo.TalentNum < talItem.totalNum then
						currNum = tonumber(tempStr2[1]) * (talInfo.TalentNum + 1)
						descStr = string.format("%s+%s%%", tempStr1[1], tostring(currNum))
					else
						descStr = nil
					end
				else
					currNum = tonumber(tempStr2[1]) * talInfo.TalentNum
					descStr = string.format("%s+%s%%", tempStr1[1], tostring(currNum))
				end
			else
				local tempStr = string.split(descStr, "+")
				local currNum = 0
				if isNextLevelDesc then
					if talInfo.TalentNum < talItem.totalNum then
						currNum = tonumber(tempStr[2]) * (talInfo.TalentNum + 1)
						descStr = string.format("%s+%s", tempStr[1], tostring(currNum))						
					else
						descStr = nil
					end
				else
					currNum = tonumber(tempStr[2]) * talInfo.TalentNum
					descStr = string.format("%s+%s", tempStr[1], tostring(currNum))						
				end
			end
		end	
	else
		-- 特技只有1级，不可升级
		local buffItem = PetExtraBuffRelation and PetExtraBuffRelation.items and PetExtraBuffRelation.items[petInfo.ModelId]
		local buffEntry = buffItem and (buffItem[talentId] or buffItem[0])
		descStr = (buffEntry and buffEntry.intro) or talItem.name or ""
	end

	return descStr
end

-- 根据战宠信息判断当前战宠是否有小红点，能够激活/升级的有小红点
--[[
	params:
	petInfo 			-- 战宠信息

	returns:
	redDotExist 		-- 是否有小红点
	ret 				-- 小红点列表 
	{
    	6021 = 0,
    	6073 = 0,
    	6061 = 1,
    	6161 = 0,
    	6121 = 1,
    	6041 = 0,
	}
--]]
function PetHelper.ifPetCanStep(petInfo)
	if not petInfo or not petInfo.ModelId then
		return false, {}
	end
	-- 剩余天赋点为0时，直接短路返回，避免遍历整棵天赋树并深拷贝列表
	local pointLeft = petInfo.CanUseTalNum or 0
	if pointLeft <= 0 then
		return false, {}
	end

	-- 天赋激活信息表
	local talInfoList = {}
	for i, v in ipairs(petInfo.TalentInfoList or {}) do
	 	talInfoList[v.TalentID] = v
	end 

	-- 战宠模型
	local petModel = PetModel.items[petInfo.ModelId]
	if not petModel then
		return false, {}
	end
	local curLayer = petInfo.Layer or 0
	-- 获取天赋节点配置表
	local talNodeList = PetHelper.getPetTalTreeNode(petModel.valueLv)

	-- 预计算同名战宠或碎片的持有数量（整个天赋树只查一次，而非每个节点查一次）
	local selfHaveNum = nil
	local function getSelfMaterialHaveNum()
		if selfHaveNum ~= nil then
			return selfHaveNum
		end
		if petModel.valueLv <= 3 then
			selfHaveNum = PetHelper.countPetByModelId(petModel.ID, {
				excludeIdList = {petInfo.Id},
				Lv = 1,
				activePointsNum = 0
			})
		else
			local rebornList = AnalysisStrResList(petModel.rebornOutput or "")
			local debrismodelId = rebornList[1] and rebornList[1].modelId or 0
			selfHaveNum = debrismodelId > 0 and Ctrl.getItemCount{type=ResourcetypeSub.ePetDebris, modelId=debrismodelId} or 0
		end
		return selfHaveNum
	end

	local ret = {}
	local redDotExist = false
	for i, layerNodes in ipairs(talNodeList) do
		for j, node in ipairs(layerNodes) do
			-- 先判断是否处于可激活/升级层，再核算材料，避免无效解析与遍历
			local needRedDot = false
			if i <= curLayer then
				if talInfoList[node.ID] and (talInfoList[node.ID].TalentNum or 0) < (node.totalNum or 0) then
					needRedDot = true
				end
			elseif i <= curLayer + 1 then
				needRedDot = true
			end

			local canUpgrade = false
			if needRedDot then
				local isEnough1, isEnough2 = true, true
				local resList = string.split(node.perExp or "", "|")
				local index = talInfoList[node.ID] and ((talInfoList[node.ID].TalentNum or 0) + 1) or 1
				local needNum = resList[index] and tonumber(resList[index]) or 0
				if needNum > 0 and getSelfMaterialHaveNum() < needNum then
					isEnough1 = false
				end

				if isEnough1 then
					local useList = AnalysisStrResList(node.perUseStr or "")
					for _, v in ipairs(useList) do
						local haveNum = Ctrl.getItemCount{type=v.resourcetypeSub, modelId=v.modelId}
						if haveNum < v.count then
							isEnough2 = false
							break
						end
					end
				end

				canUpgrade = isEnough1 and isEnough2
			end

			ret[node.ID] = canUpgrade and 1 or 0
			if canUpgrade then
				redDotExist = true
			end
		end
	end

	return redDotExist, ret
end

-- 上阵宠物有天赋小红点
function PetHelper.slotPetCanStep(petInfo)
    local slotInfos = NetworkResData:getFormationInfo(false).SlotInfos or {}
    for k, v in ipairs(slotInfos) do
        if v.Pet and next(v.Pet)~=nil and PetHelper.ifPetCanStep(v.Pet) then
            return true
        end
    end

    return false
end

-- 根据实例id获取战宠信息
-- function PetHelper.getPetInfoById(uuid)
--     if not uuid or uuid == EMPTY_ENTITY_ID then return end

-- 	local info

-- 	if next(Player.petInfo)~=nil then
-- 		for k, pet in ipairs(Player.petInfo) do
-- 			if pet.Id == uuid then
-- 				info = pet
-- 			end
-- 		end
-- 	end

-- 	return info
-- end

-- 获取获取战宠属性
-- params:{
--     petId
--     calcTalent
--     isNextLvAttr
--     petInfo
-- }
function PetHelper.getPetAttrs(params)
    local uuid         = params.petId
    local calcTalent   = params.calcTalent~=false
    local isNextLvAttr = params.isNextLvAttr
    local petInfo      = params.petInfo or NetworkResData:getPet(uuid)
    local petConfig    = petInfo and PetModel.items[petInfo.ModelId]
    if not petInfo or not petConfig then
        return {
            [Fightattr.eAP]  = 0,
            [Fightattr.eDEF] = 0,
            [Fightattr.eHP]  = 0,
        }
    end

    local ret = {}
    -- 升级属性
    local lvFactor = 1 + petConfig.upR * ((petInfo.Lv or 1) - 1)
    ret[Fightattr.eAP]  = petConfig.APBase  * lvFactor -- 攻
    ret[Fightattr.eDEF] = petConfig.DEFBase * lvFactor -- 防
    ret[Fightattr.eHP]  = petConfig.HPBase  * lvFactor -- 血

    -- 基础加成
    if not isNextLvAttr then
        local lvFactor = 1 + petConfig.upR * ((petInfo.Lv or 1) - 1)
        ret[Fightattr.eAP]  = petConfig.APBase  * lvFactor -- 攻
        ret[Fightattr.eDEF] = petConfig.DEFBase * lvFactor -- 防
        ret[Fightattr.eHP]  = petConfig.HPBase  * lvFactor -- 血
    else
        -- 当前已是最大等级 返回空表
        local maxLv = tonumber(petConfig.lvMax) or 100
        if (tonumber(petInfo.Lv) or 1) >= maxLv then
            return {}
        end

        local lvFactor = 1 + petConfig.upR * ((petInfo.Lv or 1) + 1 - 1)
        ret[Fightattr.eAP]  = petConfig.APBase  * lvFactor -- 攻
        ret[Fightattr.eDEF] = petConfig.DEFBase * lvFactor -- 防
        ret[Fightattr.eHP]  = petConfig.HPBase  * lvFactor -- 血
    end

    -- 天赋加成
    local tempList = {}
    tempList[Fightattr.eAP]  = 0
    tempList[Fightattr.eDEF] = 0
    tempList[Fightattr.eHP]  = 0
    if calcTalent and petInfo.TalentInfoList then
        for i, talentInfo in ipairs(petInfo.TalentInfoList) do
            -- 单个天赋
            local talentModel = PetTalTreeModel.items[talentInfo.TalentID]
            if talentModel then
                local attrs = AnalysisStrAttrList(talentModel.perAttrStr or "")
                local num = talentInfo.TalentNum or 0
                for _, item in ipairs(attrs) do
                    if item.fightattr == Fightattr.eAP then
                        tempList[Fightattr.eAP] = tempList[Fightattr.eAP] + (item.value or 0) * num
                    elseif item.fightattr == Fightattr.eDEF then
                        tempList[Fightattr.eDEF] = tempList[Fightattr.eDEF] + (item.value or 0) * num
                    elseif item.fightattr == Fightattr.eHP then
                        tempList[Fightattr.eHP] = tempList[Fightattr.eHP] + (item.value or 0) * num
                    end
                end
            end
        end
    end

    -- 总加成
    ret[Fightattr.eAP]  = ret[Fightattr.eAP]  + (tempList[Fightattr.eAP] or 0)
    ret[Fightattr.eDEF] = ret[Fightattr.eDEF] + (tempList[Fightattr.eDEF] or 0)
    ret[Fightattr.eHP]  = ret[Fightattr.eHP]  + (tempList[Fightattr.eHP] or 0)

    return ret
end

-- 根据模型id获取战宠基础属性
function PetHelper.getPetBaseAttrs(modelid, calcTalent)
    -- 模型
    local petConfig = PetModel.items[modelid]
    calcTalent = calcTalent ~= false

    local ret = {}
    -- 基础属性
    ret[Fightattr.eAP]  = petConfig.APBase
    ret[Fightattr.eDEF] = petConfig.DEFBase
    ret[Fightattr.eHP]  = petConfig.HPBase

    return ret
end

-- 根据模型id创建战宠技能图标
function PetHelper.createPetSkillIcon(modelid)
    -- 模型
    local petConfig = PetModel.items[modelid]
    local pic       = petConfig.skillPic
    local header    = ui.newSprite(pic)

    return header
end

-- 根据实例信息获取获取技能描述
-- 参数: petInfo 服务器战宠实例结构
-- 参数: calcTalent 是否计算天赋，默认为true
-- 参数: colors 颜色值列表，例：{Enums.Color.eRedH, Enums.Color.eBrownH}
function PetHelper.getPetSkillDes(petInfo, calcTalent)
    local petInfo = petInfo -- 实例信息
    local petConfig = petInfo and PetModel.items[petInfo.ModelId]
    if not petConfig then
        return ""
    end
    calcTalent = calcTalent ~= false

    -- 计算系数(与设计文档一致)
    local n = petConfig.atkFactor or 0
    local m = 0
    local e = 0

    -- 天赋
    if calcTalent and petInfo.TalentInfoList then
        for i, talentInfo in ipairs(petInfo.TalentInfoList) do
            -- 单个天赋
            local talentModel = PetTalTreeModel.items[talentInfo.TalentID]
            if talentModel then
                m = m + (talentModel.perExtraAtkFactorR or 0) * (talentInfo.TalentNum or 0)
                e = e + (talentModel.perExtraAtkDamage or 0) * (talentInfo.TalentNum or 0)
            end
        end
    end

    -- 描述
    local origin = petConfig.atkIntroTemplate or TR("未知技能: %s")

    local value = (n*(1+m/100)) .. "%"
    if e > 0 then
        value = value .. "+" .. e
    end

    -- 颜色
    if colors then
        value = colors[1] .. value .. colors[2]
    end

    local des = string.format(origin, value)

    -- 额外BUFF
    if calcTalent and petInfo.BuffId and petInfo.BuffId ~= "" and petInfo.BuffId ~= 0 then
        local buffModel = PetExtraBuffRelation and PetExtraBuffRelation.items and PetExtraBuffRelation.items[petInfo.ModelId]
        if buffModel then
            local targetBuffId = tostring(petInfo.BuffId)
            for i, info in pairs(buffModel) do
                if info and tostring(info.buffIDs) == targetBuffId then
                    des = des .. "; " .. (info.intro or "")
                    break
                end
            end
        end
    end

    return des
end

-- 根据实例id判断战宠是否上阵
-- 返回 bool, 卡槽id
function PetHelper.isPetInTeam(uuid)
    local slotInfo = NetworkResData:getFormationInfo(false).SlotInfos or {}

    for k, v in ipairs(slotInfo) do
        if v.Pet and next(v.Pet) then
            if v.Pet.Id == uuid then return true, k end
        end
    end

    return false
end

-- 根据模型id判断战宠是否上阵
-- 返回 bool, 卡槽id
function PetHelper.isPetModelIdInTeam(modelId)
    local slotInfo = NetworkResData:getFormationInfo(false).SlotInfos or {}

    for k, v in ipairs(slotInfo) do
        if v.Pet and next(v.Pet) then
            if v.Pet.ModelId == modelId then return true end
        end
    end

    return false
end

-- 根据实例id 返回战宠技能释放排序
-- 返回 排序
function PetHelper.getPetskillOrd(uuid)
    local petInTeam, petSlotId = PetHelper.isPetInTeam(uuid)
    local skillOrd = 0

    if not petInTeam then return skillOrd end

    local petFormationInfo  = NetworkResData:getPetFormationInfo(false) or {}
    local petFormationStr   = petFormationInfo.FormationStr
    if not petFormationStr or petFormationStr == "" then
        petFormationStr = "1,2,3,4,5,6"
    end
    local petFormationTable = string.split(petFormationStr, ",")

    for ord, slotId in ipairs(petFormationTable) do
        if tonumber(slotId) == petSlotId then skillOrd = ord break end
    end

    return skillOrd
end

-- 获取上阵战宠实例id列表 可直接传入详情/升级/天赋页面
-- 返回
-- petList:
--     {
--         {
--             "Id" = 实例id
--             "slotIndex" = 阵容插槽id
--         }...
--     }
function PetHelper.getSlotPetIdList()
    local list = {}
    local slotInfos = NetworkResData:getFormationInfo(false).SlotInfos or {}

    for k, info in ipairs(slotInfos) do
        if info.Pet and next(info.Pet) then
            table.insert(list, {Id=info.Pet.Id, slotIndex=k})
        end
    end

    return list
end

-- 整理战宠天赋树节点信息, 整理后的数据结构为
--[[
    {
        [valueLv] = {  -- valueLv 是 PetTalTreeModel 配置表中的“价等”字段
            [layer] = {  -- layer是 PetTalTreeModel 配置表中的“层数”字段
                {
                    ID = 3011,
                    valueLv = 3,
                    name = "伤害",
                    layer = 1,
                    node = 1,
                    ifActive = false,
                    totalNum = 1,
                    perAttrStr = "201|1000",
                    perExtraAtkDamage = 0,
                    perExtraAtkFactorR = 0,
                    perExp = "10|11|12|13|14",
                    perUseStr = "1605,16050001,100",
                    intro = "xxx",
                    pic = ""
                },
                ....

            }
        }
    }
]]
function PetHelper.dealPetTalTreeModel()
    if next(PetHelper.mPetTalTree) ~= nil then
        return
    end
    PetHelper.mPetTalTree = {}
    for _, item in pairs(PetTalTreeModel.items) do
        PetHelper.mPetTalTree[item.valueLv] = PetHelper.mPetTalTree[item.valueLv] or {}
        PetHelper.mPetTalTree[item.valueLv][item.layer] = PetHelper.mPetTalTree[item.valueLv][item.layer] or {}
        table.insert(PetHelper.mPetTalTree[item.valueLv][item.layer], item)
    end

    -- 对战宠天赋树中每层数据进行排序
    for _, valueLvItems in pairs(PetHelper.mPetTalTree) do
        for _, layerItems in pairs(valueLvItems) do
            table.sort(layerItems, function(item1, item2) 
                return item1.node < item2.node
            end)
        end
    end
end

-- 获取 战宠天赋数节点模型表 中某价等 或某价等的某一层的配置节点数据
--[[
-- 参数
    valueLv: 需要获取节点的价等
    layer: 需要获取节点的层树，如果该字段为nil，表示获取该价等的所有层的数据
-- 返回值
    layer 为nil时返回:
        {
            [layer] = {
                节点数据1,
                节点数据2,
                ...
            }
        }
    layer 不为nil时返回:
        {
            节点数据1,
            节点数据2,
            ...
        }
]]
function PetHelper.getPetTalTreeNode(valueLv, layer)
    -- 整理战宠天赋树节点信息
    PetHelper.dealPetTalTreeModel()

    local tempList = PetHelper.mPetTalTree[valueLv or 0] or {}
    if layer then
        return tempList[layer] or {}
    else
        return tempList
    end
end

--- O(bucket) 统计同模型战宠数量（不深拷贝，不分配结果表）
function PetHelper.countPetByModelId(modelId, filter)
    local bucket = NetworkResData.mPetAssistCache
        and NetworkResData.mPetAssistCache.modelList
        and NetworkResData.mPetAssistCache.modelList[modelId]
    if not bucket then
        return 0
    end
    local count = 0
    for _, v in ipairs(bucket) do
        if not filter or PetHelper.checkOneItem(v, filter) then
            count = count + math.max(1, tonumber(v.Num) or 1)
        end
    end
    return count
end

--- 根据图腾模型Id获取战宠列表
--[[
-- 参数
    modelId: 战宠的模型Id
    filter: 过滤条件 参考 “过滤条件说明”
-- 返回值
    返回该战宠模型Id的实例列表，单个战宠的信息参考文件头部的 “战宠数据说明” 
 ]]
function PetHelper.getPetByModelId(modelId, filter)
    local bucket = NetworkResData.mPetAssistCache
        and NetworkResData.mPetAssistCache.modelList
        and NetworkResData.mPetAssistCache.modelList[modelId]
    if not bucket then
        return {}
    end

    local ret = {}
    for _, v in ipairs(bucket) do
        if not filter or PetHelper.checkOneItem(v, filter) then
            table.insert(ret, clone(v))
        end
    end

    return ret
end

-- 是否有封妖碎片可以合成 判断小红点
function PetHelper.ifCanComposePetDebris()
    local canCompose = false
    local goodsData = NetworkResData:getGoodsList() or {}
    
    for i, data in pairs(goodsData["PetDebris"] or {}) do
        local cfg = data and GoodsModel.items[data.GoodsModelId]
        if data and cfg and (data.Num or 0) >= (cfg.maxNum or 999999) then
            canCompose = true
            break 
        end
    end

    return canCompose
end