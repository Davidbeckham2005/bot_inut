--[[
-- 文件名：LimittedTimedRecruitLayer.lua
-- 描述：限时招募模块
-- 创建人：zhangwei
-- 创建时间：2014.10.08
--]]

require("Config.TimedRecruitModel")
require("Config.TimedRecruitRankrewardModel")

local EquipmentCommon = require("Equipment.EquipmentCommon")
local Ctrl = require("Common.Ctrl")
local CacheData = require("Common.PlayerCacheData")

local LimittedTimedRecruitLayer = class("LimittedTimedRecruitLayer", function(params)
    local layer = CCNodeExtend.extend(require("Common.ModalColorLayer").new({
        bgImage         = "xshd_104.jpg",
        showPlayerAttrs = {ResourcetypeSub.eGold, ResourcetypeSub.eDiamond},
    }))

    layer:setNodeEventEnabled(true)
    return layer
end)

local timeTextColor = cc.c3b(90, 230, 230)

function LimittedTimedRecruitLayer:ctor(params)
    self.mSelectedEnumId = params and params.activityEnumId or nil
    self.mSelectedActivityItem = params and params.activityItem or nil
    self.handler = {}
    self.model = {
        config       = nil,
        list         = nil,
        rewards      = nil,
        duration     = 0,
        rank         = 0,
        credit       = 0,
        time         = 0,
        timeout      = 0,
        count        = 9,

        cost         = 280,
    }

    self:loadActivityData()

    self:createBgUI()
    self:initUI()

    self.mBaseData = {}

    self:requestSync()
end

function LimittedTimedRecruitLayer:loadActivityData( ... )
     self.activityId = ModuleSub.eTimedRecruit

    local activityInfo = NetworkResData:getTimedActivityOpenInfo(true, true)
    local recruitList = activityInfo and activityInfo[ModuleSub.eTimedRecruit] or {}
    local v = self.mSelectedActivityItem
    if not v and self.mSelectedEnumId then
    for _, item in pairs(recruitList) do
    local eid = (item.ExtraInfo and tonumber(item.ExtraInfo.ActivityEnumId)) or tonumber(item.ActivityId)
    if eid == tonumber(self.mSelectedEnumId) then
    v = item
    break
    end
    end
    end
    if not v then
    local _, firstV = next(recruitList)
    v = firstV
    end
    v = v or {
    ActivityId = self.mSelectedEnumId or 81,
    Name = TR("限时神将"),
    ExtraInfo = { ActivityEnumId = self.mSelectedEnumId or 81 },
    EndDate = 0,
    Xssx = 1,
    }
    local resolvedEnumId = (v.ExtraInfo and tonumber(v.ExtraInfo.ActivityEnumId)) or tonumber(self.mSelectedEnumId) or tonumber(v.ActivityId) or 81
    self.activityEnumId = resolvedEnumId
    self.ActivityEnumId = resolvedEnumId
        
    self.mActivityInfo = {
        id              = ModuleSub.eTimedRecruit,
        enumId          = v.ActivityId,
        name            = v.Name,
        extraInfo       = v.ExtraInfo or { ActivityEnumId = resolvedEnumId },
        endDate         = v.EndDate,
        order           = v.Xssx,
        player          = NetworkResData:getPlayerInfo(),
        parent          = self:getParent(),

        updateHandler   = function ( ... )
            self:refreshPlayerAttrs()
        end,
        rechargeHandler = function ( ... )
            game.replaceScene(require("Store.RechargeScene").new())
        end,
    }
end

function LimittedTimedRecruitLayer:onExit( ... )
    if self.scheID ~= nil then
        cc.Director:getInstance():getScheduler():unscheduleScriptEntry(self.scheID)
        self.scheID = nil
    end
end

function LimittedTimedRecruitLayer:createBgUI( ... )
    local titleBgSprite = ui.newScale9Sprite("xshd_35.png")
    titleBgSprite:setContentSize(cc.size(1050,60))
    titleBgSprite:setPosition(cc.p(self.mBgSize.width / 2,self.mBgSize.height - 35))
    self.mBgSprite:addChild(titleBgSprite)

    local titleLabel = ui.newLabel({
        text            = TR("限时神将"),
        color           = ColorList.ccGold,
        size            = 30,
        needOutLine     = true,
        font            = _FONT_PANGWA,
    })
    titleLabel:setPosition(cc.p(self.mBgSize.width / 2,self.mBgSize.height - 35))
    self.mBgSprite:addChild(titleLabel)

    for k,v in pairs(self.mPlayerAttrNodes) do
        if not tolua.isnull(v.sprite) then
            v.sprite:setPositionY(self.mBgSize.height - 35)
        end
    end
