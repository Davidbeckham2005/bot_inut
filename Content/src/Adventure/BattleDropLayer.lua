--[[
    文件名：BattleDropLayer.lua
	描述：普通战役掉落页面
	创建人：shuaixitao
	创建时间：2015.04.16
-- ]]

local CardNode = require("Common.CardNode")
local ModelColorLayer = require("Common.ModalColorLayer")
local MessageBoxLayer = require("Common.MessageBoxLayer")
local BattleDataCache 

local USE_GOODS = 2
local USE_DIAMOND = 3

local FightCountText = {
    [1] = TR("一"), [2] = TR("二"), [3] = TR("三"),
    [4] = TR("四"), [5] = TR("五"), [6] = TR("六"),
    [7] = TR("七"), [8] = TR("八"), [9] = TR("九"),
    [10] = TR("十")
}

local BattleDropLayer = class("BattleDropLayer", function(nodeData, battleInfo)
    local layer = require("Common.ModalColorLayer").new({
        bgImage = "c_185.png",
        useBgAsParent = true,
    })
    layer:registerScriptHandler(function(event)
         if "enter" == event then
         elseif "exit" == event then
         elseif "enterTransitionFinish" == event then
             layer:onEnterTransitionFinish()
         elseif "exitTransitionStart" == event then
         end
     end)
    return layer
end)

function BattleDropLayer:ctor(nodeData, battleInfo, cbConFight, cbFight, cbUpdateFightCount,isNightmare)
    require("Config.VitConfig")
    self.mNodeInfo = nodeData
    self.mBattleInfo = battleInfo
	self.mFightCallback = cbFight
    self.mConFightCallback = cbConFight
    self.mNightmare = isNightmare
    if  self.mNightmare then
        self.mBattleDataCache = require("Adventure.NightmareDataCache")
    else
        self.mBattleDataCache = require("Adventure.BattleDataCache")
    end
    self.mPlayerInfo = NetworkResData:getPlayerInfo()
    self.mDropPropsList = clone(self:getDropProps())

    self.mVITConsume = self.mNightmare and NightmareConfig.items[1].perUseNum or VitConfig.items[1].perUseNum
    self.mCbUpdateFightCount = cbUpdateFightCount

    self.mParentLayer = self.mBgSprite
    self.mParentSize = self.mBgSize

    local lblCopyTitle = ui.newLabel({
        text = nodeData.ModelData.name or TR("副本预览"),
        x = self.mBgSize.width / 2,
        y = 405,
        font = _FONT_TITLE,
        size = 40,
        color = cc.c3b(0x6c,0x01,0x01),
        align = ui.TEXT_ALIGN_CENTER,
        valign = ui.TEXT_ALIGN_CENTER,
        --needShadow = true,
        --shadowColor = cc.c4b(0, 0, 0, 153),
    })
    self.mParentLayer:addChild(lblCopyTitle)

    -- 创建挑战信息说明:消耗体力，连战符，挑战次数
    self:createDescribeInfo()
end

