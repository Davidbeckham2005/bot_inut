--[[
    文件名：RecruitResultLayer.lua
	描述：招募结果展示页
	创建人：shuaixitao
	创建时间：2014.08.6
-- ]]

require("Config.HeroRecruitModel")
require("Config.QualityModel")
require("Config.HeroModel")
require("Config.GoodsModel")

local scheduler = cc.Director:getInstance():getScheduler()

--- 招募类型枚举
local RecruitEnum = {
    normal      = 1,
    normalTen   = 10,
    good        = 2,
    excellent   = 3,
    excellentEx = 30
}

local ROW_COUNT  = 5

local RecruitResultLayer = class("RecruitResultLayer", function()
    local layer =  CCLayerExtend.extend(require("Common.ModalColorLayer").new({
        color4B       = cc.c4b(0, 0, 0, 200),
        bgImage       = "",
        closeBtnImage = ""
    }))
    local function onNodeEvent(event)
        if "enter" == event then
            if layer.onEnter then
                layer:onEnter()
            end
        elseif ("enterTransitionFinish" == event) and (layer.onEnterTransitionFinish) then
            layer:onEnterTransitionFinish()
        elseif "exit" == event then
            if layer.onExit then
                layer:onExit()
            end
        end
    end
    layer:registerScriptHandler(onNodeEvent)

    return layer
end)

