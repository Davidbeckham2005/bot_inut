--[[
    文件名：GemLevelUpLayer
	描述：
	创建人：黄涛（大）
	创建时间：2016.01.23
-- ]]

local pageRow = 4
local pageColumn = 3

local GemLevelUpLayer = class("HeroInforLayer", function(pargrams)
    return CCLayerExtend.extend(require("Common.ModalColorLayer").new({
        --        color4B = cc.c4b(0, 0, 0, 180),
        bgImage = "c_36.png",
        closeBtnImage = "c_15.png",
        onCloseCallback = function()
            if pargrams and pargrams.callBack then
                pargrams.callBack()
            end
        end,
        title = TR("宝石升级")
    }))
end)
--[[
--gemData:宝石数据
--callBack:回调函数
-- ]]
function GemLevelUpLayer:ctor(pargrams)
    self.mGemData = pargrams and pargrams.gemData
    self.mCallBack = pargrams and pargrams.callBack
    local bgSize = self.mBgSprite:getContentSize()

    --标题
    local title = cc.Sprite:create("c_20.png")
    self.mBgSprite:addChild(title)
    title:setPosition(cc.p(bgSize.width * 0.5, bgSize.height * 0.85))

    local mountain = cc.Sprite:create("c_72.png")
    mountain:setPosition(cc.p(self.mBgSprite:getContentSize().width / 2, self.mBgSprite:getContentSize().height * 0.9))
    self.mBgSprite:addChild(mountain)

    --背景图
    local bgSprite = cc.Sprite:create("yl_33.png")
    self.mBgSprite:addChild(bgSprite)
    bgSprite:setPosition(cc.p(bgSize.width * 0.5, bgSize.height * 0.4))

    --按钮
    local buttonInfor ={
--        {
--            normalImage   = "c_7.png",
--            text = TR("自动选择"),
--            fontSize = 28,
--            textColor = ColorList.ccWhite,
--            outlineColor = ColorList.ccOutline,
--            anchorPoint = cc.p(0.5, 0),
--            clickAction = function()
--            end,
--            position = cc.p(320, 50),
--        },
        {
            normalImage   = "c_7.png",
            text = TR("升级"),
            fontSize = 28,
            textColor = ColorList.ccWhite,
            outlineColor = ColorList.ccOutline,
            anchorPoint = cc.p(0.5, 0),
            clickAction = function()
                self:requestLevelUp()
            end,
            position = cc.p(800, 50),
        }
    }

    for key, item in pairs(buttonInfor) do
        local pButton = ui.newButton(item)
        self.mBgSprite:addChild(pButton)
    end

    --提示语
    local tishiLable = ui.newLabel({
        text = TR("升级需要消耗同等级同部位的3个灵石"),
        size = 24,
        needShadow = true
    })
    tishiLable:setPosition(cc.p(320, 70))
    self.mBgSprite:addChild(tishiLable)

    self.mInforNode = cc.Node:create()
    self.mBgSprite:addChild(self.mInforNode)

    self:getInitData()
    self:createPageView()
    self:createInfor()
    self.mSelectList = {}
end

function GemLevelUpLayer:createPageView()
    local createCellView = function(cell, page)
        for i = 1, pageRow  * pageColumn do
            if (page - 1) * pageRow  * pageColumn + i <= #self.mCellList then
                local cellInfor = self.mCellList[(page - 1) * pageRow  * pageColumn + i]

                local cellNum = math.max(1, tonumber(cellInfor.Num) or 1)
                local cardAttrs = {CardShowAttr.eBorder, CardShowAttr.eLevel}
                if cellNum > 1 then
                    table.insert(cardAttrs, CardShowAttr.eNum)
                end
                local card, cardInfor = createCardNode({
                    resourceTypeSub = ResourcetypeSub.eGem,
                    modelId =  cellInfor.ModelId,
                    cardShowAttrs = cardAttrs,
                    instanceData = cellInfor ,
                })
                card:setPosition(cc.p(50 + 112 * ((i-1) % pageRow), 300 - 115 * (math.ceil(i / pageRow) - 1)))
                cell:addChild(card)
            else
            end
        end
    end

    --创建pageview
    self.pageView = require("Common.PageView").new{
        pageSize = cc.size(450, 380),
        numberHandler = function()
            return self.mCellList and #self.mCellList > 0 and math.ceil(#self.mCellList / pageRow / pageColumn) or 1
        end ,
        cellHandler = createCellView,
        changedHandler = function() end,
    }
    self.pageView:setAnchorPoint(cc.p(0, 0))
    self.pageView:setPosition(110, 110)
    self.mBgSprite:addChild(self.pageView)
end

function GemLevelUpLayer:getInitData()
    self.mCellList = {}
    local unattleGemList = NetworkResData:getGemList({unbattle = true})

    --相同模型Id
    for i, v in pairs(unattleGemList) do
        if v.ModelId == self.mGemData.ModelId and v.Id  then
            table.insert(self.mCellList, v)
        end
    end

    if self.mTishi then
        if #self.mCellList == 0 then
            self.mTishi:setVisible(true)
        else
            self.mTishi:setVisible(false)
        end
    else
        if #self.mCellList == 0 then
            self.mTishi = ui.newLabel({
                text = TR("暂无升级材料"),
                size = 26,
                font = _FONT_TITLE,
                needOutLine = true
            })
        self.mTishi:setPosition(cc.p(300,350))
        self.mBgSprite:addChild(self.mTishi)
        end 

    end

    -- if #self.mCellList == 0 then
    --     if 
    --             self.mTishi = ui.newLabel({
    --     text = gemTable.name,
    --     size = 26,
    --     font = _FONT_TITLE,
    --     needOutLine = true
    -- })
    -- tishi:setPosition(cc.p(bgSize.width * 0.7,bgSize.height * 0.7))
    -- tishi:setColor(GetColorByQuality(gemTable.quality, 1))
    -- self.mInforNode:addChild(nameLable)
    -- end
