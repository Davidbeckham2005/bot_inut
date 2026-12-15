--[[
    文件名：CalcPrefData.lua
	描述： 计算最优上阵数据
	创建人：liaoyuangang
	创建时间：2015.11.18
-- ]]

CalcPrefData = {
    prefEquip       = {}, -- 最优装备数据
    equipStepUse    = {}, -- 卡槽装备进阶消耗同品质装备数据
    prefNewWraith   = {}, -- 最优妖灵数据
    heroStep        = {}, -- 卡槽人物进阶数据
    prefGem         = {}, -- 最优灵石数据
    prefZhenJue     = {}, -- 最优阵决数据
    prefGodIndiaSmall = {}, -- 最有上阵小神印数据
    prefGodIndiaBig   = {}, -- 最优铭刻数据

    equipTypeNames = {
        [ResourcetypeSub.eWeapon]   = "Weapon", -- "武器"
        [ResourcetypeSub.eHelmet]   = "Helmet", -- "头盔"
        [ResourcetypeSub.eClothes]  = "Clothes", --  "衣服"
        [ResourcetypeSub.eNecklace] = "Necklace", -- "项链"
    },

    treasureTypeNames = {
        [ResourcetypeSub.eBook]     = "Book", -- "兵书"
        [ResourcetypeSub.eHorse]    = "Horse",  -- "战马"
    },

    openSlotCount       = 0,     -- 开启上阵人物卡槽的数量，不包含小伙伴
    initDataFromFile    = false, -- 标记初始数据是否来自缓存文件
    version             = 10001, -- 缓存文件的版本
    loginTime           = 0,     --
    playerIsInit        = false, -- 玩家数据是否已经初始化
}

function CalcPrefData:setPlayerInit(playerIsInit)
    self.playerIsInit = playerIsInit
end

-- 初始化最优缓存数据
function CalcPrefData:initCalcProfData(loginTime, lastLoginTime)
    local tempFileName = "PrefData-" .. NetworkResData:getPlayerInfo().PlayerId .. ".txt"
    local tempData = LocalData:readFileData(tempFileName)
    local function isSameTime()
        local firstTime = tempData and tempData.lastLoginTime or 0
        local secondTime = lastLoginTime or 0
        return math.abs(firstTime - secondTime) < 3
    end

    print("CalcPrefData:initCalcProfData loginTime, lastLoginTime:", loginTime, lastLoginTime)
    local validData = tempData and tempData.version == self.version and isSameTime()

    self.prefEquip       = validData and tempData.prefEquip or {}
    self.equipStepUse    = validData and tempData.equipStepUse or {}
    self.prefNewWraith   = validData and tempData.prefNewWraith or {}
    self.heroStep        = validData and tempData.heroStep or {}
    self.prefGem         = validData and tempData.prefGem or {}
    self.warefareActivat = validData and tempData.warefareActivat or {}
    self.prefZhenJue     = validData and tempData.prefZhenJue or {}
    self.prefGodIndiaSmall = validData and tempData.prefGodIndiaSmall or {}
    self.prefGodIndiaBig   = validData and tempData.prefGodIndiaBig or {}

    self.initDataFromFile = validData
    self.loginTime        = loginTime

    -- 这次保存仅仅为了保存最后登录时间，感觉有点鸡肋
    self:saveDataToFile()
end

-- 检测是否需要计算的内容
function CalcPrefData:beginCheck(immediateSave)
    -- Skip redundant synchronous saveDataToFile() here; calcPrefFunc() persists once calculation finishes.
    self.openSlotCount = getSlotOpenCount()
    if self.scheduleHandle then
        return
    end

    dump("CalcPrefData create scheduleHandle")
    local tempSchedule = cc.Director:getInstance():getScheduler()
    self.scheduleHandle = tempSchedule:scheduleScriptFunc(function(delay)
        if self.playerIsInit then
            self:calcPrefFunc()
        end
    end, 0.15, false)
end

-- 停止定时重算调度器（登出/切服清理，防止 scheduleHandle 泄漏）
function CalcPrefData:stopCheck()
    if self.scheduleHandle then
        local oldHandle = self.scheduleHandle
        self.scheduleHandle = nil
        local dir = cc and cc.Director and cc.Director:getInstance()
        local sched = dir and dir:getScheduler()
        if sched and sched.unscheduleScriptEntry then
            pcall(sched.unscheduleScriptEntry, sched, oldHandle)
        end
    end
end

-- 计算最优上阵缓存数据
function CalcPrefData:calcPrefFunc()
    local tempCount = 0
    local startedMs = (_G.__host_now_ms and _G.__host_now_ms()) or nil
    local function overBudget()
        if startedMs and _G.__host_now_ms then
            return (_G.__host_now_ms() - startedMs) >= 2.0
        end
        return tempCount >= 2
    end
    local slotInfos = NetworkResData:getFormationInfo().SlotInfos
    for slotId = 1, #slotInfos do
        if slotInfos[slotId] and IdIsValid(slotInfos[slotId].HeroId) then
            -- 检测最优装备
            local tempItem = self.prefEquip[slotId] or {equipIsReady = false, treasureIsReady = false}
            if not tempItem.equipIsReady then
                self:refreshPreferableEquip(slotId)
                tempCount = tempCount + 1
                if overBudget() then break end
            end

            if not tempItem.treasureIsReady then
                self:refreshPreferableTreasure(slotId)
                tempCount = tempCount + 1
                if overBudget() then break end
            end

            if NetworkResData:modulePlayerIsOpen(ModuleSub.eGem) then
            -- 灵石最优上阵
                tempItem = self.prefGem[slotId] or {gemIsReady = false}
                if not tempItem.gemIsReady then
                    self:refreshPreferableGem(slotId,slotInfos[slotId])
                    tempCount = tempCount + 1
                    if overBudget() then break end
                end
            end

            -- 检测装备进阶消耗
            if NetworkResData:modulePlayerIsOpen(ModuleSub.eEquipStepUp) then
                if not self.equipStepUse[slotId] or not self.equipStepUse[slotId].isReady then
                    self:refreshSlotEquipStepUse(slotId)
                    tempCount = tempCount + 1
                    if overBudget() then break end
                end
            end

            -- 检测卡槽人物是否可以进阶
            if NetworkResData:modulePlayerIsOpen(ModuleSub.eHeroStepUp) then
                if not self.heroStep[slotId] or not self.heroStep[slotId].isReady then
                    self:refreshSlotHeroStep(slotId)
                    tempCount = tempCount + 1
                    if overBudget() then break end
                end
            end

            -- 计算卡槽中的阵决最优上阵
            if NetworkResData:modulePlayerIsOpen(ModuleSub.eZhenjue) then
                tempItem = self.prefZhenJue[slotId] or {zhenJueIsReady = false}
                if not tempItem.zhenJueIsReady then
                    self:refreshPreferableZhenJue(slotId, slotInfos[slotId])
                    tempCount = tempCount + 1
                    if overBudget() then break end
                end
            end

            -- 计算卡槽中的小神印最优上阵
            if NetworkResData:modulePlayerIsOpen(ModuleSub.eGodIndiaSmall) then
                tempItem = self.prefGodIndiaSmall[slotId] or {godIndiaSmallIsReady = false}
                if not tempItem.godIndiaSmallIsReady then
                    self:refreshPreferableGodIndiaSmall(slotId, slotInfos[slotId])
                    tempCount = tempCount + 1
                    if overBudget() then break end
                end
            end

            -- 计算卡槽中的小神印最优上阵
            if NetworkResData:modulePlayerIsOpen(ModuleSub.eGodIndiaBig) then
                tempItem = self.prefGodIndiaBig[slotId] or {godIndiaBigIsReady = false}
                if not tempItem.godIndiaBigIsReady then
                    self:refreshPreferableGodIndiaBig(slotId, slotInfos[slotId])
                    tempCount = tempCount + 1
                    if overBudget() then break end
                end
            end

            if tempCount > 8 or overBudget() then
                break
            end
        end
    end

    if tempCount == 0 then
        dump("CalcPrefData delete scheduleHandle")
        
        local oldHandle = self.scheduleHandle
        self.scheduleHandle = nil

        local tempSchedule = cc.Director:getInstance():getScheduler()
        tempSchedule:unscheduleScriptEntry(oldHandle)

        -- 计算完成后可以保存文件
        self:saveDataToFile()

        -- 计算完成后通知一下关注者
        Notification:postNotification(EventsName.eRedDotPrefix .. tostring(ModuleSub.eFormation))
        for slotId = 1, #slotInfos do
            Notification:postNotification(EventsName.eSlotRedDotPrefix .. tostring(slotId))
        end
    end
end

-- 保存缓存数据到文件中
function CalcPrefData:saveDataToFile()
    local tempFileName = "PrefData-" .. NetworkResData:getPlayerInfo().PlayerId .. ".txt"
    LocalData:saveDataToFile(tempFileName, {
        lastLoginTime   = self.loginTime,
        version         = self.version,         -- 缓存文件的版本
        prefEquip       = self.prefEquip,       -- 最优装备数据
        equipStepUse    = self.equipStepUse,    -- 卡槽装备进阶消耗同品质装备数据
        prefNewWraith   = self.prefNewWraith,   -- 最优妖灵数据
        heroStep        = self.heroStep,        -- 卡槽人物进阶数据
        prefGem         = self.prefGem,         -- 最优宝石
        warefareActivat = self.warefareActivat, -- 战灵
        prefZhenJue     = self.prefZhenJue,     -- 阵决
        prefGodIndiaSmall = self.prefGodIndiaSmall, -- 小神印
        prefGodIndiaBig   = self.prefGodIndiaBig,   -- 大神印
    })