function RecruitResultLayer:ctor(heroList, recruitType, callback, closeCallback, from, data, activityId)
    self.mIndex           = 1
    self.mTouchEnabled    = true
    self.mHeroList        = heroList
    self.mRecruitCallback = callback
    self.mCloseCallback   = closeCallback
    self.mRecruitType     = recruitType
    self.data             = data
    self.ActivityEnumId   = activityId

    self.mCloseBtn = ui.newButton({
        normalImage = "c_7.png",
        position    = Adapter.AutoPos(428, 50),
        text        = TR("关闭"),
        scale       = 0.85,
        clickAction = function()
            --- 新手引导逻辑
            local eventId = GuideMng:getGuideEventID(GuideMng.mainGuideId)
            if eventId == 105  -- 箭头指向召唤结算界面的关闭按钮
                or eventId == 1052 then -- 精灵引导指向召唤结算界面的关闭按钮（131）
--               or eventId == 131 then -- 精灵引导指向召唤结算界面的关闭按钮
                self:nextStep(eventId)
            end
            --- 新手引导逻辑结束

            if self.mCloseCallback then
                self.mCloseCallback()
            end

            if self.ActivityEnumId and not self.mShownGodLayer and ((self.data and tonumber(self.data.DrawGoldHero) == 0) or table.maxn(self.heroChoiceList) == 9) then
                self:isShowGodLayer(self.mRecruitCallback)
            end

            self:removeFromParent()
        end
    })
    self.mCloseBtn:setScale(Adapter.MinScale * 0.9)
    self:addChild(self.mCloseBtn)

    self.heroChoiceList = {}
    self.debrisList = {}

    local function dealHeroList( ... )
        -- 如果有hero
        if self.mHeroList[1].Hero and next(self.mHeroList[1].Hero) then
            for i, v in ipairs(self.mHeroList[1].Hero) do
                local tempData = clone(v)
                tempData.ModelId = v.HeroModelId
                tempData.TempModel = HeroModel.items[v.HeroModelId]
    
                table.insert(self.heroChoiceList, tempData)
            end
        end
    
        -- 如果有道具
        for _, v in ipairs(self.mHeroList[1].Goods or {}) do
            if v.GoodsModelId == 16060005 then
                table.insert(self.debrisList, v)
            else
                local tempModel = GoodsModel.items[v.GoodsModelId]
                for i = 1, v.Num do
                    local tempData = clone(v)
                    tempData.Num = 1
                    tempData.ModelId = v.GoodsModelId
                    tempData.TempModel = tempModel
    
                    table.insert(self.heroChoiceList, tempData)
                end
            end
        end
    
        -- 资质最牛逼的显示在后面
        table.sort(self.heroChoiceList, function ( l, r )
            return l.TempModel.quality < r.TempModel.quality
        end)

        -- 检查是否获得金币
        local coinCount = 0
        for _, v in pairs(self.mHeroList) do
            if v["PlayerAttr"] then
                for _, v in ipairs(v["PlayerAttr"]) do
                    if v.ResourceTypeSub == ResourcetypeSub.eGold then
                        coinCount = coinCount + v.Num
                    end
                end
            end
        end
        
        if coinCount > 0 then
            ui.showFlashView{
                parent      = self,
                image       = "",
                textSize    = 30,
                fontName    = _FONT_PANGWA,
                needOutLine = true,
                text        = string.format("{%s}%s", getDaibiImage(ResourcetypeSub.eGold, 0), coinCount)
            }
        end
    end

    if self.mHeroList and self.mHeroList.TempModel then
        self.heroChoiceList[1] = self.mHeroList
    else
        dealHeroList()
    end

    local buyCnt = #self.heroChoiceList > 1 and 10 or 1    
    -- 召唤消耗
    if self.mRecruitType then
        local tempModel = HeroRecruitModel.items[self.mRecruitType]
        local used = tempModel and tempModel.recruitUse and clone(AnalysisStrResList(tempModel.recruitUse)[1]) or {
            resourcetypeSub = ResourcetypeSub.eDiamond,
            modelId = 0,
            count = 280 * buyCnt,
        }

        if self.ActivityEnumId and TimedRecruitModel and TimedRecruitModel.items and TimedRecruitModel.items[self.ActivityEnumId] then
            local unitPrice = tonumber(TimedRecruitModel.items[self.ActivityEnumId].recruitPrice) or 280
            used = {
                resourcetypeSub = ResourcetypeSub.eDiamond,
                modelId         = 0,
                count           = (unitPrice == 280 and buyCnt == 10) and 2680 or (unitPrice * buyCnt),
            }
        elseif from ~= "store" and self.mRecruitType == RecruitEnum.excellentEx and not (HeroRecruitModel.items[self.mRecruitType]) then
            used = self:getRecruitConsume(RecruitEnum.excellent)
            used.count = used.count * 10
        end

        -- 如果是普通召唤，判断下道具是否足够
        if self.mRecruitType == RecruitEnum.normalTen and GetResourceCount(used.resourcetypeSub, used.modelId) < used.count then
            self.mRecruitType = RecruitEnum.normal

            -- 重新获取召唤消耗
            used = self:getRecruitConsume(self.mRecruitType)
        end

        -- 是否打折
        local priceSave = require("TimedActivity.WelfareData"):getRecruitHero()
        if priceSave
            and self.mRecruitType ~= RecruitEnum.normal     -- 非梦境召唤
            and self.mRecruitType ~= RecruitEnum.normalTen
            and from == "store"  then  -- 在召唤商城里显示(除此还可能在限时神将活动中显示)
            used.count = math.ceil(used.count * priceSave / 100)
        end

        -- 计算价格：统一显示实际消耗货币 (Kim Cương / Bùa Triệu Hồi)
        local tempStr = string.format("{%s}#00FF00%d", getDaibiImage(used.resourcetypeSub, used.modelId), tonumber(used.count) or buyCnt)

        -- 显示价格
        local tempCostLabel = ui.newLabel({
            text        = tempStr,
            font        = _FONT_PANGWA,
            size        = 24,
            needOutLine = true,
        })
        tempCostLabel:setAnchorPoint(cc.p(0.5, 0.5))
        tempCostLabel:setPosition(Adapter.AutoPos(688, 92))
        tempCostLabel:setScale(Adapter.MinScale)
        self:addChild(tempCostLabel)

    	local textStr = buyCnt > 1 and TR("再买十次") or TR("再买一次")
        local btnRecruit = ui.newButton({
            normalImage  = "c_7.png",
            position     = Adapter.AutoPos(688, 50),
            text         = textStr,
            fontSize     = 22,
            textColor    = ColorList.ccBtnText,
            outlineColor = ColorList.ccOutline,
            clickAction  = function()
                if used.resourcetypeSub == ResourcetypeSub.eDiamond then
                    local tempStr = string.format("Dùng {%s}#00FF00%d#000000 chiêu mộ #00FF00%d#000000 lần?", 
                        getDaibiImage(used.resourcetypeSub, used.modelId),
                        used.count,
                        buyCnt)
            
                    local tempLayer
                    tempLayer = require("Common.MessageBoxLayer").new({
                        bgImage          = "c_43.png",
                        content          = tempStr,
                        title            = TR("提示"),
                        leftBtnTitle     = TR("取消"),
                        rightBtnTitle    = TR("确定"),
                        leftBtnCallback  = function()
                            tempLayer:removeFromParent()
                        end,
                        rightBtnCallback = function()
                            if self.ActivityEnumId and not self.mShownGodLayer and ((self.data and tonumber(self.data.DrawGoldHero) == 0) or table.maxn(self.heroChoiceList) == 9) then
                                self:isShowGodLayer(self.mRecruitCallback)
                                self:removeFromParent()
                                return
                            end
                            local _ = self.mRecruitCallback and self.mRecruitCallback(self.mRecruitType)
                            self:removeFromParent()
                        end,
                    })
                    self:addChild(tempLayer, 50)
                else
                    local _ = self.mRecruitCallback and self.mRecruitCallback(self.mRecruitType)
                    self:removeFromParent()
                end
            end
        })
        btnRecruit:setScale(Adapter.MinScale * 0.9)
        self:addChild(btnRecruit)
    else
        self.mCloseBtn:setPosition(Adapter.AutoPos(1136 / 2, 60))
    end

    performWithDelay(self,function ( ... )
        -- 召唤十次
        if self.heroChoiceList and #self.heroChoiceList > 1 then
            self.mClickLayer = cc.Layer:create()
            self:addChild(self.mClickLayer)

            local function onTouchBegin(touch, event)
                return self.mTouchEnabled
            end

            local function onTouchEnd(touch, event)
                self.mTouchEnabled = false
            end

            local listener = cc.EventListenerTouchOneByOne:create()
            listener:registerScriptHandler(onTouchBegin, cc.Handler.EVENT_TOUCH_BEGAN)
            listener:registerScriptHandler(onTouchEnd, cc.Handler.EVENT_TOUCH_ENDED)

            local dispatcher = self.mClickLayer:getEventDispatcher()
            dispatcher:addEventListenerWithSceneGraphPriority(listener, self.mClickLayer)
    
            self:createTenRecruitUi()
            return
        else
            self:createRecruitUi()
        end
    
        -- 执行该页面当前的新手引导步骤, 为了让播放获得学员特效时不显示新手引导遮罩，需要中 createRecruitUi 函数调用之前调用
        self:executeGuide()
    end,0.01)
