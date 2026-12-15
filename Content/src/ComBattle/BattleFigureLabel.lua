--[[
    文件名：BattleFigureLabel
	描述：人物的生命变换等文字
	创建人：luoyibo
	创建时间：2015.09.06
-- ]]

local BattleFigureLabel = class("BattleFigureLabel", function()
    return cc.Node:create()
end)

function BattleFigureLabel:ctor()
end

--匀速移动
local function UniformMove(baseNode , fadeOutCallback)
    if not baseNode then
        return
    end

    baseNode:setScale(0.2)
    local array = {
        cc.EaseExponentialOut:create(cc.ScaleTo:create(0.3 , 2)),
        cc.EaseBounceOut:create(cc.ScaleTo:create(0.2 , 1.5)),
        cc.DelayTime:create(0.5),
        cc.CallFunc:create(function()
            if fadeOutCallback then
                fadeOutCallback()
            end
        end),
        cc.FadeOut:create(0.4),
        cc.CallFunc:create(function()
            baseNode:removeFromParent(true)
        end)
    }
    baseNode:runAction(cc.Sequence:create(array))
    baseNode:runAction(cc.Sequence:create({
        cc.MoveBy:create(0.3 , cc.p(0 , 70)),
        cc.MoveBy:create(1.1 , cc.p(0 , 50))
    }))
end

--变速移动
local function VariableMove(baseNode , fadeOutCallback)
    if not baseNode then
        return
    end
    baseNode:setScale(0.2)
    local array = {
        cc.EaseExponentialOut:create(cc.ScaleTo:create(0.3 , 3)),
        cc.EaseBounceOut:create(cc.ScaleTo:create(0.2 , 1.8)),
        cc.DelayTime:create(0.5),
        cc.CallFunc:create(function()
            if fadeOutCallback then
                fadeOutCallback()
            end
        end),
        cc.FadeOut:create(0.4),
        cc.CallFunc:create(function()
            baseNode:removeFromParent(true)
        end)
    }
    baseNode:runAction(cc.Sequence:create(array))
    baseNode:runAction(cc.Sequence:create({
        cc.MoveBy:create(0.3 , cc.p(0 , 70)),
        cc.MoveBy:create(1.1 , cc.p(0 , 50))
    }))
end
local function formatSpacedDigits(value)
    local n = math.floor(math.abs(tonumber(value) or 0) + 0.5)
    if n <= 0 then
        return "0"
    end
    local s = string.format("%.0f", n)
    if #s <= 3 then
        return s
    end
    local rev = string.reverse(s)
    local grouped = string.gsub(rev, "(%d%d%d)", "%1 ")
    grouped = string.gsub(grouped, " $", "")
    return string.reverse(grouped)
end

local function fadeOutLabel(lbl)
    if not lbl then
        return
    end
    if type(lbl._subLabels) == "table" then
        for _, child in ipairs(lbl._subLabels) do
            child:runAction(cc.FadeOut:create(0.4))
        end
    else
        lbl:runAction(cc.FadeOut:create(0.4))
    end
end

--创建文字
local function createLabel(type , value)
    --生命文字
    local label
    if (value and value ~= 0) then
        local mapFile, cw, ch
        --是否是加血
        if type == bd.BattleEffectType.eBaoJi then
            --扣血效果
            mapFile, cw, ch = "zdtxt_19.png", 34, 33
        elseif type == bd.BattleEffectType.eHealth or type == bd.BattleEffectType.eBaoHealth then
            --加血效果
            mapFile, cw, ch = "zdtxt_17.png", 30, 30
        else
            --扣血效果
            mapFile, cw, ch = "zdtxt_18.png", 30, 30
        end
        local formatted = formatSpacedDigits(value)
        if _G.__INU_NATIVE_CPP__ and string.find(formatted, " ", 1, true) then
            local container = cc.Node:create()
            container:setCascadeOpacityEnabled(true)
            container:setAnchorPoint(cc.p(0.5, 0.5))
            container:setPosition(0, 0)
            local spaceW = math.max(4, math.floor(cw * 0.45 + 0.5))
            local chunks = {}
            local totalW = 0
            for part in string.gmatch(formatted, "[^ ]+") do
                local w = #part * cw
                table.insert(chunks, { text = part, width = w })
                if totalW > 0 then
                    totalW = totalW + spaceW
                end
                totalW = totalW + w
            end
            local cursorX = -totalW * 0.5
            local subLabels = {}
            for _, chunk in ipairs(chunks) do
                local sub = cc.Label:createWithCharMap(mapFile, cw, ch, 48)
                sub:setString(chunk.text)
                sub:setAnchorPoint(cc.p(0.5, 0.5))
                sub:setPosition(cursorX + chunk.width * 0.5, 0)
                sub:setCascadeOpacityEnabled(true)
                container:addChild(sub)
                table.insert(subLabels, sub)
                cursorX = cursorX + chunk.width + spaceW
            end
            container._subLabels = subLabels
            return container
        end
        label = cc.Label:createWithCharMap(mapFile, cw, ch, 48)
        label:setString(formatted)
    end
    if label then
        label:setAnchorPoint(cc.p(0.5,0.5))
        label:setPosition(0 , 0)
    end
    return label
