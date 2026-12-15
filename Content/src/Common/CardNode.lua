--[[
    文件名：CardNode
	描述：卡牌显示对象，可以创建主将大卡、主将小卡、装备大卡、装备小卡、道具、商品...
	创建人：liaoyuangang
	创建时间：2014.03.11
--]]

-- 卡牌需要显示属性的枚举
CardShowAttr = {
    eBorder     = -2, -- 卡牌资质框
    eSunshine   = -1, -- 光芒效果
    eAddMark    = 0, -- 空卡牌的加号标识
    eSelected   = 1, -- 选中标识
    eSynthetic  = 2, -- 可合成标识
    eBattle     = 3, -- 已上阵标识
    eName       = 4, -- 卡牌的名称或学员属性名称
    eNum        = 5, -- 数量
    eDebris     = 6, -- 碎片标识
    eNewCard    = 7, -- 新卡牌标识
    eLevel      = 8, -- 卡牌强化等级
    eStep       = 9, -- 卡牌进阶等级
    eStar       = 10, -- 卡牌星星
    eQuality    = 11, -- 显示资质
    eHeroRace   = 12,-- 阵营标识
    eRebirth    = 13,-- 转生等级
    eRank       = 14,    -- 跨服战排位
    eScore      = 15,    -- 阵决积分
    eZhenJueType = 16, --阵决类型
    eLayer      = 17, -- 宠物天赋层数
    eChipType   = 18,  -- 飞行器的技能类型
    eDemon      = 19, -- 15以上的将的妖化
    eZhenJueStep = 20, --阵决进阶数
}

--[[
--
 ]]
local CardNode = class("CardNode", function()
    return ccui.Layout:create()
end)

local shareTextureCache = cc.Director:getInstance():getTextureCache()

-- 大卡的默认大小的参考图片
local defBigSizeRef = "c_88.png"
-- 小卡的默认大小的参考图片
local defSmallSizeRef = "c_92.png"

--[[
-- params参数说明
    {
        isBigCard = false,      -- 是否是大卡显示
        width = 100,            -- 显示区域的宽度
        height = 100,           -- 显示区域的高度
        isTouchEnabled = true,  -- 卡牌是否可以点击
        nameNeedShadow = true,  -- 名字是否需要阴影
        nameNeedOutline = false,-- 名字是否需要描边
        superHeroNeedEffect = true, -- 神将是否需要溜边效果，默认为true
        -- ============= 回调函数 ============
        onClickCallback = nil,  -- 点击事件回调
        onLongClickCallBack = nil  -- 长按事件
        onLongOverCallBack = nil   --长按完的回调函数
        onTouchBegin = nil,     -- 触摸事件开始
        onTouchMoved = nil,     -- 触摸事件移动
        onTouchEnd = nil,       -- 触摸事件结束
    }
]]--
function CardNode:ctor(params)
    if not params then params = NULL end

    self:setCascadeOpacityEnabled(true)

    self.mIsBigCard = params.isBigCard
    self.mIsTouchEnabled = params.isTouchEnabled

    self.mNameNeedShadow = params.nameNeedShadow
    self.mNameNeedOutline = params.nameNeedOutline
    self.mWidth = params.width or 100
    self.mHeight = params.height or 100
    self.mSuperHeroNeedEffect = params.superHeroNeedEffect ~= false

    self.onClickCallback = params.onClickCallback
    self.onTouchBegin = params.onTouchBegin
    self.onTouchMoved = params.onTouchMoved
    self.onTouchEnd = params.onTouchEnd
    self.onLongClickCallBack = params.onLongClickCallBack
    self.onLongOverCallBack = params.onLongOverCallBack

    self:setAnchorPoint(cc.p(0.5, 0.5))
    self:ignoreAnchorPointForPosition(false)

    -- 显示卡牌属性的控件列表，以枚举 CardShowAttr 中的值作为下标
    self.mShowAttrControl = {}

    self:setContentSize(cc.size(self.mWidth, self.mHeight))
    self:setOnTouch()
end

--- 根据资源类型和模型Id以及数量设置卡牌内容
--[[
-- 参数 params 中每个字段为：
    {
        isBigCard = nil,    -- 是否是大卡显示
        resourceTypeSub = nil, -- 资源类型
        modelId = nil,  -- 模型Id
        num = nil, -- 资源数量
        cardShowAttrs = {}, -- 卡牌上需要显示的属性，枚举 CardShowAttr 值的集合
        instanceData = {}, -- 卡牌的具体数据（学员、装备、道具、碎片、主角技能、星宿等在缓存中的数据）
        specialName = nil, -- 卡牌的特殊名字，比如主角卡槽的学员名字为玩家名字
        fashionModelId = nil, -- 时装模型ID，如果玩家穿戴了时装，主角形象需要使用时装的形象
        PVPInterLv = nil,    --跨服排位
    }

-- 返回值，需要显示属性控件列表，用枚举 CardShowAttr 值作为下标，格式为：
    {
        [CardShowAttr值] = {
            sprite = nil,   -- 如果属性有图片标识或背景，则用这个字段存放 CCSprite
            label = nil,    -- 如果属性需要文字显示，则用这个字段存放显示文字的label
            node = nil,     -- 如果属性需要多个控件表示（比如星级），则多个控件会放在一个node上，
        }
    }
 ]]
function CardNode:setCardData(params)
    if not params then return self.mShowAttrControl end
    self:setIsBigCard(params.isBigCard)
    local resType = params.resourceTypeSub or params.resourcetypeSub
    if not resType then return end

    if resType == ResourcetypeSub.eHero then    -- "学员"
        if params.instanceData and params.instanceData.HeroModelId then
            self:setHero(params.instanceData, params.cardShowAttrs, params.isBigCard, params.specialName, params.fashionModelId, params.PVPInterLv)
        else
            self:setHero({HeroModelId = params.modelId, Num = params.num}, params.cardShowAttrs, params.isBigCard, params.specialName, params.fashionModelId, params.PVPInterLv)
        end
    elseif ResourceSubIsEquip(resType) then  -- 装备
        if params.instanceData and params.instanceData.EquipModelId then
            self:setEquipment(params.instanceData, params.cardShowAttrs)
        else
            self:setEquipment({EquipModelId = params.modelId, Num = params.num}, params.cardShowAttrs)
        end
    elseif ResourceSubIsTreasure(resType) then  -- "兵书" 或 "战马"
        if params.instanceData and params.instanceData.TreasureModelId then
            self:setTreasure(params.instanceData, params.cardShowAttrs)
        else
            self:setTreasure({TreasureModelId = params.modelId, Num = params.num}, params.cardShowAttrs)
        end
    elseif ResourceSubIsGoods(resType, true) 
        or resType == ResourcetypeSub.eNewZhenJueDebris 
        or resType == ResourcetypeSub.eDemonFashionDebris then   -- 包含学员碎片和装备碎片的goods
            if params.instanceData and params.instanceData.GoodsModelId then
                self:setGoods(params.instanceData, params.cardShowAttrs)
            else
                self:setGoods({GoodsModelId = params.modelId, Num = params.num}, params.cardShowAttrs)
            end
    elseif ResourceSubIsTresureDebris(resType) then    -- "兵书碎片" 或 "战马碎片"
        if params.instanceData and params.instanceData.TreasureDebrisModelId then
            self:setTreasureDebris(params.instanceData, params.cardShowAttrs)
        else
            self:setTreasureDebris({TreasureDebrisModelId = params.modelId, Num = params.num}, params.cardShowAttrs)
        end
    elseif resType == ResourcetypeSub.eFashionClothes then  -- 时装
        if params.instanceData and params.instanceData.HeroFashionModelId then
            self:setHeroFashion(params.instanceData, params.cardShowAttrs)
        else
            self:setHeroFashion({HeroFashionModelId = params.modelId, Num = params.num}, params.cardShowAttrs)
        end
    elseif resType == ResourcetypeSub.eGem then  -- 宝石
        if params.instanceData and params.instanceData.ModelId then
            self:setGem(params.instanceData, params.cardShowAttrs)
        else
            self:setGem({ModelId = params.modelId, Num = params.num}, params.cardShowAttrs)
        end
    elseif resType == ResourcetypeSub.ePet then  -- 宠物
        if params.instanceData and params.instanceData.ModelId then
            self:setPet(params.instanceData, params.cardShowAttrs)
        else
            self:setPet({ModelId = params.modelId, Num = params.num}, params.cardShowAttrs)
        end
    elseif resType == ResourcetypeSub.ePetDebris then  -- 宠物碎片
        if params.instanceData and params.instanceData.ModelId then
            self:setPetDebris(params.instanceData, params.cardShowAttrs)
        else
            self:setPetDebris({ModelId = params.modelId, Num = params.num}, params.cardShowAttrs)
        end
    elseif resType == ResourcetypeSub.eWarfareSpirit then
        if params.instanceData and params.instanceData.ModelId then
            self:setWarfare(params.instanceData, params.cardShowAttrs)
        else
            self:setWarfare({ModelId = params.modelId, Num = params.num}, params.cardShowAttrs)
        end
    elseif ResourceSubIsCharge(resType) then  --代金劵
        if params.instanceData and params.instanceData.GoodsModelId then
            self:setGoods(params.instanceData, params.cardShowAttrs)
        else
            self:setGoods({GoodsModelId = params.modelId, Num = params.num}, params.cardShowAttrs)
        end
    elseif resType == ResourcetypeSub.eRebornGoods then -- 转身材料
        if params.instanceData and params.instanceData.ModelId then
            self:setRebornGoods(params.instanceData, params.cardShowAttrs)
        else
            self:setRebornGoods({ModelId = params.modelId, Num = params.num}, params.cardShowAttrs)
        end
    elseif resType == ResourcetypeSub.ePvpMagic then
        if params.instanceData and params.instanceData.ModelId then
            self:setPvpMagic(params.instanceData, params.cardShowAttrs)
        else
            self:setPvpMagic({ModelId = params.modelId, Num = params.num}, params.cardShowAttrs)
        end
    elseif resType == ResourcetypeSub.eNewZhenJue then
        if params.instanceData and params.instanceData.ModelId then
            self:setZhenJue(params.instanceData, params.cardShowAttrs)
        else
            self:setZhenJue({ModelId = params.modelId, Num = params.num}, params.cardShowAttrs)
        end
    elseif resType == ResourcetypeSub.eChip then
        if params.instanceData and (params.instanceData.ModelId or params.instanceData.ChipModelId) then
            self:setChip(params.instanceData, params.cardShowAttrs)
        else
            self:setChip({ModelId = params.modelId, Num = params.num}, params.cardShowAttrs)
        end
    elseif resType == ResourcetypeSub.eDemonFashion then
        if params.instanceData and (params.instanceData.ModelId) then
            self:setDemonFashion(params.instanceData, params.cardShowAttrs)
        else
            self:setDemonFashion({ModelId = params.modelId, Num = params.num}, params.cardShowAttrs)
        end
    elseif resType == ResourcetypeSub.eGodIndiaSmall then
        if params.instanceData and (params.instanceData.ModelId) then
            self:setGodIndiaSmall(params.instanceData, params.cardShowAttrs)
        else
            self:setGodIndiaSmall({ModelId = params.modelId, Num = params.num}, params.cardShowAttrs)
        end
    elseif resType == ResourcetypeSub.eGodIndiaBig then
        if params.instanceData and (params.instanceData.ModelId) then
            self:setGodIndiaBig(params.instanceData, params.cardShowAttrs)
        else
            self:setGodIndiaBig({ModelId = params.modelId, Num = params.num}, params.cardShowAttrs)
        end
        
    else
        self:setPlayerAttr({ResourceTypeSub = resType, Num = params.num}, params.cardShowAttrs)
    end

    return self.mShowAttrControl
end

--- 设置卡牌为主将
--[[
-- 参数:
    heroInfo: 学员属性数据，其中的字段为：
        {
            Id = "",       -- 实例Id(可选参数)，
            HeroModelId = 12010001, -- 模型Id(如果该字段为nil或为0，表示空卡牌)
            Lv = 1, -- 等级
            Step = 1, -- 品阶
            ...

            --- 特殊字段
            Num = 0,   -- 没有具体实例Id的情况下可以传入数量
        },

    cardShowAttrs: 卡牌上需要显示的属性，枚举 CardShowAttr 值的集合
    isBigCard = nil,    -- 是否是大卡显示
    specialHeroName = nil, -- 特殊武将的名称，比如主角的名称是玩家名
    fashionModelId = nil,  -- 主角上穿戴的时装
    PVPInterLv = nil,     --跨服战排位框


-- 返回值，需要显示属性控件列表，用枚举 CardShowAttr 值作为下标，格式为：
    {
        [CardShowAttr值] = {
            sprite = nil,   -- 如果属性有图片标识或背景，则用这个字段存放 CCSprite
            label = nil,    -- 如果属性需要文字显示，则用这个字段存放显示文字的label
            node = nil,     -- 如果属性需要多个控件表示（比如星级），则多个控件会放在一个node上，
        }
    }
 ]]