end

function LimittedTimedRecruitLayer:initUI()
    local parent = self.mBgSprite
    local parentSize = cc.size(self.mBgSize.width,self.mBgSize.height * 0.85)

    local model = self.model
    local handler = self.handler

     -- 活动时间小圆点
    local timeSpot = ui.newSprite("jchd_4.png")
    timeSpot:align(display.LEFT_CENTER, parentSize.width - 185, parentSize.height - 25)
    parent:addChild(timeSpot)

    local timeLabel = ui.newLabel({
        text        = TR("活动倒计时"),
        needOutLine = true,
        font        = _FONT_PANGWA,
        size        = 25,
        color       = ColorList.ccGold,
    })
    timeLabel:align(display.LEFT_CENTER, parentSize.width - 160, parentSize.height - 25)
    parent:addChild(timeLabel)

    -- 黑色底图
    local timeSprite = ui.newScale9Sprite("jchd_5.png")
    timeSprite:setContentSize(cc.size(190, 36))
    timeSprite:align(display.LEFT_CENTER, parentSize.width - 200, parentSize.height - 70)
    parent:addChild(timeSprite)

    self.activityTimeValue = ui.newLabel({
        text  = formatTime(model.time),
        font  = _FONT_PANGWA,
        color = timeTextColor,
        size  = 25,
    })
    self.activityTimeValue:align(display.LEFT_BOTTOM, 14, 3)
    timeSprite:addChild(self.activityTimeValue)

    -- 规则按钮
    local ruleBtn = ui.newButton{
        normalImage = "zh_4.png",
        position    = cc.p(parentSize.width - 110, parentSize.height - 150),
        clickAction = function()
            ui.showRole(self._rules)
        end,
    }
    parent:addChild(ruleBtn)

    -- 奖励预览按钮
    local normalImage
    if self.mActivityInfo.extraInfo.ActivityEnumId == 81 then
        normalImage = "xshd_59.png"
    elseif self.mActivityInfo.extraInfo.ActivityEnumId == 82 then
        normalImage = "xshd_60.png"
    elseif self.mActivityInfo.extraInfo.ActivityEnumId == 83 then
        normalImage = "xshd_116.png"
    else
      normalImage = "dwdh_11.png"
    end

    local rewardsBtn = ui.newButton({
        normalImage = normalImage,
        position    = cc.p(parentSize.width - 110, parentSize.height - 250),
        clickAction = function()
            self:showRewardsView()
        end
    })
    parent:addChild(rewardsBtn)

    local rankBtn = ui.newButton({
        normalImage = "c_50037.png",
        position    = cc.p(parentSize.width - 110,parentSize.height - 350),
        scale       = 0.8,
        clickAction = function ( ... )
            local list = (self.model and self.model.list) or {}
            table.sort(list,function ( l,r )
                return (l.Rank or 0) < (r.Rank or 0)
            end)

            local strList = {}
            for i,v in ipairs(list) do
                local str = string.format("%d.%s,%s:%d",v.Rank,v.PlayerName,TR("积分"),v.Credit)
                table.insert(strList,str)
            end

            ui.createVertScrollView("c_50039.png",function ( parent )
                ui.createVertListView(strList,parent)
            end)
        end
    })
    parent:addChild(rankBtn)

    local rankInfo = ccui.Scale9Sprite:create("jchd_5.png")
    rankInfo:setContentSize(cc.size(210, 36))
    rankInfo:setAnchorPoint(cc.p(0.5, 0.5))
    rankInfo:setPosition(parentSize.width - 110, 125)
    self.mBgSprite:addChild(rankInfo)

    local rankValue = ui.newLabel({
        text        = string.format(TR("我的排名:%d"),model.rank),
        size        = 18,
        color       = ColorList.ccGold,
        font        = _FONT_PANGWA,
        needOutLine = true,
    })
    rankValue:align(display.LEFT_CENTER, 5, 18)
    rankInfo:addChild(rankValue)

    handler.rank = function(to, from)
        if to <= 0 then
            rankValue:setString(string.format(TR("我的排名:%s"),TR("暂无")))
        else
            rankValue:setString(string.format(TR("我的排名:%d"),to))
        end
    end

    local creditValue = ui.newLabel({
        text        = string.format(TR("积分:%d"),model.credit),
        size        = 18,
        color       = ColorList.ccGold,
        font        = _FONT_PANGWA,
        needOutLine = true,
    })
    creditValue:align(display.RIGHT_CENTER, 195, 18)
    rankInfo:addChild(creditValue)

    handler.credit = function(to, from)
        creditValue:setString(string.format(TR("积分:%d"),to))
    end

    ------------- 祝福值相关显示 ----------------
    -- 显示祝福值 (Áp dụng ngay từ lượt quay đầu tiên: 1.0%/lượt + bảo hiểm cứng 100 lượt)
    self.blessIntro = ccui.Scale9Sprite:create("jchd_5.png")
    self.blessIntro:setContentSize(cc.size(210, 36))
    self.blessIntro:setAnchorPoint(cc.p(0.5, 0.5))
    self.blessIntro:setPosition(parentSize.width - 110, 85)
    self.mBgSprite:addChild(self.blessIntro)
    self.blessIntro:setVisible(true)

    -- 显示祝福值
    self.blessNum = ui.newLabel({
        text = "Bảo hiểm: 0/100 lượt",
        color = ColorList.ccGold,
        size = 18,
        font = _FONT_PANGWA,
        needOutLine = true,
    })
    self.blessNum:setAnchorPoint(cc.p(0.5, 0.5))
    self.blessNum:setPosition(cc.p(105, 18))
    self.blessIntro:addChild(self.blessNum)

    self.belssR = ui.newLabel({
        text = "1.0%/lượt (Bảo hiểm 100)",
        color = ColorList.ccGold,
        size = 17,
        font = _FONT_PANGWA,
        needOutLine = true,
        dimensions = cc.size(195,0)
    })
    self.belssR:setPosition(cc.p(105, -28))
    self.blessIntro:addChild(self.belssR)

    -------------------------------
    local outputLabel = ui.newLabel({
        text        = string.format(TR("再购买%d次必送橙将"), model.count),
        font        = _FONT_PANGWA,
        size        = 24,
        needOutLine = true,
    })
    outputLabel:setPosition(parentSize.width * 0.41, 130)
    self.mBgSprite:addChild(outputLabel, 2)

    handler.set_count = function(to, from)
        local text
        if to > 0 then
            text = string.format(TR("再购买%d次必送橙将"), to)
        else
            text = TR("本次必送橙将")
        end
        outputLabel:setString(text)
    end
    -------------------------------

     -- 充值按钮
    local rechargeBtn = ui.newButton({
        normalImage = "c_77.png",
        text        = TR("立即充值"),
        clickAction = function()
            self.mActivityInfo.rechargeHandler()
        end
    })
    rechargeBtn:setPosition(parentSize.width * 0.15, 45)
    self.mBgSprite:addChild(rechargeBtn, 1)

    ------------------ 免费招募 ------------------
    -- 倒计时
    self.timeValue = ui.newLabel({
        text        = string.format(TR("马上购买")),
        size        = 24,
        font        = _FONT_PANGWA,
        color       = cc.c3b(0, 200, 60),
        needOutLine = true,
    })
    self.timeValue:setPosition(parentSize.width * 0.41, 90)
    self.mBgSprite:addChild(self.timeValue)

    -- 免招募按钮
    local recruitBtn = ui.newButton({
        normalImage = "c_76.png",
        text        = TR("免费购买"),
        clickAction = function(sender, event)
            if self.model.time <= 0 then
                self:requestRecruit(1)
            else
                ui.showFlashView(TR("时间没到"))
            end
        end,
    })
    recruitBtn:setPosition(parentSize.width * 0.41, 45)
    self.mBgSprite:addChild(recruitBtn)
    -----------------------------------

    ------------- 钻石招募 -------------
    local scoreDescLabel = ui.newLabel({
        text        = TR("积分达到500,才能进入排行"),
        size        = 20,
        font        = _FONT_PANGWA,
        color       = ColorList.ccGreen,
        needOutLine = true,
    })
    scoreDescLabel:setPosition(cc.p(parentSize.width * 0.67, 130))
    self.mBgSprite:addChild(scoreDescLabel)

    local costLabel = ui.newLabel({
        text        = string.format("{%s}#00FF00%d", GetPlayerAttrImage(ResourcetypeSub.eDiamond), tonumber(model.cost) or 280),
        font        = _FONT_PANGWA,
        needOutLine = true,
        size        = 26,
    })
    costLabel:setAnchorPoint(cc.p(0.5, 0.5))
    costLabel:setPosition(cc.p(parentSize.width * 0.67, 90))
    self.mBgSprite:addChild(costLabel)

    handler.cost = function(to, from)
        costLabel:setString(string.format("{%s}#00FF00%d", GetPlayerAttrImage(ResourcetypeSub.eDiamond), tonumber(to) or 280))
    end

    local batchBtn = ui.newButton({
        normalImage = "c_76.png",
        text        = TR("购 买"),
        clickAction = function(sender, event)
            self:addChild(require("Store.BatchRecruitLayer").new{
                title        = TR("限时神将"),
                typeOnce     = 3,
                typeTen      = 30,
                outBestCount = self.model.count,
                from         = "限时", -- 此字段程序内部用，无需TR
                oneceConsume = {
                    resourcetypeSub = ResourcetypeSub.eDiamond,
                    modelId         = 0,
                    count           = self.model.cost,
                },
                tenConsume   = {
                    resourcetypeSub = ResourcetypeSub.eDiamond,
                    modelId         = 0,
                    count           = (self.model.cost == 280) and 2680 or (self.model.cost * 10),
                },
                callback     = function(type)
                    self:requestRecruit(type)
                end,
            })
        end,
    })
    batchBtn:setPosition(parentSize.width * 0.67, 45)
    self.mBgSprite:addChild(batchBtn)
    --------------------------------------

    ------------- 显示神将列表 -------------
    handler.show_heros = function(to, from)
        if not tolua.isnull(self._figure) then
            self._figure:removeFromParent()
        end

        self._figure = self:newFigureNode(to)
    end
