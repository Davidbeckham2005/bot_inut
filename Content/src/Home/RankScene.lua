--[[
    文件名: RankScene.lua
    描述：Bảng Xếp Hạng đa chuyên mục (Giao diện Gỗ - Giấy Cuộn cổ điển chuẩn InuYasha, 100% sprite & hiệu ứng gốc, chữ to sắc nét, 10 bảng 1 chạm, dropdown chọn server thật)
--]]

local RankType = {
    eFAPRank         = 1,  -- Chiến Lực
    eLvRank          = 2,  -- Cấp Độ
    eCrossServerRank = 3,  -- PvP Liên Server
    eGeneralsRank    = 4,  -- Tướng Mạnh Nhất
    eRedBag          = 5,  -- Lì Xì
    eCultivateRank   = 6,  -- Bồi Dưỡng
    eTowerRank       = 7,  -- Leo Tháp
    eStarRank        = 8,  -- Tổng Sao Ải
    eGuildRank       = 9,  -- Công Hội
    ePraiseRank      = 10, -- Nhân Khí (Lượt Thích)
}

local ScopeType = {
    eServer  = "server",
    eCross   = "cross",
    eFriends = "friends",
}

local CATEGORY_DEFS = {
    {
        id    = "power",
        title = "SỨC MẠNH",
        items = {
            { tag = RankType.eFAPRank,       text = "Chiến Lực",   colTitle = "CHIẾN LỰC" },
            { tag = RankType.eLvRank,        text = "Cấp Độ",      colTitle = "CẤP ĐỘ" },
            { tag = RankType.eGeneralsRank,  text = "Tướng Mạnh",  colTitle = "LỰC TƯỚNG" },
            { tag = RankType.eCultivateRank, text = "Bồi Dưỡng",   colTitle = "BỒI DƯỠNG" },
        },
    },
    {
        id    = "conquest",
        title = "CHINH PHỤC",
        items = {
            { tag = RankType.eTowerRank,       text = "Leo Tháp",    colTitle = "TẦNG THÁP" },
            { tag = RankType.eStarRank,        text = "Sao Ải",      colTitle = "TỔNG SAO" },
            { tag = RankType.eCrossServerRank, text = "PvP Liên SV", colTitle = "ĐIỂM PVP", forceCross = true },
        },
    },
    {
        id    = "community",
        title = "CỘNG ĐỒNG",
        items = {
            { tag = RankType.eGuildRank,  text = "Công Hội", colTitle = "LỰC BANG" },
            { tag = RankType.ePraiseRank, text = "Nhân Khí", colTitle = "LƯỢT THÍCH" },
            { tag = RankType.eRedBag,     text = "Lì Xì",    colTitle = "LÌ XÌ" },
        },
    },
}

local BOARD_META = {}
for _, cat in ipairs(CATEGORY_DEFS) do
    for _, item in ipairs(cat.items) do
        BOARD_META[item.tag] = {
            catId      = cat.id,
            text       = item.text,
            colTitle   = item.colTitle,
            forceCross = item.forceCross,
        }
    end
end

-- Tông sắc giấy cuộn ấm cổ điển cho Top 1 / 2 / 3 và các hàng thường
local ROW_TINT_COLORS = {
    [1] = cc.c3b(255, 224, 130), -- Vàng kim Top 1
    [2] = cc.c3b(232, 220, 248), -- Bạc ánh tím Top 2
    [3] = cc.c3b(248, 212, 178), -- Đồng ấm Top 3
}

local RANK_TOP_COLORS = {
    [1] = cc.c3b(255, 236, 120), -- Vàng sáng Top 1
    [2] = cc.c3b(226, 240, 255), -- Bạc sáng Top 2
    [3] = cc.c3b(255, 206, 146), -- Đồng sáng Top 3
}

local SERVER_BADGE_TEXT_COLORS = {
    [1] = cc.c3b(255, 224, 108),
    [2] = cc.c3b(122, 234, 255),
    [3] = cc.c3b(144, 255, 178),
    [4] = cc.c3b(255, 184, 230),
}

local function fmtBig(val)
    local n = tonumber(val) or 0
    if type(NumberToBigUnit) == "function" then
        return NumberToBigUnit(n)
    end
    return tostring(math.floor(n))
end

local function fmtNum(val)
    local n = tonumber(val) or 0
    if type(string.formatNumberThousands) == "function" then
        return string.formatNumberThousands(math.floor(n))
    end
    return tostring(math.floor(n))
end

local function truncateText(str, maxBytes)
    local s = tostring(str or "")
    if #s <= maxBytes then return s end
    local cut = maxBytes - 3
    if cut < 1 then return "..." end
    while cut > 1 do
        local b = string.byte(s, cut + 1)
        if not b or b < 128 or b >= 192 then
            break
        end
        cut = cut - 1
    end
    return string.sub(s, 1, cut) .. "..."
end

local function getHeroDisplayName(modelId)
    local mid = tonumber(modelId) or 0
    if mid > 0 and HeroModel and HeroModel.items and HeroModel.items[mid] then
        return tostring(HeroModel.items[mid].name or "")
    end
    return ""
end

local function resolveHeroFigureName(headId, fashionId)
    local mid = tonumber(headId) or 12010001
    local heroModel = (HeroModel and HeroModel.items and HeroModel.items[mid])
        or (HeroModel and HeroModel.items and HeroModel.items[12010001])
    local figName = heroModel and heroModel.largePic or "hero_quanyecha"
    local fid = tonumber(fashionId) or 0
    if fid > 0 and heroModel and heroModel.specialType == 255 and FashionModel and FashionModel.items then
        local fm = FashionModel.items[fid]
        if fm and fm.actionPic and fm.actionPic ~= "" then
            figName = fm.actionPic
        end
    end
    return figName
end

-- Tạo ảnh đại diện bằng CardNode gốc của game
local function createNativeHeroCard(headId, fashionId, scaleVal)
    local mid = tonumber(headId) or 12010001
    if HeroModel and HeroModel.items and not HeroModel.items[mid] then
        mid = 12010001
    end
    local card = require("Common.CardNode").new({
        isBigCard      = false,
        isTouchEnabled = false,
    })
    local fid = tonumber(fashionId) or 0
    card:setHero(
        { HeroModelId = mid },
        { CardShowAttr.eBorder },
        false,
        nil,
        fid > 0 and fid or nil
    )
    card:setScale(scaleVal or 0.56)
    return card
end

-- Tạo Scale9 sprite gốc của game khớp kích thước mong muốn
local function createSizedSprite(imgName, size)
    local sp = ui.newScale9Sprite(imgName)
    if sp.setPreferredSize then
        sp:setPreferredSize(size)
    else
        sp:setContentSize(size)
    end
    return sp
end

local function safeNewEffect(params)
    if not ui or type(ui.newEffect) ~= "function" then return nil end
    local ok, eff = pcall(ui.newEffect, params)
    if ok then return eff end
    return nil
end

local function bindTapLayout(layout, onTap, swallow)
    layout:setTouchEnabled(true)
    layout:setSwallowTouches(swallow == true)
    layout:addTouchEventListener(function(sender, ev)
        if ev == ccui.TouchEventType.ended then
            local b = sender:getTouchBeganPosition()
            local e = sender:getTouchEndPosition()
            if math.abs(e.x - b.x) < 18 and math.abs(e.y - b.y) < 18 then
                if onTap then onTap() end
            end
        end
    end)
end

local RankScene = class("RankScene", function(params)
    return ui.newScene("RankScene")
end)

function RankScene:ctor(params)
    self.mRankType = RankType.eFAPRank
    self.mScope = ScopeType.eServer
    self.mSelectIndex = 1
    self.mCache = {}
    self.mRowNodes = {}
    self.mSidebarButtons = {}
    self.mServerDropdownNode = nil

    local srvInfo = NetworkResData and NetworkResData.getServerInfo and NetworkResData:getServerInfo()
    local initSid = tonumber(srvInfo and (srvInfo.ServerID or srvInfo.ServerId)) or 1
    local initSName = (srvInfo and srvInfo.ServerName) or ("S" .. tostring(initSid))
    self.mMyServerId = initSid
    self.mActiveServerId = initSid
    self.mServerList = {
        { ServerID = initSid, ServerName = initSName, ShortName = "S" .. tostring(initSid) },
    }
    self.mServerMeta = {
        ServerName = initSName,
        ServerShort = "S" .. tostring(initSid),
    }

    self:createBgAndHeader()
    self:createLeftSidebar()
    self:createCenterTable()
    self:createRightShowcase()

    self:refreshSidebarSelection()
    self:switchTab(RankType.eFAPRank)
end

function RankScene:cacheKey(rankType, scope, serverId)
    local sc = scope or self.mScope
    if rankType == RankType.eCrossServerRank and sc == ScopeType.eServer then
        sc = ScopeType.eCross
    end
    local sidKey = (sc == ScopeType.eServer) and tostring(serverId or self.mActiveServerId or self.mMyServerId or 1) or "0"
    return string.format("%d:%s:%s", tonumber(rankType) or 1, tostring(sc), sidKey)
