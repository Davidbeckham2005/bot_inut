--[[
    文件名：GetHeroAttribute
	描述：
	创建人：黄涛（大）
	创建时间：2014.05.05
-- ]]

GetHeroAttribute = {}
--[[
----获得强化的基础属性
    modelID:武将的模型ID
    level :传入等级

--]]
function GetHeroAttribute:getHeroBaseUpdateInfor(modelID, level)
    local infor = ConfigFunc:getHeroLvAttr(modelID, level)
    return infor
end

--[[
--infor(获得武将的进皆属性),inforR(攻击生命防御加成属性)
  modelID:武将的模型ID
  step:武将的突破次数
--]]
function GetHeroAttribute:getHeroBaseStepInfor(modelID, step)
    local infor = {}
    local inforR = {}
    local tempInfor = {}

    local heroTable = HeroModel.items[modelID]
    infor.HP = 0
    infor.AP = 0
    infor.DEF = 0
    infor.FSP = heroTable.FSP

    --进阶属性
    local tempStepItem = ConfigFunc:getHeroStepAttr(modelID, step)
    if tempStepItem then
        infor.HP = tempStepItem.HP
        infor.AP = tempStepItem.AP
        infor.DEF = tempStepItem.DEF
        infor.FSP = infor.FSP + tempStepItem.FSP
    end

    return infor, inforR
end

--[[
--infor(获得武将的进皆属性),inforR(攻击生命防御加成属性)
  modelID:武将的模型ID
  demon:武将的妖化次数
]]
function GetHeroAttribute:getHeroBaseDemonInfor( modelID, demonLv )
    return ConfigFunc:getHeroDemonAttr(modelID, demonLv)
end

--[[
--获得武将的羁绊属性
--modelID:武将模型ID
-- 两个返回值,第一个返回值PRValueList为武将羁绊数值列表,
-- PRDescribeList为武将羁绊文字描述列表
--isShowHeroInfor:是否是学员展示界面，如果为true，则表明需要羁绊数据
 ]]
function GetHeroAttribute:getHeroBasePRInfor(EntityID, modelID, isShowHeroInfor)

    --如果该将未上阵，直接返回
    if not isShowHeroInfor and not NetworkResData:heroInFormation(EntityID)  then
        return
    end
    --如果羁绊表里面没找到羁绊，直接返回，并且
    if not HeroPrRelation.items[modelID] then
        print(string.format(TR("%d不存在羁绊"), modelID))
        return
    end
    --羁绊order列表
    local orderList = HeroPrRelation.items[modelID]
    --最终的羁绊数值列表
    local PRValueList = {}
    --文字描述列表
    local PRDescribeList = {}

    for i = 1, #orderList do

        --羁绊ID
        local PRId = orderList[i].PRModelId
        --羁绊类型
        local  PRType = PrModel.items[PRId].typeID

        --羁绊成员ID列表(当时hero的时候可能有多个)
        local tableMemberIdList = string.splitBySep(PrModel.items[PRId].member,",")
        --羁绊是否有效
        local istrue = true



        if PRType == ResourcetypeSub.eHero then
            --todo 学员羁绊
            --判断羁绊成员是否上阵
            if NetworkResData:heroInFormation(EntityID) then
                for j, v2 in pairs(tableMemberIdList) do

                    local newMemberList = string.splitBySep(tableMemberIdList,"|")
                    local temp = false
                    for k, v3 in pairs(newMemberList) do
                        if GetHeroAttribute:isHeroPR(tonumber(newMemberList[k])) == true then
                            temp = true
                        end
                    end

                    if temp == false then
                        istrue = false
                    end
                    --                    if GetHeroAttribute:isHeroPR(tonumber(tableMemberIdList[j])) == false then
                    --                        istrue = false
                    --                    end
                end
            else
                istrue = false
            end

        elseif PRType == ResourcetypeSub.eWeapon or
                PRType == ResourcetypeSub.eHelmet or
                PRType == ResourcetypeSub.eClothes or
                PRType == ResourcetypeSub.eNecklace or
                PRType == ResourcetypeSub.ePants or
                PRType == ResourcetypeSub.eShoe then
            --todo 装备羁绊
            for j, v2 in pairs(tableMemberIdList) do
                local newMemberList = string.splitBySep(tableMemberIdList,"|")
                local temp = false

                for k, v3 in pairs(newMemberList) do
                    if GetHeroAttribute:isEquipOrtreasurePR(EntityID, tonumber(newMemberList[k]), Resourcetype.eEquipment) == true then
                        temp = true
                    end
                end

                if temp == false then
                    istrue = false
                end


                --                if GetHeroAttribute:isEquipOrtreasurePR(EntityID, tonumber(tableMemberIdList[j]), Resourcetype.eEquipment) == false then
                --                    istrue = false
                --                end
            end

        elseif PRType == ResourcetypeSub.eBook or PRType == ResourcetypeSub.eHorse then
            --todo 宝物羁绊
            for j, v2 in pairs(tableMemberIdList) do
                local newMemberList = string.splitBySep(tableMemberIdList,"|")
                local temp = false


                for k, v3 in pairs(newMemberList) do
                    if GetHeroAttribute:isEquipOrtreasurePR(EntityID, tonumber(newMemberList[k]), Resourcetype.eTreasure) == true then
                        temp = true
                    end
                end

                if temp == false then
                    istrue = false
                end

                --                if GetHeroAttribute:isEquipOrtreasurePR(EntityID, tonumber(tableMemberIdList[j]), Resourcetype.eTreasure) == false then
                --                    istrue = false
                --                end
            end
        end


        --羁绊的具体数值
        if istrue then
            local PRInfor = {}
            PRInfor.APR = PrModel.items[PRId].APR
            PRInfor.HPR = PrModel.items[PRId].HPR
            PRInfor.DEFR = PrModel.items[PRId].DEFR
            table.insert(PRValueList, PRInfor)
        end

        --羁绊的表述
        local PRDescribeInfor = {}
        PRDescribeInfor.title = PrModel.items[PRId].name
        PRDescribeInfor.describe = PrModel.items[PRId].intro
        PRDescribeInfor.isPR = istrue
        table.insert(PRDescribeList, PRDescribeInfor)
    end

    return PRValueList, PRDescribeList