end

-- 设置活动倒计时时间
--[[
params:
    activityTime: 活动倒计时时间
]]--
function LimittedTimedRecruitLayer:setActivityTime(activityTime)
    -- 设置活动时间
    local curTime2 = activityTime - math.floor(NetworkResData:getCurrentTime())
    if curTime2 > 0 then
        local absseconds = math.abs(curTime2)
        local second2 = math.floor(absseconds % 60)
        local minute2 = math.floor(absseconds / 60 % 60)
        local hour2 = math.floor(absseconds / 60 / 60 % 24)
        local day2 = math.floor(absseconds / 60 / 60 / 24)
        if day2 and day2 > 0 then
            self.activityTimeValue:setString(string.format(TR("%d天%02d:%02d:%02d"), day2, hour2, minute2, second2))
        else
            self.activityTimeValue:setString(string.format(TR("%02d:%02d:%02d"), hour2, minute2, second2))
        end
    else

    end
end

-- 设置倒计时时间
--[[
params:
    remainTime: 免费招募时间
]]--
function LimittedTimedRecruitLayer:setRemainTime(remainTime)
    -- 设置免费招募时间
    local curTime1 = remainTime - math.floor(NetworkResData:getCurrentTime())
    self.model.time = curTime1
    if curTime1 > 0 then
        -- 计算时间
        local absseconds = math.abs(curTime1)
        local second1 = math.floor(absseconds % 60)
        local minute1 = math.floor(absseconds / 60 % 60)
        local hour1 = math.floor(absseconds / 60 / 60)
        self.timeValue:setString(string.format(TR("%02d:%02d:%02d"), hour1, minute1, second1))
    else
        self.timeValue:setString(TR("马上购买"))
    end
