--[[
    文件名：RebirthGoodsConvertLayer.lua
	描述： 转生道具转化界面
	创建人：yejiyun
	创建时间：2016.12.13
--]]

local RebirthGoodsConvertLayer = class("RebirthGoodsConvertLayer",function ( ... )
	local layer 
    layer = require("Common.ModalColorLayer").new({
        bgImage = "c_43.png",
        title = TR("材料转化"),
        closeBtnImage = "c_15.png",
        returnAction = function()
            layer:removeFromParent()
        end
    })
    return layer
end)

function RebirthGoodsConvertLayer:ctor(params)
	--获取道具的模型ID
	self.mGoodsInfo = params and params.goodsInfo
    self.mCallBack = params and params.callback

	--道具数据表
    self.mGoodsDataModel = RebornGoodsModel
    self:loadData()
    self:createUI()
end

--加载数据
function RebirthGoodsConvertLayer:loadData()
    --当前数量
    self.mCurNum = 1
    --道具模型ID
    self.mGoodsModelId = self.mGoodsInfo.ModelId
    --道具ID
    self.mGoodsId = self.mGoodsInfo.Id
    --道具数量
    self.mGoodsNum = NetworkResData:getRebornCountByModelId(self.mGoodsModelId)
    --道具产出
    local strList = string.split(self.mGoodsDataModel.items[self.mGoodsModelId].output, ",")
    self.mGoodsOutput = {}
    self.mGoodsOutput.resourcetypeSub = tonumber(strList[1])
    self.mGoodsOutput.modelId = tonumber(strList[2])
    self.mGoodsOutput.num = tonumber(strList[3])
end