function BattleDropLayer:createDescribeInfo()
    -- 信息说明节点
    local descNode = cc.Node:create()
    descNode:setAnchorPoint(cc.p(0.5, 0.5))
    descNode:setContentSize(cc.size(620, 55))
    descNode:setPosition(cc.p(self.mBgSize.width / 2, 310))
    self.mParentLayer:addChild(descNode)

    --- 体力值
    local spendHpTitile = ui.newLabel({
        text = TR("体力:"),
        size = (22),
        x = 395,
        y = (22.5),
        font = _FONT_TITLE,
        color = ColorList.ccWhite,
        needOutLine = true,
        outlineColor = ColorList.ccOutline,
        align = ui.TEXT_ALIGN_CENTER,
    })
    descNode:addChild(spendHpTitile)

    self.mLabelSpendHp = ui.newLabel({
        text = string.format("%d", NetworkResData:getPlayerInfo().VIT),
        x = 480,
        y = (21),
        size = 22,
        color = ColorList.ccBlack, --ColorList.ccOranger,
        align = ui.TEXT_ALIGN_LEEFT,
        dimensions = cc.size(100, 28)
    })
    descNode:addChild(self.mLabelSpendHp)

    -- 读取连战需要的道具信息
    require("Config.BattleConfig")
    local conFightRes = AnalysisStrResList(BattleConfig.items[1].conFightUseResource)
    self.mConFightUseResource = conFightRes[1]
    self.mConFightUseResource.Model = clone(GoodsModel.items[self.mConFightUseResource.modelId])

    --冒险连战符
    local count = NetworkResData:getGoodsCountByModelId(self.mConFightUseResource.modelId)
    local propsTitle = ui.newLabel({
        text = self.mConFightUseResource.Model.name..":",
        size = (22),
        x = (240),
        y = (22.5),
        font = _FONT_TITLE,
        color = ColorList.ccWhite,
        needOutLine = true,
        outlineColor = ColorList.ccOutline,
        align = ui.TEXT_ALIGN_CENTER,
    })
    descNode:addChild(propsTitle)

    self.mConFightTokenLabel = ui.newLabel({
        text = tostring(count),
        size = (22),
        x = (365),
        y = (21),
        color = ColorList.ccBlack, --ColorList.ccOranger,
        align = ui.TEXT_ALIGN_LEEFT,
        dimensions = cc.size(100, 28)
    })
    descNode:addChild(self.mConFightTokenLabel)

    local countTitle = ui.newLabel({
        text = TR("挑战次数:"),
        x = (40),
        y = (22.5),
        size = (22),
        font = _FONT_TITLE,
        color = ColorList.ccWhite,
        needOutLine = true,
        outlineColor = ColorList.ccOutline,
        align = ui.TEXT_ALIGN_CENTER,
    })
    descNode:addChild(countTitle)

    self.mLabelChallengeCount = ui.newLabel({
        text = string.format("%d/%d", self.mNodeInfo.ModelData.fightNumMax - self.mNodeInfo.FightCount, self.mNodeInfo.ModelData.fightNumMax),
        x = (156),
        y = (21),
        size = (22),
        color = ColorList.ccBlack, 
        align = ui.TEXT_ALIGN_LEEFT,
        dimensions = cc.size(100, 28)
    })
    descNode:addChild(self.mLabelChallengeCount)

    local labelUseVITHint = ui.newLabel({
        text = TR("消耗体力:"),
        x = (540),
        y = (22.5),
        size = (22),
        font = _FONT_TITLE,
        color = ColorList.ccWhite,
        needOutLine = true,
        outlineColor = ColorList.ccOutline,
        align = ui.TEXT_ALIGN_CENTER,
    })
    descNode:addChild(labelUseVITHint)

    local labelUseVIT = ui.newLabel({
        text = tostring(self.mVITConsume),
        x = (650),
        y = (21),
        size = (22),
        color = ColorList.ccBlack,
        align = ui.TEXT_ALIGN_LEEFT,
        dimensions = cc.size(100, 28)
    })
    descNode:addChild(labelUseVIT)
end