end

--生命文字动画
--params.delta              生命变化
--params.type               效果类型
function BattleFigureLabel:lableAction(params)
    if not params.forceShow and not BattleFigureLabel.shouldShowPerHit() then
        return
    end
    if not params.type and params.delta then
    	if params.delta > 0 then
    		params.type = bd.BattleEffectType.eHealth
        else
        	params.type = bd.BattleEffectType.eNormal
        end
    end

    if params.delta then
        --取整
        params.delta = math.ceil(params.delta)
    end

    local node = cc.Node:create()
    if params.forceShow then
        node:setPosition(0, -6)
    else
        node:setPosition(math.random(-50 , 50),-10)
    end
    self:addChild(node)

    if params.type == bd.BattleEffectType.eBaoJi then
        --生命
        local label = createLabel(params.type , params.delta)
        if label then
            label:setScale(0.7)
            node:addChild(label)
        end

        --暴击
        local diplaySprite = cc.Sprite:create("zdtxt_16.png")
        diplaySprite:setPosition(cc.p(0,28))
        node:addChild(diplaySprite)
        --diplaySprite:setScale(0.7)

        --变速移动
        VariableMove(node , function()
            --diplaySprite:runAction(cc.FadeOut:create(0.4))
            fadeOutLabel(label)
        end)
    elseif params.type == bd.BattleEffectType.eGeDang then
        --生命
        local label = createLabel(params.type , params.delta)
        if label then
            label:setScale(0.7)
            node:addChild(label)
        end

        --格挡文字
        local diplaySprite = cc.Sprite:create("zdtxt_14.png")
        diplaySprite:setPosition(cc.p(0,24))
        node:addChild(diplaySprite)

        --匀速移动
        UniformMove(node , function()
            fadeOutLabel(label)
            diplaySprite:runAction(cc.FadeOut:create(0.4))
        end)
    elseif params.type == bd.BattleEffectType.eShanBi then
        --闪避文字
        local diplaySprite = cc.Sprite:create("zdtxt_13.png")
        diplaySprite:setPosition(cc.p(0,20))
        node:addChild(diplaySprite)

        --匀速移动
        UniformMove(node , function()
            diplaySprite:runAction(cc.FadeOut:create(0.4))
        end)
    elseif params.type == bd.BattleEffectType.eNormal then
        --普通伤害

        --生命
        local label = createLabel(params.type , params.delta)
        if label then
            label:setScale(0.7)
            node:addChild(label)
        end

        --匀速移动
        UniformMove(node , function()
            fadeOutLabel(label)
        end)
    elseif params.type == bd.BattleEffectType.eHealth then
        --治疗

        --生命
        local label = createLabel(params.type , params.delta)
        if label then
            label:setScale(0.7)
            node:addChild(label)
        end

        --匀速移动
        UniformMove(node , function()
            fadeOutLabel(label)
        end)
    elseif params.type == bd.BattleEffectType.eBaoHealth then
        --暴击治疗

        --生命
        local label = createLabel(params.type , params.delta)
        if label then
            label:setScale(1.2 * 0.7)
            node:addChild(label)
        end

        --变速移动
        VariableMove(node , function()
            fadeOutLabel(label)
        end)
    end
