--[[
    文件名：BattleStatsLayer.lua
    描述：Bảng thống kê Sát thương / Hồi phục / Gánh chịu 2 phe chuẩn phong cách Nhật Bản InuYasha
         - Hỗ trợ cả Tổng Trận, Tổng Quan Từng Hiệp (so sánh 2 phe mỗi hiệp) và chi tiết từng Hiệp riêng lẻ
         - Thiết kế khung cuộn giấy da kem + đầu gỗ sơn mài bo tròn mềm mại (DrawNode rounded-rect đa nền tảng)
         - Tab mây Nhật c_9.png / c_10.png to rõ + nút chọn Hiệp dạng viên thuốc bo tròn
         - Thanh tiến trình nét mực tàu zdjs_12.png đồng bộ với thanh EXP của game + gradient fb_78 / sy_50 / sc_12
--]]

local BattleStatsLayer = class("BattleStatsLayer", function()
    local layer = cc.LayerColor:create(cc.c4b(0, 0, 0, 195))
    ui.registerSwallowTouch({ node = layer })
    return layer
end)

local METRICS = {
    {
        key       = "dmg",
        label     = "Sát thương",
        barImg    = "fb_78.png",
        barColor  = cc.c4b(214, 46, 40, 255),
        valColor  = cc.c3b(192, 34, 28),
    },
    {
        key       = "heal",
        label     = "Hồi phục",
        barImg    = "sy_50.png",
        barColor  = cc.c4b(36, 178, 86, 255),
        valColor  = cc.c3b(20, 134, 58),
    },
    {
        key       = "tank",
        label     = "Gánh chịu",
        barImg    = "sc_12.png",
        barColor  = cc.c4b(226, 154, 26, 255),
        valColor  = cc.c3b(176, 102, 8),
    },
}

local function getMetricMeta(key)
    for _, m in ipairs(METRICS) do
        if m.key == key then return m end
    end
    return METRICS[1]
end

-- ============================================================================
-- Helpers vẽ hình chữ nhật bo tròn (hoạt động đồng nhất trên Web PIXI & Axmol C++)
-- ============================================================================
local function c4f(r, g, b, a)
    return cc.c4f((r or 0) / 255, (g or 0) / 255, (b or 0) / 255, (a == nil and 255 or a) / 255)
end

