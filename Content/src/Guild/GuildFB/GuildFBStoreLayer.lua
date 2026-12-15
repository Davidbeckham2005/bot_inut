--[[
    文件名: GuildFBStoreLayer.lua
    描述：公会商店
    创建人：yuechunlin
    创建时间：2017.02.20
-- ]]

local scheduler = cc.Director:getInstance():getScheduler()

local  GuildFBStoreLayer = class("GuildFBStoreLayer", function(param)
    return display.newLayer()
end)

function GuildFBStoreLayer:ctor(callback)
    -- 背景图
    self.mBkgLayer = require("Common.CommonBgLayer").new({
        bgSprite 		= "c_25.jpg",
        title 			= TR("公会副本商城"),
        closeBtnImage 	= "c_15.png",
        useBgAsParent 	= true,
        showPlayerAttrs = {ResourcetypeSub.eDiamond, ResourcetypeSub.eGold},
        returnAction 	= function()
            if self.mCallBack then
                self.mCallBack()
            end
            self:removeFromParent()
        end
    })
    self:addChild(self.mBkgLayer)

    self.mBgSprite = self.mBkgLayer.mBgSprite
    self.mBgSize   = self.mBkgLayer.mBgSize

    ui.registerSwallowTouch({node = self.mBkgLayer, swallowTouch = true})

    -- 创建页面控件
    self:createUI()
end

function GuildFBStoreLayer:onEnterTransitionFinish()
    self:requestStoreInfo()
end

function GuildFBStoreLayer:createUI()
    -- 该页面特有的背景图
    local clipLayout = ccui.Layout:create()
    clipLayout:setContentSize(self.mBgSize)
    clipLayout:setClippingEnabled(true)
    self.mBgSprite:addChild(clipLayout)

    local bgSprite = cc.Scale9Sprite:create("smsd_1.png")
    bgSprite:setContentSize(cc.size(1160,645))
    bgSprite:setPosition(cc.p(568, 270))
    clipLayout:addChild(bgSprite)

    local x,y = self.mBkgLayer.mPlayerAttrNodes[ResourcetypeSub.eGold].sprite:getPosition()
    -- 显示当前还有多少妖魂令
    local tempLabel = ui.newLabel({
        text        = string.format("{%s}%s", getDaibiImage(1605, 16050095), GetResourceCount(1605, 16050095)),
        font        = _FONT_PANGWA,
        size        = 24,
        needOutLine = true,
    })
    tempLabel:setAnchorPoint(cc.p(1, 0.5))
    tempLabel:setPosition(cc.p(x - 30, y))
    self.mBgSprite:addChild(tempLabel)

    self.mZhenJueProp = tempLabel

    --可以兑换的物品列表
    self:createPageView()
end

