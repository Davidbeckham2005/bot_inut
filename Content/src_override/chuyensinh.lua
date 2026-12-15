--[[
    Tên tệp: bot.lua
    Mô tả: Module tự động thực thi chuỗi hoạt động Chuyển Sinh (Quét nguyên liệu tốn thể lực -> Ghép -> Kích hoạt -> Chuyển sinh)
]]

local NightmareDataCache = require("Adventure.NightmareDataCache")

local RebirthBot = {}
RebirthBot.isRunning = false
RebirthBot.targetHeroId = nil
RebirthBot.logCallback = nil

-- Ghi log trạng thái
local function log(msg)
    print("[RebirthBot] " .. tostring(msg))
    if RebirthBot.logCallback then
        RebirthBot.logCallback(msg)
    end
end

-- Lấy thông tin cấu hình chuyển sinh hiện tại của tướng
local function getHeroRebornInfo(heroId)
    local hero = NetworkResData:getHero(heroId)
    if not hero then return nil end

    local heroModel = HeroModel.items[hero.HeroModelId]
    local curRebornId = tonumber(hero.RebornId) or 13000
    local rebirthModel = RebornLvModel.items[curRebornId]
    local slotModel = RebornSlotRelation and RebornSlotRelation.items and RebornSlotRelation.items[curRebornId] or nil

    return hero, heroModel, rebirthModel, slotModel
end

-- Tìm danh sách các ải Ác Mộng rơi ra nguyên liệu modelId
local function getDropNodesForGoods(modelId)
    local dropNodeIdList = {}
    local dropNodeList = {}

    for _, node in ipairs(NightmareNodeDropModel.items or {}) do
        if node.modelID == modelId then
            dropNodeIdList[node.nodeModelID] = true
        end
    end

    for nodeId, _ in pairs(dropNodeIdList) do
        if NightmareNodeModel.items[nodeId] then
            table.insert(dropNodeList, NightmareNodeModel.items[nodeId])
        end
    end

    table.sort(dropNodeList, function(a, b)
        return a.ID < b.ID
    end)
    return dropNodeList
end

-- Hàm đệ quy tìm nguyên liệu cơ bản còn thiếu (bao gồm cả nguyên liệu con để ghép)
local function findMissingBaseMaterial(modelId, needCount)
    local haveCount = NetworkResData:getRebornCountByModelId(modelId)
    if haveCount >= needCount then
        return nil -- Đã đủ vật phẩm này
    end

    local stillNeed = needCount - haveCount
    local goodsModel = RebornGoodsModel.items[modelId]
    if not goodsModel then
        return nil
    end

    -- Nếu vật phẩm này có công thức ghép, kiểm tra nguyên liệu thành phần trước
    local compoundList = AnalysisStrResList(goodsModel.compoundUse or "")
    if #compoundList > 0 then
        for _, sub in ipairs(compoundList) do
            local missingSub = findMissingBaseMaterial(sub.modelId, sub.count * stillNeed)
            if missingSub then
                return missingSub
            end
        end
        -- Nếu nguyên liệu con đã đủ hết thì vật phẩm này sẵn sàng để ghép
        return { modelId = modelId, count = stillNeed, canCompose = true }
    end

    -- Nếu không có công thức ghép -> đây là nguyên liệu gốc cần đi quét ải
    return { modelId = modelId, count = stillNeed, canCompose = false }
end

-- Kiểm tra toàn bộ 4 ô chuyển sinh của tướng xem đang thiếu nguyên liệu gì
local function getNextRequiredMaterial(hero, slotModel)
    if not slotModel then return nil end

    for _, slot in ipairs(hero.RebornStepInfo or {}) do
        if slot.Status ~= 1 and slotModel[slot.Num] then
            local reqModelId = slotModel[slot.Num].useModelID
            local missing = findMissingBaseMaterial(reqModelId, 1)
            if missing then
                return missing
            end
        end
    end
    return nil
end

-- Bắt đầu chạy Bot cho 1 tướng cụ thể
function RebirthBot:start(heroId, logCallback)
    if self.isRunning then
        log("Bot đang chạy!")
        return
    end

    self.targetHeroId = heroId
    self.logCallback = logCallback
    self.isRunning = true
    log("Bắt đầu Auto Chuyển Sinh cho HeroId: " .. tostring(heroId))

    self:initNightmareAndRun()
end

-- Dừng Bot
function RebirthBot:stop(reason)
    self.isRunning = false
    log("Đã dừng Bot: " .. tostring(reason or "Hoàn tất"))
end