end

function RankScene:getCurrentPayload()
    return self.mCache[self:cacheKey(self.mRankType, self.mScope, self.mActiveServerId)]
end

function RankScene:getCurrentList()
    local payload = self:getCurrentPayload()
    return (payload and payload.RankList) or {}
end

function RankScene:getShortServerTag(row)
    if not row then return "S1" end
    local sShort = tostring(row.ServerShort or "")
    if sShort == "" then
        local sid = tonumber(row.ServerId) or 0
        if sid > 0 then
            sShort = "S" .. tostring(sid)
        else
            local sName = tostring(row.ServerName or row.Zone or "")
            sShort = sName:match("^(S%d+)") or self.mServerMeta.ServerShort or "S1"
        end
    end
    return sShort
end

function RankScene:getServerIdOfRow(row)
    if not row then return 1 end
    local sid = tonumber(row.ServerId) or 0
    if sid > 0 then return sid end
    local tag = self:getShortServerTag(row)
    return tonumber(tag:match("^S(%d+)")) or 1
end

function RankScene:formatRowSubtitle(row)
    if not row then return "" end
    if row.IsGuildRow == 1 or self.mRankType == RankType.eGuildRank then
        local leader = tostring(row.LeaderName or "Hội Trưởng")
        local gLv = tonumber(row.GuildLv or row.Lv) or 1
        local mem = tonumber(row.MemberCount) or 1
        return truncateText(string.format("Cấp %d  |  %d TV  |  HT: %s", gLv, mem, leader), 38)
    end
    local parts = {}
    table.insert(parts, "Lv." .. fmtNum(row.Lv or row.LV or 1))
    local vipVal = tonumber(row.Vip or row.VIP) or 0
    if vipVal > 0 then
        table.insert(parts, "VIP " .. tostring(vipVal))
    end
    if self.mRankType == RankType.eGeneralsRank then
        local hName = getHeroDisplayName(row.TopHeroModelId or row.HeadImageId)
        if hName ~= "" then
            table.insert(parts, hName)
        end
    else
        local guild = tostring(row.Guild or row.GuildName or "")
        if guild ~= "" and guild ~= "0" then
            table.insert(parts, "Bang: " .. guild)
        else
            table.insert(parts, self:getShortServerTag(row))
        end
    end
    return truncateText(table.concat(parts, " | "), 42)
end

function RankScene:formatMetricShort(row)
    if not row then return "0" end
    local rType = self.mRankType
    if rType == RankType.eFAPRank then
        return fmtBig(row.FAP or 0)
    elseif rType == RankType.eLvRank then
        return "Lv." .. fmtNum(row.Lv or row.LV or 1)
    elseif rType == RankType.eGeneralsRank then
        return fmtBig(row.TopHeroFAP or row.FAP or 0)
    elseif rType == RankType.eCultivateRank then
        return fmtNum(row.CultivateScore or 0)
    elseif rType == RankType.eTowerRank then
        return "Tầng " .. fmtNum(row.TowerCount or 0)
    elseif rType == RankType.eStarRank then
        return fmtNum(row.StarCount or 0) .. " sao"
    elseif rType == RankType.eGuildRank then
        return fmtBig(row.FAP or 0)
    elseif rType == RankType.ePraiseRank then
        return fmtNum(row.PraiseNum or 0) .. " thích"
    elseif rType == RankType.eCrossServerRank then
        return fmtNum(row.Rate or row.Score or 0)
    elseif rType == RankType.eRedBag then
        return fmtNum(row.TotalFund or 0)
    end
    return fmtBig(row.FAP or 0)
end

function RankScene:formatShowcaseStats(row)
    if not row then return "", "" end
    local rType = self.mRankType
    if rType == RankType.eGuildRank or row.IsGuildRow == 1 then
        local line1 = string.format("Tổng Lực: %s", fmtBig(row.FAP or 0))
        local line2 = string.format("Cấp %d | %d TV | HT: %s",
            tonumber(row.GuildLv or row.Lv) or 1,
            tonumber(row.MemberCount) or 1,
            truncateText(row.LeaderName or "HT", 12))
        return line1, line2
    elseif rType == RankType.eGeneralsRank then
        local hName = getHeroDisplayName(row.TopHeroModelId or row.HeadImageId)
        local line1 = string.format("Tướng: %s", truncateText(hName ~= "" and hName or "Thần Tướng", 16))
        local line2 = string.format("Lực Tướng: %s | Tổng: %s", fmtBig(row.TopHeroFAP or 0), fmtBig(row.FAP or 0))
        return line1, line2
    elseif rType == RankType.eCultivateRank then
        local line1 = string.format("Bồi Dưỡng: %s", fmtNum(row.CultivateScore or 0))
        local line2 = string.format("ĐP +%d | CS %d | YH %d",
            tonumber(row.TotalStep) or 0,
            tonumber(row.TotalReborn) or 0,
            tonumber(row.TotalDemonLv) or 0)
        return line1, line2
    elseif rType == RankType.eTowerRank then
        local line1 = string.format("Leo Tháp: Tầng %s", fmtNum(row.TowerCount or 0))
        local line2 = string.format("Uy Vọng: %s | Lực: %s", fmtNum(row.UnchartedPrestige or 0), fmtBig(row.FAP or 0))
        return line1, line2
    elseif rType == RankType.eStarRank then
        local line1 = string.format("Tổng Sao: %s sao", fmtNum(row.StarCount or 0))
        local line2 = string.format("Lv.%s | Lực: %s", fmtNum(row.Lv or 1), fmtBig(row.FAP or 0))
        return line1, line2
    elseif rType == RankType.eCrossServerRank then
        local line1 = string.format("Điểm PvP: %s", fmtNum(row.Rate or row.Score or 0))
        local line2 = string.format("Thắng: %d%% | Lực: %s", tonumber(row.WinRate) or 50, fmtBig(row.FAP or 0))
        return line1, line2
    elseif rType == RankType.ePraiseRank then
        local line1 = string.format("Nhân Khí: %s thích", fmtNum(row.PraiseNum or 0))
        local line2 = string.format("Lv.%s | Lực: %s", fmtNum(row.Lv or 1), fmtBig(row.FAP or 0))
        return line1, line2
    elseif rType == RankType.eRedBag then
        local line1 = string.format("Tổng Lì Xì: %s", fmtNum(row.TotalFund or 0))
        local line2 = string.format("Lv.%s | Lực: %s", fmtNum(row.Lv or 1), fmtBig(row.FAP or 0))
        return line1, line2
    elseif rType == RankType.eLvRank then
        local line1 = string.format("Cấp Độ: Lv.%s", fmtNum(row.Lv or 1))
        local line2 = string.format("Lực: %s | Thích: %s", fmtBig(row.FAP or 0), fmtNum(row.PraiseNum or 0))
        return line1, line2
    end
    local line1 = string.format("Chiến Lực: %s", fmtBig(row.FAP or 0))
    local line2 = string.format("Lv.%s | Nhân Khí: %s", fmtNum(row.Lv or 1), fmtNum(row.PraiseNum or 0))
    return line1, line2
end