function CardNode:setHero(heroInfo, cardShowAttrs, isBigCard, specialHeroName, fashionModelId, PVPInterLv)
    self:setIsBigCard(isBigCard)
    if not heroInfo or not heroInfo.HeroModelId then
        return self.mShowAttrControl
    end

    local tempModel = HeroModel.items[heroInfo.HeroModelId]
    if tempModel and tempModel.specialType ~= 255 then   -- 如果不是主角类型则该参数失效
        fashionModelId = nil
    end

    if not tempModel then
        -- 表示使用男头像或女头像
        if heroInfo.HeroModelId == 0 or heroInfo.HeroModelId == 1 then
            self:setSubControlVisible(false)
            local tempStr = getPlayerHeadImg(ModelIdIsValid(fashionModelId) and fashionModelId or heroInfo.HeroModelId)
            self:setCardContentSize(tempStr)
            self:setCardImage(tempStr)
            if type(cardShowAttrs) == "table" then
                for inex, item in pairs(cardShowAttrs) do
                    if item == CardShowAttr.eBorder then -- 卡牌资质框
                        self:setCardBorder(17)
                    elseif item == CardShowAttr.eSunshine then  -- 光芒效果
                        self:setSunshine(17)
                    elseif item == CardShowAttr.eSelected then
                        self:setSelectedImg()
                    end
                end
            end
            -- 如果调用者之前已经设置过透明度，需要重新调用一次
            if self.mOpacity then
                self:setOpacity(self.mOpacity)
            end
            return self.mShowAttrControl
        end
        return self.mShowAttrControl
    end
    self:setSubControlVisible(false)

    -- 默认需要显示资质框
    if not cardShowAttrs then
        cardShowAttrs = {CardShowAttr.eBorder, CardShowAttr.eName, CardShowAttr.eHeroRace}
    end

    -- 神将时装
    local tempDemonFashionModelId
    if heroInfo.DemonFashionModelId and ModelIdIsValid(heroInfo.DemonFashionModelId) then
        tempDemonFashionModelId = heroInfo.DemonFashionModelId
    end

    local cardImg = defBigSizeRef
    if self.mIsBigCard then
        self:setCardContentSize(defBigSizeRef) -- 资质框图片的大小

        if fashionModelId and ModelIdIsValid(fashionModelId) then
            self:setCardSpine({HeroFashionModelId = fashionModelId, FallbackHeroModelId = heroInfo.HeroModelId})
        elseif tempDemonFashionModelId and ModelIdIsValid(tempDemonFashionModelId) then
            self:setCardSpine({DemonFashionModelId = tempDemonFashionModelId, FallbackHeroModelId = heroInfo.HeroModelId})
        else
            self:setCardSpine(heroInfo)
        end
    else
        self:setCardContentSize(defSmallSizeRef)  -- 资质框图片的大小

        cardImg = tempModel.smallPic
        if fashionModelId and ModelIdIsValid(fashionModelId) then
            local fashionModel = FashionModel.items[fashionModelId]
            if fashionModel then
                cardImg = fashionModel.headerPic
            end
        elseif tempDemonFashionModelId and ModelIdIsValid(tempDemonFashionModelId) then
            local demonFashionModel = DemonFashionModel.items[tempDemonFashionModelId]
            if demonFashionModel then
                cardImg = demonFashionModel.headerPic
            end
        end
        cardImg = string.format("%s.png", cardImg)
        if not CheckFileExist(cardImg) then
            cardImg = "xy_s_1002.png"  -- 默认人物头像
        end
        self:setCardImage(cardImg) -- 设置学员图像
    end

    -- 设置需要显示的卡牌属性
    local needBorder = false
    if type(cardShowAttrs) == "table" then
        for inex, item in pairs(cardShowAttrs) do
            if item == CardShowAttr.eBorder then -- 卡牌资质框
                needBorder = true
                local tempStr = self.mIsBigCard and isSuperHero(tempModel.quality) and "c_212.png" or not self.mIsBigCard and tempModel.starNum == 6 and "c_175.png" or nil
                self:setCardBorder(heroInfo.Quality or tempModel.quality, false, tempStr)
            elseif item == CardShowAttr.eSunshine then  -- 光芒效果
                self:setSunshine(heroInfo.Quality or tempModel.quality)
            elseif item == CardShowAttr.eName then -- 卡牌的名称或学员属性名称
                local tempName = specialHeroName
                local isSpecialHero = tempModel.specialType == 255
                if not isSpecialHero then
                    isSpecialHero = tempModel.ID == 12012012 or tempModel.ID == 12013003 -- 阿吽  or 草薙剑
                end

                if not tempName or tempName == "" then
                    tempName = tempModel.name
                    if tempModel.specialType == 255 then
                        if heroInfo.Id and heroInfo.Id == NetworkResData:getMainSlotInfo().HeroId then
                            tempName = NetworkResData:getPlayerInfo().PlayerName
                        end
                    end
                end
                self:setCardName(specialHeroName or tempName, tempModel.quality, nil, isSpecialHero)
                -- 神将颜色
                local label = self.mShowAttrControl[CardShowAttr.eName] and self.mShowAttrControl[CardShowAttr.eName].label
                if not tolua.isnull(label) then
                    local color = GetColorByQuality(tempModel.quality, 1, true)
                    label:setTextColor(color)
                end
            elseif item == CardShowAttr.eNum then   -- 数量
                self:setCardCount(heroInfo.Num and heroInfo.Num > 0 and heroInfo.Num or nil)
            elseif item == CardShowAttr.eNewCard then -- 新卡牌标识
                self:setNewCardMark()
            elseif item == CardShowAttr.eBattle then -- 已上阵标识
                self:setBattleMark()
            elseif item == CardShowAttr.eLevel then -- 卡牌强化等级
                self:setCardLevel(heroInfo.Lv)
            elseif item == CardShowAttr.eStep then -- 卡牌进阶等级
                self:setCardStep(heroInfo.Step, tempModel.quality)
                 -- 神将颜色
                local label = self.mShowAttrControl[CardShowAttr.eStep] and self.mShowAttrControl[CardShowAttr.eStep].label
                if not tolua.isnull(label) then
                    local color = GetColorByQuality(tempModel.quality, 1, true)
                    label:setTextColor(color)
                end
            elseif item == CardShowAttr.eStar then -- 卡牌星星
                self:setCardStar(heroInfo.Quality or tempModel.quality, tempModel.starNum)
            elseif item == CardShowAttr.eQuality then
                self:setCardQuality(heroInfo.Quality or tempModel.quality)
            elseif item == CardShowAttr.eHeroRace then
                self:setHeroRace(tempModel)
            elseif item == CardShowAttr.eSelected then
                self:setSelectedImg()
            elseif item == CardShowAttr.eRebirth then
                local rbModel = heroInfo.RebornId and RebornLvModel.items[heroInfo.RebornId]
                if rbModel and rbModel.rebornNum then
                    self:setRebirth(rbModel.rebornNum)
                end
            elseif item == CardShowAttr.eRank then
                self:setRank(PVPInterLv)
            elseif item == CardShowAttr.eDemon then
                if self.mIsBigCard and heroInfo.DemonLv then
                    local safeDemonLv = math.min(20, math.max(0, math.floor(tonumber(heroInfo.DemonLv) or 0)))
                    self:setDemon(safeDemonLv)

                    -- 添加妖化的特效显示
                    local tempDemonModel = DemonModel and DemonModel.items and (DemonModel.items[tempModel.valueLv] or DemonModel.items[15])
                    tempDemonModel = tempDemonModel and tempDemonModel[safeDemonLv]
                    if tempDemonModel and tempDemonModel.demonSpecial and tempDemonModel.demonSpecial ~= "" then
                        ui.newEffect({
                            parent     = self.mFigureNode,
                            effectName = tempDemonModel.demonSpecial,
                            position   = cc.p(self.mWidth / 2, 40),
                            loop       = true,
                        })
                    end
                end
            end
        end
    end

    -- 添加卡牌上的特殊边框
    local function createSpecificBorder()
        local tempFilename = nil
        if self.mIsBigCard and tempModel.quality == 15 and needBorder then
            tempFilename = isSuperHero(tempModel.quality) and "c_204.png" or "c_203.png"
        end

        if tempFilename then
            if not self.mExtraBorder then
                self.mExtraBorder = ui.newSprite(tempFilename)
                self.mExtraBorder:setPosition(cc.p(self.mWidth / 2 + 2, self.mHeight / 2))
                self:addChild(self.mExtraBorder)
            end
        else
            if self.mExtraBorder then
                self:removeChild(self.mExtraBorder)
                self.mExtraBorder = nil
            end
        end
    end
    createSpecificBorder()

    -- 神将头像需要显示特效
    if not self.mIsBigCard then
        if self.mSuperHeroNeedEffect and isSuperHero(tempModel.quality) then
            if not self.mRotateEffect then
                self.mRotateEffect = ui.newEffect({
                    parent = self,
                    effectName = "effect_ui_dapeikuang_tishi",
                    position = cc.p(self.mWidth / 2, self.mHeight / 2),
                    loop = true,
                    endRelease = true,
                })
            end
        else
            if self.mRotateEffect then
                self:removeChild(self.mRotateEffect)
                self.mRotateEffect = nil
            end
        end
    end

    -- 如果调用者之前已经设置过透明度，需要重新调用一次
    if self.mOpacity then
        self:setOpacity(self.mOpacity)
    end

    return self.mShowAttrControl
end

--- 设置卡牌为goods（包含道具、装备碎片，但不包含宝物碎片）
--[[
-- 参数：
    goodsInfo: goods属性数据，其中字段为：
        {
            Id = "", -- 实体Id
            GoodsModelId = 0, -- 道具模型Id
            Num = 0, -- 数量
        }

    cardShowAttrs: 卡牌上需要显示的属性，枚举 CardShowAttr 值的集合
    isBigCard = nil,    -- 是否是大卡显示

-- 返回值，需要显示属性控件列表，用枚举 CardShowAttr 值作为下标，格式为：
    {
        [CardShowAttr值] = {
            sprite = nil,   -- 如果属性有图片标识或背景，则用这个字段存放 CCSprite
            label = nil,    -- 如果属性需要文字显示，则用这个字段存放显示文字的label
            node = nil,     -- 如果属性需要多个控件表示（比如星级），则多个控件会放在一个node上，
        }
    }
 ]]
function CardNode:setGoods(goodsInfo, cardShowAttrs, isBigCard)
    require("Config.GoodsModel")
    self:setIsBigCard(isBigCard)
    if not goodsInfo or not goodsInfo.GoodsModelId then
        print("CardNode:setGoods goodsInfo or goodsInfo.GoodsModelId is nil, so return")
        return self.mShowAttrControl
    end
    local tempModel 
    if ResourceSubIsCharge(math.floor(goodsInfo.GoodsModelId / 10000)) then
        tempModel = GoodsDjqModel.items[goodsInfo.GoodsModelId]   
    else
        tempModel = GoodsModel.items[goodsInfo.GoodsModelId]
    end
    if not tempModel then
        print("CardNode:setGoods not found GoodsModelId in GoodsModel, so return", goodsInfo.GoodsModelId)
        return self.mShowAttrControl
    end
    self:setSubControlVisible(false)

    -- 默认需要显示资质框
    if not cardShowAttrs then
        cardShowAttrs = {CardShowAttr.eBorder}
    end

    --
    local cardImg = defBigSizeRef
    if not self.mIsBigCard then
        cardImg = string.find(tempModel.pic, "%D") and string.format("%s.png", tempModel.pic) or string.format("dj_%s.png", tempModel.pic)
        if not CheckFileExist(cardImg) then
            cardImg = defSmallSizeRef
        end
    end

    self:setCardContentSize(self.mIsBigCard and cardImg or defSmallSizeRef)
    self:setCardImage(cardImg) -- 设置学员图像

    -- 设置需要显示的卡牌属性
    if cardShowAttrs then
        -- 资源类型
        local resType = math.floor(tempModel.typeID / 100)
        for inex, item in pairs(cardShowAttrs) do
            if item == CardShowAttr.eBorder then -- 卡牌资质框
                self:setCardBorder(tempModel.quality)
            elseif item == CardShowAttr.eSunshine then  -- 光芒效果
                self:setSunshine(tempModel.quality)
            elseif item == CardShowAttr.eName then -- 卡牌的名称或学员属性名称
                self:setCardName(tempModel.name, tempModel.quality)
            elseif item == CardShowAttr.eNum then   -- 数量
                self:setCardCount(goodsInfo.Num)
            elseif item == CardShowAttr.eDebris then -- 碎片标识
                
            elseif item == CardShowAttr.eNewCard then -- 新卡牌标识
                self:setNewCardMark()
            elseif item == CardShowAttr.eSynthetic then -- 可合成标识
                if resType == Resourcetype.eDebris then
                    if  goodsInfo.Num and tempModel.maxNum == goodsInfo.Num then
                        self:setSyntheticMark()
                    end
                end
            elseif item == CardShowAttr.eStar then -- 卡牌星星
--                self:setCardStar(tempModel.quality)
            elseif item == CardShowAttr.eQuality then
                self:setCardQuality(tempModel.quality)
            elseif item == CardShowAttr.eSelected then
                self:setSelectedImg()
            end

            if resType == Resourcetype.eDebris or resType == Resourcetype then
                self:setDebrisMark()
            end
        end
    end
    --当该道具是碎片时，默认显示碎片标志 by（大黄涛）
    if tempModel.typeID == ResourcetypeSub.eHeroDebris or tempModel.typeID == ResourcetypeSub.eEquipmentDebris then
        self:setDebrisMark()
    end

    -- 如果调用者之前已经设置过透明度，需要重新调用一次
    if self.mOpacity then
        self:setOpacity(self.mOpacity)
    end

    --代金劵的时候显示具体的数值
    if tempModel.typeID == ResourcetypeSub.eBaseVoucher 
        or tempModel.typeID == ResourcetypeSub.eAdvancedVoucher 
        or tempModel.typeID == ResourcetypeSub.eEnjoyableVoucher then
            local valueLabel = ui.newLabel({
                text        = tempModel.outputNum,
                font        = _FONT_PANGWA,
                needOutLine = true,
                size        = 20,
            })
            self:addChild(valueLabel)
            valueLabel:setAnchorPoint(cc.p(0, 0.5))
            valueLabel:setPosition(cc.p(5, 75))

        --可以使用
        if goodsInfo.Status == 0 then
           local tempSprite = cc.Sprite:create("c_248.png")
           tempSprite:setPosition(cc.p(85, 75))
           tempSprite:setRotation(5)
           tempSprite:setScale(0.8)
           self:addChild(tempSprite)
        elseif goodsInfo.Status == 3 then
           local tempSprite = cc.Sprite:create("c_247.png")
           tempSprite:setPosition(cc.p(85, 75))
           tempSprite:setRotation(5)
           tempSprite:setScale(0.8)
           self:addChild(tempSprite)
        end
    end

    return self.mShowAttrControl
end

-- 设置卡牌为宝物碎片
--[[
-- 参数：
    treasureDebrisInfo: 宝物碎片属性数据，其中字段为：
        {
            Id = "", -- 实体ID
            TreasureDebrisModelId = 0, -- 宝物碎片模型Id
            Num = 0, -- 数量
        }

    cardShowAttrs: 卡牌上需要显示的属性，枚举 CardShowAttr 值的集合
    isBigCard = nil,    -- 是否是大卡显示

-- 返回值，需要显示属性控件列表，用枚举 CardShowAttr 值作为下标，格式为：
    {
        [CardShowAttr值] = {
            sprite = nil,   -- 如果属性有图片标识或背景，则用这个字段存放 CCSprite
            label = nil,    -- 如果属性需要文字显示，则用这个字段存放显示文字的label
            node = nil,     -- 如果属性需要多个控件表示（比如星级），则多个控件会放在一个node上，
        }
    }
 ]]
function CardNode:setTreasureDebris(treasureDebrisInfo, cardShowAttrs, isBigCard)
    require("Config.TreasureModel")
    require("Config.TreasureDebrisModel")

    self:setIsBigCard(isBigCard)

    if not treasureDebrisInfo or not treasureDebrisInfo.TreasureDebrisModelId then
        print("CardNode:setTreasureDebris treasureDebrisInfo or treasureDebrisInfo.TreasureDebrisModelId is nil, so return")
        return self.mShowAttrControl
    end
    local tempModel = TreasureDebrisModel.items[treasureDebrisInfo.TreasureDebrisModelId]
    if not tempModel then
        print("CardNode:setTreasureDebris not found TreasureDebrisModelId in TreasureDebrisModel, so return", treasureDebrisInfo.TreasureDebrisModelId)
        return self.mShowAttrControl
    end
    self:setSubControlVisible(false)

    local treasureModel = TreasureModel.items[tempModel.treasureModelID]

    -- 默认需要显示资质框
    if not cardShowAttrs then
        cardShowAttrs = {CardShowAttr.eBorder}
    end
    --
    local cardImg = defBigSizeRef
    if not self.mIsBigCard then
        cardImg = string.format("%s.png", tempModel.pic)
        if not CheckFileExist(cardImg) then
            cardImg = defSmallSizeRef
        end
    end

    self:setCardContentSize(self.mIsBigCard and cardImg or defSmallSizeRef)
    self:setCardImage(cardImg) -- 设置学员图像

    -- 设置需要显示的卡牌属性
    if cardShowAttrs then
        for inex, item in pairs(cardShowAttrs) do
            if item == CardShowAttr.eBorder then -- 卡牌资质框
                self:setCardBorder(treasureModel and treasureModel.quality)
            elseif item == CardShowAttr.eSunshine then  -- 光芒效果
                self:setSunshine(treasureModel and treasureModel.quality)
            elseif item == CardShowAttr.eName then -- 卡牌的名称或学员属性名称
                self:setCardName(tempModel.name, treasureModel and treasureModel.quality)
            elseif item == CardShowAttr.eNum then   -- 数量
                self:setCardCount(treasureDebrisInfo.Num)
            elseif item == CardShowAttr.eDebris then -- 碎片标识
                self:setDebrisMark()
            elseif item == CardShowAttr.eNewCard then -- 新卡牌标识
                self:setNewCardMark()
            elseif item == CardShowAttr.eStar then -- 卡牌星星
--                self:setCardStar(treasureModel and treasureModel.quality)
            elseif item == CardShowAttr.eQuality then
                self:setCardQuality(treasureModel and treasureModel.quality)
            elseif item == CardShowAttr.eSelected then
                self:setSelectedImg()
            end
        end
    end

    -- 如果调用者之前已经设置过透明度，需要重新调用一次
    if self.mOpacity then
        self:setOpacity(self.mOpacity)
    end

    return self.mShowAttrControl
end

--- 设置物品道具卡牌(道具、学员碎片、装备碎片、战马碎片、兵书碎片)
--[[
-- 参数
    resourcetypeSub：物品道具的资源类型(道具或碎片, 默认为道具)
    propsInfo:
        当 resourcetypeSub 不为 eBookDebris和 eHorseDebris 时，其中当字段为：
        {
            Id = "", -- 实体Id
            GoodsModelId = 0, -- 道具模型Id
            Num = 0, -- 数量
        },
        当 resourcetypeSub 为 eBookDebris 或 eHorseDebris 时，其中当字段为：
        {
            Id = "", -- 实体ID
            TreasureDebrisModelId = 0, -- 宝物碎片模型Id
            Num = 0, -- 数量
        }

    cardShowAttrs: 卡牌上需要显示的属性，枚举 CardShowAttr 值的集合
    isBigCard = nil,    -- 是否是大卡显示

-- 返回值，需要显示属性控件列表，用枚举 CardShowAttr 值作为下标，格式为：
    {
        [CardShowAttr值] = {
            sprite = nil,   -- 如果属性有图片标识或背景，则用这个字段存放 CCSprite
            label = nil,    -- 如果属性需要文字显示，则用这个字段存放显示文字的label
            node = nil,     -- 如果属性需要多个控件表示（比如星级），则多个控件会放在一个node上，
        }
    }
 ]]
function CardNode:setProps(propsInfo, resourcetypeSub, cardShowAttrs, isBigCard)
    self:setIsBigCard(isBigCard)

    if not propsInfo then
        print("CardNode:setProps propsInfo is nil, so return")
        return self.mShowAttrControl
    end
    self:setSubControlVisible(false)

    if ResourceSubIsTresureDebris(resourcetypeSub) then
        if propsInfo.TreasureDebrisModelId then
            self:setTreasureDebris(propsInfo, cardShowAttrs)
        end
    else
        if propsInfo.GoodsModelId then
            self:setGoods(propsInfo, cardShowAttrs)
        end
    end

    -- 如果调用者之前已经设置过透明度，需要重新调用一次
    if self.mOpacity then
        self:setOpacity(self.mOpacity)
    end

    return self.mShowAttrControl
end

