--[[
    文件名：ZhenJueSelectedLayer.lua
	描述：选择上阵阵决
	创建人：yuechunlin
	创建时间：2017.2.07
-- ]]


local ZhenJueSelectedLayer = class("ZhenJueSelectedLayer", function()
    local self
    self = require("Common.ModalColorLayer").new({
        color4B 		= cc.c4b(0, 0, 0, 120),
        title 			= TR("妖魂更换"),
        bgImage 		= "c_36.png",     
        closeBtnImage 	= "c_15.png",       
        onCloseCallback = function()
            --关闭按钮执行不同的操作
            self:removeFromParent()
        end
    })
    return self
end)

--[[
    参数 
        slotID    当前的卡槽
    	zhenJueSlotID    更换的 妖魂的卡槽
        callBack  界面被关闭时的回调函数    
]]

function ZhenJueSelectedLayer:ctor(slotID, zhenJueSlotID, callBack)
    self.slotID        = slotID
    self.zhenJueSlotID = zhenJueSlotID
    self.callBack      = callBack

    local tempSprite = cc.Sprite:create("c_20.png")
    tempSprite:setPosition(cc.p(self.mBgSize.width * 0.52, self.mBgSize.height * 0.85))
    self.mBgSprite:addChild(tempSprite)

    tempSprite = cc.Sprite:create("c_72.png")
    tempSprite:setPosition(cc.p(self.mBgSize.width * 0.52, self.mBgSize.height * 0.88))
    self.mBgSprite:addChild(tempSprite)

    --获取玩家 当前 slot id 可以上阵的宝石（零 deep clone + O(N) 哈希匹配 + 合并同款未进阶白板重复项）
    local rawList = NetworkResData:getZhenJueListByType(getZhenJueTypeBySlot(self.zhenJueSlotID))
    local equipedList = self:getEquipedZhenJueByHeroSlot()

    -- 一次构建已装备阵决的哈希映射 O(36)
    local slotMap = {}
    local fomationInfo = NetworkResData:getFormationInfo(false)
    if fomationInfo and fomationInfo.SlotInfos then
        for k, v in pairs(fomationInfo.SlotInfos) do
            if v and v.Zhenjue then
                for x, y in pairs(v.Zhenjue) do
                    if y and y.Id and IdIsValid(y.Id) then
                        slotMap[y.Id] = {
                            heroModelID = v.HeroModelId,
                            slotID = v.SlotId,
                            isDisboard = (k == self.slotID and x == self.zhenJueSlotID),
                        }
                    end
                end
            end
        end
    end

    local zhenJueList = {}
    local baseRepByModel = {}
    local zjModels = ZhenjueModel.items
    for i = 1, #rawList do
        local src = rawList[i]
        if src and not equipedList[src.ModelId] then
            local sInfo = slotMap[src.Id]
            local isBaseUnused = (not sInfo)
                and (src.Step or 0) == 0
                and (src.UpAttrRecord or 0) == 0
                and (type(src.UpAttrData) ~= "table" or next(src.UpAttrData) == nil)
            if isBaseUnused and baseRepByModel[src.ModelId] then
                baseRepByModel[src.ModelId]._stackCount = (baseRepByModel[src.ModelId]._stackCount or 1) + 1
            else
                local tempModel = zjModels[src.ModelId]
                local entry = {
                    Id = src.Id,
                    ModelId = src.ModelId,
                    Step = src.Step or 0,
                    UpAttrRecord = src.UpAttrRecord or 0,
                    UpAttrData = src.UpAttrData or {},
                    TempUpAttrData = src.TempUpAttrData,
                    heroModelID = sInfo and sInfo.heroModelID or nil,
                    slotID = sInfo and sInfo.slotID or nil,
                    isDisboard = sInfo and sInfo.isDisboard or false,
                    _colorLV = tempModel and tempModel.colorLV or 0,
                    _score = calcZhenJueItemScore and calcZhenJueItemScore(src, tempModel) or 0,
                    _stackCount = 1,
                }
                zhenJueList[#zhenJueList + 1] = entry
                if isBaseUnused then
                    baseRepByModel[src.ModelId] = entry
                end
            end
        end
    end

    --按品级与评分排序（严格弱序，避免 Lua table.sort 退化）
    table.sort( zhenJueList, function( l, r )
        if l.isDisboard ~= r.isDisboard then
            return l.isDisboard == true
        end

        local lEq = l.heroModelID ~= nil
        local rEq = r.heroModelID ~= nil
        if lEq ~= rEq then
            return lEq
        end

        if l._colorLV ~= r._colorLV then
            return l._colorLV > r._colorLV
        end
        if l.Step ~= r.Step then
            return l.Step > r.Step
        end
        if l._score ~= r._score then
            return l._score > r._score
        end
        if l.ModelId ~= r.ModelId then
            return l.ModelId > r.ModelId
        end
        return tostring(l.Id) < tostring(r.Id)
    end )

    --每页显示6个宝石
    local list6 = {}
    for k,v in pairs(zhenJueList) do
        if not list6[#list6] then
            list6[#list6 + 1] = {}
        elseif #list6[#list6] >= 6 then
            list6[#list6 + 1] = {}
        end
        table.insert(list6[#list6],v)
    end

    local view = require("Common.PageView").new({
        dataset= list6,
        pageSize = cc.size(960, 440),
        cellHandler = function( parent, index, list )
            parent:addChild(self:createPage(list6[index]))
        end,
    })

    view:setPosition(90, 60)
    self.mBgSprite:addChild(view) 

    --没有可用的宝石显示提示
    if #zhenJueList == 0 then
        local function noneTip( parent )
            local sprite = cc.Sprite:create("c_136.png")
            local label = ui.newLabel({
                text 		= TR("没有可装备的妖魂"),
                size 		= 40,
                outlineSize = 3,
                needOutLine = true,
                font 		= _FONT_PANGWA,
            })
            label:setPosition(sprite:getContentSize().width * 0.65,sprite:getContentSize().height * 0.4)
            sprite:addChild(label)
            sprite:setPosition(parent:getContentSize().width * 0.5,parent:getContentSize().height * 0.5)
            parent:addChild(sprite)

            parent.noneTipSprite = sprite
        end
        noneTip(self.mBgSprite)
    end

end

--创建一页6个宝石的详细信息宝石
function ZhenJueSelectedLayer:createPage( zhenJueInfo )
    local layout = ccui.Layout:create()
    layout:setContentSize(cc.size(950,500))   

    local posVec = {
        cc.p(60, 370), cc.p(540, 370),
        cc.p(60, 230), cc.p(540, 230),
        cc.p(60, 80),  cc.p(540, 80),
    }

    for k,v in pairs(zhenJueInfo) do
        local item = self:createZhenJueItem(v)
        item:setPosition(posVec[k])
        layout:addChild(item)

        --前4个需要加分割线
        if k <= 4 then
            local line = cc.Sprite:create("c_40.png")
            layout:addChild(line)
            line:setScaleX(1.9)
            line:setPosition(posVec[k].x + 180,posVec[k].y - 70)
        end
    end

    return layout
end

--创建一个阵决的详细信息
function ZhenJueSelectedLayer:createZhenJueItem( zhenJueInfo )
    local item = cc.Node:create()

    --创建cardnode
    local cardNode = createCardNode({
    	resourceTypeSub = ResourcetypeSub.eNewZhenJue,
        modelId 	  	= zhenJueInfo.ModelId,
        cardShowAttrs 	= {CardShowAttr.eBorder, CardShowAttr.eZhenJueType, CardShowAttr.eScore, CardShowAttr.eZhenJueStep},
        instanceData 	= zhenJueInfo,
    })
    cardNode:setPosition(cc.p(25, 15))
    item:addChild(cardNode)

    local tempModel = ZhenjueModel.items[zhenJueInfo.ModelId]
    local displayName = tempModel.name
    if (zhenJueInfo._stackCount or 1) > 1 then
        displayName = string.format("%s (x%d)", displayName, zhenJueInfo._stackCount)
    end
    local nameLabel = ui.newLabel({
    	text 		= displayName,
    	color 		= GetColorByColorLv(tempModel.colorLV, 1),
    	font 		= _FONT_PANGWA,
    	size 		= 20,
    	needOutLine = true,
    })
    nameLabel:setPosition(cc.p(25, -50))
    item:addChild(nameLabel)

    local function createAttrItem( attr, value )
        local node = cc.Node:create()
        -- body
        --找到属性的描述
        local attrName = FightattrName[tonumber(attr)] .. ":"
        local attrNameLabel = ui.newLabel({
            text 			= attrName,
            font 			= _FONT_BUTTON,
            size 			= 20,
            color 			= ColorList.ccWhite,
            outlineColor 	= ColorList.ccOutline,
            outlineSize 	= 2,
            needOutLine 	= true,
        })
        attrNameLabel:setAnchorPoint(cc.p(0,0.5))
        node:addChild(attrNameLabel)

        --数值的背景图
        local bgSprite = cc.Sprite:create("dz_4.png")
        node:addChild(bgSprite)
        bgSprite:setAnchorPoint(cc.p(0,0.5))
        bgSprite:setPositionX(attrNameLabel:getContentSize().width)
        
        --创建数值
        local attrNumLable = ui.newLabel({
            text 		= string.format("%d", value),
            font 		= _FONT_BUTTON,
            size 		= 20,
            color 		= ColorList.ccWhite,
           
        })
        attrNumLable:setAnchorPoint(cc.p(0,0.5))
        attrNumLable:setPosition(15,bgSprite:getContentSize().height * 0.5)
        bgSprite:addChild(attrNumLable)
        return node
    end

    local totalAttrs = calcZhenJueTotalAttr(zhenJueInfo)
    for i, v in ipairs(totalAttrs) do
        local tempItem = createAttrItem(v.fightattr, v.value)
        tempItem:setPosition(cc.p(100, 45 - (i - 1) * 30))
        item:addChild(tempItem)
    end

    --  是否是卸下
    local isDisboard = zhenJueInfo.isDisboard

    --创建确定替换按钮
    local confirmBt = ui.newButton({
        normalImage 	= isDisboard and "c_78.png" or "c_8.png",
        text 			= isDisboard and TR("卸下") or TR("确 定"),
        fontSize 		= 25,
        textColor 		= ColorList.ccBtnText,
        outlineColor 	= ColorList.ccOutline,
        outlineSize 	= 2,
        scale 			= 0.85,
        clickAction 	= function()
            local retId = zhenJueInfo.Id
            if isDisboard then
                retId = EMPTY_ENTITY_ID
            end
            self.callBack(retId)
        end
    })
    item:addChild(confirmBt)
    confirmBt:setPosition(340,0)

    --如果该钻石有上阵信息
    local heroID, slotID = zhenJueInfo.heroModelID,zhenJueInfo.slotID
    if heroID then
        --找到英雄的名字
        local heroName = HeroModel.items[heroID].name
        --创建装备于
        local heroLable = ui.newLabel({
            text 		= heroName .. ColorList.white .. TR("装备"),
            font 		= _FONT_BUTTON,
            needOutLine = true,
            font 		= _FONT_PANGWA,
            size 		= 20,
            color 		= ColorList.ccPurple,
        })
        item:addChild(heroLable)
        heroLable:setPosition(340, 20)

        --重新设置下位置
        confirmBt:setPosition(cc.p(340, -15))
    end

    return item
end

--  返回当前卡槽已经装备了哪些阵决的modelID
function ZhenJueSelectedLayer:getEquipedZhenJueByHeroSlot( ... )
    local tempTable = NetworkResData:getFormationInfo(false).SlotInfos[self.slotID] or {}
    local ret = {}
    for i,v in ipairs(tempTable.Zhenjue or {}) do
        if next(v) and IdIsValid(v.Id) and i ~= self.zhenJueSlotID then
            ret[v.ModelId] = v.Id
        end
    end
    return ret
end

--找到宝石的slot信息  如果有使用者的信息 则返回信息
function ZhenJueSelectedLayer:findZhenJueSlotInfo( zhenJueId )
    local fomationInfo = NetworkResData:getFormationInfo(false)
    for k,v in pairs(fomationInfo.SlotInfos) do
        for x, y in pairs(v.Zhenjue) do
            if y.Id then
                if y.Id == zhenJueId then
                    local isDisboard = false
                    if k == self.slotID and x == self.zhenJueSlotID then
                        isDisboard = true
                    end
                    return v.HeroModelId, v.SlotId, isDisboard
                end
            end
        end
    end
end

--查找宝石的上阵信息 在表中添加  heroModelID 和  slotID
function ZhenJueSelectedLayer:zhenJueSlotInfo( zhenJueList )
    -- body
    for k,v in pairs(zhenJueList) do
        local heroModelID, slotid, isDisboard = self:findZhenJueSlotInfo(v.Id)
        if heroModelID then
            v.heroModelID = heroModelID
            v.slotID      = slotid
            v.isDisboard  = isDisboard
        end
    end
end

return ZhenJueSelectedLayer