-- Khởi tạo dữ liệu Phó bản Ác Mộng trước khi chạy vòng lặp chính
function RebirthBot:initNightmareAndRun()
    if not self.isRunning then return end

    local inited = NightmareDataCache:init()
    if inited and NightmareDataCache:readChapterList() then
        self:step()
        return
    end

    HttpRequest("Nightmare", "GetNightmareInfo", {1, 1}, function(result)
        if not self.isRunning then return end
        if result and result.Status == 0 then
            NightmareDataCache:writeBattleInfo(result.Value.NightmareInfo)
            NightmareDataCache:writeChapterList(result.Value.ChapterList)
            self:step()
        else
            self:stop("Lỗi tải dữ liệu Phó bản Ác Mộng")
        end
    end)
end

-- Vòng lặp quyết định hành động tiếp theo của Bot
function RebirthBot:step()
    if not self.isRunning then return end

    local hero, heroModel, rebirthModel, slotModel = getHeroRebornInfo(self.targetHeroId)
    if not hero or not rebirthModel then
        self:stop("Không tìm thấy dữ liệu tướng")
        return
    end

    -- Kiểm tra đã đạt cấp chuyển sinh tối đa chưa
    if not RebornLvModel.items[hero.RebornId + 1] then
        self:stop("Tướng đã đạt cấp chuyển sinh tối đa!")
        return
    end

    -- 1. Kiểm tra xem có nguyên liệu nào còn thiếu để kích hoạt 4 ô không
    local missing = getNextRequiredMaterial(hero, slotModel)
    if missing then
        if missing.canCompose then
            -- Đã đủ nguyên liệu con -> tiến hành Ghép
            log("Tiến hành ghép vật phẩm ID: " .. tostring(missing.modelId))
            self:doCompose(missing.modelId)
        else
            -- Thiếu nguyên liệu gốc -> tiến hành Quét ải (tốn thể lực)
            log(string.format("Thiếu nguyên liệu ID %d (cần thêm %d), bắt đầu tìm ải quét...", missing.modelId, missing.count))
            self:doSweepMaterial(missing.modelId, missing.count)
        end
        return
    end

    -- 2. Đã đủ toàn bộ nguyên liệu cho 4 ô -> kiểm tra xem đã kích hoạt hết chưa
    local hasUnactivatedSlot = false
    for _, slot in ipairs(hero.RebornStepInfo or {}) do
        if slot.Status ~= 1 then
            hasUnactivatedSlot = true
            break
        end
    end

    if hasUnactivatedSlot then
        log("Đã đủ nguyên liệu, thực hiện Kích hoạt nhanh...")
        self:doOneKeyActive()
        return
    end

    -- 3. Đã kích hoạt đủ 4 ô -> thực hiện Tiến giai / Chuyển sinh
    if hero.Lv < rebirthModel.needLv then
        self:stop(string.format("Cần đạt cấp %d để tiếp tục chuyển sinh!", rebirthModel.needLv))
        return
    end

    log("Đủ điều kiện chuyển sinh, thực hiện đột phá...")
    self:doRebornMax()
end