end

function LimittedTimedRecruitLayer:newFigureNode(dataset)
    local parentSize = self.mBgSize
    local posY = 150

    local createInfo3 = {
        [1] = {point = cc.p(self.mBgSize.width * 0.15, posY),bg = "xshd_95.png"},
        [2] = {point = cc.p(self.mBgSize.width * 0.41, posY),bg = "xshd_96.png"},
        [3] = {point = cc.p(self.mBgSize.width * 0.67, posY),bg = "xshd_97.png"},
    }

    local createInfo2 = {
        [1] = {point = cc.p(self.mBgSize.width * 0.22, posY),bg = "xshd_95.png"},
        [2] = {point = cc.p(self.mBgSize.width * 0.60, posY),bg = "xshd_96.png"},
    }

    local createInfo = {}
    if #dataset == 2 then
        createInfo = createInfo2
    else
        createInfo = createInfo3
    end

    local node = cc.Node:create()
    self.mBgSprite:addChild(node)

    local clipSize = cc.size(920,self.mBgSize.height * 0.87)
    local clippingNode = ccui.Layout:create()
    clippingNode:setContentSize(clipSize)
    clippingNode:setClippingEnabled(true)
    node:addChild(clippingNode)
    
    for i,v in ipairs(createInfo) do
        if dataset[i] then
            local bgSprite = ccui.ImageView:create(v.bg)
            bgSprite:setAnchorPoint(cc.p(0.5,0))
            bgSprite:setPosition(cc.p(v.point.x,v.point.y + clipSize.height))
            clippingNode:addChild(bgSprite)

            bgSprite:setTouchEnabled(true)
            bgSprite:addTouchEventListener(function ( pSender,eventType )
                if eventType ~= ccui.TouchEventType.ended then
                    return
                end
                Ctrl.showItemInfo({
                    type = ResourcetypeSub.eHero,
                    id   = dataset[i].modelId,
                })
            end)

            local picName = dataset[i].pic
            if not picName or picName == "" then
            local fallbackPics = {
            [12011004] = "xshd_100",
            [12012005] = "xshd_98",
            [12013005] = "xshd_99",
            [12011002] = "xshd_101",
            [12012004] = "xshd_103",
            [12013003] = "xshd_102",
            [12015023] = "xshd_114",
            [12015022] = "xshd_115",
            [12011003] = "xshd_117",
            [12012003] = "xshd_118",
            [12013004] = "xshd_119",
            }
            picName = fallbackPics[dataset[i].modelId]
            end
            local hasBannerFile = false
            if picName and picName ~= "" then
            local fu = cc.FileUtils and cc.FileUtils:getInstance()
            if fu and fu.isFileExist then
            hasBannerFile = fu:isFileExist(picName .. ".png")
            else
            hasBannerFile = true
            end
            end
            if hasBannerFile then
            local heroSprite = ui.newSprite(picName..".png")
            heroSprite:setPosition(cc.p(bgSprite:getContentSize().width / 2,bgSprite:getContentSize().height / 2))
            bgSprite:addChild(heroSprite)