function BattleDropLayer:onEnterTransitionFinish()
    print("onEnterTransitionFinish")
    self:initCellDataList()
    self:createPropsView()

    local createStarIcon = function(count)
        local starIcon = "star2.png"
        local node = cc.Node:create()
        if self.mNodeInfo.StarCount >= count then
            starIcon = "star1.png"
        end
        local starIcon = cc.Sprite:create(starIcon)
        starIcon:setPosition(cc.p(0, 0))
        node:addChild(starIcon)
        return node
    end

    -- 获取起始坐标点,
    -- @参数 types = 1, 获取显示难度控件的坐标
    --      types = 2 , 获取战斗按钮的坐标
    local function getPosX(types)
        local startx = 0
        local level = self.mNodeInfo.ModelData.starCount
        if types == 1 then
            startx = 390
            if level == 3 then
                startx = 230
            elseif level == 2 then
                startx = 320
            end
        elseif types == 2 then
            startx = 350
            if level == 3 then
                startx = 140
            elseif level == 2 then
                startx = 250
            end
        end
        return startx
    end

    for i = 1, self.mNightmare and 1 or self.mNodeInfo.ModelData.starCount do
         -- 难度
        local startx = getPosX(1)
        local itemData = self.mNodeDataList[i]
        local lblText = ui.newLabel({
            text = itemData.text,
            size = 28,
            x = startx + (i - 1) * 180,
            y = 350,
            font = _FONT_TITLE,
            color = itemData.color,
            outlineColor = ColorList.ccOutline,
            needOutLine = true,
            align = ui.TEXT_ALIGN_LEFT,
        })
        self.mParentLayer:addChild(lblText)

         if self.mNightmare then
             for j = 1,6 do
                 local starNode = createStarIcon(j)
                 starNode:setPosition(cc.p(40 + (j - 1) * 50, 350))
                 self.mParentLayer:addChild(starNode)
             end
         else
             local starNode = createStarIcon(i)
             starNode:setPosition(cc.p(startx - 60 + (i - 1) * 180, 350))
             self.mParentLayer:addChild(starNode)
         end

        local btnImage = "c_186.png"
        local btnText = string.format(TR("挑战{%s}%s"), itemData.colors, itemData.text)
        if itemData.starCount - 1 > self.mNodeInfo.StarCount then
            btnImage = "c_189.png"
        end
        startx = getPosX(2)
        --战斗按钮
        local btnFightOnce = ui.newButton({
            normalImage = btnImage,
            text = btnText,
            fontSize = 24,
            position = cc.p(startx + (i - 1) * 180, 80),
            textColor = ColorList.ccWhite,
            outlineColor = ColorList.ccOutline,
            clickAction = function()
                if self:isSatisfyFight(itemData, false) then
                    self.mFightCallback(itemData.starCount)
                    self:removeFromParent()
                end
            end
        })
        self.mParentLayer:addChild(btnFightOnce)

        --已通过的星级添加已通关标签
        if self.mNodeInfo.StarCount >= (self.mNightmare and 6 or i )then
            local tip = cc.Sprite:create("ytg.png")
            tip:setPosition(btnFightOnce:getContentSize().width * 0.8 + 10,btnFightOnce:getContentSize().height * 0.8)
            btnFightOnce:addChild(tip)
        end
    end
    local isOpen, retInfo = NetworkResData:modulePlayerIsOpen(ModuleSub.eBattleForTen)
    --始终显示连战按钮
    if 1 then
        local starCount = 1
        if self.mNodeInfo.StarCount > 0  and not self.mNightmare then
            starCount = self.mNodeInfo.StarCount
        end
--        dump(self.mNodeDataList,"NODElIST")
--        dump(starCount)
        local itemData = self.mNodeDataList[starCount]
        --连战按钮
        local btnImage = "zdjd_40.png"

        --local _text = string.format(TR("战%s次"), FightCountText[itemData.conFightCount] or FightCountText[self.mNodeInfo.ModelData.fightNumMax])
        local btnConFight = ui.newButton({
            normalImage = btnImage,
            position = cc.p(670, 90),
            --text = _text,
            fontSize = 24,
            clickAction = function()
                if self.mNightmare  then
                    if self.mNodeInfo.StarCount < 6 then
                        ui.showFlashView({parent = self, image = nil,
                            text = string.format(TR("需要6星通过此关"))})
                        return
                    end
                else
                    if self.mNodeInfo.StarCount < self.mNodeInfo.ModelData.starCount then
                        local strHint = TR("简单")
                        if self.mNodeInfo.ModelData.starCount == 2 then
                            strHint = TR("普通")
                        elseif self.mNodeInfo.ModelData.starCount == 3 then
                            strHint = TR("困难")
                        end
                        ui.showFlashView({parent = self, image = nil,
                            text = string.format(TR("通过 %s 难度后开启"), strHint)})
                        return
                    end
                end

                if isOpen then
                    self:onConFightClick(itemData)
                else
                    ui.showFlashView({parent = self,text = retInfo.openMessage})
                end
            end
        })
        self.mParentLayer:addChild(btnConFight)


        --显示扫荡的次数 根据当前关卡能挑战的次数 最高10次
        local count = self.mNodeInfo.ModelData.fightNumMax - self.mNodeInfo.FightCount
        count = count > 10 and 10 or count
        local countLable = ui.newLabel({
                text = count .. TR("次"),
                color = cc.c3b(0xf5,0xc5,0x35),
                x = -5,
                y = -35,
            })
        btnConFight:getExtendNode2():addChild(countLable)
        self.mCountLable = countLable

        --未通过所有难度按钮变为白色
        if self.mNightmare then
            if (self.mNodeInfo.StarCount < 6) or not isOpen  then
                btnConFight:getRendererNormal():getSprite():setGray(true)
                btnConFight:getRendererClicked():getSprite():setGray(true)
                countLable:setColor(cc.c3b(0x85,0x85,0x85))
            end
        else
            if self.mNodeInfo.StarCount < self.mNodeInfo.ModelData.starCount or not isOpen then
                btnConFight:getRendererNormal():getSprite():setGray(true)
                btnConFight:getRendererClicked():getSprite():setGray(true)

                countLable:setColor(cc.c3b(0x85,0x85,0x85))
            end
        end
    end

    -- 执行新手引导
    self:executeGuide()