--- 设置装备卡牌
--[[
-- 参数
    equipInfo: 装备属性数据，其中包含的字段为：
        {
            Id = "", -- 实体Id
            EquipModelId = 0, -- 模型Id
            Lv = 0, -- 强化等级
            Step = 0, -- 进阶等级
            Gold = 0, -- 炼化时返还的金币数
            EquipPrefixId = 0, -- 前缀模型Id

            --- 特殊字段
            Num = 0,   -- 没有具体实例Id的情况下可以传入数量
        }

   cardShowAttrs: 卡牌上需要显示的属性，枚举 CardShowAttr 值的集合
   isBigCard = nil,    -- 是否是大卡显示

-- 返回值，需要显示属性控件列表，用枚举 CardShowAttr 值作为下标，格式为：
    {
        [CardShowAttr值] = {
            sprite = nil,   -- 如果属性有图片标识或背景，则用这个字段存放 CCSprite
            label = nil,    -- 如果属性需要文字显示，则用这个字段存放显示文字的label
            node = nil,     -- 如果属性需要多个控件表示（比如星级），则多个控件会放在一个node上，
        }
    }
 ]]
function CardNode:setEquipment(equipInfo, cardShowAttrs, isBigCard)
    require("Config.EquipModel")
    self:setIsBigCard(isBigCard)

    if not equipInfo or not equipInfo.EquipModelId then
        print("CardNode:setEquipment equipInfo or equipInfo.EquipModelId is nil, so return")
        return self.mShowAttrControl
    end
    local tempModel = EquipModel.items[equipInfo.EquipModelId]
    if not tempModel then
        print("CardNode:setEquipment not found EquipModelId in EquipModel, so return", equipInfo.EquipModelId)
        return self.mShowAttrControl
    end
    self:setSubControlVisible(false)

    -- 默认需要显示资质框
    if not cardShowAttrs then
        cardShowAttrs = {CardShowAttr.eBorder}
    end
    --
    local cardImg = defBigSizeRef
    if not self.mIsBigCard then
        cardImg = string.format("%s.png", tempModel.pic)
        if not CheckFileExist(cardImg) then
            cardImg = defSmallSizeRef
        end
    end

    self:setCardContentSize(self.mIsBigCard and cardImg or defSmallSizeRef)
    self:setCardImage(cardImg) -- 设置学员图像

    -- 设置需要显示的卡牌属性
    if cardShowAttrs then
        for inex, item in pairs(cardShowAttrs) do
            if item == CardShowAttr.eBorder then -- 卡牌资质框
                self:setCardBorder(tempModel.quality)
            elseif item == CardShowAttr.eSunshine then  -- 光芒效果
                self:setSunshine(tempModel.quality)
            elseif item == CardShowAttr.eName then -- 卡牌的名称或学员属性名称
                local tempName = tempModel.name
                if equipInfo.EquipPrefixId then
                    pcall(require, "Config.EquipPrefixModel")
                    local preModel = EquipPrefixModel and EquipPrefixModel.items and EquipPrefixModel.items[equipInfo.EquipPrefixId]
                    if preModel then
                       tempName = string.format("%s.%s", preModel.name, tempModel.name)
                    end
                end
                self:setCardName(tempName, tempModel.quality)
            elseif item == CardShowAttr.eNum then   -- 数量
                self:setCardCount(equipInfo.Num and equipInfo.Num > 0 and equipInfo.Num or nil)
            elseif item == CardShowAttr.eNewCard then -- 新卡牌标识
                self:setNewCardMark()
            elseif item == CardShowAttr.eBattle then -- 已上阵标识
                self:setBattleMark()
            elseif item == CardShowAttr.eLevel then -- 卡牌强化等级
                self:setCardLevel(equipInfo.Lv)
            elseif item == CardShowAttr.eStep then -- 卡牌进阶等级
                self:setCardStep(equipInfo.Step, tempModel.quality)
            elseif item == CardShowAttr.eStar then -- 卡牌星星
--                self:setCardStar(tempModel.quality)
            elseif item == CardShowAttr.eQuality then
                self:setCardQuality(tempModel.quality)
            elseif item == CardShowAttr.eSelected then
                self:setSelectedImg()
            end
        end
    end
    -- 套装特效
    if tempModel.equipGroupID > 0 and self.mSuperHeroNeedEffect then
        if not self.mRotateEffect then
            self.mRotateEffect = ui.newEffect({
                parent = self,
                effectName = "effect_ui_dapeikuang_tishi",
                position = cc.p(self.mWidth / 2, self.mHeight / 2),
                loop = true,
                endRelease = true,
            })
        end
    else
        if self.mRotateEffect then
            self:removeChild(self.mRotateEffect)
            self.mRotateEffect = nil
        end
    end

    -- 如果调用者之前已经设置过透明度，需要重新调用一次
    if self.mOpacity then
        self:setOpacity(self.mOpacity)
    end

    return self.mShowAttrControl
end


-- 设置卡牌为转身材料
--[[
-- 参数：
    rebornGoodsInfo: 其中字段为
        {
            Id = "", -- 实体Id
            ModelId = 0, -- 模型Id
            Num = 0, -- 数量
        }
    cardShowAttrs: 卡牌上需要显示的属性，枚举 CardShowAttr 值的集合
-- 返回值，需要显示属性控件列表，用枚举 CardShowAttr 值作为下标，格式为：
    {
        [CardShowAttr值] = {
            sprite = nil,   -- 如果属性有图片标识或背景，则用这个字段存放 CCSprite
            label = nil,    -- 如果属性需要文字显示，则用这个字段存放显示文字的label
            node = nil,     -- 如果属性需要多个控件表示（比如星级），则多个控件会放在一个node上，
        }
    }
]]
function CardNode:setRebornGoods(rebornGoodsInfo, cardShowAttrs)
    self.mIsPetSkill = nil
    self.mModelId = rebornGoodsInfo.ModelId
    self.mInstanceData = rebornGoodsInfo
    self.mResourceTypeSub = ResourcetypeSub.eRebornGoods

    local tempModel = RebornGoodsModel.items[self.mModelId or 0]
    if not tempModel then
        return self.mShowAttrControl
    end

    local heroModel = nil
    -- 默认需要显示资质框
    cardShowAttrs = cardShowAttrs or {CardShowAttr.eBorder, CardShowAttr.eName, CardShowAttr.eNum}

    -- 设置道具图片
    self:setCardImage(tempModel.pic .. ".png") -- 设置人物图像

    -- 设置需要显示的卡牌属性
    for inex, item in pairs(cardShowAttrs) do
        if item == CardShowAttr.eBorder then -- 卡牌资质框
            self:setCardBorder(tempModel.quality)
        elseif item == CardShowAttr.eName then -- 卡牌的名称或人物属性名称
            self:setCardName(tempModel.name, tempModel.quality)
        elseif item == CardShowAttr.eNum then   -- 数量
            self:setCardCount(rebornGoodsInfo.Num)
        elseif item == CardShowAttr.eNewCard then -- 新卡牌标识
            self:setNewCardMark()
        elseif item == CardShowAttr.eQuality then
            self:setCardQuality(tempModel.quality)
        elseif item == CardShowAttr.eSelected then
            self:setSelectedImg()
        end
    end

    -- 如果之前已被设置为灰色，则需要设置新创建对象为灰色
    if self.mIsGray then
        self:setGray(self.mIsGray)
    end

    return self.mShowAttrControl
end

-- 设置卡牌为天空之城飞行器
--[[
-- 参数：
    rebornGoodsInfo: 其中字段为
        {
            Id = "", -- 实体Id
            ModelId = 0, -- 模型Id
            Num = 0, -- 数量
        }
    cardShowAttrs: 卡牌上需要显示的属性，枚举 CardShowAttr 值的集合
-- 返回值，需要显示属性控件列表，用枚举 CardShowAttr 值作为下标，格式为：
    {
        [CardShowAttr值] = {
            sprite = nil,   -- 如果属性有图片标识或背景，则用这个字段存放 CCSprite
            label = nil,    -- 如果属性需要文字显示，则用这个字段存放显示文字的label
            node = nil,     -- 如果属性需要多个控件表示（比如星级），则多个控件会放在一个node上，
        }
    }
]]
function CardNode:setPvpMagic(info, cardShowAttrs)
    self.mIsPetSkill = nil
    self.mModelId = info.ModelId
    self.mInstanceData = info
    self.mResourceTypeSub = ResourcetypeSub.ePvpMagic

    local tempModel = GoddomainMountModel.items[self.mModelId or 0]
    if not tempModel then
        return self.mShowAttrControl
    end

    local heroModel = nil
    -- 默认需要显示资质框
    cardShowAttrs = cardShowAttrs or {CardShowAttr.eBorder, CardShowAttr.eName, CardShowAttr.eNum}

    -- 设置道具图片
    self:setCardImage(tempModel.smallPic .. ".png") -- 设置人物图像

    -- 设置需要显示的卡牌属性
    for inex, item in pairs(cardShowAttrs) do
        if item == CardShowAttr.eBorder then -- 卡牌资质框
            self:setCardBorder(tempModel.quality)
        elseif item == CardShowAttr.eName then -- 卡牌的名称或人物属性名称
            self:setCardName(tempModel.name, tempModel.quality)
        elseif item == CardShowAttr.eNum then   -- 数量
            self:setCardCount(info.Num)
        elseif item == CardShowAttr.eNewCard then -- 新卡牌标识
            self:setNewCardMark()
        elseif item == CardShowAttr.eQuality then
            self:setCardQuality(tempModel.quality)
        elseif item == CardShowAttr.eSelected then
            self:setSelectedImg()
        end
    end

    -- 如果之前已被设置为灰色，则需要设置新创建对象为灰色
    if self.mIsGray then
        self:setGray(self.mIsGray)
    end

    return self.mShowAttrControl
end

-- 设置卡牌为阵决
--[[
-- 参数：
        {
            Id = "", -- 实体Id
            ModelId = 0, -- 模型Id
            Num = 0, -- 数量
        }
    cardShowAttrs: 卡牌上需要显示的属性，枚举 CardShowAttr 值的集合
-- 返回值，需要显示属性控件列表，用枚举 CardShowAttr 值作为下标，格式为：
    {
        [CardShowAttr值] = {
            sprite = nil,   -- 如果属性有图片标识或背景，则用这个字段存放 CCSprite
            label = nil,    -- 如果属性需要文字显示，则用这个字段存放显示文字的label
            node = nil,     -- 如果属性需要多个控件表示（比如星级），则多个控件会放在一个node上，
        }
    }
]]
function CardNode:setZhenJue( info, cardShowAttrs )
    self.mIsPetSkill = nil
    self.mModelId = info.ModelId
    self.mInstanceData = info
    self.mResourceTypeSub = ResourcetypeSub.eNewZhenJue

    local tempModel = ZhenjueModel.items[self.mModelId or 0]
    if not tempModel then
        return self.mShowAttrControl
    end

    local heroModel = nil
    -- 默认需要显示资质框
    cardShowAttrs = cardShowAttrs or {CardShowAttr.eBorder, CardShowAttr.eName, CardShowAttr.eNum}

    -- 设置道具图片
    self:setCardImage(tempModel.icon .. ".png") -- 设置人物图像

    -- 设置需要显示的卡牌属性
    for inex, item in pairs(cardShowAttrs) do
        if item == CardShowAttr.eBorder then -- 卡牌资质框
            self:setCardBorder(tempModel.quality)
        elseif item == CardShowAttr.eName then -- 卡牌的名称或人物属性名称
            self:setCardName(tempModel.name, tempModel.quality)
        elseif item == CardShowAttr.eNum then   -- 数量
            self:setCardCount(info.Num)
        elseif item == CardShowAttr.eNewCard then -- 新卡牌标识
            self:setNewCardMark()
        elseif item == CardShowAttr.eQuality then
            self:setCardQuality(tempModel.quality)
        elseif item == CardShowAttr.eSelected then
            self:setSelectedImg()
        elseif item == CardShowAttr.eScore then
            local totalAttrs = {}
            if info.totalAttrs then
                totalAttrs = info.totalAttrs
            elseif info.UpAttrData then
                totalAttrs = calcZhenJueTotalAttr(info, tempModel)
            end

            if next(totalAttrs) then
                self:setScore(calcZhenJueScore(totalAttrs))
            else
                dump("当前没有洗练属性")
            end
        elseif item == CardShowAttr.eZhenJueType then
            self:setZhenJueType(tempModel.typeID)
        elseif item == CardShowAttr.eZhenJueStep then 
            self:setZhenJueStep(info.Step or 0)
        end
    end

    -- 如果之前已被设置为灰色，则需要设置新创建对象为灰色
    if self.mIsGray then
        self:setGray(self.mIsGray)
    end

    return self.mShowAttrControl
end

--- 设置宝物卡牌
--[[
-- 参数
    treasureInfo: 宝物属性，其中包含的字段为：
        {
            Id = "", -- 实体Id
            TreasureModelId = 0, -- 模型Id
            Lv = 0, -- 强化等级(LV)
            Step = 0, -- 精炼等级(Step)

            --- 特殊字段
            Num = 0,   -- 没有具体实例Id的情况下可以传入数量
        }

    cardShowAttrs: 卡牌上需要显示的属性，枚举 CardShowAttr 值的集合
    isBigCard = nil,    -- 是否是大卡显示

-- 返回值，需要显示属性控件列表，用枚举 CardShowAttr 值作为下标，格式为：
    {
        [CardShowAttr值] = {
            sprite = nil,   -- 如果属性有图片标识或背景，则用这个字段存放 CCSprite
            label = nil,    -- 如果属性需要文字显示，则用这个字段存放显示文字的label
            node = nil,     -- 如果属性需要多个控件表示（比如星级），则多个控件会放在一个node上，
        }
    }
 ]]
function CardNode:setTreasure(treasureInfo, cardShowAttrs, isBigCard)
    require("Config.TreasureModel")

    self:setIsBigCard(isBigCard)

    if not treasureInfo or not treasureInfo.TreasureModelId then
        print("CardNode:setTreasure treasureInfo or treasureInfo.TreasureModelId is nil, so return")
        return self.mShowAttrControl
    end
    local tempModel = TreasureModel.items[treasureInfo.TreasureModelId]
    if not tempModel then
        print("CardNode:setTreasure not found TreasureModelId in TreasureModel, so return", treasureInfo.TreasureModelId)
        return self.mShowAttrControl
    end
    self:setSubControlVisible(false)

    -- 默认需要显示资质框
    if not cardShowAttrs then
        cardShowAttrs = {CardShowAttr.eBorder}
    end
    --
    local cardImg
    if not self.mIsBigCard then
        cardImg = string.format("small_%s.png", tempModel.pic)
        if not CheckFileExist(cardImg) then
            cardImg = "blwd_3.png"
        end
    else
        cardImg = string.format("%s.png", tempModel.pic)
        if not CheckFileExist(cardImg) then
            cardImg = "bw_0109.png"
        end
    end

    self:setCardContentSize(self.mIsBigCard and cardImg or defSmallSizeRef)
    self:setCardImage(cardImg) -- 设置学员图像

    -- 设置需要显示的卡牌属性
    if cardShowAttrs then
        for inex, item in pairs(cardShowAttrs) do
            if item == CardShowAttr.eBorder then -- 卡牌资质框
                self:setCardBorder(tempModel.quality)
            elseif item == CardShowAttr.eSunshine then  -- 光芒效果
                self:setSunshine(tempModel.quality)
            elseif item == CardShowAttr.eName then -- 卡牌的名称或学员属性名称
                self:setCardName(tempModel.name, tempModel.quality)
            elseif item == CardShowAttr.eNum then   -- 数量
                self:setCardCount(treasureInfo.Num and treasureInfo.Num > 0 and treasureInfo.Num or nil)
            elseif item == CardShowAttr.eNewCard then -- 新卡牌标识
                self:setNewCardMark()
            elseif item == CardShowAttr.eBattle then -- 已上阵标识
                self:setBattleMark()
            elseif item == CardShowAttr.eLevel then -- 卡牌强化等级
                self:setCardLevel(treasureInfo.Lv)
            elseif item == CardShowAttr.eStep then -- 卡牌进阶等级
                self:setCardStep(treasureInfo.Step, tempModel.quality)
            elseif item == CardShowAttr.eStar then -- 卡牌星星
--                self:setCardStar(tempModel.quality)
            elseif item == CardShowAttr.eQuality then
                self:setCardQuality(tempModel.quality)
            elseif item == CardShowAttr.eSelected then
                self:setSelectedImg()
            end
        end
    end

    -- 如果调用者之前已经设置过透明度，需要重新调用一次
    if self.mOpacity then
        self:setOpacity(self.mOpacity)
    end

    return self.mShowAttrControl
end

--- 设置主角技能卡牌
--[[
-- 参数
    skillInfo: 主角技能属性数据，其中包含的字段为：
        {
            ClassId = 1,    -- 技能id
            Lv = 1,         -- 等级
            IsActive = 1,   -- (0未激活，1已激活)
            IsBattle = 1,   -- (0未上阵，1上阵)
            TreeNodes = {1, 2, 3, 4, 5, 6, 7, 8, 9, 10}, -- 点亮的经脉列表
        }

    cardShowAttrs: 卡牌上需要显示的属性，枚举 CardShowAttr 值的集合

-- 返回值，需要显示属性控件列表，用枚举 CardShowAttr 值作为下标，格式为：
    {
        [CardShowAttr值] = {
            sprite = nil,   -- 如果属性有图片标识或背景，则用这个字段存放 CCSprite
            label = nil,    -- 如果属性需要文字显示，则用这个字段存放显示文字的label
            node = nil,     -- 如果属性需要多个控件表示（比如星级），则多个控件会放在一个node上，
        }
    }
 ]]