-- =========================================================================
-- NỀN ĐẠO QUÁN GỐC (phb_7.jpg) & THANH TIÊU ĐỀ MỰC CỔ ĐIỂN (phb_6.png)
-- =========================================================================
function RankScene:createBgAndHeader()
    local nodeRoot = require("Common.CommonBgLayer").new({
        bgSprite      = "phb_7.jpg",
        closeBtnImage = "c_15.png",
        bgSize        = cc.size(1136, 640),
        returnAction  = function()
            game.replaceRootScene(require("Home.HomeScene").new(), "CCtransitionCrossFade", 0.3)
        end,
    })
    self:addChild(nodeRoot)
    self.mNodeRoot = nodeRoot.mBgSprite
    if nodeRoot.mCloseButton and not tolua.isnull(nodeRoot.mCloseButton) then
        nodeRoot.mCloseButton:setVisible(false)
    end
    if nodeRoot.mCloseBtn and not tolua.isnull(nodeRoot.mCloseBtn) then
        nodeRoot.mCloseBtn:setVisible(false)
    end

    -- Dải nền mực đậm gốc của BXH (phb_6.png) + viền vàng c_19.png
    local topStrip = ui.newSprite("phb_6.png")
    local tsSize = topStrip:getContentSize()
    if tsSize and tsSize.width > 0 and tsSize.height > 0 then
        topStrip:setScaleX(1136 / tsSize.width)
        topStrip:setScaleY(64 / tsSize.height)
    end
    topStrip:setPosition(cc.p(568, 610))
    self.mNodeRoot:addChild(topStrip, 6)

    local topDiv = createSizedSprite("c_19.png", cc.size(1136, 4))
    topDiv:setPosition(cc.p(568, 578))
    self.mNodeRoot:addChild(topDiv, 7)

    -- Avatar & thông tin cá nhân góc trái (chữ to, rõ)
    local pInfo = NetworkResData and NetworkResData.getPlayerInfo and NetworkResData:getPlayerInfo()
    local myHead = tonumber(pInfo and pInfo.HeadImageId) or 12010001
    local myFashion = tonumber(pInfo and pInfo.FashionModelId) or 0
    local myName = tostring((pInfo and (pInfo.PlayerName or pInfo.Name)) or "Hiệp Khách")
    local myLv = tonumber(pInfo and pInfo.Lv) or 1
    local myFap = tonumber(pInfo and pInfo.FAP) or 0

    local miniCard = createNativeHeroCard(myHead, myFashion, 0.48)
    miniCard:setPosition(cc.p(40, 610))
    self.mNodeRoot:addChild(miniCard, 8)

    self.mHeaderNameLab = ui.newLabel({
        text        = string.format("%s  |  Lv.%s", truncateText(myName, 20), fmtNum(myLv)),
        font        = _FONT_PANGWA,
        size        = 20,
        color       = cc.c3b(255, 236, 130),
        needOutLine = true,
    })
    self.mHeaderNameLab:setAnchorPoint(cc.p(0, 0.5))
    self.mHeaderNameLab:setPosition(cc.p(74, 622))
    self.mNodeRoot:addChild(self.mHeaderNameLab, 8)

    self.mHeaderFapLab = ui.newLabel({
        text        = string.format("Chiến Lực: %s  |  %s", fmtBig(myFap), self.mServerMeta.ServerName or "S1"),
        font        = _FONT_PANGWA,
        size        = 16,
        color       = cc.c3b(246, 234, 200),
        needOutLine = true,
    })
    self.mHeaderFapLab:setAnchorPoint(cc.p(0, 0.5))
    self.mHeaderFapLab:setPosition(cc.p(74, 597))
    self.mNodeRoot:addChild(self.mHeaderFapLab, 8)

    -- Cúp vàng gốc + tiêu đề BẢNG XẾP HẠNG sắc nét
    local trophySp = ui.newSprite("syzb_18.png")
    trophySp:setScale(0.48)
    trophySp:setPosition(cc.p(810, 610))
    self.mNodeRoot:addChild(trophySp, 8)

    local titleLab = ui.newLabel({
        text        = "BẢNG XẾP HẠNG",
        font        = _FONT_PANGWA,
        size        = 26,
        color       = cc.c3b(255, 232, 118),
        needOutLine = true,
    })
    titleLab:setAnchorPoint(cc.p(0, 0.5))
    titleLab:setPosition(cc.p(838, 610))
    self.mNodeRoot:addChild(titleLab, 8)

    -- Nút đóng đỏ gốc rõ nét, nằm gọn trong khung
    local closeBtn = ui.newButton({
        normalImage = "c_15.png",
        position    = cc.p(1096, 610),
        clickAction = function()
            game.replaceRootScene(require("Home.HomeScene").new(), "CCtransitionCrossFade", 0.3)
        end,
    })
    closeBtn:setScale(0.58)
    self.mNodeRoot:addChild(closeBtn, 20)
end

-- =========================================================================
-- CỘT 1: BẢNG GỖ - GIẤY CUỘN CỔ ĐIỂN (c_42.png) & 10 NÚT NỔI KHỐI 1 CHẠM
-- =========================================================================
function RankScene:createLeftSidebar()
    local sideX, sideY = 12, 12
    local sideW, sideH = 188, 558

    local sideFrame = ccui.Layout:create()
    sideFrame:setContentSize(cc.size(sideW, sideH))
    sideFrame:setPosition(cc.p(sideX, sideY))
    self.mNodeRoot:addChild(sideFrame, 6)
    self.mSideFrame = sideFrame

    local sideBg = createSizedSprite("c_42.png", cc.size(sideW, sideH))
    sideBg:setPosition(cc.p(sideW / 2, sideH / 2))
    sideFrame:addChild(sideBg, 1)

    self.mSidebarButtons = {}
    local curY = sideH - 11

    for catIdx, cat in ipairs(CATEGORY_DEFS) do
        if catIdx > 1 then
            curY = curY - 5
        end

        -- Dải tiêu đề nhóm nâu đậm nổi bật (c_63.png)
        local hdrH = 24
        local hdrW = sideW - 20
        curY = curY - hdrH

        local hdrBg = createSizedSprite("c_63.png", cc.size(hdrW, hdrH))
        hdrBg:setPosition(cc.p(sideW / 2, curY + hdrH / 2))
        hdrBg:setOpacity(232)
        sideFrame:addChild(hdrBg, 3)

        local hdrLab = ui.newLabel({
            text        = cat.title,
            font        = _FONT_PANGWA,
            size        = 15,
            color       = cc.c3b(255, 228, 120),
            needOutLine = true,
        })
        hdrLab:setPosition(cc.p(sideW / 2, curY + hdrH / 2))
        sideFrame:addChild(hdrLab, 4)

        curY = curY - 3

        for _, item in ipairs(cat.items) do
            local btnH = 42
            local btnW = sideW - 20
            curY = curY - btnH

            local btn = ccui.Layout:create()
            btn:setContentSize(cc.size(btnW, btnH))
            btn:setPosition(cc.p(10, curY))
            sideFrame:addChild(btn, 5)

            -- Nút gỗ nâu gốc (chưa chọn) & nút xanh ngọc nổi khối gốc (đang chọn)
            local normalBg = createSizedSprite("c_10.png", cc.size(btnW, btnH))
            normalBg:setPosition(cc.p(btnW / 2, btnH / 2))
            btn:addChild(normalBg, 1)

            local activeBg = createSizedSprite("dwdh_14.png", cc.size(btnW, btnH))
            activeBg:setPosition(cc.p(btnW / 2, btnH / 2))
            activeBg:setVisible(false)
            btn:addChild(activeBg, 2)

            local lbl = ui.newLabel({
                text        = item.text,
                font        = _FONT_PANGWA,
                size        = 18,
                color       = cc.c3b(248, 240, 220),
                needOutLine = true,
            })
            lbl:setPosition(cc.p(btnW / 2, btnH / 2 + 1))
            btn:addChild(lbl, 4)

            bindTapLayout(btn, function()
                self:closeServerDropdown()
                self:switchTab(item.tag)
            end, true)

            self.mSidebarButtons[item.tag] = {
                normalBg = normalBg,
                activeBg = activeBg,
                label    = lbl,
            }
            curY = curY - 3
        end
    end
end

function RankScene:refreshSidebarSelection()
    for tag, info in pairs(self.mSidebarButtons or {}) do
        local isSel = (tag == self.mRankType)
        if info.normalBg and not tolua.isnull(info.normalBg) then info.normalBg:setVisible(not isSel) end
        if info.activeBg and not tolua.isnull(info.activeBg) then info.activeBg:setVisible(isSel) end
        if info.label and not tolua.isnull(info.label) then
            info.label:setColor(isSel and cc.c3b(255, 246, 168) or cc.c3b(244, 234, 212))
        end
    end
end

