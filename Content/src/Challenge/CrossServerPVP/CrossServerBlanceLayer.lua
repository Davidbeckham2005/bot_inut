--[[
    文件名：CrossServerBlanceLayer.lua
    描述：跨服战结算页面
    创建人：黄涛
    创建时间：2016.03.22
-- ]]

local CrossServerBlanceLayer = class("CrossServerBlanceLayer", function(pragrams)
    return CCLayerExtend.extend(require("Common.ModalColorLayer").new({
        bgImage = pragrams and not pragrams.isUp and "zdjs_5.png" or "zdjs_6.png",
        closeBtnImage = ""
    }))
end)
--[[
--BaseGetGameResourceList:掉落
--level :等级
-- ]]
local function normalizeDanLevel(rawDan)
    local d = tonumber(rawDan) or 1
    if d == 100 then d = 8
    elseif d > 20 then d = d - 20 end
    if d < 1 then d = 1 end
    if d > 8 then d = 8 end
    if not (PvpinterLvRelation and PvpinterLvRelation.items and PvpinterLvRelation.items[d]) then d = 1 end
    return d
end

function CrossServerBlanceLayer:ctor(pragrams)
    self.mBaseGetGameResourceList = pragrams and pragrams.baseGetGameResourceList or {}
    self.mLevel                   = normalizeDanLevel(pragrams and pragrams.level or 1)
    self.mUp                      = pragrams and pragrams.isUp or false

    self.mLevelImage = {
        [1] = "kfpw_1.png",
        [2] = "kfpw_2.png",
        [3] = "kfpw_3.png",
        [4] = "kfpw_4.png",
        [5] = "kfpw_5.png",
        [6] = "kfpw_6.png",
        [7] = "kfpw_7.png",
        [8] = "kfpw_8.png",
    }

    self.mBgsize = display.sizeInPixels
    
    if self.mUp then
        self:createLoseUi()
    else
        self:createWinUi()
        self:createListView()
    end
end


function CrossServerBlanceLayer:createWinUi()
    --local effect = ui.newEffect({
    --    parent           = self,
    --    effectName       = "effect_ui_zhandoushengli",
    --    animation        = "xunzhuan",
    --    position         = cc.p(self.mBgsize.width * 0.5 , self.mBgsize.height * 0.67),
    --    loop             = true,
    --    startListener    = function()
    --    end,
    --    completeListener = function()
    --    end,
    --    endRelease       = true,
    --})

    --创建图片
    local levelSprite = cc.Sprite:create(self.mLevelImage[self.mLevel])
    levelSprite:setAnchorPoint(cc.p(0.5,0.5))
    self:addChild(levelSprite)
    levelSprite:setPosition(cc.p(self.mBgsize.width * 0.5 , self.mBgsize.height * 0.67))
    levelSprite:setScale(0.7)

    --标题
    local successSp = cc.Sprite:create("kfpw_24.png")
    successSp:setPosition(cc.p(self.mBgsize.width * 0.5 , self.mBgsize.height * 0.9))
    self:addChild(successSp)

    local lvItem = PvpinterLvRelation.items[self.mLevel] or PvpinterLvRelation.items[1]
    local tipsStr = string.format(TR("恭喜晋级%s阶段"), lvItem and lvItem.name or "")
    if next(self.mBaseGetGameResourceList) then
        tipsStr = tipsStr .. TR("获得以下奖励")
    end

    --提示语
    local tishi = ui.newLabel({
        text        = tipsStr,
        align       = ui.TEXT_ALIGN_CENTER,
        valign      = ui.TEXT_VALIGN_CENTER,
        size        = 24,
        needOutLine = true,
        dimensions  = cc.size(300, 0),
    })
    tishi:setPosition(cc.p(self.mBgsize.width * 0.5 , self.mBgsize.height * 0.42))
    self:addChild(tishi)
    
    --确定按钮
    local button = ui.newButton(
        {
            normalImage =  "c_7.png",
            text        = TR("确定"),
            position    = (cc.p(self.mBgsize.width * 0.5, 60)),
            clickAction = function(button)
                self:removeFromParent()
            end,
        }
    )
    self:addChild(button)

    -- 没有奖励的时候要重新设置下坐标
    if not next(self.mBaseGetGameResourceList) then
        --effect:setPositionY(self.mBgsize.height * 0.5)
        levelSprite:setPositionY(self.mBgsize.height * 0.5)
        successSp:setPositionY(self.mBgsize.height * 0.8)
        tishi:setPositionY(self.mBgsize.height * 0.25)
        button:setPositionY(100)
    end