function CardNode:setLeadSkill(skillInfo, cardShowAttrs)
    if not skillInfo or not skillInfo.ClassId then
        print("CardNode:setLeadSkill skillInfo or skillInfo.ClassId is nil, so return")
        return self.mShowAttrControl
    end
    local tempModel = LeadskillClassModel.items[skillInfo.ClassId]
    if not tempModel then
        print("CardNode:setLeadSkill not found ClassId in LeadskillClassModel, so return", skillInfo.ClassId)
        return self.mShowAttrControl
    end
    self:setSubControlVisible(false)

    -- 默认需要显示资质框
    if not cardShowAttrs then
        cardShowAttrs = {CardShowAttr.eBorder}
    end
    --
    local cardImg = defBigSizeRef
    if not self.mIsBigCard then
        cardImg = string.format("%s.png", tempModel.pic)
        if not CheckFileExist(cardImg) then
            cardImg = defSmallSizeRef
        end
    end

    self:setCardContentSize(cardImg)
    self:setCardImage(cardImg) -- 设置学员图像

    -- 设置需要显示的卡牌属性
    if cardShowAttrs then
        for inex, item in pairs(cardShowAttrs) do
            if item == CardShowAttr.eBorder then -- 卡牌资质框
                self:setCardBorder(tempModel.quality, 1.15)
            elseif item == CardShowAttr.eSunshine then  -- 光芒效果
                self:setSunshine(tempModel.quality)
            elseif item == CardShowAttr.eName then -- 卡牌的名称或学员属性名称
                self:setCardName(tempModel.name, 16, -5)
            elseif item == CardShowAttr.eBattle then -- 已上阵标识
                if skillInfo.IsBattle == 1 then
                    self:setBattleMark()
                end
            elseif item == CardShowAttr.eLevel then -- 卡牌强化等级
                self:setCardLevel(skillInfo.Lv)
            elseif item == CardShowAttr.eSelected then
                self:setSelectedImg(1.15)
            end
        end
    end

    -- 如果调用者之前已经设置过透明度，需要重新调用一次
    if self.mOpacity then
        self:setOpacity(self.mOpacity)
    end

    return self.mShowAttrControl
end

--- 设置星宿卡牌
--[[
-- 参数
    newWraithInfo: 新妖灵(本质就是原来的星宿，与妖兽版本的妖灵有本质的不同)数据，其中包含的字段为：
        {
            Id:实体Id,
            NewWraithModelId:星宿模型Id,
            newWraithType:新妖灵的类型
            Lv:新妖灵等级
            Num: 新妖灵的数量
        }
    cardShowAttrs: 卡牌上需要显示的属性，枚举 CardShowAttr 值的集合

-- 返回值，需要显示属性控件列表，用枚举 CardShowAttr 值作为下标，格式为：
    {
        [CardShowAttr值] = {
            sprite = nil,   -- 如果属性有图片标识或背景，则用这个字段存放 CCSprite
            label = nil,    -- 如果属性需要文字显示，则用这个字段存放显示文字的label
            node = nil,     -- 如果属性需要多个控件表示（比如星级），则多个控件会放在一个node上，
        }
    }
 ]]
function CardNode:setNewWraith(newWraithInfo, cardShowAttrs)
    pcall(require, "Config.NewWraithModel")
    if not newWraithInfo or not newWraithInfo.NewWraithModelId then
        print("CardNode:setNewWraith newWraithInfo or newWraithInfo.NewWraithModelId is nil, so return")
        return self.mShowAttrControl
    end
    local tempModel = NewWraithModel and NewWraithModel.items and NewWraithModel.items[newWraithInfo.NewWraithModelId]
    if not tempModel then
        print("CardNode:setNewWraith not found NewWraithModelId in NewWraithModel, so return", newWraithInfo.NewWraithModelId)
        return self.mShowAttrControl
    end
    self:setSubControlVisible(false)

    -- 默认需要显示资质框
    if not cardShowAttrs then
        cardShowAttrs = {CardShowAttr.eBorder, CardShowAttr.eName}
    end

    local cardImg = defBigSizeRef
    if self.mIsBigCard then
        self:setCardContentSize(defBigSizeRef) -- 资质框图片的大小
    else
        self:setCardContentSize(defSmallSizeRef)  -- 资质框图片的大小
        cardImg = string.format("%s.png", tempModel.pic)
        if not CheckFileExist(cardImg) then
            cardImg = "blwd_3.png"
        end
        self:setCardImage(cardImg) -- 设置新妖灵图像
    end

    -- 设置需要显示的卡牌属性
    if type(cardShowAttrs) == "table" then
        for inex, item in pairs(cardShowAttrs) do
            if item == CardShowAttr.eBorder then -- 卡牌资质框
                self:setCardBorder(tempModel.quality)
            elseif item == CardShowAttr.eSunshine then  -- 光芒效果
                self:setSunshine(tempModel.quality)
            elseif item == CardShowAttr.eName then -- 卡牌的名称或学员属性名称
                self:setCardName(tempModel.name, tempModel.quality)
            elseif item == CardShowAttr.eNewCard then -- 新卡牌标识
                self:setNewCardMark()
            elseif item == CardShowAttr.eBattle then -- 已上阵标识
                self:setBattleMark()
            elseif item == CardShowAttr.eLevel then -- 卡牌强化等级
                self:setCardLevel(newWraithInfo.Lv)
            elseif item == CardShowAttr.eNum then   -- 数量
                self:setCardCount(newWraithInfo.Num and newWraithInfo.Num > 0 and newWraithInfo.Num or nil)
            elseif item == CardShowAttr.eStar then -- 卡牌星星
--                self:setCardStar(tempModel.quality)
            elseif item == CardShowAttr.eQuality then
                self:setCardQuality(tempModel.quality)
            elseif item == CardShowAttr.eSelected then
                self:setSelectedImg()
            end
        end
    end

    -- 如果调用者之前已经设置过透明度，需要重新调用一次
    if self.mOpacity then
        self:setOpacity(self.mOpacity)
    end

    -- 妖灵对应的特效
    if tempModel.effectName and tempModel.effectName ~= "" then
        local tempEffect = ui.newEffect({
            effectName = "ui_mingge",
            animation = tempModel.effectName,
            position = cc.p(self.mWidth / 2, self.mHeight / 2),
            loop = true,
            endRelease = true,
        })
        self:addChild(tempEffect, -1)
    end

    return self.mShowAttrControl
end

-- 设置时装卡牌
--[[
-- 参数
    heroFashionInfo: 时装信息，其中包含的字段为：
        {
            Id:实体Id
            HeroFashionModelId:主角时装信息模型Id
            Lv:等级
            LvUse:强化消耗累计值
        }
    cardShowAttrs: 卡牌上需要显示的属性，枚举 CardShowAttr 值的集合

-- 返回值，需要显示属性控件列表，用枚举 CardShowAttr 值作为下标，格式为：
    {
        [CardShowAttr值] = {
            sprite = nil,   -- 如果属性有图片标识或背景，则用这个字段存放 CCSprite
            label = nil,    -- 如果属性需要文字显示，则用这个字段存放显示文字的label
            node = nil,     -- 如果属性需要多个控件表示（比如星级），则多个控件会放在一个node上，
        }
    }
]]
function CardNode:setHeroFashion(heroFashionInfo, cardShowAttrs, isBigCard, specialHeroName)
    self:setIsBigCard(isBigCard)
    if not heroFashionInfo or not heroFashionInfo.HeroFashionModelId then
        return self.mShowAttrControl
    end
    local tempModel = FashionModel.items[heroFashionInfo.HeroFashionModelId]
    if not tempModel then
        print("CardNode:setHeroFashion not found heroFashion ModelId in FashionModel, so return", heroFashionInfo.modelId)
        return self.mShowAttrControl
    end
    self:setSubControlVisible(false)

    -- 默认需要显示资质框
    if not cardShowAttrs then
        cardShowAttrs = {CardShowAttr.eBorder, CardShowAttr.eName}
    end

    local cardImg = defBigSizeRef
    if self.mIsBigCard then
        self:setCardContentSize(defBigSizeRef) -- 资质框图片的大小
        self:setCardSpine(heroFashionInfo)
    else
        self:setCardContentSize(defSmallSizeRef)  -- 资质框图片的大小
        cardImg = string.format("%s.png", tempModel.headerPic)
        if not CheckFileExist(cardImg) then
            cardImg = "xy_s_1002.png"  -- 默认人物头像
        end
        self:setCardImage(cardImg) -- 设置学员图像
    end

    -- 设置需要显示的卡牌属性
    if type(cardShowAttrs) == "table" then
        for inex, item in pairs(cardShowAttrs) do
            if item == CardShowAttr.eBorder then -- 卡牌资质框
                self:setCardBorderByColorLv(tempModel.colorLV)
            elseif item == CardShowAttr.eName then -- 卡牌的名称或学员属性名称
                self:setCardNameByColorLv(specialHeroName or tempModel.name, tempModel.colorLV)
            elseif item == CardShowAttr.eNum then   -- 数量
                self:setCardCount(heroFashionInfo.Num and heroFashionInfo.Num > 0 and heroFashionInfo.Num or nil)
            elseif item == CardShowAttr.eNewCard then -- 新卡牌标识
                self:setNewCardMark()
            elseif item == CardShowAttr.eBattle then -- 已上阵标识
                self:setBattleMark()
            elseif item == CardShowAttr.eLevel then -- 卡牌强化等级
                self:setCardLevel(heroFashionInfo.Lv)
            elseif item == CardShowAttr.eStep then -- 卡牌进阶等级
            elseif item == CardShowAttr.eSelected then
                self:setSelectedImg()
            end
        end
    end

    -- 如果调用者之前已经设置过透明度，需要重新调用一次
    if self.mOpacity then
        self:setOpacity(self.mOpacity)
    end

    return self.mShowAttrControl
end

-- 设置宝石卡牌
--[[
-- 参数
    gemInfo: 宝石信息，其中包含的字段为：
        {
            Id:实体Id
            ModelId:宝石模型Id
            Lv:宝石等级
            Limit:卡槽位置限定
            GemType:宝石类型
        }
    cardShowAttrs: 卡牌上需要显示的属性，枚举 CardShowAttr 值的集合

-- 返回值，需要显示属性控件列表，用枚举 CardShowAttr 值作为下标，格式为：
    {
        [CardShowAttr值] = {
            sprite = nil,   -- 如果属性有图片标识或背景，则用这个字段存放 CCSprite
            label = nil,    -- 如果属性需要文字显示，则用这个字段存放显示文字的label
            node = nil,     -- 如果属性需要多个控件表示（比如星级），则多个控件会放在一个node上，
        }
    }
]]
function CardNode:setGem(gemInfo, cardShowAttrs)
    if not gemInfo or not gemInfo.ModelId then
        return self.mShowAttrControl
    end
    local tempModel = GemModel.items[gemInfo.ModelId]
    if not tempModel then
        return self.mShowAttrControl
    end
    self:setSubControlVisible(false)

    -- 默认需要显示资质框
    if not cardShowAttrs then
        cardShowAttrs = {CardShowAttr.eBorder}
    end

    if tempModel.starsNum > 0 then
        table.insert(cardShowAttrs, CardShowAttr.eStar)
    end

    --
    local cardImg = defBigSizeRef
    if not self.mIsBigCard then
        cardImg = string.format("%s.png", tempModel.pic)
        if not CheckFileExist(cardImg) then
            cardImg = defSmallSizeRef
        end
    end

    self:setCardContentSize(self.mIsBigCard and cardImg or defSmallSizeRef)
    self:setCardImage(cardImg) -- 设置学员图像

    -- 设置需要显示的卡牌属性
    if cardShowAttrs then
        for inex, item in pairs(cardShowAttrs) do
            if item == CardShowAttr.eBorder then -- 卡牌资质框
                self:setCardBorder(tempModel.quality)
            elseif item == CardShowAttr.eSunshine then  -- 光芒效果
                self:setSunshine(tempModel.quality)
            elseif item == CardShowAttr.eName then -- 卡牌的名称或学员属性名称
                self:setCardName(tempModel.name, tempModel.quality)
            elseif item == CardShowAttr.eNum then   -- 数量
                self:setCardCount(gemInfo.Num and gemInfo.Num > 0 and gemInfo.Num or nil)
            elseif item == CardShowAttr.eNewCard then -- 新卡牌标识
                self:setNewCardMark()
            elseif item == CardShowAttr.eBattle then -- 已上阵标识
                self:setBattleMark()
            elseif item == CardShowAttr.eLevel then -- 卡牌强化等级
                self:setCardLevel(gemInfo.Lv or tempModel.LV)
            elseif item == CardShowAttr.eQuality then
                self:setCardQuality(tempModel.quality)
            elseif item == CardShowAttr.eSelected then
                self:setSelectedImg()
            elseif item == CardShowAttr.eStar then
                self:setCardStar(tempModel.quality, tempModel.starsNum)
            end
        end
    end

    local tempInfo = self.mShowAttrControl[CardShowAttr.eStar]
    if tempInfo and tempInfo.node then
        tempInfo.node:setPosition(20, self.mHeight - 30)
    end

    -- 如果调用者之前已经设置过透明度，需要重新调用一次
    if self.mOpacity then
        self:setOpacity(self.mOpacity)
    end

    return self.mShowAttrControl
end

function CardNode:setPet(petInfo, cardShowAttrs, isBigCard)
    self:setIsBigCard(isBigCard)

    if not petInfo or not petInfo.ModelId then
        print("CardNode:setPet petInfo or petInfo.ModelId is nil, so return")
        return self.mShowAttrControl
    end
    local tempModel = PetModel.items[petInfo.ModelId]
    if not tempModel then
        print("CardNode:setPet tempModel is nil for ModelId=" .. tostring(petInfo.ModelId))
        return self.mShowAttrControl
    end
    local num       = petInfo.Num or 1

    -- 默认需要显示资质框
    if not cardShowAttrs then
        cardShowAttrs = {CardShowAttr.eBorder}
    end
    --
    local cardImg

    if self.mIsBigCard then
        cardImg = tempModel.pic
    else
        cardImg = tempModel.minPic
    end

    if not CheckFileExist(cardImg) then
        cardImg = "c_2.png"
    end

    self:setCardContentSize(self.mIsBigCard and defBigSizeRef or defSmallSizeRef)
    self:setCardImage(cardImg,self.mIsBigCard and 0.8) -- 设置学员图像

    -- 设置需要显示的卡牌属性
    local needBorder = false
    if type(cardShowAttrs) == "table" then
        for inex, item in pairs(cardShowAttrs) do
            if item == CardShowAttr.eBorder then -- 卡牌资质框
                self:setCardBorder(tempModel.quality)
            elseif item == CardShowAttr.eSunshine then  -- 光芒效果
                self:setSunshine(tempModel.quality)
            elseif item == CardShowAttr.eName then -- 卡牌的名称或学员属性名称
                self:setCardName(tempModel.name, tempModel.quality)
            elseif item == CardShowAttr.eNewCard then -- 新卡牌标识
                self:setNewCardMark()
            elseif item == CardShowAttr.eLevel then -- 卡牌强化等级
                self:setCardLevel(petInfo.Lv)
            elseif item == CardShowAttr.eNum then   -- 数量
                self:setCardCount(num and num > 0 and num or nil)
            elseif item == CardShowAttr.eLayer then -- 卡牌天赋层数
                self:setCardStep(petInfo.Layer, tempModel.quality)
            elseif item == CardShowAttr.eBattle then -- 已上阵标识
                self:setBattleMark()
            elseif item == CardShowAttr.eStar then -- 卡牌星星
                self:setCardStar(nil, tempModel.valueLv)
            elseif item == CardShowAttr.eQuality then
                self:setCardQuality(tempModel.quality)
            elseif item == CardShowAttr.eSelected then
                self:setSelectedImg()
            end
        end
    end

    -- 如果调用者之前已经设置过透明度，需要重新调用一次
    if self.mOpacity then
        self:setOpacity(self.mOpacity)
    end

    return self.mShowAttrControl
end