-- =========================================================================
-- CỘT 2: CUỘN GIẤY XẾP HẠNG GỐC (c_42.png) + TAB GỖ/XANH + DROPDOWN SERVER
-- =========================================================================
function RankScene:createCenterTable()
    local panelX, panelY = 208, 12
    local panelW, panelH = 610, 518
    self.mCenterPanelRect = { x = panelX, y = panelY, w = panelW, h = panelH }

    -- 3 Tab phạm vi (c_9.png xanh nổi / c_10.png gỗ nâu) nằm liền kề đỉnh bảng giấy
    self.mScopeTabs = {}
    local scopeDefs = {
        { id = ScopeType.eServer,  label = "Bản Server",  x = panelX + 6,   w = 116 },
        { id = ScopeType.eCross,   label = "Liên Server", x = panelX + 126, w = 118 },
        { id = ScopeType.eFriends, label = "Bạn Bè",      x = panelX + 248, w = 96  },
    }
    local tabY = panelY + panelH - 4
    local tabH = 46

    for _, sd in ipairs(scopeDefs) do
        local tabBox = ccui.Layout:create()
        tabBox:setContentSize(cc.size(sd.w, tabH))
        tabBox:setPosition(cc.p(sd.x, tabY))
        self.mNodeRoot:addChild(tabBox, 7)

        local inactiveSp = createSizedSprite("c_10.png", cc.size(sd.w, tabH - 2))
        inactiveSp:setPosition(cc.p(sd.w / 2, tabH / 2 - 1))
        tabBox:addChild(inactiveSp, 1)

        local activeSp = createSizedSprite("c_9.png", cc.size(sd.w, tabH))
        activeSp:setPosition(cc.p(sd.w / 2, tabH / 2))
        activeSp:setVisible(false)
        tabBox:addChild(activeSp, 2)

        local lbl = ui.newLabel({
            text        = sd.label,
            font        = _FONT_PANGWA,
            size        = 17,
            color       = ColorList.ccWhite,
            needOutLine = true,
        })
        lbl:setPosition(cc.p(sd.w / 2, tabH / 2 + 1))
        tabBox:addChild(lbl, 4)

        bindTapLayout(tabBox, function()
            self:closeServerDropdown()
            if self.mRankType == RankType.eCrossServerRank and sd.id == ScopeType.eServer then
                ui.showFlashView({ parent = self, text = "PvP Liên Server chỉ hỗ trợ Toàn Cụm hoặc Bạn Bè!" })
                return
            end
            self:switchScope(sd.id)
        end, true)

        self.mScopeTabs[sd.id] = {
            box        = tabBox,
            activeSp   = activeSp,
            inactiveSp = inactiveSp,
            label      = lbl,
        }
    end

    -- Nút Dropdown chọn Máy Chủ bằng thanh cuộn viền vàng c_11.png
    local srvW, srvH = 256, 42
    local srvX = panelX + panelW - srvW - 4
    local srvY = tabY + 2
    self.mServerChipRect = { x = srvX, y = srvY, w = srvW, h = srvH }

    self.mServerChip = ccui.Layout:create()
    self.mServerChip:setContentSize(cc.size(srvW, srvH))
    self.mServerChip:setPosition(cc.p(srvX, srvY))
    self.mNodeRoot:addChild(self.mServerChip, 8)

    local srvBg = createSizedSprite("c_11.png", cc.size(srvW, srvH))
    srvBg:setPosition(cc.p(srvW / 2, srvH / 2))
    self.mServerChip:addChild(srvBg, 1)

    self.mServerChipLab = ui.newLabel({
        text        = self.mServerMeta.ServerName or "S1",
        font        = _FONT_PANGWA,
        size        = 16,
        color       = cc.c3b(255, 232, 120),
        needOutLine = true,
    })
    self.mServerChipLab:setAnchorPoint(cc.p(0, 0.5))
    self.mServerChipLab:setPosition(cc.p(36, srvH / 2))
    self.mServerChip:addChild(self.mServerChipLab, 4)

    self.mServerChipArrow = ui.newLabel({
        text        = "v",
        font        = _FONT_PANGWA,
        size        = 15,
        color       = cc.c3b(255, 232, 120),
        needOutLine = true,
    })
    self.mServerChipArrow:setAnchorPoint(cc.p(1, 0.5))
    self.mServerChipArrow:setPosition(cc.p(srvW - 34, srvH / 2))
    self.mServerChip:addChild(self.mServerChipArrow, 4)

    bindTapLayout(self.mServerChip, function()
        if self.mScope == ScopeType.eFriends then return end
        self:toggleServerDropdown()
    end, true)

    -- Khung giấy cuộn chính c_42.png
    self.mCenterPanel = ccui.Layout:create()
    self.mCenterPanel:setContentSize(cc.size(panelW, panelH))
    self.mCenterPanel:setPosition(cc.p(panelX, panelY))
    self.mNodeRoot:addChild(self.mCenterPanel, 6)

    local panelBg = createSizedSprite("c_42.png", cc.size(panelW, panelH))
    panelBg:setPosition(cc.p(panelW / 2, panelH / 2))
    self.mCenterPanel:addChild(panelBg, 1)

    -- Thanh tiêu đề cột sắc nét (HẠNG | NGƯỜI CHƠI | CHIẾN LỰC)
    local colY = panelH - 25
    local colHdrBg = createSizedSprite("c_63.png", cc.size(panelW - 20, 28))
    colHdrBg:setPosition(cc.p(panelW / 2, colY))
    colHdrBg:setOpacity(228)
    self.mCenterPanel:addChild(colHdrBg, 4)

    local hRank = ui.newLabel({
        text        = "HẠNG",
        font        = _FONT_PANGWA,
        size        = 15,
        color       = cc.c3b(255, 228, 122),
        needOutLine = true,
    })
    hRank:setPosition(cc.p(54, colY))
    self.mCenterPanel:addChild(hRank, 5)

    self.mColNameLab = ui.newLabel({
        text        = "NGƯỜI CHƠI",
        font        = _FONT_PANGWA,
        size        = 15,
        color       = cc.c3b(255, 228, 122),
        needOutLine = true,
    })
    self.mColNameLab:setAnchorPoint(cc.p(0, 0.5))
    self.mColNameLab:setPosition(cc.p(160, colY))
    self.mCenterPanel:addChild(self.mColNameLab, 5)

    self.mColMetricLab = ui.newLabel({
        text        = "CHIẾN LỰC",
        font        = _FONT_PANGWA,
        size        = 15,
        color       = cc.c3b(255, 228, 122),
        needOutLine = true,
    })
    self.mColMetricLab:setAnchorPoint(cc.p(1, 0.5))
    self.mColMetricLab:setPosition(cc.p(panelW - 28, colY))
    self.mCenterPanel:addChild(self.mColMetricLab, 5)

    -- Danh sách cuộn: vừa khít 5 dòng to rõ (5*75 + 4*5 = 395px), ẩn thanh trượt
    self.mTableListView = ccui.ListView:create()
    self.mTableListView:setDirection(ccui.ScrollViewDir.vertical)
    self.mTableListView:setBounceEnabled(true)
    if self.mTableListView.setScrollBarEnabled then self.mTableListView:setScrollBarEnabled(false) end
    self.mTableListView:setItemsMargin(5)
    self.mTableListView:setContentSize(cc.size(panelW - 20, 396))
    self.mTableListView:setPosition(cc.p(10, 81))
    self.mCenterPanel:addChild(self.mTableListView, 4)

    self.mEmptyListLab = ui.newLabel({
        text        = "Chưa có dữ liệu xếp hạng",
        font        = _FONT_PANGWA,
        size        = 22,
        color       = cc.c3b(96, 54, 24),
        needOutLine = false,
    })
    self.mEmptyListLab:setPosition(cc.p(panelW / 2, 280))
    self.mEmptyListLab:setVisible(false)
    self.mCenterPanel:addChild(self.mEmptyListLab, 6)

    -- Thanh ghim "HẠNG CỦA BẠN" bằng dải cuộn viền vàng c_11.png đậm nét
    local myBarW, myBarH = panelW - 18, 68
    self.mMyRankBar = ccui.Layout:create()
    self.mMyRankBar:setContentSize(cc.size(myBarW, myBarH))
    self.mMyRankBar:setPosition(cc.p(9, 8))
    self.mCenterPanel:addChild(self.mMyRankBar, 8)

    local myBarBg = createSizedSprite("c_11.png", cc.size(myBarW, myBarH))
    myBarBg:setPosition(cc.p(myBarW / 2, myBarH / 2))
    self.mMyRankBar:addChild(myBarBg, 1)

    self.mMyRankNumLab = ui.newLabel({
        text        = "--",
        font        = _FONT_PANGWA,
        size        = 24,
        color       = cc.c3b(255, 228, 98),
        needOutLine = true,
    })
    self.mMyRankNumLab:setPosition(cc.p(78, myBarH / 2))
    self.mMyRankBar:addChild(self.mMyRankNumLab, 4)

    self.mMyRankAvatarHolder = cc.Node:create()
    self.mMyRankAvatarHolder:setPosition(cc.p(132, myBarH / 2))
    self.mMyRankBar:addChild(self.mMyRankAvatarHolder, 4)

    self.mMyRankNameLab = ui.newLabel({
        text        = "Đang tải hạng của bạn...",
        font        = _FONT_PANGWA,
        size        = 19,
        color       = ColorList.ccWhite,
        needOutLine = true,
    })
    self.mMyRankNameLab:setAnchorPoint(cc.p(0, 0.5))
    self.mMyRankNameLab:setPosition(cc.p(168, 45))
    self.mMyRankBar:addChild(self.mMyRankNameLab, 4)

    self.mMyRankSubLab = ui.newLabel({
        text        = "",
        font        = _FONT_PANGWA,
        size        = 14,
        color       = cc.c3b(242, 226, 188),
        needOutLine = true,
    })
    self.mMyRankSubLab:setAnchorPoint(cc.p(0, 0.5))
    self.mMyRankSubLab:setPosition(cc.p(168, 21))
    self.mMyRankBar:addChild(self.mMyRankSubLab, 4)

    self.mMyRankMetricLab = ui.newLabel({
        text        = "",
        font        = _FONT_PANGWA,
        size        = 21,
        color       = cc.c3b(136, 255, 168),
        needOutLine = true,
    })
    self.mMyRankMetricLab:setAnchorPoint(cc.p(1, 0.5))
    self.mMyRankMetricLab:setPosition(cc.p(myBarW - 58, 44))
    self.mMyRankBar:addChild(self.mMyRankMetricLab, 4)

    self.mMyRankTagLab = ui.newLabel({
        text        = "HẠNG CỦA BẠN",
        font        = _FONT_PANGWA,
        size        = 13,
        color       = cc.c3b(255, 222, 102),
        needOutLine = true,
    })
    self.mMyRankTagLab:setAnchorPoint(cc.p(1, 0.5))
    self.mMyRankTagLab:setPosition(cc.p(myBarW - 58, 19))
    self.mMyRankBar:addChild(self.mMyRankTagLab, 4)
end