end

--- 初始化各个难度战斗节点的相关数据，便于统一处理
function BattleDropLayer:initCellDataList()
    require("Config.BattleConfig")
    local leftCount = self.mNodeInfo.ModelData.fightNumMax - self.mNodeInfo.FightCount
    leftCount = math.min(10, leftCount)
    if self.mNightmare then
        self.mNodeDataList = {
            [1] = {
                starCount = 1,
                title = "zdjd_16.png",
                text = TR("噩梦"),
                color = cc.c3b(0xf1,0x00,0xff),
                colors = "ff22dd",
                conFightCount = leftCount
            },
        }
    else
        self.mNodeDataList = {
            [1] = {
                starCount = 1,
                title = "zdjd_16.png",
                text = TR("简单"),
                color = cc.c3b(0x66,0xff,0x00),
                colors = "66ff00",
                conFightCount = leftCount
            },
            [2] = {
                starCount = 2,
                title = "zdjd_16.png",
                text = TR("普通"),
                color = cc.c3b(0x00,0xdd,0xff),
                colors = "00ddff",
                conFightCount = leftCount
            },
            [3] = {
                starCount = 3,
                title = "zdjd_16.png",
                text = TR("困难"),
                color = cc.c3b(0xff,0x22,0xdd),
                colors = "ff22dd",
                conFightCount = leftCount
            }
        }
    end
end

function BattleDropLayer:getDropProps()
    require("Config.BattleNodeDropRelation")
    local propsList = {}
    local function find(k)
        for _, v in pairs(propsList) do
            if v.modelID == k then
                return true
            end
        end
        return false
    end
    local dropLookupNodeId = self.mNodeInfo.NodeModelId
    if not self.mNightmare and dropLookupNodeId and dropLookupNodeId >= 9111 then
        local chId = math.floor(dropLookupNodeId / 100)
        local ord = dropLookupNodeId % 100
        dropLookupNodeId = (81 + ((chId - 91) % 10)) * 100 + ord
    end

    for _, value in pairs( self.mNightmare and NightmareNodeDropModel.items or BattleNodeDropRelation.items) do
        if value.nodeModelID == dropLookupNodeId then
            if find(value.modelID) == false then
                value.quality = GetResourceQuality(value.typeID, value.modelID) or 1
                table.insert(propsList, value)
            end
        end
    end

    local dropExp = {
        typeID = ResourcetypeSub.eEXP,
        num = self.mNodeInfo.ModelData.dropExp or (10 * math.max(1, (NetworkResData:getPlayerInfo() and NetworkResData:getPlayerInfo().Lv) or 1)),
        nodeModelID = self.mNodeInfo.NodeModelId,
        quality = 33,
    }
    table.insert(propsList, dropExp)

    local dropHeroExp = {
        typeID = ResourcetypeSub.eHeroExp,
        num = self.mNodeInfo.ModelData.dropHeroExp,
        nodeModelID = self.mNodeInfo.NodeModelId,
        quality = 32,
    }
    table.insert(propsList, dropHeroExp)

    local dropGold = {
        typeID = ResourcetypeSub.eGold,
        num = self.mNodeInfo.ModelData.dropGold,
        nodeModelID = self.mNodeInfo.NodeModelId,
        quality = 31,
    }
    table.insert(propsList, dropGold)

    table.sort(propsList, function(v1,v2) return v1.quality > v2.quality end)

    return propsList
end

