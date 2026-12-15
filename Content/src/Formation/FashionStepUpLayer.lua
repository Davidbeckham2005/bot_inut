--[[
-- 文件名：FashionStepUpLayer.lua
-- 描述：时装进阶页面
-- 创建人：yejiyun
-- 创建时间：2016.04.25
--]]

local FashionStepUpLayer = class("FashionStepUpLayer", function(params)
    local layer 
    layer = require("Common.ModalColorLayer").new({
        color4B = cc.c4b(0, 0, 0, 200),
        title = TR("时装进阶"),
        bgImage = "c_181.png",     
        closeBtnImage = "c_15.png",       
        returnAction = function()
            if params and params.callback then
                params.callback()
            end
            layer:removeFromParent()()
        end
    })
    return layer
end)

--初始数据
function FashionStepUpLayer:ctor(params)
    --时装主界面回调函数，用于更新小红点
    self.mCallBack = params and params.callback
    --时装模型ID
    self.mFashionModel = params and params.fashionModel or {}
    --加载数据
    self:loadData()
    --创建界面
    self:createUI()
end

--加载数据
function FashionStepUpLayer:loadData()
    self.mAttrData = {}
    self.mGoodsConsumeData = {}
    local fashionModelId = self.mFashionModel and self.mFashionModel.FashionModelId
    local curStep = (self.mFashionModel and tonumber(self.mFashionModel.Step)) or 0
    local stepTable = fashionModelId and FashionStepRelation and FashionStepRelation.items and FashionStepRelation.items[fashionModelId]
    self.mMaxLevel = type(stepTable) == "table" and table.maxn(stepTable) or 0
    --属性类型名称用于转换
    local attrTypeName = 
    {
        TR("自身"),
        TR("全体"),
        TR("1阵营"),
        TR("2阵营"),
        TR("3阵营"),
        TR("前排"),
        TR("后排"),
    }
    --加载当前等级数据
    local relationModel = type(stepTable) == "table" and stepTable[curStep]
    if relationModel and type(relationModel.heroAttrStrR) == "string" and relationModel.heroAttrStrR ~= "" then
        local pointStrList = string.split(relationModel.heroAttrStrR, "||")
        if type(pointStrList) == "table" then
            for i = 1, table.maxn(pointStrList) do
                local itemStr = string.split(pointStrList[i], ",")
                if type(itemStr) == "table" and table.maxn(itemStr) == 3 then
                    local typeLabel = attrTypeName[tonumber(itemStr[1])] or ""
                    local attrLabel = FightattrName[tonumber(itemStr[2])] or ""
                    table.insert(self.mAttrData, {color = ColorList.ccGreen, name = typeLabel .. attrLabel .. ":", curValue = itemStr[3]})
                end
            end
        end
    end
    --加载消耗物品数据
    if relationModel and type(relationModel.stepUpUse) == "string" and relationModel.stepUpUse ~= "" then
        local pointStrList = string.split(relationModel.stepUpUse, "||")
        if type(pointStrList) == "table" then
            for i = 1, table.maxn(pointStrList) do
                local itemStr = string.split(pointStrList[i], ",")
                if type(itemStr) == "table" and table.maxn(itemStr) == 3 then
                   table.insert(self.mGoodsConsumeData, {resourceTypeSub = tonumber(itemStr[1]), modelId = tonumber(itemStr[2]),num = tonumber(itemStr[3])})
                end
            end
        end
    end
    --加载下一等级数据
    if curStep < self.mMaxLevel then 
        local nextRelationModel = type(stepTable) == "table" and stepTable[curStep + 1]
        if nextRelationModel and type(nextRelationModel.heroAttrStrR) == "string" and nextRelationModel.heroAttrStrR ~= "" then
            local pointStrList = string.split(nextRelationModel.heroAttrStrR, "||")
            if type(pointStrList) == "table" then
                for i = 1, table.maxn(pointStrList) do
                    local itemStr = string.split(pointStrList[i], ",")
                    if type(itemStr) == "table" and table.maxn(itemStr) == 3 and self.mAttrData[i] then
                        self.mAttrData[i].nextValue = itemStr[3]
                    end
                end
            end
        end
    end
    --加载进阶等级属性
    table.insert(self.mAttrData, 1, {isLv = true ,color = ColorList.ccPink, name = TR("进阶")..":", curValue = tostring(curStep), nextValue = curStep < self.mMaxLevel and tostring(curStep + 1)})
    --加载已拥有道具数据
    self:loadGoodsData()