function CardNode:setPetDebris(petDebrisInfo, cardShowAttrs, isBigCard)
    self:setIsBigCard(isBigCard)

    if not petDebrisInfo then
        print("CardNode:setPet petDebrisInfo is nil, so return")
        return self.mShowAttrControl
    end
    petDebrisInfo.modelId = petDebrisInfo.modelId or petDebrisInfo.ModelId

    if not petDebrisInfo.modelId then
        print("CardNode:setPet petDebrisInfo.modelId is nil, so return")
        return self.mShowAttrControl
    end

    local modelId   = petDebrisInfo.modelId
    local num       = petDebrisInfo.num or petDebrisInfo.Num
    local tempModel = GoodsModel.items[modelId]
    if not tempModel then
        print("CardNode:setPetDebris tempModel is nil for modelId=" .. tostring(modelId))
        return self.mShowAttrControl
    end

    -- 默认需要显示资质框
    if not cardShowAttrs then
        cardShowAttrs = {CardShowAttr.eBorder}
    end

    -- 资源暂缺
    local cardImg = tempModel.pic..".png"
    self:setCardContentSize(self.mIsBigCard and defBigSizeRef or defSmallSizeRef)
    self:setCardImage(cardImg, self.mIsBigCard and 0.8) -- 设置学员图像

    -- 设置需要显示的卡牌属性
    local needBorder = false
    if type(cardShowAttrs) == "table" then
        for inex, item in pairs(cardShowAttrs) do
            if item == CardShowAttr.eBorder then -- 卡牌资质框
                self:setCardBorder(tempModel.quality)
            elseif item == CardShowAttr.eName then -- 卡牌的名称或学员属性名称
                self:setCardName(tempModel.name, tempModel.quality)
            elseif item == CardShowAttr.eNum then   -- 数量
                self:setCardCount(num and num > 0 and num or nil)
            elseif item == CardShowAttr.eNewCard then -- 新卡牌标识
                self:setNewCardMark()
            elseif item == CardShowAttr.eStar then -- 卡牌星星
                self:setCardStar(nil, tempModel.valueLv)
            elseif item == CardShowAttr.eQuality then
                self:setCardQuality(tempModel.quality)
            elseif item == CardShowAttr.eSelected then
                self:setSelectedImg()
            end
        end

        self:setDebrisMark()
    end

    -- 如果调用者之前已经设置过透明度，需要重新调用一次
    if self.mOpacity then
        self:setOpacity(self.mOpacity)
    end

    return self.mShowAttrControl
end

-- 设置战灵
function CardNode:setWarfare(warfarInfo, cardShowAttrs)
    self.mInstanceData = warfarInfo
    self.mModelId = warfarInfo and warfarInfo.ModelId
    self.mResourceTypeSub = nil

    if not warfarInfo or not warfarInfo.ModelId then
        return self.mShowAttrControl
    end
    local tempModel = WarfarespiritModel.items[warfarInfo.ModelId]
    if not tempModel then
        return self.mShowAttrControl
    end
    self:setSubControlVisible(false)
    self.mResourceTypeSub = tempModel.typeID

    -- 默认需要显示资质框
    if not cardShowAttrs then
        cardShowAttrs = {CardShowAttr.eBorder}
    end

    --    if tempModel.starsNum > 0 then
    --        table.insert(cardShowAttrs, CardShowAttr.eStar)
    --    end

    --
    local bgImg = defBigSizeRef
    if not self.mIsBigCard then
        bgImg = string.format("%s.png", tempModel.bgPic)
        if not CheckFileExist(bgImg) then
            bgImg = defSmallSizeRef
        end
    end

    self:setCardContentSize(self.mIsBigCard and bgImg or defSmallSizeRef)
    self:setCardImage(bgImg) -- 设置背景图像

    --设置
    if not self.mIsBigCard then
        local cardImg = cc.Sprite:create(string.format("%s.png", tempModel.pic))
        cardImg:setPosition(cc.p(self.mWidth / 2, self.mHeight / 2))
        self:addChild(cardImg)
    end


    -- 设置需要显示的卡牌属性
    local quality = table.foreach(QualityModel.items,function ( k,v )
        if v.colorLV == tempModel.colorLV then
            return k
        end
    end)

    if cardShowAttrs then
        for inex, item in pairs(cardShowAttrs) do
            if item == CardShowAttr.eBorder then -- 卡牌资质框
            self:setCardBorder(quality)
            elseif item == CardShowAttr.eSunshine then  -- 光芒效果
            self:setSunshine(quality)
            elseif item == CardShowAttr.eName then -- 卡牌的名称或学员属性名称
            self:setCardName(tempModel.name, quality)
            elseif item == CardShowAttr.eNum then   -- 数量
            self:setCardCount(warfarInfo.Num and warfarInfo.Num > 0 and warfarInfo.Num or nil)
            elseif item == CardShowAttr.eNewCard then -- 新卡牌标识
            self:setNewCardMark()
            elseif item == CardShowAttr.eBattle then -- 已上阵标识
            self:setBattleMark()
            elseif item == CardShowAttr.eLevel then -- 卡牌强化等级
            self:setCardLevel(warfarInfo.Lv or tempModel.LV)
            elseif item == CardShowAttr.eSelected then
                self:setSelectedImg()
            end
        end
    end

    -- 如果调用者之前已经设置过透明度，需要重新调用一次
    if self.mOpacity then
        self:setOpacity(self.mOpacity)
    end

    return self.mShowAttrControl
end

--- 设置玩家属性
--[[
-- 参数
    playerAttr: 玩家某属性值，其中包含的字段为：
        {
            ResourceTypeSub:资源类型
            Num:数量
        }

    cardShowAttrs: 卡牌上需要显示的属性，枚举 CardShowAttr 值的集合

-- 返回值，需要显示属性控件列表，用枚举 CardShowAttr 值作为下标，格式为：
    {
        [CardShowAttr值] = {
            sprite = nil,   -- 如果属性有图片标识或背景，则用这个字段存放 CCSprite
            label = nil,    -- 如果属性需要文字显示，则用这个字段存放显示文字的label
            node = nil,     -- 如果属性需要多个控件表示（比如星级），则多个控件会放在一个node上，
        }
    }
 ]]
function CardNode:setPlayerAttr(playerAttr, cardShowAttrs)
    if not playerAttr or not playerAttr.ResourceTypeSub then
        print("CardNode:setPlayerAttr playerAttr or playerAttr.ResourceTypeSub is nil, so return")
        return self.mShowAttrControl
    end
    self:setSubControlVisible(false)

    local tempPlayerAttr
    if playerAttr.ResourceTypeSub == ResourcetypeSub.eRawGold then  -- 原始金币 需要特殊处理
        tempPlayerAttr = clone(playerAttr)
        tempPlayerAttr.ResourceTypeSub = ResourcetypeSub.eGold
        tempPlayerAttr.Num = tempPlayerAttr.Num * NetworkResData:getPlayerInfo().Lv
    else
        tempPlayerAttr = playerAttr
    end

    -- 默认需要显示资质框
    if not cardShowAttrs then
        cardShowAttrs = {CardShowAttr.eBorder}
    end
    --
    local cardImg = GetPlayerAttrImage(tempPlayerAttr.ResourceTypeSub, true)
    if not CheckFileExist(cardImg) then
        print("CardNode:setPlayerAttr not found cardImg:", cardImg, tempPlayerAttr.ResourceTypeSub)
        cardImg = defSmallSizeRef
    end
    self:setCardContentSize(defSmallSizeRef)
    self:setCardImage(cardImg) -- 设置学员图像

    -- 玩家属性对应的资质框，默认为金色
    local attrQuality = {
--        [ResourcetypeSub.eEXP] = 17,        -- "经验值"
--        [ResourcetypeSub.eVIT] = 17,        -- "体力值"
--        [ResourcetypeSub.eSTA] = 17,        -- "耐力值"
--        [ResourcetypeSub.eVIPEXP] = 17,     -- "VIP经验值"
--        [ResourcetypeSub.eDiamond] = 17,    -- "钻石"
        [ResourcetypeSub.eGold] = 11,       -- "金币"
--        [ResourcetypeSub.eContribution] = 17, -- "贡献"
--        [ResourcetypeSub.eCredit] = 17,     -- "学分"
--        [ResourcetypeSub.ePVPCoin] = 17,    -- "声望"
--        [ResourcetypeSub.eHeroCoin] = 17,   -- "勾玉"
        [ResourcetypeSub.eHeroExp] = 11,    -- "魂晶"
--        [ResourcetypeSub.eGDDHCoin] = 17,   -- "武勋"
--        [ResourcetypeSub.eBossCoin] = 17,   -- "积分"
--        [ResourcetypeSub.eGXCoin] = 17,     -- "灵核"
--        [ResourcetypeSub.eZBCoin] = 17,     -- "灵魂碎片"
--        [ResourcetypeSub.eGXExp] = 17,      -- "妖髓经验"
    }

    -- 设置需要显示的卡牌属性
    if cardShowAttrs then
        for inex, item in pairs(cardShowAttrs) do
            if item == CardShowAttr.eBorder then -- 卡牌资质框
                self:setCardBorder(attrQuality[tempPlayerAttr.ResourceTypeSub] or 17)
            elseif item == CardShowAttr.eSunshine then  -- 光芒效果
                self:setSunshine(attrQuality[tempPlayerAttr.ResourceTypeSub] or 17)
            elseif item == CardShowAttr.eName then -- 卡牌的名称或学员属性名称
                self:setCardName(ResourcetypeSubName[tempPlayerAttr.ResourceTypeSub], attrQuality[tempPlayerAttr.ResourceTypeSub] or 17)
            elseif item == CardShowAttr.eNum then   -- 数量
                self:setCardCount(tempPlayerAttr.Num)
            elseif item == CardShowAttr.eSelected then
                self:setSelectedImg()
            end
        end
    end

    -- 钻石需要特效
    if tempPlayerAttr.ResourceTypeSub == ResourcetypeSub.eDiamond and self.mSuperHeroNeedEffect then
        ui.newEffect({
            parent = self,
            effectName = "effect_ui_dapeikuang_tishi",
            position = cc.p(self.mWidth / 2, self.mHeight / 2),
            loop = true,
            endRelease = true,
        })
    end

    -- 如果调用者之前已经设置过透明度，需要重新调用一次
    if self.mOpacity then
        self:setOpacity(self.mOpacity)
    end

    return self.mShowAttrControl
end

--- 设置为小伙伴
--[[
-- 参数
    cardShowAttrs: 卡牌上需要显示的属性，枚举 CardShowAttr 值的集合

-- 返回值，需要显示属性控件列表，用枚举 CardShowAttr 值作为下标，格式为：
    {
        [CardShowAttr值] = {
            sprite = nil,   -- 如果属性有图片标识或背景，则用这个字段存放 CCSprite
            label = nil,    -- 如果属性需要文字显示，则用这个字段存放显示文字的label
            node = nil,     -- 如果属性需要多个控件表示（比如星级），则多个控件会放在一个node上，
        }
    }
 ]]
function CardNode:setMate(cardShowAttrs)
    self:setSubControlVisible(false)

    self:setCardContentSize(defSmallSizeRef)
    self:setCardImage("dw_6.png") -- 设置道具图像

    -- 设置需要显示的卡牌属性
    if cardShowAttrs then
        for inex, item in pairs(cardShowAttrs) do
            if item == CardShowAttr.eName then -- 卡牌的名称或学员属性名称
                self:setCardName(TR("小伙伴"))
                local tempLabel = self.mShowAttrControl[CardShowAttr.eName].label
                if tempLabel then
                    tempLabel:setAnchorPoint(cc.p(0.5, 0.5))
                    tempLabel:setPosition(cc.p(self.mWidth / 2, self.mHeight / 2))
                end
            elseif item == CardShowAttr.eSelected then
                self:setSelectedImg()
            end
        end
    end

    -- 如果调用者之前已经设置过透明度，需要重新调用一次
    if self.mOpacity then
        self:setOpacity(self.mOpacity)
    end
    return self.mShowAttrControl
end

--- 设置为神域争霸飞行器芯片
--[[
-- 参数
    cardShowAttrs: 卡牌上需要显示的属性，枚举 CardShowAttr 值的集合
    imgName: 需要显示的图片名字
    extraImgName: 而外需要显示的图片

-- 返回值，需要显示属性控件列表，用枚举 CardShowAttr 值作为下标，格式为：
    {
        [CardShowAttr值] = {
            sprite = nil,   -- 如果属性有图片标识或背景，则用这个字段存放 CCSprite
            label = nil,    -- 如果属性需要文字显示，则用这个字段存放显示文字的label
            node = nil,     -- 如果属性需要多个控件表示（比如星级），则多个控件会放在一个node上，
        }
    }
 ]]
function CardNode:setChip(chipInfo, cardShowAttrs)
    if not chipInfo then
        print("CardNode:setChip chipInfo is nil, so return")
        return self.mShowAttrControl
    end
    local tempModelId = chipInfo.ModelId or chipInfo.ChipModelId
    if not tempModelId then
        print("CardNode:setChip ModelId is nil, so return")
        return self.mShowAttrControl
    end

    local tempModel = GoddomainChipModel.items[tempModelId]
    if not tempModel then
        print("CardNode:setChip tempModel is nil for ID=" .. tostring(tempModelId))
        return self.mShowAttrControl
    end
    local num       = chipInfo.Num or 1

    -- 默认需要显示资质框
    if not cardShowAttrs then
        cardShowAttrs = {CardShowAttr.eBorder}
    end

    local cardImg = tempModel.pic .. ".png"
    if not CheckFileExist(cardImg) then
        cardImg = "c_2.png"
    end

    self:setCardContentSize(defSmallSizeRef)
    self:setCardImage(cardImg) -- 设置学员图像

    -- 设置需要显示的卡牌属性
    if type(cardShowAttrs) == "table" then
        for inex, item in pairs(cardShowAttrs) do
            if item == CardShowAttr.eBorder then -- 卡牌资质框
                self:setCardBorder(tempModel.quality)
            elseif item == CardShowAttr.eName then -- 卡牌的名称或学员属性名称
                self:setCardName(tempModel.name, tempModel.quality)
            elseif item == CardShowAttr.eNum then   -- 数量
                self:setCardCount(num and num > 0 and num or nil)
            elseif item == CardShowAttr.eQuality then
                self:setCardQuality(tempModel.quality)
            elseif item == CardShowAttr.eSelected then
                self:setSelectedImg()
            elseif item == CardShowAttr.eChipType then
                local tempBuffModel = GoddomainChipLvBuffRelation.items[tempModel.ID]
                if tempBuffModel and next(tempBuffModel) then
                    local tempBuffId = tempBuffModel[0].buffID
                    local tempBuffType = GoddomainChipbuffModel.items[tempBuffId].buffFireType
                    self:setChipType(tempBuffType)
                end
            end
        end
    end

    -- 如果调用者之前已经设置过透明度，需要重新调用一次
    if self.mOpacity then
        self:setOpacity(self.mOpacity)
    end

    return self.mShowAttrControl
end

function CardNode:setDemonFashion( info, cardShowAttrs )
    if not info then
        print("CardNode:setDemonFashion info is nil, so return")
        return self.mShowAttrControl
    end
    local tempModelId = info.ModelId
    if not tempModelId then
        print("CardNode:setDemonFashion ModelId is nil, so return")
        return self.mShowAttrControl
    end

    local tempModel = DemonFashionModel.items[tempModelId]
    if not tempModel then
        print("CardNode:setDemonFashion tempModel is nil for ID=" .. tostring(tempModelId))
        return self.mShowAttrControl
    end
    -- 默认需要显示资质框
    if not cardShowAttrs then
        cardShowAttrs = {CardShowAttr.eBorder}
    end

    local cardImg = tempModel.headerPic .. ".png"
    if not CheckFileExist(cardImg) then
        cardImg = "c_2.png"
    end

    self:setCardContentSize(defSmallSizeRef)
    self:setCardImage(cardImg) -- 设置学员图像

    -- 设置需要显示的卡牌属性
    if type(cardShowAttrs) == "table" then
        for inex, item in pairs(cardShowAttrs) do
            if item == CardShowAttr.eBorder then -- 卡牌资质框
                self:setCardBorder(18, false, isSuperHero(18) and "c_175.png")      -- 算是神将时装，就是神将的quality
            elseif item == CardShowAttr.eName then -- 卡牌的名称或学员属性名称
                self:setCardNameByColorLv(tempModel.name, 7, nil, true)
            elseif item == CardShowAttr.eNum then   -- 数量
                self:setCardCount(info.Num or 0)
            elseif item == CardShowAttr.eSelected then
                self:setSelectedImg()
            end
        end
    end

    -- 如果调用者之前已经设置过透明度，需要重新调用一次
    if self.mOpacity then
        self:setOpacity(self.mOpacity)
    end

    return self.mShowAttrControl
end

--- 设置为空卡牌
--[[
-- 参数
    cardShowAttrs: 卡牌上需要显示的属性，枚举 CardShowAttr 值的集合
    imgName: 需要显示的图片名字
    extraImgName: 而外需要显示的图片

-- 返回值，需要显示属性控件列表，用枚举 CardShowAttr 值作为下标，格式为：
    {
        [CardShowAttr值] = {
            sprite = nil,   -- 如果属性有图片标识或背景，则用这个字段存放 CCSprite
            label = nil,    -- 如果属性需要文字显示，则用这个字段存放显示文字的label
            node = nil,     -- 如果属性需要多个控件表示（比如星级），则多个控件会放在一个node上，
        }
    }
 ]]