end

--- ============================ 最优装备相关函数 =======================
--- 检测是否需要设置优装备列表为未准备好状态
function CalcPrefData:checkPreferableEquip(equipList, isDelete)
    if not equipList then
        return
    end

    local function checkOne(preferableItem)
        if isDelete then
            if not  preferableItem then
                return false
            end
            for _, item in pairs(equipList) do
                for _, typeName in pairs(self.equipTypeNames) do
                    if preferableItem[typeName] and preferableItem[typeName].Id == item.Id then
                        return true
                    end
                end
            end
            return false
        else
            if not preferableItem then
                return true
            end
            for _, item in pairs(equipList) do
                local tempModel = EquipModel.items[item.EquipModelId]
                local oldEquip = preferableItem[self.equipTypeNames[tempModel.typeID]]
                local ret = true
                if oldEquip then
                    local oldModel = EquipModel.items[oldEquip.EquipModelId]
                    if oldModel then
                        if oldEquip.Id ~= item.Id and tempModel.colorLV <= oldModel.colorLV
                                and tempModel.equipGroupID == 0 and tempModel.colorLV < 4 then
                            ret = false
                        end
                    end
                end
                if ret then
                    return true
                end
            end
            return false
        end
    end

    for slotId, item in pairs(self.prefEquip) do
        if checkOne(item.equip) then
            self:setPreferableEquipNotReady(slotId)
        end
    end
end

--- 检测是否需要设置优宝物列表为未准备好状态
function CalcPrefData:checkPreferableTreasure(treasureList, isDelete)
    if not treasureList then
        return
    end

    local function checkOne(preferableItem)
        if isDelete then
            if not preferableItem then
                return false
            end
            for _, item in pairs(treasureList) do
                for _, typeName in pairs(self.treasureTypeNames) do
                    if preferableItem[typeName] and preferableItem[typeName].Id == item.Id then
                        return true
                    end
                end
            end
            return false
        else
            if not preferableItem then
                return true
            end
            for _, item in pairs(treasureList) do
                local tempModel = item and item.TreasureModelId and TreasureModel.items[item.TreasureModelId]
                if tempModel and self.treasureTypeNames[tempModel.typeID] then
                    local oldTreasure = preferableItem[self.treasureTypeNames[tempModel.typeID]]

                    local ret = true
                    if oldTreasure then
                        local oldModel = TreasureModel.items[oldTreasure.TreasureModelId]
                        if oldModel then
                            local tempColorLv = getColorLvByQuality(tempModel.quality)
                            if tempModel.quality < oldModel.quality and tempColorLv < 3 then
                                ret = false
                            end
                        end
                    end
                    if ret then
                        return true
                    end
                end
            end
            return false
        end
    end

    for slotId, item in pairs(self.prefEquip) do
        if checkOne(item.equip) then
            self:setPreferableTreasureNotReady(slotId)
        end
    end
end

--- 标记某卡槽更优装备列表为未准备好状态
--[[
-- 参数
    slotId：需要获取一键上阵装备的卡槽Id, 如果为nil则设置所有卡槽
 ]]
function CalcPrefData:setPreferableEquipNotReady(slotId)
    if slotId then
        if self.prefEquip[slotId] then
            self.prefEquip[slotId].equipIsReady = false
        end
    else
        for index = 1, MAX_HERO_SLOT_COUNT - 1 do
            if self.prefEquip[index] then
                self.prefEquip[index].equipIsReady = false
            end
        end
    end

    -- 通知计算最优上阵数据
    self:beginCheck()
end

--- 标记某卡槽更优宝物为未准备好状态
--[[
-- 参数
    slotId：需要获取一键上阵装备的卡槽Id, 如果为nil则设置所有卡槽
 ]]
function CalcPrefData:setPreferableTreasureNotReady(slotId)
    if slotId then
        if self.prefEquip[slotId] then
            self.prefEquip[slotId].treasureIsReady = false
        end
    else
        for index = 1, MAX_HERO_SLOT_COUNT - 1 do
            if self.prefEquip[index] then
                self.prefEquip[index].treasureIsReady = false
            end
        end
    end

    -- 通知计算最优上阵数据
    self:beginCheck()
end

--- 刷新更优的装备列表
--[[
-- 参数
    slotId：需要获取一键上阵装备的卡槽Id
-- 返回值
    {
        Weapon:武器实体
        {
            Id =装备id,
            EquipModelId =装备模型id,
        },
        Helmet:头部实体
        {
            Id =装备id,
            EquipModelId =装备模型id,
        },
        Clothes:衣服实体
        {
            Id =装备id,
            EquipModelId =装备模型id,
        },
        Necklace:项链实体
        {
            Id =装备id,
            EquipModelId =装备模型id,
        },
    }
 ]]
function CalcPrefData:refreshPreferableEquip(slotId)
    local slotItem = NetworkResData:getFormationInfo().SlotInfos[slotId]
    if not slotItem or not IdIsValid(slotItem.HeroId) then
        return {}
    end
    -- 获取当前学员的羁绊列表
    local heroPrInfos = (slotId == 1) and ConfigFunc:getHeroPrInfos(slotItem.HeroModelId) or {}

    -- 判断装备与当前学员是否有羁绊
    local function equipPrWithHero(equipItem)
        local tempRet = 0
        local function listHaveOne(list, modelId)
            for _, item in pairs(list) do
                if item == modelId then
                    return true
                end
            end
            return false
        end

        for index, item in pairs(heroPrInfos) do
            local prMemberList = ConfigFunc:getPrMember(item)
            if ResourceSubIsEquip(item.typeID) then
                if equipItem.EquipModelId and listHaveOne(prMemberList[1], equipItem.EquipModelId) then
                    tempRet = 1
                    break
                end
            end
        end
        return tempRet
    end
    -- 比较两个装备优先使用哪个，返回0表示优先级相同，返回－1表示第一个优先级高，返回1表示第二个优先级高
    local function compareEquip(fstEquip, secEquip)
        if not secEquip or not IdIsValid(secEquip.Id) then -- 如果 secEquip无效，则返回0
            return 0
        end
        if not fstEquip or not IdIsValid(fstEquip.Id) then -- 如果fstEquip是无效值，则返回1
            return 1
        end

        if slotId == 1 then -- 第一个卡槽需要 比较是否与当前学员有羁绊
            local tempRet = equipPrWithHero(secEquip) - equipPrWithHero(fstEquip)
            if tempRet ~= 0 then
                return tempRet
            end
        end

        local fstEquipModel = EquipModel.items[fstEquip.EquipModelId]
        local secEquipModel = EquipModel.items[secEquip.EquipModelId]
        -- 比装备品级
        local tempRet = secEquipModel.itemLv - fstEquipModel.itemLv
        if tempRet ~= 0 then
            return tempRet
        end

        return 0
    end

    local ret = {}
    -- 获取装备
    local usedEquipList = NetworkResData:getInFormationEquip() -- 获取已经上阵的装备列表（包括宝物）
    local tempEquipList = NetworkResData:getEquipList()
    for index, item in ipairs(tempEquipList or {}) do
        local tempModel = EquipModel.items[item.EquipModelId]
        if tempModel and not usedEquipList[item.Id] then    -- 如果装备已上阵，则不参与一键上阵的候选
            local typeName = self.equipTypeNames[tempModel.typeID]
            ret[typeName] = ret[typeName] or slotItem[typeName] or {}
            if compareEquip(ret[typeName], item) > 0 then
                ret[typeName] = item
            end
        end
    end

    self.prefEquip[slotId] = self.prefEquip[slotId] or {equip = {}, treasureIsReady = false}

    self.prefEquip[slotId].equipIsReady = true
    self.prefEquip[slotId].equip.Weapon = ret.Weapon   -- 武器
    self.prefEquip[slotId].equip.Helmet = ret.Helmet    -- 头盔
    self.prefEquip[slotId].equip.Clothes = ret.Clothes  -- 衣服
    self.prefEquip[slotId].equip.Necklace = ret.Necklace -- 项链

    return ret
end

---  获取更优的宝物列表
--[[
-- 参数
    slotId：需要获取一键上阵装备的卡槽Id
-- 返回值
    {
        Book:兵书实体
        {
            Id =宝物id,
            TreasureModelId =宝物模型id,
        },
        Horse:战马实体
        {
            Id =宝物id,
            TreasureModelId =宝物模型id,
        }
    }
 ]]
