--[[
    文件名：SeniorSweepLayer.lua
	描述：高级扫荡界面
	创建人：xiaoxiang
	创建时间：2015.11.17
-- ]]

local BattleDataCache
local MessageBoxLayer = require("Common.MessageBoxLayer")

local LastSelected

local USE_GOODS = 2
local USE_DIAMOND = 3

local SeniorSweepLayer = class("SeniorSweepLayer", function()
    return require("Common.ModalColorLayer").new({
        bgImage = "c_37.png",
        title = TR(""),
        useBgAsParent = true,
    })
end)

function SeniorSweepLayer:ctor(cbConFight,battleLayer,isNightmare)
     -- 获取与上阵人物有羁绊的人物列表, 资质为橙将以上
    self.mInFormationPrHeroList = NetworkResData:getInFormationPrHeroModel(13)
    self.mIsNightmare = isNightmare
     if isNightmare then
         self.mBattleDataCache = require("Adventure.NightmareDataCache")
     else
         self.mBattleDataCache = require("Adventure.BattleDataCache")
     end
     BattleDataCache = self.mBattleDataCache
 
    --创建界面的背景图
    local bg = cc.Sprite:create("zy_42.jpg")
    bg:setPosition(self.mBgSize.width * 0.49,self.mBgSize.height * 0.48)
    self.mBgSprite:addChild(bg)

    self.mConFightCallback = cbConFight

    self.battleLayer = battleLayer

    self:initUI()
end

--初始化界面
function SeniorSweepLayer:initUI()
	--创建碎片的listview
	local lvSize = cc.size(460, 535)
    self.mFrageListView = ccui.ListView:create()
    self.mFrageListView:setBounceEnabled(true)
    self.mFrageListView:setContentSize(lvSize)
    self.mFrageListView:setPosition(cc.p(70, 38))
    self.mBgSprite:addChild(self.mFrageListView)

    --获取战役信息
    self:requestAllNodeList(function()
        self:refreshFragmentData()
    end)
end

function SeniorSweepLayer:refreshFragmentData()
    if self.mFrageListView then
        self.mFrageListView:removeAllChildren()
    end

    local lvSize = cc.size(460, 530)
    self.mFragmentList = self:getFragmentList(13)
  
    --点击的上一个
    local selectedCardNode

    local terminate = false
    for i = 1, table.maxn(self.mFragmentList) do
        local lvItem = ccui.Layout:create()
        lvItem:setContentSize(cc.size(lvSize.width, 530/4 + 10))
        for k = 1, 4 do 
            local index = 4 * (i - 1) + k
            if index > table.maxn(self.mFragmentList) then
                terminate = true
                break
            end
            local info = self.mFragmentList[index]
            
            local headerNode
            headerNode = createCardNode({
            	resourceTypeSub = info.typeID,
                modelId = info.ID,
                cardShowAttrs = {CardShowAttr.eName, CardShowAttr.eBorder,CardShowAttr.eNum,CardShowAttr.eBattle,CardShowAttr.eSynthetic},
                isTouch = true,
                num = info.count,
                callFunc = function()
                    if selectedCardNode == headerNode then
                        return
                    end
                    headerNode:setSelectedImg()
                    if selectedCardNode then
                        selectedCardNode.mShowAttrControl[CardShowAttr.eSelected].sprite:setVisible(false)
                    end
                    selectedCardNode = headerNode

                    --创建碎片掉落的boss信息
                    self.mFragment = info
                    self:refreshDropView(self.mFragment)

                    LastSelected = index
            	end
            })

            self.mFragmentList[index].node = headerNode
            headerNode:setPosition(cc.p(60 + (k - 1) * 115, 80))
            lvItem:addChild(headerNode)

            if self.mInFormationPrHeroList[info.outputModelID] then
                local tempSprite = cc.Sprite:create("smsd_7.png")
                tempSprite:setPosition(cc.p(75, 80))
                headerNode:addChild(tempSprite, 20)
            end

            --需要显示碎片的总数
            headerNode.mShowAttrControl[CardShowAttr.eNum].label:setString(info.count .. "/" .. GoodsModel.items[info.ID].maxNum)

            --默认选中第一个
            if (LastSelected and LastSelected == index) or (k == 1 and i == 1) then
                headerNode:setSelectedImg()
                if selectedCardNode then
                    selectedCardNode.mShowAttrControl[CardShowAttr.eSelected].sprite:setVisible(false)
                end
                selectedCardNode = headerNode

                --创建碎片掉落的boss信息
                self.mFragment = info
                self:refreshDropView(self.mFragment)
            end
        end
        self.mFrageListView:pushBackCustomItem(lvItem)
        if terminate then 
            break
        end
    end

    --if LastSelected then
    --    local parent = self.mFragmentList[LastSelected].node:getParent()
    --    if not tolua.isnull(parent) then
    --        local x,y = parent:getPosition()
    --        if y < 0 then
    --            local offsetY = math.abs(y) --+ parent:getContentSize().height
    --            local innerContainer = self.mFrageListView:getInnerContainer()
    --            local _,_y = innerContainer:getPosition()
    --            innerContainer:setPositionY(_y + offsetY)
    --        end
    --    end
    --end
