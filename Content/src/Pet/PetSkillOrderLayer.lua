--[[
    文件名: PetSkillOrderLayer.lua
    描述: 上阵战宠技能顺序界面
    创建人: wangzhi
    创建时间: 2017.3.21
-- ]]

local PetSkillOrderLayer = class("PetSkillOrderLayer", function()
    return CCLayerExtend.extend(require("Common.ModalColorLayer").new({
        bgImage       = "c_25.jpg",
        closeBtnImage = "c_15.png",
        title         = TR("技能释放"),
      }))
end)

-- 配置
local SlotCount = 6   -- 个数
local ListTopY  = 500 -- 底部Y坐标
local Width     = 560 -- 单个宽
local Height    = 150 -- 单个高
local Space     = 20  -- 间距

--[[
    params:
    Table:
    {
        callBack
    }
]]
function PetSkillOrderLayer:ctor(params)
    self.mCallBack = params.callBack

    -- 变量
    self.mItemsData = {}
    self.mFormation = {}
    self.mItems     = {}

    -- 获取数据
    self:initData()

    --
    self.mFormationConfig = self:calcFormationConfig()

    -- 
    self:setUI()


    self:showItems() 

    -- 添加自删除事件
    self:registerScriptHandler(function(eventType)
        if eventType == "exit" then
            self:requestPetFormationChange(self.mCallBack)
        end
    end)
end

-- 创建UI
function PetSkillOrderLayer:setUI()
    local bgSize = self.mBgSprite:getContentSize()

    -- 背景
    local sprite = ui.newSprite("xcw_15.png"):setScale(1.2)
    sprite:setPosition(310, 540)
    self.mBgSprite:addChild(sprite)

    local label = ui.newLabel({
        text = TR("拖动技能栏可调整技能释放顺序"),
        size = 28,
        x    = 820,
        y    = 540,
        needOutLine = true,
    })
    self.mBgSprite:addChild(label)

    -- 阵型序号
    for formationIndex, config in ipairs(self.mFormationConfig) do
        -- 背景
        local sprite = ui.newSprite("xcw_11.png")
        sprite:setPosition(config.x-260, config.y)
        self.mBgSprite:addChild(sprite)
        -- 数字
        local label = ui.newLabel({
            text      = ""..formationIndex,
            font      = "xcw_12.png",
            charSize  = cc.size(20, 36),
            startChar = 48,
            x = config.x-260,
            y = config.y,
        })
        self.mBgSprite:addChild(label)
    end
end

-- 显示Items
function PetSkillOrderLayer:showItems(needAction, ignoreIndex)
    for formationIndex=1, SlotCount do
        local item = self.mItems[formationIndex]
        local config = self.mFormationConfig[formationIndex]
        if not item then
            local data = self.mItemsData[self.mFormation[formationIndex]]
            item = self:createItem(data, formationIndex)
            item:setPosition(config.x, config.y)
            self.mBgSprite:addChild(item, 2)
            self.mItems[formationIndex] = item

            -- 触摸
            item.formationIndex = formationIndex
            item.slotIndex = self.mFormation[formationIndex]
            self:registerDragTouch(item, self.mBgSprite)
        else
            if item.refresh then
                item.refresh()
            end

            if needAction then
                self:moveTo(item, config.x, config.y)
            end
        end
    end
end