end

--击败怒气
--params.delta       新增的怒气
function BattleFigureLabel:killAddRage(params)
    local killRage = bd.createLabel({
        text = string.format(TR("击败怒气+%d") , params.delta),
        size = (30),
        x = 0,
        y = 20,
        font = _FONT_PANGWA,
        align = cc.TEXT_ALIGNMENT_CENTER,
        valign = cc.VERTICAL_TEXT_ALIGNMENT_CENTER,
        color = cc.c3b(255,255,100),
        needShadow = true,
        --outlineColor = ColorList.ccOutline,
    })
    self:addChild(killRage)
    -- local killRage = cc.Sprite:create("zd_44.png")
    -- killRage:setPosition(cc.p(0,20))
    -- self:addChild(killRage)

    killRage:runAction(cc.Sequence:create({
        cc.DelayTime:create(0.7),
        cc.FadeOut:create(0.4),
        cc.CallFunc:create(function()
            killRage:removeFromParent()
        end)
    }))
    killRage:runAction(cc.MoveBy:create(1.0 , cc.p(0 , 50)))
end

local function formatFullBattleNum(val)
    local n = math.floor(math.abs(tonumber(val) or 0) + 0.5)
    if n <= 0 then
        return "0"
    end
    local s = string.format("%.0f", n)
    if #s <= 3 then
        return s
    end
    local rev = string.reverse(s)
    local grouped = string.gsub(rev, "(%d%d%d)", "%1.")
    grouped = string.gsub(grouped, "%.$", "")
    return string.reverse(grouped)
end

function BattleFigureLabel.getDamageMode()
    if LocalData then
        if type(LocalData.getDamageNumMode) == "function" then
            return LocalData:getDamageNumMode()
        elseif type(LocalData.getShowDamageNum) == "function" and not LocalData:getShowDamageNum() then
            return "off"
        end
    end
    return "per_hit"
end

function BattleFigureLabel.shouldShowPerHit()
    local m = BattleFigureLabel.getDamageMode()
    return m == "per_hit" or m == "both"
end

function BattleFigureLabel.shouldShowTotalBanner()
    local m = BattleFigureLabel.getDamageMode()
    return m == "total_only" or m == "both"
end

function BattleFigureLabel.isAfterSkillMode()
    return BattleFigureLabel.shouldShowTotalBanner()
end

function BattleFigureLabel.recordDeferredHit(accumByPos, posId, hpDelta, effect)
    if not accumByPos or not posId then return end
    local rec = accumByPos[posId]
    if not rec then
        rec = { hp = 0, effect = effect, hits = 0 }
        accumByPos[posId] = rec
    end
    rec.hits = rec.hits + 1
    if hpDelta and hpDelta ~= 0 then
        rec.hp = rec.hp + hpDelta
    end
    if effect then
        if not rec.effect then
            rec.effect = effect
        elseif effect == bd.BattleEffectType.eBaoJi or effect == bd.BattleEffectType.eBaoHealth then
            rec.effect = effect
        elseif effect == bd.BattleEffectType.eGeDang and rec.effect ~= bd.BattleEffectType.eBaoJi then
            rec.effect = effect
        elseif effect == bd.BattleEffectType.eNormal and rec.effect == bd.BattleEffectType.eShanBi then
            rec.effect = effect
        end
    end
end

local function resolveSideFromPos(posId)
    if posId == bd.BattleTeamPet then return "left" end
    if posId == bd.BattleEnemyPet then return "right" end
    local n = tonumber(posId)
    if n and n >= 7 then return "right" end
    return "left"
end