end

--[[
-- 判断一个hero羁绊是否有效(是否为上阵主将)
-- memberId:羁绊成员ID
 ]]
function GetHeroAttribute:isHeroPR(memberId)
    -- O(12) scan of formation slots + mates instead of scanning all 1,000+ heroes in bag
    local formInfo = NetworkResData:getFormationInfo(false)
    if formInfo then
        for _, slot in pairs(formInfo.SlotInfos or {}) do
            if slot and IdIsValid(slot.HeroId) then
                if slot.HeroModelId == memberId then
                    return true
                end
                local h = NetworkResData:getHero(slot.HeroId)
                if h and h.HeroModelId == memberId then
                    return true
                end
            end
        end
        for _, mate in pairs(formInfo.MateInfos or {}) do
            if mate and IdIsValid(mate.HeroId) then
                if mate.HeroModelId == memberId then
                    return true
                end
                local h = NetworkResData:getHero(mate.HeroId)
                if h and h.HeroModelId == memberId then
                    return true
                end
            end
        end
    end
    return false
end
--[[
-- 判断宝物或者装备羁绊是否有效
--heroEneityId:传入主将的实体ID
--memberModelId:羁绊物品的modelID
--type:装备或者宝物，0:装备，1为宝物
--]]
function GetHeroAttribute:isEquipOrtreasurePR(heroEneityId, memberModelId, type)
    local value1, value2, soltId = NetworkResData:heroInFormation(heroEneityId)
    --当该武将没有上阵或者上阵武将为小伙伴的时候返回false
    if value1 == false or value2 then
        return false
    end
    --当该武将上阵，并且不为小伙伴的时候
    if value1 and not value2 then
        local equipInFormation
        if type == Resourcetype.eEquipment then
            equipInFormation = NetworkResData:getFormationEquipModel(soltId)
        elseif type == Resourcetype.eTreasure then
            equipInFormation = NetworkResData:getFormationTreasureModel(soltId)
        end

        if equipInFormation[memberModelId] then
            return true
        else
            return false
        end

    end
end

--[[
--根据武将当前等级和突破等级的基础属性
-- ]]
function GetHeroAttribute:getHeroBaseInfor(modelID, level, step, demonLv)
    local totalInfor = {}
    -- 武将强化属性
    local updateInfor = self:getHeroBaseUpdateInfor(modelID, level)
    -- 武将进阶属性
    local stepInfor,stepRinfor = self:getHeroBaseStepInfor(modelID, step)

    totalInfor.AP = (updateInfor.AP + stepInfor.AP)
    totalInfor.HP = (updateInfor.HP + stepInfor.HP)
    totalInfor.DEF = (updateInfor.DEF + stepInfor.DEF)
    totalInfor.FSP = stepInfor.FSP

    -- 学员妖化属性
    local demonInfor = self:getHeroBaseDemonInfor(modelID, demonLv)
    local totalRinfor = {}
    for k, v in pairs(stepRinfor or {}) do
        totalRinfor[k] = v
    end
    for key, value in pairs(demonInfor) do
        if key == "APR" or key == "HPR" or key == "DEFR" then
            totalRinfor[key] = (totalRinfor[key] or 0) + value
        elseif totalInfor[key] then
            totalInfor[key] = totalInfor[key] + value
        else
            totalInfor[key] = value
        end
    end

    return totalInfor, totalRinfor