end

function CrossServerBlanceLayer:createLoseUi()
    --创建图片
    local levelSprite = cc.Sprite:create(self.mLevelImage[self.mLevel])
    levelSprite:setAnchorPoint(cc.p(0.5,0.5))
    self:addChild(levelSprite)
    levelSprite:setPosition(cc.p(self.mBgsize.width * 0.5 , self.mBgsize.height * 0.55))
    levelSprite:setScale(0.8)

    --标题
    local successSp = cc.Sprite:create("kfpw_25.png")
    successSp:setPosition(cc.p(self.mBgsize.width * 0.5 , self.mBgsize.height * 0.82))
    self:addChild(successSp)

    --提示语
    local lvItem = PvpinterLvRelation.items[self.mLevel] or PvpinterLvRelation.items[1]
    local tishi = ui.newLabel({
        text        = string.format(TR("很遗憾，你的段位掉到了%s，请再接再厉吧"), lvItem and lvItem.name or ""),
        align       = ui.TEXT_ALIGN_CENTER,
        valign      = ui.TEXT_VALIGN_CENTER,
        size        = 24,
        dimensions  = cc.size(400, 0),
        font        = _FONT_PANGWA,
    })
    tishi:setPosition(cc.p(self.mBgsize.width * 0.5 , self.mBgsize.height * 0.25))
    self:addChild(tishi)

    --确定按钮
    local button = ui.newButton(
        {
            normalImage =  "c_7.png",
            text        = TR("确定"),
            position    = (cc.p(self.mBgsize.width * 0.5, 80)),
            clickAction = function(button)
                self:removeFromParent()
            end,
        }
    )
    self:addChild(button)
end

function CrossServerBlanceLayer:createListView()
    local tempListView = ccui.ListView:create()
    tempListView:setContentSize(cc.size(580, 150))
    tempListView:setDirection(ccui.ScrollViewDir.horizontal)
    tempListView:setTouchEnabled(true)
    tempListView:setBounceEnabled(true)

    local goodCardInforlist = self:convertData(self.mBaseGetGameResourceList)
    for index, item in pairs(goodCardInforlist) do

        local cellSize = cc.size(120, 150)
        local cell = ccui.Layout:create()
        cell:setContentSize(cellSize)

        local tempCard = createCardNode(goodCardInforlist[index])
        local tempSize = tempCard:getContentSize()
        tempCard:setPosition(cc.p(tempSize.width / 2, 75))
        cell:addChild(tempCard)

        tempListView:pushBackCustomItem(cell)
    end

    local actuallySize = cc.size(math.min(580, 120 * table.nums(goodCardInforlist)),150)
    tempListView:setAnchorPoint(cc.p(0,0.5))
    tempListView:setPosition(cc.p((self.mBgsize.width - actuallySize.width) / 2,self.mBgsize.height * 0.28))
    self:addChild(tempListView)
end