elseif dataset[i].modelId and figure and figure.createFigure then
local bgSize = bgSprite:getContentSize()
local clipCard = ccui.Layout:create()
clipCard:setContentSize(bgSize)
clipCard:setClippingEnabled(true)
bgSprite:addChild(clipCard)
figure.createFigure({
heroModelID = dataset[i].modelId,
parent      = clipCard,
position    = cc.p(bgSize.width / 2, bgSize.height * 0.16),
scale       = 0.52,
})
require("Config.HeroModel")
local hModel = HeroModel and HeroModel.items and HeroModel.items[dataset[i].modelId]
if hModel and hModel.name then
local nameBg = ui.newScale9Sprite("jchd_5.png")
nameBg:setContentSize(cc.size(math.min(bgSize.width - 14, 196), 34))
nameBg:setPosition(cc.p(bgSize.width / 2, 28))
bgSprite:addChild(nameBg, 5)
local nameLabel = ui.newLabel({
text        = hModel.name,
size        = 22,
color       = ColorList.ccGold,
font        = _FONT_PANGWA,
needOutLine = true,
})
nameLabel:setPosition(cc.p(bgSize.width / 2, 28))
bgSprite:addChild(nameLabel, 6)
end
end

            bgSprite:runAction(cc.Sequence:create(cc.DelayTime:create(0.1 * i),cc.EaseIn:create(cc.MoveTo:create(0.15,v.point),1)))
        end
    end
    return node
end

