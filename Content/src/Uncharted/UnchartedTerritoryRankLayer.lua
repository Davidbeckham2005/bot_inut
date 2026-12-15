--[[
    文件名：UnchartedTerritoryRankLayer.lua
    描述： 秘境领地排行榜
    创建人：yejiyun
    创建时间：2017.8.21
-- ]]

local UnchartedTerritoryRankLayer = class("UnchartedTerritoryRankLayer", function(params)
    local layer = require("Common.ModalColorLayer").new({
        bgImage = "c_36.png",     
        closeBtnImage = "c_15.png",
        title = TR("领主排行榜"),
        returnAction = function()
            if params and params.returnCallback then
                params.returnCallback(layer)
            else
                layer:removeFromParent()
            end
        end
    })
    return layer
end)

function UnchartedTerritoryRankLayer:ctor(params)
    self.mMapId = params and params.mapId or 1
    self:createUI()
    self:requestInfo()
end

--创建UI
function UnchartedTerritoryRankLayer:createUI()
    --光环图
    local circleSprite = ui.newSprite("ldzd_15.png")
    circleSprite:setPosition(340, 270)
    self.mBgSprite:addChild(circleSprite)

    --小人图
    local babySprite = ui.newSprite("ldzd_21.png")
    babySprite:setPosition(320, 300)
    self.mBgSprite:addChild(babySprite)

    --排行列表
    self:createRankListView()

    --暂无人员上榜提示
    self.mEmptyHintSprite =  ui.createLabelWithBg{
        bgFilename = "c_136.png",
        labelStr = TR("暂无人员上榜"),
        fontSize = 32,
        fontName = _FONT_DEFAULT,
        needOutLine = true,
        offsetY = -30,
        offset = 300,
    }
    self.mEmptyHintSprite:setPosition(cc.p(self.mBgSize.width / 2 + 230, self.mBgSize.height / 2))
    self.mEmptyHintSprite:setScale(0.7)
    self.mEmptyHintSprite:setVisible(false)
    self.mBgSprite:addChild(self.mEmptyHintSprite)
end

--创建排行列表
function UnchartedTerritoryRankLayer:createRankListView()
    local viewSize = cc.size(500, 475)
    local itemSize = cc.size(viewSize.width, 160)
    --排行列表
    self.mRankListView = ui.newListView({
        direction = "vertical",
        viewSize = viewSize,
        itemSize = itemSize,
        dataset = {},
        cellHandler = handler(self, self.createRankListViewItem),
    })
    self.mRankListView:setAnchorPoint(cc.p(0, 1))
    self.mRankListView:setPosition(560, 520)
    self.mRankListView:setChildrenActionType(ui.LISTVIEW_ACTION_NONE)
    self.mBgSprite:addChild(self.mRankListView)
end

--创建排行列表条目
function UnchartedTerritoryRankLayer:createRankListViewItem(parent, index, model)
    local parentSize = parent:getContentSize()
    
    --领主字图
    local masterWordSprite = ui.newSprite("ldzd_16.png")
    masterWordSprite:setAnchorPoint(cc.p(0, 0.5))
    masterWordSprite:setPosition(0, parentSize.height /2 )
    parent:addChild(masterWordSprite)

    --领主信息背景图
    local masterInfoBgSprite = ui.newScale9Sprite("gh_7.png")
    masterInfoBgSprite:setAnchorPoint(cc.p(0, 0.5))
    masterInfoBgSprite:setContentSize(cc.size(420, 150))
    masterInfoBgSprite:setPosition(60, parentSize.height / 2)
    parent:addChild(masterInfoBgSprite)

    --领主头像
    local masterHeadCard = createCardNode({
        resourceTypeSub = ResourcetypeSub.eHero,
        modelId = model.HeadImageId,
        cardShowAttrs = {CardShowAttr.eBorder},
        isTouch = false
    })
    masterHeadCard:setPosition(120, parentSize.height / 2)
    parent:addChild(masterHeadCard)

    --参考字体大小
    local referenceFontSize = 22
    --参考坐标X
    local referencePosX = 180

    --领主名字标签
    local masterNameLabel = ui.newLabel({
        text = model.PlayerName,
        size = referenceFontSize,
        x = referencePosX,
        y = 120,
        color = GetColorByQuality(HeroModel.items[model.HeadImageId].quality, 1),
        needOutLine = true,
    })
    masterNameLabel:setAnchorPoint(cc.p(0, 0.5))
    parent:addChild(masterNameLabel)

    --领主服务器名称
    local masterServerNameLabel = ui.newLabel({
        text = model.Zone,
        size = referenceFontSize,
        x = 320,
        y = 120,
        needOutLine = true,
    })
    masterServerNameLabel:setAnchorPoint(cc.p(0, 0.5))
    parent:addChild(masterServerNameLabel)

    --值组
    local valueGroup = {
        {name = TR("战力:"), value = model.PlayerFAP, posY = 80}, 
        {name = TR("威望:"), value = model.PlayerPrestige, posY = 40},
    }

    for i, valueItem in ipairs(valueGroup) do
        --名称标签
        local nameLabel = ui.newLabel({
            text = valueItem.name,
            size = referenceFontSize,
            x = referencePosX,
            y = valueItem.posY,
            needOutLine = true,
        })
        nameLabel:setAnchorPoint(cc.p(0, 0.5))
        parent:addChild(nameLabel)

        --值背景图
        local valueBgSize = cc.size(130, 30)
        local valueBgSprite = ui.newScale9Sprite("dz_4.png")
        valueBgSprite:setAnchorPoint(cc.p(0, 0.5))
        valueBgSprite:setContentSize(valueBgSize)
        valueBgSprite:setPosition(250, valueItem.posY)
        parent:addChild(valueBgSprite)
        
        --值标签
        local valueLabel = ui.newLabel({
            text = string.format("%s", NumberToBigUnit(valueItem.value)),
            size = 24,
            x = valueBgSize.width / 2,
            y = valueBgSize.height / 2,
            needOutLine = true,
            align = ui.TEXT_ALIGN_CENTER,
        })
        valueBgSprite:addChild(valueLabel)
    end
end

--加载服务器信息
function UnchartedTerritoryRankLayer:loadServerData(serverData)
    self.mRankInfo = serverData.TerritoryRank
end

--刷新界面
function UnchartedTerritoryRankLayer:refreshLayer()
    if #self.mRankInfo > 0 then 
        self.mEmptyHintSprite:setVisible(false)
        self.mRankListView:reloadData(self.mRankInfo)
    else
        self.mEmptyHintSprite:setVisible(true)
    end
end

--请求信息
function UnchartedTerritoryRankLayer:requestInfo()
    LoadingWait:begin(self)
    HttpRequest("Uncharted", "GetLayerTerritoryRank", {self.mMapId}, function(result)
        LoadingWait:ends()
        if result and result.Status == 0 then
            self:loadServerData(result.Value)
            self:refreshLayer()
        end
    end) 
end

return UnchartedTerritoryRankLayer