end

function GemLevelUpLayer:createInfor()
    if self.mInforNode then
        self.mInforNode:removeAllChildren()
    end
    local gemTable = GemModel.items[self.mGemData.ModelId]
    if not gemTable then
        return
    end

    local bgSize = self.mBgSprite:getContentSize()
    --创建头像
    local card = createCardNode({resourceTypeSub = ResourcetypeSub.eGem, modelId = self.mGemData.ModelId,})
    self.mInforNode:addChild(card)
    card:setPosition(cc.p(bgSize.width * 0.7,bgSize.height * 0.55))
    --名字
    local nameLable = ui.newLabel({
        text = gemTable.name,
        size = 26,
        font = _FONT_TITLE,
        needOutLine = true
    })
    nameLable:setPosition(cc.p(bgSize.width * 0.7,bgSize.height * 0.7))
    nameLable:setColor(GetColorByQuality(gemTable.quality, 1))
    self.mInforNode:addChild(nameLable)

    --属性
    local strList = {}
    table.insert(strList, string.format(TR("等级: {ff8800}+%d"), gemTable.LV))
    local temp = splitStrBySep(gemTable.attrStr, ",")
    for i,v in pairs(temp) do
        local temp = splitStrBySep(v, "|")
        local str = FightattrName[tonumber(temp[1])]..": {ff8800}+"..temp[2]
        table.insert(strList,str)
    end

    for  i, v in pairs(strList) do
       local label = ui.newLabel({
           text = v,
           size = 24,
       })
       label:setPosition(cc.p(bgSize.width * 0.53, 230 - (i - 1) * 30))
       label:setAnchorPoint(cc.p(0,0.5))
       self.mInforNode:addChild(label)
    end

    --中间箭头
    local jiantou = cc.Sprite:create("c_35.png")
    jiantou:setRotation(-90)
    self.mInforNode:addChild(jiantou)
    jiantou:setPosition(cc.p(bgSize.width * 0.7, 200))

    local strList = {}
    local tempTable2 = GemModel.items[self.mGemData.ModelId + 1]
    if not tempTable2 then
        return
    end
    table.insert(strList,string.format(TR("等级: {06ff00}+%d"), tempTable2.LV))
    local temp = splitStrBySep(tempTable2.attrStr, ",")
    for i,v in pairs(temp) do
        local temp = splitStrBySep(v, "|")
        local str = FightattrName[tonumber(temp[1])]..": {06ff00}+"..temp[2]
        table.insert(strList,str)
    end

    for  i, v in pairs(strList) do
        local label = ui.newLabel({
            text = v,
            size = 24,
        })
        label:setPosition(cc.p(bgSize.width * 0.78, 230 - (i - 1) * 30))
        label:setAnchorPoint(cc.p(0,0.5))
        self.mInforNode:addChild(label)
    end

end

function GemLevelUpLayer:requestLevelUp()
    if self.mWaitRequest then
        return
    end
    local targetId = self.mGemData and self.mGemData.Id
    local tempList = {}
    local remaining = 3
    for _, row in ipairs(self.mCellList or {}) do
        local available = math.max(1, tonumber(row.Num) or 1)
        if row.Id == targetId then
            available = available - 1
        end
        local take = math.min(remaining, math.max(0, available))
        for _ = 1, take do
            table.insert(tempList, row.Id)
        end
        remaining = remaining - take
        if remaining <= 0 then
            break
        end
    end
    if remaining > 0 then
        ui.showFlashView({parent = self, text = TR("材料不足！")})
        return
    end
    table.insert(tempList, targetId)
    self.mWaitRequest = true

    LoadingWait:begin(self)
    HttpRequest("Gem", "GemCompose", {tempList}, function(retVal)
        LoadingWait:ends()
        self.mWaitRequest = false
        if not retVal or retVal.Status ~= 0 then
            return
        end
        -- Universal Stack: HttpClient already merged Avatar.GemInfo (fodder decrement/delete + output stack)
        local gem = retVal.Value and retVal.Value.Gem
        local updatedGem = gem and NetworkResData:getGem(gem.Id)
        if not updatedGem and gem then
            NetworkResData:modifyGemItem(gem)
            updatedGem = NetworkResData:getGem(gem.Id) or gem
        end
        if not updatedGem then
            return
        end
        self.mGemData = updatedGem

        local callFunc = function()
            self:createInfor()
            self:getInitData()

            if self.pageView then
                self.pageView:reloadData(nil, true)
            end
            self.mLockLayer:removeFromParent()
            ui.showFlashView(TR("升级成功！"))
        end
        --播放特效
         self.mLockLayer = require("Common.ModalColorLayer").new({
            bgImage = "",
            color4B = cc.c4b(0, 0, 0, 0),
            closeBtnImage = ""
        })
        display.getRunningScene():addChild(self.mLockLayer)
        local bgSize = self.mBgSprite:getContentSize()

        playEffect("sound_zb_jinjie.mp3")
        ui.newEffect({
            parent = self.mInforNode,
            effectName = "effect_ui_jinglianjinjie",
            animation= "texiao",
            position = cc.p(bgSize.width * 0.7, bgSize.height * 0.55),
            endRelease = true,
            endListener = function()
                callFunc()
            end,
        })

    end)
end


return  GemLevelUpLayer