function BattleDropLayer:onConFightClick(itemData)
    require("Config.BattleConfig")
    if not self:isSatisfyFight(itemData, true) then
        return
    end
    local resource = AnalysisStrResList(BattleConfig.items[1].conFightUseResource)
    local tokenCount = NetworkResData:getGoodsCountByModelId(resource[1].modelId)
    if  tokenCount >= itemData.conFightCount then
        local params = {
            ChapterModelId = self.mNodeInfo.ModelData.chapterModelID,
            NodeModelId = self.mNodeInfo.ModelData.ID,
            level = self.mNodeInfo.StarCount,
            fightCount = itemData.conFightCount,
            consumeType = USE_GOODS,
        }
        self.mConFightCallback(params)
        self:removeFromParent()
    else
        local consume = BattleConfig.items[1].conFightUseDiamond * (itemData.conFightCount - tokenCount)
        if  self.mNightmare then
            consume = NightmareConfig.items[1].conFightUseDiamond * math.max(0, itemData.conFightCount - tokenCount)
        end
        self.mLayerHint = MessageBoxLayer.new({
            bgImage = "c_43.png",
            content = string.format(TR("剩余冒险连战符{db_50011.png}:%d个是否额外花费%d个%s继续？"), tokenCount, consume, GetResourceName(ResourcetypeSub.eDiamond)),
            title = TR("提示"),
            leftBtnTitle = TR("取消"),
            rightBtnTitle = TR("确定"),
            rightBtnCallback = function()
                self:removeChild(self.mLayerHint)
                self.mLayerHint = nil
                if NetworkResData:getPlayerInfo().Diamond < consume then
                    self:addChild(require("Store.RechargeHintLayer").new())
                    return
                end
                local params = {
                    ChapterModelId = self.mNodeInfo.ModelData.chapterModelID,
                    NodeModelId = self.mNodeInfo.ModelData.ID,
                    level = self.mNodeInfo.StarCount,
                    fightCount = itemData.conFightCount,
                    consumeType = USE_DIAMOND,
                }
                self.mConFightCallback(params)
                self:removeFromParent()
            end,
            leftBtnCallback = function()
                self:removeChild(self.mLayerHint)
                self.mLayerHint = nil
            end
        })
        self:addChild(self.mLayerHint)
    end
end

--- 创建卡牌奖励的列表
function BattleDropLayer:createPropsView()

    print("createPropsView beg")

    local lvBkg = cc.Sprite:create("zdjd_17.png")
    lvBkg:setPosition(385, 205)
    self.mParentLayer:addChild(lvBkg)

    local leftIcon = cc.Sprite:create("c_29.png")
    leftIcon:setPosition(40, 213)
    leftIcon:setRotation(180)
    self.mParentLayer:addChild(leftIcon)

    local rightIcon = cc.Sprite:create("c_29.png")
    rightIcon:setPosition(730, 213)
    self.mParentLayer:addChild(rightIcon)

    self.mDropListView = ccui.ListView:create()
    self.mDropListView:setDirection(ccui.ScrollViewDir.horizontal)
    self.mDropListView:setBounceEnabled(true)
    self.mDropListView:setContentSize(cc.size(662, 120))
    self.mDropListView:setPosition(cc.p(385, 148))
    self.mDropListView:setAnchorPoint(cc.p(0.5, 0))
    self.mParentLayer:addChild(self.mDropListView)

    for i = 1, table.maxn(self.mDropPropsList) do
        local lvItem = ccui.Layout:create()
        lvItem:setContentSize(cc.size(100, 100))
        local props = self.mDropPropsList[i]

        local v = {
            num = props.num,
            isTouch = true,
            modelId = props.modelID,
            resourceTypeSub = props.typeID
        }
        v.cardShowAttrs = {
            CardShowAttr.eBorder,
            CardShowAttr.eName,
        }
        local card = createCardNode(v)
        card:setPosition(50, 57)
        card:setScale(0.85)
        lvItem:addChild(card)

        if props.typeID == ResourcetypeSub.eDiamond then
            local iconImage = "c_166.png"
            if  self.mNodeInfo.StarCount == 1 then
                iconImage = "c_167.png"
            elseif self.mNodeInfo.StarCount == 2 then
                iconImage = "c_168.png"
            end
            local temp = cc.Sprite:create(iconImage)
            temp:setPosition(cc.p(75, 75))
            card:addChild(temp)
        end
        self.mDropListView:addChild(lvItem)
    end
end

