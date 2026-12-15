--[[
-- 文件名：TimedWelfare.lua
-- 描述：福利多多活动
-- 创建人：杨科
-- 创建时间：2015.06.09
--]]

local Ctrl = require("Common.Ctrl")
local tickCache = require("Common.TimeTickCache")

--[[
竞技场：活动期间内，决斗挑战可以获得双倍声望
斗武大会：活动期间内，挑战斗武大会可以获得双倍武勋
勇闯金库：活动期间内，挑战勇闯金库金币收益增加xx%
合成暴击：活动期间内，xx颜色装备合成会有概率出现暴击，得到多个装备
召唤暴击：活动期间内，装备召唤出现xx颜色装备时，有概率出现暴击，得到多个装备
--]]

local timesStr = {
    ["2"] = TR("两"),
    ["3"] = TR("三"),
    ["4"] = TR("四"),
    ["5"] = TR("五"),
    ["6"] = TR("六"),
    ["7"] = TR("七"),
    ["8"] = TR("八"),
    ["9"] = TR("九"),
}

-- 福利多多活动
local WelfareActivity = {
    -- 福利多多-竞技场
    [ModuleSub.eTimedWelfareMaxJJC] = function(extraInfo)
        local times = tostring(extraInfo["RefNum"])
        times = timesStr[times] or times
        local subject = string.format(TR("%s倍声望"), times)
        local intro = string.format(TR("活动期间内，决斗挑战可以获得%s倍声望"), times)
        return subject, intro, ModuleSub.eChallengeArena
    end,
    -- 福利多多-斗武大会
    [ModuleSub.eTimedWelfareMaxDWDH] = function(extraInfo)
        local times = tostring(extraInfo["RefNum"])
        times = timesStr[times] or times
        local subject = string.format(TR("%s倍武勋"), times)
        local intro = string.format(TR("活动期间内，挑战斗武大会可以获得%s倍武勋"), times)
        return subject, intro, ModuleSub.eChallengeWrestle
    end,

    -- 福利多多-勇闯金库
    [ModuleSub.eTimedWelfareMaxYCJK] = function(extraInfo)
        local times = tostring(extraInfo["RefNum"])
        local subject = TR("金币收益增加")
        local intro = string.format(TR("活动期间内，挑战勇闯金库金币收益增加%s%%"), times - 100)
        return subject, intro, ModuleSub.eChallengeGGZJ
    end,
    -- 福利多多-装备召唤打折
    [ModuleSub.eTimedWelfareMaxEquip] = function(extraInfo)
        local times = extraInfo["RefNum"] / 10
        times = timesStr[tostring(times)] or times
        local subject = TR("装备召唤打折")
        local intro = string.format(TR("活动期间内，装备召唤%s折"), times)
        return subject, intro, ModuleSub.eEquipRecruit
    end,
    -- 福利多多-主将召唤打折
    [ModuleSub.eTimedWelfareMaxHero]          = function(extraInfo)
        local times = extraInfo["RefNum"] / 10
        times = timesStr[tostring(times)] or times
        local subject = TR("人物召唤打折")
        local intro = string.format(TR("活动期间内，人物召唤%s折"), times)
        return subject, intro, ModuleSub.eHeroRecruit
    end,
    -- 福利多多-装备合成暴击
    [ModuleSub.eTimedWelfareEquipCompareCrid] = function(extraInfo)
        local times = extraInfo["RefNum"]
        local subject = TR("装备合成暴击")
        local intro = TR("活动期间内，")

        -- 会出现暴击的品质
        local qualitys = string.split(times, ",")
        local colors = {}
        local inserted = {}
        for _, v in ipairs(qualitys) do
            local colorLv = getColorLvByQuality(tonumber(v))
            local clr, c3b = colorLV2Text(colorLv)

            if not inserted[clr] then
                table.insert(colors, string.format("{%s}%s", c3b, clr))
                inserted[clr] = true
            end
        end

        intro = intro .. table.concat(colors, "、") .. TR("{FFFFFF}颜色装备时，有概率出现暴击，得到多个装备")
        return subject, intro, ModuleSub.eEquipCompare
    end,
    -- 福利多多-装备召唤暴击
    [ModuleSub.eTimedWelfareEquipCallCrid] = function(extraInfo)
        local times = extraInfo["RefNum"]
        local subject = TR("装备召唤暴击")
        local intro = TR("活动期间内，装备召唤出现")
        -- 会出现暴击的品质
        local qualitys = string.split(times, ",")
        local colors = {}
        local inserted = {}
        for _, v in ipairs(qualitys) do
            local colorLv = getColorLvByQuality(tonumber(v))
            local clr, c3b = colorLV2Text(colorLv)

            if not inserted[clr] then
                table.insert(colors, string.format("{%s}%s", c3b, clr))
                inserted[clr] = true
            end
        end
        intro = intro .. table.concat(colors, "、") .. TR("{FFFFFF}颜色装备时，有概率出现暴击，得到多个装备")
        return subject, intro, ModuleSub.eEquipRecruit
    end,
    -- 福利多多-血战妖域战功翻倍
    [ModuleSub.eTimedWelfareMaxBDD] = function(extraInfo)
        local times = tostring(extraInfo["RefNum"])
        local subject = TR("战功翻倍")
        local intro
        if times == "2" then
            intro = TR("活动期间内，血战妖域战功翻倍")
        else
            intro = string.format(TR("活动期间内，血战妖域战功翻%s倍"), timesStr[times] or times)
        end

        return subject, intro, ModuleSub.ePracticeBloodyDemonDomain
    end,
}