--创建界面
function RebirthGoodsConvertLayer:createUI()
    --提示标签
    local tipLabel = ui.newLabel({
        text = TR("请选择需要转化道具的数量"),
        color = ColorList.ccBlack,
        size = 24,
        valign = ui.TEXT_ALIGN_CENTER,
    })
    tipLabel:setPosition(self.mBgSize.width / 2 , 380)
    self.mBgSprite:addChild(tipLabel)
    --按钮背景
    local btnsSpriteSize = cc.size(self.mBgSize.width - 150, 50)
    local btnsSprite = ui.newScale9Sprite("zsx_29.png")
    btnsSprite:setContentSize(btnsSpriteSize)
    btnsSprite:setAnchorPoint(cc.p(0.5, 0.5))
    btnsSprite:setPosition(self.mBgSize.width / 2, 300)
    self.mBgSprite:addChild(btnsSprite)
    -- -10按钮
    local minusTenBtn = ui.newButton({
        normalImage = "c_8.png",
        text = "-10",
        scale = 0.7,
        fontSize = 25,
        textColor = ColorList.ccBtnText,
        outlineColor = ColorList.ccOutline,
        outlineSize = 2,
        position = cc.p(50, btnsSpriteSize.height / 2),
        clickAction = function()
            if self.mCurNum <= 1 then 
                return
            end
            self.mCurNum = math.max(self.mCurNum - 10, 1)
            self:refreshLayer()
        end, 
    })
    btnsSprite:addChild(minusTenBtn)
    -- -1按钮
    local minusOneBtn = ui.newButton({
        normalImage = "c_8.png",
        text = TR("-1"),
        scale = 0.7,
        fontSize = 25,
        textColor = ColorList.ccBtnText,
        outlineColor = ColorList.ccOutline,
        outlineSize = 2,
        position = cc.p(130, btnsSpriteSize.height / 2),
        clickAction = function()
            if self.mCurNum <= 1 then 
                return
            end
            self.mCurNum = math.max(self.mCurNum - 1, 1)
            self:refreshLayer()
        end, 
    })
    btnsSprite:addChild(minusOneBtn)
    --当前数量输入框
    local curNumBgSpriteSize = cc.size(80, 48)
    self.mCurNumLabel = ui.newCountEditBox({
        image     = "c_63.png",
        size      = curNumBgSpriteSize,
        x         = btnsSpriteSize.width / 2,
        y         = btnsSpriteSize.height / 2,
        fontName  = _FONT_DEFAULT,
        fontSize  = 24,
        fontColor = ColorList.ccWhite,
        value     = self.mCurNum,
        minValue  = 1,
        maxValue  = function() return math.max(1, tonumber(self.mGoodsNum) or 1) end,
        onChange  = function(val)
            self.mCurNum = val
            if self.mCanGetLabel and self.mCanGetLabel.refresh then
                self.mCanGetLabel.refresh()
            end
        end,
    })
    btnsSprite:addChild(self.mCurNumLabel)
    --+1按钮
    local addOneBtn = ui.newButton({
        normalImage = "c_8.png",
        text = "+1",
        scale = 0.7,
        fontSize = 25,
        textColor = ColorList.ccBtnText,
        outlineColor = ColorList.ccOutline,
        outlineSize = 2,
        position = cc.p(295, btnsSpriteSize.height / 2),
        clickAction = function()
            if self.mCurNum >= self.mGoodsNum then 
                ui.showFlashView{text = TR("已达最大数量")}
                return
            end
            self.mCurNum = math.min(self.mCurNum + 1, self.mGoodsNum)
            self:refreshLayer()
        end, 
    })
    btnsSprite:addChild(addOneBtn)
    --+10按钮
    local addTenBtn = ui.newButton({
        normalImage = "c_8.png",
        text = "+10",
        scale = 0.7,
        fontSize = 25,
        textColor = ColorList.ccBtnText,
        outlineColor = ColorList.ccOutline,
        outlineSize = 2,
        position = cc.p(375, btnsSpriteSize.height / 2),
        clickAction = function()
            if self.mCurNum >= self.mGoodsNum then
                ui.showFlashView{text = TR("已达最大数量")}
                return
            end
            self.mCurNum = math.min(self.mCurNum + 10, self.mGoodsNum)
            self:refreshLayer()
        end, 
    })
    btnsSprite:addChild(addTenBtn)
    --可得标签
    local name = GetResourceName(self.mGoodsOutput.resourcetypeSub, self.mGoodsOutput.modelId)
    local imageStr = getDaibiImage(self.mGoodsOutput.resourcetypeSub, self.mGoodsOutput.modelId)
    local num = self.mGoodsOutput.num * self.mCurNum
    self.mCanGetLabel = ui.newLabel({
        text = string.format(TR("可得%s:  {%s}%s"), name, imageStr, NumberToBigUnit(num)),
        color = ColorList.ccWhite,
        size = 24,
        needoutline = true,
        outlineColor = ColorList.ccBlack,
        valign = ui.TEXT_ALIGN_CENTER,
    })
    self.mCanGetLabel:setPosition(self.mBgSize.width / 2 , 230)
    function self.mCanGetLabel.refresh()
        local num = self.mGoodsOutput.num * self.mCurNum
        self.mCanGetLabel:setString(string.format(TR("可得%s:  {%s}%s"), name, imageStr, NumberToBigUnit(num)))
    end
    self.mBgSprite:addChild(self.mCanGetLabel)
    --转化按钮
    local convertBtn = ui.newButton({
        normalImage = "c_76.png",
        text = TR("转化"),
        fontSize = 25,
        textColor = ColorList.ccBtnText,
        outlineColor = ColorList.ccOutline,
        outlineSize = 2,
        position = cc.p(self.mBgSize.width / 2 + 100, 150),
        clickAction = function()
            if self.mCurNum > self.mGoodsNum then 
                ui.showFlashView{text = TR("数量不足")}
                return 
            end
            self:requestConvert(self.mGoodsModelId, self.mCurNum)
        end, 
    })
    self.mBgSprite:addChild(convertBtn)
    --取消按钮
    local cancelBtn = ui.newButton({
        normalImage = "c_76.png",
        text = TR("取消"),
        fontSize = 25,
        textColor = ColorList.ccBtnText,
        outlineColor = ColorList.ccOutline,
        outlineSize = 2,
        position = cc.p(self.mBgSize.width / 2 - 100, 150),
        clickAction = function()
            self:removeFromParent()
        end, 
    })
    self.mBgSprite:addChild(cancelBtn)
end

--刷新界面
function RebirthGoodsConvertLayer:refreshLayer()
    --刷新数量标签
    self.mCurNumLabel:setString(string.format("%d", self.mCurNum))
    --刷新灵晶标签
    self.mCanGetLabel.refresh()
end
-------------网络交互---------------
--请求转化
function RebirthGoodsConvertLayer:requestConvert(modelId, num)
    LoadingWait:begin(self)
    HttpRequest("RebornInfo", "RebornGoodsRefine", {modelId, num}, function(result)
        LoadingWait:ends()
        if result and result.Status == 0 then
            result.Value.BaseGetGameResourceList = result.Value.BaseGetGameResourceList or {{}}
            if table.nums(result.Value.BaseGetGameResourceList[1] or {}) > 0 then
                ShowRewardGoods(result.Value.BaseGetGameResourceList)
            end

            if self.mCallBack then
                self.mCallBack()
            end
            self:removeFromParent()
        end
    end)
end
return RebirthGoodsConvertLayer