end


--加载玩家道具数据
function FashionStepUpLayer:loadGoodsData()
    self.mGoodsData = {}
    local goodsData = NetworkResData:getGoodsList(false)
    for i, v in pairs(goodsData["Props"]) do
        if not self.mGoodsData[v.GoodsModelId] then 
            self.mGoodsData[v.GoodsModelId] = v.Num
        else
            self.mGoodsData[v.GoodsModelId] = self.mGoodsData[v.GoodsModelId] + v.Num
        end
    end
end

--检测进阶消耗品是否充足
function FashionStepUpLayer:checkGoodsEnough()
    local isEnough = true
    for i,v in ipairs(self.mGoodsConsumeData) do
         --钻石
        if v.resourceTypeSub == ResourcetypeSub.eDiamond  then 
            if v.num > NetworkResData:getPlayerInfo().Diamond then 
                isEnough = false
                return isEnough, TR("钻石不足")
            end
        --金币
        elseif v.resourceTypeSub == ResourcetypeSub.eGold then 
            if v.num > NetworkResData:getPlayerInfo().Gold then 
                isEnough = false
                return isEnough, TR("金币不足")
            end
        --道具
        else
            if not self.mGoodsData[v.modelId] or v.num > self.mGoodsData[v.modelId] then 
                local goodsModel =  GoodsModel.items[v.modelId]
                isEnough = false
                return isEnough, goodsModel and goodsModel.name .. TR("不足") or ""
            end
        end
    end
    return isEnough
end

--创建界面
function FashionStepUpLayer:createUI()
    self.mWidgetContainer = ccui.Widget:create() --创建一个容器用于包含创建的控件
    self.mWidgetContainer:setAnchorPoint(cc.p(0, 0))
    self.mWidgetContainer:setContentSize(self.mBgSize.width, self.mBgSize.height - 50)
    self.mBgSprite:addChild(self.mWidgetContainer)
    self:createTip()
    self:createHeadImage()
    self:createStepUpView()
end

--创建提示
function FashionStepUpLayer:createTip()
    local tipLabel = ui.newLabel({
            text = TR("时装不用上阵,只需进阶就可以激活属性加成"),
            size = 30 ,
            color = ColorList.ccWhite,
            align = ui.TEXT_ALIGN_CENTER,
        })
    tipLabel:setPosition(cc.p(self.mBgSize.width / 2, 470))
    self.mBgSprite:addChild(tipLabel)
end
--创建时装头像
function FashionStepUpLayer:createHeadImage()
    if self.mFashionModel and self.mFashionModel.FashionModelId and FashionModel.items[self.mFashionModel.FashionModelId] and FashionModel.items[self.mFashionModel.FashionModelId].prPic then 
        local sprite = ui.newSprite(FashionModel.items[self.mFashionModel.FashionModelId].prPic..".png")
        sprite:setScale(0.9)
        sprite:setPosition(cc.p(sprite:getContentSize().width / 2, self.mWidgetContainer:getContentSize().height / 2))
        self.mWidgetContainer:addChild(sprite)
        self.mHeadSprite = sprite
    end
end