local TimedWelfare = class("TimedWelfare", function()
    return Ctrl.newNode()
end)

function TimedWelfare:ctor(params)
    self.mParams = params

    if params.endDate then
        tickCache:setTick("TimedWelfare.EndDate", params.endDate - NetworkResData:getCurrentTime())
    end

    self:setContentSize(params.size)

    self:createUI(params)
end

function TimedWelfare:createUI(params)
    local offsetY = 30
    local fontSize = 25

    -- 充值按钮
    local btnRecharge = ui.newButton({
        normalImage = "c_77.png",
        text        = TR("立即充值"),
        clickAction = function()
            params.rechargeHandler()
        end
    })
    btnRecharge:setPosition(params.size.width - 100, params.size.height - offsetY)
    self:addChild(btnRecharge, 1)

    -- 小点点
    local tmpSprite = cc.Sprite:create("jchd_4.png")
    tmpSprite:setPosition(25, params.size.height - offsetY)
    self:addChild(tmpSprite)
    local tmpLabel = ui.newLabel{
        text        = TR("活动倒计时:"),
        font        = _FONT_PANGWA,
        color       = ColorList.ccGold,
        size        = fontSize,
        x           = 195,
        y           = params.size.height - offsetY,
        needOutLine = true,
    }
    tmpLabel:setAnchorPoint(cc.p(1, 0.5))
    self:addChild(tmpLabel)

    -- 倒计时时间底图
    local tmpSprite = ui.newScale9Sprite("jchd_5.png")
    tmpSprite:setContentSize(cc.size(215, 36))
    tmpSprite:align(display.LEFT_CENTER, 200, params.size.height - offsetY)
    self:addChild(tmpSprite)

    -- 倒计时时间
    self.mEndTimeLabel = ui.newLabel({
        font  = _FONT_PANGWA,
        color = cc.c3b(0, 255, 255),
        size  = fontSize,
        x     = 215,
        y     = params.size.height - offsetY,
    })
    self.mEndTimeLabel:setAnchorPoint(cc.p(0, 0.5))
    self:addChild(self.mEndTimeLabel)

    self:onTimer()

    -- 底部偏移
    local offsetBottom = (params.size.height / 2 - 280) > 0 and (params.size.height / 2 - 280) or 0

    -- 背景底图
    local tmpSize = ui.getImageSize("xshd_5.png")
    local bgFrame = cc.Scale9Sprite:create("xshd_3.png")
    local bgFrameSize = cc.size(tmpSize.width + 30, 480)
    bgFrame:setPreferredSize(bgFrameSize)
    bgFrame:setAnchorPoint(cc.p(0, 0))
    bgFrame:setPosition(cc.p(5, 15 + offsetBottom))
    self:addChild(bgFrame, -1)

    -- 顶部图
    local tmpSprite = ui.newSprite("xshd_20.png")
    tmpSprite:setPosition(10, 470)
    tmpSprite:setAnchorPoint(cc.p(0, 1))
    bgFrame:addChild(tmpSprite)

    if params.id and params.extraInfo and WelfareActivity[params.id] then
        local subject, intro, moduleID = WelfareActivity[params.id](params.extraInfo)
        print(subject, intro, moduleID)

        -- 小点点
        local tmpSprite = cc.Sprite:create("jchd_45.png")
        tmpSprite:setPosition(30, bgFrameSize.height - 270)
        bgFrame:addChild(tmpSprite)
        local titleLabel = ui.newLabel{
            text        = subject,
            color       = cc.c3b(255, 212, 95),
            size        = 26,
            x           = 50,
            y           = bgFrameSize.height - 270,
            font        = _FONT_PANGWA,
            needOutLine = true,
        }
        titleLabel:setAnchorPoint(cc.p(0, 0.5))
        bgFrame:addChild(titleLabel)

        local introLabel = ui.newLabel{
            text        = intro,
            size        = 26,
            x           = 50,
            y           = bgFrameSize.height - 300,
            font        = _FONT_PANGWA,
            valign      = ui.TEXT_VALIGN_TOP,
            needOutLine = true,
            dimensions  = cc.size(params.size.width - 260, 100)
        }
        introLabel:setAnchorPoint(cc.p(0, 1))
        bgFrame:addChild(introLabel)

        local btnJump = ui.newButton{
            text = TR("立即前往"),
            normalImage = "c_7.png",
            position = cc.p(params.size.width - 100, bgFrameSize.height - 330),
            clickAction = function()
                ShowSubModule({
                    subModuleId = moduleID,
                })
            end
        }
        bgFrame:addChild(btnJump)
    end
end

function TimedWelfare:onTimer()
    if self.mEndTimeLabel then
        local tick = tickCache:getTick("TimedWelfare.EndDate")
        if tick > 0 then
            self.mEndTimeLabel:setString(formatTime(tick))
        elseif tick == 0 then
            self.mEndTimeLabel:setString(TR("已结束"))
        end
    end
end

return TimedWelfare
