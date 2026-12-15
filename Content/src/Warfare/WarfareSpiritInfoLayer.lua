--[[
-- 文件名：WarfareSpiritInfoLayer.lua
-- 描述：战灵详情页面
-- 创建人：yejiyun
-- 创建时间：2016.08.12
--]]

require("Config.WarfarespiritModel")

local WarfareSpiritInfoLayer = class("WarfareSpiritInfoLayer", function(params)
    local layer 
    layer = require("Common.ModalColorLayer").new({
        bgImage = "c_43.png",
        title = TR("物品详情"),
        closeBtnImage = "c_15.png",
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

function WarfareSpiritInfoLayer:ctor(params)
    self.mParams = params
    self:loadData()
    self:createUI()
end

--加载数据
function WarfareSpiritInfoLayer:loadData()
    self.mSpiritLevel = self.mParams.data.Lv
    self.mSpiritModelId = self.mParams.data.ModelId
    self.mEnityId = self.mParams.data.Id
    self.mReplaceCallback = self.mParams.replaceCallback
    self.mUpLvCallback = self.mParams.upLvCallback
    self.mSpiritName = WarfarespiritModel.items[self.mSpiritModelId].name
    self.mSpiritColorLV = WarfarespiritModel.items[self.mSpiritModelId].colorLV
    self.mInitAttrData = {} --初始数据
    self.mAddAttrData = {}  --每级加的属性
    self.mCurAttrData = {} --当前属性
    self.mNextAttrData = {} -- 下级属性
    local pointStrList = string.split(WarfarespiritModel.items[self.mSpiritModelId].initialAttr, "||")
    for i = 1, #pointStrList do
        local itemStr = string.split(pointStrList[i], "|")
        if #itemStr == 2 then
            self.mInitAttrData.fightAttrName = FightattrName[tonumber(itemStr[1])]
            self.mInitAttrData.value = tonumber(itemStr[2])
        end
    end
    pointStrList = string.split(WarfarespiritModel.items[self.mSpiritModelId].addAttr, "||")
    for i = 1, #pointStrList do
        local itemStr = string.split(pointStrList[i], "|")
        if #itemStr == 2 then
            self.mAddAttrData.fightAttrName = FightattrName[tonumber(itemStr[1])]
            self.mAddAttrData.value = tonumber(itemStr[2])
        end
    end
    self.mCurAttrData.fightAttrName =  self.mInitAttrData.fightAttrName
    self.mCurAttrData.value = self.mInitAttrData.value + self.mSpiritLevel * self.mAddAttrData.value
    --判断是否已经是最大等级
    if self.mSpiritLevel < #WarfarespiritLvRelation.items[self.mSpiritColorLV] then 
        self.mNextAttrData.fightAttrName =  self.mInitAttrData.fightAttrName
        self.mNextAttrData.value = self.mCurAttrData.value + self.mAddAttrData.value
    end
end

--创建界面
function WarfareSpiritInfoLayer:createUI()
    local posX  = 0
    local posY = 0
    local offestX = 0
    local offestY = 0 
    --底图
    local baseSpriteSize = cc.size(440, 240)
    local baseSprite = ui.newScale9Sprite("c_42.png")
    baseSprite:setContentSize(baseSpriteSize)
    baseSprite:setPosition(cc.p(self.mBgSize.width / 2, self.mBgSize.height / 2 + 20))
    self.mBgSprite:addChild(baseSprite)
    --战灵
    local spiritCard = createCardNode({
        resourceTypeSub = ResourcetypeSub.eWarfareSpirit, -- 资源类型
        modelId = self.mSpiritModelId,  -- 模型Id
        num = 1, -- 资源数量
        cardShowAttrs = {},
        isTouch = true, --是否可点击
    })
    spiritCard:setPosition(cc.p(baseSpriteSize.width / 2, 200))
    baseSprite:addChild(spiritCard)
    posX = baseSpriteSize.width / 2
    posY = 140
    offestY = -50
    --文本
    local _ , nameColor = colorLV2Text(self.mSpiritColorLV)  --等级和名称标签颜色
    local labelInfos = {
        {text = string.format("{%s} %d %s", nameColor, self.mSpiritLevel, self.mSpiritName), color = ColorList.ccLabelText},  --战灵等级名称
        {text = string.format(TR("当前属性: %s+%d"), self.mCurAttrData.fightAttrName, self.mCurAttrData.value), color = ColorList.ccLabelText} ,--当前属性
        {text = self.mNextAttrData.value and string.format(TR("升级属性: %s+%d"), self.mNextAttrData.fightAttrName, self.mNextAttrData.value) or TR("升级属性: {752701}已满值"), color = ColorList.ccLabelText},--属性升级
    }
    for i,v in ipairs(labelInfos) do
        local label = ui.newLabel{
            text = v.text,
            size = 25,
            color = v.color,
            align = ui.TEXT_ALIGN_CENTER,
            needOutLine = true,
        }
        label:setPosition(cc.p(posX, posY + (i - 1) * offestY))
        baseSprite:addChild(label)
    end
    posX = 150 
    posY = 125
    offestX = 135
    local buttonSize = cc.size(120, 60)
    --按钮
    local btnInfos = {
        {text = TR("获取"), clickAction = function()
            self:removeFromParent() 
            local scene = require("Disassemble.DisassembleNewScene").new({
                selectType = 5,
                funcTionType = 1,
            })
            game.replaceScene(scene, "CCtransitionCrossFade", 0.3)
        end}, --获取
        {text = TR("更换"), clickAction = function()
            if self.mReplaceCallback then 
                self.mReplaceCallback()
            end
            self:removeFromParent() 
        end},--更换
        {text = TR("升级"), clickAction = function()
            local layer = require("Warfare.WarfareLevelLayer").new({Id = self.mEnityId, callback = self.mUpLvCallback,})
            display.getRunningScene():addChild(layer)
            self:removeFromParent() 
        end},--升级
    }
    for i, v in ipairs(btnInfos) do
        local btn = ui.newButton({
            normalImage = "c_7.png",
            text = v.text,
            textColor = ColorList.ccBtnText,
            position = cc.p(posX + (i - 1) * offestX, posY),
            size = buttonSize,
            clickAction = function ()
               v.clickAction()
            end
        })
        self.mBgSprite:addChild(btn)
    end
end

return WarfareSpiritInfoLayer