function CalcPrefData:refreshPreferableTreasure(slotId)
    local slotItem = NetworkResData:getFormationInfo().SlotInfos[slotId]
    if not slotItem or not IdIsValid(slotItem.HeroId) then
        return {}
    end

    -- 获取当前学员的羁绊列表
    local heroPrInfos = ConfigFunc:getHeroPrInfos(slotItem.HeroModelId)
    -- 获取已经上阵的装备列表（包括宝物）
    local usedEquipList = NetworkResData:getInFormationEquip()

    -- 判断装备与当前学员是否有羁绊
    local function treasurePrWithHero(treasureItem)
        local tempRet = 0
        local function listHaveOne(list, modelId)
            for _, item in pairs(list) do
                if item == modelId then
                    return true
                end
            end
            return false
        end

        for index, item in pairs(heroPrInfos) do
            local prMemberList = ConfigFunc:getPrMember(item)
            if ResourceSubIsTreasure(item.typeID) then
                if treasureItem.TreasureModelId and listHaveOne(prMemberList[1], treasureItem.TreasureModelId) then
                    tempRet = 1
                    break
                end
            end
        end
        return tempRet
    end
    -- 比较两个装备优先使用哪个，返回0表示优先级相同，返回－1表示第一个优先级高，返回1表示第二个优先级高
    local function compareTreasure(fstEquip, secEquip)
        if not secEquip or not IdIsValid(secEquip.Id) then -- 如果 secEquip无效，则返回0
            return 0
        end
        if not fstEquip or not IdIsValid(fstEquip.Id) then -- 如果fstEquip是无效值，则返回1
            return 1
        end
        -- 比较是否与当前学员有羁绊
        local tempRet = treasurePrWithHero(secEquip) - treasurePrWithHero(fstEquip)
        if tempRet ~= 0 then
            return tempRet
        end

        local fstTreasureModel = TreasureModel.items[fstEquip.TreasureModelId]
        local secTreasureModel = TreasureModel.items[secEquip.TreasureModelId]
        -- 比较颜色
        local fstColorLv = getColorLvByQuality(fstTreasureModel.quality)
        local secColorLv = getColorLvByQuality(secTreasureModel.quality)
        tempRet = secColorLv - fstColorLv
        if tempRet ~= 0 then
            return tempRet
        end
        -- 宝物还需要比较 精炼等级（step）
        tempRet = secEquip.Step - fstEquip.Step
        if (tempRet ~= 0) then
            return tempRet
        end
        -- 比资质
        tempRet = secTreasureModel.quality - fstTreasureModel.quality
        if tempRet ~= 0 then
            return tempRet
        end

        return 0 -- tempRet
    end

    -- 获取宝物
    local ret = {}
    local usedEquipList = NetworkResData:getInFormationEquip() -- 获取已经上阵的装备列表（包括宝物）
    local tempTreasureList = NetworkResData:getTreasureList()
    for index, item in pairs(tempTreasureList or {}) do
        local tempModel = TreasureModel.items[item.TreasureModelId]
        if tempModel and tempModel.maxLV > 0 and not usedEquipList[item.Id] then -- 已上阵宝物和经验书马不参与一键上阵的候选
            local tempType = TreasureModel.items[item.TreasureModelId].typeID
            local typeName = self.treasureTypeNames[tempType]
            ret[typeName] = ret[typeName] or slotItem[typeName] or {}
            if compareTreasure(ret[typeName], item) > 0 then
                ret[typeName] = item
            end
        end
    end

    self.prefEquip[slotId] = self.prefEquip[slotId] or {equip = {}, equipIsReady = false}

    self.prefEquip[slotId].treasureIsReady = true
    self.prefEquip[slotId].equip.Horse = ret.Horse    -- 战马
    self.prefEquip[slotId].equip.Book = ret.Book    -- 兵书

    return ret
end

--- 获取一键上阵的装备列表
--[[
-- 参数
    slotId：需要获取一键上阵装备的卡槽Id
-- 返回值
    {
        Weapon:武器实体
        {
            Id =装备id,
            EquipModelId =装备模型id,
        },
        Helmet:头部实体
        {
            Id =装备id,
            EquipModelId =装备模型id,
        },
        Clothes:衣服实体
        {
            Id =装备id,
            EquipModelId =装备模型id,
        },
        Necklace:项链实体
        {
            Id =装备id,
            EquipModelId =装备模型id,
        },
        Book:兵书实体
        {
            Id =宝物id,
            TreasureModelId =宝物模型id,
        },
        Horse:战马实体
        {
            Id =宝物id,
            TreasureModelId =宝物模型id,
        }
    }
 ]]
function CalcPrefData:getOneKeyReplaceEquip(slotId)
    local ret = {}
    local slotItem = NetworkResData:getFormationInfo().SlotInfos[slotId]
    if not slotItem or not IdIsValid(slotItem.HeroId) then
        return {}
    end

    self.prefEquip[slotId] = self.prefEquip[slotId] or {equip = {}, equipIsReady = false, treasureIsReady = false}
    if not self.prefEquip[slotId].equipIsReady then
        self:refreshPreferableEquip(slotId)
    end
    if not self.prefEquip[slotId].treasureIsReady then
        self:refreshPreferableTreasure(slotId)
    end

    return self.prefEquip[slotId].equip
end

--- 获取是否有更优的装备可以上阵
--[[
-- 参数
    aSlotId： 如果该参数不为nil，则获取该卡槽的更优装备，否则会遍历所有卡槽，直到有最优卡槽为止

-- 返回值：
    {
        slotId: 可以优化的卡槽Id

        Weapon:武器实体
        {
            Id =装备id,
            EquipModelId =装备模型id,
        },
        Helmet:头部实体
        {
            Id =装备id,
            EquipModelId =装备模型id,
        },
        Clothes:衣服实体
        {
            Id =装备id,
            EquipModelId =装备模型id,
        },
        Necklace:项链实体
        {
            Id =装备id,
            EquipModelId =装备模型id,
        },
        Book:兵书实体
        {
            Id =宝物id,
            TreasureModelId =宝物模型id,
        },
        Horse:战马实体
        {
            Id =宝物id,
            TreasureModelId =宝物模型id,
        }
    }
 ]]
function CalcPrefData:havePreferableEquip(aSlotId)
    local slotInfos = NetworkResData:getFormationInfo().SlotInfos
    local function getSlotPreferableEquip(slotId)
        local slotItem = slotInfos[slotId]
        if not slotItem or not IdIsValid(slotItem.HeroId) then
            return nil
        end

        local tempItem = self:getOneKeyReplaceEquip(slotId)
        local foundDiff = false
        local ret = {slotId = slotId }
        for type, typeName in pairs(self.equipTypeNames) do
            local tempEquip, slotEquip = tempItem[typeName], slotItem[typeName]
            if tempEquip and tempEquip.Id and (not slotEquip or slotEquip.Id ~= tempEquip.Id) then
                ret[type] = tempEquip
                foundDiff = true
            end
        end
        for type, typeName in pairs(self.treasureTypeNames) do
            local tempTreasure, slotTreasure = tempItem[typeName], slotItem[typeName]
            if tempTreasure and tempTreasure.Id and (not slotTreasure or slotTreasure.Id ~= tempTreasure.Id) then
                ret[type] = tempTreasure
                foundDiff = true
            end
        end

        return foundDiff and ret or nil
    end

    if aSlotId then
        return getSlotPreferableEquip(aSlotId)
    else
        for slotId = 1, #slotInfos do
            local tempRet = getSlotPreferableEquip(slotId)
            if tempRet then
                return tempRet
            end
        end
    end
end

--- =========================== 是否有用于进阶的空闲装备 ===================

--- 检测是否需要设置用于进阶的空闲装备信息为未准备好状态
function CalcPrefData:checkSlotEquipStepUse(equipList, isDelete)
    local slotInfos = NetworkResData:getFormationInfo().SlotInfos
    local usedEquipList = NetworkResData:getInFormationEquip() -- 获取已经上阵的装备列表（包括宝物）

    for slotId = 1, self.openSlotCount do
        local stepItem = self.equipStepUse[slotId]
        local slotItem = slotInfos[slotId]
        if stepItem and stepItem.isReady and slotItem and IdIsValid(slotItem.HeroId) then
            for _, item in pairs(equipList) do
                local isBreak = false
                for _, typeName in pairs(self.equipTypeNames) do
                    if isDelete or usedEquipList[item.Id] or (item.Step or 0) > 0 then
                        if stepItem[typeName] and stepItem[typeName].Id == item.Id then
                            self:setSlotEquipStepUseNotReady(slotId)
                            isBreak = true
                            break
                        end
                    else
                        local tempModel = EquipModel.items[item.EquipModelId]
                        local stepEquip, slotEquip = stepItem[typeName], slotItem[typeName]
                        if tempModel and (tempModel.colorLV or 0) >= 4 and not stepEquip and slotEquip then  -- 紫色及以上
                            local slotModel = EquipModel.items[slotEquip.EquipModelId]
                            if slotModel and tempModel.colorLV == slotModel.colorLV  and
                                    tempModel.typeID == slotModel.typeID then
                                stepItem[typeName] = item
                            end
                        end
                    end
                end

                if isBreak then
                    break
                end
            end
            if not isDelete then
                Notification:postNotification(EventsName.eSlotRedDotPrefix .. tostring(slotId))
            end
        end
    end
    if not isDelete then
        Notification:postNotification(EventsName.eRedDotPrefix .. tostring(ModuleSub.eFormation))
    end
