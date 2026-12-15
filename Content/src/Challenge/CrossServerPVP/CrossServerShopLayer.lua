--[[
    文件名：CrossServerShopLayer .lua
    描述：跨服战商店兑换页面
    创建人：黄涛
    创建时间：2016.03.22
-- ]]

local CrossServerShopLayer = class("CrossServerShopLayer ", function()
    return CCLayerExtend.extend(require("Common.ModalColorLayer").new({
        bgImage       = "c_64.png",
        closeBtnImage = "c_15.png",
        title         = TR("兑换")
    }))
end)

local function normalizeDanLevel(rawDan)
    local d = tonumber(rawDan) or 1
    if d == 100 then d = 8
    elseif d > 20 then d = d - 20 end
    if d < 1 then d = 1 end
    if d > 8 then d = 8 end
    if not (PvpinterLvRelation and PvpinterLvRelation.items and PvpinterLvRelation.items[d]) then d = 1 end
    return d
end

function CrossServerShopLayer:ctor(pargrams)
    self.mLevel = normalizeDanLevel(pargrams and pargrams.level or 1)
    self.mMedal = pargrams and pargrams.medal or NetworkResData:getGoodsCountByModelId(16050062)
    self.mShopInfor = {}

    self.mSize = self.mBgSprite:getContentSize()

    self:createTabView()
    self:createListView()

    --当前排位勋章
    self.mCurrentMedal = ui.newLabel({
        text  = string.format(TR("{000000}排位勋章:{db_50062.png}{6c0101}%d"), self.mMedal),
        size  = 24,
        color = ColorList.ccLabelText
    })
    self.mCurrentMedal:setPosition(cc.p(340, 485))
    self.mCurrentMedal:setAnchorPoint(cc.p(0,0))
    self.mBgSprite:addChild(self.mCurrentMedal)

    self:requestInfor()
end

function CrossServerShopLayer:createListView( ... )
    local tempListView = ccui.ListView:create()
    tempListView:setContentSize(cc.size(520, 450))
    tempListView:setPosition(cc.p((self.mBgSize.width - 520) / 2, 38))
    tempListView:setDirection(ccui.ScrollViewDir.vertical)
    tempListView:setTouchEnabled(true)
    tempListView:setBounceEnabled(true)
    self.mBgSprite:addChild(tempListView)

    self.mListView = tempListView
end

function CrossServerShopLayer:createTabView( ... )
    local tabInfo = {
        {
            tag  = 1,
            text = TR("兑换")
        },
        {
            tag  = 2,
            text = TR("特权")
        }
    }  

    local curTag = 1
    local tabCtrl = require("Common.TabView").new({
        selectedImage  = "c_9.png",
        normalImage    = "c_10.png",
        cellSize       = cc.size(0,0),
        tabMargin      = 0,
        tabAlign       = 4,
        default        = curTag,
        itemScaleY     = 0.9,
        itemScaleX     = 0.9,
        tabList        = tabInfo,
        cellHandler    = function ( parent, tag )
            if curTag == tag then
                return
            end

            curTag = tag

            self.mListView:removeAllItems()

            if tag == 1 then
                self:loadExchangeList()
            elseif tag == 2 then
                self:loadSpecialPowerList()
            end
        end,
    })
    tabCtrl:setPosition(cc.p(self.mBgSize.width * 0.12,self.mBgSize.height * 0.76))
    self.mBgSprite:addChild(tabCtrl)
end