-- 显示奖励预览
function LimittedTimedRecruitLayer:showRewardsView(parent)
    if not self.model.rewards or #self.model.rewards == 0 then
        return
    end

    local function DIYCallback( bgSprite,bgSize )
        local viewSize = cc.size(bgSize.width * 0.9, bgSize.height * 0.9)
        local cellSize = cc.size(viewSize.width,viewSize.height * 0.33)
        
        local function createRewardNode(v)
            local item = ccui.Widget:create()
            item:setContentSize(cc.size(130,cellSize.height))

            local v = clone(v)
            local card = createCardNode({
                cardShowAttrs   = {
                    CardShowAttr.eBorder,
                    CardShowAttr.eName,
                    CardShowAttr.eLevel,
                    CardShowAttr.eDebris,
                    CardShowAttr.eNum},
                num             = v.count,
                isTouch         = true,
                resourceTypeSub = v.resourcetypeSub or v.resourceTypeSub,
                modelId         = v.modelId,
            })
            card:setPosition(cc.p(65,cellSize.height / 2 + 10))
            item:addChild(card)

            return item
        end

        local function cellHandler(parent, index, model)
            local rankMin = model.rankMin
            local rankMax = model.rankMax
            local rewards = AnalysisStrResList(model.resourceList)
        
            local icon = ui.newSprite("c_138.png")
            icon:setScale(0.7)
            icon:setPosition(75, cellSize.height / 2 + 10)
            parent:addChild(icon)

            local fmt = (rankMax == rankMin and "%s" or "%s~%s")
            local label = ui.newLabel{
                text        = string.format(fmt, rankMin, rankMax),
                color       = ColorList.ccGold,
                font        = _FONT_PANGWA,
                size        = 35,
                align       = display.CENTER,
                needOutLine = true,
            }
            label:setPosition(cc.p(65,cellSize.height / 2 + 10))
            parent:addChild(label)

            local lineSprite = ui.newSprite("c_19.png")
            lineSprite:setPosition(cellSize.width / 2,3)
            lineSprite:setScale(0.9)
            parent:addChild(lineSprite)
            
            local itemsMarigin = 0
            local list
            if #rewards > 3 then
                -- 奖励
                list = ccui.ListView:create()
                list:setBounceEnabled(true)
                list:setDirection(ccui.ScrollViewDir.horizontal)
            else
                list = cc.Node:create()
                local cnt = 0
                function list:pushBackCustomItem(item)
                    local itemSize = item:getContentSize()
                    item:setPosition(itemSize.width / 2 + (itemSize.width + itemsMarigin) * cnt, cellSize.height / 2)
                    list:addChild(item)
                    cnt = cnt + 1
                end
            end
    
            list:setContentSize(cc.size(420, cellSize.height))
            list:setAnchorPoint(cc.p(0, 0.5))
            list:setPosition(140, cellSize.height / 2)
            parent:addChild(list, 1)
    
            for _, v in ipairs(rewards) do
                local card = createRewardNode(v)
                list:pushBackCustomItem(card)
            end
        end
    
        local listview = ui.newListView({
            direction   = "vertical",
            viewSize    = viewSize,
            itemSize    = cellSize,
            cellHandler = cellHandler,
            margin      = 10,
        })
        listview:reloadData(self.model.rewards)
        listview:align(display.LEFT_BOTTOM, 50, 10)
    
        -- 置于顶端
        listview:forceDoLayout()
        listview:jumpToTop()
    
        bgSprite:addChild(listview)
    end

    local layer = require("Common.CommonPopLRLayer").new({
        title = "xshd_106.png",
        DIYCallback = DIYCallback,
    })
    self:addChild(layer) 
end

-- 刷新界面数据
function LimittedTimedRecruitLayer:refreshData(content)
    if type(content) ~= "table" then return end
    local saved = nil
    local model = self.model
    local handler = self.handler

    -- 配置枚举ID
    if content["ActivityEnumId"] then
        self.ActivityEnumId = content["ActivityEnumId"]
    end

    -- 排名
    saved = model.rank
    if content["MyRank"] ~= nil then
        model.rank = content["MyRank"]
    end
    handler.rank(model.rank or 0, saved)

    -- 积分
    saved = model.credit
    if content["MyCredit"] ~= nil then
        model.credit = content["MyCredit"]
    end
    handler.credit(model.credit or 0, saved)

    -- 必出次数
    saved = model.count
    if content["OutputHighHeroIntervalNum"] ~= nil then
        model.count = content["OutputHighHeroIntervalNum"]
    end
    handler.set_count(model.count or 9, saved)

    -- 积分排名
    if content["RankList"] then
        saved = model.list
        model.list = content["RankList"]
    end

    -- Bảo hiểm Tướng Đỏ (1.0%/lượt + bảo hiểm cứng 100 lượt từ lượt đầu tiên)
    self.bless = tonumber(content["BlessNum"]) or 0
    self.blessChance = tonumber(content["BlessR"]) or 1
    if self.blessIntro and not tolua.isnull(self.blessIntro) then
        self.blessIntro:setVisible(true)
    end
    local curPulls = math.max(0, math.min(100, math.floor(self.bless / 5)))
    if self.blessNum and not tolua.isnull(self.blessNum) then
        self.blessNum:setString(string.format("Bảo hiểm: %d/100 lượt", curPulls))
    end
    if self.belssR and not tolua.isnull(self.belssR) then
        self.belssR:setString("1.0%/lượt (Bảo hiểm 100)")
    end

    if content["EndTime"] then
        if content["EndTime"] then
            -- 设置倒计时
            if self.scheID ~= nil then
                cc.Director:getInstance():getScheduler():unscheduleScriptEntry(self.scheID)
                self.scheID = nil
            end
            self:setActivityTime(content["EndTime"])
            self:setRemainTime(content["CooledTime"])
            self.scheID = cc.Director:getInstance():getScheduler():scheduleScriptFunc(function()
                self:setActivityTime(content["EndTime"])
                self:setRemainTime(content["CooledTime"])
            end, 1, false)
        end
    end
