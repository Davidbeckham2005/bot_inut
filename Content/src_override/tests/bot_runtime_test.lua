local function runTestSuite()
local Bot = assert(loadfile("src_override/bot.lua"))()
local nativeRequire = require
local requests = {}
local logs = {}
local player = { PlayerId = 123, PlayerName = "Tester", GuildId = 7, STA = 10, VIT = 0, Diamond = 5000 }
local responses = {}
local guildCache = { GuildInfo = { Id = 7 } }
local botNow = 1000
local serverNow = 1000
local auctionTokens = 250
local fragmentTickets = 0
local fragmentSweepRequests = {}
local fragmentSweepCache

local function key(module, method)
    return module .. ":" .. method
end

local function check(condition, message)
    if not condition then error(message or "assertion failed", 2) end
end

local function countRequests(module, method)
    local count = 0
    for _, request in ipairs(requests) do
        if request.module == module and request.method == method then count = count + 1 end
    end
    return count
end

NetworkResData = {
    getPlayerInfo = function() return player end,
    getCurrentTime = function() return serverNow end,
    getGuildInfo = function() return guildCache end,
    getGoodsCountByModelId = function(_, modelID)
        if modelID == 16050078 then return auctionTokens end
        if modelID == 16050011 then return fragmentTickets end
        return 0
    end,
    modulePlayerIsOpen = function() return true end,
}
GuideMng = { haveGuide = function() return false end }
StaConfig = { items = { [1] = { perUseNum = 2 } } }
SuccessTargetModel = { items = { [10] = { modelID = 100 } } }
SuccessTargetRewardRelation = {
    items = {
        [10] = {
            {
                { targetID = 10, sequence = 1, completeCondition1 = 1, appearDay = 1 },
                { targetID = 10, sequence = 2, completeCondition1 = 2, appearDay = 1 },
            },
        },
    },
}

require = function(name)
    if name == "Config.SuccessTargetModel"
        or name == "Config.SuccessTargetRewardRelation"
        or name == "Config.StaConfig"
        or name == "Config.GuildBuildRewardRelation"
        or name == "Config.VitConfig"
        or name == "Config.BattleConfig"
        or name == "Config.GoodsModel"
        or name == "Config.BattleNodeDropRelation"
        or name == "Config.BattleNodeModel"
        or name == "Config.PlayerLvRelation" then
        return true
    end
    if name == "Adventure.AdventureScene" then return { new = function() return {} end } end
    if name == "Adventure.BattleDataCache" then return fragmentSweepCache end
    if name == "Common.MessageBoxLayer" then
        return { new = function(params) return { params = params } end }
    end
    return nativeRequire(name)
end