end

function RecruitResultLayer:onExit()
    self:closeScheduler()
end

function RecruitResultLayer:createResultCard(goods)
    local modelId = goods and (goods.HeroModelId or goods.ModelId)
    local isHero = modelId and HeroModel and HeroModel.items and HeroModel.items[modelId] ~= nil
    if isHero then
        local heroData = goods.HeroModelId and goods or { HeroModelId = modelId, ModelId = modelId }
        local heroCard = require("Common.CardNode").new({
            isBigCard       = true,
            isTouchEnabled  = true,
            onClickCallback = function()
                local heroInfoArg = { modelId = modelId, lv = heroData.Lv or 1, step = heroData.Step or 0 }
                if heroData.Id and NetworkResData and NetworkResData.getHeroList then
                    local list = NetworkResData:getHeroList(true, true)
                    if list and list[heroData.Id] then
                        heroInfoArg = heroData
                    end
                end
                self:addChild(require("Hero.HeroInforLayer").new(heroInfoArg), 10)
            end
        })
        heroCard:setHero(heroData, {
            CardShowAttr.eName,
            CardShowAttr.eHeroRace,
            CardShowAttr.eQuality,
            CardShowAttr.eStar,
        }, true)
        return heroCard, true
    end

    local tempCard = createCardNode({
        resourceTypeSub = goods and goods.ResourceTypeSub,
        modelId         = modelId,
        cardShowAttrs   = {CardShowAttr.eName, CardShowAttr.eBorder},
        isTouch         = true,
    })
    return tempCard, false