end


function LimittedTimedRecruitLayer:openGoldHeroChoiceBox(recruitType)
    if self.mChoiceBoxLayer and not tolua.isnull(self.mChoiceBoxLayer) then
        return
    end
    local activityId = (self.mBaseData and self.mBaseData["ActivityEnumId"]) or self.ActivityEnumId or self.activityEnumId or self.mSelectedEnumId or 81
    local config = TimedRecruitModel and TimedRecruitModel.items and (TimedRecruitModel.items[activityId] or TimedRecruitModel.items[81])
    if not config then return end

    local layer = require("TimedActivity.TimedRecruitChoiceBoxLayer").new({
        outid          = config.goldHeroModelID,
        activityEnumId = activityId,
        recruit        = recruitType or self.lastRecruitType or 3,
        data           = self.mBaseData,
        onClaimed      = function()
            self.mChoiceBoxLayer = nil
            if self.mBaseData then
                self.mBaseData["DrawGoldHero"] = 1
            end
        end,
        callBack       = function(recruit)
            self:requestRecruit(recruit or self.lastRecruitType or 3)
        end,
    })
    self.mChoiceBoxLayer = layer
    local runningScene = display.getRunningScene()
    if runningScene and not tolua.isnull(runningScene) then
        runningScene:addChild(layer, 999)
    else
        self:addChild(layer, 999)
    end
end

-- 请求基本信息
function LimittedTimedRecruitLayer:requestSync()
    local targetEnumId = self.activityEnumId or self.mSelectedEnumId or 81
    self:newRequest({
        module   = "TimedRecruitInfo",
        method   = "GetTimedRecruitInfo",
        data     = {targetEnumId},
        callback = self.handleSync,
        context  = self,
    })
end

function LimittedTimedRecruitLayer:handleSync(ok, content)
    if not ok then return end
    self.mBaseData = content

    local saved = nil
    local model = self.model
    local handler = self.handler

    local activityId = content["ActivityEnumId"]
    self.activityEnumId = content["ActivityEnumId"]
    local config = TimedRecruitModel.items[activityId]

    -- 限时招募的model 信息
    model.config = config

    -- 招募花费
    saved = model.cost
    model.cost = config["recruitPrice"]
    handler.cost(model.cost, saved)

    -- 奖励列表
    local configlist = TimedRecruitRankrewardModel.items[activityId]
    local dataset = {}
    for _, v in pairs(configlist) do
        for _, w in pairs(v) do
            table.insert(dataset, w)
        end
    end
    table.sort(dataset, function(_a, _b)
        return _a["rankMin"] < _b["rankMin"]
    end)
    model.rewards = dataset  -- 保存列表

    require("Config.GoodsModel")
    local outChoiceBoxModel = GoodsModel.items[config.goldHeroModelID]
    if outChoiceBoxModel and outChoiceBoxModel.goodsOutputOddsCode then
        --产吹学员包含哪些
        require("Config.GoodsOutputRelation")
        local outgoods = GoodsOutputRelation.items[outChoiceBoxModel.goodsOutputOddsCode]
        if outgoods and #outgoods > 0 then
            local heros = {}

            for _, v in ipairs(outgoods) do
                table.insert(heros, {
                    modelId         = v.outputModelID,
                    pic             = v.pic,
                })
            end
            handler.show_heros(heros, saved) -- 创建学员
        end

        -- 规则
        local rules = {}
        table.insert(rules, string.format(TR("1.活动期间每次购买都有概率获得 [%s] ,%s"), outChoiceBoxModel.name, outChoiceBoxModel.intro))
        table.insert(rules, "2.Mỗi lần mua nhận 10 điểm tích lũy. Tỉ lệ ra Tướng Đỏ cố định 1.0%/lượt, bảo hiểm 100 lượt chắc chắn nổ 100% và tự reset về 0.")
        table.insert(rules,TR("3.积分达到500,才能进入排行哦~~"))
        table.insert(rules, string.format(TR("4.活动结束根据积分排名前20的玩家也会获得 [%s] "), outChoiceBoxModel.name))

        self._rules = rules
    end

    -- 刷新数据
    self:refreshData(content)

    if tonumber(content["DrawGoldHero"]) == 0 then
        self:openGoldHeroChoiceBox()
    end