-- 创建一个Item
function PetSkillOrderLayer:createItem(data, formationIndex)
    -- 创建Item容器
    local item = ccui.Layout:create()
    item:setAnchorPoint(cc.p(0.5, 0.5))
    item:setContentSize(Width, Height)

    -- 背景
    local sprite = ccui.Scale9Sprite:create("ldzt_2.png")
    sprite:setPreferredSize(cc.size(Width - 51, Height ))
    sprite:setPosition(Width/2 + 24, Height/2)
    item:addChild(sprite)

    -- 没有上阵战宠
    if not data then
        local sprite = ccui.Scale9Sprite:create("xcw_13.png")
        sprite:setPreferredSize(cc.size(400, 100))
        sprite:setPosition(Width/2 + 24, Height/2)
        item:addChild(sprite)

        local sprite = ui.newSprite("xcw_14.png")
        sprite:setPosition(Width/2 + 24, Height/2)
        item:addChild(sprite)

        return item
    end

    -- 数据
    local model = PetModel.items[data.ModelId]

    -- 技能头像
    local x = 105
    local y = Height / 2

    local card = PetHelper.createPetSkillIcon(data.ModelId)
    card:setPosition(x, y)
    item:addChild(card)

    x = x + 55
    -- 技能描述
    local des = PetHelper.getPetSkillDes(data)
    local label = ui.newLabel({
        text = des,
        color = ColorList.ccBlack,
        size = 20,
        anchorPoint = cc.p(0, 1),
        dimensions = cc.size(280, 0),
    })
    local size = label:getContentSize()
    y = (Height - size.height - 29) / 2 + size.height
    label:setPosition(x, y)
    item:addChild(label)

    -- 技能名字
    y = y + 3
    local label = ui.newLabel({
        text = TR(model.skillName or TR("技能名字")),
        color = ColorList.ccBlack,--Figure.getQualityColor(data.ModelId),
        size = 26,
        anchorPoint = cc.p(0, 0),
        x = x,
        y = y,
    })
    item:addChild(label)

    -- 释放时机
    local label = ui.newLabel({
        text = "",
        color = ColorList.ccRed,
        size = 23,
        anchorPoint = cc.p(0, 0),
        x = x + 130,
        y = y,
    })
    item:addChild(label)
    item.refresh = function (formationIndex)
        label:setString(string.format(TR("[第%d回合后释放]"), formationIndex or item.formationIndex))
    end
    item.refresh(formationIndex)

    -- 战宠头像
    x = Width - 66
    y = Height / 2
    local card = require("Common.CardNode").new({isBigCard=false})
    card.setPet(card, data)
    card:setPosition(x, y)
    item:addChild(card)

    return item
end

--- ==================== 数据相关 =======================
-- 初始化数据
function PetSkillOrderLayer:initData()
    local slotInfos = NetworkResData:getFormationInfo(true).SlotInfos
    local formation = NetworkResData:getPetFormationInfo(true)

    -- 变量赋值
    for slotIndex=1, SlotCount do
        -- 战宠数据
        if slotInfos[slotIndex] and slotInfos[slotIndex].HeroId~=EMPTY_ENTITY_ID then
            local slotInfo = slotInfos[slotIndex]
            if slotInfo.Pet and slotInfo.Pet.Id then
                self.mItemsData[slotIndex] = slotInfo.Pet
            end
        end
    end

    -- 战宠布阵顺序
    local rawParts = string.split((formation and formation.FormationStr) or "", ",")
    local seen = {}
    self.mFormation = {}
    for _, part in ipairs(rawParts) do
        local slotId = tonumber(part)
        if slotId and slotId >= 1 and slotId <= SlotCount and not seen[slotId] then
            seen[slotId] = true
            table.insert(self.mFormation, slotId)
        end
    end
    for slotId = 1, SlotCount do
        if not seen[slotId] then
            table.insert(self.mFormation, slotId)
        end
    end
end

-- 计算阵型UI配置
function PetSkillOrderLayer:calcFormationConfig()
    local formationConfig = {}

    local x
    local y = ListTopY - Height / 2
    for formationIndex=1, SlotCount do
        x = formationIndex%2==0 and 1136*0.75 or 1136*0.25

        -- 位置坐标
        formationConfig[formationIndex] = {
            x = x,
            y = y
        }
        y = formationIndex%2==0 and (y-Height-Space) or y
    end

    return formationConfig
end