local function sumStateListTotals(stateList, sideStats, actorSide)
    if type(stateList) ~= "table" then return end
    for _, st in pairs(stateList) do
        if type(st) == "table" and not st._inuCountedInTotal then
            local ct = st.changeType
            local cv = tonumber(st.changeValue) or 0
            if cv ~= 0 and (ct == FightEnum_FightAttr.hp or ct == FightEnum_FightAttr.dam) then
                st._inuCountedInTotal = true
                if cv > 0 then
                    -- Heal belongs to the healed unit's team
                    local healSide = st.posId and resolveSideFromPos(st.posId) or actorSide
                    sideStats[healSide].heal = sideStats[healSide].heal + cv
                else
                    -- Damage dealt belongs to the opposing team of the damaged target
                    local tgtSide = st.posId and resolveSideFromPos(st.posId) or (actorSide == "left" and "right" or "left")
                    local dealerSide = (tgtSide == "left") and "right" or "left"
                    sideStats[dealerSide].dmg = sideStats[dealerSide].dmg + math.abs(cv)
                end
            end
        end
    end
end

local function renderSideTotalBanner(side, dmgVal, healVal)
    if not BattleFigureLabel.shouldShowTotalBanner() then
        return
    end
    local layer = BattleData and BattleData.battle and BattleData.battle.layer
    if not layer or (tolua and tolua.isnull and tolua.isnull(layer)) then
        return
    end
    dmgVal = math.floor(math.abs(tonumber(dmgVal) or 0) + 0.5)
    healVal = math.floor(math.abs(tonumber(healVal) or 0) + 0.5)
    if dmgVal <= 0 and healVal <= 0 then
        return
    end

    local isLeft = (side ~= "right")
    local BANNER_TAG = isLeft and 987651 or 987652
    local prev = layer:getChildByTag(BANNER_TAG)
    if prev and not (tolua and tolua.isnull and tolua.isnull(prev)) then
        prev:removeFromParent(true)
    end

    local uiScale = (Adapter and Adapter.MinScale) or (bd and bd.MinScale) or 1
    local scrW = (display and display.width) or (bd and bd.width) or 1136
    local posX = isLeft and (scrW * 0.255) or (scrW * 0.745)
    local isDual = (dmgVal > 0 and healVal > 0)
    local ribbonH = isDual and 66 or 48
    local baseY = (isDual and 44 or 38) * uiScale

    local banner = cc.Node:create()
    banner:setTag(BANNER_TAG)
    banner:setCascadeOpacityEnabled(true)
    banner:setPosition(cc.p(posX, baseY - 8 * uiScale))
    BattleFigureLabel._bannerTotals = BattleFigureLabel._bannerTotals or setmetatable({}, { __mode = "k" })
    BattleFigureLabel._bannerTotals[banner] = { dmg = dmgVal, heal = healVal }

    local function buildRow(titleStr, valStr, titleColor, valColor, valOutline, yPos, fontTitle, fontVal)
        local lblTitle = ui.newLabel({
            text = titleStr,
            size = fontTitle,
            font = _FONT_PANGWA,
            color = titleColor,
            outlineColor = cc.c3b(32, 14, 6),
            outlineSize = 2,
            align = ui.TEXT_ALIGN_LEFT,
            valign = ui.TEXT_ALIGN_CENTER,
        })
        local lblVal = ui.newLabel({
            text = valStr,
            size = fontVal,
            font = _FONT_PANGWA,
            color = valColor,
            outlineColor = valOutline,
            outlineSize = 3,
            align = ui.TEXT_ALIGN_LEFT,
            valign = ui.TEXT_ALIGN_CENTER,
        })
        if not lblTitle or not lblVal then return 0 end
        local tw = lblTitle:getContentSize().width
        local vw = lblVal:getContentSize().width
        local gap = 8
        local totalW = tw + gap + vw
        lblTitle:setAnchorPoint(cc.p(0, 0.5))
        lblVal:setAnchorPoint(cc.p(0, 0.5))
        lblTitle:setPosition(cc.p(-totalW * 0.5, yPos))
        lblVal:setPosition(cc.p(-totalW * 0.5 + tw + gap, yPos + 1))
        banner:addChild(lblTitle, 2)
        banner:addChild(lblVal, 2)
        return totalW
    end

    local contentW = 240
    if isDual then
        local w1 = buildRow("TỔNG ST:", formatFullBattleNum(dmgVal), cc.c3b(255, 240, 205), cc.c3b(255, 198, 42), cc.c3b(58, 12, 4), 14, 19, 24)
        local w2 = buildRow("HỒI HP:", "+" .. formatFullBattleNum(healVal), cc.c3b(215, 255, 222), cc.c3b(96, 255, 128), cc.c3b(8, 42, 16), -14, 19, 24)
        contentW = math.max(w1, w2)
    elseif dmgVal > 0 then
        contentW = buildRow("TỔNG SÁT THƯƠNG:", formatFullBattleNum(dmgVal), cc.c3b(255, 240, 205), cc.c3b(255, 198, 42), cc.c3b(58, 12, 4), 0, 19, 25)
    else
        contentW = buildRow("TỔNG HỒI HP:", "+" .. formatFullBattleNum(healVal), cc.c3b(215, 255, 222), cc.c3b(96, 255, 128), cc.c3b(8, 42, 16), 0, 19, 25)
    end

    -- Cap ribbon width cleanly so left and right panels never collide at center
    local maxRibbonW = math.floor((scrW / math.max(0.5, uiScale)) * 0.46)
    local ribbonW = math.max(330, math.min(maxRibbonW, contentW + 96))

    local bgRibbon = cc.Sprite:create("dl_7.png")
    if bgRibbon then
        local sz = bgRibbon:getContentSize()
        if sz and sz.width > 0 and sz.height > 0 then
            bgRibbon:setScaleX(ribbonW / sz.width)
            bgRibbon:setScaleY(ribbonH / sz.height)
        end
        bgRibbon:setOpacity(232)
        bgRibbon:setPosition(cc.p(0, 0))
        banner:addChild(bgRibbon, 0)
    else
        local fallbackBg = cc.LayerColor:create(cc.c4b(24, 12, 8, 205), ribbonW, ribbonH)
        fallbackBg:setPosition(cc.p(-ribbonW * 0.5, -ribbonH * 0.5))
        banner:addChild(fallbackBg, 0)
    end

    for _, yOff in ipairs({ ribbonH * 0.5 - 2, -ribbonH * 0.5 + 2 }) do
        local line = cc.Sprite:create("c_19.png")
        if line then
            local lsz = line:getContentSize()
            if lsz and lsz.width > 0 then
                line:setScaleX((ribbonW * 0.84) / lsz.width)
                line:setScaleY(0.75)
            end
            line:setOpacity(220)
            line:setPosition(cc.p(0, yOff))
            banner:addChild(line, 1)
        end
    end

    layer:addChild(banner, (bd and bd.BattleLayerZorder and bd.BattleLayerZorder.eSkillMask or 50) + 18)
    banner:setScale(0.84 * uiScale)
    banner:runAction(cc.Sequence:create({
        cc.Spawn:create({
            cc.EaseBackOut:create(cc.ScaleTo:create(0.14, uiScale)),
            cc.EaseSineOut:create(cc.MoveTo:create(0.14, cc.p(posX, baseY))),
        }),
        cc.DelayTime:create(2.2),
        cc.Spawn:create({
            cc.MoveBy:create(0.3, cc.p(0, -8 * uiScale)),
            cc.FadeOut:create(0.3),
        }),
        cc.CallFunc:create(function()
            if banner and not (tolua and tolua.isnull and tolua.isnull(banner)) then
                banner:removeFromParent(true)
            end
        end),
    }))
