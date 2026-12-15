--[[
    文件名：WrestleRevengeLayer.lua
    描述：格斗大会复仇页面(仇人列表)
    创建人：shuaixitao
    创建时间：2014.07.09
-- ]]

require("Config.HeroModel")
local CardNode = require("Common.CardNode")

--保存下上场景调用战斗接口
local localScene

local WrestleRevengeLayer = class("WrestleRevengeLayer", function()
    return CCLayerExtend.extend(require("Common.ModalColorLayer").new({
--        color4B = cc.c4b(0, 0, 0, 128),
        bgImage = "c_64.png",    
        closeBtnImage = "c_15.png"}))
end)

function WrestleRevengeLayer:ctor(IsInTruce,scene)
    local w,h = self.mBgSprite:getContentSize().width,self.mBgSprite:getContentSize().height
   
    --标题的背景图
    local titleBgSprite = cc.Sprite:create("c_20.png")
    titleBgSprite:setPosition(w * 0.5,h * 0.9)
    self.mBgSprite:addChild(titleBgSprite)
    --创建仇人列表的标题
    local titleLabel = ui.newLabel({
        text = TR("仇人列表"),
        x = w * 0.5,
        y = h * 0.92,
        color = ColorList.ccWhite,
        outlineColor = ColorList.ccOutline,
        outlineSize = 2,
        size = 30,
        font = _FONT_BUTTON,
        needOutLine = true,
    })
    self.mBgSprite:addChild(titleLabel)


    --需要设置下关闭按钮的位置
    self.mCloseButton:setPosition(w * 0.91,h * 0.95)
    
    ---定义玩家复仇列表
    self.mRevengeList = {}
    self.mParentLayer = self.mBgSprite
    self.mParentSize = self.mBgSprite:getContentSize()
    --self:setNodeEventEnabled(true)
    --self:createTableView()
    
    if IsInTruce == 1 then
        ui.showFlashView({parent = self,text = TR("休战中不能获取信息")})
        self.mRevengeList = {}
        self:createTableView()
    else
        self:requestRevengeList()
    end
    
    --保存下场景
    localScene = scene
end

function WrestleRevengeLayer:onEnterTransitionFinish()
    self:requestRevengeList()
end