--- ==================== 触摸相关 =======================
-- 为拖动注册触摸事件
function PetSkillOrderLayer:registerDragTouch(node, parent)
    local posOffset = {}
    node:addTouchEventListener(function(sender, eventType)
        local index = node.formationIndex

        if eventType == ccui.TouchEventType.moved then
            -- 正在拖动
            local touchPos = sender:getTouchMovePosition()
            touchPos = parent:convertToNodeSpace(touchPos)
            node:setPosition(touchPos.x - posOffset.x, touchPos.y - posOffset.y)
        elseif eventType == ccui.TouchEventType.began then
            -- 开始拖动
            local touchPos = sender:getTouchBeganPosition()
            touchPos = parent:convertToNodeSpace(touchPos)
            posOffset.x = touchPos.x - self.mFormationConfig[index].x
            posOffset.y = touchPos.y - self.mFormationConfig[index].y

            node:setLocalZOrder(4)
        else
            -- 拖动结束
            local touchPos = sender:getTouchEndPosition()
            touchPos = parent:convertToNodeSpace(touchPos)

            local x = touchPos.x - posOffset.x - self.mFormationConfig[index].x
            local y = touchPos.y - posOffset.y - self.mFormationConfig[index].y
            local square = x*x + y*y

            local index1 = index
            local index2 = index
            if square > 8100 then
                --self:refreshFormation()

                -- 生成中心点
                local centerPos = {
                    x = touchPos.x - posOffset.x,
                    y = touchPos.y - posOffset.y,
                }
                -- 判断当前阵型中的位置
                for i, config in ipairs(self.mFormationConfig) do
                    if i ~= index then
                        local boundingBox = self.mItems[i]:getBoundingBox()
                        if cc.rectContainsPoint(boundingBox, centerPos) then
                            -- 进行交换
                            index2 = i
                            if self:exchangeFormation(index, i) then
                                --self:requestFormationChang()
                                return
                            else
                                break
                            end
                        end
                    end
                end
            elseif node.click and square < 36 then
                node.click()
            end

            self.mItems[index1]:setLocalZOrder(4)
            self.mItems[index2]:setLocalZOrder(3)
            self:showItems(true)
            self.mItems[index1]:setLocalZOrder(2)
            self.mItems[index2]:setLocalZOrder(2)
        end
    end)
    node:setTouchEnabled(true)
end

-- 位置互换
function PetSkillOrderLayer:exchangeFormation(formationIndex1, formationIndex2)
    print("exchangeFormation", formationIndex1, formationIndex2)

    local item1 = self.mItems[formationIndex1]
    local item2 = self.mItems[formationIndex2]

    --
    self.mItems[formationIndex1] = item2
    self.mItems[formationIndex2] = item1

        --
    self.mFormation[formationIndex1] = item2.slotIndex
    self.mFormation[formationIndex2] = item1.slotIndex

    --
    item1.formationIndex = formationIndex2
    item2.formationIndex = formationIndex1

    dump(self.mFormation, "Formation")
    return true
end

-- 位置重排
function PetSkillOrderLayer:refreshFormation()
    -- 重新排序
    table.sort(self.mItems, self.compare)

    -- 重新计算阵容数据
    for formationIndex, item in ipairs(self.mItems) do
        item.formationIndex = formationIndex
        self.mFormation[formationIndex] = item.slotIndex
    end

    dump(self.mFormation, "Formation")
    return true
end

-- 排序规则
function PetSkillOrderLayer.compare(a, b)
    local _, y1 = a:getPosition()
    local _, y2 = b:getPosition()
    return y1 > y2
end

--- ==================== 特效相关 =========================
-- 移动动画
function PetSkillOrderLayer:moveTo(node, x, y)
    local moveAction = cc.MoveTo:create(0.1, cc.p(x, y))
    node:runAction(cc.EaseSineOut:create(moveAction))
end

--- ==================== 服务器数据请求相关 =======================
-- 阵型调整
function PetSkillOrderLayer:requestPetFormationChange(callback)
    local formation = self.mFormation

    LoadingWait:begin()
    HttpRequest("Pet", "PetFormationChange", formation, function(response)
        LoadingWait:ends()
        if response and response.Status == 0 then
            local formationInfo = {}
            local formationStr

            for i=1, SlotCount do
                local sId = tostring(formation[i] or i)
                if not formationStr then
                    formationStr = sId
                else
                    formationStr = formationStr .. "," .. sId
                end
            end

            -- 修改缓存数据
            formationInfo.FormationStr = formationStr
            NetworkResData:setPetFormationInfo(formationInfo)

            ui.showFlashView({text=TR("保存成功")})

            if callback then callback() end
        end
    end)
end

return PetSkillOrderLayer