-- =========================================================================
-- DROPDOWN CHỌN MÁY CHỦ BẰNG KHUNG GỖ GIẤY GỐC (c_42.png + dwdh_14.png)
-- =========================================================================
function RankScene:closeServerDropdown()
    if self.mServerDropdownNode and not tolua.isnull(self.mServerDropdownNode) then
        self.mServerDropdownNode:removeFromParent()
    end
    self.mServerDropdownNode = nil
    if self.mServerChipArrow and not tolua.isnull(self.mServerChipArrow) then
        self.mServerChipArrow:setString("v")
    end
end

function RankScene:toggleServerDropdown()
    if self.mServerDropdownNode and not tolua.isnull(self.mServerDropdownNode) then
        self:closeServerDropdown()
        return
    end

    local servers = type(self.mServerList) == "table" and self.mServerList or {}
    local entries = {}
    table.insert(entries, {
        isCross = true,
        label   = string.format("Toàn Cụm (%d Server)", math.max(1, #servers)),
        active  = (self.mScope == ScopeType.eCross),
    })
    if self.mRankType ~= RankType.eCrossServerRank then
        for _, sv in ipairs(servers) do
            local sid = tonumber(sv.ServerID) or 0
            if sid > 0 then
                local isMine = (sid == tonumber(self.mMyServerId))
                local baseName = tostring(sv.ServerName or ("S" .. tostring(sid)))
                table.insert(entries, {
                    isCross  = false,
                    serverId = sid,
                    label    = isMine and (baseName .. " (Của bạn)") or baseName,
                    active   = (self.mScope == ScopeType.eServer and tonumber(self.mActiveServerId) == sid),
                })
            end
        end
    end

    local overlay = ccui.Layout:create()
    overlay:setContentSize(cc.size(1136, 640))
    overlay:setPosition(cc.p(0, 0))
    overlay:setTouchEnabled(true)
    overlay:setSwallowTouches(true)
    overlay:addTouchEventListener(function(_, ev)
        if ev == ccui.TouchEventType.ended then
            self:closeServerDropdown()
        end
    end)
    self.mNodeRoot:addChild(overlay, 85)
    self.mServerDropdownNode = overlay

    if self.mServerChipArrow and not tolua.isnull(self.mServerChipArrow) then
        self.mServerChipArrow:setString("^")
    end

    local itemH = 44
    local padY = 10
    local maxVisible = math.min(7, #entries)
    local dropW = 286
    local dropH = maxVisible * itemH + padY * 2
    local chip = self.mServerChipRect or { x = 558, y = 528, w = 256, h = 42 }
    local dropX = math.min(1136 - dropW - 10, math.max(10, chip.x + chip.w - dropW))
    local dropY = math.max(20, chip.y - dropH - 4)

    local menuBox = ccui.Layout:create()
    menuBox:setContentSize(cc.size(dropW, dropH))
    menuBox:setPosition(cc.p(dropX, dropY))
    menuBox:setTouchEnabled(true)
    menuBox:setSwallowTouches(true)
    overlay:addChild(menuBox, 2)

    local borderFrame = createSizedSprite("c_42.png", cc.size(dropW, dropH))
    borderFrame:setPosition(cc.p(dropW / 2, dropH / 2))
    menuBox:addChild(borderFrame, 1)

    local listView = ccui.ListView:create()
    listView:setDirection(ccui.ScrollViewDir.vertical)
    listView:setBounceEnabled(#entries > maxVisible)
    if listView.setScrollBarEnabled then listView:setScrollBarEnabled(false) end
    listView:setItemsMargin(4)
    listView:setContentSize(cc.size(dropW - 18, dropH - padY * 2))
    listView:setPosition(cc.p(9, padY))
    menuBox:addChild(listView, 5)

    for _, opt in ipairs(entries) do
        local rowW = dropW - 18
        local rowH = itemH - 4
        local row = ccui.Layout:create()
        row:setContentSize(cc.size(rowW, rowH))

        local rowBg = createSizedSprite(opt.active and "dwdh_14.png" or "c_63.png", cc.size(rowW, rowH))
        rowBg:setPosition(cc.p(rowW / 2, rowH / 2))
        if not opt.active then rowBg:setOpacity(228) end
        row:addChild(rowBg, 1)

        local prefix = opt.active and "> " or "  "
        local rowLab = ui.newLabel({
            text        = truncateText(prefix .. opt.label, 34),
            font        = _FONT_PANGWA,
            size        = 16,
            color       = opt.active and cc.c3b(255, 242, 148)
                or (opt.isCross and cc.c3b(126, 234, 255) or ColorList.ccWhite),
            needOutLine = true,
        })
        rowLab:setAnchorPoint(cc.p(0, 0.5))
        rowLab:setPosition(cc.p(12, rowH / 2))
        row:addChild(rowLab, 4)

        bindTapLayout(row, function()
            self:closeServerDropdown()
            if opt.isCross then
                self:switchScope(ScopeType.eCross)
            else
                local changed = (self.mScope ~= ScopeType.eServer) or (tonumber(self.mActiveServerId) ~= tonumber(opt.serverId))
                self.mScope = ScopeType.eServer
                self.mActiveServerId = tonumber(opt.serverId)
                self.mSelectIndex = 1
                self:updateScopeVisuals()
                self:loadActiveBoard(not changed)
            end
        end, false)
        listView:pushBackCustomItem(row)
    end
end

-- =========================================================================
-- DÒNG XẾP HẠNG GIẤY CUỘN CỔ ĐIỂN (c_80.png) — CHỮ TO ĐẬM, TƯƠNG PHẢN CAO
-- =========================================================================
function RankScene:createRankingRow(row, idx)
    local rowW, rowH = 590, 75
    local rankNum = tonumber(row.Rank) or idx

    local cell = ccui.Layout:create()
    cell:setContentSize(cc.size(rowW, rowH))

    -- Nền thẻ giấy cuộn gốc c_80.png với sắc vàng / bạc tím / đồng ấm / kem rõ ràng
    local rowBg = createSizedSprite("c_80.png", cc.size(rowW - 2, rowH - 2))
    rowBg:setPosition(cc.p(rowW / 2, rowH / 2))
    local baseTint = ROW_TINT_COLORS[rankNum]
        or ((idx % 2 == 0) and cc.c3b(248, 239, 218) or cc.c3b(255, 249, 234))
    rowBg:setColor(baseTint)
    cell:addChild(rowBg, 1)
    cell._rowBg = rowBg

    -- Viền vàng nổi bật khi dòng đang được chọn (không che chữ/số)
    local selWrap = cc.Node:create()
    selWrap:setVisible(idx == self.mSelectIndex)
    cell:addChild(selWrap, 8)
    cell._selMark = selWrap

    local topGlow = createSizedSprite("c_19.png", cc.size(rowW - 10, 4))
    topGlow:setPosition(cc.p(rowW / 2, rowH - 3))
    selWrap:addChild(topGlow, 1)

    local botGlow = createSizedSprite("c_19.png", cc.size(rowW - 10, 4))
    botGlow:setPosition(cc.p(rowW / 2, 3))
    selWrap:addChild(botGlow, 1)

    local leftAccent = cc.LayerColor:create(cc.c4b(248, 192, 46, 245), 6, rowH - 12)
    leftAccent:setPosition(cc.p(4, 6))
    selWrap:addChild(leftAccent, 2)

    -- Cột 1: Cúp Top 1/2 hoặc vòng hoa anh đào mực gốc cho Top 3+
    if rankNum == 1 then
        local cup = ui.newSprite("syzb_18.png")
        cup:setScale(0.58)
        cup:setPosition(cc.p(46, rowH / 2))
        cell:addChild(cup, 4)
    elseif rankNum == 2 then
        local cup = ui.newSprite("syzb_19.png")
        cup:setScale(0.58)
        cup:setPosition(cc.p(46, rowH / 2))
        cell:addChild(cup, 4)
    else
        local ring = ui.newSprite("c_60.png")
        ring:setScale(0.40)
        ring:setPosition(cc.p(46, rowH / 2))
        cell:addChild(ring, 3)

        local rLab = ui.newLabel({
            text        = tostring(rankNum),
            font        = _FONT_PANGWA,
            size        = rankNum == 3 and 25 or 22,
            color       = rankNum == 3 and cc.c3b(255, 206, 128) or ColorList.ccGold,
            needOutLine = true,
        })
        rLab:setPosition(cc.p(46, rowH / 2))
        cell:addChild(rLab, 4)
    end

    -- Cột 2: CardNode tướng gốc to rõ
    local headId = (self.mRankType == RankType.eGeneralsRank and tonumber(row.TopHeroModelId))
        or tonumber(row.HeadImageId)
        or 12010001
    local card = createNativeHeroCard(headId, row.FashionModelId, 0.58)
    card:setPosition(cc.p(112, rowH / 2))
    cell:addChild(card, 4)

    -- Nhãn Server [S1]/[S2]/[S3] khi xem Liên Server / Bạn Bè
    local nameStartX = 154
    if self.mScope == ScopeType.eCross or self.mScope == ScopeType.eFriends then
        local sSid = self:getServerIdOfRow(row)
        local sTag = self:getShortServerTag(row)
        local tagBg = createSizedSprite("c_63.png", cc.size(46, 24))
        tagBg:setPosition(cc.p(nameStartX + 23, 50))
        cell:addChild(tagBg, 4)

        local tagLab = ui.newLabel({
            text        = sTag,
            font        = _FONT_PANGWA,
            size        = 15,
            color       = SERVER_BADGE_TEXT_COLORS[sSid] or cc.c3b(255, 224, 120),
            needOutLine = true,
        })
        tagLab:setPosition(cc.p(nameStartX + 23, 50))
        cell:addChild(tagLab, 5)
        nameStartX = nameStartX + 52
    end

    -- Tên người chơi / Công hội to đậm viền đen nổi bật trên nền giấy cuộn
    local rawTitle = truncateText(tostring(row.Name or row.PlayerName or ""), 19)
    local nameLab = ui.newLabel({
        text        = rawTitle,
        font        = _FONT_PANGWA,
        size        = 21,
        color       = rankNum == 1 and cc.c3b(255, 244, 166) or ColorList.ccWhite,
        needOutLine = true,
    })
    nameLab:setAnchorPoint(cc.p(0, 0.5))
    nameLab:setPosition(cc.p(nameStartX, 50))
    cell:addChild(nameLab, 5)

    -- Dòng phụ màu nâu mực đậm sắc nét trên giấy cuộn sáng
    local subLab = ui.newLabel({
        text        = self:formatRowSubtitle(row),
        font        = _FONT_PANGWA,
        size        = 15,
        color       = cc.c3b(72, 38, 14),
        needOutLine = false,
    })
    subLab:setAnchorPoint(cc.p(0, 0.5))
    subLab:setPosition(cc.p(154, 22))
    cell:addChild(subLab, 5)

    -- Cột 3: Pill chỉ số gốc c_63.png gọn ôm số, chữ to 20px viền đen rõ nét
    local pillW, pillH = 156, 38
    local pillCenterX = rowW - pillW / 2 - 14
    local metricBg = createSizedSprite("c_63.png", cc.size(pillW, pillH))
    metricBg:setPosition(cc.p(pillCenterX, rowH / 2))
    cell:addChild(metricBg, 4)

    local metricLab = ui.newLabel({
        text        = self:formatMetricShort(row),
        font        = _FONT_PANGWA,
        size        = 20,
        color       = rankNum == 1 and cc.c3b(255, 232, 108) or cc.c3b(148, 255, 180),
        needOutLine = true,
    })
    metricLab:setPosition(cc.p(pillCenterX, rowH / 2))
    cell:addChild(metricLab, 5)

    bindTapLayout(cell, function()
        self:closeServerDropdown()
        self:selectRowIndex(idx)
    end)

    return cell
end

-- =========================================================================
-- CỘT 3: SÂN KHẤU VINH DANH MỞ TRỰC TIẾP TRÊN ĐẠO QUÁN ĐÊM (KHÔNG HỘP TỐI)
-- =========================================================================
function RankScene:createRightShowcase()
    local panelW, panelH = 298, 558
    self.mRightPanel = ccui.Layout:create()
    self.mRightPanel:setContentSize(cc.size(panelW, panelH))
    self.mRightPanel:setPosition(cc.p(826, 12))
    self.mNodeRoot:addChild(self.mRightPanel, 6)

    -- Huy hiệu TOP 1/2/3 gốc nổi bật trên đỉnh
    self.mCrestHolder = cc.Node:create()
    self.mCrestHolder:setPosition(cc.p(panelW / 2, 526))
    self.mRightPanel:addChild(self.mCrestHolder, 6)

    -- Dải mực gốc phía sau tên nhân vật giúp chữ nổi bật trên nền trời đêm
    local nameStrip = ui.newSprite("phb_6.png")
    local nsSize = nameStrip:getContentSize()
    if nsSize and nsSize.width > 0 and nsSize.height > 0 then
        nameStrip:setScaleX((panelW + 6) / nsSize.width)
        nameStrip:setScaleY(64 / nsSize.height)
    end
    nameStrip:setPosition(cc.p(panelW / 2, 466))
    self.mRightPanel:addChild(nameStrip, 2)

    self.mShowNameLab = ui.newLabel({
        text        = "",
        font        = _FONT_PANGWA,
        size        = 22,
        color       = cc.c3b(255, 234, 118),
        needOutLine = true,
    })
    self.mShowNameLab:setPosition(cc.p(panelW / 2, 479))
    self.mRightPanel:addChild(self.mShowNameLab, 6)

    self.mShowSubLab = ui.newLabel({
        text        = "",
        font        = _FONT_PANGWA,
        size        = 15,
        color       = cc.c3b(232, 240, 255),
        needOutLine = true,
    })
    self.mShowSubLab:setPosition(cc.p(panelW / 2, 452))
    self.mRightPanel:addChild(self.mShowSubLab, 6)

    -- Hào quang Spine gốc phía sau nhân vật
    self.mAuraHolder = cc.Node:create()
    self.mAuraHolder:setPosition(cc.p(panelW / 2, 296))
    self.mRightPanel:addChild(self.mAuraHolder, 1)

    -- Bục đứng ánh sáng gốc (phb_5.png)
    self.mStageRing = ui.newSprite("phb_5.png")
    self.mStageRing:setPosition(cc.p(panelW / 2, 214))
    self.mStageRing:setScale(0.70)
    self.mRightPanel:addChild(self.mStageRing, 2)

    -- Nhân vật Spine to rõ, uy phong
    self.mFigureHolder = cc.Node:create()
    self.mFigureHolder:setPosition(cc.p(panelW / 2, 218))
    self.mRightPanel:addChild(self.mFigureHolder, 5)

    -- Thẻ chỉ số bằng thanh cuộn viền vàng gốc c_11.png
    local cardW, cardH = 290, 68
    self.mShowStatCard = ccui.Layout:create()
    self.mShowStatCard:setContentSize(cc.size(cardW, cardH))
    self.mShowStatCard:setPosition(cc.p((panelW - cardW) / 2, 98))
    self.mRightPanel:addChild(self.mShowStatCard, 6)

    local statBg = createSizedSprite("c_11.png", cc.size(cardW, cardH))
    statBg:setPosition(cc.p(cardW / 2, cardH / 2))
    self.mShowStatCard:addChild(statBg, 1)

    self.mShowStat1Lab = ui.newLabel({
        text        = "",
        font        = _FONT_PANGWA,
        size        = 19,
        color       = cc.c3b(144, 255, 176),
        needOutLine = true,
    })
    self.mShowStat1Lab:setPosition(cc.p(cardW / 2, 45))
    self.mShowStatCard:addChild(self.mShowStat1Lab, 4)

    self.mShowStat2Lab = ui.newLabel({
        text        = "",
        font        = _FONT_PANGWA,
        size        = 15,
        color       = cc.c3b(246, 236, 206),
        needOutLine = true,
    })
    self.mShowStat2Lab:setPosition(cc.p(cardW / 2, 20))
    self.mShowStatCard:addChild(self.mShowStat2Lab, 4)

    -- Hàng nút hành động cân xứng: ĐỘI HÌNH trái, THÍCH + đếm phải
    self.mFormationBtn = ui.newButton({
        normalImage = "phb_4.png",
        position    = cc.p(74, 48),
        clickAction = function()
            local list = self:getCurrentList()
            local row = list[self.mSelectIndex]
            if not row then return end
            self:requestFormationByRow(row, tonumber(row.Rank) or self.mSelectIndex)
        end,
    })
    self.mFormationBtn:setScale(0.88)
    self.mRightPanel:addChild(self.mFormationBtn, 8)

    self.mPraiseBtn = ui.newButton({
        normalImage = "phb_8.png",
        position    = cc.p(172, 48),
        clickAction = function()
            local list = self:getCurrentList()
            local row = list[self.mSelectIndex]
            if not row then
                ui.showFlashView({ parent = self, text = "Hiện không có đối tượng để thích!" })
                return
            end
            local payload = self:getCurrentPayload()
            if payload and payload.IsPraise then
                ui.showFlashView({ parent = self, text = "Hôm nay bạn đã thích bảng xếp hạng này rồi!" })
                return
            end
            self:requestMakeZan(row, tonumber(row.Rank) or self.mSelectIndex)
        end,
    })
    self.mPraiseBtn:setScale(0.95)
    self.mRightPanel:addChild(self.mPraiseBtn, 8)

    self.mPraiseSparkHolder = cc.Node:create()
    self.mPraiseSparkHolder:setPosition(cc.p(172, 48))
    self.mRightPanel:addChild(self.mPraiseSparkHolder, 9)

    local pCountBg = ccui.Layout:create()
    pCountBg:setContentSize(cc.size(78, 36))
    pCountBg:setPosition(cc.p(212, 30))
    self.mRightPanel:addChild(pCountBg, 7)
    self.mPraiseCountBg = pCountBg

    local pCountSp = createSizedSprite("c_63.png", cc.size(78, 36))
    pCountSp:setPosition(cc.p(39, 18))
    pCountBg:addChild(pCountSp, 1)

    local pIcon = ui.newSprite("phb_9.png")
    pIcon:setScale(0.76)
    pIcon:setPosition(cc.p(19, 18))
    pCountBg:addChild(pIcon, 4)
    self.mPraiseCountIcon = pIcon

    self.mPraiseLab = ui.newLabel({
        text        = ": 0",
        font        = _FONT_PANGWA,
        size        = 18,
        color       = ColorList.ccWhite,
        needOutLine = true,
    })
    self.mPraiseLab:setAnchorPoint(cc.p(0, 0.5))
    self.mPraiseLab:setPosition(cc.p(32, 18))
    pCountBg:addChild(self.mPraiseLab, 4)

    self.mEmptyShowcaseLab = ui.newLabel({
        text        = "Chọn người chơi\nđể xem chi tiết",
        font        = _FONT_PANGWA,
        size        = 20,
        color       = cc.c3b(236, 232, 210),
        needOutLine = true,
        align       = cc.TEXT_ALIGNMENT_CENTER,
    })
    self.mEmptyShowcaseLab:setPosition(cc.p(panelW / 2, 290))
    self.mEmptyShowcaseLab:setVisible(false)
    self.mRightPanel:addChild(self.mEmptyShowcaseLab, 7)
end

function RankScene:updateScopeVisuals()
    for scId, info in pairs(self.mScopeTabs) do
        local isSel = (scId == self.mScope)
        if info.activeSp and not tolua.isnull(info.activeSp) then
            info.activeSp:setVisible(isSel)
        end
        if info.inactiveSp and not tolua.isnull(info.inactiveSp) then
            info.inactiveSp:setVisible(not isSel)
        end
        if info.label and not tolua.isnull(info.label) then
            info.label:setColor(isSel and cc.c3b(255, 246, 168) or cc.c3b(242, 230, 206))
        end
    end

    if not tolua.isnull(self.mServerChipLab) then
        local showArrow = (self.mScope ~= ScopeType.eFriends)
        if self.mServerChipArrow and not tolua.isnull(self.mServerChipArrow) then
            self.mServerChipArrow:setVisible(showArrow)
        end
        if self.mScope == ScopeType.eCross then
            local cnt = type(self.mServerList) == "table" and math.max(1, #self.mServerList) or 1
            self.mServerChipLab:setString(string.format("Toàn Cụm (%d Server)", cnt))
            self.mServerChipLab:setColor(cc.c3b(126, 236, 255))
        elseif self.mScope == ScopeType.eFriends then
            self.mServerChipLab:setString("Bạn Bè & Bản Thân")
            self.mServerChipLab:setColor(cc.c3b(144, 255, 178))
        else
            local activeName = self.mServerMeta.ServerName or ("S" .. tostring(self.mActiveServerId))
            for _, sv in ipairs(self.mServerList or {}) do
                if tonumber(sv.ServerID) == tonumber(self.mActiveServerId) then
                    activeName = sv.ServerName or activeName
                    break
                end
            end
            self.mServerChipLab:setString(truncateText(activeName, 22))
            self.mServerChipLab:setColor(cc.c3b(255, 232, 120))
        end
    end

    local meta = BOARD_META[self.mRankType]
    if not tolua.isnull(self.mColMetricLab) and meta then
        self.mColMetricLab:setString(meta.colTitle or "ĐIỂM")
    end
    if not tolua.isnull(self.mColNameLab) then
        self.mColNameLab:setString(self.mRankType == RankType.eGuildRank and "CÔNG HỘI" or "NGƯỜI CHƠI")
    end
end

function RankScene:refreshMyRankBar()
    if tolua.isnull(self.mMyRankNumLab) then return end
    local payload = self:getCurrentPayload()
    local myRow = payload and payload.MyRank

    self.mMyRankAvatarHolder:removeAllChildren(true)

    if not myRow then
        self.mMyRankNumLab:setString("--")
        self.mMyRankMetricLab:setString("")
        self.mMyRankNameLab:setPosition(cc.p(114, 45))
        self.mMyRankSubLab:setPosition(cc.p(114, 21))
        if self.mRankType == RankType.eGuildRank then
            self.mMyRankNameLab:setString("Chưa gia nhập Công Hội")
            self.mMyRankSubLab:setString("Tham gia Công Hội để lên bảng xếp hạng")
        elseif self.mScope == ScopeType.eServer and tonumber(self.mActiveServerId) ~= tonumber(self.mMyServerId) then
            self.mMyRankNameLab:setString("Đang xem bảng máy chủ khác")
            self.mMyRankSubLab:setString("Mở menu máy chủ phía trên để quay lại")
        else
            self.mMyRankNameLab:setString("Chưa có trên bảng xếp hạng")
            self.mMyRankSubLab:setString("Hãy tăng sức mạnh để ghi danh!")
        end
        return
    end

    self.mMyRankNameLab:setPosition(cc.p(168, 45))
    self.mMyRankSubLab:setPosition(cc.p(168, 21))

    local rankVal = tonumber(myRow.Rank) or 0
    self.mMyRankNumLab:setString(rankVal > 0 and ("#" .. tostring(rankVal)) or "--")

    local headId = (self.mRankType == RankType.eGeneralsRank and tonumber(myRow.TopHeroModelId))
        or tonumber(myRow.HeadImageId)
        or 12010001
    local card = createNativeHeroCard(headId, myRow.FashionModelId, 0.52)
    self.mMyRankAvatarHolder:addChild(card)

    self.mMyRankNameLab:setString(truncateText(tostring(myRow.Name or myRow.GuildName or ""), 20))
    self.mMyRankSubLab:setString(self:formatRowSubtitle(myRow))
    self.mMyRankMetricLab:setString(self:formatMetricShort(myRow))
end

function RankScene:selectRowIndex(idx)
    local list = self:getCurrentList()
    if not list[idx] then return end
    self.mSelectIndex = idx
    for i, node in pairs(self.mRowNodes) do
        if not tolua.isnull(node) then
            local isSel = (i == idx)
            if node._selMark and not tolua.isnull(node._selMark) then
                node._selMark:setVisible(isSel)
            end
        end
    end
    self:refreshRightShowcase()
end

function RankScene:refreshRightShowcase()
    local list = self:getCurrentList()
    local row = list[self.mSelectIndex]

    self.mCrestHolder:removeAllChildren(true)
    self.mAuraHolder:removeAllChildren(true)
    self.mFigureHolder:removeAllChildren(true)
    self.mPraiseSparkHolder:removeAllChildren(true)

    local hasRow = (row ~= nil)
    self.mShowStatCard:setVisible(hasRow)
    self.mStageRing:setVisible(hasRow)
    self.mFormationBtn:setVisible(hasRow)
    self.mPraiseBtn:setVisible(hasRow)
    self.mPraiseCountBg:setVisible(hasRow)
    self.mEmptyShowcaseLab:setVisible(not hasRow)

    if not row then
        self.mShowNameLab:setString("")
        self.mShowSubLab:setString("")
        return
    end

    local rankNum = tonumber(row.Rank) or self.mSelectIndex
    if rankNum >= 1 and rankNum <= 3 then
        local crestImg = ({ [1] = "phb_1.png", [2] = "phb_2.png", [3] = "phb_3.png" })[rankNum]
        local crest = ui.newSprite(crestImg)
        crest:setScale(0.84)
        self.mCrestHolder:addChild(crest)
    else
        local pill = createSizedSprite("c_11.png", cc.size(164, 36))
        pill:setPosition(cc.p(0, 0))
        self.mCrestHolder:addChild(pill, 1)
        local rLbl = ui.newLabel({
            text        = "HẠNG #" .. tostring(rankNum),
            font        = _FONT_PANGWA,
            size        = 18,
            color       = cc.c3b(255, 232, 118),
            needOutLine = true,
        })
        rLbl:setPosition(cc.p(0, 0))
        self.mCrestHolder:addChild(rLbl, 4)
    end

    local vipVal = tonumber(row.Vip or row.VIP) or 0
    local vipStr = (vipVal > 0 and row.IsGuildRow ~= 1 and self.mRankType ~= RankType.eGuildRank)
        and string.format(" [VIP %d]", vipVal)
        or ""
    self.mShowNameLab:setString(truncateText(tostring(row.Name or row.PlayerName or ""), 17) .. vipStr)
    self.mShowNameLab:setColor(RANK_TOP_COLORS[rankNum] or ColorList.ccWhite)

    local subLine = ""
    if row.IsGuildRow == 1 or self.mRankType == RankType.eGuildRank then
        subLine = string.format("%s | Hội trưởng: %s", self:getShortServerTag(row), truncateText(row.LeaderName or "HT", 15))
    else
        local guild = tostring(row.Guild or row.GuildName or "")
        if guild ~= "" and guild ~= "0" then
            subLine = string.format("%s | Lv.%s | Bang: %s", self:getShortServerTag(row), fmtNum(row.Lv or 1), truncateText(guild, 13))
        else
            subLine = string.format("%s | Lv.%s", self:getShortServerTag(row), fmtNum(row.Lv or 1))
        end
    end
    self.mShowSubLab:setString(subLine)

    if rankNum <= 3 then
        safeNewEffect({
            parent     = self.mAuraHolder,
            effectName = "effect_ui_renwutupo_beijingguang",
            animation  = "guang",
            loop       = true,
            scale      = rankNum == 1 and 0.78 or 0.64,
            position   = cc.p(0, 0),
        })
    end

    local headId = (self.mRankType == RankType.eGeneralsRank and tonumber(row.TopHeroModelId))
        or tonumber(row.HeadImageId)
        or 12010001
    local figureName = resolveHeroFigureName(headId, row.FashionModelId)
    figure.createFigure({
        figureName = figureName,
        parent     = self.mFigureHolder,
        zorder     = 5,
        position   = cc.p(0, 0),
        scale      = 0.64,
    })

    local stat1, stat2 = self:formatShowcaseStats(row)
    self.mShowStat1Lab:setString(stat1)
    self.mShowStat2Lab:setString(stat2)

    local payload = self:getCurrentPayload()
    local praised = payload and payload.IsPraise
    local pNum = tonumber(row.PraiseNum) or 0
    self.mPraiseLab:setString(": " .. fmtNum(pNum))
    self.mPraiseBtn:setOpacity(praised and 145 or 255)

    if not praised then
        safeNewEffect({
            parent     = self.mPraiseSparkHolder,
            effectName = "effect_ui_baoxiangxingxing",
            animation  = "zhong",
            loop       = true,
            scale      = 0.44,
            position   = cc.p(0, 0),
        })
    end
end

function RankScene:renderCurrentBoard()
    self:refreshSidebarSelection()
    self:updateScopeVisuals()

    local list = self:getCurrentList()
    self.mTableListView:removeAllItems()
    self.mRowNodes = {}

    local total = type(list) == "table" and #list or 0
    if total == 0 then
        self.mEmptyListLab:setVisible(true)
        if self.mScope == ScopeType.eFriends then
            self.mEmptyListLab:setString("Chưa có bạn bè trên bảng xếp hạng này")
        else
            self.mEmptyListLab:setString("Chưa có dữ liệu xếp hạng")
        end
        self.mSelectIndex = 1
    else
        self.mEmptyListLab:setVisible(false)
        if self.mSelectIndex < 1 or self.mSelectIndex > total then
            self.mSelectIndex = 1
        end
        for i = 1, total do
            local row = list[i]
            if row then
                local cell = self:createRankingRow(row, i)
                self.mRowNodes[i] = cell
                self.mTableListView:pushBackCustomItem(cell)
            end
        end
        self.mTableListView:jumpToTop()
    end

    self:refreshMyRankBar()
    self:refreshRightShowcase()
end

function RankScene:switchTab(rankType)
    self:closeServerDropdown()
    self.mRankType = rankType
    if rankType == RankType.eCrossServerRank and self.mScope == ScopeType.eServer then
        self.mScope = ScopeType.eCross
    end
    self.mSelectIndex = 1
    self:refreshSidebarSelection()
    self:updateScopeVisuals()
    self:loadActiveBoard(false)
end

function RankScene:switchScope(scope)
    self:closeServerDropdown()
    if self.mScope == scope then return end
    self.mScope = scope
    self.mSelectIndex = 1
    self:updateScopeVisuals()
    self:loadActiveBoard(false)
end

function RankScene:loadActiveBoard(forceReload)
    local key = self:cacheKey(self.mRankType, self.mScope, self.mActiveServerId)
    local cached = self.mCache[key]
    if cached and not forceReload then
        self:renderCurrentBoard()
        return
    end
    if not cached and self.mTableListView and not tolua.isnull(self.mTableListView) then
        self.mTableListView:removeAllItems()
        self.mRowNodes = {}
        if self.mEmptyListLab and not tolua.isnull(self.mEmptyListLab) then
            self.mEmptyListLab:setVisible(true)
            self.mEmptyListLab:setString("Đang tải bảng xếp hạng...")
        end
    end
    self:requestRankInfo(self.mRankType, self.mScope, self.mActiveServerId, function()
        if tolua.isnull(self) then return end
        self:renderCurrentBoard()
    end)
end

function RankScene:requestRankInfo(rankType, scope, serverId, callback)
    local reqScope = scope or self.mScope
    if rankType == RankType.eCrossServerRank and reqScope == ScopeType.eServer then
        reqScope = ScopeType.eCross
    end
    local reqSid = (reqScope == ScopeType.eServer) and (tonumber(serverId) or self.mActiveServerId or 0) or 0
    local reqKey = self:cacheKey(rankType, reqScope, reqSid)

    LoadingWait:begin(self)
    HttpRequest("LeaderBoard", "RankList", { rankType, reqScope, reqSid }, function(retVal)
        LoadingWait:ends()
        if tolua.isnull(self) then return end
        if retVal and retVal.Status == 0 and retVal.Value then
            local val = retVal.Value
            if tonumber(val.ServerId) and tonumber(val.ServerId) > 0 then
                self.mMyServerId = tonumber(val.ServerId)
            end
            if val.ServerName and val.ServerName ~= "" then
                self.mServerMeta.ServerName = val.ServerName
            end
            if val.ServerShort and val.ServerShort ~= "" then
                self.mServerMeta.ServerShort = val.ServerShort
            end
            if type(val.Servers) == "table" and #val.Servers > 0 then
                self.mServerList = val.Servers
            end
            if reqScope == ScopeType.eServer and tonumber(val.ActiveServerId) and tonumber(val.ActiveServerId) > 0 then
                self.mActiveServerId = tonumber(val.ActiveServerId)
            end
            if not tolua.isnull(self.mHeaderFapLab) then
                local pInfo = NetworkResData and NetworkResData.getPlayerInfo and NetworkResData:getPlayerInfo()
                local myFap = tonumber(pInfo and pInfo.FAP) or 0
                self.mHeaderFapLab:setString(string.format("Chiến Lực: %s  |  %s", fmtBig(myFap), self.mServerMeta.ServerName or "S1"))
            end

            self.mCache[reqKey] = {
                RankList   = val.RankList or {},
                MyRank     = val.MyRank,
                IsPraise   = val.IsPraise,
                Scope      = val.Scope or reqScope,
                TotalCount = val.TotalCount or 0,
            }
            if callback then callback(self.mCache[reqKey]) end
        end
    end)
end

function RankScene:requestFormationByRow(row, rankIndex)
    if not row then return end
    local targetPid = tostring(row.PlayerId or row.Id or "")
    local reqScope = self.mScope
    if self.mRankType == RankType.eCrossServerRank and reqScope == ScopeType.eServer then
        reqScope = ScopeType.eCross
    end
    LoadingWait:begin(self)
    HttpRequest("LeaderBoard", "Formation", { self.mRankType, rankIndex or 1, targetPid, reqScope }, function(retVal)
        LoadingWait:ends()
        if tolua.isnull(self) then return end
        if retVal and retVal.Status == 0 and retVal.Value then
            local val = retVal.Value
            if val.Vip and val.Formation and val.Formation.PlayerInfo then
                val.Formation.PlayerInfo.Vip = val.Vip
            end
            local formInfo = val.Formation or val
            local pInfo = formInfo and formInfo.PlayerInfo or {}
            local tempLayer = require("Formation.PlayerFormationLayer").new({
                isMyself      = false,
                combatPet     = (val.Formation and val.Formation.CombatPet) or val.CombatPet,
                formationInfo = formInfo,
                playerLv      = tonumber(pInfo.Lv or pInfo.LV) or 1,
            })
            self:addChild(tempLayer, 20)
            tempLayer:setPosition(cc.p(0, 0))
        end
    end)
end

function RankScene:requestMakeZan(row, rankIndex)
    if not row then return end
    local targetKey = tostring(row.PraiseKey or row.PlayerId or row.Id or "")
    local reqScope = self.mScope
    if self.mRankType == RankType.eCrossServerRank and reqScope == ScopeType.eServer then
        reqScope = ScopeType.eCross
    end
    LoadingWait:begin(self)
    HttpRequest("LeaderBoard", "Praise", { self.mRankType, rankIndex or 1, targetKey, reqScope }, function(retVal)
        LoadingWait:ends()
        if tolua.isnull(self) then return end
        if retVal and retVal.Status == 0 and retVal.Value then
            if retVal.Value.BaseGetGameResourceList and type(ShowRewardGoods) == "function" then
                ShowRewardGoods(retVal.Value.BaseGetGameResourceList)
            end
            local newNum = tonumber(retVal.Value.PraiseNum) or ((tonumber(row.PraiseNum) or 0) + 1)
            row.PraiseNum = newNum
            local payload = self:getCurrentPayload()
            if payload then
                payload.IsPraise = true
            end
            local curKey = self:cacheKey(self.mRankType, self.mScope, self.mActiveServerId)
            for k, _ in pairs(self.mCache) do
                if tostring(k):sub(1, 3) == "10:" and k ~= curKey then
                    self.mCache[k] = nil
                end
            end
            self:refreshRightShowcase()
        end
    end)
end

return RankScene