end

-- 根据指定品质获取碎片列表
function SeniorSweepLayer:getFragmentList(quality)

    local function isFragmentNodePass(dropList)
        for _, v in pairs(dropList) do 
            local nodeModel = self.mIsNightmare and NightmareNodeModel.items[v.nodeModelID] or BattleNodeModel.items[v.nodeModelID]
            if nodeModel then
                local nodeData = self:findNodeData(nodeModel)
                if nodeData and nodeData.Flag > 0 then
                    return true
                end
            end
        end
        return false
    end
    local list = {}
	for _, v in pairs(GoodsModel.items) do
		if v.typeID == ResourcetypeSub.eHeroDebris and v.quality >= quality then
			v.count = NetworkResData:getGoodsCountByModelId(v.ID)
			local dropList = self:getDropNodeList(v)
			if table.maxn(dropList) > 0 then
				v.bright = false
                v.nodeList = dropList
                v.priority = 1 * v.count -- 设置排序的优先级
                if isFragmentNodePass(dropList) then
                    v.bright = true
                    v.priority = 2 * v.count 
                end
                list[#list + 1] = v
			end
		end
    end
    table.sort(list, function(a, b) return a.priority > b.priority end)
    return list
end

function SeniorSweepLayer:getDropNodeList(fragment)
	-- 碎片掉落的节点列表
	local list = {}
	for _, v in pairs(self.mIsNightmare and NightmareNodeDropModel.items or BattleNodeDropRelation.items) do
		if v.typeID == fragment.typeID and v.modelID == fragment.ID then 
            list[#list + 1] = v
		end
	end
	return list
end

function SeniorSweepLayer:findNodeData(nodeModel)
    if not nodeModel then return nil end
 	local ret, nodeDataList = self.mBattleDataCache:readBattleNodes(nodeModel.chapterModelID)
 	if nodeDataList then 
		for i = 1, table.maxn(nodeDataList) do 
			if nodeDataList[i].NodeModelId == nodeModel.ID then 
				return nodeDataList[i]
			end
		end
	end
end

function SeniorSweepLayer:refreshDropView(fragment)
    if self.mDropNodeLv then 
        self.mDropNodeLv:removeFromParent()
    end

    local lvSize = cc.size(500, 493)
    self.mDropNodeLv = ccui.ListView:create()
    self.mDropNodeLv:setBounceEnabled(true)
    self.mDropNodeLv:setContentSize(lvSize)
    self.mDropNodeLv:setPosition(cc.p(550, 60))
    self.mBgSprite:addChild(self.mDropNodeLv)

    for i = 1, table.maxn(fragment.nodeList) do 
        local nodeId =  fragment.nodeList[i].nodeModelID
        local nodeModel = self.mIsNightmare and NightmareNodeModel.items[nodeId] or BattleNodeModel.items[nodeId]
        local nodeData = self:findNodeData(nodeModel)
        local fightCount = nodeData and nodeData.FightCount or 0

        local lvItem = ccui.Layout:create()
        lvItem:setContentSize(cc.size(600, 120))
       
        local cell = cc.Sprite:create("c_19.png")
        cell:setPosition(cc.p(250, 0))
        cell:setScale(0.7)
        lvItem:addChild(cell)

        local header = createCardNode({
            resourceTypeSub = fragment.typeID,
            modelId = fragment.ID,
            isTouch = true,
        })
        header:setPosition(cc.p(60,60))
        lvItem:addChild(header)

        local lblFightCount = ui.newLabel({
            text = TR("挑战次数:") .. nodeModel.fightNumMax - fightCount .. "/" .. nodeModel.fightNumMax,
            size = 20,
            font = _FONT_PANGWA,
            needOutLine = true,
        })
        lblFightCount:setAnchorPoint(cc.p(0, 0.5))
        lblFightCount:setPosition(cc.p(120, 55))
        lvItem:addChild(lblFightCount)

        local lblDropTitle = ui.newLabel({
            text = TR("掉落:"),
            size = 20,
            font = _FONT_PANGWA,
            needOutLine = true,
        })
        lblDropTitle:setAnchorPoint(cc.p(0, 0.5))
        lblDropTitle:setPosition(cc.p(120, 20))
        lvItem:addChild(lblDropTitle)

        --金币掉落
        local gameCoinReward,gameCoinRewardLabel = cc.Sprite:create(GetPlayerAttrImage(ResourcetypeSub.eGold)),
        ui.newLabel({
                text = nodeModel.dropGold,
                font = _FONT_PANGWA,
                needOutLine = true,
                size = 24,
            })
        gameCoinReward:addChild(gameCoinRewardLabel)
        gameCoinRewardLabel:setAnchorPoint(cc.p(0,0.5))
        gameCoinRewardLabel:setPositionX(gameCoinReward:getContentSize().width)
        gameCoinRewardLabel:setPositionY(gameCoinReward:getContentSize().height * 0.5)
        gameCoinReward:setPosition(cc.p(180, 20))
        gameCoinReward:setScale(0.7)
        gameCoinReward:setAnchorPoint(cc.p(0,0.5))
        lvItem:addChild(gameCoinReward)

        --经验掉落
        local expReward = ui.createLabelWithBg({
                    bgFilename = GetPlayerAttrImage(ResourcetypeSub.eEXP),
                    labelStr = nodeModel.dropHeroExp,
                    fontSize = 24,
                    fontName = _FONT_PANGWA,
                    alignType = ui.TEXT_ALIGN_LEFT,
                    offsetRate = 1,
                    needOutLine = true,
                })
        expReward:setPosition(cc.p(160 + gameCoinReward:getContentSize().width + gameCoinRewardLabel:getContentSize().width, 20))
        expReward:setScale(0.7)
        expReward:setAnchorPoint(cc.p(0,0.5))
        lvItem:addChild(expReward)
        
        if self.mIsNightmare and  NightmareChapterModel.items[nodeModel.chapterModelID] or BattleChapterModel.items[nodeModel.chapterModelID] then
            --根据nodeModel.pic = "节点图片", 是boss的ID字符串  可以找到boss的名字
            local bossName = HeroModel.items[tonumber(nodeModel.pic)].name
            local lblNodeName = ui.newLabel({
                text = TR("第") .. nodeModel.chapterModelID - 10 .. TR("章 妖王: ") .. bossName,
                size = 20,
                font = _FONT_PANGWA,
                color = cc.c3b(245, 197, 53),
                needOutLine = true,
            })
            lblNodeName:setAnchorPoint(cc.p(0, 0.5))
            lblNodeName:setPosition(cc.p(120, 90))
            lvItem:addChild(lblNodeName)
        end

        local btnStr = TR("扫荡")
        if nodeModel.fightNumMax - fightCount == 0 then 
            btnStr = TR("重置")
        end
        dump(nodeModel.fightNumMax)
        dump(fightCount)
        local btnImgFile = "c_8.png"
        if not nodeData or (nodeData and nodeData.StarCount) < (self.mIsNightmare and 6 or nodeModel.starCount) then
             btnImgFile = "c_183.png"
        end
        local btnSwepp = ui.newButton({
            normalImage = btnImgFile,
            position = cc.p(410, 45),
            text = btnStr,
            clickAction = function()
                local isOpen, retInfo = NetworkResData:modulePlayerIsOpen(ModuleSub.eBattleForTen)
                if not isOpen then 
                     ui.showFlashView({text = retInfo.openMessage})
                     return
                end
                if nodeData and nodeData.StarCount >= (self.mIsNightmare and 6 or nodeModel.starCount) then
                    self:sweepFight(nodeModel, nodeData)
                else
                    if self.mIsNightmare then
                        ui.showFlashView({text = TR("需要6星通关后才能扫荡")})
                    else
                        ui.showFlashView({text = TR("完成所有关卡难度后才能扫荡")})
                    end
                end
            end
        })
        btnSwepp:setScale(0.9)
        lvItem:addChild(btnSwepp)
        self.mDropNodeLv:pushBackCustomItem(lvItem)
    end
    
end

function SeniorSweepLayer:sweepFight(nodeModel, nodeData)
    
    --构造数据
    nodeData.ModelData = nodeModel
    self.mNodeInfo = nodeData
    self.mPlayerInfo = NetworkResData:getPlayerInfo()
    self.mVITConsume = VitConfig.items[1].perUseNum
    ----

    local leftCount = self.mNodeInfo.ModelData.fightNumMax - self.mNodeInfo.FightCount
    leftCount = math.min(10, leftCount)
    if self.mIsNightmare then
        self.mNodeDataList = {
            [1] = {
                starCount = 1,
                title = "zdjd_16.png",
                text = TR("噩梦"),
                color = cc.c3b(0x66,0x22,0x00),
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


    local starCount = 1
    if self.mNodeInfo.StarCount > 0 and not self.mIsNightmare then
        starCount = self.mNodeInfo.StarCount
    end
    local itemData = self.mNodeDataList[starCount]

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
            callback = function()
                self:refreshFragmentData()
                self:refreshDropView(self.mFragment)
            end
        }
        self.mConFightCallback(params)
    else
        local consume = BattleConfig.items[1].conFightUseDiamond * (itemData.conFightCount - tokenCount)
        if  self.mIsNightmare then
            consume = NightmareConfig.items[1].conFightUseDiamond * itemData.conFightCount - tokenCount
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
                --构造数据
                self.battleLayer.mSelectFightNode = clone(self.mNodeInfo)
                self.battleLayer.mChapter = BattleDataCache:readChapter(self.mNodeInfo.ModelData.chapterModelID)
                --构造数据
                local params = {
                    ChapterModelId = self.mNodeInfo.ModelData.chapterModelID,
                    NodeModelId = self.mNodeInfo.ModelData.ID,
                    level = self.mNodeInfo.StarCount,
                    fightCount = itemData.conFightCount,
                    consumeType = USE_DIAMOND,
                    callback = function()
                        self:refreshFragmentData()
                        self:refreshDropView(self.mFragment)
                    end
                }
                self.mConFightCallback(params)
            end,
            leftBtnCallback = function()
                self:removeChild(self.mLayerHint)
                self.mLayerHint = nil
            end
        })
        self:addChild(self.mLayerHint)
    end


end


--从服务器获取所有的章节信息
function SeniorSweepLayer:requestAllNodeList( onEnd,flag )

    local index = {}
    local chapterList = self.mBattleDataCache:readChapterList() or {}
    for i = 1, table.maxn(chapterList) do
        local chapter = chapterList[i]
        if chapter then
            local temp,nodelist = self.mBattleDataCache:readBattleNodes(chapter.ChapterModelId)
            --该章节没有节点信息
            if not nodelist then
               table.insert(index,chapter.ChapterModelId)
            end
        end  
    end

    --获取需要获取章节节点的信息
    if #index > 0 then
        LoadingWait:begin(self.parent)
        HttpRequest(self.mIsNightmare and "Nightmare" or "Battle","AllChapterInfo", {index}, function( response )
            LoadingWait:ends()
            if tolua.isnull(self) then return end
            if response and response.Status == 0 and response.Value then
                --写入数据
                for k,v in pairs(response.Value) do
                    self.mBattleDataCache:writeBattleNodes(v.ChapterModelId, v.NodeList)
                end

                if onEnd then
                    onEnd()
                end
            else
                --网络错误直接关闭界面
                self:removeFromParent()
            end        
        end)
    else
        if onEnd then
            onEnd()
        end
    end
end

function SeniorSweepLayer:isSatisfyFight(itemData, isConFight)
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
        if self.mIsNightmare then
            resetUseItem = NightmareResetUseRelation.items[self.mNodeInfo.ResetFightCount + 1]
        end
        if not resetUseItem then
            ui.showFlashView({parent = self, image = nil, text = TR("今天的重置次数已达到上限！")})
            return
        end
        local resdata = AnalysisStrResList(resetUseItem.nodeUseResource)
        local resetTokenCount = NetworkResData:getGoodsCountByModelId(resdata[1].modelId)
        local hintStr = string.format(TR("冒险挑战次数不足是否花费%d钻石重置冒险挑战?"),resetUseItem.nodeUseDiamond)
        self.mResetUseDiamond = true
        if (resetTokenCount > 0) and not self.mIsNightmare then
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
                self:requestResetFightCount(self.mNodeInfo.ModelData)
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
    if NetworkResData:getPlayerInfo().VIT < (self.mVITConsume or 5) then
        showStaOrVitNotEnough(ResourcetypeSub.eVIT, function()
            --self.mLabelSpendHp:setString(tostring(NetworkResData:getPlayerInfo().VIT))
            --if self.mRefreshVIT then
                --self.mRefreshVIT()
            --end
        end)
        return false
    end

    local bagSpace = checkBagSpace()
    if not bagSpace or bagSpace == false then
        return false
    end

    return true
end

function  SeniorSweepLayer:requestResetFightCount(nodeModel)
    local consumeType = 2
    if self.mResetUseDiamond then
        consumeType = 3
    end
    HttpRequest(self.mIsNightmare and "Nightmare" or "Battle", "ResetCount",
        {nodeModel.chapterModelID, nodeModel.ID, consumeType},
        function(response)
            if tolua.isnull(self) then return end
            if response and response.Status == 0 and response.Value then
                self.mBattleDataCache:udpateNodeInfo(response.Value)
                self:refreshDropView(self.mFragment)
            end
        end
    )
end

return  SeniorSweepLayer