function CardNode:setEmpty(cardShowAttrs, imgName, extraImgName)
    self:setSubControlVisible(false)

    local cardImg = imgName or self.mIsBigCard and defBigSizeRef or defSmallSizeRef  -- 卡牌图
    self:setCardContentSize(cardImg)
    self:setCardImage(cardImg) -- 设置道具图像
    -- 设置需要显示的卡牌属性
    if cardShowAttrs then
        for inex, item in pairs(cardShowAttrs) do
            if item == CardShowAttr.eName then -- 卡牌的名称或学员属性名称
                self:setCardName(TR("未添加"))
            elseif item == CardShowAttr.eAddMark then
                self:setAddMark()
            elseif item == CardShowAttr.eSelected then
               self:setSelectedImg()
            end
        end
    end
    if extraImgName then
        self:setCardExtraImg(extraImgName)
    end

    -- 如果调用者之前已经设置过透明度，需要重新调用一次
    if self.mOpacity then
        self:setOpacity(self.mOpacity)
    end
    return self.mShowAttrControl
end

--- 重写设置透明度函数
--[[function CardNode:setOpacity(opacity)
    self.mOpacity = opacity
    for index, child in pairs(self:getChildren()) do
        if child.setOpacity then  -- child ~= self.mQualitySprite and
            child:setOpacity(opacity)
        end
    end
end

--- 重写获取透明度函数
function CardNode:getOpacity(opacity)
    return self.mOpacity or 255
end--]]

--- 获取卡牌的显示大小
function CardNode:getContentSize()
    return cc.size(self.mWidth, self.mHeight)
end

function CardNode:setGray(needGray)
    if self.mBgSprite then
        self.mBgSprite:setGray(needGray)
    end
    if self.mQualitySprite then
        self.mQualitySprite:setGray(needGray)
    end
end

--- 设置点击的回调函数
function CardNode:setClickCallback(onClickCallback)
    self.onClickCallback = onClickCallback
end

--- 返回卡牌属性
function CardNode:getAttrControl()
    return self.mShowAttrControl
end

--设置卡牌能否点动

function CardNode:setNewTouchEnabled(isTouch)
    self.mIsTouchEnabled = isTouch
end
--- ============================ 私有函数区域 ============================

-- 设置触摸事件
function CardNode:setOnTouch()
    self:setTouchEnabled(self.mIsTouchEnabled)

    local beginPos
    self:addTouchEventListener(function(sender, eventType)
        if eventType == ccui.TouchEventType.began then
--            local tempPosX, tempPosY = sender:getPosition()
--            beginPos = sender:convertToWorldSpace(cc.p(tempPosX, tempPosY))
            beginPos = sender:getTouchBeganPosition()
            self.mTime = 0
            if self.onLongClickCallBack then
                self:setTimer()
            end
        elseif eventType == ccui.TouchEventType.ended then
--            local tempPosX, tempPosY = sender:getPosition()
--            local endPos = sender:convertToWorldSpace(cc.p(tempPosX, tempPosY))
            local endPos = sender:getTouchEndPosition()
            local bp = beginPos or endPos
            local distance = math.sqrt(math.pow(endPos.x - bp.x, 2) + math.pow(endPos.y - bp.y, 2))
            if self.onClickCallback and distance < (45 * (Adapter.MinScale or 1)) then
                if self.mIsTouchEnabled ~= false then
                    if self.onLongClickCallBack then
                        self:stopTimer()
                    end
                    if self.mTime == 0 then
                        self.onClickCallback(sender, eventType)
                    end
                end
            end
        end
    end)
end

function CardNode:setTimer()
     schedule(self,function ()
         self.mTime = self.mTime + 1
        if self.onLongClickCallBack then
            self.onLongClickCallBack()
        end
        end,0.4)
end

function CardNode:stopTimer( ... )
    self:stopAllActions()
    if self.onLongOverCallBack and self.mTime > 0 then
        self.onLongOverCallBack()
    end
end

-- 设置是否是大卡
function CardNode:setIsBigCard(isBigCard)
    if isBigCard ~= nil and isBigCard ~= self.mIsBigCard then
        self.mIsBigCard = isBigCard
        self:removeAllChildren()
        self.mBgSprite = nil
        self.mExtraSprite = nil
        self.mBigAttrBgSprite = nil
        self.mShowAttrControl = {}
    end
end

-- 检测显示大卡名字、等级、进阶等属性等背景
function CardNode:checkBigAttrBg()
    if not self.mIsBigCard then
        return
    end
    if self.mBigAttrBgSprite then
        self.mBigAttrBgSprite:setVisible(true)
    else
        self.mBigAttrBgSize = ui.getImageSize("c_11.png")
        self.mBigAttrBgSprite = ui.newSprite("c_11.png")
        self.mBigAttrBgSprite:setPosition(cc.p(self.mWidth / 2, self.mHeight))
        self:addChild(self.mBigAttrBgSprite, CardShowAttr.eSelected)
    end
end

-- 获取特殊将进阶后小图片的后缀
--[[
    突破变身规则：
        9个神将（刘备，曹操，孙权，吕布，董卓，貂蝉，张角，左慈，华佗）  +1变头像，+3变武器，+5增加背饰，+7加特效
        其他紫将：+5变武器，+7加特效
    主角：每突破一次都会换装，头像都会变
 ]]
function CardNode:getSpecialHeroStepImg(raceID, step)
    local ret = step > 0 and "01" or "00"
    if raceID == 0 then -- 主角
        ret = string.format("%02d", step)
    end
    return ret
end

-- 根据图片设置卡牌的大小
function CardNode:setCardContentSize(imgName)
    local tempSize = ui.getImageSize(imgName)
    self.mWidth, self.mHeight = tempSize.width, tempSize.height
    self:setContentSize(cc.size(self.mWidth, self.mHeight))
end

-- 更具颜色等级获取小卡牌边框
function CardNode:getQualitySmallImageByColorLv(colorLv)
    if colorLv == 1 then   -- 白色
        return "c_1.png"
    elseif colorLv == 2 then -- 绿色
        return "c_2.png"
    elseif colorLv == 3 then -- 蓝色
        return "c_3.png"
    elseif colorLv == 4 then -- 紫色
        return "c_4.png"
    elseif colorLv == 5 then -- 橙色
        return "c_5.png"
    elseif colorLv == 6 then -- 粉色
        return "c_6.png"
    elseif colorLv == 7 then -- 红色
        return "c_175.png"
    elseif colorLv == 8 then -- 金色
        return "c_251.png"
    else
        return "c_1.png"  -- 默认白色
    end
end 

-- 根据卡牌的资质获取资质小边框图片
function CardNode:getQualitySmallImage(quality)
    local tempModel = QualityModel.items[quality]
    local colorLv = tempModel and tempModel.colorLV or 1
    return self:getQualitySmallImageByColorLv(colorLv)
end

-- 更具颜色等级获取大卡牌边框
function CardNode:getQualityBigImageByColorLv(colorLv)
    if colorLv == 1 then   -- 白色
        return "c_86.png"
    elseif colorLv == 2 then -- 绿色
        return "c_87.png"
    elseif colorLv == 3 then -- 蓝色
        return "c_88.png"
    elseif colorLv == 4 then -- 紫色
        return "c_89.png"
    elseif colorLv == 5 then -- 橙色
        return "c_90.png"
    elseif colorLv == 6 then -- 粉色
        return "c_90.png"
    elseif colorLv == 7 then -- 红色
        return "c_90.png"
    elseif colorLv == 8 then -- 金色
        return "c_90.png"
    else
        return "c_86.png"  -- 默认白色
    end
end

-- 根据卡牌的资质获取资质大边框图片
function CardNode:getQualityBigImage(quality)
    require("Config.QualityModel")
    local tempModel = QualityModel.items[quality]
    local colorLv = tempModel and tempModel.colorLV or 1

    return self:getQualityBigImageByColorLv(colorLv)
end

-- 根据卡牌的资质获取闪光图片
function CardNode:getQualitySunshineImage(quality)
    require("Config.QualityModel")
    local tempModel = QualityModel.items[quality]
    local tempStep = tempModel and tempModel.colorLV or 1
    if tempStep == 1 then   -- 白色
        return "c_92.png"
    elseif tempStep == 2 then -- 绿色
        return "c_92.png"
    elseif tempStep == 3 then -- 蓝色
        return "c_92.png"
    elseif tempStep == 4 then -- 紫色
        return "c_92.png"
    elseif tempStep == 5 then -- 橙色
        return "c_92.png"
    elseif tempStep == 6 then -- 红色
        return "c_92.png"
    elseif tempStep == 7 then -- 金色
        return "c_92.png"
    elseif tempStep == 8 then -- 金色
        return "c_92.png"
    else
        return "c_92.png"  -- 默认白色
    end
end

-- 设置卡牌上子控件不显示
function CardNode:setSubControlVisible(isVisible)
    if self.mBgSprite then
        self.mBgSprite:setVisible(isVisible or false)
    end
    if self.mExtraSprite then
        self.mExtraSprite:setVisible(false)
    end
    if self.mBigAttrBgSprite then
        self.mBigAttrBgSprite:setVisible(false)
    end

    for index, item in pairs(CardShowAttr) do
        local tempControls = self.mShowAttrControl[item]
        if tempControls then
            if tempControls.node then
                tempControls.node:setVisible(isVisible or false)
            elseif tempControls.sprite then
                tempControls.sprite:setVisible(isVisible or false)
            elseif tempControls.label then
                tempControls.label:setVisible(isVisible or false)
            end
        end
    end
end

-- 设置卡牌的物品图片
function CardNode:setCardImage(imageName,scale)
    local tempImg = imageName or "c_21.png"
    if self.mBgSprite then
        self.mBgSprite:setVisible(true)
        self.mBgSprite:setTexture(tempImg)
        local tempSize = self.mBgSprite:getContentSize()
        self.mBgSprite:setPosition(cc.p(self.mWidth / 2, self.mHeight / 2))
    else
        self.mBgSprite = ui.newSprite(tempImg)
        self.mBgSprite:setPosition(cc.p(self.mWidth / 2, self.mHeight / 2))
        self:addChild(self.mBgSprite)
    end
    if scale then
        self.mBgSprite:setScale(scale)
    end
end

-- 设置卡牌的骨骼动画像
function CardNode:setCardSpine(info)
    local nodeSize = cc.size(self.mWidth, self.mHeight)

    if self.mFigureNode then
        self.mFigureNode:removeAllChildren()
    else
        self.mFigureNode = cc.Node:create()
        self.mFigureNode:setContentSize(nodeSize)
        self:addChild(self.mFigureNode)
    end

    if info.HeroModelId then
        self.mFigureNode.spine = figure.createFigure({
            heroModelID = info.HeroModelId,
            parent =  self.mFigureNode,
            position = cc.p(nodeSize.width / 2, 0),
            scale = 0.8,   -- 妖鬼妃 特殊处理
        })
    elseif info.HeroFashionModelId then -- 时装
        local tempModel = FashionModel and FashionModel.items and FashionModel.items[info.HeroFashionModelId]
        if tempModel and tempModel.actionPic then
            self.mFigureNode.spine = figure.createFigure({
                figureName = tempModel.actionPic,
                parent =  self.mFigureNode,
                position = cc.p(nodeSize.width / 2, 0),
                scale = 0.8,   -- 妖鬼妃 特殊处理
            })
        elseif info.FallbackHeroModelId then
            self.mFigureNode.spine = figure.createFigure({
                heroModelID = info.FallbackHeroModelId,
                parent =  self.mFigureNode,
                position = cc.p(nodeSize.width / 2, 0),
                scale = 0.8,
            })
        end
    elseif info.DemonFashionModelId then
        local tempModel = DemonFashionModel and DemonFashionModel.items and DemonFashionModel.items[info.DemonFashionModelId]
        if tempModel and tempModel.actionPic then
            self.mFigureNode.spine = figure.createFigure({
                figureName = tempModel.actionPic,
                parent =  self.mFigureNode,
                position = cc.p(nodeSize.width / 2, 0),
                scale = 0.8,        
            })
        elseif info.FallbackHeroModelId then
            self.mFigureNode.spine = figure.createFigure({
                heroModelID = info.FallbackHeroModelId,
                parent =  self.mFigureNode,
                position = cc.p(nodeSize.width / 2, 0),
                scale = 0.8,
            })
        end
    end

    self.mFigureNode:setPosition(0, 100)
end

-- 设置卡牌额外的图片
function CardNode:setCardExtraImg(extraImg)
    if not extraImg then
        return
    end

    if self.mExtraSprite then
        self.mExtraSprite:setVisible(true)
        self.mExtraSprite:setTexture(extraImg)
        local tempSize = self.mExtraSprite:getContentSize()
        self.mExtraSprite:setPosition(cc.p(self.mWidth / 2, self.mHeight / 2))
    else
        self.mExtraSprite = ui.newSprite(extraImg)
        self.mExtraSprite:setPosition(cc.p(self.mWidth / 2, self.mHeight / 2))
        self:addChild(self.mExtraSprite)
    end
end

-- 设置卡牌的资质
function CardNode:setCardBorder(quality, scale, specifiedImage)
    local tempModel = QualityModel.items[quality]
    local colorLv = tempModel and tempModel.colorLV or 1

    self:setCardBorderByColorLv(colorLv, scale, specifiedImage)
end

-- 根据颜色等级设置卡牌的
function CardNode:setCardBorderByColorLv(colorLv, scale, specifiedImage)
    local tempImg = specifiedImage or self.mIsBigCard and self:getQualityBigImageByColorLv(colorLv) or 
                    self:getQualitySmallImageByColorLv(colorLv)
    if not tempImg or tempImg == "" then
        return
    end

    if self.mQualitySprite then
        self.mQualitySprite:setVisible(true)
        self.mQualitySprite:setTexture(tempImg)
        local tempSize = self.mQualitySprite:getContentSize()
        self.mQualitySprite:setPosition(cc.p(self.mWidth / 2, self.mHeight / 2))
    else
        self.mQualitySprite = ui.newSprite(tempImg)
        self.mQualitySprite:setPosition(cc.p(self.mWidth / 2, self.mHeight / 2))
        self:addChild(self.mQualitySprite, CardShowAttr.eBorder)

        self.mShowAttrControl[CardShowAttr.eBorder] = {}
        self.mShowAttrControl[CardShowAttr.eBorder].sprite = self.mQualitySprite
    end
    if scale then
        self.mQualitySprite:setScale(scale)
    else
        self.mQualitySprite:setScale(1)
    end
end

-- 设置卡牌背景的闪光效果
function CardNode:setSunshine(quality)
    local tempImg = self:getQualitySunshineImage(quality)

    local tempControl = self.mShowAttrControl[CardShowAttr.eSunshine]
    if tempControl and tempControl.sprite then
        tempControl.sprite:setVisible(true)
        tempControl.sprite:setTexture(tempImg)
        local tempSize = tempControl.sprite:getContentSize()
        tempControl.sprite:setPosition(cc.p(self.mWidth / 2, self.mHeight / 2))
    else
        local tempSprite = ui.newSprite(tempImg)
        tempSprite:setPosition(cc.p(self.mWidth / 2, self.mHeight / 2))
        self:addChild(tempSprite, CardShowAttr.eSunshine)

        self.mShowAttrControl[CardShowAttr.eSunshine] = {}
        self.mShowAttrControl[CardShowAttr.eSunshine].sprite = tempSprite
    end
end

-- 设置卡牌的添加标识
function CardNode:setAddMark()
    local tempControl = self.mShowAttrControl[CardShowAttr.eAddMark]
    if tempControl and tempControl.sprite then
        tempControl.sprite:setVisible(true)
        tempControl.sprite:setPosition(cc.p(self.mWidth / 2, self.mHeight / 2))
    else
        local tempSprite = ui.newSprite("c_58.png")
        tempSprite:setPosition(cc.p(self.mWidth / 2, self.mHeight / 2))
        self:addChild(tempSprite)

        self.mShowAttrControl[CardShowAttr.eAddMark] = {}
        self.mShowAttrControl[CardShowAttr.eAddMark].sprite = tempSprite
    end
end

-- 设置卡牌的名字
function CardNode:setCardNameByColorLv(name, colorLv, offSetPosY, isSpecialHero)
    self:checkBigAttrBg()

    local nameLen = string.utf8len(name or "")
    local tempControl = self.mShowAttrControl[CardShowAttr.eName]
    if tempControl and tempControl.label then
        tempControl.label:setVisible(true)
        tempControl.label:setPosition(cc.p(self.mIsBigCard and self.mWidth / 2 + 10 or self.mWidth / 2, offSetPosY or self.mIsBigCard and self.mHeight or -5))
        tempControl.label:setString(name or "")
        tempControl.label:setColor(GetColorByColorLv(colorLv, 1))
    else
        local tempLabel = ui.newLabel({
            text        = name,
            size        = self.mIsBigCard and 26 or 20,
            color       = GetColorByColorLv(colorLv, 1),
            font        = _FONT_PANGWA,
            needOutLine = true,
            align       = ui.TEXT_ALIGN_CENTER,
            valign      = self.mIsBigCard and ui.TEXT_VALIGN_CENTER or ui.TEXT_VALIGN_TOP,
            x           = self.mIsBigCard and self.mWidth / 2 + 10 or self.mWidth / 2,
            y           = offSetPosY or self.mIsBigCard and self.mHeight or -5,
        })
        
        tempLabel:setAnchorPoint(cc.p(0.5, self.mIsBigCard and 0.5 or 1))
        if not self.mIsBigCard then
            local maxW = self.mWidth * 1.15
            local labelW = tempLabel:getContentSize().width
            if labelW > maxW and labelW > 0 then
                tempLabel:setScale(math.max(0.65, maxW / labelW))
            end
        end
        self:addChild(tempLabel, CardShowAttr.eName)

        self.mShowAttrControl[CardShowAttr.eName] = {}
        self.mShowAttrControl[CardShowAttr.eName].label = tempLabel
    end
