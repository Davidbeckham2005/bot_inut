--[[
    文件名：InstanceExchangeLayer
	描述：  副本兑换页面
	创建人：yangke (大)
	创建时间：2015.02.09
-- ]]

local Ctrl = require("Common.Ctrl")

local colorRedWine = "{8A0604}"

local InstanceExchangeLayer = class("InstanceExchangeLayer", function()
    return CCLayerExtend.extend(require("Common.ModalColorLayer").new{
        bgImage = "c_37.png",
        closeBtnImage = "c_15.png",
        onCloseCallback = function(self)
            if self.onCloseCallback then
                self.onCloseCallback(self)
            end
            self:removeFromParent()
        end
    })
end)

-- 兑换消耗
local propsId = 16050023
local propsImg = "db_50023.png"
--[[
-- 参数 params 中各个字段为：
    {
        [onCloseCallback] :   关闭该窗体时通知调用者的回调函数
    }
--]]
function InstanceExchangeLayer:ctor(params)
    self.mConfigData = {}
    self.onCloseCallback = params and params.onCloseCallback

    self:initConfigData()
    self:createListView()
    self:createTabButton()

    local count = NetworkResData:getGoodsCountByModelId(propsId)
    -- 需要的牌子
    self.ownPropsLabel  = ui.newLabel({
        text    = string.format(TR("当前:{db_50023.png}%d"), count),
        size    = 24,
        color   = ColorList.ccWhite,
        font    = _FONT_PANGWA,
        needOutLine = true,
        align   = ui.TEXT_ALIGN_CENTER,
        valign  = ui.TEXT_VALIGN_CENTER,
        x       = self.mBgSize.width - 320,
        y       = self.mBgSize.height - 105,
    })
    self.mBgSprite:addChild(self.ownPropsLabel)

    self:requestTeambattleShopinfo()
end

function InstanceExchangeLayer:initConfigData()
    for i = 1, TeambattleShopModel.items_count do
        local item = TeambattleShopModel.items[i]
        if not self.mConfigData[item.tab] then 
            self.mConfigData[item.tab] = {}
        end
        table.insert(self.mConfigData[item.tab], item)
    end
end

function InstanceExchangeLayer:createTabButton()
    local btnSize = ui.getImageSize("c_10.png")
    local tempSize = ui.getImageSize("smsd_1.png")
    local pageSwitchBtnInfos
    local function pageSwitchBtnClick(pageType)
        for _, item in pairs(pageSwitchBtnInfos) do
            if item.btnObj then
                if item.pageType == pageType then
                    item.btnObj:loadTextureNormal(item.selectedImage)
                    item.btnObj:loadTexturePressed(item.selectedImage)
                else
                    item.btnObj:loadTextureNormal(item.normalImage)
                end
            end
        end

        local oldPageType = self.mCurType
        self.mCurType = pageType
        -- 如果还没有对应的服务器数据，则需要请求
        
        self:refreshListView()
    end

    local tempPosX = 568 - tempSize.width / 2 + 80
    local tempPosY = 230 + tempSize.height / 2 + btnSize.height / 2
    pageSwitchBtnInfos = {
        {
            normalImage = "c_10.png",
            selectedImage = "c_9.png",
            text = TR("四级灵石"),
            position = cc.p(tempPosX + btnSize.width / 2, tempPosY),
            pageType = 1,
            btnObj = nil,
            clickAction = function()
                pageSwitchBtnClick(1)
            end,
        },
        {
            normalImage = "c_10.png",
            selectedImage = "c_9.png",
            text = TR("五级灵石"),
            position = cc.p(tempPosX + btnSize.width * 1.5 + 20, tempPosY),
            pageType = 2,
            btnObj = nil,
            clickAction = function()
                pageSwitchBtnClick(2)
            end,
        },
        {
            normalImage = "c_10.png",
            selectedImage = "c_9.png",
            text = TR("六级灵石"),
            position = cc.p(tempPosX + btnSize.width * 2.5 + 40, tempPosY),
            pageType = 3,
            btnObj = nil,
            clickAction = function()
                pageSwitchBtnClick(3)
            end,
        }
    }

    for index, item in pairs(pageSwitchBtnInfos) do
        local tempBtn = ui.newButton(item)
        self.mBgSprite:addChild(tempBtn)
        item.btnObj = tempBtn

        if item.pageType == 1 then
            item.btnObj:loadTextureNormal(item.selectedImage)
            item.btnObj:loadTexturePressed(item.selectedImage)
        end
    end

    pageSwitchBtnClick(1)