--创建时装的属性和消耗品和进阶按钮
function FashionStepUpLayer:createStepUpView()
    local size = cc.size(self.mWidgetContainer:getContentSize().width - self.mHeadSprite:getContentSize().width * 0.9, #self.mAttrData > 3 and 40 or 50)
    local posY = 0
    local function createArrtibute(data, valuColor)
        local widget = ccui.Widget:create()
        widget:setAnchorPoint(0, 1)
        widget:setContentSize(size)
        --当前属性容器
        local curAttrWiget = ccui.Widget:create()
        curAttrWiget:setAnchorPoint(cc.p(0, 0.5))
        --当前属性名称
        local attrNameLabel = ui.newLabel({
            text = data.name,
            size = 22 ,
            color = ColorList.ccWhite,
            needOutLine = true,
            align = ui.TEXT_ALIGN_CENTER,
        })
        attrNameLabel:setAnchorPoint(cc.p(0, 0.5))
        curAttrWiget:addChild(attrNameLabel)
         --当前属性值
        local curAttrValueLabel = ui.newLabel({
            text = data.curValue ,
            size = data.isLv and 25 or 19,
            color = data.color,
            needOutLine = true,
            align = ui.TEXT_ALIGN_CENTER,
        })
        curAttrValueLabel:setAnchorPoint(cc.p(0, 0.5))
        curAttrValueLabel:setPosition(cc.p(attrNameLabel:getContentSize().width, 0))
        curAttrWiget:addChild(curAttrValueLabel)
        curAttrWiget:setPosition(cc.p((size.width / 2 - attrNameLabel:getContentSize().width - curAttrValueLabel:getContentSize().width) / 2, size.height / 2))
        widget:addChild(curAttrWiget)
        --箭头
        local arrowSprite = ui.newSprite("c_29.png")
        arrowSprite:setScale(0.5)
        arrowSprite:setPosition(cc.p(size.width / 2 - arrowSprite:getContentSize().width / 2 * 0.5 , size.height / 2))
        widget:addChild(arrowSprite)
        arrowSprite = ui.newSprite("c_29.png")
        arrowSprite:setScale(0.5)
        arrowSprite:setPosition(cc.p(size.width / 2 + arrowSprite:getContentSize().width / 2 * 0.5 - 8, size.height / 2))
        widget:addChild(arrowSprite)
        --下一阶属性容器
        local netxAttrWiget = ccui.Widget:create()
        netxAttrWiget:setAnchorPoint(cc.p(0, 0.5))
        --下一阶属性名称
        attrNameLabel = ui.newLabel({
            text = data.name,
            size = 22,
            color =  ColorList.ccWhite,
            needOutLine = true,
            align = ui.TEXT_ALIGN_CENTER,
        })
        attrNameLabel:setAnchorPoint(cc.p(0, 0.5))
        netxAttrWiget:addChild(attrNameLabel)
        --下一阶属性值
        local nextAttrValueLabel = ui.newLabel({
            text = data.nextValue or (data.isLv and TR("已满级") or TR("已满值")),
            size = data.isLv and 25 or 19,
            color = data.color,
            needOutLine = true,
            align = ui.TEXT_ALIGN_CENTER,
        })
        nextAttrValueLabel:setAnchorPoint(cc.p(0, 0.5))
        nextAttrValueLabel:setPosition(cc.p(attrNameLabel:getContentSize().width, 0))
        netxAttrWiget:setPosition(cc.p(size.width / 2 + (size.width / 2 - attrNameLabel:getContentSize().width - nextAttrValueLabel:getContentSize().width) / 2 , size.height / 2))
        netxAttrWiget:addChild(nextAttrValueLabel)
        widget:addChild(netxAttrWiget)
        return widget
    end
    local widget = ccui.Widget:create()
    self.mStepUpView = widget
    self.mStepUpView:setAnchorPoint(cc.p(0, 1))
    self.mStepUpView:setPosition(cc.p(self.mHeadSprite:getContentSize().width * 0.9, self.mWidgetContainer:getContentSize().height * 0.95))
    --属性
    for i,v in ipairs(self.mAttrData) do
        local attributeWidget = createArrtibute(v)
        attributeWidget:setPosition(cc.p(0, posY))
        self.mAtrrAllAttackWidget = attributeWidget
        self.mStepUpView:addChild(attributeWidget)
        posY = posY - size.height
    end
    posY = posY - 5
    --进阶消耗
    local bgTitle = cc.Sprite:create("c_20.png")
    bgTitle:setAnchorPoint(cc.p(0.5, 1))
    bgTitle:setPosition(cc.p(size.width / 2, posY))
    self.mStepUpView:addChild(bgTitle)
    local label = ui.newLabel({
        text =  TR("进阶消耗"),
        size = 20,
        align = ui.TEXT_ALIGN_CENTER,
        needOutLine = true,
    })
    label:setPosition(cc.p(bgTitle:getContentSize().width / 2 , bgTitle:getContentSize().height / 2 + 5))
    bgTitle:addChild(label)
    posY = posY - bgTitle:getContentSize().height 
    posY = posY - 5

    --创建进阶所需物品列表
    local listSize = cc.size(400, 100)
    local function cellHandlerFunc(parent, index, model, nextcall)
        local card = createCardNode({
        resourceTypeSub = self.mGoodsConsumeData[index].resourceTypeSub,
        modelId = self.mGoodsConsumeData[index].modelId,
        cardShowAttrs = {CardShowAttr.eBorder},
        isTouch = true})
        card:setPosition(cc.p(parent:getContentSize().width / 2, parent:getContentSize().height / 2))
        parent:addChild(card)
        local isEnough = true
        --拥有数量
        local num = 0
        --需要数量
        local needNum = self.mGoodsConsumeData[index].num
        --钻石
        if self.mGoodsConsumeData[index].resourceTypeSub == ResourcetypeSub.eDiamond  then 
            num = NetworkResData:getPlayerInfo().Diamond
        --金币
        elseif self.mGoodsConsumeData[index].resourceTypeSub == ResourcetypeSub.eGold then 
            num = NetworkResData:getPlayerInfo().Gold
        --道具
        else
            num = self.mGoodsData[self.mGoodsConsumeData[index].modelId] or 0 
        end
        --数量不足
        if num < needNum then 
            isEnough = false
        end
        local numText = NumberToBigUnit(num)
        local needNumText = NumberToBigUnit(needNum)
        local text 
        if self.mGoodsConsumeData[index].resourceTypeSub == ResourcetypeSub.eDiamond or self.mGoodsConsumeData[index].resourceTypeSub == ResourcetypeSub.eGold then 
            text = string.format("%s", needNumText)
        else
            text = string.format("%s/%s", numText, needNumText)
        end
        --数量标签
        local numLable = ui.newLabel({
            text = text,
            size = 15,
            align = ui.TEXT_ALIGN_RIGHT,
            color = isEnough and ColorList.ccWhite or ColorList.ccRed,
            needOutLine = true,
        })
        numLable:setAnchorPoint(cc.p(1, 0))
        numLable:setPosition(cc.p(95, 10))
        parent:addChild(numLable)
    end
    self.mGoodsConsumeListView = ui.newListView({
        direction= "horizontal",
        viewSize= listSize,
        margin= 1,
        itemSize= cc.size(110, 100),
        itemCount = #self.mGoodsConsumeData,
        cellHandler= cellHandlerFunc,
    })
    self.mGoodsConsumeListView:setAnchorPoint(cc.p(0.5, 1))
    self.mGoodsConsumeListView:setPosition(cc.p(size.width / 2, posY))
    self.mGoodsConsumeListView:reloadData(self.mGoodsConsumeData)
    self.mStepUpView:addChild(self.mGoodsConsumeListView)
    posY = posY - listSize.height

    --进阶按钮
    local btnStepUp = ui.newButton({
        normalImage = "c_7.png",
        text = TR("进阶"),
        fontSize = 25,
        textColor = ColorList.ccBtnText,
        outlineColor = ColorList.ccOutline,
        outlineSize = 2,
        position = cc.p(size.width / 2, posY),
        clickAction = function()
            self:onBtnStepUp()
        end
    })
    self.mStepUpButton = btnStepUp
    self.mStepUpButton:setAnchorPoint(cc.p(0.5, 1))
    self.mStepUpView:addChild(self.mStepUpButton)
    self.mWidgetContainer:addChild(self.mStepUpView)
end

--进阶处理函数
function FashionStepUpLayer:onBtnStepUp()
    --记录原属性数据
    local tempAtrrData = self.mAttrData

    local function callback()
       local layer = cc.LayerColor:create(cc.c4b(0,0,0,180))
            layer:setContentSize(cc.Director:getInstance():getWinSizeInPixels())
            layer:setTouchEnabled(true)
            local tempListener = cc.EventListenerTouchOneByOne:create()
            tempListener:setSwallowTouches(true)
            tempListener:registerScriptHandler(function()
                return true
            end, 
            cc.Handler.EVENT_TOUCH_BEGAN )
            tempListener:registerScriptHandler(function ()
            end,
            cc.Handler.EVENT_TOUCH_MOVED )
            local eventDispatcher = layer:getEventDispatcher()
            eventDispatcher:addEventListenerWithSceneGraphPriority(tempListener, layer)

            local scaleX = cc.Director:getInstance():getWinSizeInPixels().width /  CONFIG_SCREEN_WIDTH
            local scaleY = cc.Director:getInstance():getWinSizeInPixels().height /  CONFIG_SCREEN_HEIGHT
            local mixScale = scaleX < scaleY and scaleX or scaleY
            --有一个背景图
            local bgSprite = cc.Sprite:create("rw_7.png")
            bgSprite:setPosition(display.cx,display.cy)
            bgSprite:setScale(mixScale)
            local bgW,bgH = bgSprite:getContentSize().width,bgSprite:getContentSize().height
            layer:addChild(bgSprite)
            self:addChild(layer)
            local effect = ui.newEffect({
                    parent = bgSprite,
                    effectName = "effect_ui_renwutupo_beijingguang",
                    position = cc.p(bgW * 0.5,bgH * 0.6),
                    loop = true,
                    endRelease = true,
                    animation = "guang",
                    endListener = function()
                    end
                })
            local function createInfo()
                if self.mFashionModel and self.mFashionModel.FashionModelId and FashionModel.items[self.mFashionModel.FashionModelId] then 
                    local figureName = FashionModel.items[self.mFashionModel.FashionModelId].actionPic
                    local heroAni = figure.createFigure({
                                        figureName = figureName,
                                        parent = bgSprite,
                                        scale = 0.7,
                                    })
                    heroAni:setPosition(bgW * 0.5,bgH * 0.5)
                end           
                local text = string.format(TR("进阶等级从%s%s升级为%s%s"),tempAtrrData[1].curValue, ColorList.green, ColorList.pink, tempAtrrData[1].nextValue)
                 --创建进阶成功等级字符
                local tipLabel = ui.newLabel({
                        text = text,
                        font = _FONT_BUTTON,
                        color = ColorList.ccGreen,
                        needOutLine = true,
                        size = 40,
                    })
                tipLabel:setPosition(bgW * 0.5,bgH * 0.5 - 70)
                bgSprite:addChild(tipLabel)
                 --创建一条属性变化信息
                local function createAttribute( a,b,c,pos )
                    local label = ui.newLabel({
                            text = a .. "{f5c535,UTMCAFETA.ttf}" .. b .. "   {c_32.png}",
                            font = _FONT_BUTTON,
                            size = 26,
                            needOutLine = true,
                        })
                    local label1 = ui.newLabel({
                            text = "   {06ff00,UTMCAFETA.ttf}" .. c .. "   {c_91.png}",
                            font = _FONT_BUTTON,
                            size = 26,
                            needOutLine = true,
                        })
                    label:setAnchorPoint(cc.p(1,0.5))
                    label1:setAnchorPoint(cc.p(0,0.5))
                    label:setPosition(pos)
                    label1:setPosition(pos)
                    bgSprite:addChild(label)
                    bgSprite:addChild(label1)
                end
                for i = 2, #tempAtrrData do
                    createAttribute(tempAtrrData[i].name, tempAtrrData[i].curValue, tempAtrrData[i].nextValue, cc.p(bgW * 0.5 + 27,bgH * 0.5 - (150 + (i - 2) * 50)))
                end
            end
            local effect = ui.newEffect({
                    parent = bgSprite,
                    effectName = "effect_ui_renwutupo",
                    position = cc.p(bgW * 0.5,bgH * 0.2),
                    loop = false,
                    endRelease = true,
                    animation = "bao",
                    endListener = function()
                        createInfo()
                        effect:runAction(cc.Sequence:create(cc.DelayTime:create(0.2),cc.CallFunc:create(function()
                            tempListener:registerScriptHandler(function()
                                layer:removeFromParent()
                            end, 
                            cc.Handler.EVENT_TOUCH_ENDED)   
                        end)))
                    end
                })
    end
    --检测等级
    if (self.mFashionModel and tonumber(self.mFashionModel.Step) or 0) >= (self.mMaxLevel or 0) then 
        ui.showFlashView{text = TR("已达最大进阶等级")}
        return
    end 
    --检测消耗品是否充足
    local isEnough, msgText = self:checkGoodsEnough()
    if isEnough then 
        self:requestStepUpFashion(callback)
    else
        ui.showFlashView({text = msgText})
    end
end

--刷新界面 刷新时装属性和物品消耗
function FashionStepUpLayer:refreshView()
    self.mStepUpView:removeFromParent()
    self:createStepUpView()
end

--请求进阶
function FashionStepUpLayer:requestStepUpFashion(callback)
    LoadingWait:begin(self)
    HttpRequest("Fashion", "StepUp", {self.mFashionModel.Id}, function(response)
        LoadingWait:ends()
        if response and response.Status == 0 then
            self.mFashionModel.Step = response.Value.FashionInfo.Step
            self:loadData()
            self:refreshView()
            callback()
            if self.mCallBack then 
                self.mCallBack()
            end
        end
    end)
end

return FashionStepUpLayer




