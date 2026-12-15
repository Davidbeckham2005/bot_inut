--[[
    文件名：ShowResourceLayer.lua
	描述：展示资源页面
	创建人：chengjia
	创建时间：2015.09.06
-- ]]

local ShowResourceLayer = class("ShowResourceLayer", function()
    return cc.Layer:create()
end)

-- resourceList: 奖励的列表，BaseGetGameResourceList数据
function ShowResourceLayer:ctor(resourceList)
	-- 处理数据
	local list = self:analysisData(resourceList)
	-- 显示
	self:showEffect(list)
    -- 关闭事件
    self:registerScriptHandler(function(eventType)
        if eventType == "exit" then
        end
    end)
end

function ShowResourceLayer:qualityColor(modelId)
    local item = NetworkResData:getGoodsItemByModelId(modelId)
    return GetColorByQuality(item.quality, 2)
end

function ShowResourceLayer:showEffect(list)
    if list == nil or type(list) ~= "table" then
        return
    end
    if #list > 20 then
        local trimmed = {}
        for i = 1, 20 do trimmed[i] = list[i] end
        list = trimmed
    end

    local fadeInTime = 0.5 --显现时间
    local fadeOutTime = 0.5 --消失时间
    local stayTime = 1--1.6 + #list*0.2
    --if stayTime > 3 then
    --    stayTime = 3
    --end

    local lines = math.ceil(#list/4)

    local items = {}
    local totalTime = stayTime + fadeInTime

    local flashNode = cc.Node:create()
    flashNode:setPosition(display.cx - 100 * Adapter.MinScale, display.cy)
    local fadeOutList = {}

    local height = 120*lines + 30
    -- 背景
    local bgSprite = ccui.Scale9Sprite:create("c_233.png")
    bgSprite:setContentSize(cc.size(640, height))
    bgSprite:setPosition(cc.p(100*Adapter.MinScale, 18 * Adapter.MinScale))
    flashNode:addChild(bgSprite)
    bgSprite:setScale(Adapter.MinScale)
    bgSprite:setOpacity(0)
    table.insert(fadeOutList, bgSprite)
    self:addChild(flashNode)

    -- 头像
    local fadeInList = {}
    local actionArray = {}
    local callBack = cc.CallFunc:create(function()
            flashNode:removeFromParent()
        end)
    for i = 1, lines do
        for j = 1, 4 do
            items[j] = list[4*i+j-4]
        end
        local rowNum = 0
        for index = 1, 4 do
            if items[index] then
                rowNum = rowNum + 1
            end
        end

        for index = 1, 4 do
            if items[index] then
               local icon = createCardNode({
                    resourceTypeSub = items[index].type,
                    modelId = items[index].modelId,
                    num = items[index].num,
                    cardShowAttrs = {CardShowAttr.eNum, CardShowAttr.eName, CardShowAttr.eBorder},
                    isTouch = false
                })
                icon:setPosition(cc.p(275+120*index-60*rowNum, 120 * lines - 120 * i + 85))
                icon:setScale(0.8)
                bgSprite:addChild(icon)
                for _,v in ipairs(icon:getChildren()) do
                    table.insert(fadeInList, v)
                    table.insert(fadeOutList, v)
                    v:setOpacity(0)
                end
            end
        end
    end
    table.insert(actionArray, cc.CallFunc:create(function()
            for _,v in ipairs(fadeOutList) do
                v:runAction(cc.FadeTo:create(fadeInTime, 255))
            end
        end))
    table.insert(actionArray, cc.DelayTime:create(stayTime))
    table.insert(actionArray, cc.JumpBy:create(fadeOutTime, cc.p(0, 200 * Adapter.MinScale), 0, 1))
    table.insert(actionArray, callBack)
    flashNode:runAction(cc.Sequence:create(actionArray))
    for _, v in ipairs(fadeOutList) do
        v:runAction(cc.Sequence:create({cc.DelayTime:create(stayTime), cc.FadeTo:create(fadeOutTime, 0)}))
    end
end

function ShowResourceLayer:analysisData(resourceList)
	if resourceList == nil or not resourceList[1] then
		return {}
	end

	local list = {}
    for i, v in ipairs(resourceList[1].PlayerAttr or {}) do
        local cell = {
            name = GetResourceName(v.ResourceTypeSub),
            type = v.ResourceTypeSub,
            num = v.Num,
        }
        table.insert(list, cell)
    end
    for i, v in ipairs(resourceList[1].Goods or {}) do
        local cell = {
            name = GetResourceName(v.ResourceTypeSub, v.GoodsModelId or v.ModelId),
            modelId = v.GoodsModelId or v.ModelId,
            type = v.ResourceTypeSub,
            num = v.Num or v.Count,
        }
        table.insert(list, cell)
    end
    for i, v in ipairs(resourceList[1].TreasureDebris or {}) do
        local cell = {
            name = GetResourceName(v.ResourceTypeSub, v.TreasureDebrisModelId or v.ModelId),
            modelId = v.TreasureDebrisModelId or v.ModelId,
            type = v.ResourceTypeSub,
            num = v.Num or v.Count,
        }
        table.insert(list, cell)
    end
    for i, v in ipairs(resourceList[1].Gem or {}) do
        local cell = {
            name = GetResourceName(v.ResourceTypeSub, v.TreasureDebrisModelId or v.ModelId),
            modelId = v.TreasureDebrisModelId or v.ModelId,
            type = v.ResourceTypeSub,
            num = v.Num or v.Count,
        }
        table.insert(list, cell)
    end
    for i, v in ipairs(resourceList[1].RebornGoods or {}) do
        local cell = {
            name    = GetResourceName(v.ResourceTypeSub, v.ModelId),
            modelId = v.ModelId,
            type    = v.ResourceTypeSub,
            num     = v.Num or v.Count,
        }
        table.insert(list, cell)
    end
    for i,v in ipairs(resourceList[1].Zhenjue or {}) do
        local cell = {
            name    = GetResourceName(v.ResourceTypeSub, v.ModelId),
            modelId = v.ModelId,
            type    = v.ResourceTypeSub,
            num     = v.Num or v.Count,
        }
        table.insert(list, cell)
    end
    for i,v in ipairs(resourceList[1].Chip or {}) do
        local cell = {
            name    = GetResourceName(ResourcetypeSub.eChip, v.ChipModelId),
            modelId = v.ChipModelId,
            type    = ResourcetypeSub.eChip,
            num     = 1,
        }
        table.insert(list, cell)
    end
    
    for i,v in ipairs(resourceList[1].GodindiaSmall or {}) do
        local cell = {
            name    = GetResourceName(ResourcetypeSub.eGodIndiaSmall, v.ModelId),
            modelId = v.eGodIndiaSmall,
            type    = ResourcetypeSub.eChip,
            num     = 1,
        }
        table.insert(list, cell)
    end
    for i,v in ipairs(resourceList[1].GodindiaBig or {}) do
        local cell = {
            name    = GetResourceName(ResourcetypeSub.eGodIndiaBig, v.ModelId),
            modelId = v.ModelId,
            type    = ResourcetypeSub.eGodIndiaBig,
            num     = 1,
        }
        table.insert(list, cell)
    end

    local function countNum(modelId, resType, scale)
        local name = GetResourceName(resType, modelId)
        local isExist = false
        for i, v in ipairs(list) do
            if v.name == name then
                v.num = v.num + 1
                isExist = true
                break
            end
        end
        if not isExist then
            local item = {
                name = name,
                modelId = modelId,
                type = resType,
                num = 1,
            }
            table.insert(list, item)
        end
    end

    for i, v in ipairs(resourceList[1].Hero or {}) do
        local resType = HeroModel.items[v.HeroModelId].typeID
        countNum(v.HeroModelId, resType)
    end
    for i, v in ipairs(resourceList[1].Treasure or {}) do
        local resType = TreasureModel.items[v.TreasureModelId].typeID
        countNum(v.TreasureModelId, resType)
    end
    for i, v in ipairs(resourceList[1].Equip or {}) do
        local resType = EquipModel.items[v.EquipModelId].typeID
        countNum(v.EquipModelId, resType)
    end
    for i, v in ipairs(resourceList[1].NewWraith or {}) do
        countNum(v.NewWraithModelId, ResourcetypeSub.eZhenJue)
    end
    for i, v in ipairs(resourceList[1].Pet or {}) do
        countNum(v.ModelId, ResourcetypeSub.ePet)
    end
    return list
end

return ShowResourceLayer