function GuildFBStoreLayer:createPageCellView( parent, pageIdx )
    local cellSize = cc.size(self.mPageSize.width / 2, (self.mPageSize.height - 40) / 4)

    local function createCell( data )
        local layout = ccui.Layout:create()
        layout:setContentSize(cellSize)
        layout:setAnchorPoint(cc.p(0, 1))

        -- 购买的物品信息
        local tempTable = data.GetGameResourceInfo[1]
        --创建卡牌
        local tempCard = createCardNode({
            resourceTypeSub = tempTable.ResourceTypeSub,
            modelId         = tempTable.ModelId,
            num             = tempTable.Count,
            cardShowAttrs   = {CardShowAttr.eBorder, CardShowAttr.eNum, CardShowAttr.eZhenJueType, CardShowAttr.eDebris},
            isTouch         = true,
        })
        tempCard:setPosition(cc.p(65, 60))
        layout:addChild(tempCard)

        -- 商品的名称
        local goodsNameLabel = ui.newLabel({
            text        = GetResourceName(tempTable.ResourceTypeSub, tempTable.ModelId),
            font        = _FONT_PANGWA,
            size        = 24,
            color       = GetColorByQuality(GetResourceQuality(tempTable.ResourceTypeSub, tempTable.ModelId), 1),
            needOutLine = true,
        })
        goodsNameLabel:setAnchorPoint(cc.p(0, 0.5))
        goodsNameLabel:setPosition(cc.p(130, cellSize.height * 0.75))
        layout:addChild(goodsNameLabel)

        tempTable = data.ConsumeGameResourceList[1]
        local hadCount = GetResourceCount(tempTable.ResourceTypeSub, tempTable.ModelId)
        -- 消耗的物品信息
        local costLabel = ui.newLabel({
            text        = string.format(TR("消耗{%s}%d"), getDaibiImage(tempTable.ResourceTypeSub, tempTable.ModelId), tempTable.Count),
            font        = _FONT_PANGWA,
            color       = hadCount >= tempTable.Count and ColorList.ccGreen or ColorList.ccRed,
            needOutLine = true,
        })
        costLabel:setAnchorPoint(cc.p(0, 0.5))
        costLabel:setPosition(cc.p(130, cellSize.height * 0.5))
        layout:addChild(costLabel)

        -- 剩余可兑换次数
        local color = (data.DailyNum > data.BuyNum and ColorList.green or ColorList.red)
        local hadExchangeTimesLabel = ui.newLabel({
            text        = string.format(TR("可兑换次数:%s%d"), color, data.DailyNum - data.BuyNum),
            font        = _FONT_PANGWA,
            needOutLine = true,
        })
        hadExchangeTimesLabel:setAnchorPoint(cc.p(0, 0.5))
        hadExchangeTimesLabel:setPosition(cc.p(130, cellSize.height * 0.25))
        layout:addChild(hadExchangeTimesLabel)

        -- 判断等级
        local guildLv = NetworkResData:getGuildInfo().GuildInfo.Lv
        if guildLv < data.NeedGuildLv then
            local remindLabel = ui.newLabel({
                text        = string.format(TR("需要公会等级:%d"), data.NeedGuildLv),
                font        = _FONT_PANGWA,
                color       = ColorList.ccRed,
                size        = 20,
                needOutLine = true,
            })
            remindLabel:setPosition(cc.p(cellSize.width * 0.8, 20))
            layout:addChild(remindLabel)
        end

        local exchangeBtn = ui.newButton({
            normalImage = "c_76.png",
            text        = TR("兑 换"),
            clickAction = function ( pSender )
                if hadCount < tempTable.Count then
                    ui.showFlashView({text = string.format(TR("%s不足"), GetResourceName(tempTable.ResourceTypeSub, tempTable.ModelId))})
                    return
                end

                local count = 0
                local tempData = {
                    Title = TR("购买次数"),
                    BtnInfo = {
                        {key = "cancle"},
                        {
                            key = "ok",
                            clickAction = function ( layer,pSender )
                                 self:requestShopBuyGoods(data.Id, count, function ( ... )
                                    layer:removeFromParent()

                                    data.BuyNum = data.BuyNum + count
                                    local parent = layout:getParent()
                                    local x,y = layout:getPosition()
                                    layout:removeFromParent()

                                    local tempLayout = createCell(data)
                                    tempLayout:setPosition(cc.p(x, y))
                                    parent:addChild(tempLayout)

                                    self.mZhenJueProp:setString(string.format("{%s}%s", getDaibiImage(1605, 16050095), 
                                        GetResourceCount(1605, 16050095)))
                                end)
                            end
                        },
                    },
                    DIYCallback = function ( p,parent,viewSize )
                        p:showBuyCountView({
                            desc            = TR("请选择要兑换的次数"),
                            maxCount        = math.min(data.DailyNum - data.BuyNum, math.floor(hadCount / tempTable.Count)),
                            getPriceFunc    = function ( diffVal )
                                count = diffVal

                                return {{
                                        resourceTypeSub = tempTable.ResourceTypeSub,
                                        modelId         = tempTable.ModelId,
                                        num             = tempTable.Count * count,
                                    }}
                            end
                        })
                    end
                }
            
                --创建购买界面
                local layer = require("Common.CommonPopLayer").new(tempData)
                layer:setLocalZOrder(10)
                self:addChild(layer)
            end
        })
        exchangeBtn:setPosition(cc.p(cellSize.width * 0.8, cellSize.height / 2))
        layout:addChild(exchangeBtn)

        if data.DailyNum - data.BuyNum <= 0 or guildLv < data.NeedGuildLv then
            exchangeBtn:setEnabled(false)
        end

        local lineSprite = ui.newSprite("c_19.png")
        lineSprite:setScale(0.7)
        lineSprite:setPosition(cc.p(cellSize.width / 2, 3))
        layout:addChild(lineSprite)

        return layout
    end

    local cellCount = 8
    local cellY = self.mPageSize.height - 15
    for i = 1, cellCount do
        local dataIdx = (pageIdx - 1) * cellCount + i
        local tempData = self.mShopInfo and self.mShopInfo[dataIdx]
        if tempData then
            local cellX = i % 2 == 0 and cellSize.width or 0
            local tempItem = createCell(tempData)
            if not tolua.isnull(tempItem) then
                tempItem:setPosition(cc.p(cellX, cellY))
                parent:addChild(tempItem)
            end

            if i % 2 == 0 then
                cellY = cellY - cellSize.height
            end
        end
    end
end

--可以兑换的物品列表
function GuildFBStoreLayer:createPageView()
    self.mPageSize = cc.size(1080, 560)

    self.mPageView = require("Common.PageView").new{
        pageSize       = self.mPageSize,
        pageCount      = math.ceil(GuildFbShopRelation.items_count / 8),
        cellHandler    = function(parent, pageIdx)
            self:createPageCellView(parent, pageIdx)
        end,
    }
    self.mPageView:setPosition(28, 5)
    self.mBgSprite:addChild(self.mPageView)
end

--  ========================= 网络请求和响应 =========================
--- 获取普通商店的信息
function GuildFBStoreLayer:requestStoreInfo()
    LoadingWait:begin(self)
    HttpRequest("GuildFbShopBuy", "GetGuildFbShopBuyList", {}, function(response)
        LoadingWait:ends()
        if response and response.Status == 0 then
            self.mShopInfo = response.Value.GuildFbShopInfo

            self.mPageView:reloadData()
        end
    end)
end

--- 兑换购买普通商店商品
--[[
-- 参数
    goodsItem：兑换商品信息
 ]]
function GuildFBStoreLayer:requestShopBuyGoods(id, count, callback)
    LoadingWait:begin(self)
    HttpRequest("GuildFbShopBuy", "GuildFbShopBuy", {id, count}, function(response)
        LoadingWait:ends()
        if response and response.Status == 0 then
            ShowRewardGoods(response.Value.BaseGetGameResourceList)
            if callback then
                callback()
            end
        end
    end)
end

return GuildFBStoreLayer