function CrossServerShopLayer:loadExchangeList()
    local goodTemple = GoodsModel.items

    for i, v in ipairs(PvpinterShopModel.items) do
        local cellSize = cc.size(520, 130)
        local cell = ccui.Layout:create()
        cell:setContentSize(cellSize)

        local bgSprite = ui.newScale9Sprite("c_26.png")
        bgSprite:setContentSize(cc.size(520,130))
        bgSprite:setPosition(cc.p(cellSize.width * 0.5, cellSize.height * 0.5))
        cell:addChild(bgSprite)

        self.mListView:pushBackCustomItem(cell)

        local tempData = splitStrBySep(v.outResource, ",")
        local useData = splitStrBySep(v.useResource, ",")

        --头像
        local card = createCardNode({
            resourceTypeSub = tonumber(tempData[1]), 
            modelId         = tonumber(tempData[2]), 
            num             = tonumber(tempData[3]),
            cardShowAttrs   = {CardShowAttr.eBorder,CardShowAttr.eNum}, 
            isTouch         = true
        })
        bgSprite:addChild(card)
        card:setPosition(cc.p(60,65))

        local goods = goodTemple[tonumber(tempData[2])]
        --名字
        local namelabel = ui.newLabel({
            text        = GetResourceName(tempData[1],tempData[2]),
            font        = _FONT_PANGWA,
            size        = 24,
            needOutLine = true
        })
        namelabel:setPosition(cc.p(120, 95))
        namelabel:setColor(GetColorByQuality(goods and goods.quality or 1, 1))
        namelabel:setAnchorPoint(cc.p(0, 0.5))
        bgSprite:addChild(namelabel)

        --需求
        local xuqiuLabel = ui.newLabel({
            text = TR("{000000}需求:")..((PvpinterLvRelation.items[tonumber(v.needPVPInteLv) or 1] or PvpinterLvRelation.items[1]).name or ""),
            font = _FONT_DEFAULT,
            size = 23,
        })
        xuqiuLabel:setPosition(cc.p(350, 100))
        xuqiuLabel:setAnchorPoint(cc.p(0, 0.5))
        bgSprite:addChild(xuqiuLabel)

        if self.mLevel < v.needPVPInteLv then
            xuqiuLabel:setString(TR("{000000}需求:").."{ff0000}"..((PvpinterLvRelation.items[tonumber(v.needPVPInteLv) or 1] or PvpinterLvRelation.items[1]).name or ""))
        end

        -- 折扣
        local lvCfg = PvpinterLvRelation.items[self.mLevel] or PvpinterLvRelation.items[1]
        local saleValue = (v.isSale == 1 and lvCfg and tonumber(lvCfg.sale)) or 1
        local baseCost = math.max(1, tonumber(useData[3]) or 1)
        local priceInfo = {
            {
                text = string.format(TR("{000000}原价:{db_50062.png} {750721}X%s"), useData[3]),
                font = _FONT_PANGWA,
                size = 22,
                x    = 120,
                y    = 60,
            },
            {
                text = string.format(TR("{000000}现价:{db_50062.png} {750721}X%s"), math.ceil(baseCost * saleValue)),
                font = _FONT_PANGWA,
                size = 22,
                x    = 120,
                y    = 25,
            },
        }

        for i,v in ipairs(priceInfo) do
            local tempLabel = ui.newLabel(v)
            tempLabel:setAnchorPoint(cc.p(0,0.5))
            bgSprite:addChild(tempLabel)
        end

        --按钮
        local button = ui.newButton(
            {
                normalImage =  "c_7.png",
                text        = TR("兑换"),
                position    = (cc.p(400, 60)),
                clickAction = function(button)
                    local function requestBuy( count )
                        if (tonumber(count) or 0) <= 0 then return end
                        HttpRequest("PVPinterShopinfo","BuyShop", {v.ID,count}, function(event)
                            if event and event.Status == 0 and type(event.Value) == "table" then
                                ShowRewardGoods(event.Value.BaseGetGameResourceList or {})
                                self.mMedal = NetworkResData:getGoodsCountByModelId(16050062)
                                self.mCurrentMedal:setString(string.format(TR("{000000}排位勋章:{db_50062.png}{6c0101}%d"), self.mMedal))
                                if type(event.Value.BuyShopInfo) == "table" then
                                    self.mShopInfor = event.Value.BuyShopInfo
                                end
                                self.mListView:removeAllItems()
                                self:loadExchangeList()
                            end
                        end)
                    end

                    local count = 1
                    local unitPrice = math.max(1, math.ceil(baseCost * saleValue))
                    local tempData = {
                        Title = TR("选择次数"),
                        BtnInfo = {
                            {key = "cancle"},
                            {
                                key = "ok",
                                clickAction = function ( layer,pSender )
                                    if count > 0 and self.mMedal >= unitPrice * count then
                                        requestBuy(count)
                                    end
                                    layer:removeFromParent()
                                end
                            },
                        },
                        DIYCallback = function ( p,parent,viewSize )
                            p:showBuyCountView({
                                desc            = TR("请选择兑换的次数"),
                                maxCount        = cc.clampf(math.floor(self.mMedal / unitPrice), 1, 99),
                                getPriceFunc    = function ( diffCount )
                                    local totalNeed = math.ceil(baseCost * saleValue * diffCount)
                                    if self.mMedal < totalNeed then
                                        ui.showFlashView({text = string.format(TR("当前只能兑换%d次"),math.floor(self.mMedal / unitPrice))})
                                        return false
                                    end
                                    count = diffCount
                                    return string.format(TR("消耗{db_50062.png}:%d"),totalNeed)
                                end
                            })
                        end 
                    }
                
                    --创建购买界面
                    local layer = require("Common.CommonPopLayer").new(tempData)
                    layer:setLocalZOrder(10)
                    cc.Director:getInstance():getRunningScene():addChild(layer)
                end,
            }
        )
        bgSprite:addChild(button)

        --已购买信息
        local isFull = false
        for j,v2 in pairs(self.mShopInfor or {}) do
            if v2.ShopId == v.ID then
                local bought = tonumber(v2.TotalBuyCount or v2.Num) or 0
                if v.maxTotalNum > 0 and bought >= v.maxTotalNum then
                    isFull = true
                end
                break
            end
        end
        if (self.mMedal < math.ceil(baseCost * saleValue)) or (self.mLevel < v.needPVPInteLv) or isFull then
            button:setTouchEnabled(false)
            button:loadTextures("c_84.png", "c_84.png")

           --购买达到上限的提示语
            if isFull then
                local tishilabel = ui.newLabel({
                    text = TR("{ff0000}购买达到上限"),
                    font = _FONT_DEFAULT,
                    size = 22,
                })
                tishilabel:setPosition(cc.p(400, 20))
                bgSprite:addChild(tishilabel)
            end
        end
    end