end

function InstanceExchangeLayer:createListView()

    local bgListViwe = cc.Sprite:create("jd_14.png")
    bgListViwe:setPosition(cc.p(self.mBgSize.width/2 - 15, 55))
    bgListViwe:setAnchorPoint(cc.p(0.5,0))
    self.mBgSprite:addChild(bgListViwe)

    local bgSize = bgListViwe:getContentSize()

    local viewSize = cc.size(bgSize.width - 20, bgSize.height - 10)
    self.listview = ccui.ListView:create()
    self.listview:setDirection(ccui.ScrollViewDir.horizontal)
    self.listview:setBounceEnabled(true)
    self.listview:setItemsMargin(5)
    self.listview:setContentSize(viewSize)
    self.listview:setAnchorPoint(cc.p(0.5,0.5))
    self.listview:setPosition(cc.p(bgSize.width/2, bgSize.height/2))
    bgListViwe:addChild(self.listview)
end

function InstanceExchangeLayer:refreshListView()
    if not self.listview then 
        return
    end
    self.listview:removeAllChildren()
    for i = 1, #self.mConfigData[self.mCurType] do
        local data = self.mConfigData[self.mCurType][i]
        local item = self:createListItem(data)
        self.listview:pushBackCustomItem(item)
    end
end

function InstanceExchangeLayer:createListItem(data)
    local lvItem = ccui.Widget:create()
    local cellSize = Ctrl.getImageSize("jd_5.png")
    lvItem:setContentSize(cellSize)

    -- cell的背景图
    local cellBgSprite = cc.Sprite:create("jd_5.png")
    cellBgSprite:setPosition(cellSize.width / 2, cellSize.height / 2)
    lvItem:addChild(cellBgSprite)

    local goodsData = AnalysisStrResList(data.outResource)[1]
    local gemData = GemModel.items[goodsData.modelId]
    -- 可兑换卡牌的名字
    local gemLabel = ui.newLabel({
        text = gemData.name,
        font = _FONT_PANGWA,
        size = 24,
        color = GetColorByQuality(gemData.quality, 1),
        needOutLine = true,                  -- 是否需要描边
        align = ui.TEXT_ALIGN_CENTER,
        valign = ui.TEXT_VALIGN_CENTER,
        x = cellSize.width / 2,
        y = cellSize.height * 0.9,
    })
    gemLabel:setAnchorPoint(cc.p(0.5, 0.5))
    lvItem:addChild(gemLabel)

    -- 兑换的卡牌
    local tempCard, cardAtts = createCardNode({
        resourceTypeSub = goodsData.resourcetypeSub, -- 资源类型
        modelId         = goodsData.modelId,  -- 模型Id
        num             = goodsData.count, -- 资源数量
        cardShowAttrs   = {CardShowAttr.eBorder, CardShowAttr.eNum, CardShowAttr.eDebris},
        isTouch         = true, --是否可点击
    })
    -- local tempStarNode = cardAtts[CardShowAttr.eStar] and cardAtts[CardShowAttr.eStar].node
    -- if tempStarNode then
    --     local tempSize = tempCard:getContentSize()
    --     tempStarNode:setPosition(cc.p(tempSize.width / 2, -20))
    -- end
    tempCard:setPosition(cellSize.width / 2, cellSize.height * 0.7)
    lvItem:addChild(tempCard)

    -- 需要的牌子
    local needLabel = ui.newLabel({
        text    = string.format(TR("{db_50023.png}%d"), data.needTeamBattleCoins),
        size    = 24,
        color   = ColorList.ccWhite,
        font    = _FONT_PANGWA,
        needOutLine = true,
        align   = ui.TEXT_ALIGN_CENTER,
        valign  = ui.TEXT_VALIGN_CENTER,
        x       = cellSize.width / 2,
        y       = cellSize.height / 2,
    })
    lvItem:addChild(needLabel)

    local attr = {}
    local tempStr = string.split(gemData.attrStr, ",")
    for i = 1, #tempStr do 
        local temp = string.split(tempStr[i],"|")
        local name = FightattrName[tonumber(temp[1])]
        local labelAttr = ui.newLabel({
            text    = string.format("%s:{610000}%s", name, temp[2]),
            size    = 24,
            color   = ColorList.ccBlack,
            align   = ui.TEXT_ALIGN_CENTER,
            valign  = ui.TEXT_VALIGN_CENTER,
            x       = 70,
            y       = (cellSize.height / 2 - 45) - (i - 1) * 33,
        })
        labelAttr:setAnchorPoint(cc.p(0, 0.5))
        lvItem:addChild(labelAttr)
    end
    -- local allow = true
    -- local hint = ""
    -- 兑换按钮

    local tempBtn = ui.newButton{
        normalImage = "c_7.png",
        text = TR("兑换"),
        fontSize = 25,
        textColor = ColorList.ccWhite, -- cc.c3b(0xA8, 0xA8, 0xA8),
        outlineColor = ColorList.ccOutline,
        outlineSize = 1,
        position = cc.p(cellSize.width / 2, cellSize.height * 0.13),
        clickAction = function()
            -- 道具数量
            local propsCunt = NetworkResData:getGoodsCountByModelId(propsId)
            local maxBuyCount = math.floor(propsCunt / data.needTeamBattleCoins)
            if maxBuyCount <= 0 then 
                ui.showFlashView({text = TR("碎片数量不足，无法兑换!")})
                return
            end

            --创建购买界面
            local layer = CCLayerExtend.extend(require("Common.ModalColorLayer").new({
                    bgImage = "c_43.png",
                    title = TR("兑换数量")
                }))
            self:addChild(layer)
            local w,h = layer.mBgSprite:getContentSize().width,layer.mBgSprite:getContentSize().height
            
            --请选择购买斗舞的次数
            local tipLabel = ui.newLabel({
                text = TR("请选择兑换灵石的数量"),
                x = w * 0.5,
                y = h * 0.7,
                color = ColorList.ccBlack,
                font = _FONT_LiSHU,
                size = 30,
            })
            layer.mBgSprite:addChild(tipLabel)

            --创建总价的描述
            local imageStr = GetPlayerAttrImage(ResourcetypeSub.eDiamond)
            local priceLabel = ui.newLabel({
                text = TR("总计:").."{"..propsImg .. "}" .. "{6c0101}0",
                font = _FONT_LiSHU,
                size = 30,
                color = ColorList.ccBlack,
            })
            priceLabel:setPosition(w * 0.5,h * 0.36)
            layer.mBgSprite:addChild(priceLabel)

            local count = 1
            --计算总价格
            local function getPrice()
                local totalPrice = 0
                local buyAttackNumBaseUseNum = data.needTeamBattleCoins
                totalPrice = count * buyAttackNumBaseUseNum
                return  totalPrice
            end

            --显示玩家当前需要购买的次数（支持直接输入数字）
            local buyCountLable = ui.newCountEditBox({
                image     = "sc_3.png",
                x         = w * 0.5,
                y         = h * 0.54,
                fontName  = _FONT_DEFAULT,
                fontSize  = 26,
                fontColor = ColorList.ccWhite,
                value     = count,
                minValue  = 1,
                maxValue  = math.max(1, tonumber(maxBuyCount) or 1),
                onChange  = function(val)
                    count = val
                    self.mPrice = getPrice()
                    priceLabel:setString(string.format(TR("总价:{%s}{6c0101}%d"),propsImg,self.mPrice))
                end,
            })
            layer.mBgSprite:addChild(buyCountLable)

            local function onClick(n)
                if count + n > maxBuyCount then
                    return
                end
                count = math.max(count + n, 1)
                buyCountLable:setString(count)
                --计算价格
                self.mPrice = getPrice()
                priceLabel:setString(string.format(TR("总价:{%s}{6c0101}%d"),propsImg,self.mPrice))
            end

            --创建4个按钮
            local btInfo = {
                {"-10",-10,cc.p(w * 0.18,h * 0.54)},
                {"-1",-1,cc.p(w * 0.32,h * 0.54)},
                {"+1",1,cc.p(w * 0.68,h * 0.54)},
                {"+10",10,cc.p(w * 0.82,h * 0.54)},
            }
            for k,v in pairs(btInfo) do
                local bt = ui.newButton({
                    normalImage = "bb_4.png",
                    text = v[1],
                    position = v[3],
                    textColor = ColorList.ccWhite, --cc.c3b(250,250,200),
                    outlineColor = ColorList.ccOutline,
                    fontName = _FONT_DEFAULT,
                    fontSize = 20,
                    clickAction = function( ... )
                        onClick(v[2])
                    end
                })
                layer.mBgSprite:addChild(bt)
            end

            --创建确定按钮
            local confirmBt = ui.newButton({
                normalImage = "c_8.png",
                text = TR("确定"),
                outlineColor = ColorList.ccOutline,
                fontSize = 28,
                outlineSize = 2,
                clickAction = function()
                    --需要判断下玩家的砖石是否足够
                    if propsCunt  < self.mPrice then
                        ui.showFlashView({text = TR("碎片数量不足，无法兑换!")})
                        return
                    end
                    self:requestExchange(data.ID, count)
                    layer:removeFromParent()
                end
            })
            confirmBt:setPosition(w * 0.65,h * 0.2)
            layer.mBgSprite:addChild(confirmBt)

            --创建取消按钮
            local cancelBt = ui.newButton({
                normalImage = "c_8.png",
                text = TR("取消"),
                outlineColor = ColorList.ccOutline,
                fontSize = 28,
                outlineSize = 2,
                clickAction = function()
                    layer:removeFromParent()
                end
            })
            cancelBt:setPosition(w * 0.35,h * 0.2)
            layer.mBgSprite:addChild(cancelBt)

            self.mPrice = getPrice()
            priceLabel:setString(string.format(TR("总价:{%s}{6c0101}%d"),propsImg,self.mPrice))
        end,
    }
    lvItem:addChild(tempBtn)

    return lvItem
end

function InstanceExchangeLayer:refreshView()
    local count = NetworkResData:getGoodsCountByModelId(propsId)
    self.ownPropsLabel:setString(string.format(TR("当前:{db_50023.png}%d"), count))
end

function InstanceExchangeLayer:updateShopInfo(shopInfo)
    --TODO::
end

function InstanceExchangeLayer:requestTeambattleShopinfo()
    LoadingWait:begin(self)
    HttpRequest("TeambattleShopinfo", "ShopInfo", {}, function(res)
        LoadingWait:ends()
        if res and res.Status == 0 then
            if res.Value and res.Value.BuyShopInfo 
                and #res.Value.BuyShopInfo > 0 then
                self:updateShopInfo(res.Value.BuyShopInfo)
            end
        end
    end)
end

function InstanceExchangeLayer:requestExchange(id, count)
    LoadingWait:begin(self)
    HttpRequest("TeambattleShopinfo", "BuyShop", {id, count}, function(res)
        LoadingWait:ends()
        if res and res.Status == 0 then
            self:refreshView()
            ShowRewardGoods(res.Value.BaseGetGameResourceList)
        end
    end)
end

return InstanceExchangeLayer