end

function RecruitResultLayer:showHeroCard(isShowDebrais, goods, hero, point, scale, callback)
    local tempCard, isHeroCard = self:createResultCard(goods)
    local buyCnt = (self.heroChoiceList and #self.heroChoiceList > 1) and 10 or 1
    local targetScale = isHeroCard and ((buyCnt == 1 and isShowDebrais) and 0.86 or 0.52) or 1
    tempCard:setPosition(point)
    tempCard:setScale(0)
    self:addChild(tempCard, 5)

    local cardSize = tempCard:getContentSize()

    if isShowDebrais then
        if next(self.debrisList) then
             --额外碎片
            local bg1 = ui.newSprite("c_129.png")
            bg1:setPosition(cc.p(cardSize.width * 0.5, isHeroCard and -50 or -80))
            tempCard:addChild(bg1)

            local bg1Size = bg1:getContentSize()
           
            local labelInfo = ui.newLabel({
                text        = TR("额外获得"),
                font        = _FONT_PANGWA,
                size        = 24,
                color       = ColorList.ccGold,
                needOutLine = true,
            })
            labelInfo:setPosition(cc.p(bg1Size.width * 0.4, bg1Size.height / 2))
            bg1:addChild(labelInfo)

            --碎片
            local cardDebrias = createCardNode({
                resourceTypeSub = self.debrisList[1].resourcetypeSub, 
                modelId         = self.debrisList[1].GoodsModelId,
                cardShowAttrs   = {CardShowAttr.eBorder,CardShowAttr.eDebris}, 
                isTouch         = true
            })
            cardDebrias:setScale(0.7)
            cardDebrias:setPosition(cc.p(bg1Size.width * 0.55, bg1Size.height / 2))
            bg1:addChild(cardDebrias)

            --碎片的数量
            local debriasNum = ui.newLabel({
                text        = string.format("x%d",self.debrisList[1].Num),
                font        = _FONT_PANGWA,
                size        = 24,
                color       = ColorList.ccGold,
                needOutLine = true,    
            })
            debriasNum:setPosition(cc.p(bg1Size.width * 0.65, bg1Size.height / 2))
            bg1:addChild(debriasNum)
        end
    end
    
    local sound = "sound_chouka1.mp3"
    local tmpEffectName = "effcet_ui_renwuzhaomu_a"
    local animationName = "animation"

    local tempModel = goods.TempModel or {}
    local quality = tonumber(tempModel.quality) or 10

    if quality == 13 then
        sound = "sound_chouka2.mp3"
        tmpEffectName =  "effcet_ui_renwuzhaomu_b"
        animationName = "zhaomu"
    elseif quality > 13 then
        sound = "sound_chouka2.mp3"
        tmpEffectName =  "effcet_ui_renwuzhaomu_c"
        animationName = "zhaomu"
    end

    ui.newEffect({
        parent          = self,
        effectName      = tmpEffectName,
        animation       = animationName,
        position        = point,
        loop            = false,
        scale           = 0.5 * scale,   
        startListener   = function()
            playEffect(sound)
        end,
        endListener = function ( ... )
        end,
    })

    local action = cc.Sequence:create( 
        cc.DelayTime:create(0.45),
        cc.CallFunc:create(function ( ... )
            if callback then
                callback()
            end
        end),
        cc.DelayTime:create(0.15),
        cc.ScaleTo:create(0.15, Adapter.MinScale * scale * targetScale),
        cc.CallFunc:create(function ( ... )
            if quality >= 13 then
                ui.newEffect({
                    parent = self,
                    scale = 0.5 * scale,
                    effectName = tmpEffectName,
                    animation = "chibang",
                    position = point,
                    loop = false,
                })
            end
        end))
    tempCard:runAction(action)
end

function RecruitResultLayer:createRecruitUi()
    --local hero = self.mHeroList[1].Hero[1]

    self:showHeroCard(true, self.heroChoiceList[1], nil, Adapter.AutoPos(1136 / 2, 360), 1)

    --if not HeroModel.items[hero.HeroModelId] then
    --    return
    --end

    --local heroStarLv = QualityModel.items[HeroModel.items[hero.HeroModelId].quality].starLV
    --if NetworkResData:moduleIsOpenInServer(ModuleSub.eVIP) and heroStarLv > 4 then
    --    if IPlatform:getInstance():getConfigItem("Wechat") == "true" then
    --        local btnWeChat = ui.newButton({
    --            normalImage = "c_7.png",
    --            position    = Adapter.AutoPos(568, 130),
    --            text        = TR("微信分享"),
    --            fontSize    = 22,
    --            textColor   = ColorList.ccBtnText,
    --            outlineColor = ColorList.ccOutline,
    --            clickAction = function()
    --               local ctrl = require("Common.Ctrl")
    --               ctrl.shareContent({
    --                   Platform = "WechatMoments",
    --                   Title    = TR("微信分享"),
    --                   Text     = TR("我刚刚在《妖の物语》里面招募到了1个橙色神将，你还等什么，快来一起战斗。")
    --               })
    --            end
    --        })
    --        self:addChild(btnWeChat)
    --    end
    --end
end

function RecruitResultLayer:closeScheduler()
    if self.mScheduleHandle  then
        scheduler:unscheduleScriptEntry(self.mScheduleHandle)
        self.mScheduleHandle = nil
    end
end

-- Hiển thị Tướng Đỏ vừa chọn trực tiếp vào ô thứ 10 trên bảng kết quả x10
function RecruitResultLayer:appendClaimedGoldHero(heroRow)
    if tolua.isnull(self) or type(heroRow) ~= "table" then
        return false
    end
    local modelId = heroRow.HeroModelId or heroRow.ModelId
    if not modelId or not (HeroModel and HeroModel.items and HeroModel.items[modelId]) then
        return false
    end

    local tempData = clone(heroRow)
    tempData.HeroModelId = modelId
    tempData.ModelId = modelId
    tempData.TempModel = HeroModel.items[modelId]

    table.insert(self.heroChoiceList, tempData)
    local slotIdx = table.maxn(self.heroChoiceList)
    local j = slotIdx % ROW_COUNT
    if j == 0 then j = ROW_COUNT end
    local x = 188 + (j - 1) * 190
    local y = 485 - math.floor((slotIdx - 1) / ROW_COUNT) * 255
    local pt = Adapter.AutoPos(x, y)

    self:showHeroCard(false, tempData, nil, pt, 1, function()
        if not tolua.isnull(self) then
            local glow = ui.newEffect({
                parent      = self,
                effectName  = "effect_ui_zhuangbei_beijingguang_hongcheng",
                animation   = "guang",
                position    = pt,
                scale       = 0.52 * Adapter.MinScale,
                loop        = true,
            })
            if glow and not tolua.isnull(glow) then
                glow:setLocalZOrder(4)
            end
        end
    end)
    return true
end

-- 是否显示神将页面
function RecruitResultLayer:isShowGodLayer(callBack)
    if self.mShownGodLayer then return end
    local activityId = self.ActivityEnumId
    local config = activityId and TimedRecruitModel and TimedRecruitModel.items and TimedRecruitModel.items[activityId]
    if not config then return end
    self.mShownGodLayer = true

    local layer = require("TimedActivity.TimedRecruitChoiceBoxLayer").new({
        outid       = config.goldHeroModelID,
        activityEnumId = activityId,
        recruit     = self.mRecruitType,
        data        = self.data,
        callBack    = callBack,
        onClaimed   = function(claimedHero)
            if not tolua.isnull(self) and self.heroChoiceList and table.maxn(self.heroChoiceList) == 9 then
                return self:appendClaimedGoldHero(claimedHero)
            end
            return false
        end,
    })
    local runningScene = display.getRunningScene()
    if runningScene and not tolua.isnull(runningScene) then
        runningScene:addChild(layer, 999)
    else
        self:addChild(layer, 10)
    end
end

function RecruitResultLayer:createTenRecruitUi( nextPlayEffect )
    if self.mTouchEnabled == false then
        for i = self.mIndex, table.maxn(self.heroChoiceList) do
            local j = i % ROW_COUNT
            if j == 0 then j = ROW_COUNT end

            local x = 188 + (j - 1) * 190
            local y = 485 - math.floor((i - 1) / ROW_COUNT) * 255

            local tempCard, isHeroCard = self:createResultCard(self.heroChoiceList[i])
            tempCard:setPosition(Adapter.AutoPos(x, y))
            tempCard:setScale((isHeroCard and 0.52 or 1.0) * Adapter.MinScale)
            self:addChild(tempCard, 5)

            local tempModel = self.heroChoiceList[i].TempModel or {}
            local q = tonumber(tempModel.quality) or 10

            local beiGuangEffectName
            if q >= 13 and q < 15 then
                beiGuangEffectName = "effect_ui_renwutupo_beijingguang"
            elseif q >= 15 then
                beiGuangEffectName = "effect_ui_zhuangbei_beijingguang_hongcheng"
            end

            if beiGuangEffectName then
                local bgGuang = ui.newEffect({
                    parent      = tempCard,
                    effectName  = beiGuangEffectName,
                    animation   = "guang",
                    position    = cc.p(tempCard:getContentSize().width / 2, tempCard:getContentSize().height / 3),
                    loop        = true,
                })
                bgGuang:setLocalZOrder(-5)
            end

            if nextPlayEffect then
                self.mTouchEnabled = true
                self.mIndex = self.mIndex + 1
                self:createTenRecruitUi()
                return
            end
        end

        if self.ActivityEnumId and ((self.data and self.data.DrawGoldHero == 0) or table.maxn(self.heroChoiceList) == 9) then
            self:isShowGodLayer(self.mRecruitCallback)
        end
        return
    end

    if next(self.debrisList) then
        --额外碎片
        local labelInfo = ui.newLabel({
            text        = TR("额外获得"),
            font        = _FONT_PANGWA,
            size        = 24,
            color       = ColorList.ccGold,
            needOutLine = true,
        })
        labelInfo:setPosition(Adapter.AutoPos(830, 50))
        labelInfo:setScale(0.6 * Adapter.MinScale)
        self:addChild(labelInfo)

        --碎片
        local cardDebrias = createCardNode({
            resourceTypeSub = self.debrisList[1].resourcetypeSub, 
            modelId         = self.debrisList[1].GoodsModelId,
            cardShowAttrs   = {CardShowAttr.eBorder,CardShowAttr.eDebris}, 
            isTouch         = true
        })
        cardDebrias:setScale(0.7)
        cardDebrias:setPosition(Adapter.AutoPos(900, 50))
        cardDebrias:setScale(0.6 * Adapter.MinScale)
        self:addChild(cardDebrias)

        --碎片的数量
        local debriasNum = ui.newLabel({
            text        = string.format("x%d", self.debrisList[1].Num),
            font        = _FONT_PANGWA,
            size        = 24,
            color       = ColorList.ccGold,
            needOutLine = true,    
        })
        debriasNum:setPosition(Adapter.AutoPos(940, 50))
        debriasNum:setScale(0.6 * Adapter.MinScale)
        self:addChild(debriasNum)
    end

    if self.mIndex > table.maxn(self.heroChoiceList) then
        if self.ActivityEnumId and ((self.data and self.data.DrawGoldHero == 0) or table.maxn(self.heroChoiceList) == 9) then
            self:isShowGodLayer(self.mRecruitCallback)
        end
        return
    end

    local j = self.mIndex % ROW_COUNT
    if j == 0 then j = ROW_COUNT end
    local x = 188 + (j - 1) * 190
    local y = 485 - math.floor((self.mIndex - 1) / ROW_COUNT) * 255

    local tempData = self.heroChoiceList[self.mIndex]
    if (tonumber(tempData.TempModel and tempData.TempModel.quality) or 0) >= 15 then
        local layer = require("Store.RecruitResultLayer").new(tempData, nil, nil, function()
                if not tolua.isnull(self) then
                    self.mTouchEnabled = false
                    self:createTenRecruitUi(true)
                end
            end)

        if not tolua.isnull(self:getParent()) then
            self:getParent():addChild(layer)
        else
            local curScene = cc.Director:getInstance():getRunningScene()
            curScene:addChild(layer, 9)
        end
    else
        self:showHeroCard(false, tempData, hero, Adapter.AutoPos(x, y), 1, function ( ... )
            self.mIndex = self.mIndex + 1
            self:createTenRecruitUi()
        end)
    end
end

function RecruitResultLayer:getRecruitConsume(type)
	for k,v in pairs(HeroRecruitModel.items) do
		if k == type then
			local retsList = AnalysisStrResList(v.recruitUse)
			return  retsList[1]
		end
	end
end

-- 播放待机的音效
function RecruitResultLayer:playHeroEffect(card, heroModelId)
    if self.mHeroEffectSprite then
        self.mHeroEffectSprite:setVisible(false)
    end
    if self.mHeroSoundId then
        stopEffect(self.mHeroSoundId)
        self.mHeroSoundId = nil
    end

    local tempModel = HeroModel.items[heroModelId]
    if tempModel then
        if tempModel.staySound and tempModel.staySound ~= "" then
            local tempStr = string.format("%s.mp3", tempModel.staySound)
            self.mHeroSoundId = playEffect(tempStr)
        end
        -- 显示音效对应都文字和文字背景
        if tempModel.chatText and tempModel.chatText ~= "" then
            if not self.mHeroEffectSprite then
                self.mHeroEffectSprite = cc.Sprite:create("dw_15.png")
                self.mHeroEffectSprite:setAnchorPoint(cc.p(0, 0))
                self.mHeroEffectSprite:setPosition(cc.p(card:getContentSize().width * 0.7, card:getContentSize().height * 0.7))
                card:addChild(self.mHeroEffectSprite, 16)
            end
            if not self.mHeroEffectLabel then
                local tempSize = ui.getImageSize("dw_15.png")
                self.mHeroEffectLabel = ui.newLabel({
                    text        = "",
                    font        = _FONT_DEFAULT,
                    size        = 18,
                    color       = ColorList.ccBlack,
                    align       = ui.TEXT_ALIGN_LEFT,
                    valign      = ui.TEXT_VALIGN_CENTER,
                    dimensions  = cc.size(tempSize.width * 0.75, tempSize.height * 0.75)
                })
                self.mHeroEffectLabel:setPosition(cc.p(tempSize.width * 0.53, tempSize.height / 2))
                self.mHeroEffectSprite:addChild(self.mHeroEffectLabel)
            end

            self.mHeroEffectLabel:setString("    " .. tempModel.chatText)
            self.mHeroEffectSprite:stopAllActions()
            self.mHeroEffectSprite:setOpacity(255)
            self.mHeroEffectSprite:setScale(0.1)

            local array = {
                cc.Show:create(),
                cc.ScaleTo:create(0.2, 1.2),
                cc.ScaleTo:create(0.1, 0.8),
                cc.ScaleTo:create(0.1, 1),
                cc.DelayTime:create(2),
                cc.FadeOut:create(0.5),
                cc.Hide:create(),
            }
            self.mHeroEffectSprite:runAction(cc.Sequence:create(array))
        end
    end
end

-- =============================== 新手引导相关逻辑 ============================
--- 执行该页面当前的引导步骤
function RecruitResultLayer:executeGuide()
    -- 获取强制引导的当前步骤的eventId
    local eventId = GuideMng:getGuideEventID(GuideMng.mainGuideId)
    print("eventId:", eventId)
    if eventId == 105  -- 箭头指向召唤结算界面的关闭按钮
            or eventId == 1052 then -- 精灵引导指向召唤结算界面的关闭按钮（131）
--            or eventId == 131 then -- 精灵引导指向召唤结算界面的关闭按钮

        if self.mGuideLayer then
            self.mGuideLayer:setGuideInfo({
                eventID = eventId,
                getCrystalRectCb = handler(self, self.getGuideCrystalRect),
                getClickRectCb = handler(self, self.getClickRect),
                getHintPosCb = handler(self, self.getHintPos),
                nextStepCb = handler(self, self.nextStep),
            })
        else
            self.mGuideLayer = require("Guide.GuideLayer").new({
                eventID = eventId,
                getCrystalRectCb = handler(self, self.getGuideCrystalRect),
                getClickRectCb = handler(self, self.getClickRect),
                getHintPosCb = handler(self, self.getHintPos),
                nextStepCb = handler(self, self.nextStep),
            })
            self.mGuideLayer:setPosition(cc.p(0, 0))
            self:addChild(self.mGuideLayer, 255)
        end

        return
    end

    -- 如果当前步骤没有在该页面内，则不需要引导页面对象了
    if self.mGuideLayer then
        self.mGuideLayer:removeFromParent()
        self.mGuideLayer = nil
    end
end

--- 获取引导的透明区域
--[[
-- 参数：
    eventId：事件ID
 ]]
function RecruitResultLayer:getGuideCrystalRect(eventId)
    if eventId == 105 then -- 箭头指向召唤结算界面的关闭按钮
        return getControlWorldSpaceRect(self.mCloseBtn)
    elseif eventId == 1052 then -- 精灵引导指向召唤结算界面的关闭按钮（131）
        return getControlWorldSpaceRect(self.mCloseBtn)
--    elseif eventId == 131 then -- 精灵引导指向召唤结算界面的关闭按钮
--        return getControlWorldSpaceRect(self.mCloseBtn)
    end

    return cc.rect(0, 0, 0, 0)
end

--- 获取引导的点击区域
--[[
-- 参数：
    eventId：事件ID
 ]]
function RecruitResultLayer:getClickRect(eventId)
    if eventId == 105 then -- 箭头指向召唤结算界面的关闭按钮
        return getControlWorldSpaceRect(self.mCloseBtn)
    elseif eventId == 1052 then -- 精灵引导指向召唤结算界面的关闭按钮（131）
        return getControlWorldSpaceRect(self.mCloseBtn)
--    elseif eventId == 131 then -- 精灵引导指向召唤结算界面的关闭按钮
--        return getControlWorldSpaceRect(self.mCloseBtn)
    end

    return cc.rect(0, 0, 0, 0)
end

-- 获取提示位置
function RecruitResultLayer:getHintPos(eventId)
    if eventId == 105 or eventId == 1052 then
        return Adapter.AutoPos(260, 400), true
    end
end

--- 执行下一步引导
--[[
-- 参数：
    eventId：事件ID
 ]]
function RecruitResultLayer:nextStep(eventId)
    GuideMng:addGuideOrdinal(GuideMng.mainGuideId)
    --    GuideMng:setGuideOrdinal(GuideMng.mainGuideId, 2)

    self:executeGuide()
end

return RecruitResultLayer