function BattleDropLayer:isSatisfyFight(itemData, isConFight)
    local fightCount = 1 -- 默认挑战一次

    -- 当前通过状态
    if itemData.starCount - 1 > self.mNodeInfo.StarCount then

        local strHint = TR("简单")
        if self.mNodeInfo.StarCount + 1 == 2 then
            strHint = TR("普通")
        elseif self.mNodeInfo.StarCount + 1 == 3 then
            strHint = TR("困难")
        end
        ui.showFlashView({parent = self, image = nil,
            text =string.format(TR("请先完成 %s 难度挑战"), strHint)})
        return false
    end

    --- 挑战次数是否足够
    if self.mNodeInfo.FightCount >= self.mNodeInfo.ModelData.fightNumMax then
        require("Config.BattleResetUseRelation")
        local resetUseItem =  BattleResetUseRelation.items[self.mNodeInfo.ResetFightCount + 1]
        if self.mNightmare then
            resetUseItem =  NightmareResetUseRelation.items[self.mNodeInfo.ResetFightCount + 1]
        end
        if not resetUseItem then
            ui.showFlashView({parent = self, image = nil, text = TR("今天的重置次数已达到上限！")})
            return
        end
        local resdata = AnalysisStrResList(resetUseItem.nodeUseResource)
        local resetTokenCount = NetworkResData:getGoodsCountByModelId(resdata[1].modelId)
        local hintStr = string.format(TR("冒险挑战次数不足是否花费%d钻石重置冒险挑战?"),resetUseItem.nodeUseDiamond)
        self.mResetUseDiamond = true
        if (resetTokenCount > 0) and not self.mNightmare then
            self.mResetUseDiamond = false
            hintStr = string.format(TR("冒险挑战次数不足是否花费%d个{db_50013.png}重置冒险挑战?拥有冒险重置符{db_50013.png}:%d"), resdata[1].count, resetTokenCount)
        end
		self.mLayerHint = MessageBoxLayer.new({
            bgImage = "c_43.png",
			content = hintStr,
			title = TR("提示"),
			leftBtnTitle = TR("取消"),
			rightBtnTitle = TR("确定"),
			rightBtnCallback = function()
                self:removeChild(self.mLayerHint)
                self.mLayerHint = nil
                if self.mResetUseDiamond and NetworkResData:getPlayerInfo().Diamond < resetUseItem.nodeUseDiamond then
                    self:addChild(require("Store.RechargeHintLayer").new())
                    return
                end
                self:requestResetFightCount()
			end,
			leftBtnCallback = function()
				self:removeChild(self.mLayerHint)
				self.mLayerHint = nil
			end
		})
		self:addChild(self.mLayerHint)
        return false
    end

    if isConFight then
        fightCount = itemData.conFightCount
        if itemData.starCount > self.mNodeInfo.StarCount then
            ui.showFlashView({parent = self, image = nil, text = string.format("Hãy hoàn thành thử thách %d sao", itemData.starCount)})
            return false
        end
    end

    --- 检查体力是否足够
    if NetworkResData:getPlayerInfo().VIT < self.mVITConsume then
        showStaOrVitNotEnough(ResourcetypeSub.eVIT, function()
            if not tolua.isnull(self) and self.mLabelSpendHp and not tolua.isnull(self.mLabelSpendHp) then
                self.mLabelSpendHp:setString(tostring(NetworkResData:getPlayerInfo().VIT))
            end
            if self.mRefreshVIT then
                self.mRefreshVIT()
            end
        end)
        return false
    end

    local bagSpace = checkBagSpace()
    if not bagSpace or bagSpace == false then
        return false
    end

    return true
end

function BattleDropLayer:setCallback(callback)
    self.mRefreshVIT = callback
end
----------------------------------------------------------------
---网络请求和响应
----------------------------------------------------------------

function BattleDropLayer:requestUseGoods(goodsModel)
    local goods = NetworkResData:getGoodsItemByModelId(goodsModel)
    if not goods or not goods[1] then return end
    LoadingWait:begin(self)
    local param = {goods[1].GoodsModelId, goods[1].Id, 1}
    HttpRequest("Goods", "GoodsUse", param, handler(self, self.responseUseGoods))
end
function BattleDropLayer:responseUseGoods(response)
    LoadingWait:ends()
    if tolua.isnull(self) then return end
    if response and response.Status == 0 then
        ui.showFlashView({parent = self, image = nil, text = TR("使用成功")})
    end
end