end

--[[
--获取武将突破等级差的属性数据
--参数
  modelID:主将模型ID
  minStep:最小突破等级
  maxStep:最大突破等级
-- ]]

function GetHeroAttribute:getHeroStrengthDValue(modelID, minStep, maxStep)
    local minInfor = GetHeroAttribute:getHeroBaseStepInfor(modelID, minStep)
    local maxInfor = GetHeroAttribute:getHeroBaseStepInfor(modelID, maxStep)
    local totalInfor = {}
    totalInfor.AP = maxInfor.AP - minInfor.AP
    totalInfor.HP = maxInfor.HP - minInfor.HP
    totalInfor.DEF = maxInfor.DEF - minInfor.DEF
    return totalInfor
end

--[[
--获取武将强化等级差的属性数据
--参数
  modelID:主将模型ID
  minLv:最小强化等级
  maxLv:最大强化等级
-- ]]

function GetHeroAttribute:getHeroStrengthDValue(modelID, minLv, maxLv)
    local minInfor = GetHeroAttribute:getHeroBaseUpdateInfor(modelID, minLv)
    local maxInfor = GetHeroAttribute:getHeroBaseUpdateInfor(modelID, maxLv)
    local totalInfor = {}
    totalInfor.AP = maxInfor.AP - minInfor.AP
    totalInfor.HP = maxInfor.HP - minInfor.HP
    totalInfor.DEF = maxInfor.DEF - minInfor.DEF
    return totalInfor
end

--[[
-- 获得一个武将当前的所有属性值
-- modelID:模型ID
-- level:传入等级数
-- step:突破的次数
--]]
function GetHeroAttribute:getHeroTotalInfor(entityID, modelID, level, step, demonLv)
    local totalInfor = {}

    --判断该将是否上阵
    local a, b = NetworkResData:heroInFormation(entityID)
    if a == true and b == false then
        local formationInfor = NetworkResData:getFormationInfo(false)
        for i ,v in pairs(formationInfor.SlotInfos) do
            if v.HeroId == entityID then
                local hero =  NetworkResData:getHero(v.HeroId)
                local currentInfor, currentInforR = self:getHeroBaseInfor(modelID, hero.Lv, hero.Step, hero.DemonLv)
                local tempInfor, tempInforR = self:getHeroBaseInfor(modelID, level, step, demonLv)
                local dValueInfor = {}
                --基础的差值
                dValueInfor.AP = tempInfor.AP - currentInfor.AP
                dValueInfor.HP = tempInfor.HP - currentInfor.HP
                dValueInfor.DEF = tempInfor.DEF - currentInfor.DEF
                dValueInfor.FSP = tempInfor.FSP - currentInfor.FSP

                totalInfor.AP = math.floor((v.Property.AP1 + dValueInfor.AP) * (v.Property.APR1 / 10000)  + (v.Property.AP2 + dValueInfor.AP)* (v.Property.APR2 / 10000 + 1) + v.Property.APAdd)
                totalInfor.HP = math.floor((v.Property.HP1 + dValueInfor.HP) * (v.Property.HPR1 / 10000) + (v.Property.HP2 + dValueInfor.HP) * (v.Property.HPR2 / 10000 + 1) + v.Property.HPAdd)
                totalInfor.DEF = math.floor((v.Property.DEF1 + dValueInfor.DEF) * ( v.Property.DEFR1 / 10000) +( v.Property.DEF2 + dValueInfor.DEF) * (v.Property.DEFR2 / 10000 + 1) +  v.Property.DEFAdd)

                totalInfor.AP = totalInfor.AP + math.floor(v.Property.APHero * (v.Property.APHeroR / 10000))
                totalInfor.HP = totalInfor.HP + math.floor(v.Property.HPHero * (v.Property.HPHeroR / 10000))
                totalInfor.DEF = totalInfor.DEF + math.floor(v.Property.DEFHero * (v.Property.DEFHeroR / 10000))
                totalInfor.HP = totalInfor.HP + totalInfor.AP * (v.Property.APToHPHeroR / 10000)

                totalInfor.FSP  = v.Property.FSP + dValueInfor.FSP
                break
            end
        end
    else
        local totalInforR
        totalInfor, totalInforR = self:getHeroBaseInfor(modelID, level, step, demonLv)
        if totalInforR.APR then
            totalInfor.AP = totalInfor.AP * (1 + totalInforR.APR)
        end
        if totalInforR.HPR then
            totalInfor.HPR = totalInfor.AP * (1 + totalInforR.HPR)
        end
        if totalInforR.DEFR then
            totalInfor.DEFR = totalInfor.AP * (1 + totalInforR.DEFR)
        end
    end

    return totalInfor
end
