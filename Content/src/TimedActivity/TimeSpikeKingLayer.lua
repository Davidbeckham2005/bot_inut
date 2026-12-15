--[[
    文件名：TimeSpikeKingLayer.lua
    描述： 限时秒杀王界面
    创建人：yejiyun
    创建时间：2016.6.2
-- ]]

local TimeSpikeKingLayer = class("TimeSpikeKingLayer", function(params)
	local layer 
    layer = require("Common.ModalColorLayer").new({
        bgImage = "xshd_113.png",     
        closeBtnImage = "c_15.png",
        closeBtnPos = cc.p(890, 400),      
        returnAction = function()
            if params and params.returnCallback then
                params.returnCallback(layer)
            else
                layer:removeFromParent()
            end
        end
    })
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

function TimeSpikeKingLayer:ctor(params)
    self.mData = {}                                          -- 保存下服务器返回的具体信息

    self.mReturnCallFunc = params and params.returnCallback  --回调函数

    --创建界面
    self:createUI()
end

function TimeSpikeKingLayer:onEnter()
    self:requestInfo()
end

function TimeSpikeKingLayer:createUI()
    self.mBgSprite:setPositionY(Adapter.AutoPosY(370))

    local bgSprite = ui.newScale9Sprite("xshd_112.png")
    bgSprite:setContentSize(cc.size(582,self.mBgSize.height * 0.57))
    bgSprite:setPosition(cc.p(self.mBgSize.width / 2 + 70,self.mBgSize.height / 2 - 100))
    self.mBgSprite:addChild(bgSprite)

    local tempLabel = ui.newLabel({
        text        = TR("单笔充值一定金额可以购买超值大礼包"),
        color       = ColorList.ccBlue,
        needOutLine = true,
        font        = _FONT_PANGWA,
        size        = 20,
    })
    tempLabel:setPosition(cc.p(self.mBgSize.width / 2,360))
    self.mBgSprite:addChild(tempLabel)

    self.mCountDownLab = ui.newLabel({
        text        = string.format(TR("倒计时:#00FF00%s"),"00:00:00"),
        color       = ColorList.ccGold,
        size        = 20,
        font        = _FONT_PANGWA,
        needOutLine = true,
    })
    self.mCountDownLab:setPosition(cc.p(self.mBgSize.width / 2,330))
    self.mBgSprite:addChild(self.mCountDownLab)

    schedule(self.mCountDownLab,function ( ... )
        if self.mEndDate then
            local timeVal = self.mEndDate - NetworkResData:getCurrentTime()
            if timeVal < 0 then
                ui.showFlashView({text = TR("活动已过期~")})
                self:closeLayer()
            else
                self.mCountDownLab:setString(string.format(TR("倒计时:#00FF00%s"),formatTime(timeVal)))
            end
        end
    end,1)

    self:createGoodsListView()
end

function TimeSpikeKingLayer:createGoodsListView( ... )
    self.mListSize = cc.size(560, 300)
    self.mCellSize = cc.size(self.mListSize.width,120)

    self.mListView = ccui.ListView:create()
    self.mListView:setDirection(ccui.ScrollViewDir.vertical)
    self.mListView:setBounceEnabled(true)
    self.mListView:setContentSize(self.mListSize)
    self.mListView:setPosition(cc.p(280, 15))
    self.mBgSprite:addChild(self.mListView)
end

function TimeSpikeKingLayer:reloadListViewData( ... )
    local function cellForListView( data )
        local layout = ccui.Layout:create()
        layout:setContentSize(self.mCellSize)

        local tempListView = ccui.ListView:create()
        tempListView:setDirection(ccui.ScrollViewDir.horizontal)
        tempListView:setBounceEnabled(true)
        tempListView:setContentSize(cc.size(self.mCellSize.width * 0.7,self.mCellSize.height))
        tempListView:setPropagateTouchEvents(true)
        layout:addChild(tempListView)

        local getResource = AnalysisStrResList(data.GetResource)
        for i,v in ipairs(getResource) do
            local itemLayout = ccui.Layout:create()
            itemLayout:setContentSize(cc.size(100,self.mCellSize.height))

            local goodsCard = createCardNode({
                resourceTypeSub = v.resourcetypeSub,
                modelId         = v.modelId,
                num             = v.count,
                isTouch         = true,
                cardShowAttrs   = {CardShowAttr.eBorder, CardShowAttr.eNum, CardShowAttr.eName},
            })
            goodsCard:setScale(0.9)
            goodsCard:setPosition(cc.p(60,self.mCellSize.height * 0.6))
            itemLayout:addChild(goodsCard)

            tempListView:pushBackCustomItem(itemLayout)
        end

        local tempLabel = ui.newLabel({
            text        = TR("充值"),
            font        = _FONT_PANGWA,
            size        = 20,
            needOutLine = true,
        })
        tempLabel:setAnchorPoint(cc.p(0,0.5))
        tempLabel:setPosition(cc.p(self.mCellSize.width * 0.7 + 10,self.mCellSize.height * 0.7))
        layout:addChild(tempLabel)

        tempLabel = ui.newLabel({
            text        = tostring(data.ChargeMoney),
            font        = _FONT_PANGWA,
            color       = ColorList.ccGreen,
            size        = 20,
            needOutLine = true,
        })
        tempLabel:setAnchorPoint(cc.p(0,0.5))
        tempLabel:setPosition(cc.p(self.mCellSize.width * 0.7 + 10,self.mCellSize.height * 0.4))
        layout:addChild(tempLabel)


        if data.IsReceive == 1 then
            local opreateBtn = ui.newButton({
                normalImage = "c_76.png",
                text        = TR("购买"),
                clickAction = function ( ... )
                    self:requestBuy(data)
                end
            })
            opreateBtn:setScale(0.7)
            opreateBtn:setPosition(cc.p(self.mCellSize.width * 0.9,self.mCellSize.height / 2))
            layout:addChild(opreateBtn)

            local diamondLab = require("Common.Ctrl").newCountNode({
                type  = ResourcetypeSub.eDiamond,
                font  = _FONT_PANGWA,
                value = data.BuyNum,
                color = ColorList.ccGreen,
                needOutLine = true,
            })
            diamondLab:setPosition(cc.p(opreateBtn:getContentSize().width / 2,75))
            opreateBtn:addChild(diamondLab)

        elseif data.IsReceive == 2 then
            local opreateBtn = ui.newButton({
                normalImage = "c_76.png",
                text        = TR("已购买"),
                clickAction = function ( ... )
                    ui.showFlashView({text = TR("你已经购买了奖励!")})
                end
            })
            opreateBtn:setScale(0.7)
            opreateBtn:setPosition(cc.p(self.mCellSize.width * 0.9,self.mCellSize.height / 2))
            layout:addChild(opreateBtn)
        else
            local opreateBtn = ui.newButton({
                normalImage = "c_78.png",
                text        = TR("充值"),
                clickAction = function ( ... )
                    game.replaceScene(require("Store.RechargeScene").new(function()
                        local scene = require("Home.HomeScene").new()
                        local layer 
                        layer = require("TimedActivity.TimeSpikeKingLayer").new({
                            returnCallback = function(layer)
                                scene:refreshPage()
                                layer:removeFromParent()
                            end,
                            })
                        scene:addChild(layer,10)
                        game.replaceScene(scene)
                    end))
                end
            })
            opreateBtn:setScale(0.8)
            opreateBtn:setPosition(cc.p(self.mCellSize.width * 0.9,self.mCellSize.height / 2))
            layout:addChild(opreateBtn)

            local diamondLab = require("Common.Ctrl").newCountNode({
                type  = ResourcetypeSub.eDiamond,
                font  = _FONT_PANGWA,
                value = data.BuyNum,
                color = ColorList.ccGreen,
                needOutLine = true,
            })
            diamondLab:setPosition(cc.p(opreateBtn:getContentSize().width / 2,75))
            opreateBtn:addChild(diamondLab)
        end

        return layout
    end

    -- 重新加载数据
    self.mListView:removeAllItems()

    for i,v in ipairs(self.mData.Config) do
        local item = cellForListView(v)
        if not tolua.isnull(item) then
            self.mListView:pushBackCustomItem(item)
        end
    end
end

-- 关闭页面
function TimeSpikeKingLayer:closeLayer( ... )
    if self.mReturnCallFunc then 
        self.mReturnCallFunc(self)
    else
        self:removeFromParent()
    end
end

--排个小序
function TimeSpikeKingLayer:sort( ... )
    if not self.mData or type(self.mData.Config) ~= "table" then return end
    table.sort(self.mData.Config,function ( l,r )
        local lRec = tonumber(l and l.IsReceive) or 0
        local rRec = tonumber(r and r.IsReceive) or 0
        if lRec == rRec then
            local lMoney = tonumber(l and (l.ChargeMoney or l.NeedCharge)) or 0
            local rMoney = tonumber(r and (r.ChargeMoney or r.NeedCharge)) or 0
            return lMoney < rMoney
        elseif lRec == 2 or rRec == 2 then
            return lRec ~= 2
        else
            return lRec > rRec
        end
    end)
end

--请求消息
function TimeSpikeKingLayer:requestInfo()
    LoadingWait:begin(self)
    HttpRequest("TimesMiaosha", "GetInfo", {}, function(result)
        LoadingWait:ends()
        if tolua.isnull(self) then return end
        if result and result.Status == 0 and result.Value then
            self.mData = result.Value

            if not self.mData or type(self.mData.Config) ~= "table" or not next(self.mData.Config) then
                self:closeLayer()
                return
            end

            --排个小序
            self:sort()

            -- 所有时间都是配的时间，取第一条记录
            local _,v = next(self.mData.Config)
            self.mEndDate = v and v.EndDate or 0

            self:reloadListViewData()
        end
    end)
end

--请求购买
function TimeSpikeKingLayer:requestBuy(curConfig)
    LoadingWait:begin(self)
    HttpRequest("TimesMiaosha", "Receive", {curConfig.ActivityId,curConfig.Id}, function(result)
        LoadingWait:ends()
        if tolua.isnull(self) then return end
        if result and result.Status == 0 then
            curConfig.IsReceive = 2

            --排个小序
            self:sort()
            
            self:reloadListViewData()

            if result.Value and result.Value.BaseGetGameResourceList then
                ShowRewardGoods(result.Value.BaseGetGameResourceList)
            end
        end
    end)
end

return TimeSpikeKingLayer