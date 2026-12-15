--[[
    文件名：GodWeaponEquipSelectLayer.lua
    描述： 神器装备消耗选择界面
    创建人：yejiyun
    创建时间：2017.07.04
-- ]]

local Ctrl = require("Common.Ctrl")

local GodWeaponEquipSelectLayer = class("ChoiceEquipmentLayer", function(params)
    return Ctrl.newFrame({
        name= "GodWeaponEquipSelectLayer",
        attrs= {ResourcetypeSub.eGold, ResourcetypeSub.eDiamond},
        title= TR("选择装备")
    })
end)

function GodWeaponEquipSelectLayer:ctor(params)
    --回调函数
    self.mCallback = params.callback
    --已选择数据
    self.mSelectedDatas = params and params.selectedDatas
    --装备经验数据模型
    self.mEquipGetExpDataModel = GodweaponEquipGetexp
    --装备数据模型
    self.mEquipDataModel = EquipModel
    self:initData()
    self:initUI()
end

--初始数据
function GodWeaponEquipSelectLayer:initData()
    --临时数据
    local tempCanConsumeEquips = {}
    --可以消耗的装备列表
    self.mCanConsumeEquips = {}
    local unEquipList = NetworkResData:getUnequipList(true) or {}
    for i , euqipItem in ipairs(unEquipList) do
        if self.mEquipGetExpDataModel.items[euqipItem.EquipModelId] and euqipItem.Step == 0 and euqipItem.Lv == 0 then  --需排除掉等级和进阶数大于0的装备
            tempCanConsumeEquips[euqipItem.Id] = euqipItem
        end
    end
    --排除已选择的
    for i, seletedData in pairs(self.mSelectedDatas) do 
        tempCanConsumeEquips[seletedData.Id] = nil
    end
    for key, comsumeData in pairs(tempCanConsumeEquips) do 
        table.insert(self.mCanConsumeEquips, comsumeData)
    end
    table.sort(self.mCanConsumeEquips, function(a, b)
        local equipGroupIDA = self.mEquipDataModel.items[a.EquipModelId].equipGroupID
        local equipGroupIDB = self.mEquipDataModel.items[b.EquipModelId].equipGroupID
        if equipGroupIDA ~= 0 and equipGroupIDB ~= 0 then 
            return equipGroupIDA > equipGroupIDB
        else
            return equipGroupIDA ~= 0 and true or false
        end
        local colorLv1 = self.mEquipDataModel.items[a.EquipModelId].colorLV
        local colorLv2 = self.mEquipDataModel.items[b.EquipModelId].colorLV
        return colorLv1 > colorLv2
    end)
end

--初始界面
function GodWeaponEquipSelectLayer:initUI()
    local parent = self:getInnerContainer()
    local parentSize = parent:getContentSize()
    local container = ui.newSprite("c_50.jpg")
    nodeSize = container:getContentSize()
    container:align(display.CENTER_TOP, parentSize.width / 2, parentSize.height - 60)
    parent:addChild(container)
    self:loadPageView(container, nodeSize)
end

--创建页界面
function GodWeaponEquipSelectLayer:loadPageView(container, nodeSize)
    -- 单条记录显示区域的大小
    local pageSize = cc.size(nodeSize.width - 10, nodeSize.height - 26)
    local cellSize = cc.size(pageSize.width / 2, pageSize.height)

    -- 创建Layer
    local function cellHandler(parent, index, list)
        local nodes = {}
        for i, v in ipairs(list) do
            local item = self:newEquipCell(v)
            table.insert(nodes, item)
        end

        local parentSize = parent:getContentSize()
        local listNode = Ctrl.tableLayout({
            nodes= nodes, col= 2, row= 0, spacing= 5, padding= {top= 0, right= 0, bottom= 0, left= 0},
        })
        listNode:align(display.CENTER_TOP, parentSize.width / 2, parentSize.height - 5)
        parent:addChild(listNode)
    end

    local pageview = require("Common.PageView").new({
        dataset = Ctrl.slice(self.mCanConsumeEquips, 8),
        pageSize = pageSize,
        cellHandler = cellHandler,
    })
    pageview:align(display.LEFT_TOP, 6, nodeSize.height)
    container:addChild(pageview)
end