function WrestleRevengeLayer:createTableView()

    local function cellSizeHandler()
        return (140), (429)
    end

    -- 辅助函数：返回列表的行数
    local function cellNumberHandler()
        return table.maxn(self.mRevengeList)
    end

    local function cellInTableHandler(tableview, idx)
        --[[local cell = tableview:dequeueCell()
        if (not cell) then
            cell = CCTableViewCell:new()
        else
            cell:removeAllChildrenWithCleanup(true)
        end]]
        
        local w,h = 550,120
        
        local cell = ccui.Widget:create()
        cell:setContentSize(cc.size(w,h))
        
        local itemData = self.mRevengeList[idx + 1]
        local cellBkg = CCSprite:create("c_19.png")
        cellBkg:setPosition(cc.p(w * 0.55, cellBkg:getContentSize().height))
        cellBkg:setScale(0.8)
        cell:addChild(cellBkg)
    
        --创建卡牌
        local playerCard = require("Common.CardNode").new({
            isBigCard = false,
            isTouchEnabled = false,
            onClickCallback = function(cardNode, data)
            end})
        playerCard:setPosition(cc.p(w * 0.2, h * 0.55)) 
        playerCard:setHero({HeroModelId = itemData.RankHeadImageId or 0}, 
            {CardShowAttr.eBorder}, false, nil, itemData.FashionModelId)
        cell:addChild(playerCard) 

        --- 玩家信息
        local lblPlayerInfo = ui.newLabel({
            text = string.format("%d  %s", itemData.RankLv, itemData.RankName),
            x = w * 0.3,
            y = h * 0.7,
            --font = _FONT_BUTTON,
            size = 20,
            align = ui.TEXT_ALIGN_CENTER,
            valign = ui.TEXT_ALIGN_CENTER,
            color = ColorList.ccBlack,
            --outlineColor = ColorList.ccOutline,
            --needShadow = true,

        })
        lblPlayerInfo:setAnchorPoint(cc.p(0,0.6))
        cell:addChild(lblPlayerInfo)
    
        
        --战斗力数值下面的背景图
        local bgSprite = cc.Sprite:create("c_63.png")
        bgSprite:setPosition(w * 0.52,h * 0.35)
        cell:addChild(bgSprite)
        
        --- 玩家战斗力
        local lblPlayerFAP = ui.newLabel({
            text = string.format(TR("战力:") .. "   {f5c535}%d", itemData.RankFAP),
            x = w * 0.3,
            y = h * 0.35,
            --font = _FONT_BUTTON,
            size = 20,
            align = ui.TEXT_ALIGN_CENTER,
            valign = ui.TEXT_ALIGN_CENTER,
            color = ColorList.ccBlack,
            --outlineColor = ColorList.ccOutline,
            --needShadow = true,
        })
        lblPlayerFAP:setAnchorPoint(cc.p(0,0.5))
        cell:addChild(lblPlayerFAP)

        local btnRevenge = ui.newButton({
            normalImage = "c_7.png",
            position = cc.p(w * 0.82, h * 0.5),
            text = TR("复仇"),
            fontSize = 22,          
            textColor = ColorList.ccWhite,
            --outlineColor = ColorList.ccOutline,
            clickAction = function()                    
                itemData.Name = itemData.RankName
                itemData.FAP = itemData.RankFAP 
                itemData.PlayerId = itemData.RankPlayerId       
                localScene.mTargetHero = itemData
                localScene:requestRankWrestleRace(itemData.RankPlayerId,1,function(response)
                    if response and response.Status == 0 and not tolua.isnull(self) then
                        --更新复仇列表
                        if not tolua.isnull(self.listView) then
                            self.listView:removeFromParent()
                        end
                        self.mRevengeList = (response.Value and response.Value.GddhReviveList) or {}
                        self:createTableView()
                        --刷新一下复仇按钮的小红点
                        if localScene and not tolua.isnull(localScene.revengeBubble) then
                            localScene.revengeBubble:setValue(#self.mRevengeList == 0 and -1 or #self.mRevengeList)
                        end
                    end
                end)                                           
            end
        })
        cell:addChild(btnRevenge)

        return cell
    end

    --[[self.mTableView = CCTableView:create(CCSize(430, 540))
    if self.mTableView then
        self.mTableView:setPosition(18, 10)
        self.mTableView:setVerticalFillOrder(kCCTableViewFillTopDown)
        --- kCCScrollViewDirectionBoth  kCCScrollViewDirectionVertical kCCScrollViewDirectionHorizontal
        self.mTableView:setDirection(kCCScrollViewDirectionVertical)
        self.mParentLayer:addChild(self.mTableView)

        self.mTableView:registerScriptHandler(cellSizeHandler, CCTableView.kTableCellSizeForIndex)
        self.mTableView:registerScriptHandler(cellNumberHandler, CCTableView.kNumberOfCellsInTableView)
        self.mTableView:registerScriptHandler(cellInTableHandler, CCTableView.kTableCellSizeAtIndex)
    end]]
    
    --创建cocos2d 3.2版本的listView
    local listView = ccui.ListView:create()
    listView:setContentSize(cc.size(550, 530))
    listView:setPosition(30, 30)   
    listView:setBounceEnabled(true)
    self.mParentLayer:addChild(listView)
    self.listView = listView


      --[[for i = 1,10 do
        self.mRevengeList[i] = {
            RankHeadImageId = 12010050,
            RankFAP = 1000,
            RankLv = 55,
            RankName = "xxxxx",

    }
    end]]

    
    for i = 1,table.maxn(self.mRevengeList) do           
        local widget = cellInTableHandler(nil,i - 1)
        listView:pushBackCustomItem(widget)
    end
   
    --如果仇人列表为空进行提示
    if #self.mRevengeList == 0 then
        --ui.showFlashView({parent = self,text = TR("没有玩家")})

        local function noneTip( parent )
            local sprite = cc.Sprite:create("c_136.png")
            local label = ui.newLabel({
                    text = TR("没有玩家"),
                    size = 40,
                    outlineSize = 3,                  
                    needOutLine = true,
                    font = _FONT_PANGWA,
                })
            label:setPosition(sprite:getContentSize().width * 0.6,sprite:getContentSize().height * 0.4)
            sprite:addChild(label)
            sprite:setPosition(parent:getContentSize().width * 0.5,parent:getContentSize().height * 0.5)
            parent:addChild(sprite)
            sprite:setScale(0.8)
        end
       
        noneTip(self.mBgSprite)
    end
    
end

-----------------------------------------------------
---网络请求和响应
-----------------------------------------------------

function WrestleRevengeLayer:requestRevengeList()
    LoadingWait:begin(self)
    HttpRequest("Gddh","GetWrestleRaceReviveList",{},handler(self, self.responseRevengeList))
end

function WrestleRevengeLayer:responseRevengeList(response)
    LoadingWait:ends()
    local retVal = response
    if retVal.Status == 0 then
        self.mRevengeList = clone(retVal.Value)
        --self.mTableView:reloadData()         
        self:createTableView()
    end
end

--请求复仇挑战
function WrestleRevengeLayer:requestRankWrestleRace(playerId, revenge)
    print("WrestleRaceScene:requestRankWrestleRace")
    LoadingWait:begin(self)     
    --新的服务端接口  
    HttpRequest("Gddh","RankWrestleRace",{playerId, revenge},handler(self, self.responseRankWrestleRace))
end
function WrestleRevengeLayer:responseRankWrestleRace(response)
    LoadingWait:ends()
    local retVal = response
    if retVal and retVal.Status == 0 then
        --[[if #retVal.Value.FightInfo.ClientHeros <= 0 then
            CCMessageBox("TODO", "ClientHeros 为空")
            return
        end]]
        --[[scene.mCurrPvpFightData = retVal.Value
        scene:playFight(function()
            --可能会更新复仇列表
            
        end)]]
    end
end


return WrestleRevengeLayer