end

function CrossServerShopLayer:loadSpecialPowerList( ... )
    local specialPower = {
        --[1] = "kfpw_46.png",
        [2] = "kfpw_46.png",
        [3] = "kfpw_45.png",
        [4] = "kfpw_44.png",
        [5] = "kfpw_43.png",
        [6] = "kfpw_42.png",
        [7] = "kfpw_41.png",
        [8] = "kfpw_41.png"
    }

    local list = {}
    for i,v in ipairs(PvpinterLvRelation.items) do
        table.insert(list,v)
    end

    table.sort(list,function ( l,r )
        return l.Lv > r.Lv
    end)

    for i, v in ipairs(list) do
        if specialPower[v.Lv] then
            local cellSize = cc.size(520, 130)
            local cell = ccui.Layout:create()
            cell:setContentSize(cellSize)
    
            local bgSprite = ui.newScale9Sprite("c_26.png")
            bgSprite:setContentSize(cc.size(520,130))
            bgSprite:setPosition(cc.p(cellSize.width * 0.5, cellSize.height * 0.5))
            cell:addChild(bgSprite)
    
            self.mListView:pushBackCustomItem(cell)
    
            local borderSprite = ui.newSprite(v.rankHeadFrame)
            borderSprite:setPosition(cc.p(100,65))
            bgSprite:addChild(borderSprite)
    
            local lvLabel = ui.newLabel({
                text        = v.name,
                color       = ColorList.ccGold,
                size        = 22,
                font        = _FONT_PANGWA,
                needOutLine = true,
            })
            lvLabel:setPosition(cc.p(100,15))
            bgSprite:addChild(lvLabel)

        
            local bgSaleSprite = ui.newSprite("kfpw_47.png")
            bgSaleSprite:setPosition(cc.p(350,65))
            bgSprite:addChild(bgSaleSprite)

            local saleCount = ui.newSprite(specialPower[v.Lv])
            saleCount:setPosition(cc.p(350,65))
            bgSprite:addChild(saleCount)
        end
    end
end

--获取商店信息
function CrossServerShopLayer:requestInfor()
    LoadingWait:begin()
    HttpRequest("PVPinterShopinfo","ShopInfo", {nil}, function(event)
        LoadingWait:ends()
        if event and event.Status == 0 then
            self.mShopInfor = event.Value.BuyShopInfo
            self:loadExchangeList()
        end
    end)
end

return CrossServerShopLayer 