end

function BattleFigureLabel.showSkillTotalBanner(totalDmg, totalHeal, side)
    renderSideTotalBanner(side or "left", totalDmg, totalHeal)
end

-- Full-action summary for Attack / Skill / Pet: captures main affect, attacker lifesteal (action.hp),
-- AND pre/post stateList heals/damage (e.g. Takemaru post-attack heal) for BOTH sides cleanly!
function BattleFigureLabel.showActionTotalSummary(actionData)
    if not actionData or not BattleFigureLabel.shouldShowTotalBanner() then
        return
    end
    local actorSide = resolveSideFromPos(actionData.fromPos or actionData.heroSlotID)
    local sideStats = {
        left  = { dmg = 0, heal = 0 },
        right = { dmg = 0, heal = 0 },
    }

    -- 1. Attacker's own HP change (lifesteal / self-heal / self-recoil)
    local selfHp = tonumber(actionData.hp) or 0
    if selfHp > 0 then
        sideStats[actorSide].heal = sideStats[actorSide].heal + selfHp
    elseif selfHp < 0 then
        local other = (actorSide == "left") and "right" or "left"
        sideStats[other].dmg = sideStats[other].dmg + math.abs(selfHp)
    end

    -- 2. Main skill/attack/pet affect targets
    for _, v in pairs(actionData.affect or {}) do
        local hpVal = tonumber(v.hp)
        if hpVal == nil and v.changeType and (v.changeType == FightEnum_FightAttr.hp or v.changeType == FightEnum_FightAttr.dam) then
            hpVal = tonumber(v.changeValue)
        end
        hpVal = hpVal or 0
        if hpVal < 0 then
            local tgtSide = v.toPos and resolveSideFromPos(v.toPos) or (actorSide == "left" and "right" or "left")
            local dealerSide = (tgtSide == "left") and "right" or "left"
            sideStats[dealerSide].dmg = sideStats[dealerSide].dmg + math.abs(hpVal)
        elseif hpVal > 0 then
            local healSide = v.toPos and resolveSideFromPos(v.toPos) or actorSide
            sideStats[healSide].heal = sideStats[healSide].heal + hpVal
        end
        sumStateListTotals(v.beforeStateList, sideStats, actorSide)
        sumStateListTotals(v.afterStateList, sideStats, actorSide)
    end

    -- 3. Attacker's pre/post buff heals & extra damage (e.g., Takemaru heal after dealing damage!)
    sumStateListTotals(actionData.beforeStateList, sideStats, actorSide)
    sumStateListTotals(actionData.afterStateList, sideStats, actorSide)

    if sideStats.left.dmg > 0 or sideStats.left.heal > 0 then
        renderSideTotalBanner("left", sideStats.left.dmg, sideStats.left.heal)
    end
    if sideStats.right.dmg > 0 or sideStats.right.heal > 0 then
        renderSideTotalBanner("right", sideStats.right.dmg, sideStats.right.heal)
    end