-- Thực thi quét ải Ác Mộng kiếm nguyên liệu (tốn thể lực)
function RebirthBot:doSweepMaterial(modelId, needCount)
    local playerInfo = NetworkResData:getPlayerInfo()
    local perVitCost = NightmareConfig.items[1].perUseNum
    local maxVitFights = math.floor(playerInfo.VIT / perVitCost)

    if maxVitFights <= 0 then
        self:stop("Hết thể lực (VIT), dừng Auto Quét!")
        return
    end

    if checkBagSpace() == false then
        self:stop("Túi đồ đã đầy!")
        return
    end

    local battleInfo = NightmareDataCache:readBattleInfo()
    local dropNodes = getDropNodesForGoods(modelId)
    local validNodes = {}

    for _, node in ipairs(dropNodes) do
        if battleInfo and battleInfo.MaxNodeId >= node.ID then
            table.insert(validNodes, node)
        end
    end

    if #validNodes == 0 then
        self:stop("Không có ải nào đã mở khóa rơi vật phẩm ID: " .. tostring(modelId))
        return
    end

    -- Duyệt qua từng ải đã mở khóa để tìm ải đạt 6 sao và còn lượt đánh
    local function tryNode(index)
        if not self.isRunning then return end
        local nodeCfg = validNodes[index]
        if not nodeCfg then
            self:stop("Đã hết lượt quét của tất cả các ải rơi vật phẩm ID: " .. tostring(modelId))
            return
        end

        local function onNodeListReady(nodeList)
            local nodeInfo = nil
            for _, v in pairs(nodeList or {}) do
                if v.NodeModelId == nodeCfg.ID then
                    nodeInfo = v
                    break
                end
            end

            local battleCfg = BattleNodeModel.items[nodeCfg.ID]
            local remainTimes = battleCfg.fightNumMax - (nodeInfo and nodeInfo.FightCount or 0)

            if nodeInfo and nodeInfo.StarCount >= 6 and remainTimes > 0 then
                local fightCount = math.min(needCount, remainTimes, maxVitFights, nodeCfg.conFightNumMax or 10)
                fightCount = math.max(1, fightCount)

                log(string.format("Quét ải %d (%d lần, tốn %d thể lực)...", nodeCfg.ID, fightCount, fightCount * perVitCost))
                HttpRequest("Nightmare", "ConFight", {nodeCfg.chapterModelID, nodeCfg.ID, fightCount}, function(response)
                    if not self.isRunning then return end
                    if response and response.Status == 0 then
                        nodeInfo.FightCount = nodeInfo.FightCount + fightCount
                        NightmareDataCache:udpateNodeFightCount(nodeInfo.NodeModelId, nodeInfo.FightCount)
                        -- Lặp lại bước kiểm tra sau 0.3s
                        performWithDelay(display.getRunningScene(), function()
                            self:step()
                        end, 0.3)
                    else
                        self:stop("Lỗi khi gửi lệnh quét ải!")
                    end
                end)
            else
                -- Chuyển sang ải tiếp theo
                tryNode(index + 1)
            end
        end

        local ret, cachedNodes = NightmareDataCache:readBattleNodes(nodeCfg.chapterModelID)
        if ret and cachedNodes then
            onNodeListReady(cachedNodes)
        else
            HttpRequest("Nightmare", "GetNodeList", {nodeCfg.chapterModelID}, function(response)
                if not self.isRunning then return end
                if response and response.Status == 0 then
                    NightmareDataCache:writeBattleNodes(nodeCfg.chapterModelID, response.Value)
                    onNodeListReady(response.Value)
                else
                    tryNode(index + 1)
                end
            end)
        end
    end

    tryNode(1)
end

-- Thực thi ghép nguyên liệu
function RebirthBot:doCompose(modelId)
    HttpRequest("RebornInfo", "RebornGoodsCompose", {modelId}, function(result)
        if not self.isRunning then return end
        if result and result.Status == 0 then
            performWithDelay(display.getRunningScene(), function()
                self:step()
            end, 0.2)
        else
            self:stop("Ghép nguyên liệu thất bại!")
        end
    end)
end

-- Thực thi kích hoạt nhanh các ô nguyên liệu
function RebirthBot:doOneKeyActive()
    HttpRequest("RebornInfo", "ComposeAndActivateForOneKey", {self.targetHeroId}, function(event)
        if not self.isRunning then return end
        if event and event.Status == 0 then
            local hero = NetworkResData:getHero(self.targetHeroId)
            if hero then
                hero.RebornId = event.Value.RebornId
                hero.RebornStepInfo = event.Value.RebornStepInfo
                NetworkResData:modifyHeroItem(hero)
            end
            performWithDelay(display.getRunningScene(), function()
                self:step()
            end, 0.2)
        else
            self:stop("Kích hoạt ô nguyên liệu thất bại!")
        end
    end)
end

-- Thực thi chuyển sinh / tiến giai
function RebirthBot:doRebornMax()
    HttpRequest("RebornInfo", "RebornMax", {self.targetHeroId}, function(event)
        if not self.isRunning then return end
        if event and event.Status == 0 and type(event.Value) == "table" then
            local stepsDone = tonumber(event.Value.StepsDone) or 0
            local activatedSlots = tonumber(event.Value.ActivatedSlots) or 0

            if stepsDone <= 0 and activatedSlots <= 0 then
                local reason = event.Value.Reason or "Không đủ điều kiện"
                self:stop("Dừng chuyển sinh (" .. tostring(reason) .. ")")
                return
            end

            local hero = NetworkResData:getHero(self.targetHeroId)
            if hero then
                hero.RebornId = event.Value.RebornId or hero.RebornId
                hero.RebornStepInfo = event.Value.RebornStepInfo or hero.RebornStepInfo
                NetworkResData:modifyHeroItem(hero)
            end

            log(string.format("Chuyển sinh thành công (+%d bậc)!", stepsDone))
            performWithDelay(display.getRunningScene(), function()
                self:step()
            end, 0.3)
        else
            self:stop("Yêu cầu chuyển sinh thất bại!")
        end
    end)
end

return RebirthBot