HttpRequest = function(module, method, args, callback)
    requests[#requests + 1] = { module = module, method = method, args = args }
    if module == "Battle" and method == "ConFight" then
        fragmentSweepRequests[#fragmentSweepRequests + 1] = args
        fragmentTickets = fragmentTickets - args[4]
        player.VIT = player.VIT - args[4] * 5
    end
    local response = responses[key(module, method)] or { Status = 0, Value = {} }
    callback(response)
end

Bot.delay = function(seconds, callback)
    if seconds < 10 then callback() end
end
Bot.now = function() return botNow end
Bot.log = function(message, ...)
    local ok, formatted = pcall(string.format, message, ...)
    logs[#logs + 1] = ok and formatted or tostring(message)
end
Bot.config = {
    autoRewards = true,
    autoArena = false,
    autoArenaInterval = 900,
    autoAuction = false,
    auctionPollInterval = 15,
    auctionFinalBuySeconds = 2000,
    auctionBidMultiplier = 1,
    auctionUseTokens = true,
    auctionTargets = { 6, 12 },
    auctionBudgetEndTime = 0,
    auctionSpentDiamonds = 0,
    auctionLastVitBidPrice = 0,
    auctionLastStaBidPrice = 0,
    auctionPendingBidGoodsID = 0,
    auctionPendingBidPrice = 0,
    autoRewardInterval = 600,
    autoDaily = false,
    completeAll = false,
    battleSpeed = 3,
}
Bot.saveConfig = function() return true end

ResourcetypeSub = { eDiamond = 2 }
AuctionConfig = { items = { { exchangePro = 1, biddingLadder = 1000 } } }
AuctionShop = {
    items = {
        [6] = { auctionGoods = "1603,16030006,10", needIchor = "1605,16050078,300" },
        [12] = { auctionGoods = "1603,16030008,10", needIchor = "1605,16050078,200" },
    },
}

responses[key("Reward", "Rewars")] = {
    Status = 0,
    Value = { { Id = 101 }, { Id = 102 } },
}
responses[key("OnlineReward", "OnlineRewardInfo")] = {
    Status = 0,
    Value = { OnlineRewardInfo = { CooledTime = 999, NeedReachedNum = 5 } },
}
responses[key("GiftLogin", "SignInfo")] = {
    Status = 0,
    Value = { GiftList = { { Id = 1, Status = 1 }, { Id = 2, Status = 2 } } },
}
responses[key("Swdiamonds", "GetSwdiamondInfo")] = {
    Status = 0,
    Value = { SwDiamondInfo = { { Days = 3, Status = 1 }, { Days = 4, Status = 0 } } },
}
responses[key("GiftLv", "LvGiftBags")] = {
    Status = 0,
    Value = { Bags = { 20, 30 } },
}
responses[key("TimedCriticalInfo", "Info")] = {
    Status = 0,
    Value = {
        { TaskType = 8, DoneNum = 2, CompleteComplete = 2, IfDraw = false },
        { TaskType = 9, DoneNum = 1, CompleteComplete = 2, IfDraw = false },
        { TaskType = 10, DoneNum = 2, CompleteComplete = 2, IfDraw = true },
    },
}
responses[key("MonthSignInfo", "GetInfo")] = {
    Status = 0,
    Value = {
        { Id = 7, CanDraw = 1 },
        { Id = 8, CanDraw = 3 },
        { Id = 9, CanDraw = 2 },
    },
}
responses[key("PlayerVIT", "GetInfo")] = {
    Status = 0,
    Value = { CanDraw = true },
}
responses[key("VipWelfare", "GetVipWelfare")] = {
    Status = 0,
    Value = { CanDraw = true },
}
responses[key("GuildReward", "Rewars")] = {
    Status = 0,
    Value = { { Id = 501 }, { Id = 502 } },
}
responses[key("Guild", "GetGuildInfo")] = {
    Status = 0,
    Value = {
        GuildInfo = { Id = 7, BuildNum = 30 },
        PlayerGuildInfo = { BuildReward = { 15 } },
    },
}
GuildBuildRewardRelation = {
    items = {
        [15] = { buildNum = 15 },
        [30] = { buildNum = 30 },
        [60] = { buildNum = 60 },
    },
}
responses[key("SuccessTargetInfo", "GetInfo")] = {
    Status = 0,
    Value = {
        IfDraw = 1,
        Day = 2,
        TargetList = {
            {
                TargetId = 10,
                Sequence = 1,
                ReachedNum = 0,
                DrawNums = "",
                SequenceInfo = {},
            },
        },
        DrawDay = {},
    },
}

Bot.runRewardSweep("test")

check(not Bot.rewardBusy, "reward sweep did not finish")
check(countRequests("Reward", "DrawGiftBags") == 1, "reward center should batch claim IDs")
local rewardClaim
for _, request in ipairs(requests) do
    if request.module == "Reward" and request.method == "DrawGiftBags" then
        rewardClaim = request.args[1]
    end
end
local claimedIds = {}
for _, id in ipairs(rewardClaim or {}) do claimedIds[id] = true end
check(#rewardClaim == 2 and claimedIds[101] and claimedIds[102],
    "reward center did not claim all pending IDs")
check(countRequests("OnlineReward", "DrawOnlineReward") == 1, "ready online reward not claimed")
check(countRequests("GiftLogin", "DrawGiftBox") == 1, "available continuous sign-in not claimed")
check(countRequests("Swdiamonds", "GetSwdiamondReward") == 1, "available login diamond reward not claimed")
check(countRequests("GiftLv", "DrawGiftBags") == 2, "available level gifts not claimed")
check(countRequests("TimedCriticalInfo", "Reward") == 1, "only completed unclaimed timed task should be claimed")
check(countRequests("MonthSignInfo", "DrawReward") == 1, "monthly sign-in claimed an invalid status")
check(countRequests("PlayerVIT", "ReceiveVIT") == 1, "available free stamina reward not claimed")
check(countRequests("VipWelfare", "DrawVipWelfare") == 1, "available VIP welfare not claimed")
check(countRequests("GuildReward", "DrawGiftBags") == 1, "pending guild reward mail not claimed")
check(countRequests("Guild", "BuildReward") == 1, "eligible guild build reward not claimed")
check(countRequests("SuccessTargetInfo", "DrawReward") == 1, "eligible success-target reward not claimed")
local monthlyClaim
local successClaim
local guildClaim
local guildMailClaim
for _, request in ipairs(requests) do
    if request.module == "MonthSignInfo" and request.method == "DrawReward" then monthlyClaim = request end
    if request.module == "SuccessTargetInfo" and request.method == "DrawReward" then successClaim = request end
    if request.module == "Guild" and request.method == "BuildReward" then guildClaim = request end
    if request.module == "GuildReward" and request.method == "DrawGiftBags" then
        guildMailClaim = request.args[1]
    end
end
check(monthlyClaim.args[1] == 7, "monthly sign-in attempted a paid make-up day")
check(successClaim.args[1] == 10 and successClaim.args[2] == 1,
    "success-target claimed an unavailable sequence")
check(guildClaim.args[1] == 30, "guild build claimed an already received or unreached milestone")
check(#guildMailClaim == 2 and guildMailClaim[1] ~= guildMailClaim[2],
    "guild reward mail did not batch the pending reward IDs")

local oldRequestCount = #requests
Bot.config.autoArena = true
player.STA = 9
Bot.runArenaBatch("insufficient stamina test")
check(countRequests("PVP", "PVPFightForOneKey") == 0, "arena used stamina without enough STA")

player.STA = 10
Bot.runArenaBatch("one-key test")
check(countRequests("PVP", "PVPFightForOneKey") == 1, "arena one-key batch was not requested")
check(not Bot.arenaBusy, "arena busy flag was not cleared after response")
check(#requests > oldRequestCount, "arena test did not make a request")

responses[key("Reward", "Rewars")] = { Status = 500, Value = {} }
responses[key("PlayerVIT", "GetInfo")] = { Status = 0, Value = { CanDraw = false } }
responses[key("VipWelfare", "GetVipWelfare")] = { Status = 0, Value = { CanDraw = false } }
responses[key("GuildReward", "Rewars")] = { Status = 0, Value = {} }
responses[key("Guild", "GetGuildInfo")] = {
    Status = 0,
    Value = {
        GuildInfo = { Id = 7, BuildNum = 30 },
        PlayerGuildInfo = { BuildReward = { 15, 30 } },
    },
}
responses[key("OnlineReward", "OnlineRewardInfo")] = {
    Status = 0,
    Value = { OnlineRewardInfo = { CooledTime = 2000, NeedReachedNum = 5 } },
}
Bot.runRewardSweep("failure continues test")
check(not Bot.rewardBusy, "reward sweep remained busy after a failed info request")
check(countRequests("OnlineReward", "OnlineRewardInfo") == 2,
    "reward sweep stopped after a failed source instead of continuing")
check(countRequests("OnlineReward", "DrawOnlineReward") == 1,
    "online reward was claimed before its cooldown completed")
check(countRequests("PlayerVIT", "ReceiveVIT") == 1,
    "free stamina was claimed when the server marked it unavailable")
check(countRequests("VipWelfare", "DrawVipWelfare") == 1,
    "VIP welfare was claimed when the server marked it unavailable")
check(countRequests("Guild", "BuildReward") == 1,
    "already claimed guild build milestone was claimed again")

VitConfig = { items = { [1] = { perUseNum = 5 } } }
player.VIT = 0
local requestsBeforeFreeAdventure = #requests
Bot.startAutoBattle()
check(#requests == requestsBeforeFreeAdventure,
    "normal adventure started without enough free stamina")
check(not Bot.battleBusy, "normal adventure remained busy after low-stamina guard")
check(countRequests("ShopGoods", "BuyGoods") == 0,
    "free adventure attempted to buy stamina")

responses[key("DailyTaskInfo", "GetDaliyTaskInfo")] = {
    Status = 0,
    Value = {
        TasksInfo = {
            { Id = 42, CanDrawCredit = true },
            { Id = 43, CanDrawCredit = false, Status = 0 },
        },
        RewardInfo = {
            { Status = 1, NeedCredit = 100 },
            { Status = 0, NeedCredit = 200 },
        },
    },
}
Bot.config.completeAll = true
local requestsBeforeExpClaims = #requests
Bot.runFreeExpClaims("no stamina EXP test")
check(not Bot.dailyBusy and not Bot.rewardBusy, "free EXP claim run did not finish")
check(countRequests("DailyTaskInfo", "GetCredit") == 1,
    "free EXP run did not claim earned daily task credit")
check(countRequests("DailyTaskInfo", "DrawReward") == 1,
    "free EXP run did not claim an earned daily EXP box")
check(countRequests("DailyTaskInfo", "OneKeyAllDone") == 0,
    "free EXP run attempted to complete unfinished tasks")
check(countRequests("Battle", "GetFightInfo") == 0 and #requests > requestsBeforeExpClaims,
    "free EXP claims unexpectedly started a battle")

responses[key("Auction", "GetInAuction")] = { Status = 0, Value = {} }
responses[key("Auction", "GetAuctionInfo")] = {
    Status = 0,
    Value = {
        AuctionEndTime = 2000,
        AuctionInfo = {
            {
                AuctionGoodsID = 6,
                PlayerName = "Rival",
                AuctionUseResouce = { { ResourcetypeSub = 0, Count = 300 } },
            },
        },
    },
}
Bot.setAuctionAutomation(true)
check(countRequests("Auction", "Auction") == 1, "auction bot did not bid on the selected stamina item")
local firstBid
for _, request in ipairs(requests) do
    if request.module == "Auction" and request.method == "Auction" then firstBid = request end
end
check(firstBid.args[1] == 6 and firstBid.args[2] == 250 and firstBid.args[3] == 80,
    string.format("auction bid args were %s, %s, %s",
        tostring(firstBid.args[1]), tostring(firstBid.args[2]), tostring(firstBid.args[3])))
check(Bot.config.auctionSpentDiamonds == 80,
    "auction bid did not reserve the requested diamond spend")

responses[key("Auction", "GetAuctionInfo")].Value.AuctionInfo[1] = {
    AuctionGoodsID = 6,
    PlayerName = "Tester",
    AuctionUseResouce = { { ResourcetypeSub = 0, Count = 330 } },
}
botNow = 1015
Bot.pollAuction()
check(countRequests("Auction", "Auction") == 1,
    "auction bot raised its own leading bid")

responses[key("Auction", "GetAuctionInfo")].Value.AuctionInfo[1] = {
    AuctionGoodsID = 6,
    PlayerName = "Rival",
    AuctionUseResouce = { { ResourcetypeSub = 0, Count = 360 } },
}
botNow = 1030
Bot.pollAuction()
check(countRequests("Auction", "Auction") == 2,
    "auction bot did not rebid after another player took the lead")
check(Bot.config.auctionSpentDiamonds == 220,
    "auction bot did not accumulate diamond reservations across bids")

Bot.config.auctionSpentDiamonds = 900
responses[key("Auction", "GetAuctionInfo")].Value.AuctionInfo[1] = {
    AuctionGoodsID = 6,
    PlayerName = "Rival",
    AuctionUseResouce = { { ResourcetypeSub = 0, Count = 420 } },
}
botNow = 1045
Bot.pollAuction()
check(countRequests("Auction", "Auction") == 3,
    "auction bot still enforced the removed diamond cap")
check(Bot.config.auctionSpentDiamonds == 1100,
    "auction bot did not track spending above the removed diamond cap")
responses[key("Auction", "GetAuctionInfo")].Value.AuctionInfo[2] = {
    AuctionGoodsID = 12,
    PlayerName = "Rival",
    AuctionUseResouce = { { ResourcetypeSub = 0, Count = 200 } },
}
botNow = 1060
Bot.pollAuction()
check(countRequests("Auction", "Auction") == 4,
    "auction bot did not bid on the selected activity item")
local activityBid
for _, request in ipairs(requests) do
    if request.module == "Auction" and request.method == "Auction"
        and request.args[1] == 12 then
        activityBid = request
    end
end
check(activityBid and activityBid.args[2] == 220 and activityBid.args[3] == 0,
    "activity bid did not use only the auction tokens needed")
check(countRequests("Auction", "Auction") == 4,
    "auction bot did not continue bidding without a diamond cap")
Bot.setAuctionAutomation(false)

responses[key("Auction", "GetAuctionInfo")].Value.AuctionEndTime = 3000
responses[key("Auction", "GetAuctionInfo")].Value.AuctionInfo = {
    { AuctionGoodsID = 6, PlayerName = "", AuctionUseResouce = {} },
    { AuctionGoodsID = 12, PlayerName = "", AuctionUseResouce = {} },
}
local requestsBeforeNewEvent = #requests
Bot.config.auctionFinalBuySeconds = 0
Bot.config.auctionSpentDiamonds = 900
Bot.config.auctionBudgetEndTime = 2000
botNow = 1075
Bot.setAuctionAutomation(true)
check(Bot.config.auctionBudgetEndTime == 3000 and Bot.config.auctionSpentDiamonds == 0,
    "auction budget did not reset for a new event")
check(countRequests("Auction", "Auction") == 6,
    "auction bot did not seed both selected items when a new event had no leader")
local seededVit, seededActivity
for index = requestsBeforeNewEvent + 1, #requests do
    local request = requests[index]
    if request.module == "Auction" and request.method == "Auction" then
        if request.args[1] == 6 then seededVit = request end
        if request.args[1] == 12 then seededActivity = request end
    end
end
check(seededVit and seededVit.args[2] == 30 and seededVit.args[3] == 0
    and seededActivity and seededActivity.args[2] == 20
    and seededActivity.args[3] == 0,
    "new-event seed bids did not use X1 for both selected items")
Bot.setAuctionAutomation(false)

Bot.config.auctionFinalBuySeconds = 0
check(Bot.setAuctionFinalBuyWindow("37")
    and Bot.config.auctionFinalBuySeconds == 37,
    "auction final-buy setting did not accept a user-entered threshold")
check(not Bot.setAuctionFinalBuyWindow("1.5")
    and Bot.config.auctionFinalBuySeconds == 37,
    "auction final-buy setting accepted a non-integer threshold")
check(not Bot.setAuctionFinalBuyWindow("-1")
    and Bot.config.auctionFinalBuySeconds == 37,
    "auction final-buy setting accepted a negative threshold")
check(Bot.setAuctionFinalBuyWindow("0")
    and Bot.config.auctionFinalBuySeconds == 0,
    "auction final-buy setting did not allow disabling automatic bids")
Bot.config.auctionBidMultiplier = 1
for multiplier = 2, 10 do
    Bot.cycleAuctionBidMultiplier()
    check(Bot.config.auctionBidMultiplier == multiplier,
        "auction multiplier control did not advance through X1-X10")
end
Bot.cycleAuctionBidMultiplier()
check(Bot.config.auctionBidMultiplier == 1,
    "auction multiplier control did not cycle from X10 back to X1")

Bot.config.auctionFinalBuySeconds = 37
Bot.config.auctionBidMultiplier = 10
Bot.config.auctionBudgetEndTime = 2000
Bot.config.auctionSpentDiamonds = 0
Bot.config.auctionLastVitBidPrice = 0
Bot.config.auctionLastStaBidPrice = 0
Bot.config.auctionPendingBidGoodsID = 0
Bot.config.auctionPendingBidPrice = 0
AuctionConfig.items[1].exchangePro = 5
responses[key("Auction", "GetAuctionInfo")] = {
    Status = 0,
    Value = {
        AuctionEndTime = 2000,
        AuctionInfo = {
            {
                AuctionGoodsID = 6,
                PlayerName = "Rival",
                AuctionUseResouce = {
                    { ResourcetypeSub = 0, Count = 10 },
                    { ResourcetypeSub = ResourcetypeSub.eDiamond, Count = 2 },
                },
            },
        },
    },
}
serverNow = 1960
botNow = 2460
local bidsBeforeFinalWindow = countRequests("Auction", "Auction")
Bot.setAuctionAutomation(true)
check(countRequests("Auction", "Auction") == bidsBeforeFinalWindow,
    "auction bot seeded before entering the configured final-buy window")
serverNow = 1963
botNow = 2463
Bot.pollAuction()
check(countRequests("Auction", "Auction") == bidsBeforeFinalWindow + 1,
    "auction bot did not place its X1 seed bid on entering the configured final-buy window")
local seedBid
for _, request in ipairs(requests) do
    if request.module == "Auction" and request.method == "Auction"
        and request.args[1] == 6 then
        seedBid = request
    end
end
check(seedBid and seedBid.args[2] == 50 and seedBid.args[3] == 0,
    "auction bot did not seed at X1 using the current price")
check(Bot.auctionCurrentPrices[6] == 20,
    "auction panel state did not retain the current price")
check(Bot.auctionNextPoll == botNow + 1,
    "auction bot did not schedule a one-second retry after its first late poll")

responses[key("Auction", "GetAuctionInfo")].Value.AuctionInfo[1].AuctionUseResouce = {
    { ResourcetypeSub = 0, Count = 20 },
    { ResourcetypeSub = ResourcetypeSub.eDiamond, Count = 8 },
}
Bot.pollAuction()
check(countRequests("Auction", "Auction") == bidsBeforeFinalWindow + 2,
    "auction bot did not compete after seeding inside the configured final-buy window")
local firstFinalBid
for _, request in ipairs(requests) do
    if request.module == "Auction" and request.method == "Auction" then
        firstFinalBid = request
    end
end
check(firstFinalBid and firstFinalBid.args[2] == 250 and firstFinalBid.args[3] == 22,
    "first X10 bid did not use the current price plus ten bid steps")
check(Bot.auctionNextPoll == botNow + 1,
    "auction bot did not keep polling once per second in the final window")
local infoCallsBeforeRapidRetry = countRequests("Auction", "GetAuctionInfo")
Bot.pollAuction()
check(countRequests("Auction", "GetAuctionInfo") == infoCallsBeforeRapidRetry + 1,
    "auction bot waited for the one-second poll interval inside the configured final window")
check(countRequests("Auction", "Auction") == bidsBeforeFinalWindow + 2,
    "auction bot duplicated a bid while still leading")
serverNow = 1964
botNow = 2464
responses[key("Auction", "GetAuctionInfo")].Value.AuctionInfo[1] = {
    AuctionGoodsID = 6,
    PlayerName = "Rival",
    AuctionUseResouce = { { ResourcetypeSub = 0, Count = 370 } },
}
responses[key("Auction", "Auction")] = { Status = -3444, Value = {} }
Bot.pollAuction()
check(countRequests("Auction", "Auction") == bidsBeforeFinalWindow + 3,
    "auction bot did not retry after its bid lost a price race")
check(Bot.config.autoAuction and Bot.auctionNextPoll == botNow
    and Bot.config.auctionSpentDiamonds == 22,
    "auction bot did not preserve automation and release the rejected bid reservation")
responses[key("Auction", "Auction")] = { Status = 0, Value = {} }
serverNow = 1965
botNow = 2465
Bot.pollAuction()
check(countRequests("Auction", "Auction") == bidsBeforeFinalWindow + 4,
    "auction bot did not raise its bid after refreshing the overtaken price")
local lastFinalBid
for _, request in ipairs(requests) do
    if request.module == "Auction" and request.method == "Auction" then
        lastFinalBid = request
    end
end
check(lastFinalBid and lastFinalBid.args[2] == 250 and lastFinalBid.args[3] == 84,
    "final X10 rebid did not use the increased current price")
check(Bot.config.auctionSpentDiamonds == 106,
    "auction bot did not reserve the higher follow-up bid cost")
local infoCallsAtFinalWindow = countRequests("Auction", "GetAuctionInfo")
serverNow = 2000
botNow = 2500
Bot.pollAuction()
check(countRequests("Auction", "GetAuctionInfo") == infoCallsAtFinalWindow + 1,
    "auction bot did not poll every second in the final seconds")
Bot.setAuctionAutomation(false)
AuctionConfig.items[1].exchangePro = 1
Bot.config.auctionBidMultiplier = 3

responses[key("Auction", "GetAuctionInfo")] = {
    Status = 0,
    Value = {
        AuctionEndTime = 4000,
        AuctionInfo = {
            {
                AuctionGoodsID = 6,
                PlayerName = "Rival",
                AuctionUseResouce = { { ResourcetypeSub = 0, Count = 300 } },
            },
        },
    },
}
serverNow = 3000
botNow = 2600
local bidsBeforeDisplayOnly = countRequests("Auction", "Auction")
local playerGuildID = player.GuildId
player.GuildId = nil
responses[key("Auction", "GetInAuction")] = { Status = 500, Value = {} }
Bot.auctionDisplayOnly = true
Bot.auctionNextPoll = 0
Bot.pollAuction()
check(Bot.auctionCurrentPrices[6] == 300,
    "display-only auction panel did not fetch the current price")
check(countRequests("Auction", "Auction") == bidsBeforeDisplayOnly,
    "display-only auction panel sent a bid")
check(Bot.auctionCurrentLeaders[6].PlayerName == "Rival",
    "auction panel did not retain the current buyer")
check(Bot.auctionPreviewCosts[6]
    and Bot.auctionPreviewCosts[6].diamondCost == 140
    and Bot.auctionPreviewCosts[6].tokenBid == 250,
    "auction panel did not calculate the estimated diamond and token costs")
local previousTolua, previousCC = tolua, cc
tolua = { isnull = function() return false end }
cc = { c3b = function(r, g, b) return { r, g, b } end }
local function testLabel()
    return {
        setString = function(self, value) self.value = value end,
        setColor = function(self, value) self.color = value end,
    }
end
Bot.auctionVitPriceLabel = testLabel()
Bot.auctionVitBuyerLabel = testLabel()
Bot.updateAuctionPanel()
check(Bot.auctionVitPriceLabel.value:find("140 KC", 1, true) ~= nil,
    "auction panel did not show the estimated diamond cost before bidding")
check(Bot.auctionVitBuyerLabel.value == "CẢNH BÁO: Bị dẫn bởi Rival",
    "auction panel did not warn when another player leads")
Bot.auctionCurrentLeaders[6] = { PlayerName = "Tester", PlayerId = 123 }
Bot.updateAuctionPanel()
check(Bot.auctionVitBuyerLabel.value == "Người mua: Tester (bạn đang dẫn)",
    "auction panel did not display the current player's name as the leader")
Bot.auctionVitPriceLabel = nil
Bot.auctionVitBuyerLabel = nil
tolua, cc = previousTolua, previousCC
player.GuildId = playerGuildID
responses[key("Auction", "GetInAuction")] = { Status = 0, Value = {} }
local bidsBeforeManual = countRequests("Auction", "Auction")
Bot.requestAuctionImmediateBid(6)
check(countRequests("Auction", "Auction") == bidsBeforeManual + 1,
    "manual immediate bid did not send exactly one bid")
local manualBid
for _, request in ipairs(requests) do
    if request.module == "Auction" and request.method == "Auction"
        and request.args[1] == 6 then
        manualBid = request
    end
end
check(manualBid and manualBid.args[2] == 250 and manualBid.args[3] == 140,
    "manual X3 bid did not add three game bid steps to the same item")
check(Bot.auctionManualBidGoodsID == nil,
    "manual immediate bid did not clear its one-shot request")
botNow = 2603
Bot.pollAuction()
check(countRequests("Auction", "Auction") == bidsBeforeManual + 1,
    "manual immediate bid repeated on a later price poll")
Bot.closeAuctionPanel()


local originalResources = ResourcetypeSub
ResourcetypeSub = { eDiamond = 2, eHeroDebris = 1501 }
VitConfig = { items = { [1] = { perUseNum = 5 } } }
BattleConfig = { items = { [1] = { conFightUseResource = "1605,16050011,1" } } }
GoodsModel = {
    items = {
        [15010001] = { ID = 15010001, typeID = 1501, quality = 13 },
    },
}
BattleNodeDropRelation = {
    items = {
        { nodeModelID = 1211, typeID = 1501, modelID = 15010001 },
        { nodeModelID = 1112, typeID = 1501, modelID = 15010001 },
        { nodeModelID = 1111, typeID = 1501, modelID = 15010001 },
        { nodeModelID = 1113, typeID = 1501, modelID = 15010001 },
    },
}
BattleNodeModel = {
    items = {
        [1111] = { chapterModelID = 11, starCount = 3, fightNumMax = 1 },
        [1112] = { chapterModelID = 11, starCount = 3, fightNumMax = 1 },
        [1113] = { chapterModelID = 11, starCount = 3, fightNumMax = 5 },
        [1211] = { chapterModelID = 12, starCount = 3, fightNumMax = 10 },
    },
}
fragmentSweepCache = {
    chapters = {
        { ChapterModelId = 12 },
        { ChapterModelId = 11 },
    },
    nodes = {
        [11] = {
            { NodeModelId = 1113, StarCount = 2, FightCount = 0 },
            { NodeModelId = 1112, StarCount = 3, FightCount = 0 },
            { NodeModelId = 1111, StarCount = 3, FightCount = 0 },
        },
        [12] = {
            { NodeModelId = 1211, StarCount = 3, FightCount = 0 },
        },
    },
    readChapterList = function(self) return self.chapters end,
    readBattleNodes = function(self, chapterId) return true, self.nodes[chapterId] end,
    udpateNodeFightCount = function(self, nodeId, count)
        for _, nodes in pairs(self.nodes) do
            for _, node in ipairs(nodes) do
                if node.NodeModelId == nodeId then node.FightCount = count end
            end
        end
    end,
}
ModuleSub = { eBattleForTen = 2204 }
BattleType = { eNormal = 1 }
game = { replaceScene = function() end }
local originalSweepCC = cc
local sweepNotifications = {}
local sweepScene = {
    addChild = function(_, message) sweepNotifications[#sweepNotifications + 1] = message end,
}
cc = {
    Director = {
        getInstance = function()
            return { getRunningScene = function() return sweepScene end }
        end,
    },
}
fragmentTickets = 3
fragmentSweepRequests = {}
player.VIT = 15
Bot.startFragmentSweep()
check(#fragmentSweepRequests == 3, "fragment sweep did not consume only available stamina and tickets")
check(fragmentSweepRequests[1][2] == 1111
    and fragmentSweepRequests[2][2] == 1112
    and fragmentSweepRequests[3][2] == 1211,
    "fragment sweep did not order eligible stages from low to high")
check(fragmentSweepRequests[1][5] == 2
    and fragmentSweepRequests[2][5] == 2
    and fragmentSweepRequests[3][5] == 2,
    "fragment sweep did not use ticket-only consumption")
check(player.VIT == 0 and fragmentTickets == 0 and not Bot.fragmentSweepBusy,
    "fragment sweep did not stop when stamina ran out")
check(#sweepNotifications == 1
    and sweepNotifications[1].params.title == "Quét mảnh hoàn tất",
    "fragment sweep did not show exactly one completion notification")
check(countRequests("Battle", "ConFight") >= 3
    and countRequests("Battle", "ResetFightCount") == 0,
    "fragment sweep unexpectedly reset attempts or failed to issue sweeps")
local sweepsBeforeNoTickets = countRequests("Battle", "ConFight")
fragmentTickets = 0
player.VIT = 15
Bot.startFragmentSweep()
check(countRequests("Battle", "ConFight") == sweepsBeforeNoTickets and not Bot.fragmentSweepBusy,
    "fragment sweep tried to continue without tickets")
check(#sweepNotifications == 1, "empty sweep showed a misleading completion notification")
cc = originalSweepCC
ResourcetypeSub = originalResources

local originalNormalSweepCC = cc
local originalNormalSweepResources = ResourcetypeSub
local originalNormalSweepVIT = player.VIT
local originalNormalSweepLevel = player.Lv
local originalNormalSweepEXP = player.EXP
local originalNormalSweepTickets = fragmentTickets
local originalNormalSweepResponse = responses[key("Battle", "ConFight")]
local originalPlayerLvRelation = PlayerLvRelation
local normalSweepSceneMessages = {}
local normalSweepScene = {
    addChild = function(_, message) normalSweepSceneMessages[#normalSweepSceneMessages + 1] = message end,
}
cc = {
    Director = {
        getInstance = function()
            return { getRunningScene = function() return normalSweepScene end }
        end,
    },
}
ResourcetypeSub = { eDiamond = 2, eHeroDebris = 1501, eEXP = 1001 }
PlayerLvRelation = {
    items = {
        [1] = { EXPTotal = 0 },
        [2] = { EXPTotal = 5 },
        [3] = { EXPTotal = 25 },
        [4] = { EXPTotal = 55 },
    },
}
player.VIT = 10
player.Lv = 1
player.EXP = 0
fragmentTickets = 5
responses[key("Battle", "ConFight")] = {
    Status = 0,
    Value = {
        BaseGetGameResourceList = {
            { PlayerAttr = { { ResourceTypeSub = ResourcetypeSub.eEXP, Num = 100 } } },
        },
    },
}
for _, nodes in pairs(fragmentSweepCache.nodes) do
    for _, node in ipairs(nodes) do node.FightCount = 0 end
end
local normalSweepsBefore = countRequests("Battle", "ConFight")
local normalSweepRequestIndex = #requests + 1
Bot.startNormalSweep()
check(countRequests("Battle", "ConFight") == normalSweepsBefore + 2,
    "normal sweep did not stop before requesting a stage without enough stamina: "
        .. tostring(countRequests("Battle", "ConFight") - normalSweepsBefore)
        .. " requests; " .. tostring(logs[#logs]))
check(requests[normalSweepRequestIndex].args[2] == 1111
    and requests[normalSweepRequestIndex].args[5] == 2
    and requests[normalSweepRequestIndex + 1].args[2] == 1112
    and requests[normalSweepRequestIndex + 1].args[5] == 2,
    "normal sweep did not order eligible stages from low to high")
check(#normalSweepSceneMessages == 1
    and normalSweepSceneMessages[1].params.title == "Quét ải thường hoàn tất"
    and normalSweepSceneMessages[1].params.content:find("EXP nhận: +200", 1, true) ~= nil
    and normalSweepSceneMessages[1].params.content:find("Lv1 (0/5 EXP)", 1, true) ~= nil
    and normalSweepSceneMessages[1].params.content:find("Lv4 (tối đa)", 1, true) ~= nil,
    "normal sweep summary did not report server EXP and level progress")

local requestsBeforeNoStamina = countRequests("Battle", "ConFight")
player.VIT = 0
Bot.startNormalSweep()
check(countRequests("Battle", "ConFight") == requestsBeforeNoStamina,
    "normal sweep sent a request with less than one stage's stamina")
check(#normalSweepSceneMessages == 2
    and normalSweepSceneMessages[2].params.content:find("hết thể lực", 1, true) ~= nil
    and normalSweepSceneMessages[2].params.content:find("Thể lực: 0 → 0", 1, true) ~= nil,
    "empty-stamina sweep did not show a completion summary")
cc = originalNormalSweepCC
ResourcetypeSub = originalNormalSweepResources
player.VIT = originalNormalSweepVIT
player.Lv = originalNormalSweepLevel
player.EXP = originalNormalSweepEXP
fragmentTickets = originalNormalSweepTickets
responses[key("Battle", "ConFight")] = originalNormalSweepResponse
PlayerLvRelation = originalPlayerLvRelation

local originalXzyyHttpRequest = HttpRequest
local originalXzyyDelay = Bot.delay
local originalXzyyChallenge = Bot.xzyyChallenge
local originalModuleSub = ModuleSub
local originalXzyyState = Bot.xzyyState
local originalModulePlayerIsOpen = NetworkResData.modulePlayerIsOpen
local oneKeyRequests, challengeRequests = 0, 0
local xzyyInfo = {
    Info = { MaxThreeFloor = 11 },
    NodeInfo = { { Id = 1101, StarCount = 0 } },
}
ModuleSub = { ePracticeOneKeyBDD = 1 }
Bot.delay = function(_, callback) end
HttpRequest = function(module, method, args, callback)
    if module == "BddInfo" and method == "Info" then
        callback({ Status = 0, Value = xzyyInfo })
    elseif module == "BddInfo" and method == "OneKeyMax" then
        oneKeyRequests = oneKeyRequests + 1
        callback({
            Status = 0,
            Value = {
                Info = { MaxThreeFloor = 20 },
                NodeInfo = { { Id = 1201, StarCount = 3 } },
            },
        })
    end
end
Bot.xzyyChallenge = function()
    challengeRequests = challengeRequests + 1
end
Bot.xzyyAuto = true
Bot.xzyyBusy = false
NetworkResData.modulePlayerIsOpen = function() return true end
Bot.xzyyStep()
check(oneKeyRequests == 1 and challengeRequests == 0,
    "eligible Mộ Thần Binh run did not use OneKeyMax to bypass battles")

xzyyInfo.Info.MaxThreeFloor = 10
Bot.xzyyBusy = false
Bot.xzyyStep()
check(oneKeyRequests == 1 and challengeRequests == 1,
    "Mộ Thần Binh used OneKeyMax before the current tower was eligible")

HttpRequest = originalXzyyHttpRequest
Bot.delay = originalXzyyDelay
Bot.xzyyChallenge = originalXzyyChallenge
ModuleSub = originalModuleSub
NetworkResData.modulePlayerIsOpen = originalModulePlayerIsOpen
Bot.xzyyState = originalXzyyState
Bot.xzyyAuto = false
Bot.xzyyBusy = false

end

local ok, err = xpcall(runTestSuite, function(message)
    return debug.traceback(tostring(message), 2)
end)
if not ok then
    io.stderr:write(err .. "\n")
    os.exit(1)
end
print("bot_runtime_test: all assertions passed")