end

-- Standalone buff heal/damage (round-start regen, burn, poison, or uncounted post-hit buff)
function BattleFigureLabel.recordStandaloneBuffChange(stateData)
    if not stateData or stateData._inuCountedInTotal or not BattleFigureLabel.shouldShowTotalBanner() then
        return
    end
    local cv = tonumber(stateData.changeValue) or 0
    if cv == 0 then return end
    stateData._inuCountedInTotal = true

    local layer = BattleData and BattleData.battle and BattleData.battle.layer
    if not layer or (tolua and tolua.isnull and tolua.isnull(layer)) then
        return
    end

    local side
    local addDmg, addHeal = 0, 0
    if cv > 0 then
        side = resolveSideFromPos(stateData.posId)
        addHeal = cv
    else
        local tgtSide = resolveSideFromPos(stateData.posId)
        side = (tgtSide == "left") and "right" or "left"
        addDmg = math.abs(cv)
    end

    local tag = (side == "left") and 987651 or 987652
    local prev = layer:getChildByTag(tag)
    local prevTotals = (prev and not (tolua and tolua.isnull and tolua.isnull(prev)) and BattleFigureLabel._bannerTotals) and BattleFigureLabel._bannerTotals[prev] or nil
    local curDmg = (prevTotals and tonumber(prevTotals.dmg)) or 0
    local curHeal = (prevTotals and tonumber(prevTotals.heal)) or 0
    renderSideTotalBanner(side, curDmg + addDmg, curHeal + addHeal)
end

function BattleFigureLabel.flushSkillSummary(accumByPos, side)
    if not accumByPos or not BattleFigureLabel.shouldShowTotalBanner() then return end
    local totalDmg = 0
    local totalHeal = 0
    for _, rec in pairs(accumByPos) do
        local hpSum = tonumber(rec.hp) or 0
        if hpSum < 0 then
            totalDmg = totalDmg + math.abs(hpSum)
        elseif hpSum > 0 then
            totalHeal = totalHeal + hpSum
        end
    end
    if totalDmg > 0 or totalHeal > 0 then
        renderSideTotalBanner(side or "left", totalDmg, totalHeal)
    end
end

return BattleFigureLabel