end

-- 请求招募一次
function LimittedTimedRecruitLayer:requestRecruit(recruitType)
    if type(recruitType) ~= "number" then
        recruitType = self.lastRecruitType or 3
    end
    self.lastRecruitType = recruitType
    if self.mBaseData and tonumber(self.mBaseData["DrawGoldHero"]) == 0 then
        self:openGoldHeroChoiceBox(recruitType)
        return
    end
    local actId = self.activityEnumId or self.ActivityEnumId or self.mSelectedEnumId or 81
    local recCfg = TimedRecruitModel and TimedRecruitModel.items and (TimedRecruitModel.items[actId] or TimedRecruitModel.items[81])
    local unitPrice = (recCfg and recCfg.recruitPrice) or 280
    local needDiamond = nil
    if recruitType == 3 then
        needDiamond = unitPrice
    elseif recruitType == 30 then
        needDiamond = (unitPrice == 280) and 2680 or (unitPrice * 10)
    end

    if recruitType > 1 then
        if Ctrl.isItemEnough({type= ResourcetypeSub.eDiamond, count= needDiamond}) then
            self.lastRequestTimes = times or 1
            self:newRequest({
                module   = "TimedRecruitInfo",
                method   = "Recruit",
                data     = {recruitType, actId},
                callback = self.handleRecruit,
                context  = self,
            })
        end
    else
        self.lastRequestTimes = times or 1
        self:newRequest({
            module   = "TimedRecruitInfo",
            method   = "Recruit",
            data     = {recruitType, actId},
            callback = self.handleRecruit,
            context  = self,
        })
    end
end

function LimittedTimedRecruitLayer:handleRecruit(ok, content, rType)
    if not ok or type(content) ~= "table" then
        self:requestSync()
        return
    end

    self.mActivityInfo.updateHandler()

    -- 是否有奖励
    self.mBaseData = content["RecruitInfo"] or self.mBaseData
    local hasRwards = false
    for _, v in pairs(content.BaseGetGameResourceList or {}) do
        if v.Hero then
            hasRwards = true
            break
        end
    end

    local triggeredGold = (content["DrawGoldHero"] == 0)
        or (content["RecruitInfo"] and content["RecruitInfo"]["DrawGoldHero"] == 0)

    if hasRwards then
        local recruitType = rType or self.lastRecruitType or 3
        Ctrl.showRewardList(
            content,
            function(nextType)
            self:requestRecruit(nextType or recruitType)
            end,
            nil,
            self.mBaseData,
            self.ActivityEnumId
        )
    end
    if not hasRwards and triggeredGold then
        -- Only open directly on 1x Red Hero trigger (10x pull opens via RecruitResultLayer:isShowGodLayer once)
        self:openGoldHeroChoiceBox(rType or self.lastRecruitType or 3)
    end

    self:refreshData(self.mBaseData)
end

--- 请求领取抽到的神将选择包
function LimittedTimedRecruitLayer:requestDrawGoldHero(heroID)
    self:newRequest({
        module   = "TimedRecruitInfo",
        method   = "DrawGoldHero",
        data     = {heroID},
        callback = self.handleDrawGoldHero,
        context  = self,
    })
end

function LimittedTimedRecruitLayer:handleDrawGoldHero(ok, content)
    if not ok then return end

    local cache = CacheData:get("LimittedTimedRecruitLayer.refreshData" .. self.mActivityInfo.enumId)
    if not cache then
        Ctrl.showRewardList(content)
        return self:requestSync()
    end

    self.mActivityInfo.updateHandler()

    cache["DrawGoldHero"] = 1
    self:refreshData(cache)

    Ctrl.showRewardList(content, function()
        self:requestRecruit(true, self.lastRequestTimes)
    end)
end

function LimittedTimedRecruitLayer:newRequest( config )
    LoadingWait:begin(self)
    HttpRequest(config.module, config.method, config.data, function(retVal)
        LoadingWait:ends()
        local args = {}
        if config.context then table.insert(args, config.context) end

        if retVal then
            if retVal.Status == 0 then
                table.insert(args, true)
                table.insert(args, retVal.Value)
            else
                table.insert(args, false)
                table.insert(args, retVal.Status)
            end

            config.callback(unpack(args))
        else
            print("[error] no response")
        end
    end)
end

return LimittedTimedRecruitLayer