function CrossServerBlanceLayer:convertData(baseGetResource)
    --玩家属性
    local attList = {}
    --道具
    local goodList = {}
    --碎片
    local debrisList = {}

    local goodCardInforlist = {}

    for i , v1 in pairs(baseGetResource) do
        --基础属性的显示
        if v1.PlayerAttr then
            for j, v2 in pairs(v1.PlayerAttr) do
                if not attList[v2.ResourceTypeSub] then
                    attList[v2.ResourceTypeSub] = v2.Num
                else
                    attList[v2.ResourceTypeSub] = attList[v2.ResourceTypeSub] + v2.Num
                end
            end
        end
        --获得的武将
        if v1.Hero then
            for j, v2 in pairs(v1.Hero) do
                local tempData = {}
                tempData.resourceTypeSub = ResourcetypeSub.eHero
                tempData.instanceData = v2
                tempData.cardShowAttrs = {CardShowAttr.eBorder, CardShowAttr.eName}
                tempData.isTouch = true
                table.insert(goodCardInforlist, tempData)
            end
        end
        --获得装备
        if v1.Equip then
            for j, v2 in pairs(v1.Equip) do
                local tempData = {}
                tempData.resourceTypeSub = ResourcetypeSub.eWeapon
                tempData.instanceData = v2
                tempData.isTouch = true
                tempData.cardShowAttrs = {CardShowAttr.eBorder, CardShowAttr.eName}
                table.insert(goodCardInforlist, tempData)
            end
        end
        --获得宝物
        if v1.Treasure then
            for j, v2 in pairs(v1.Treasure) do
                local tempData = {}
                tempData.resourceTypeSub = ResourcetypeSub.eBook
                tempData.instanceData = v2
                tempData.cardShowAttrs = {CardShowAttr.eBorder, CardShowAttr.eName}
                tempData.isTouch = true
                table.insert(goodCardInforlist, tempData)
            end
        end

        --获得宝物碎片
        if v1.TreasureDebris then
            for j, v2 in pairs(v1.TreasureDebris) do
                if not debrisList[v2.TreasureDebrisModelId] then
                    local temp = {}
                    temp.Num = v2.Num
                    temp.ResourceTypeSub = v2.ResourceTypeSub
                    debrisList[v2.TreasureDebrisModelId] = temp
                else
                    debrisList[v2.TreasureDebrisModelId].Num = debrisList[v2.TreasureDebrisModelId].Num + v2.Num
                end
            end
        end
        --获得道具
        if v1.Goods then
            for j, v2 in pairs(v1.Goods) do
                if not goodList[v2.GoodsModelId] then
                    local temp = { }
                    temp.Num = v2.Num
                    temp.ResourceTypeSub = v2.ResourceTypeSub
                    goodList[v2.GoodsModelId] = temp
                else
                    goodList[v2.GoodsModelId].Num = goodList[v2.GoodsModelId].Num + v2.Num
                end
            end
        end

        -- 宝石
        if v1.Gem then
            for j, v2 in pairs(v1.Gem) do
                local tempData = {}
                tempData.resourceTypeSub = ResourcetypeSub.eGem
                tempData.instanceData = v2
                tempData.cardShowAttrs = {CardShowAttr.eBorder, CardShowAttr.eName}
                tempData.isTouch = true
                table.insert(goodCardInforlist, tempData)
            end
        end
    end

    for i, v in pairs(attList) do
        local tempData = {}
        tempData.resourceTypeSub = i
        tempData.num = v
        tempData.isTouch = true
        tempData.cardShowAttrs = {CardShowAttr.eBorder, CardShowAttr.eName, CardShowAttr.eNum}
        table.insert(goodCardInforlist, tempData)
    end
    for i, v in pairs(goodList) do
        local tempData = {}
        tempData.resourceTypeSub = v.ResourceTypeSub
        tempData.modelId = i
        tempData.num = v.Num
        tempData.isTouch = true
        tempData.cardShowAttrs = {CardShowAttr.eBorder, CardShowAttr.eName, CardShowAttr.eNum}
        table.insert(goodCardInforlist, tempData)
    end
    for i, v in pairs(debrisList) do
        local tempData = {}
        tempData.resourceTypeSub = v.ResourceTypeSub
        tempData.modelId = i
        tempData.num = v.Num
        tempData.isTouch = true
        tempData.cardShowAttrs = {CardShowAttr.eBorder, CardShowAttr.eName, CardShowAttr.eNum}
        table.insert(goodCardInforlist, tempData)
    end

    return goodCardInforlist
end

return CrossServerBlanceLayer