function GodWeaponEquipSelectLayer:newEquipCell(equipInfo)
    local nodeSize = cc.size(510, 130)
    local container = Ctrl.newNode()
    container:setContentSize(nodeSize)

    -- 分割线
    local lineSprite = ui.newScale9Sprite("c_40.png")
    lineSprite:setContentSize(nodeSize.width, 4)
    lineSprite:align(display.CENTER_BOTTOM, nodeSize.width / 2, 0)
    container:addChild(lineSprite)

    -- 装备头像
    local itemCard = require("Common.CardNode").new({
        isBigCard= false,
        isTouchEnabled= true,
        onClickCallback= function()
            if equipInfo.TreasureModelId then
                local layer = require("Equipment.EquipmentInfoLayer").new({
                    entityId = equipInfo.Id,
                    modelId = equipInfo.TreasureModelId,
                })
                cc.Director:getInstance():getRunningScene():addChild(layer)
            elseif equipInfo.EquipModelId then
                local layer = require("Equipment.EquipmentInfoLayer").new({
                    entityId = equipInfo.Id,
                    modelId = equipInfo.EquipModelId,
                })
                cc.Director:getInstance():getRunningScene():addChild(layer)
            end
        end,
    })
    itemCard:setEquipment(equipInfo, {CardShowAttr.eBorder, CardShowAttr.eLevel})
    itemCard:setPosition(60, nodeSize.height / 2 + 5)
    container:addChild(itemCard)

    -- 名字标签
    local nameLabel = Ctrl.newNameLabel(equipInfo)
    nameLabel:align(display.LEFT_TOP, 130, nodeSize.height - 15)
    container:addChild(nameLabel)

    -- 品级标签
    local qualityLabel = ui.newLabel({
        text        = TR("品级:"),
        font        = _FONT_PANGWA,
        size        = 20,
        needOutLine = true,
    })
    qualityLabel:align(display.LEFT_CENTER, 130, nodeSize.height - 65)
    container:addChild(qualityLabel)

    --品级数背景图
    local qualityValBgSprite = ui.newSprite("dz_4.png")
    local qualityValBgSize = Ctrl.getImageSize("dz_4.png")
    qualityValBgSprite:align(display.LEFT_CENTER, 190, nodeSize.height - 65)
    container:addChild(qualityValBgSprite)

    --品级数标签
    local qualityValLabel = ui.newLabel({
        text        = ConfigFunc:getEquipItemLv(equipInfo.EquipModelId, equipInfo.Step),
        size        = 20,
        color       = cc.c3b(0xE6, 0xB4, 0x1E),
        needOutLine = true,
        font        = _FONT_PANGWA,
    })
    qualityValLabel:align(display.LEFT_CENTER, 20, qualityValBgSize.height / 2)
    qualityValBgSprite:addChild(qualityValLabel)

    --经验标签
    local expLabel = ui.newLabel({
        text = TR("经验:"),
        size = 20,
        font = _FONT_PANGWA,
        needOutLine = true,
    })
    expLabel:align(display.LEFT_CENTER, 130, nodeSize.height - 100)
    container:addChild(expLabel)

    --经验值背景图
    local expValBgSprite = ui.newSprite("dz_4.png")
    local expValBgSize = Ctrl.getImageSize("dz_4.png")
    expValBgSprite:align(display.LEFT_CENTER, 190, nodeSize.height - 100)
    container:addChild(expValBgSprite)

    --经验值标签
    local expValLabel = ui.newLabel({
        text = string.format("%d", GodweaponEquipGetexp.items[equipInfo.EquipModelId].expMin),
        size = 20,
        font = _FONT_PANGWA,
        needOutLine = true,
        color = cc.c3b(0xE6, 0xB4, 0x1E),
    })
    expValLabel:align(display.LEFT_CENTER, 20, expValBgSize.height / 2)
    expValBgSprite:addChild(expValLabel)

    --选择按钮
    local selectButton = ui.newButton({
        normalImage = "c_7.png",
        text        = TR("选择"),
        clickAction = function ()
            if self.mCallback then 
                self.mCallback(equipInfo)
                self:removeFromParent()
            end
        end,
    })
    selectButton:setPosition(nodeSize.width - 85, nodeSize.height / 2)
    container:addChild(selectButton)

    return container
end

return GodWeaponEquipSelectLayer 