end

-- 设置卡牌的名字
function CardNode:setCardName(name, quality, offSetPosY, isSpecialHero)
    local tempModel = QualityModel.items[quality]
    local colorLv = tempModel and tempModel.colorLV or 1
    self:setCardNameByColorLv(name, colorLv, offSetPosY, isSpecialHero)
end

-- 设置卡牌的等级
function CardNode:setCardLevel(level)
    self:checkBigAttrBg()

    local tempControl = self.mShowAttrControl[CardShowAttr.eLevel]
    if tempControl and tempControl.label then
        if tempControl.sprite then
            tempControl.sprite:setVisible(true)
        end
        tempControl.label:setVisible(true)
        tempControl.label:setString(string.format(TR("%d"), level or 0))
    else
        if not self.mShowAttrControl[CardShowAttr.eLevel] then
            self.mShowAttrControl[CardShowAttr.eLevel] = {}
        end

        if self.mIsBigCard then
            local tempLabel = ui.newLabel({
                text        = string.format(TR("%d"), level or 0),
                size        = self.mIsBigCard and 28 or 22,
                color       = ColorList.ccWhite,
                font        = _FONT_PANGWA,
                needOutLine = true,
                align       = ui.TEXT_ALIGN_LEFT,
                valign      = ui.TEXT_VALIGN_CENTER,
                x           = (self.mWidth - self.mBigAttrBgSize.width) / 2 + 60,
                y           = self.mHeight,
            })
            tempLabel:setAnchorPoint(cc.p(0.5, self.mIsBigCard and 0.5 or 1))
            self:addChild(tempLabel, CardShowAttr.eLevel)
            self.mShowAttrControl[CardShowAttr.eLevel].label = tempLabel
        else
            local tempSprite, tempLabel = ui.createLabelWithBg({
                bgFilename  = "c_49.png",
                labelStr    = string.format(TR("%d"), level or 0),
                fontSize    = 20,
                color       = ColorList.ccWhite,
                fontName    = _FONT_PANGWA,
                alignType   = ui.TEXT_ALIGN_CENTER,
                needOutLine = true,                  -- 是否需要阴影
            })
            tempSprite:setAnchorPoint(cc.p(1, 0))
            tempSprite:setPosition(cc.p(self.mWidth, 0))
            self:addChild(tempSprite, CardShowAttr.eLevel)

            self.mShowAttrControl[CardShowAttr.eLevel].sprite = tempSprite
            self.mShowAttrControl[CardShowAttr.eLevel].label = tempLabel
        end
    end
end

-- 设置卡牌的品阶
function CardNode:setCardStep(step, quality)
    self:checkBigAttrBg()

    local tempStr = string.format("%+d", step or 0)
    local tempControl = self.mShowAttrControl[CardShowAttr.eStep]
    if tempControl and tempControl.label then
        if tempControl.sprite then
            tempControl.sprite:setPosition(cc.p(0, self.mHeight))
        end 
        tempControl.label:setVisible(true)
        tempControl.label:setString(tempStr)
    else
        local tempLabel = ui.newLabel({
            text        = tempStr,
            size        = self.mIsBigCard and 28 or 22,
            color       = self.mIsBigCard and GetColorByQuality(quality, 1) or ColorList.ccWhite, -- GetColorByQuality(quality, 1),
            font        = _FONT_PANGWA,  -- self.mIsBigCard and _FONT_TITLE or
            needOutLine = true,                  -- 是否需要阴影
            align       = self.mIsBigCard and ui.TEXT_ALIGN_RIGHT or ui.TEXT_ALIGN_LEFT,
            valign      = self.mIsBigCard and ui.TEXT_VALIGN_CENTER or ui.TEXT_VALIGN_TOP,
            x           = self.mIsBigCard and ((self.mWidth + self.mBigAttrBgSize.width) / 2 - 40) or 0,
            y           = self.mHeight,
        })
        tempLabel:setAnchorPoint(cc.p(self.mIsBigCard and 1 or 0, self.mIsBigCard and 0.5 or 1))
        self:addChild(tempLabel, CardShowAttr.eStep)

        self.mShowAttrControl[CardShowAttr.eStep] = {}
        self.mShowAttrControl[CardShowAttr.eStep].label = tempLabel
    end
end

-- 设置卡牌数量
function CardNode:setCardCount(count)
    if not count or count < 0 then
        print("CardNode:setCardCount count is nil, or <= 0", count)
        return
    end

    -- On small cards with stacked count > 1, hide any bottom eLevel pill (zOrder 8) so it never covers eNum (zOrder 5)
    if not self.mIsBigCard and count and count > 1 then
        local lvCtrl = self.mShowAttrControl[CardShowAttr.eLevel]
        if lvCtrl then
            if lvCtrl.sprite and not tolua.isnull(lvCtrl.sprite) then
                lvCtrl.sprite:setVisible(false)
            end
            if lvCtrl.label and not tolua.isnull(lvCtrl.label) then
                lvCtrl.label:setVisible(false)
            end
        end
    end

    local tempControl = self.mShowAttrControl[CardShowAttr.eNum]
    if tempControl and tempControl.sprite and tempControl.label then
        tempControl.sprite:setVisible(true)
        tempControl.label:setVisible(true)
        tempControl.sprite:setPosition(cc.p(self.mWidth/ 2, 0))
        tempControl.label:setString(NumberToBigUnit(count or 0))
        local targetFontSize = count and (count > 1000) and 18 or 20
        if type(tempControl.label.setFontSize) == "function" then
            tempControl.label:setFontSize(targetFontSize)
        elseif type(tempControl.label.getTTFConfig) == "function" and type(tempControl.label.setTTFConfig) == "function" then
            local okCfg, ttfCfg = pcall(tempControl.label.getTTFConfig, tempControl.label)
            if okCfg and type(ttfCfg) == "table" and type(ttfCfg.fontFilePath) == "string" and #ttfCfg.fontFilePath > 0 then
                ttfCfg.fontSize = targetFontSize
                pcall(tempControl.label.setTTFConfig, tempControl.label, ttfCfg)
            elseif type(tempControl.label.setSystemFontSize) == "function" then
                pcall(tempControl.label.setSystemFontSize, tempControl.label, targetFontSize)
            end
        elseif type(tempControl.label.setSystemFontSize) == "function" then
            pcall(tempControl.label.setSystemFontSize, tempControl.label, targetFontSize)
        end
    else
        local tempSprite, tempLabel = ui.createLabelWithBg({
            bgFilename  = "c_49.png",
            labelStr    = NumberToBigUnit(count or 0),
            fontSize    = count and (count > 1000) and 18 or 20,
            fontName    = _FONT_PANGWA,
            color       = ColorList.ccWhite,
            alignType   = ui.TEXT_ALIGN_CENTER,
            needOutLine = true,                  -- 是否需要阴影
        })
        tempSprite:setAnchorPoint(cc.p(0.5, 0))
        tempSprite:setPosition(cc.p(self.mWidth/ 2, 0))
        self:addChild(tempSprite, CardShowAttr.eNum)

        self.mShowAttrControl[CardShowAttr.eNum] = {}
        self.mShowAttrControl[CardShowAttr.eNum].sprite = tempSprite
        self.mShowAttrControl[CardShowAttr.eNum].label = tempLabel
    end

    return self.mShowAttrControl[CardShowAttr.eNum].label
end

-- 设置卡牌的碎片标识
function CardNode:setDebrisMark()
    local tempControl = self.mShowAttrControl[CardShowAttr.eDebris]
    if tempControl and tempControl.sprite then
        tempControl.sprite:setVisible(true)
        tempControl.sprite:setPosition(cc.p(0, self.mHeight))
    else
        local tempSprite = ui.newSprite("c_44.png")
        tempSprite:setAnchorPoint(cc.p(0, 1))
        tempSprite:setPosition(cc.p(0, self.mHeight))
        self:addChild(tempSprite, CardShowAttr.eDebris)

        self.mShowAttrControl[CardShowAttr.eDebris] = {}
        self.mShowAttrControl[CardShowAttr.eDebris].sprite = tempSprite
    end
end

-- 设置新卡牌标识
function CardNode:setNewCardMark()
    local tempControl = self.mShowAttrControl[CardShowAttr.eNewCard]
    if tempControl and tempControl.sprite then
        tempControl.sprite:setVisible(true)
    else
        local tempSprite = ui.createNewSprite({})
        tempSprite:setAnchorPoint(cc.p(0.5, 0.5))
        tempSprite:setPosition(cc.p(20, self.mHeight - 20))
        self:addChild(tempSprite, CardShowAttr.eNewCard)

        self.mShowAttrControl[CardShowAttr.eNewCard] = {}
        self.mShowAttrControl[CardShowAttr.eNewCard].sprite = tempSprite
    end
end

-- 设置可以合成标识
function CardNode:setSyntheticMark()
    local tempControl = self.mShowAttrControl[CardShowAttr.eSynthetic]
    if tempControl and tempControl.sprite then
        tempControl.sprite:setVisible(true)
    else
        local tempSprite = ui.newSprite("c_132.png")
        tempSprite:setAnchorPoint(cc.p(1, 1))
        tempSprite:setPosition(cc.p(self.mWidth, self.mHeight))
        self:addChild(tempSprite, CardShowAttr.eSynthetic)

        self.mShowAttrControl[CardShowAttr.eSynthetic] = {}
        self.mShowAttrControl[CardShowAttr.eSynthetic].sprite = tempSprite
    end
end

-- 设置已上阵标识
function CardNode:setBattleMark()
    local tempControl = self.mShowAttrControl[CardShowAttr.eBattle]
    if tempControl and tempControl.sprite then
        tempControl.sprite:setVisible(true)
    else
        local tempSprite = ui.newSprite("c_133.png")
        tempSprite:setAnchorPoint(cc.p(1, 1))
        tempSprite:setPosition(cc.p(self.mWidth, self.mHeight))
        self:addChild(tempSprite, CardShowAttr.eBattle)

        self.mShowAttrControl[CardShowAttr.eBattle] = {}
        self.mShowAttrControl[CardShowAttr.eBattle].sprite = tempSprite
    end
end

-- 设置星星
function CardNode:setCardStar(quality, starNum)
    --策划已经取消掉星星
    local tempModel = quality and QualityModel.items[quality]
    local tempStarLv = starNum or tempModel and tempModel.starLV or 1
    local starSize = ui.getImageSize("c_30.png")

    local starScale = self.mIsBigCard and 1 or 0.5
    local tempControl = self.mShowAttrControl[CardShowAttr.eStar]
    if tempControl and tempControl.node then
        tempControl.node:setVisible(true)
        tempControl.node:setPosition(cc.p(self.mWidth / 2, self.mIsBigCard and 10 or 0))

        for i = 1, #tempControl.node.star do
            if i > tempStarLv then
                tempControl.node.star[i]:setVisible(false)
            else
                tempControl.node.star[i]:setVisible(true)
                tempControl.node.star[i]:setPosition(cc.p((2 * i - 1) / 2 * starSize.width * starScale, starSize.height / 2 * starScale))
            end
        end
        for i = #tempControl.node.star + 1, tempStarLv do
            local tempSprite = ui.newSprite("c_30.png")
            tempSprite:setPosition(cc.p((2 * i - 1) / 2 * starSize.width * starScale, starSize.height / 2 * starScale))
            tempSprite:setScale(starScale)
            tempControl.node:addChild(tempSprite)
            table.insert(tempControl.node.star, tempSprite)
        end
    else
        local tempNode = cc.Layer:create()
        tempNode:setAnchorPoint(cc.p(0.5, 0))
        tempNode:ignoreAnchorPointForPosition(false)
        tempNode:setContentSize(cc.size(starSize.width * tempStarLv * starScale, starSize.height * starScale))
        tempNode:setPosition(cc.p(self.mWidth / 2, self.mIsBigCard and 10 or 0))
        self:addChild(tempNode, CardShowAttr.eStar)

        tempNode.star = {}

        for i = 1, tempStarLv do
            local tempSprite = ui.newSprite("c_30.png")
            tempSprite:setPosition(cc.p((2 * i - 1) / 2 * starSize.width * starScale, starSize.height / 2 * starScale))
            tempSprite:setScale(starScale)
            tempNode:addChild(tempSprite)
            table.insert(tempNode.star, tempSprite)
        end
        self.mShowAttrControl[CardShowAttr.eStar] = {}
        self.mShowAttrControl[CardShowAttr.eStar].node = tempNode
    end
end

-- 设置资质
function CardNode:setCardQuality(quality)
    local tempStr = self.mIsBigCard and string.format(TR("资质:%d"), quality or 0) or string.format(TR("资质%d"), quality or 0)
    local tempControl = self.mShowAttrControl[CardShowAttr.eQuality]
    if tempControl and tempControl.tempLabel then
        tempControl.tempLabel:setVisible(true)
        tempControl.tempLabel:setString(tempStr)
    else
        local tempLabel = ui.newLabel({
            text        = tempStr,
            size        = self.mIsBigCard and 28 or 19,
            color       = self.mIsBigCard and ColorList.ccGold or GetColorByQuality(quality, 1),
            font        = _FONT_PANGWA, --self.mIsBigCard and _FONT_DEFAULT or _FONT_TITLE,
            needOutLine = true,
            align       = ui.TEXT_ALIGN_CENTER,
            valign      = ui.TEXT_VALIGN_CENTER,
            x           = self.mIsBigCard and (self.mWidth / 2) or (self.mWidth - 25),
            y           = self.mIsBigCard and (self.mHeight * 0.15) or (self.mHeight - 10),
        })
        self:addChild(tempLabel, CardShowAttr.eQuality)
        if not self.mIsBigCard then
            tempLabel:setRotation(30)
        end
        self.mShowAttrControl[CardShowAttr.eQuality] = {}
        self.mShowAttrControl[CardShowAttr.eQuality].label = tempLabel
    end
end

-- 设置阵营
function CardNode:setHeroRace(heroModel)
    local tempControl = self.mShowAttrControl[CardShowAttr.eHeroRace]
    if tempControl and tempControl.sprite then
        self:removeChild(tempControl.sprite)
        self.mShowAttrControl[CardShowAttr.eHeroRace] = nil
    end

    -- 获取阵营相关的信息
    local raceInfo = {
        [0] = { -- 主
            image = "c_225.png",
            raceName = TR("主")
        },
        [1] = { -- 犬
            image = "c_239.png", -- c_202.png
            raceName = TR("犬"),
            raceNameColor = cc.c3b(0xFF, 0x2F, 0x25),
        },
        [2] = { -- 杀
            image = "c_241.png", -- c_215.png
            raceName = TR("杀"),
            raceNameColor = cc.c3b(0xB3, 0xFF, 0x99),
        },
        [3] = { -- 奈
            image = "c_240.png", -- c_201.png
            raceName = TR("奈"),
            raceNameColor = cc.c3b(0xF9, 0x9E, 0xFF),
        }
    }

    if self.mIsBigCard then
        -- 学员攻防辅信息
        local offAndDefInfo = {
            "c_207.png",
            "c_205.png",
            "c_206.png"
        }

        local tempBgImg
        local nameOffset, typeOffset = cc.p(0, 0), cc.p(0, 0)
        if raceInfo[heroModel.raceID] then
            if heroModel.quality == 15 and heroModel.specialType ~= 255 then  -- 15资质的非主角
                if isSuperHero(heroModel.quality) then
                    tempBgImg = "c_237.png"  -- c_200.png
                else
                    tempBgImg = "c_238.png"  -- c_199.png
                end
                nameOffset = cc.p(3, -11)
                typeOffset = cc.p(3, -9)
            elseif heroModel.quality == 18 and heroModel.specialType ~= 255 then
                tempBgImg = "c_237.png"
                nameOffset = cc.p(3, -11)
                typeOffset = cc.p(3, -9)
            else
                tempBgImg = raceInfo[heroModel.raceID].image
            end
        end

        if tempBgImg and tempBgImg ~= "" then
            local tempBgSize = ui.getImageSize(tempBgImg)
            local tempBgSprite = ui.newSprite(tempBgImg)
            tempBgSprite:setPosition(cc.p(self.mWidth * 0.15, self.mHeight * 0.73))
            self:addChild(tempBgSprite, CardShowAttr.eHeroRace)
            self.mShowAttrControl[CardShowAttr.eHeroRace] = {}
            self.mShowAttrControl[CardShowAttr.eHeroRace].sprite = tempBgSprite

            if heroModel.specialType ~= 255 then
                local raceName = heroModel.raceID ~= 0 and raceInfo[heroModel.raceID].raceName or TR("中")
                local raceColor = heroModel.raceID ~= 0 and raceInfo[heroModel.raceID].raceNameColor or ColorList.ccGold

                -- 阵营的名称
                local tempLabel = ui.newLabel({
                    text            = raceName,
                    size            = 26,
                    color           = raceColor,
                    font            = _FONT_TITLE,
                    needOutLine     = true,
                    align           = ui.TEXT_ALIGN_CENTER,
                    valign          = ui.TEXT_VALIGN_CENTER,
                    x               = tempBgSize.width * 0.5 + nameOffset.x,
                    y               = tempBgSize.height * 0.72 + nameOffset.y,
                })
                tempBgSprite:addChild(tempLabel)