function BattleDropLayer:requestResetFightCount()
    LoadingWait:begin(self)
    local isUseDiamond = 2
    if self.mResetUseDiamond then
        isUseDiamond = 3
    end
    HttpRequest(self.mNightmare and "Nightmare" or "Battle", "ResetCount", {self.mNodeInfo.ModelData.chapterModelID, self.mNodeInfo.NodeModelId, isUseDiamond},
        handler(self, self.responseResetFightCount)
    )
end
function BattleDropLayer:responseResetFightCount(response)
    LoadingWait:ends()
    if tolua.isnull(self) then return end
    if response and response.Status == 0 and response.Value then
        self.mNodeInfo.FightCount = response.Value.FightCount
        self.mNodeInfo.FightTime = response.Value.FightTime
        self.mNodeInfo.Flag = response.Value.Flag
        self.mNodeInfo.ResetFightCount = response.Value.ResetFightCount
        self.mNodeInfo.ResetFightTime = response.Value.ResetFightTime
        self.mBattleDataCache:udpateNodeInfo(response.Value)
        local text = string.format("%d/%d", self.mNodeInfo.ModelData.fightNumMax - self.mNodeInfo.FightCount, self.mNodeInfo.ModelData.fightNumMax)
        self.mLabelChallengeCount:setString(text)

        --需要重置下扫荡按钮上面的数字
        local count = self.mNodeInfo.ModelData.fightNumMax - self.mNodeInfo.FightCount
        count = count > 10 and 10 or count
        self.mCountLable:setString(count .. TR("次"))

        for i = 1, table.maxn(self.mNodeDataList) do
            local tempData = self.mNodeDataList[i]
            local leftCount = self.mNodeInfo.ModelData.fightNumMax - response.Value.FightCount
            leftCount = math.min(10, leftCount)
            tempData.conFightCount = leftCount
        end
        if self.mCbUpdateFightCount then
            self.mCbUpdateFightCount(response.Value.NodeModelId, response.Value.FightCount, response.Value.ResetFightCount)
        end
    end
end

--- =============================== 新手引导相关逻辑 ============================
function BattleDropLayer:createGuideLayer(parent, eventId)
    print("BattleDropLayer:createGuideLayer(parent, eventId)", eventId)
    if self.mGuideLayer then
        self.mGuideLayer:removeFromParent()
        self.mGuideLayer = nil
    end

    self.mGuideLayer = require("Guide.GuideLayer").new({
        eventID = eventId,
        getCrystalRectCb = handler(self, self.getGuideCrystalRect),
        getClickRectCb = handler(self, self.getClickRect),
        nextStepCb = handler(self, self.nextStep),
    })
    self.mGuideLayer:setPosition(cc.p(0, 0))
    parent:addChild(self.mGuideLayer)
end

--- 执行该页面当前的引导步骤
function BattleDropLayer:executeGuide()
    local otherGuideId = GuideMng:getOtherGuideId()  -- 需要进行的非主引导
    if otherGuideId then
        local eventId = GuideMng:getGuideEventID(otherGuideId)
        -- if eventId == 273 then -- 箭头指向挂机按钮
        --     self:createGuideLayer(self, eventId)
        --     return
        -- end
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
function BattleDropLayer:getGuideCrystalRect(eventId)
    if eventId == 273 then -- 箭头指向挂机按钮
        return getControlWorldSpaceRect(self.mBtnAutoFight)
    end

    return cc.rect(0, 0, 0, 0)
end

--- 获取引导的点击区域
--[[
-- 参数：
    eventId：事件ID
 ]]
function BattleDropLayer:getClickRect(eventId)
    print("BattleDropLayer:getClickRect:", eventId)
    if eventId == 273 then -- 箭头指向挂机按钮
        return getControlWorldSpaceRect(self.mBtnAutoFight)
    end

    return cc.rect(0, 0, 0, 0)
end

--- 执行下一步引导
--[[
-- 参数：
    eventId：事件ID
 ]]
function BattleDropLayer:nextStep(eventId)
    local otherGuideId = GuideMng:getOtherGuideId()  -- 需要进行的非主引导
    if otherGuideId then
        local eventId = GuideMng:getGuideEventID(otherGuideId)
        if eventId == 273 then -- 箭头指向挂机按钮
            GuideMng:addGuideOrdinal(otherGuideId)
            self:executeGuide()
        end
    else
        GuideMng:addGuideOrdinal(GuideMng.mainGuideId)
        self:executeGuide()
    end
end

return BattleDropLayer