end

--- 标记用于某卡槽进阶的空闲装备信息为未准备好状态
function CalcPrefData:setSlotEquipStepUseNotReady(slotId)
    if slotId then
        self.equipStepUse[slotId] = {}
    else
        for slotId = 1, self.openSlotCount do
            self.equipStepUse[slotId] = {}
        end
    end

    -- 通知计算最优上阵数据
    self:beginCheck()
end

--- 刷新用于卡槽装备进阶的空闲装备
function CalcPrefData:refreshSlotEquipStepUse(slotId)
    local slotItem = NetworkResData:getFormationInfo().SlotInfos[slotId]
    if not slotItem or not IdIsValid(slotItem.HeroId) then
        return
    end
    local ret = {}
    local needByType = {}
    local needCount = 0
    for _, typeName in pairs(self.equipTypeNames) do
        local slotEquip = slotItem[typeName]
        if slotEquip and IdIsValid(slotEquip.Id) and (slotEquip.Step or 0) < 10 then
            local slotModel = EquipModel.items[slotEquip.EquipModelId]
            if slotModel and slotModel.colorLV >= 4 then
                needByType[slotModel.typeID] = { typeName = typeName, colorLV = slotModel.colorLV }
                needCount = needCount + 1
            end
        end
    end

    if needCount > 0 then
        local usedEquipList = NetworkResData:getInFormationEquip()
        local ownedEquips = NetworkResData:getEquipList(false)
        for _, item in pairs(ownedEquips or {}) do
            if (item.Step or 0) == 0 and not usedEquipList[item.Id] then
                local tempModel = EquipModel.items[item.EquipModelId]
                local target = tempModel and needByType[tempModel.typeID]
                if target and tempModel.colorLV == target.colorLV then
                    ret[target.typeName] = item
                    needByType[tempModel.typeID] = nil
                    needCount = needCount - 1
                    if needCount <= 0 then
                        break
                    end
                end
            end
        end
    end

    ret.isReady = true
    self.equipStepUse[slotId] = ret
end

--- 获取用于卡槽装备进阶的空闲装备
function CalcPrefData:getSlotStepIdlyEquip(slotId)
    local tempStepUse = self.equipStepUse[slotId]
    if not tempStepUse or not tempStepUse.isReady then
        self:refreshSlotEquipStepUse(slotId)
    end
    return self.equipStepUse[slotId]
end

--- 获取卡槽装备是否可以进阶
function CalcPrefData:getSlotEquipCanStep(slotId)
    -- 装备进阶模块还未开启
    if not NetworkResData:modulePlayerIsOpen(ModuleSub.eEquipStepUp) then
        return
    end

    -- 阵容中满足条件的各类型装备的数量
    local countInfo = NetworkResData.mInFormationData.goodEquip

    -- 只要有一个装备有用于进阶的空闲装备都认为该卡槽可以装备进阶
    local function slotEquipCanStep(slotId)
        local tempItem = self:getSlotStepIdlyEquip(slotId)
        if tempItem then
            for _, typeName in pairs(self.equipTypeNames) do
                local tempEquip = tempItem[typeName]
                if countInfo[typeName] == countInfo.openSlotCount and IdIsValid(tempEquip and tempEquip.Id) then
                    return true
                end
            end
        end
        return false
    end

    if slotId then
        if slotEquipCanStep(slotId) then
            return slotId
        end
    else
        for slotId = 1, self.openSlotCount do
            if slotEquipCanStep(slotId) then
                return slotId
            end
        end
    end
end

--- 获取神器中的装备是否可以进阶
--[[
-- 参数
    resourcetypeSub: 资源类型："武器(eWeapon)"、"头盔(eHelmet)"、"战甲(eClothes)"、"饰品(eNecklace)"
    slotId: 卡槽Id，如果为有效卡槽信息，则返回对应卡槽上的装备是否可以进阶
-- 返回值
   可以进阶返回 true，否则为不可以进阶
]]
function CalcPrefData:getArtifactEquipCanStep(resourcetypeSub, slotId)
    -- 装备进阶模块还未开启
    if not NetworkResData:modulePlayerIsOpen(ModuleSub.eEquipStepUp) then
        return
    end
    -- 阵容中满足条件的各类型装备的数量
    local countInfo = NetworkResData.mInFormationData.goodEquip

    local function artifactEquipCanStep(slotId)
        local tempItem = self:getSlotStepIdlyEquip(slotId)
        if tempItem then
            local typeName = self.equipTypeNames[resourcetypeSub]
            if not typeName then
                return false
            end
            local equipItem = tempItem[typeName]
            return countInfo[typeName] == countInfo.openSlotCount and IdIsValid(equipItem and equipItem.Id)
        end
    end

    if slotId then
        return artifactEquipCanStep(slotId)
    else
        for slotId = 1, self.openSlotCount do
            if artifactEquipCanStep(slotId) then
                return true
            end
        end
    end
end

--获得神器是否可以激活
function CalcPrefData:getGodWeaponCanActive()
    -- 装备进阶模块还未开启
    if not NetworkResData:modulePlayerIsOpen(ModuleSub.eGodWeapon) then
        return false
    end
    --卡槽信息
    local slotInfos = NetworkResData:getFormationInfo(false).SlotInfos
    --进阶大师信息
    local artifactInfor = NetworkResData:getEquipArtifactInfo()
    local artifactIdList = 
    {
        1,      --武器
        2,      --头盔
        3,      --衣服     
        4,      --项链
    }
    local isCanActive = false
    for i, id in ipairs(artifactIdList) do
        --进阶大师等级ID
        local artifactId = artifactInfor[id] and artifactInfor[id].Id or 0
        --进阶大师等级
        local artifactLv = (EquipArtifactRelation.items[artifactId] and EquipArtifactRelation.items[artifactId].Lv) or 0
        if artifactLv >= GodweaponConfig.items[1].openNeedMasterLv then 
            isCanActive = true
            break
        end
    end
    if isCanActive then 
        for i, v in ipairs(slotInfos) do
            if not v.Godweapon then 
                return true
            end
        end
    end
    return false
end

--- 获取上阵装备是否是该类型该品质装备中品级最小的
--[[
-- 参数
    resourcetypeSub: 资源类型："武器(eWeapon)"、"头盔(eHelmet)"、"战甲(eClothes)"、"饰品(eNecklace)"
    slotId: 卡槽Id
]]
function CalcPrefData:isMinItemLvEquip(resourcetypeSub, slotId)
    local slotInfos = NetworkResData:getFormationInfo().SlotInfos
    local slotItem = slotInfos[slotId or 0]
    if not slotItem or not IdIsValid(slotItem.HeroId) then
        return false
    end
    local typeName = self.equipTypeNames[resourcetypeSub]
    local slotEquip = slotItem[typeName]
    if not slotEquip or not IdIsValid(slotEquip.Id) then
        return false
    end

    --创建装备品级
    local function getEquipPinji(modelId, equipStep)
        local pinji =  EquipModel.items[modelId] and EquipModel.items[modelId].itemLv or 0
        if EquipStepRelation.items[modelId] and EquipStepRelation.items[modelId][equipStep] then
            pinji = pinji + EquipStepRelation.items[modelId][equipStep].itemLv
        end
        return pinji
    end

    local slotPinJi = getEquipPinji(slotEquip.EquipModelId, slotEquip.Step)
    local slotColorLv = EquipModel.items[slotEquip.EquipModelId].colorLV or 1

    for index = 1, self.openSlotCount do
        local tempEquip = slotInfos[index] and slotInfos[index][typeName]
        if not tempEquip or not IdIsValid(tempEquip.Id) then  -- 还有空装备卡槽
            return false
        end
        local tempColorLv = EquipModel.items[tempEquip.EquipModelId].colorLV or 1
        if slotColorLv == tempColorLv then
            local tempPinJi = getEquipPinji(tempEquip.EquipModelId, tempEquip.Step)
            if slotPinJi > tempPinJi then
                return false
            end
        end
    end
    return true
end

--- ========================== 最优上阵妖灵相关函数 =========================
--- 重置卡槽最优新妖灵为未准备好状态
function CalcPrefData:setPrefNewWraithNotReady(slotId)
--    if slotId then
--        self.prefNewWraith[slotId] = {}
--    else
--        for slotId = 1, MAX_HERO_SLOT_COUNT - 1 do
--            self.prefNewWraith[slotId] = {}
--        end
--    end
--
--    -- 通知计算最优上阵数据
--    self:beginCheck()
end

--- 刷新最优的新妖灵列表
function CalcPrefData:refreshPrefNewWraith(slotId)
--    local slotItem = NetworkResData:getFormationInfo().SlotInfos[slotId]
--    if not slotItem or not IdIsValid(slotItem.HeroId) then
--        return {isReady = true, canBattle = false}
--    end
    local ret = {canBattle = false }