--                -- 学员攻防辅类型
--                if offAndDefInfo[heroModel.offAndDefType] then
--                    local tempSprite = ui.newSprite(offAndDefInfo[heroModel.offAndDefType])
--                    tempSprite:setPosition(cc.p(tempBgSize.width * 0.5 + typeOffset.x, tempBgSize.height * 0.42 + typeOffset.y))
--                    tempBgSprite:addChild(tempSprite)
--                end
            end
        end
    else
        local tempBgImg
        local nameOffset = cc.p(0, 0)
        if raceInfo[heroModel.raceID] then
            if heroModel.quality == 15 and heroModel.specialType ~= 255 then
                if isSuperHero(heroModel.quality) then
                    tempBgImg = "c_210.png"
                else
                    tempBgImg = "c_211.png"
                end
                nameOffset = cc.p(1, -3)
            elseif heroModel.quality == 18 and heroModel.specialType ~= 255 then
                tempBgImg = "c_210.png"
                nameOffset = cc.p(1, -3)
            else
                local tempColorLv = getColorLvByQuality(heroModel.quality)
                local tempList = {"c_217.png", "c_217.png", "c_216.png", "c_208.png", "c_209.png"}
                tempBgImg = tempList[tempColorLv] or ""
                nameOffset = cc.p(0, 2)
            end
        end

        if tempBgImg and tempBgImg ~= "" then
            local tempBgSize = ui.getImageSize(tempBgImg)
            local tempBgSprite = ui.newSprite(tempBgImg)
            tempBgSprite:setPosition(cc.p(self.mWidth * 0.15, self.mHeight * 0.2))
            self:addChild(tempBgSprite, CardShowAttr.eHeroRace)
            self.mShowAttrControl[CardShowAttr.eHeroRace] = {}
            self.mShowAttrControl[CardShowAttr.eHeroRace].sprite = tempBgSprite

            local raceName = raceInfo[heroModel.raceID].raceName
            local raceColor = raceInfo[heroModel.raceID].raceNameColor
            if heroModel.specialType ~= 255 and heroModel.raceID == 0 then
                raceName = TR("中")
                raceColor = ColorList.ccGold
            end

            -- 阵营的名称
            local tempLabel = ui.newLabel({
                text            = raceName,
                size            = 20,
                color           = raceColor,
                font            = _FONT_TITLE,
                needOutLine     = true,
                align           = ui.TEXT_ALIGN_CENTER,
                valign          = ui.TEXT_VALIGN_CENTER,
                x               = tempBgSize.width * 0.5 + nameOffset.x,
                y               = tempBgSize.height * 0.5 + nameOffset.y,
            })
            tempBgSprite:addChild(tempLabel)
        end
    end
end

--设置转生等级
function CardNode:setRebirth(level)
    if not level then
        return
    end
    self:checkBigAttrBg()
    local imageList = {"zs_6.png","zs_7.png","zs_8.png","zs_9.png","zs_10.png","zs_11.png","zs_12.png","zs_13.png","zs_14.png"}
    local tempControl = self.mShowAttrControl[CardShowAttr.eRebirth]
    if tempControl and tempControl.tempSprite then
        if tempControl.tempSprite then
            self:removeChild(tempControl.sprite)
            self.mShowAttrControl[CardShowAttr.eRebirth] = nil
        end
    else
        if self.mIsBigCard then
            if level < 1 or level > #imageList then
                return
            end
            local tempBgImg = imageList[level]
            if tempBgImg and tempBgImg ~= "" then
                local tempBgSize = ui.getImageSize(tempBgImg)
                local tempBgSprite = ui.newSprite(tempBgImg)
                tempBgSprite:setPosition(cc.p(self.mWidth * 0.85, self.mHeight * 0.6))
                self:addChild(tempBgSprite, CardShowAttr.eRebirth)
                self.mShowAttrControl[CardShowAttr.eRebirth] = {}
                self.mShowAttrControl[CardShowAttr.eRebirth].sprite = tempBgSprite
            end
        end
    end
end

--排位等级
function CardNode:setRank(rank)
    if not rank then
        return
    end
    local tempControl = self.mShowAttrControl[CardShowAttr.eRank]
    if tempControl and tempControl.tempSprite then
        if tempControl.tempSprite then
            self:removeChild(tempControl.sprite)
            self.mShowAttrControl[CardShowAttr.eRank] = nil
        end
    else
            local tempTable = PvpinterLvRelation.items[rank]

            if not tempTable then
                return
            end
            local tempBgImg = tempTable.rankHeadFrame
            if tempBgImg and tempBgImg ~= "" then
                local tempBgSprite = ui.newSprite(tempBgImg)
                tempBgSprite:setPosition(cc.p(self.mWidth * 0.5, self.mHeight * 0.6))
                self:addChild(tempBgSprite, CardShowAttr.eRank)
                self.mShowAttrControl[CardShowAttr.eRank] = {}
                self.mShowAttrControl[CardShowAttr.eRank].sprite = tempBgSprite

                local tempLabel = ui.newLabel({
                    text        = tempTable.name,
                    size        = 18,
                    font        = _FONT_PANGWA,
                    outlineColor = ColorList.ccGray,
                    needOutLine = true,
                })
                tempBgSprite:addChild(tempLabel)
                tempLabel:setPosition(cc.p(85, 20))
            end
    end
end

-- 设置选中标识
function CardNode:setSelectedImg(scale)
    local tempControl = self.mShowAttrControl[CardShowAttr.eSelected]
    if tempControl and tempControl.sprite then
        tempControl.sprite:setVisible(true)
        tempControl.sprite:setPosition(cc.p(self.mWidth / 2, self.mHeight / 2))
        tempControl.sprite:setScale(scale or 1)
    else
        local tempSprite = ui.newSprite("c_34.png")
        tempSprite:setPosition(cc.p(self.mWidth / 2, self.mHeight / 2))
        self:addChild(tempSprite, CardShowAttr.eSelected)
        if scale then
            tempSprite:setScale(scale)
        end

        self.mShowAttrControl[CardShowAttr.eSelected] = {}
        self.mShowAttrControl[CardShowAttr.eSelected].sprite = tempSprite
    end
end

function CardNode:removeSelectedImg( ... )
    local tempControl = self.mShowAttrControl[CardShowAttr.eSelected]
    if tempControl and tempControl.sprite then
        tempControl.sprite:removeFromParent()
        self.mShowAttrControl[CardShowAttr.eSelected] = nil
    end
end

-- 获取武将figure
function CardNode:getHeroFigure()
    return self.mFigureNode
end

-- 阵决评分
function CardNode:setScore( score )
    local tempControl = self.mShowAttrControl[CardShowAttr.eScore]
    if tempControl and tempControl.label then
        tempControl.label:setVisible(true)
    else
        local tempLabel = ui.newLabel({
            text        = string.format(TR("分:%s"), NumberToBigUnit(score, 1)),
            font        = _FONT_PANGWA,
            size        = 16,
            needOutLine = true,
        })
        tempLabel:setPosition(cc.p(self.mWidth * 0.5, 15))
        self:addChild(tempLabel)

        self.mShowAttrControl[CardShowAttr.eScore] = {}
        self.mShowAttrControl[CardShowAttr.eScore].label = tempLabel
    end
end

-- 阵决的类型
function CardNode:setZhenJueType( typeID )
    local tempControl = self.mShowAttrControl[CardShowAttr.eZhenJueType]
    if tempControl and tempControl.sprite then
        tempControl.sprite:setVisible(true)
        tempControl.sprite:setPosition(cc.p(self.mWidth * 0.8, self.mHeight * 0.8))
    else
        local tempInfo = {
            [1] = "yaohun_27.png",
            [2] = "yaohun_28.png",
            [3] = "yaohun_26.png",
        }

        local tempSprite = ui.newSprite(tempInfo[typeID])
        tempSprite:setPosition(cc.p(self.mWidth * 0.2, self.mHeight * 0.8))
        self:addChild(tempSprite, CardShowAttr.eZhenJueType)

        self.mShowAttrControl[CardShowAttr.eZhenJueType] = {}
        self.mShowAttrControl[CardShowAttr.eZhenJueType].sprite = tempSprite
    end
end

--设置阵决的进阶数
function CardNode:setZhenJueStep(step)
     local tempControl = self.mShowAttrControl[CardShowAttr.eZhenJueStep]
    if tempControl and tempControl.label then
        tempControl.label:setVisible(true)
        tempControl.label:setPosition(cc.p(self.mWidth, self.mHeight))
    else
        local tempLabel = ui.newLabel({
            text        = string.format("+%d", step),
            size        = 22,
            color       = ColorList.ccWhite, -- GetColorByQuality(quality, 1),
            font        = _FONT_PANGWA,  -- self.mIsBigCard and _FONT_TITLE or
            needOutLine = true,                  -- 是否需要阴影
            align       = ui.TEXT_ALIGN_RIGHT,
            valign      = ui.TEXT_VALIGN_TOP,
            x           = self.mWidth - 10,
            y           = self.mHeight - 5,
        })
        tempLabel:setAnchorPoint(cc.p(1, 1))
        self:addChild(tempLabel, CardShowAttr.eZhenJueStep)
        self.mShowAttrControl[CardShowAttr.eZhenJueStep] = {}
        self.mShowAttrControl[CardShowAttr.eZhenJueStep].label = tempLabel
    end
end

-- 飞行器技能的类型
function CardNode:setChipType( type )
    local tempControl = self.mShowAttrControl[CardShowAttr.eChipType]
    if tempControl and tempControl.sprite then
        tempControl.sprite:setVisible(true)
        tempControl.sprite:setPosition(cc.p(self.mWidth * 0.8, self.mHeight * 0.8))
    else
        local tempInfo = {
            [0] = "fxjn_05.png",
            [1] = "fxjn_06.png",
        }

        local tempSprite = ui.newSprite(tempInfo[type])
        tempSprite:setPosition(cc.p(self.mWidth * 0.2, self.mHeight * 0.8))
        self:addChild(tempSprite, CardShowAttr.eChipType)

        self.mShowAttrControl[CardShowAttr.eChipType] = {}
        self.mShowAttrControl[CardShowAttr.eChipType].sprite = tempSprite
    end
end

-- 学员的妖化等级
function CardNode:setDemon( demonLv )
    demonLv = math.floor(tonumber(demonLv) or 0)
    if demonLv <= 0 then
        return
    end
    if demonLv > 20 then
        demonLv = 20
    end
    -- 妖化的等级图片 (yaoh_3.png .. yaoh_22.png)
    local tempDemonImg = string.format("yaoh_%d.png", (2+demonLv))

    local tempControl = self.mShowAttrControl[CardShowAttr.eDemon]
    if tempControl and tempControl.sprite then
        tempControl.sprite:setTexture(tempDemonImg)
        tempControl.sprite:setVisible(true)
        tempControl.sprite:setPosition(cc.p(self.mWidth * 0.85, self.mHeight * 0.2))
    else
        local tempSprite = ui.newSprite(tempDemonImg)
        if tempSprite then
            tempSprite:setPosition(cc.p(self.mWidth * 0.85, self.mHeight * 0.2))
            self:addChild(tempSprite, CardShowAttr.eDemon)

            self.mShowAttrControl[CardShowAttr.eDemon] = {}
            self.mShowAttrControl[CardShowAttr.eDemon].sprite = tempSprite
        end
    end
end

-- 设置铭刻
function CardNode:setGodIndiaBig(info, cardShowAttrs)
    if not info or not info.ModelId then
        print("CardNode:setGodIndiaBig info or info.ModelId is nil, so return")
        return self.mShowAttrControl
    end
    self:setSubControlVisible(false)
    
    local tempModel = GodindiaBigModel.items[info.ModelId]
    if not tempModel then
        print("CardNode:setGodIndiaBig tempModel is nil for ID=" .. tostring(info.ModelId))
        return self.mShowAttrControl
    end

    -- 默认需要显示资质框
    if not cardShowAttrs then
        cardShowAttrs = {CardShowAttr.eBorder}
    end
    --
    local cardImg = tempModel.pic..".png"

    if not CheckFileExist(cardImg) then
        cardImg = "c_2.png"
    end

    self:setCardContentSize(defSmallSizeRef)
    self:setCardImage(cardImg)

    -- 设置需要显示的卡牌属性
    local needBorder = false
    if type(cardShowAttrs) == "table" then
        for inex, item in pairs(cardShowAttrs) do
            if item == CardShowAttr.eBorder then -- 卡牌资质框
                self:setCardBorder(tempModel.quality)
            elseif item == CardShowAttr.eSunshine then  -- 光芒效果
                self:setSunshine(tempModel.quality)
            elseif item == CardShowAttr.eName then -- 卡牌的名称或学员属性名称
                self:setCardName(tempModel.name, tempModel.quality)
            elseif item == CardShowAttr.eNewCard then -- 新卡牌标识
                self:setNewCardMark()
            elseif item == CardShowAttr.eLevel then -- 卡牌强化等级
                self:setCardLevel(info.Lv)
            elseif item == CardShowAttr.eBattle then -- 已上阵标识
                self:setBattleMark()
            elseif item == CardShowAttr.eStar then -- 卡牌星星
                self:setCardStar(nil, tempModel.valueLv)
            elseif item == CardShowAttr.eQuality then
                self:setCardQuality(tempModel.quality)
            elseif item == CardShowAttr.eNum then
                local nVal = tonumber(info.Num)
                if nVal and nVal > 0 then
                    self:setCardCount(nVal)
                end
            elseif item == CardShowAttr.eSelected then
                self:setSelectedImg()
            end
        end
    end

    local stackNum = tonumber(info.Num)
    if stackNum and stackNum > 1 and (not self.mShowAttrControl[CardShowAttr.eNum] or not self.mShowAttrControl[CardShowAttr.eNum].sprite:isVisible()) then
        self:setCardCount(stackNum)
    end

    -- 如果调用者之前已经设置过透明度，需要重新调用一次
    if self.mOpacity then
        self:setOpacity(self.mOpacity)
    end

    return self.mShowAttrControl
end

-- 设置神纹
function CardNode:setGodIndiaSmall(info, cardShowAttrs)
    if not info or not info.ModelId then
        print("CardNode:setGodIndiaSmall info or info.ModelId is nil, so return")
        return self.mShowAttrControl
    end
    local tempModel = GodindiaSmallModel.items[info.ModelId]
    if not tempModel then
        print("CardNode:setGodIndiaSmall tempModel is nil for ID=" .. tostring(info.ModelId))
        return self.mShowAttrControl
    end

    -- 默认需要显示资质框
    if not cardShowAttrs then
        cardShowAttrs = {CardShowAttr.eBorder}
    end
    --
    local cardImg = tempModel.pic..".png"

    if not CheckFileExist(cardImg) then
        cardImg = "c_2.png"
    end

    self:setCardContentSize(defSmallSizeRef)
    self:setCardImage(cardImg)

    -- 设置需要显示的卡牌属性
    local needBorder = false
    if type(cardShowAttrs) == "table" then
        for inex, item in pairs(cardShowAttrs) do
            if item == CardShowAttr.eBorder then -- 卡牌资质框
                self:setCardBorder(tempModel.quality)
            elseif item == CardShowAttr.eSunshine then  -- 光芒效果
                self:setSunshine(tempModel.quality)
            elseif item == CardShowAttr.eName then -- 卡牌的名称或学员属性名称
                self:setCardName(tempModel.name, tempModel.quality)
            elseif item == CardShowAttr.eNewCard then -- 新卡牌标识
                self:setNewCardMark()
            elseif item == CardShowAttr.eBattle then -- 已上阵标识
                self:setBattleMark()
            elseif item == CardShowAttr.eStar then -- 卡牌星星
                self:setCardStar(nil, tempModel.valueLv)
            elseif item == CardShowAttr.eQuality then
                self:setCardQuality(tempModel.quality)
            elseif item == CardShowAttr.eNum then
                local nVal = tonumber(info.Num)
                if nVal and nVal > 0 then
                    self:setCardCount(nVal)
                end
            elseif item == CardShowAttr.eSelected then
                self:setSelectedImg()
            end
        end
    end

    local stackNum = tonumber(info.Num)
    if stackNum and stackNum > 1 and (not self.mShowAttrControl[CardShowAttr.eNum] or not self.mShowAttrControl[CardShowAttr.eNum].sprite:isVisible()) then
        self:setCardCount(stackNum)
    end

    -- 如果调用者之前已经设置过透明度，需要重新调用一次
    if self.mOpacity then
        self:setOpacity(self.mOpacity)
    end

    return self.mShowAttrControl
end

return CardNode