local function buildRoundedRectVerts(x, y, w, h, radius, opts)
    opts = opts or {}
    local segs = opts.segs or 8
    local r = math.max(0, math.min(radius or 0, w * 0.5, h * 0.5))
    local rTL = opts.bottomOnly and 0 or r
    local rTR = opts.bottomOnly and 0 or r
    local rBR = opts.topOnly and 0 or r
    local rBL = opts.topOnly and 0 or r

    local verts = {}
    local function addArc(cx, cy, rad, aStart, aEnd)
        if rad <= 0.5 then
            verts[#verts + 1] = cc.p(cx, cy)
            return
        end
        for i = 0, segs do
            local ang = aStart + (aEnd - aStart) * (i / segs)
            verts[#verts + 1] = cc.p(cx + math.cos(ang) * rad, cy + math.sin(ang) * rad)
        end
    end

    -- Thứ tự ngược chiều kim đồng hồ (convex polygon chuẩn)
    addArc(x + w - rBR, y + rBR, rBR, -math.pi * 0.5, 0)
    addArc(x + w - rTR, y + h - rTR, rTR, 0, math.pi * 0.5)
    addArc(x + rTL, y + h - rTL, rTL, math.pi * 0.5, math.pi)
    addArc(x + rBL, y + rBL, rBL, math.pi, math.pi * 1.5)
    return verts
end

local function drawRoundedRectOn(dn, x, y, w, h, radius, fillColor, borderW, borderColor, opts)
    if not dn or w <= 0 or h <= 0 then return false end
    local verts = buildRoundedRectVerts(x, y, w, h, radius, opts)
    local count = #verts
    if count < 3 then return false end

    local bw = tonumber(borderW) or 0
    if fillColor and bw > 0 and borderColor then
        if type(dn.drawPolygon) == "function" then
            local ok = pcall(dn.drawPolygon, dn, verts, count, fillColor, bw, borderColor)
            if ok then return true end
        end
        if type(dn.drawSolidPoly) == "function" then
            pcall(dn.drawSolidPoly, dn, verts, count, fillColor)
        end
        if type(dn.drawPoly) == "function" then
            if dn.setLineWidth then pcall(dn.setLineWidth, dn, bw) end
            pcall(dn.drawPoly, dn, verts, count, true, borderColor)
        end
        return true
    elseif fillColor then
        if type(dn.drawSolidPoly) == "function" then
            local ok = pcall(dn.drawSolidPoly, dn, verts, count, fillColor)
            if ok then return true end
        end
        if type(dn.drawPolygon) == "function" then
            local ok = pcall(dn.drawPolygon, dn, verts, count, fillColor, 0, fillColor)
            if ok then return true end
        end
    elseif bw > 0 and borderColor then
        if type(dn.drawPoly) == "function" then
            if dn.setLineWidth then pcall(dn.setLineWidth, dn, bw) end
            local ok = pcall(dn.drawPoly, dn, verts, count, true, borderColor)
            if ok then return true end
        end
    end
    return false
end

local function addRoundedBox(parent, x, y, w, h, radius, fillColor, borderW, borderColor, opts, zOrder)
    if cc.DrawNode and type(cc.DrawNode.create) == "function" then
        local dn = cc.DrawNode:create()
        if dn then
            drawRoundedRectOn(dn, x, y, w, h, radius, fillColor, borderW, borderColor, opts)
            parent:addChild(dn, zOrder or 0)
            return dn
        end
    end
    if fillColor then
        local fallback = cc.LayerColor:create(
            cc.c4b(
                math.floor((fillColor.r or 0) * 255 + 0.5),
                math.floor((fillColor.g or 0) * 255 + 0.5),
                math.floor((fillColor.b or 0) * 255 + 0.5),
                math.floor((fillColor.a or 1) * 255 + 0.5)
            ),
            w, h
        )
        fallback:setPosition(cc.p(x, y))
        parent:addChild(fallback, zOrder or 0)
        return fallback
    end
    return nil
end

-- Khung bảng cuộn giấy InuYasha bo tròn 4 góc mềm mại (đầu gỗ sơn mài + viền vàng cổ + giấy da kem)
local function createRoundedScrollPanel(w, h, headerH)
    local dn = cc.DrawNode and cc.DrawNode:create()
    if not dn then
        local fb = cc.LayerColor:create(cc.c4b(252, 243, 223, 255), w, h)
        return fb
    end

    -- 1. Bóng đổ mềm phía sau
    drawRoundedRectOn(dn, 4, -5, w, h, 24, c4f(14, 7, 3, 118), 0, nil)
    -- 2. Khung gỗ sơn mài nâu đậm ngoài cùng
    drawRoundedRectOn(dn, 0, 0, w, h, 22, c4f(64, 35, 21, 255), 2.5, c4f(26, 13, 6, 255))
    -- 3. Viền chỉ vàng đồng cổ bên trong
    drawRoundedRectOn(dn, 3.5, 3.5, w - 7, h - 7, 19, c4f(216, 170, 90, 255), 0, nil)
    -- 4. Nền giấy da kem ấm InuYasha
    drawRoundedRectOn(dn, 6, 6, w - 12, h - 12, 16.5, c4f(252, 243, 223, 255), 0, nil)
    -- 5. Thanh tiêu đề gỗ đỏ sơn mài bo tròn 2 góc trên
    local hdrY = h - 6 - headerH
    drawRoundedRectOn(dn, 6, hdrY, w - 12, headerH, 16.5, c4f(96, 52, 34, 255), 0, nil, { topOnly = true })
    -- 6. Ánh sáng bóng nhẹ nửa trên thanh gỗ
    local sheenH = math.floor(headerH * 0.44)
    drawRoundedRectOn(dn, 8, h - 8 - sheenH, w - 16, sheenH, 14.5, c4f(132, 76, 50, 128), 0, nil, { topOnly = true })
    -- 7. Đường chỉ vàng ngăn cách thanh gỗ và phần giấy
    drawRoundedRectOn(dn, 6, hdrY - 2, w - 12, 3, 1.5, c4f(216, 170, 90, 240), 0, nil)
    -- 8. Viền trang trí mảnh bo tròn phía trong vùng giấy da
    drawRoundedRectOn(dn, 11, 11, w - 22, hdrY - 17, 13, nil, 1.2, c4f(192, 154, 102, 115))

    return dn
end

-- Nút bấm dạng viên thuốc bo tròn hoàn toàn (dùng cho nút Phóng to)
local function createRoundedPillButton(text, btnW, btnH, fontSize, onClick)
    local btn = ccui.Layout:create()
    btn:setContentSize(cc.size(btnW, btnH))
    btn:setAnchorPoint(cc.p(0.5, 0.5))
    btn:setTouchEnabled(true)

    local r = btnH * 0.5
    local dn = cc.DrawNode and cc.DrawNode:create()
    if dn then
        drawRoundedRectOn(dn, 0, -1.5, btnW, btnH, r, c4f(18, 42, 18, 130), 0, nil)
        drawRoundedRectOn(dn, 0, 0, btnW, btnH, r, c4f(44, 162, 68, 255), 1.8, c4f(242, 206, 116, 245))
        drawRoundedRectOn(dn, 5, btnH * 0.52, btnW - 10, btnH * 0.36, btnH * 0.18, c4f(255, 255, 255, 58), 0, nil)
        btn:addChild(dn)
    else
        local fb = cc.LayerColor:create(cc.c4b(44, 162, 68, 255), btnW, btnH)
        btn:addChild(fb)
    end

    local lbl = ui.newLabel({
        text         = text,
        size         = fontSize,
        font         = _FONT_PANGWA,
        color        = ColorList.ccWhite,
        needOutLine  = true,
        outlineColor = ColorList.ccOutline,
    })
    lbl:setPosition(cc.p(btnW * 0.5, btnH * 0.5))
    btn:addChild(lbl)

    if btn.addClickEventListener and onClick then
        btn:addClickEventListener(onClick)
    end
    return btn
end

local function fmtStatNum(n)
    local v = tonumber(n) or 0
    if v < 0 then v = -v end
    local function trim(s)
        s = string.gsub(s, "(%.%d-)0+$", "%1")
        s = string.gsub(s, "%.$", "")
        return s
    end
    if v >= 1e12 then
        return trim(string.format("%.2f", v / 1e12)) .. "T"
    elseif v >= 1e9 then
        return trim(string.format("%.2f", v / 1e9)) .. "B"
    elseif v >= 1e6 then
        return trim(string.format("%.1f", v / 1e6)) .. "M"
    elseif v >= 1e3 then
        return trim(string.format("%.1f", v / 1e3)) .. "K"
    end
    return tostring(math.floor(v + 0.5))
end

local function collectEntries(tbl)
    local out = {}
    if type(tbl) ~= "table" then return out end
    for _, v in pairs(tbl) do
        if type(v) == "table" then
            table.insert(out, v)
        end
    end
    return out
end

local function sortEntries(list, key)
    table.sort(list, function(a, b)
        local va = tonumber(a[key]) or 0
        local vb = tonumber(b[key]) or 0
        if va ~= vb then return va > vb end
        local da = tonumber(a.dmg) or 0
        local db = tonumber(b.dmg) or 0
        if da ~= db then return da > db end
        return (tonumber(a.posId) or 0) < (tonumber(b.posId) or 0)
    end)
end

local function getSortedRoundNums(stats)
    local out = {}
    if type(stats) ~= "table" or type(stats.byRound) ~= "table" then
        return out
    end
    local seen = {}
    if type(stats.roundOrder) == "table" then
        for _, r in ipairs(stats.roundOrder) do
            local rn = tonumber(r)
            if rn and stats.byRound[rn] and not seen[rn] then
                seen[rn] = true
                table.insert(out, rn)
            end
        end
    end
    for k, _ in pairs(stats.byRound) do
        local rn = tonumber(k)
        if rn and not seen[rn] then
            seen[rn] = true
            table.insert(out, rn)
        end
    end
    table.sort(out)
    return out
end

local function formatRoundLabel(stats, roundObj, compact)
    local totalR = tonumber(roundObj and roundObj.round) or 1
    local stages = tonumber(stats and stats.stages) or 1
    if stages > 1 and roundObj and roundObj.stageIdx and roundObj.stageRound then
        return string.format("W%d·H%d", tonumber(roundObj.stageIdx) or 1, tonumber(roundObj.stageRound) or totalR)
    end
    if compact then
        return string.format("H%d", totalR)
    end
    return string.format("Hiệp %d", totalR)
end

local function mergeHeroForRound(base, rData)
    return {
        key            = base.key,
        posId          = base.posId,
        stageIdx       = base.stageIdx,
        heroId         = base.heroId,
        name           = base.name,
        quality        = base.quality,
        tupo           = base.tupo,
        fashionModelId = base.fashionModelId,
        isBoss         = base.isBoss,
        isPet          = base.isPet,
        dmg            = tonumber(rData and rData.dmg) or 0,
        heal           = tonumber(rData and rData.heal) or 0,
        tank           = tonumber(rData and rData.tank) or 0,
    }
end

local function buildEntriesForScope(stats, scope)
    if type(stats) ~= "table" then
        return {}, {}, nil
    end
    if scope == "total" or type(scope) ~= "number" or type(stats.byRound) ~= "table" or not stats.byRound[scope] then
        return collectEntries(stats.ally), collectEntries(stats.enemy), nil
    end

    local roundObj = stats.byRound[scope]
    local multiStage = (tonumber(stats.stages) or 1) > 1
    local rStageIdx = tonumber(roundObj.stageIdx) or 1

    local allyOut = {}
    local allySeen = {}
    if type(stats.ally) == "table" then
        for k, base in pairs(stats.ally) do
            if type(base) == "table" then
                local rData = roundObj.ally and roundObj.ally[k]
                if (not base.isPet) or (rData and ((tonumber(rData.dmg) or 0) > 0 or (tonumber(rData.heal) or 0) > 0 or (tonumber(rData.tank) or 0) > 0)) then
                    table.insert(allyOut, mergeHeroForRound(base, rData))
                    allySeen[k] = true
                end
            end
        end
    end
    if type(roundObj.ally) == "table" then
        for k, rData in pairs(roundObj.ally) do
            if not allySeen[k] and type(rData) == "table" then
                table.insert(allyOut, mergeHeroForRound({
                    key = k,
                    posId = rData.posId,
                    stageIdx = rData.stageIdx,
                    name = "Tướng " .. tostring(rData.posId or ""),
                }, rData))
            end
        end
    end

    local enemyOut = {}
    local enemySeen = {}
    if type(stats.enemy) == "table" then
        for k, base in pairs(stats.enemy) do
            if type(base) == "table" then
                local rData = roundObj.enemy and roundObj.enemy[k]
                local hasActed = rData and ((tonumber(rData.dmg) or 0) > 0 or (tonumber(rData.heal) or 0) > 0 or (tonumber(rData.tank) or 0) > 0)
                local matchStage = (not multiStage) or (tonumber(base.stageIdx) == rStageIdx) or hasActed
                if matchStage and ((not base.isPet) or hasActed) then
                    table.insert(enemyOut, mergeHeroForRound(base, rData))
                    enemySeen[k] = true
                end
            end
        end
    end
    if type(roundObj.enemy) == "table" then
        for k, rData in pairs(roundObj.enemy) do
            if not enemySeen[k] and type(rData) == "table" then
                table.insert(enemyOut, mergeHeroForRound({
                    key = k,
                    posId = rData.posId,
                    stageIdx = rData.stageIdx,
                    name = "Địch " .. tostring(rData.posId or ""),
                }, rData))
            end
        end
    end

    return allyOut, enemyOut, roundObj
end

local function findRoundTopHero(stats, roundObj, isAlly, metricKey)
    if type(roundObj) ~= "table" then return nil, 0 end
    local rBucket = isAlly and roundObj.ally or roundObj.enemy
    local baseBucket = isAlly and (stats and stats.ally) or (stats and stats.enemy)
    if type(rBucket) ~= "table" then return nil, 0 end

    local bestName, bestVal = nil, 0
    for k, rData in pairs(rBucket) do
        if type(rData) == "table" then
            local v = tonumber(rData[metricKey]) or 0
            if v > bestVal then
                bestVal = v
                local base = baseBucket and baseBucket[k]
                bestName = (base and base.name) or ("Tướng " .. tostring(rData.posId or ""))
            end
        end
    end
    return bestName, bestVal
end

local function enableScrollSafeClick(node, onClick)
    if not node then return end
    if node.setTouchEnabled then
        node:setTouchEnabled(true)
    end
    if node.setSwallowTouches then
        pcall(node.setSwallowTouches, node, false)
    end
    if node.setPropagateTouchEvents then
        pcall(node.setPropagateTouchEvents, node, true)
    end
    if onClick and node.addClickEventListener then
        node:addClickEventListener(onClick)
    end
end

-- Thanh tiến trình nét cọ mực tàu zdjs_12.png (đồng bộ phong cách thanh EXP của game)
-- lồng texture gradient thật (fb_78 đỏ / sy_50 lục / sc_12 vàng) + chữ % to rõ
local function addInkBrushBar(parent, x, y, barW, barH, val, globalMax, pct, meta, opts)
    opts = opts or {}
    local fillImg = opts.barImg or meta.barImg
    local fillColor = opts.barColor or meta.barColor
    local alignRight = (opts.alignRight == true)
    local hideZeroPct = (opts.hideZeroPct == true)

    local okBg, bgSp = pcall(cc.Sprite.create, cc.Sprite, "zdjs_12.png")
    if okBg and bgSp and bgSp:getContentSize().width > 0 then
        local bsz = bgSp:getContentSize()
        bgSp:setAnchorPoint(cc.p(0, 0.5))
        bgSp:setPosition(cc.p(x, y))
        bgSp:setScaleX(barW / bsz.width)
        bgSp:setScaleY(barH / bsz.height)
        parent:addChild(bgSp)
    else
        addRoundedBox(parent, x, y - (barH - 2) * 0.5, barW, barH - 2, (barH - 2) * 0.5, c4f(42, 30, 20, 225), 0, nil)
    end

    local padL = math.floor(barW * 0.045)
    local padR = math.floor(barW * 0.055)
    local innerW = math.max(8, barW - padL - padR)
    local innerH = math.max(8, math.floor(barH * 0.62))

    if val > 0 and globalMax > 0 then
        local ratio = math.max(0, math.min(1, val / globalMax))
        local fillW = math.max(10, math.floor(innerW * ratio))
        local fillX = alignRight and (x + barW - padR - fillW) or (x + padL)

        local okSp, fillSp = pcall(cc.Sprite.create, cc.Sprite, fillImg)
        if okSp and fillSp and fillSp:getContentSize().width > 0 then
            local sz = fillSp:getContentSize()
            fillSp:setAnchorPoint(cc.p(0, 0.5))
            fillSp:setPosition(cc.p(fillX, y))
            fillSp:setScaleX(fillW / sz.width)
            fillSp:setScaleY(innerH / sz.height)
            parent:addChild(fillSp)
        else
            addRoundedBox(parent, fillX, y - innerH * 0.5, fillW, innerH, innerH * 0.5,
                c4f(fillColor.r, fillColor.g, fillColor.b, fillColor.a), 0, nil)
        end

        local sheenH = math.max(2, math.floor(innerH * 0.30))
        addRoundedBox(parent, fillX + 2, y + innerH * 0.5 - sheenH, math.max(4, fillW - 4), sheenH,
            sheenH * 0.5, c4f(255, 255, 255, 65), 0, nil)
    end

    if not (hideZeroPct and val <= 0) then
        local pctText = (val > 0) and string.format("%.1f%%", pct) or "0%"
        local pctSize = (barH >= 22) and 15 or ((barH >= 19) and 14 or 12)
        local pctLbl = ui.newLabel({
            text         = pctText,
            size         = pctSize,
            font         = _FONT_PANGWA,
            color        = (val > 0) and ColorList.ccWhite or cc.c3b(208, 200, 188),
            needOutLine  = true,
            outlineColor = ColorList.ccOutline,
        })
        pctLbl:setPosition(cc.p(x + barW * 0.5, y))
        parent:addChild(pctLbl)
    end
end

-- Một nút chọn Hiệp dạng viên thuốc bo tròn hoàn toàn (capsule pill) trong thanh cuộn ngang
local function createScopePill(label, isActive, pillW, pillH, fontSize, onClick)
    local item = ccui.Layout:create()
    item:setContentSize(cc.size(pillW, pillH))

    local dn = cc.DrawNode and cc.DrawNode:create()
    local fallbackBg = nil
    if dn then
        item:addChild(dn)
    else
        fallbackBg = cc.LayerColor:create(cc.c4b(102, 74, 46, 215), pillW, pillH)
        item:addChild(fallbackBg)
    end

    local lbl = ui.newLabel({
        text         = label,
        size         = fontSize,
        font         = _FONT_PANGWA,
        color        = ColorList.ccWhite,
        needOutLine  = true,
        outlineColor = ColorList.ccOutline,
    })
    lbl:setPosition(cc.p(pillW * 0.5, pillH * 0.5))
    local maxLblW = pillW - 14
    if lbl:getContentSize().width > maxLblW then
        lbl:setScale(maxLblW / lbl:getContentSize().width)
    end
    item:addChild(lbl)

    local r = pillH * 0.5
    local pillRef = {
        node = item,
        dn   = dn,
        lbl  = lbl,
    }
    pillRef.setActive = function(active)
        if dn then
            if dn.clear then pcall(dn.clear, dn) end
            if active then
                drawRoundedRectOn(dn, 0.5, 0.5, pillW - 1, pillH - 1, r, c4f(188, 46, 36, 248), 1.8, c4f(246, 204, 96, 255))
                drawRoundedRectOn(dn, 6, pillH * 0.56, pillW - 12, math.max(3, pillH * 0.26), pillH * 0.13, c4f(255, 236, 175, 65), 0, nil)
            else
                drawRoundedRectOn(dn, 0.5, 0.5, pillW - 1, pillH - 1, r, c4f(118, 86, 54, 218), 1.3, c4f(168, 130, 86, 205))
            end
        elseif fallbackBg then
            fallbackBg:setColor(active and cc.c3b(188, 46, 36) or cc.c3b(118, 86, 54))
        end
        if active then
            lbl:setTextColor(cc.c4b(255, 255, 255, 255))
            lbl:setOpacity(255)
        else
            lbl:setTextColor(cc.c4b(250, 240, 216, 255))
            lbl:setOpacity(240)
        end
    end
    pillRef.setActive(isActive)

    enableScrollSafeClick(item, onClick)
    return item, pillRef
end

-- Khởi tạo thanh cuộn ngang chọn: Tổng Trận | Theo Hiệp | H1 | H2 ... (chỉ dựng 1 lần để giữ vị trí cuộn)
local function buildScopeStrip(listView, stats, roundNums, curScope, compact, onSelectScope)
    local refs = {}
    if not listView then return refs end
    listView:removeAllItems()
    if #roundNums == 0 then
        listView:forceDoLayout()
        return refs
    end

    local pillH = compact and 30 or 34
    local fontSize = compact and 15 or 17

    local function addPill(scopeKey, text, w)
        local item, ref = createScopePill(text, curScope == scopeKey, w, pillH, fontSize, function()
            onSelectScope(scopeKey)
        end)
        listView:pushBackCustomItem(item)
        refs[scopeKey] = ref
    end

    addPill("total", "Tổng Trận", compact and 96 or 112)
    addPill("rounds", "Theo Hiệp", compact and 96 or 112)

    local multiStage = (tonumber(stats and stats.stages) or 1) > 1
    for _, rNum in ipairs(roundNums) do
        local roundObj = stats.byRound and stats.byRound[rNum]
        local lbl = formatRoundLabel(stats, roundObj, compact)
        local w = compact and (multiStage and 68 or 56) or (multiStage and 86 or 80)
        addPill(rNum, lbl, w)
    end

    listView:forceDoLayout()
    return refs
end

local function updateScopeStripHighlight(refs, curScope)
    if type(refs) ~= "table" then return end
    for scopeKey, ref in pairs(refs) do
        if ref and ref.setActive then
            ref.setActive(scopeKey == curScope)
        end
    end
end

-- Một dòng Tổng Quan Từng Hiệp bo tròn mềm mại: [Phe Ta <<<] [Hiệp N] [>>> Phe Địch]
local function createRoundOverviewRow(stats, roundObj, rowIdx, meta, globalRoundMax, isPeakRound, rowW, rowH, onSelectRound)
    local item = ccui.Layout:create()
    item:setContentSize(cc.size(rowW, rowH))

    local compact = (rowW < 680)
    local key = meta.key
    local allyVal = tonumber(roundObj.allyTotals and roundObj.allyTotals[key]) or 0
    local enemyVal = tonumber(roundObj.enemyTotals and roundObj.enemyTotals[key]) or 0
    local roundSum = allyVal + enemyVal
    local allyPct = (roundSum > 0) and (allyVal * 100 / roundSum) or 0
    local enemyPct = (roundSum > 0) and (enemyVal * 100 / roundSum) or 0

    local bgFill, bgBorderW, bgBorderColor
    if isPeakRound then
        bgFill = c4f(242, 192, 68, 66)
        bgBorderW = 1.6
        bgBorderColor = c4f(226, 158, 36, 220)
    elseif rowIdx % 2 == 1 then
        bgFill = c4f(158, 120, 74, 34)
        bgBorderW = 1.0
        bgBorderColor = c4f(182, 146, 98, 95)
    else
        bgFill = c4f(255, 250, 238, 115)
        bgBorderW = 1.0
        bgBorderColor = c4f(188, 152, 106, 75)
    end
    addRoundedBox(item, 2, 3, rowW - 4, rowH - 6, 12, bgFill, bgBorderW, bgBorderColor)

    -- Huy hiệu số Hiệp bo tròn ở chính giữa
    local badgeW = compact and 92 or 122
    local badgeH = rowH - 12
    local cx = math.floor(rowW * 0.5)
    local badgeX = cx - math.floor(badgeW * 0.5)
    local badgeY = math.floor((rowH - badgeH) * 0.5)

    addRoundedBox(
        item, badgeX, badgeY, badgeW, badgeH, 12,
        isPeakRound and c4f(162, 46, 34, 240) or c4f(94, 66, 42, 230),
        1.6,
        isPeakRound and c4f(244, 192, 68, 255) or c4f(168, 132, 88, 210)
    )

    local rLabel = formatRoundLabel(stats, roundObj, false)
    local rLbl = ui.newLabel({
        text         = rLabel,
        size         = compact and 16 or 19,
        font         = _FONT_PANGWA,
        color        = isPeakRound and cc.c3b(255, 238, 156) or ColorList.ccWhite,
        needOutLine  = true,
        outlineColor = ColorList.ccOutline,
    })
    rLbl:setPosition(cc.p(cx, rowH * 0.5 + (compact and 8 or 9)))
    if rLbl:getContentSize().width > (badgeW - 10) then
        rLbl:setScale((badgeW - 10) / rLbl:getContentSize().width)
    end
    item:addChild(rLbl)

    local subLbl = ui.newLabel({
        text  = isPeakRound and "Đỉnh · Xem ›" or "Chi tiết ›",
        size  = compact and 11 or 13,
        font  = _FONT_PANGWA,
        color = isPeakRound and cc.c3b(255, 224, 132) or cc.c3b(232, 214, 186),
    })
    subLbl:setPosition(cc.p(cx, rowH * 0.5 - (compact and 10 or 12)))
    item:addChild(subLbl)

    local sidePad = compact and 10 or 16
    local gapMid = compact and 10 or 14
    local wingW = badgeX - sidePad - gapMid
    local leftWingX = sidePad
    local rightWingX = badgeX + badgeW + gapMid
    local topY = rowH - (compact and 16 or 19)
    local barH = compact and 19 or 22
    local barY = compact and 16 or 19
    local valSize = compact and 16 or 19
    local mvpSize = compact and 14 or 16

    -- Cánh Trái: PHE TA
    local allyValLbl = ui.newLabel({
        text  = fmtStatNum(allyVal),
        size  = valSize,
        font  = _FONT_PANGWA,
        color = (allyVal > 0) and cc.c3b(20, 134, 58) or cc.c3b(138, 120, 98),
    })
    allyValLbl:setAnchorPoint(cc.p(1, 0.5))
    allyValLbl:setPosition(cc.p(leftWingX + wingW, topY))
    item:addChild(allyValLbl)

    local allyTopName, allyTopVal = findRoundTopHero(stats, roundObj, true, key)
    if allyTopName and allyTopVal > 0 then
        local mvpText = compact and allyTopName or string.format("%s (%s)", allyTopName, fmtStatNum(allyTopVal))
        local allyMvpLbl = ui.newLabel({
            text  = mvpText,
            size  = mvpSize,
            font  = _FONT_PANGWA,
            color = cc.c3b(72, 50, 30),
        })
        allyMvpLbl:setAnchorPoint(cc.p(0, 0.5))
        allyMvpLbl:setPosition(cc.p(leftWingX, topY))
        local maxW = math.max(50, wingW - allyValLbl:getContentSize().width - 10)
        if allyMvpLbl:getContentSize().width > maxW then
            allyMvpLbl:setScale(maxW / allyMvpLbl:getContentSize().width)
        end
        item:addChild(allyMvpLbl)
    end

    addInkBrushBar(item, leftWingX, barY, wingW, barH, allyVal, globalRoundMax, allyPct, meta, {
        barImg      = "sy_50.png",
        barColor    = cc.c4b(36, 178, 86, 255),
        alignRight  = true,
        hideZeroPct = false,
    })

    -- Cánh Phải: PHE ĐỊCH
    local enemyValLbl = ui.newLabel({
        text  = fmtStatNum(enemyVal),
        size  = valSize,
        font  = _FONT_PANGWA,
        color = (enemyVal > 0) and cc.c3b(192, 34, 28) or cc.c3b(138, 120, 98),
    })
    enemyValLbl:setAnchorPoint(cc.p(0, 0.5))
    enemyValLbl:setPosition(cc.p(rightWingX, topY))
    item:addChild(enemyValLbl)

    local enemyTopName, enemyTopVal = findRoundTopHero(stats, roundObj, false, key)
    if enemyTopName and enemyTopVal > 0 then
        local mvpText = compact and enemyTopName or string.format("%s (%s)", enemyTopName, fmtStatNum(enemyTopVal))
        local enemyMvpLbl = ui.newLabel({
            text  = mvpText,
            size  = mvpSize,
            font  = _FONT_PANGWA,
            color = cc.c3b(72, 50, 30),
        })
        enemyMvpLbl:setAnchorPoint(cc.p(1, 0.5))
        enemyMvpLbl:setPosition(cc.p(rightWingX + wingW, topY))
        local maxW = math.max(50, wingW - enemyValLbl:getContentSize().width - 10)
        if enemyMvpLbl:getContentSize().width > maxW then
            enemyMvpLbl:setScale(maxW / enemyMvpLbl:getContentSize().width)
        end
        item:addChild(enemyMvpLbl)
    end

    addInkBrushBar(item, rightWingX, barY, wingW, barH, enemyVal, globalRoundMax, enemyPct, meta, {
        barImg      = "fb_78.png",
        barColor    = cc.c4b(214, 46, 40, 255),
        alignRight  = false,
        hideZeroPct = false,
    })

    enableScrollSafeClick(item, function()
        if onSelectRound then
            onSelectRound(roundObj.round)
        end
    end)

    return item
end

-- Một thẻ tướng bo tròn phong cách giấy da ấm InuYasha (chữ to sắc nét, góc bo mềm mại)
local function createHeroStatRow(h, rankIdx, teamTotal, globalMax, meta, rowW, rowH, statsStages)
    local item = ccui.Layout:create()
    item:setContentSize(cc.size(rowW, rowH))

    local val = tonumber(h[meta.key]) or 0
    local pct = (teamTotal > 0) and (val * 100 / teamTotal) or 0
    local isMvp = (rankIdx == 1 and val > 0)

    local cardFill, cardBorderW, cardBorderColor
    if isMvp then
        cardFill = c4f(246, 198, 72, 68)
        cardBorderW = 1.6
        cardBorderColor = c4f(226, 158, 34, 230)
    elseif rankIdx % 2 == 1 then
        cardFill = c4f(158, 120, 74, 34)
        cardBorderW = 1.0
        cardBorderColor = c4f(184, 148, 102, 95)
    else
        cardFill = c4f(255, 250, 238, 120)
        cardBorderW = 1.0
        cardBorderColor = c4f(192, 156, 110, 80)
    end
    addRoundedBox(item, 2, 2.5, rowW - 4, rowH - 5, 11, cardFill, cardBorderW, cardBorderColor)

    local isLarge = (rowW >= 380)
    local isSmall = (rowW < 275)
    local avatarScale = isLarge and 0.50 or (isSmall and 0.38 or 0.43)
    local avatarX = isLarge and 35 or (isSmall and 25 or 29)
    local contentX = isLarge and 72 or (isSmall and 50 or 58)

    local hasAvatar = false
    local mid = tonumber(h.heroId) or 0
    if mid > 0 and HeroModel and HeroModel.items and HeroModel.items[mid] and type(createCardNode) == "function" then
        local okCard, card = pcall(createCardNode, {
            resourceTypeSub = ResourcetypeSub.eHero,
            modelId         = mid,
            fashionModelId  = tonumber(h.fashionModelId) or 0,
            cardShowAttrs   = { CardShowAttr.eBorder },
            isTouch         = false,
        })
        if okCard and card then
            card:setScale(avatarScale)
            card:setPosition(cc.p(avatarX, rowH * 0.5))
            item:addChild(card)
            hasAvatar = true
        end
    end
    if not hasAvatar then
        local boxSz = isLarge and 46 or (isSmall and 34 or 40)
        addRoundedBox(
            item,
            avatarX - boxSz * 0.5,
            (rowH - boxSz) * 0.5,
            boxSz, boxSz, 10,
            c4f(94, 68, 44, 228),
            1.4,
            c4f(216, 170, 90, 210)
        )
        local rankLbl = ui.newLabel({
            text  = h.isPet and "PET" or tostring(rankIdx),
            size  = h.isPet and (isLarge and 15 or 13) or (isLarge and 19 or 16),
            font  = _FONT_PANGWA,
            color = ColorList.ccGold,
        })
        rankLbl:setPosition(cc.p(avatarX, rowH * 0.5))
        item:addChild(rankLbl)
    end

    local dispName = tostring(h.name or "Tướng")
    local tupo = tonumber(h.tupo) or 0
    if tupo > 0 and not string.find(dispName, "+", 1, true) then
        dispName = string.format("%s +%d", dispName, tupo)
    end
    if (tonumber(statsStages) or 1) > 1 and h.posId and h.posId >= 7 and h.stageIdx then
        dispName = string.format("[W%d] %s", h.stageIdx, dispName)
    end

    local topY = rowH - (isLarge and 19 or 16)
    local nameSize = isLarge and 20 or (isSmall and 15 or 17)
    local valSize = isLarge and 20 or (isSmall and 15 or 17)

    local nameLbl = ui.newLabel({
        text  = dispName,
        size  = nameSize,
        font  = _FONT_PANGWA,
        color = cc.c3b(54, 34, 18),
    })
    nameLbl:setAnchorPoint(cc.p(0, 0.5))
    nameLbl:setPosition(cc.p(contentX, topY))
    local reserveRight = isLarge and (isMvp and 172 or 124) or (isMvp and 112 or 76)
    local maxNameW = math.max(78, rowW - contentX - reserveRight)
    if nameLbl:getContentSize().width > maxNameW then
        nameLbl:setScale(maxNameW / nameLbl:getContentSize().width)
    end
    item:addChild(nameLbl)

    if isMvp then
        local nameRight = contentX + nameLbl:getContentSize().width * nameLbl:getScaleX()
        local mvpW = isLarge and 46 or 38
        local mvpH = isLarge and 20 or 17
        addRoundedBox(
            item, nameRight + 5, topY - mvpH * 0.5, mvpW, mvpH, mvpH * 0.5,
            c4f(212, 60, 32, 245), 1.2, c4f(248, 210, 108, 240)
        )
        local mvpLbl = ui.newLabel({
            text  = "MVP",
            size  = isLarge and 13 or 11,
            font  = _FONT_PANGWA,
            color = cc.c3b(255, 242, 168),
        })
        mvpLbl:setPosition(cc.p(nameRight + 5 + mvpW * 0.5, topY))
        item:addChild(mvpLbl)
    end

    local valColor = (val > 0) and meta.valColor or cc.c3b(138, 120, 98)
    local valLbl = ui.newLabel({
        text  = fmtStatNum(val),
        size  = valSize,
        font  = _FONT_PANGWA,
        color = valColor,
    })
    valLbl:setAnchorPoint(cc.p(1, 0.5))
    valLbl:setPosition(cc.p(rowW - 8, topY))
    item:addChild(valLbl)

    local barW = rowW - contentX - 8
    local barH = isLarge and 22 or (isSmall and 17 or 20)
    local barY = isLarge and 18 or 15
    addInkBrushBar(item, contentX, barY, barW, barH, val, globalMax, pct, meta)

    return item
end

local function styleUniformTab(btn, isActive, baseScale)
    if not btn then return end
    if btn.loadTextures then
        local img = isActive and "c_9.png" or "c_10.png"
        pcall(btn.loadTextures, btn, img, img, img)
    end
    btn:setScale(isActive and (baseScale * 1.05) or baseScale)
    btn:setOpacity(isActive and 255 or 220)
end

-- ============================================================================
-- 1. Popup toàn màn hình 2 cột song song + Tổng Quan Từng Hiệp (1048 x 592)
-- ============================================================================
function BattleStatsLayer:ctor(params)
    params = params or {}
    self.mStats = params.stats or (BattleData and BattleData:getLastBattleStats()) or { ally = {}, enemy = {}, rounds = 0 }
    self.mIsWin = params.isWin
    self.mAllyName = tostring(params.allyName or (NetworkResData and NetworkResData:getPlayerInfo() and NetworkResData:getPlayerInfo().PlayerName) or "Phe Ta")
    self.mEnemyName = tostring(params.enemyName or "Đội Địch")
    self.mCurMetric = params.initialMetric or "dmg"
    self.mRoundNums = getSortedRoundNums(self.mStats)
    self.mHasRounds = (#self.mRoundNums > 0)

    local initScope = params.initialScope or "total"
    if initScope ~= "total" and initScope ~= "rounds" then
        if not (type(initScope) == "number" and self.mStats.byRound and self.mStats.byRound[initScope]) then
            initScope = "total"
        end
    end
    if not self.mHasRounds then
        initScope = "total"
    end
    self.mCurScope = initScope
    self.mTabBtns = {}

    local w, h = 1048, 592
    self.mBgSize = cc.size(w, h)
    self.mHeaderH = 54

    local panel = cc.Node:create()
    panel:setContentSize(self.mBgSize)
    panel:setAnchorPoint(cc.p(0.5, 0.5))
    panel:ignoreAnchorPointForPosition(false)
    panel:setPosition(cc.p(Adapter.SafeCx or display.cx, Adapter.SafeCy or display.cy))
    panel:setScale((Adapter.fitSafeScale and Adapter.fitSafeScale(w, h)) or Adapter.MinScale)
    self:addChild(panel)
    self.mBgSprite = panel

    local bg = createRoundedScrollPanel(w, h, self.mHeaderH)
    panel:addChild(bg)

    local titleLbl = ui.newLabel({
        text         = "THỐNG KÊ TRẬN ĐẤU",
        size         = 28,
        font         = _FONT_PANGWA,
        color        = ColorList.ccWhite,
        needOutLine  = true,
        outlineColor = ColorList.ccOutline,
    })
    titleLbl:setPosition(cc.p(w * 0.5, h - 6 - self.mHeaderH * 0.5))
    panel:addChild(titleLbl)

    local closeBtn = ui.newButton({
        normalImage = "c_15.png",
        position    = cc.p(w - 30, h - 6 - self.mHeaderH * 0.5),
        clickAction = function()
            self:removeFromParent()
        end,
    })
    panel:addChild(closeBtn, 10)
    self.mCloseButton = closeBtn

    self:initHeader()
    self:initColumns()
    self:refreshView()
end

function BattleStatsLayer:initHeader()
    local w = self.mBgSize.width
    local h = self.mBgSize.height
    local headerY = h - 88

    local statusText = ""
    local statusColor = ColorList.ccGold
    if self.mIsWin == true then
        statusText = "CHIẾN THẮNG"
        statusColor = cc.c3b(28, 145, 58)
    elseif self.mIsWin == false then
        statusText = "THẤT BẠI"
        statusColor = cc.c3b(198, 46, 46)
    end
    local rounds = tonumber(self.mStats.rounds) or #self.mRoundNums
    local infoStr = statusText
    if rounds > 0 then
        infoStr = (infoStr ~= "" and (infoStr .. " · ") or "") .. string.format("%d Hiệp", rounds)
    end
    if infoStr ~= "" then
        local infoLbl = ui.newLabel({
            text         = infoStr,
            size         = 24,
            font         = _FONT_PANGWA,
            color        = statusColor,
            needOutLine  = true,
            outlineColor = ColorList.ccOutline,
        })
        infoLbl:setAnchorPoint(cc.p(0, 0.5))
        infoLbl:setPosition(cc.p(28, headerY))
        self.mBgSprite:addChild(infoLbl)
    end

    local startX = w - 392
    for i, m in ipairs(METRICS) do
        local btn = ui.newButton({
            normalImage  = "c_10.png",
            text         = m.label,
            fontSize     = 22,
            textColor    = ColorList.ccWhite,
            outlineColor = ColorList.ccOutline,
            position     = cc.p(startX + (i - 1) * 148, headerY),
            clickAction  = function()
                if self.mCurMetric ~= m.key then
                    self.mCurMetric = m.key
                    self:refreshView()
                end
            end,
        })
        btn:setScale(0.84)
        self.mBgSprite:addChild(btn)
        self.mTabBtns[m.key] = btn
    end

    addRoundedBox(self.mBgSprite, 22, h - 116, w - 44, 2, 1, c4f(158, 122, 80, 145), 0, nil)

    if self.mHasRounds then
        self.mScopeList = ccui.ListView:create()
        self.mScopeList:setDirection(ccui.ScrollViewDir.horizontal)
        self.mScopeList:setBounceEnabled(true)
        self.mScopeList:setClippingEnabled(true)
        if self.mScopeList.setScrollBarEnabled then self.mScopeList:setScrollBarEnabled(false) end
        self.mScopeList:setItemsMargin(8)
        self.mScopeList:setContentSize(cc.size(w - 44, 36))
        self.mScopeList:setPosition(cc.p(22, h - 156))
        self.mBgSprite:addChild(self.mScopeList)

        self.mScopePillRefs = buildScopeStrip(self.mScopeList, self.mStats, self.mRoundNums, self.mCurScope, false, function(nextScope)
            if self.mCurScope ~= nextScope then
                self.mCurScope = nextScope
                self:refreshView()
            end
        end)

        addRoundedBox(self.mBgSprite, 22, h - 163, w - 44, 2, 1, c4f(158, 122, 80, 130), 0, nil)
    end
end

function BattleStatsLayer:initColumns()
    local w = self.mBgSize.width
    local h = self.mBgSize.height
    local topBaseY = self.mHasRounds and (h - 170) or (h - 124)
    local hdrH = 34
    local colTopY = topBaseY - math.floor(hdrH * 0.5)
    local listY = 18
    local listH = (topBaseY - hdrH - 6) - listY

    local padSide = 22
    local midGap = 16
    local colW = math.floor((w - padSide * 2 - midGap) * 0.5)
    local leftX = padSide
    local rightX = padSide + colW + midGap
    self.mModalColW = colW

    -- Nhóm 1: Bảng 2 cột tướng (Tổng Trận hoặc chi tiết 1 Hiệp)
    local heroContainer = cc.Node:create()
    heroContainer:setContentSize(self.mBgSize)
    self.mBgSprite:addChild(heroContainer)
    self.mHeroContainer = heroContainer

    addRoundedBox(heroContainer, leftX, colTopY - hdrH * 0.5, colW, hdrH, 12, c4f(42, 146, 76, 52), 1.2, c4f(42, 152, 78, 135))
    addRoundedBox(heroContainer, leftX + 7, colTopY - 9, 5, 18, 2.5, c4f(32, 166, 74, 255), 0, nil)

    local allyTitle = ui.newLabel({
        text  = "PHE TA · " .. self.mAllyName,
        size  = 21,
        font  = _FONT_PANGWA,
        color = cc.c3b(18, 128, 52),
    })
    allyTitle:setAnchorPoint(cc.p(0, 0.5))
    allyTitle:setPosition(cc.p(leftX + 18, colTopY))
    if allyTitle:getContentSize().width > (colW - 120) then
        allyTitle:setScale((colW - 120) / allyTitle:getContentSize().width)
    end
    heroContainer:addChild(allyTitle)

    self.mAllyTotalLabel = ui.newLabel({
        text  = "0",
        size  = 21,
        font  = _FONT_PANGWA,
        color = cc.c3b(68, 50, 32),
    })
    self.mAllyTotalLabel:setAnchorPoint(cc.p(1, 0.5))
    self.mAllyTotalLabel:setPosition(cc.p(leftX + colW - 12, colTopY))
    heroContainer:addChild(self.mAllyTotalLabel)

    self.mAllyList = ccui.ListView:create()
    self.mAllyList:setDirection(ccui.ScrollViewDir.vertical)
    self.mAllyList:setBounceEnabled(true)
    self.mAllyList:setClippingEnabled(true)
    if self.mAllyList.setScrollBarEnabled then self.mAllyList:setScrollBarEnabled(false) end
    self.mAllyList:setContentSize(cc.size(colW, listH))
    self.mAllyList:setPosition(cc.p(leftX, listY))
    heroContainer:addChild(self.mAllyList)

    addRoundedBox(heroContainer, math.floor(w * 0.5) - 1, listY + 4, 2, listH + hdrH - 2, 1, c4f(158, 122, 80, 145), 0, nil)

    addRoundedBox(heroContainer, rightX, colTopY - hdrH * 0.5, colW, hdrH, 12, c4f(202, 54, 48, 52), 1.2, c4f(202, 56, 50, 135))
    addRoundedBox(heroContainer, rightX + 7, colTopY - 9, 5, 18, 2.5, c4f(206, 48, 44, 255), 0, nil)

    local enemyTitle = ui.newLabel({
        text  = "PHE ĐỊCH · " .. self.mEnemyName,
        size  = 21,
        font  = _FONT_PANGWA,
        color = cc.c3b(186, 38, 34),
    })
    enemyTitle:setAnchorPoint(cc.p(0, 0.5))
    enemyTitle:setPosition(cc.p(rightX + 18, colTopY))
    if enemyTitle:getContentSize().width > (colW - 120) then
        enemyTitle:setScale((colW - 120) / enemyTitle:getContentSize().width)
    end
    heroContainer:addChild(enemyTitle)

    self.mEnemyTotalLabel = ui.newLabel({
        text  = "0",
        size  = 21,
        font  = _FONT_PANGWA,
        color = cc.c3b(68, 50, 32),
    })
    self.mEnemyTotalLabel:setAnchorPoint(cc.p(1, 0.5))
    self.mEnemyTotalLabel:setPosition(cc.p(rightX + colW - 12, colTopY))
    heroContainer:addChild(self.mEnemyTotalLabel)

    self.mEnemyList = ccui.ListView:create()
    self.mEnemyList:setDirection(ccui.ScrollViewDir.vertical)
    self.mEnemyList:setBounceEnabled(true)
    self.mEnemyList:setClippingEnabled(true)
    if self.mEnemyList.setScrollBarEnabled then self.mEnemyList:setScrollBarEnabled(false) end
    self.mEnemyList:setContentSize(cc.size(colW, listH))
    self.mEnemyList:setPosition(cc.p(rightX, listY))
    heroContainer:addChild(self.mEnemyList)

    -- Nhóm 2: Bảng Tổng Quan Từng Hiệp (so sánh 2 phe mỗi hiệp)
    local fullW = w - padSide * 2
    self.mModalFullW = fullW
    local roundsContainer = cc.Node:create()
    roundsContainer:setContentSize(self.mBgSize)
    roundsContainer:setVisible(false)
    self.mBgSprite:addChild(roundsContainer)
    self.mRoundsContainer = roundsContainer

    addRoundedBox(roundsContainer, leftX, colTopY - hdrH * 0.5, fullW, hdrH, 12, c4f(152, 118, 76, 52), 1.2, c4f(168, 132, 88, 145))
    addRoundedBox(roundsContainer, leftX + 7, colTopY - 9, 5, 18, 2.5, c4f(32, 166, 74, 255), 0, nil)
    addRoundedBox(roundsContainer, leftX + fullW - 12, colTopY - 9, 5, 18, 2.5, c4f(206, 48, 44, 255), 0, nil)

    local ovAllyLbl = ui.newLabel({
        text  = "PHE TA · " .. self.mAllyName,
        size  = 20,
        font  = _FONT_PANGWA,
        color = cc.c3b(18, 128, 52),
    })
    ovAllyLbl:setAnchorPoint(cc.p(0, 0.5))
    ovAllyLbl:setPosition(cc.p(leftX + 18, colTopY))
    if ovAllyLbl:getContentSize().width > 290 then
        ovAllyLbl:setScale(290 / ovAllyLbl:getContentSize().width)
    end
    roundsContainer:addChild(ovAllyLbl)

    self.mOvCenterLbl = ui.newLabel({
        text  = "TỔNG QUAN TỪNG HIỆP",
        size  = 19,
        font  = _FONT_PANGWA,
        color = cc.c3b(88, 56, 26),
    })
    self.mOvCenterLbl:setPosition(cc.p(w * 0.5, colTopY))
    roundsContainer:addChild(self.mOvCenterLbl)

    local ovEnemyLbl = ui.newLabel({
        text  = "PHE ĐỊCH · " .. self.mEnemyName,
        size  = 20,
        font  = _FONT_PANGWA,
        color = cc.c3b(186, 38, 34),
    })
    ovEnemyLbl:setAnchorPoint(cc.p(1, 0.5))
    ovEnemyLbl:setPosition(cc.p(leftX + fullW - 18, colTopY))
    if ovEnemyLbl:getContentSize().width > 290 then
        ovEnemyLbl:setScale(290 / ovEnemyLbl:getContentSize().width)
    end
    roundsContainer:addChild(ovEnemyLbl)

    self.mRoundsList = ccui.ListView:create()
    self.mRoundsList:setDirection(ccui.ScrollViewDir.vertical)
    self.mRoundsList:setBounceEnabled(true)
    self.mRoundsList:setClippingEnabled(true)
    if self.mRoundsList.setScrollBarEnabled then self.mRoundsList:setScrollBarEnabled(false) end
    self.mRoundsList:setContentSize(cc.size(fullW, listH))
    self.mRoundsList:setPosition(cc.p(leftX, listY))
    roundsContainer:addChild(self.mRoundsList)
end

function BattleStatsLayer:refreshView()
    local meta = getMetricMeta(self.mCurMetric)
    local key = meta.key

    for mKey, btn in pairs(self.mTabBtns) do
        styleUniformTab(btn, mKey == key, 0.84)
    end

    if self.mHasRounds and self.mScopePillRefs then
        updateScopeStripHighlight(self.mScopePillRefs, self.mCurScope)
    end

    local isOverview = (self.mCurScope == "rounds" and self.mHasRounds)
    self.mHeroContainer:setVisible(not isOverview)
    self.mRoundsContainer:setVisible(isOverview)

    if isOverview then
        if self.mOvCenterLbl then
            self.mOvCenterLbl:setString("THEO HIỆP · " .. string.upper(meta.label))
        end

        local globalRoundMax = 1
        local peakRoundNum = nil
        local peakRoundSum = 0
        for _, rNum in ipairs(self.mRoundNums) do
            local roundObj = self.mStats.byRound[rNum]
            if roundObj then
                local aVal = tonumber(roundObj.allyTotals and roundObj.allyTotals[key]) or 0
                local eVal = tonumber(roundObj.enemyTotals and roundObj.enemyTotals[key]) or 0
                if aVal > globalRoundMax then globalRoundMax = aVal end
                if eVal > globalRoundMax then globalRoundMax = eVal end
                if (aVal + eVal) > peakRoundSum then
                    peakRoundSum = aVal + eVal
                    peakRoundNum = rNum
                end
            end
        end

        self.mRoundsList:removeAllItems()
        local fullW = self.mModalFullW or (self.mBgSize.width - 44)
        for idx, rNum in ipairs(self.mRoundNums) do
            local roundObj = self.mStats.byRound[rNum]
            if roundObj then
                local isPeak = (peakRoundNum == rNum and peakRoundSum > 0 and #self.mRoundNums > 1)
                self.mRoundsList:pushBackCustomItem(createRoundOverviewRow(
                    self.mStats, roundObj, idx, meta, globalRoundMax, isPeak, fullW, 68,
                    function(targetRound)
                        self.mCurScope = targetRound
                        self:refreshView()
                    end
                ))
            end
        end
        self.mRoundsList:forceDoLayout()
        if self.mRoundsList.jumpToTop then self.mRoundsList:jumpToTop() end
        return
    end

    local allyList, enemyList = buildEntriesForScope(self.mStats, self.mCurScope)
    sortEntries(allyList, key)
    sortEntries(enemyList, key)

    local allyTotal, enemyTotal, globalMax = 0, 0, 1
    for _, h in ipairs(allyList) do
        local v = tonumber(h[key]) or 0
        allyTotal = allyTotal + v
        if v > globalMax then globalMax = v end
    end
    for _, h in ipairs(enemyList) do
        local v = tonumber(h[key]) or 0
        enemyTotal = enemyTotal + v
        if v > globalMax then globalMax = v end
    end

    self.mAllyTotalLabel:setString(fmtStatNum(allyTotal))
    self.mEnemyTotalLabel:setString(fmtStatNum(enemyTotal))

    local colW = self.mModalColW or 494
    local showStageTag = (self.mCurScope == "total") and self.mStats.stages or 1
    self.mAllyList:removeAllItems()
    for idx, h in ipairs(allyList) do
        self.mAllyList:pushBackCustomItem(createHeroStatRow(h, idx, allyTotal, globalMax, meta, colW, 66, showStageTag))
    end
    self.mAllyList:forceDoLayout()
    if self.mAllyList.jumpToTop then self.mAllyList:jumpToTop() end

    self.mEnemyList:removeAllItems()
    for idx, h in ipairs(enemyList) do
        self.mEnemyList:pushBackCustomItem(createHeroStatRow(h, idx, enemyTotal, globalMax, meta, colW, 66, showStageTag))
    end
    self.mEnemyList:forceDoLayout()
    if self.mEnemyList.jumpToTop then self.mEnemyList:jumpToTop() end
end

-- ============================================================================
-- 2. Bảng cuộn giấy bo tròn 2 phe song song + Từng Hiệp nhúng màn Tổng Kết
-- ============================================================================
function BattleStatsLayer.createInlinePanel(params)
    params = params or {}
    local stats = params.stats or (BattleData and BattleData:getLastBattleStats()) or { ally = {}, enemy = {}, rounds = 0 }
    local allyName = tostring(params.allyName or (NetworkResData and NetworkResData:getPlayerInfo() and NetworkResData:getPlayerInfo().PlayerName) or "Phe Ta")
    local enemyName = tostring(params.enemyName or "Đội Địch")
    local isWin = params.isWin
    local roundNums = getSortedRoundNums(stats)
    local hasRounds = (#roundNums > 0)

    local w = tonumber(params.width) or 636
    local h = tonumber(params.height) or 560
    local headerH = 48

    local root = cc.Node:create()
    root:setContentSize(cc.size(w, h))
    root:setAnchorPoint(cc.p(0.5, 0.5))
    root:ignoreAnchorPointForPosition(false)

    -- Khung cuộn giấy da kem + đầu gỗ sơn mài bo tròn mềm mại
    local bg = createRoundedScrollPanel(w, h, headerH)
    root:addChild(bg)

    -- Tiêu đề to rõ nằm gọn trên thanh gỗ bo tròn
    local rounds = tonumber(stats.rounds) or #roundNums
    local titleStr = rounds > 0 and string.format("THỐNG KÊ · %d HIỆP", rounds) or "THỐNG KÊ TRẬN ĐẤU"
    local headerCenterY = h - 6 - headerH * 0.5
    local titleLbl = ui.newLabel({
        text         = titleStr,
        size         = 24,
        font         = _FONT_PANGWA,
        color        = ColorList.ccWhite,
        needOutLine  = true,
        outlineColor = ColorList.ccOutline,
    })
    titleLbl:setAnchorPoint(cc.p(0, 0.5))
    titleLbl:setPosition(cc.p(24, headerCenterY))
    root:addChild(titleLbl)

    local curMetric = "dmg"
    local curScope = "total"
    local metricBtns = {}
    local refreshInline

    -- Nút phóng to dạng viên thuốc bo tròn to rõ góc phải thanh gỗ
    local expandBtn = createRoundedPillButton("Phóng to", 116, 34, 17, function()
        local running = cc.Director:getInstance():getRunningScene()
        if running then
            local modal = BattleStatsLayer.new({
                stats         = stats,
                allyName      = allyName,
                enemyName     = enemyName,
                isWin         = isWin,
                initialMetric = curMetric,
                initialScope  = curScope,
            })
            running:addChild(modal, 500)
        end
    end)
    expandBtn:setPosition(cc.p(w - 76, headerCenterY))
    root:addChild(expandBtn)

    -- Hàng 3 tab lớn rõ chữ: Sát thương | Hồi phục | Gánh chịu (c_9 xanh / c_10 nâu đồng)
    local tabY = h - 78
    local tabXs = { math.floor(w * 0.22), math.floor(w * 0.50), math.floor(w * 0.78) }
    local tabBaseScale = 0.72
    for i, m in ipairs(METRICS) do
        local b = ui.newButton({
            normalImage  = "c_10.png",
            text         = m.label,
            fontSize     = 23,
            textColor    = ColorList.ccWhite,
            outlineColor = ColorList.ccOutline,
            position     = cc.p(tabXs[i], tabY),
            clickAction  = function()
                if curMetric ~= m.key then
                    curMetric = m.key
                    if refreshInline then refreshInline() end
                end
            end,
        })
        root:addChild(b)
        metricBtns[m.key] = b
    end

    addRoundedBox(root, 18, h - 102, w - 36, 2, 1, c4f(158, 122, 80, 145), 0, nil)

    -- Thanh chọn Hiệp cuộn ngang dạng viên thuốc bo tròn (Tổng Trận | Theo Hiệp | H1 | H2 ...)
    local scopeList = nil
    local scopePillRefs = nil
    if hasRounds then
        scopeList = ccui.ListView:create()
        scopeList:setDirection(ccui.ScrollViewDir.horizontal)
        scopeList:setBounceEnabled(true)
        scopeList:setClippingEnabled(true)
        if scopeList.setScrollBarEnabled then scopeList:setScrollBarEnabled(false) end
        scopeList:setItemsMargin(6)
        scopeList:setContentSize(cc.size(w - 36, 32))
        scopeList:setPosition(cc.p(18, h - 138))
        root:addChild(scopeList)

        scopePillRefs = buildScopeStrip(scopeList, stats, roundNums, curScope, true, function(nextScope)
            if curScope ~= nextScope then
                curScope = nextScope
                if refreshInline then refreshInline() end
            end
        end)

        addRoundedBox(root, 18, h - 144, w - 36, 2, 1, c4f(158, 122, 80, 130), 0, nil)
    end

    -- Kích thước khu vực nội dung dưới thanh chọn Hiệp
    local padSide = 16
    local midGap = 12
    local colW = math.floor((w - padSide * 2 - midGap) * 0.5)
    local leftX = padSide
    local rightX = padSide + colW + midGap
    local topBaseY = hasRounds and (h - 150) or (h - 108)
    local hdrH = 30
    local hdrY = topBaseY - math.floor(hdrH * 0.5)
    local listY = 14
    local listH = (topBaseY - hdrH - 6) - listY

    -- Nhóm 1: 2 cột song song PHE TA | PHE ĐỊCH
    local heroContainer = cc.Node:create()
    heroContainer:setContentSize(cc.size(w, h))
    root:addChild(heroContainer)

    addRoundedBox(heroContainer, leftX, hdrY - hdrH * 0.5, colW, hdrH, 11, c4f(42, 146, 76, 52), 1.2, c4f(42, 152, 78, 135))
    addRoundedBox(heroContainer, leftX + 6, hdrY - 8, 4.5, 16, 2.25, c4f(32, 166, 74, 255), 0, nil)

    local allyTitle = ui.newLabel({
        text  = "PHE TA · " .. allyName,
        size  = 18,
        font  = _FONT_PANGWA,
        color = cc.c3b(18, 126, 50),
    })
    allyTitle:setAnchorPoint(cc.p(0, 0.5))
    allyTitle:setPosition(cc.p(leftX + 15, hdrY))
    if allyTitle:getContentSize().width > (colW - 92) then
        allyTitle:setScale((colW - 92) / allyTitle:getContentSize().width)
    end
    heroContainer:addChild(allyTitle)

    local allyTotalLbl = ui.newLabel({
        text  = "0",
        size  = 18,
        font  = _FONT_PANGWA,
        color = cc.c3b(68, 46, 26),
    })
    allyTotalLbl:setAnchorPoint(cc.p(1, 0.5))
    allyTotalLbl:setPosition(cc.p(leftX + colW - 8, hdrY))
    heroContainer:addChild(allyTotalLbl)

    local allyList = ccui.ListView:create()
    allyList:setDirection(ccui.ScrollViewDir.vertical)
    allyList:setBounceEnabled(true)
    allyList:setClippingEnabled(true)
    if allyList.setScrollBarEnabled then allyList:setScrollBarEnabled(false) end
    allyList:setContentSize(cc.size(colW, listH))
    allyList:setPosition(cc.p(leftX, listY))
    heroContainer:addChild(allyList)

    addRoundedBox(heroContainer, math.floor(w * 0.5) - 1, listY + 4, 2, listH + hdrH - 2, 1, c4f(158, 122, 80, 140), 0, nil)

    addRoundedBox(heroContainer, rightX, hdrY - hdrH * 0.5, colW, hdrH, 11, c4f(202, 54, 48, 52), 1.2, c4f(202, 56, 50, 135))
    addRoundedBox(heroContainer, rightX + 6, hdrY - 8, 4.5, 16, 2.25, c4f(206, 48, 44, 255), 0, nil)

    local enemyTitle = ui.newLabel({
        text  = "PHE ĐỊCH · " .. enemyName,
        size  = 18,
        font  = _FONT_PANGWA,
        color = cc.c3b(186, 36, 32),
    })
    enemyTitle:setAnchorPoint(cc.p(0, 0.5))
    enemyTitle:setPosition(cc.p(rightX + 15, hdrY))
    if enemyTitle:getContentSize().width > (colW - 92) then
        enemyTitle:setScale((colW - 92) / enemyTitle:getContentSize().width)
    end
    heroContainer:addChild(enemyTitle)

    local enemyTotalLbl = ui.newLabel({
        text  = "0",
        size  = 18,
        font  = _FONT_PANGWA,
        color = cc.c3b(68, 46, 26),
    })
    enemyTotalLbl:setAnchorPoint(cc.p(1, 0.5))
    enemyTotalLbl:setPosition(cc.p(rightX + colW - 8, hdrY))
    heroContainer:addChild(enemyTotalLbl)

    local enemyList = ccui.ListView:create()
    enemyList:setDirection(ccui.ScrollViewDir.vertical)
    enemyList:setBounceEnabled(true)
    enemyList:setClippingEnabled(true)
    if enemyList.setScrollBarEnabled then enemyList:setScrollBarEnabled(false) end
    enemyList:setContentSize(cc.size(colW, listH))
    enemyList:setPosition(cc.p(rightX, listY))
    heroContainer:addChild(enemyList)

    -- Nhóm 2: Tổng Quan Từng Hiệp (so sánh 2 phe mỗi hiệp)
    local fullW = w - padSide * 2
    local roundsContainer = cc.Node:create()
    roundsContainer:setContentSize(cc.size(w, h))
    roundsContainer:setVisible(false)
    root:addChild(roundsContainer)

    addRoundedBox(roundsContainer, leftX, hdrY - hdrH * 0.5, fullW, hdrH, 11, c4f(152, 118, 76, 52), 1.2, c4f(168, 132, 88, 145))
    addRoundedBox(roundsContainer, leftX + 6, hdrY - 8, 4.5, 16, 2.25, c4f(32, 166, 74, 255), 0, nil)
    addRoundedBox(roundsContainer, leftX + fullW - 10.5, hdrY - 8, 4.5, 16, 2.25, c4f(206, 48, 44, 255), 0, nil)

    local ovAllyLbl = ui.newLabel({
        text  = "PHE TA · " .. allyName,
        size  = 17,
        font  = _FONT_PANGWA,
        color = cc.c3b(18, 126, 50),
    })
    ovAllyLbl:setAnchorPoint(cc.p(0, 0.5))
    ovAllyLbl:setPosition(cc.p(leftX + 15, hdrY))
    if ovAllyLbl:getContentSize().width > 185 then
        ovAllyLbl:setScale(185 / ovAllyLbl:getContentSize().width)
    end
    roundsContainer:addChild(ovAllyLbl)

    local ovCenterLbl = ui.newLabel({
        text  = "THEO HIỆP",
        size  = 17,
        font  = _FONT_PANGWA,
        color = cc.c3b(88, 56, 26),
    })
    ovCenterLbl:setPosition(cc.p(w * 0.5, hdrY))
    roundsContainer:addChild(ovCenterLbl)

    local ovEnemyLbl = ui.newLabel({
        text  = "PHE ĐỊCH · " .. enemyName,
        size  = 17,
        font  = _FONT_PANGWA,
        color = cc.c3b(186, 36, 32),
    })
    ovEnemyLbl:setAnchorPoint(cc.p(1, 0.5))
    ovEnemyLbl:setPosition(cc.p(leftX + fullW - 15, hdrY))
    if ovEnemyLbl:getContentSize().width > 185 then
        ovEnemyLbl:setScale(185 / ovEnemyLbl:getContentSize().width)
    end
    roundsContainer:addChild(ovEnemyLbl)

    local roundsList = ccui.ListView:create()
    roundsList:setDirection(ccui.ScrollViewDir.vertical)
    roundsList:setBounceEnabled(true)
    roundsList:setClippingEnabled(true)
    if roundsList.setScrollBarEnabled then roundsList:setScrollBarEnabled(false) end
    roundsList:setContentSize(cc.size(fullW, listH))
    roundsList:setPosition(cc.p(leftX, listY))
    roundsContainer:addChild(roundsList)

    local heroRowH = math.max(54, math.min(62, math.floor(listH / 6)))
    local roundRowH = math.max(56, math.min(64, math.floor(listH / 5.6)))

    refreshInline = function()
        local meta = getMetricMeta(curMetric)
        local key = meta.key

        for mKey, b in pairs(metricBtns) do
            styleUniformTab(b, mKey == key, tabBaseScale)
        end

        if hasRounds and scopePillRefs then
            updateScopeStripHighlight(scopePillRefs, curScope)
        end

        local isOverview = (curScope == "rounds" and hasRounds)
        heroContainer:setVisible(not isOverview)
        roundsContainer:setVisible(isOverview)

        if isOverview then
            ovCenterLbl:setString("THEO HIỆP · " .. string.upper(meta.label))
            local globalRoundMax = 1
            local peakRoundNum = nil
            local peakRoundSum = 0
            for _, rNum in ipairs(roundNums) do
                local roundObj = stats.byRound[rNum]
                if roundObj then
                    local aVal = tonumber(roundObj.allyTotals and roundObj.allyTotals[key]) or 0
                    local eVal = tonumber(roundObj.enemyTotals and roundObj.enemyTotals[key]) or 0
                    if aVal > globalRoundMax then globalRoundMax = aVal end
                    if eVal > globalRoundMax then globalRoundMax = eVal end
                    if (aVal + eVal) > peakRoundSum then
                        peakRoundSum = aVal + eVal
                        peakRoundNum = rNum
                    end
                end
            end

            roundsList:removeAllItems()
            for idx, rNum in ipairs(roundNums) do
                local roundObj = stats.byRound[rNum]
                if roundObj then
                    local isPeak = (peakRoundNum == rNum and peakRoundSum > 0 and #roundNums > 1)
                    roundsList:pushBackCustomItem(createRoundOverviewRow(
                        stats, roundObj, idx, meta, globalRoundMax, isPeak, fullW, roundRowH,
                        function(targetRound)
                            curScope = targetRound
                            refreshInline()
                        end
                    ))
                end
            end
            roundsList:forceDoLayout()
            if roundsList.jumpToTop then roundsList:jumpToTop() end
            return
        end

        local allyEntries, enemyEntries = buildEntriesForScope(stats, curScope)
        sortEntries(allyEntries, key)
        sortEntries(enemyEntries, key)

        local allyTotal, enemyTotal, globalMax = 0, 0, 1
        for _, it in ipairs(allyEntries) do
            local v = tonumber(it[key]) or 0
            allyTotal = allyTotal + v
            if v > globalMax then globalMax = v end
        end
        for _, it in ipairs(enemyEntries) do
            local v = tonumber(it[key]) or 0
            enemyTotal = enemyTotal + v
            if v > globalMax then globalMax = v end
        end

        allyTotalLbl:setString(fmtStatNum(allyTotal))
        enemyTotalLbl:setString(fmtStatNum(enemyTotal))

        local showStageTag = (curScope == "total") and stats.stages or 1
        allyList:removeAllItems()
        for idx, it in ipairs(allyEntries) do
            allyList:pushBackCustomItem(createHeroStatRow(it, idx, allyTotal, globalMax, meta, colW, heroRowH, showStageTag))
        end
        allyList:forceDoLayout()
        if allyList.jumpToTop then allyList:jumpToTop() end

        enemyList:removeAllItems()
        for idx, it in ipairs(enemyEntries) do
            enemyList:pushBackCustomItem(createHeroStatRow(it, idx, enemyTotal, globalMax, meta, colW, heroRowH, showStageTag))
        end
        enemyList:forceDoLayout()
        if enemyList.jumpToTop then enemyList:jumpToTop() end
    end

    refreshInline()
    return root
end

return BattleStatsLayer