--    local usedNewWraith = NetworkResData.mInFormationData.slotNewWraith
--    local newWraithList, exceptType = {}, {}
--    for _, item in pairs(NetworkResData:getNewWraithList() or {) do
--        if not usedNewWraith[item.Id] then
--            table.insert(newWraithList, item)
--        end
--    end
--
--    -- 比较两个新妖灵优先使用哪个，返回0表示优先级相同，返回－1表示第一个优先级高，返回1表示第二个优先级高
--    local function compareNewWraith(fstNewWraith, secNewWraith)
--        if not secNewWraith or not IdIsValid(secNewWraith.Id) then -- 如果 secNewWraith无效，则返回0
--            return 0
--        end
--        if not fstNewWraith or not IdIsValid(fstNewWraith.Id) then -- 如果fstNewWraith是无效值，则返回1
--            return 1
--        end
--
--        -- 比较品质
--        local fstModel = NewWraithModel.items[fstNewWraith.NewWraithModelId]
--        local secModel = NewWraithModel.items[secNewWraith.NewWraithModelId]
--        local tempRet = secModel.quality - fstModel.quality
--        if tempRet ~= 0 then
--            return tempRet
--        end
--
--        return 0
--    end
--
--    local tempItem = PlayerLvRelation.items[NetworkResData:getPlayerInfo().Lv]
--    local maxCount = tempItem and tempItem.newWraithSlotMax or 0  -- 新妖灵卡槽开启的最大数
--    for index = 1, maxCount do
--        ret[index] = slotItem.NewWraith[index]   -- 原始值为已上阵的新妖灵
--        for _, newWraith in pairs(newWraithList) do
--            local tempModel = NewWraithModel.items[newWraith.NewWraithModelId]
--            if not exceptType[tempModel.wraithType] then
--                if compareNewWraith(ret[index], newWraith) > 0 then
--                    ret[index] = newWraith
--                end
--            end
--        end
--
--        -- 有最优新妖灵
--        if ret[index].Id ~= slotItem.NewWraith[index].Id then
--            ret.canBattle = true
--
--            if IdIsValid(slotItem.NewWraith[index].Id) then
--                table.insert(newWraithList, slotItem.NewWraith[index])
--            end
--            local tempModel = NewWraithModel.items[ret[index].NewWraithModelId]
--            exceptType[tempModel.wraithType] = true
--        end
--    end

    ret.isReady = true
    self.prefNewWraith[slotId] = ret
end

--- 获取最优上阵妖灵
function CalcPrefData:getPrefNewWraith(slotId)
    if not self.prefNewWraith[slotId].isReady then
        self:refreshPrefNewWraith(slotId)
    end

    return self.prefNewWraith[slotId]
end

--- 判断某人物卡槽是否有更好的新妖灵
--[[
-- 参数
    aSlotId： 如果该参数不为nil，则检查该卡槽是否有未上阵的新妖灵，否则会遍历所有卡槽，直到有某卡槽上有未上阵的新妖灵为止

-- 返回值：
    第一个返回值，true 表示有未上阵的卡槽，否则为没有卡槽有未上阵的新妖灵
    第二个返回值，有未上阵新妖灵人物卡槽的 slotId
 ]]
function CalcPrefData:havePrefNewWraith(slotId)
--    if not NetworkResData:moduleIsOpenInServer(ModuleSub.eNewWraith) or
--            not NetworkResData:modulePlayerIsOpen(ModuleSub.eNewWraith) then
--        return
--    end
--
--    if slotId then
--        local tempPref = self:getPrefNewWraith(slotId)
--        return tempPref.canBattle, slotId
--    else
--        local slotInfos = NetworkResData:getFormationInfo().SlotInfos
--        for slotId = 1, self.openSlotCount do
--            if IdIsValid(slotInfos[slotId] and slotInfos[slotId].heroId) then
--                local tempPref = self:getPrefNewWraith(slotId)
--                if tempPref.canBattle then
--                    return true, slotId
--                end
--            end
--        end
--    end
    return false, 0
end

--- ====================== 卡槽人物是否可以突破相关函数 ==================
-- 重置卡槽人物是否可以突破的缓存数据为未准备好状态
function CalcPrefData:setSlotHeroStepNotReady(slotId)
    if slotId then
        self.heroStep[slotId] = {}
    else
        for slotId = 1, MAX_HERO_SLOT_COUNT - 1 do
            self.heroStep[slotId] = {}
        end
    end

    -- 通知计算最优上阵数据
    self:beginCheck()
end

--- 属性卡槽人物是否可以进阶的缓存数据
function CalcPrefData:refreshSlotHeroStep(slotId)
    local slotInfos = NetworkResData:getFormationInfo().SlotInfos
    if not NetworkResData:modulePlayerIsOpen(ModuleSub.eHeroStepUp) or not slotInfos then
        return
    end
    local playerInfo = NetworkResData:getPlayerInfo()

    local function dealOneSlot(slotId)
        local slotInfo = slotInfos[slotId]
        if not slotInfo or not IdIsValid(slotInfo.HeroId) then
            return false
        end
        local heroModel = HeroModel.items[slotInfo.HeroModelId]
        local heroTal = HeroTalRelation.items[slotInfo.HeroModelId]
        local maxStep = 0
        for key, _ in pairs(heroTal or {}) do
            maxStep = key > maxStep and key or maxStep
        end

        local hero = NetworkResData:getHero(slotInfo.HeroId)
        if not heroModel or (heroModel.specialType ~= 255 and getColorLvByQuality(heroModel.quality) < 5) or not hero or hero.Step >= maxStep then
            return false
        end

        local stepInfo = ConfigFunc:getHeroStepAttr(slotInfo.HeroModelId, hero.Step)
        if not stepInfo then
            return false
        end

        if not playerInfo or stepInfo.needLV > (tonumber(playerInfo.Lv) or 0) then  -- 人物最高强化等级不够
            return false
        end

        local useMaterialList = AnalysisStrResList(stepInfo.stepUpUse)

        for _, item in pairs(useMaterialList) do
            if item.modelId == 16050001 then  -- 判断突破石是否足够
                if NetworkResData:getGoodsCountByModelId(item.modelId) < item.count then  -- 突破石不够
                    return false
                end
            elseif item.resourcetypeSub == ResourcetypeSub.eHero then -- 判断对应的人物是否足够
                local have, heroList = NetworkResData:findHeroByModelId(item.modelId, true, true)
                local tempCount = 0
                for _, heroItem in pairs(heroList or {}) do
                    -- 过滤掉已上阵的，等级大于1的，进阶大于0的
                    if (tonumber(heroItem.Lv) or 0) <= 1 and (tonumber(heroItem.Step) or 0) == 0 and not NetworkResData:heroInFormation(heroItem.Id) then
                        tempCount = tempCount + math.max(1, tonumber(heroItem.Num) or 1)
                    end
                    if tempCount >= item.count then
                        break
                    end
                end
                if tempCount < item.count then -- 对应的人物不够
                    return false
                end
            end
        end
        return true
    end
    if slotId then
        self.heroStep[slotId] = {
            isReady = true,
            canStep = dealOneSlot(slotId)
        }
    else
        for slotId = 1, self.openSlotCount do
            self.heroStep[slotId] = {
                isReady = true,
                canStep = dealOneSlot(slotId)
            }
        end
    end
end

--- 判断某卡槽上的人物是否可以进阶
--[[
-- 参数
     slotId：上阵卡槽Id
-- 返回值：
     如果卡槽满足进阶标识的条件，则返回对应的卡槽Id，否则返回 false
 ]]
function CalcPrefData:slotHeroCanStep(slotId)
    local slotInfos = NetworkResData:getFormationInfo().SlotInfos
    if not NetworkResData:modulePlayerIsOpen(ModuleSub.eHeroStepUp) or not slotInfos then
        return false
    end

    slotInfos = slotInfos or {}
    local function dealOneSlot(slotId)
        if slotInfos[slotId] and IdIsValid(slotInfos[slotId].HeroId) then
            if not self.heroStep[slotId] or not self.heroStep[slotId].isReady then
                self:refreshSlotHeroStep(slotId)
            end

            return self.heroStep[slotId] and self.heroStep[slotId].canStep
        end
        return false
    end

    if slotId then
        return dealOneSlot(slotId) and slotId or false
    else
        for slotId = 1, self.openSlotCount do
            if dealOneSlot(slotId) then
                return slotId
            end
        end
    end

    return false
end

--- 判断某卡槽上的宠物是否可以进阶
--[[
-- 参数
     slotId：上阵卡槽Id
-- 返回值：
     如果卡槽满足进阶标识的条件，则返回对应的卡槽Id，否则返回 false
 ]]
function CalcPrefData:slotPetCanStep(slotId)
    local slotInfos = NetworkResData:getFormationInfo().SlotInfos

    if not NetworkResData:modulePlayerIsOpen(ModuleSub.ePetLvUp)
        or not NetworkResData:modulePlayerIsOpen(ModuleSub.ePetActiveTal)
        or not slotInfos then

        return false
    end

    slotInfos = slotInfos or {}
    local function dealOneSlot(slotId)
        if slotInfos[slotId] and IdIsValid(slotInfos[slotId].HeroId) then
            local ret = false
            if slotInfos[slotId].Pet and next(slotInfos[slotId].Pet)~=nil then
                ret = PetHelper.ifPetCanStep(slotInfos[slotId].Pet)
            end

            return ret
        end
        return false
    end

    if slotId then
        return dealOneSlot(slotId) and slotId or false
    else
        for slotId = 1, self.openSlotCount do
            if dealOneSlot(slotId) then
                return slotId
            end
        end
    end

    return false
end

-----------   灵石相关   ------------
---  设置未准备好最优 ----
function CalcPrefData:setPreferableGemNotReady( slotId )
    if slotId then
        if self.prefGem[slotId] then
            self.prefGem[slotId].gemIsReady = false
        end
    else
        for index = 1, MAX_HERO_SLOT_COUNT - 1 do
            if self.prefGem[index] then
                self.prefGem[index].gemIsReady = false
            end
        end
    end
    self:beginCheck()
end

--- 检测是否需要设置优装备列表为未准备好状态 ---
function CalcPrefData:checkPreferableGem( gemList,isDelete )
    if not gemList then
        return
    end

    local function checkOne(preferableItem)
        if isDelete then
            if not  preferableItem then
                return false
            end
            for _, item in pairs(gemList) do
                if preferableItem[item.GemType] and preferableItem[item.GemType].Id == item.Id then
                    return true
                end
            end
            return false
        else
            if not preferableItem then
                return true
            end

            require("Config.GemModel")
            for _, item in pairs(gemList) do
                local mid = tonumber(item.ModelId or item.GemModelId)
                local tempModel = mid and GemModel.items[mid]
                local gType = item.GemType or (tempModel and tempModel.gemType)
                local itemLv = item.Lv or (tempModel and tempModel.LV) or 0
                local oldGem = gType and preferableItem[gType]
                local ret = true
                if oldGem then
                    local oldMid = tonumber(oldGem.ModelId or oldGem.GemModelId)
                    local oldModel = oldMid and GemModel.items[oldMid]
                    local oldLv = oldGem.Lv or (oldModel and oldModel.LV) or 0
                    if oldGem.Id == item.Id or itemLv <= oldLv then
                        ret = false
                    end
                end
                if ret then
                    return true
                end
            end
            return false
        end
    end

    for slotId, item in pairs(self.prefGem) do
        if checkOne(item.gem) then
            self:setPreferableGemNotReady(slotId)
        end
    end
end

-- 刷新最优上阵
function CalcPrefData:refreshPreferableGem( slotId,slotInfo )
    pcall(require, "Config.GemModel")
    local gemModels = (GemModel and GemModel.items) or {}
    local function resolveGemLv(g)
        if type(g) ~= "table" then return nil end
        if g.Lv ~= nil then return tonumber(g.Lv) end
        local mid = tonumber(g.ModelId or g.GemModelId)
        if mid and mid > 0 then
            local m = gemModels[mid]
            if m and m.LV then return tonumber(m.LV) end
            return mid % 100
        end
        return nil
    end
    -- true 为可以替换当前的灵石
    local function isReplaceCur( cur,next )
        local nextLv = resolveGemLv(next)
        if not nextLv then
            return false
        end
        if type(cur) ~= "table" or table.nums(cur) <= 0 or not IdIsValid(cur.Id) then
            return true
        end
        local curLv = resolveGemLv(cur)
        if not curLv then
            return true
        end
        return curLv < nextLv
    end

    local unBattlePref = {}
    for _,v in pairs(NetworkResData:getGemList({unbattle = true, noClone = true})) do
        if not unBattlePref[v.GemType] or isReplaceCur(unBattlePref[v.GemType],v) then
            unBattlePref[v.GemType] = v
        end
    end

    self.prefGem[slotId] = {}
    self.prefGem[slotId].gemIsReady = false
    self.prefGem[slotId].gem = {}

    local slotGem = slotInfo.Gem or {}
    for GemType = 1,6 do
        if unBattlePref[GemType] and isReplaceCur(slotGem[GemType],unBattlePref[GemType]) then
            self.prefGem[slotId].gem[GemType] = unBattlePref[GemType]           
        end
    end
    self.prefGem[slotId].gemIsReady = true
end

-- 一键上阵灵石
function CalcPrefData:getOneKeyReplaceGem( slotId )
    local slotItem = NetworkResData:getFormationInfo().SlotInfos[slotId]
    if not slotItem or not IdIsValid(slotItem.HeroId) then
        return {}
    end

    self.prefGem[slotId] = self.prefGem[slotId] or {gemIsReady = false}
    if not self.prefGem[slotId].gemIsReady then
        self:refreshPreferableGem(slotId,slotItem)
    end

    return self.prefGem[slotId].gem
end

-- 获取某一个类型的宝石是否有最优选择,gemType为空代表是否有最优选择
function CalcPrefData:havePreferableGem( slotId,gemType )
    local slotItem = NetworkResData:getFormationInfo().SlotInfos[slotId]
    if not slotItem or not IdIsValid(slotItem.HeroId) then
        return {}
    end
    if not NetworkResData:modulePlayerIsOpen(ModuleSub.eGem) then
        return false
    end

    self.prefGem[slotId] = self.prefGem[slotId] or {gemIsReady = false}
    if not self.prefGem[slotId].gemIsReady then
        self:refreshPreferableGem(slotId,slotItem)
    end

    if not gemType then
        return table.nums(self.prefGem[slotId].gem) > 0 
    else
        return self.prefGem[slotId].gem[gemType] ~= nil
    end
end

--- ========================== 最优上阵武装相关函数 =========================
-- 重置卡槽人物是否激活的缓存数据为未准备好状态
function CalcPrefData:setSlotWarefareActivatNotReady(slotId)
    if slotId then
        self.warefareActivat[slotId] = {}
    else
        for slotId = 1, MAX_HERO_SLOT_COUNT - 1 do
            self.warefareActivat[slotId] = {}
        end
    end

    -- 通知计算最优上阵数据
    self:beginCheck()
end

-- 刷新卡槽人物关于战阵的缓存数据
function CalcPrefData:refreshWarfareCanactivat(slotId)

    local slotInfos = NetworkResData:getFormationInfo().SlotInfos
    local playerInfo = NetworkResData:getPlayerInfo(true)
    if not NetworkResData:modulePlayerIsOpen(ModuleSub.eWarfare) or not slotInfos then
        return
    end

    local function dealOneSlot(slotId)
        local canActivat = false
        local canLevel = false
        local canStep = false
        local slotInfo = slotInfos[slotId]
        if not slotInfo or not IdIsValid(slotInfo.HeroId) then
            return canActivat, canLevel, canStep
        end
        local heroModel = HeroModel.items[slotInfo.HeroModelId]

        local tempFunc = function(material)
            for i, v in pairs(splitStrBySep(material,"||")) do
                local goods = splitStrBySep(v,",")
                if tonumber(goods[1]) == ResourcetypeSub.eGold  then
                    if playerInfo.Gold < tonumber(goods[3]) then
                        return false
                    end
                else
                    if NetworkResData:getGoodsCountByModelId(tonumber(goods[2])) < tonumber(goods[3]) then
                        return false
                    end
                end
            end
            return true
        end

        if heroModel and heroModel.warfareID and heroModel.warfareID ~= 0 then
            local hero = NetworkResData:getHero(slotInfo.HeroId)
            local wfCfg = WarfareLvRelation and WarfareLvRelation.items and WarfareLvRelation.items[heroModel.warfareID]
            if hero and wfCfg then
                --激活
                if hero.WarfareColorLv and hero.WarfareColorLv == 0 and hero.WarfareLv and hero.WarfareLv == 0 then
                    local warfraeModel = wfCfg[1] and wfCfg[1][0]
                    if warfraeModel and warfraeModel.LVUpUse then
                        canActivat = tempFunc(warfraeModel.LVUpUse)
                    end
                end
                --升级
                if hero.WarfareColorLv and hero.WarfareColorLv > 0 and hero.WarfareColorLv < 8 then
                    if hero.WarfareLv and hero.WarfareLv < 9 then
                        local warfraeModel = wfCfg[hero.WarfareColorLv] and wfCfg[hero.WarfareColorLv][hero.WarfareLv + 1]
                        if warfraeModel and warfraeModel.LVUpUse then
                            canLevel = tempFunc(warfraeModel.LVUpUse)
                        end
                    end
                end
                --进阶
                if hero.WarfareLv and hero.WarfareLv == 9 and hero.WarfareColorLv and hero.WarfareColorLv < 7 then
                    local warfraeModel = wfCfg[hero.WarfareColorLv + 1] and wfCfg[hero.WarfareColorLv + 1][0]
                    if warfraeModel and warfraeModel.LVUpUse then
                        canStep = tempFunc(warfraeModel.LVUpUse)
                    end
                end
            end
        end

        return canActivat, canLevel, canStep
    end
    if slotId then
        local activat, level, step = dealOneSlot(slotId)
        self.warefareActivat[slotId] = {
            isReady = true,
            canActivat = activat,
            canLevel = level,
            canStep = step
        }
    else
        for slotId = 1, self.openSlotCount do
            local activat, level, step = dealOneSlot(slotId)
            self.warefareActivat[slotId] = {
                isReady = true,
                canActivat = activat,
                canLevel = level,
                canStep = step
            }
        end
    end
end

--某卡槽上面战阵的状态
--[[
---- 参数
     slotId：上阵卡槽Id
-- 返回值：
     1:激活 2,升级 3,进阶
-- ]]
function CalcPrefData:slotWarfareStatus(slotId)
    local slotInfos = NetworkResData:getFormationInfo().SlotInfos
    if not NetworkResData:modulePlayerIsOpen(ModuleSub.eWarfare) or not slotInfos then
        return false,false,false
    end

    slotInfos = slotInfos or {}
    local function dealOneSlot(slotId)
        if slotInfos[slotId] and IdIsValid(slotInfos[slotId].HeroId) then
            if not self.warefareActivat[slotId] or not self.warefareActivat[slotId].isReady then
                self:refreshWarfareCanactivat(slotId)
            end

            return self.warefareActivat[slotId].canActivat, self.warefareActivat[slotId].canLevel, self.warefareActivat[slotId].canStep
        end
        return false,false,false
    end
    --
    if slotId then
        return dealOneSlot(slotId)
    end

    return false,false,false
end

--======================= 阵决最优上阵相关 ========================

-- 处理人物卡槽中阵决的最优上阵
function CalcPrefData:setZhenJueSlotNotReady( slotId )
    if slotId then
        self.prefZhenJue[slotId] = {}
    else
        for slotId = 1, MAX_HERO_SLOT_COUNT - 1 do
            self.prefZhenJue[slotId] = {}
        end
    end

    -- 通知计算最优上阵数据
    self:beginCheck()
end

-- 刷新最优上阵（O(N) 去重 + 预计算评分，避免 N*36 次重复解析和 deep clone）
function CalcPrefData:refreshPreferableZhenJue( slotId, slotInfo )
    -- 获取当前卡槽的信息
    local tempHeroModel = HeroModel.items[slotInfo.HeroModelId]
    local slotMax = tempHeroModel and tempHeroModel.zhenjueSlotMax or 0

    -- 浅拷贝当前卡槽上的阵决引用（始终按 1..slotMax 遍历，避免 slotInfo.Zhenjue 为空数组时跳过全部空槽位）
    local rawZhenJue = slotInfo.Zhenjue or {}
    local slotZhenJue = {}
    local slotScores = {}
    local equippedModelCounts = {}
    for i = 1, slotMax do
        local v = rawZhenJue[i]
        slotZhenJue[i] = v
        if v and v.Id and IdIsValid(v.Id) then
            slotScores[i] = calcZhenJueItemScore and calcZhenJueItemScore(v) or calcZhenJueScore(calcZhenJueTotalAttr(v))
            if v.ModelId then
                equippedModelCounts[v.ModelId] = (equippedModelCounts[v.ModelId] or 0) + 1
            end
        else
            slotScores[i] = -1
        end
    end

    -- 获取未上阵的阵决列表（isClone = false，避免深拷贝成百上千个对象）
    local unBattleList = NetworkResData:getZhenJueList(false, true)
    local zjModels = ZhenjueModel.items

    -- 同一英雄不能装备相同 ModelId，因此每个 (typeID, ModelId) 只需保留评分最高的那 1 个未上阵阵决
    local bestByTypeAndModel = { [1] = {}, [2] = {}, [3] = {} }
    for i = 1, #unBattleList do
        local tempData = unBattleList[i]
        if tempData and tempData.Id and IdIsValid(tempData.Id) then
            local tempModel = zjModels[tempData.ModelId]
            local typeId = tempModel and tempModel.typeID
            local bucket = typeId and bestByTypeAndModel[typeId]
            if bucket then
                local score = calcZhenJueItemScore and calcZhenJueItemScore(tempData, tempModel) or calcZhenJueScore(calcZhenJueTotalAttr(tempData, tempModel))
                local prev = bucket[tempData.ModelId]
                if not prev or score > prev.score then
                    bucket[tempData.ModelId] = { data = tempData, score = score }
                end
            end
        end
    end

    -- 每个类型按评分降序排列（通常仅剩数个到十几个不同 ModelId）
    local candidatesByType = { [1] = {}, [2] = {}, [3] = {} }
    for typeId = 1, 3 do
        local arr = candidatesByType[typeId]
        for _, entry in pairs(bestByTypeAndModel[typeId]) do
            arr[#arr + 1] = entry
        end
        table.sort(arr, function(a, b)
            return a.score > b.score
        end)
    end

    -- 一键上阵的列表
    local prefList = {}
    local usedModelIds = {}
    for i = 1, slotMax do
        local curType = getZhenJueTypeBySlot(i)
        local curItem = slotZhenJue[i]
        local curModelId = curItem and curItem.Id and IdIsValid(curItem.Id) and curItem.ModelId or nil
        local curScore = slotScores[i] or -1
        local candidates = candidatesByType[curType] or {}

        for j = 1, #candidates do
            local cand = candidates[j]
            local candModelId = cand.data.ModelId
            if not usedModelIds[candModelId] then
                if cand.score <= curScore then
                    break -- 已按评分降序，后面的只会更低
                end
                -- 不能与该英雄其它已装备的同 ModelId 冲突（允许替换自己当前槽位的同 ModelId）
                local otherCount = (equippedModelCounts[candModelId] or 0) - ((curModelId == candModelId) and 1 or 0)
                if otherCount <= 0 then
                    if curModelId then
                        equippedModelCounts[curModelId] = (equippedModelCounts[curModelId] or 1) - 1
                    end
                    equippedModelCounts[candModelId] = (equippedModelCounts[candModelId] or 0) + 1
                    usedModelIds[candModelId] = true
                    prefList[i] = cand.data
                    slotZhenJue[i] = cand.data
                    slotScores[i] = cand.score
                    break
                end
            end
        end
    end

    self.prefZhenJue[slotId] = {}
    
    -- 修改下状态
    self.prefZhenJue[slotId].zhenJueIsReady = true
    self.prefZhenJue[slotId].list = {}

    -- 写到缓存中去
    for k,v in pairs(prefList) do
        self.prefZhenJue[slotId].list[k] = v.Id
    end
end

-- 获取一键上阵阵决
function CalcPrefData:getOneKeyReplaceZhenJue( slotId )
    local slotItem = NetworkResData:getFormationInfo().SlotInfos[slotId]
    if not slotItem or not IdIsValid(slotItem.HeroId) then
        return 0, {}
    end

    -- 点击一键上阵时直接基于最新队列与背包重算（O(N) 极快，避免命中旧缓存空列表）
    self:refreshPreferableZhenJue(slotId, slotItem)

    -- 需要处理下,key 要为string
    local ret = {}
    local count = 0
    for k,v in pairs((self.prefZhenJue[slotId] and self.prefZhenJue[slotId].list) or {}) do
        ret[tostring(k)] = v
        count = count + 1
    end
    return count, ret
end

-- 获取具体某个阵决卡槽是否有最优选择
--[[
    -- 人物卡槽
    -- 阵决卡槽
]]
function CalcPrefData:havePreferableZhenJue( heroSlotId, slotId )
    local slotItem = NetworkResData:getFormationInfo().SlotInfos[heroSlotId]
    if not slotItem or not IdIsValid(slotItem.HeroId) then
        return {}
    end

    -- 如果当前的卡槽的没有最优的数据，则需要重新加载
    self.prefZhenJue[heroSlotId] = self.prefZhenJue[heroSlotId] or {zhenJueIsReady = false}
    if not self.prefZhenJue[heroSlotId].zhenJueIsReady then
        self:refreshPreferableZhenJue(heroSlotId, slotItem)
    end

    local ret = false
    if not slotId then
        for k, v in pairs(self.prefZhenJue[heroSlotId].list or {}) do
            if IdIsValid(v) then
                ret = true
                break
            end
        end
    else
        ret = IdIsValid(self.prefZhenJue[heroSlotId].list[slotId])
    end

    return ret
end

--======================== 神纹最优上阵相关 ==========================

-- 刷新最优上阵
function CalcPrefData:refreshPreferableGodIndiaSmall(slotId, slotInfo)
    -- 获取当前卡槽的信息
    local tempHeroModel = HeroModel.items[slotInfo.HeroModelId]
    -- keyList
    local partNameList  = {"Weapon", "Helmet", "Clothes", "Necklace"}
    -- 获取当前卡槽上的神纹
    local slotGodIndiaSmall = {Weapon={}, Helmet={}, Clothes={}, Necklace={}}
    -- 先获取未上阵的神纹列表
    local unBattleList      = {Weapon={}, Helmet={}, Clothes={}, Necklace={}}
    -- 一键上阵的列表
    local prefList          = {Weapon={}, Helmet={}, Clothes={}, Necklace={}}

    for k, partName in ipairs(partNameList) do
        slotGodIndiaSmall[partName].GodindiaSmall = slotInfo[partName] and slotInfo[partName].GodindiaSmall or nil
        unBattleList[partName].GodindiaSmall      = {}
    end
    local partByResType = {}
    for _, partName in ipairs(partNameList) do
        partByResType[GodIndiaHelper.getEquipmentPartResTypeSub(partName)] = partName
    end
    local allSmallUnEquipped = GodIndiaHelper.getGodIndiaSmallUnEquippedList(true)
    for _, smallItem in ipairs(allSmallUnEquipped or {}) do
        local sm = GodindiaSmallModel.items[smallItem.ModelId]
        local pn = sm and partByResType[sm.equipType]
        if pn then
            table.insert(unBattleList[pn].GodindiaSmall, smallItem)
        end
    end

    -- 比较两个神纹的属性值
    local function compareGodindiaSmallAttr(l, r, part)
        -- 对应装备
        local equip = slotInfo[part]
        
        -- 没有装备
        if not equip or not IdIsValid(equip.Id) or (tonumber(equip.EquipModelId) or 0) <= 0 then
            return false
        end

        -- 没有 右 比较
        if not r or not r.Id or not IdIsValid(r.Id) then
            return false
        end

        -- 没有 左 比较
        if not l or not l.Id or (l.Id and not IdIsValid(l.Id)) then
            local modelr     = GodindiaSmallModel.items[r.ModelId]
            local equipModel = EquipModel.items[equip.EquipModelId]
            if not modelr or not equipModel then
                return false
            end

            -- 装备的品质 大于 挑选的品质
            if modelr.quality > equipModel.quality then
                return false
            end

            return true
        end

        -- 根据品质优先来计算谁是最优的选择
        local modell = GodindiaSmallModel.items[l.ModelId]
        local modelr = GodindiaSmallModel.items[r.ModelId]
        local equipModel = EquipModel.items[equip.EquipModelId]
        if not modell or not modelr or not equipModel then
            return false
        end

        -- 装备的品质不如 挑选的品质
        if modelr.quality <= equipModel.quality then
            -- 品质优先
            if modell.quality ~= modelr.quality then
                return modell.quality < modelr.quality
            end

            return false
        end

        return false
    end

    for _, part in ipairs(partNameList) do
        local unBattlePartList = unBattleList[part].GodindiaSmall or {}
        local curBest = slotGodIndiaSmall[part].GodindiaSmall
        for j = 1, #unBattlePartList do
            local tempData = unBattlePartList[j]
            if compareGodindiaSmallAttr(curBest, tempData, part) then
                curBest = tempData
            end
        end
        prefList[part].GodindiaSmall = curBest
        slotGodIndiaSmall[part].GodindiaSmall = curBest
    end

    self.prefGodIndiaSmall[slotId] = {}
    self.prefGodIndiaSmall[slotId].godIndiaSmallIsReady = true

    for k, partName in ipairs(partNameList) do
        self.prefGodIndiaSmall[slotId][partName] = {}
    end

    -- 写到缓存中去
    for part, item in pairs(prefList) do
        self.prefGodIndiaSmall[slotId][part] = item.GodindiaSmall and item.GodindiaSmall.Id
    end
end

function CalcPrefData:havePreferableGodIndiaSmall(slotId)
    local slotInfos = NetworkResData:getFormationInfo().SlotInfos

    if not NetworkResData:modulePlayerIsOpen(ModuleSub.eGodIndiaSmall)
        or not slotInfos then
        return false
    end

    slotInfos = slotInfos or {}
    local partNameList  = {"Weapon", "Helmet", "Clothes", "Necklace"}

    local function dealOneSlot(slotId)
        if slotInfos[slotId] and IdIsValid(slotInfos[slotId].HeroId) then
            local ret = false
            for k, partName in ipairs(partNameList) do
                local prefId = self.prefGodIndiaSmall[slotId] and 
                    self.prefGodIndiaSmall[slotId][partName] -- 更优id
                local eqId   = slotInfos[slotId][partName] and
                    slotInfos[slotId][partName].GodindiaSmall and
                    slotInfos[slotId][partName].GodindiaSmall.Id -- 装备id

                if not eqId and prefId then
                    ret = true
                end

                if eqId and prefId and eqId~=prefId then
                    ret = true
                end
            end

            return ret
        end

        return false
    end

    if slotId then
        return dealOneSlot(slotId) and slotId or false
    else
        for slotId = 1, self.openSlotCount do
            if dealOneSlot(slotId) then
                return slotId
            end
        end
    end

    return false
end

-- 指定位置有没有更好的神纹
function CalcPrefData:partHavePreferableGodIndiaSmall(slotId, part)
    local slotInfos = NetworkResData:getFormationInfo().SlotInfos

    if not NetworkResData:modulePlayerIsOpen(ModuleSub.eGodIndiaSmall)
        or not slotInfos then
        return false
    end

    slotInfos = slotInfos or {}
    local function dealOneSlot(slotId, part)
        if slotInfos[slotId] and IdIsValid(slotInfos[slotId].HeroId) then
            local ret = false
            local slotPref = self.prefGodIndiaSmall and self.prefGodIndiaSmall[slotId]
            local prefId = slotPref and slotPref[part]     -- 更优id
            local eqId   = slotInfos[slotId][part] and
                slotInfos[slotId][part].GodindiaSmall and
                slotInfos[slotId][part].GodindiaSmall.Id -- 装备id

            if not eqId and prefId then
                ret = true
            end

            if eqId and prefId and eqId~=prefId then
                ret = true
            end

            return ret
        end

        return false
    end

    return dealOneSlot(slotId, part) and slotId or false
end

-- 处理人物卡槽中阵决的最优上阵
function CalcPrefData:setGodIndiaSmallSlotNotReady(slotId)
    if slotId then
        self.prefGodIndiaSmall[slotId] = {}
        self.prefGodIndiaSmall[slotId].godIndiaSmallIsReady = false
    else
        for slotId = 1, MAX_HERO_SLOT_COUNT - 1 do
            self.prefGodIndiaSmall[slotId] = {}
            self.prefGodIndiaSmall[slotId].godIndiaSmallIsReady = false
        end
    end

    -- 通知计算最优上阵数据
    self:beginCheck()
end

--======================== 铭刻最优上阵相关 ==========================
-- 刷新最优上阵
function CalcPrefData:refreshPreferableGodIndiaBig(slotId, slotInfo)
    -- 获取当前卡槽的信息
    local tempHeroModel = HeroModel.items[slotInfo.HeroModelId]
    -- 获取当前卡槽上的铭刻
    local slotGodIndiaBig = {}
    -- 先获取未上阵的铭刻列表
    local unBattleList      = {}
    -- 一键上阵的列表
    local prefItem          = {}

    slotGodIndiaBig = slotInfo.GodindiaBig
    unBattleList    = GodIndiaHelper.getGodIndiaBigUnEquippedList(true)

    -- 比较两个神纹的属性值
    local function compareGodindiaBigAttr( l, r )
        if not r or not r.Id or not IdIsValid(r.Id) then
            return false
        elseif not l or not l.Id or (l.Id and not IdIsValid(l.Id)) then
            return true
        end

        -- 根据品质优先来计算谁是最优的选择
        local modell = GodindiaBigModel.items[l.ModelId]
        local modelr = GodindiaBigModel.items[r.ModelId]
        if not modell or not modelr then
            return false
        end

        -- 品质优先
        if modell.quality ~= modelr.quality then
            return modell.quality < modelr.quality
        end

        return false
    end

    prefItem = slotGodIndiaBig
    for j = 1, #unBattleList do
        local tempData = unBattleList[j]
        if compareGodindiaBigAttr(prefItem, tempData) then
            prefItem = tempData
        end
    end
    slotGodIndiaBig = prefItem

    self.prefGodIndiaBig[slotId] = {}
    self.prefGodIndiaBig[slotId].godIndiaBigIsReady = true

    -- 写到缓存中去
    self.prefGodIndiaBig[slotId].GodindiaBig = prefItem
end

-- 存在更优
function CalcPrefData:havePreferableGodIndiaBig(slotId)
    local slotInfos = NetworkResData:getFormationInfo().SlotInfos

    if not NetworkResData:modulePlayerIsOpen(ModuleSub.eGodIndiaBig)
        or not slotInfos then
        return false
    end

    slotInfos = slotInfos or {}
    local function dealOneSlot(slotId)
        if slotInfos[slotId] and IdIsValid(slotInfos[slotId].HeroId) then
            local ret = false
            local prefId = self.prefGodIndiaBig[slotId] and
                self.prefGodIndiaBig[slotId].GodindiaBig and
                self.prefGodIndiaBig[slotId].GodindiaBig.Id  -- 更优id
            local eqId   = slotInfos[slotId].GodindiaBig and
                slotInfos[slotId].GodindiaBig.Id -- 装备id

            if not eqId and prefId then
                ret = true
            end

            if eqId and prefId and eqId~=prefId then
                ret = true
            end

            return ret
        end

        return false
    end

    if slotId then
        return dealOneSlot(slotId) and slotId or false
    else
        for slotId = 1, self.openSlotCount do
            if dealOneSlot(slotId) then
                return slotId
            end
        end
    end

    return false
end

-- 处理人物卡槽中铭刻的最优上阵
function CalcPrefData:setGodIndiaBigSlotNotReady(slotId)
    if slotId then 
        self.prefGodIndiaBig[slotId] = {}
        self.prefGodIndiaBig[slotId].godIndiaBigIsReady = false
    else
        for slotId = 1, MAX_HERO_SLOT_COUNT - 1 do
            self.prefGodIndiaBig[slotId] = {}
            self.prefGodIndiaBig[slotId].godIndiaBigIsReady = false
        end
    end

    -- 通知计算最优上阵数据
    self:beginCheck()
end
