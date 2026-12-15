--[[
    文件名：BecomeStrongLayer
	描述： 我要变强
	创建人：黄涛（大）
	创建时间：2015.07.29
-- ]]
require "Config.StrongModel"
local BecomeStrongLayer = class("BecomeStrongLayer", function()
--    local bgSize = ui.getImageSize("c_43.png")
    return CCLayerExtend.extend(require("Common.ModalColorLayer").new({
        --        color4B = cc.c4b(0, 0, 0, 180),
        bgImage = "c_181.png",
        closeBtnImage = "c_15.png",
        title = TR("我要变强"),
        --        closeBtnPos = cc.p(bgSize.width, bgSize.height)
    }))
end)

function  BecomeStrongLayer:ctor()

    self.mSpriteFrame = {}
    local fu = cc and cc.FileUtils and cc.FileUtils:getInstance()
    if fu and type(fu.getValueMapFromFile) == "function" then
        local ok, map = pcall(fu.getValueMapFromFile, fu, "homeNaviBtn.plist")
        if ok and type(map) == "table" then
            self.mSpriteFrame = map
        end
    end
    local sfc = cc and cc.SpriteFrameCache and cc.SpriteFrameCache:getInstance()
    if sfc then
        pcall(sfc.addSpriteFrames, sfc, "homeNaviBtn.plist")
    end

    local tempData = clone(StrongModel.items)
    self.mStrongData = tempData[1]
    self.mMoneyData = tempData[3]
    self.mLevelData = tempData[2]

    -- 按星级排序
    for _, v in ipairs(tempData) do
        table.sort(v, function(a, b)
            return a.recommendStar > b.recommendStar
        end)
    end

    --创建ListView
    self:createListView()

--    for i, v in ipairs(tempData) do
--        dump(v.category)
--        if v.category == 1 then
--            table.insert(self.mStrongData, v)
--        elseif v.category == 2 then
--            table.insert(self.mLevelData, v)
--        elseif v.category == 3 then
--            table.insert(self.mMoneyData, v)
--        end
--    end
--    dump(self.mStrongData)
--    dump(self.mLevelData)
--    dump(self.mMoneyData)
    --tableLayer
    local function cellOfPage(parent, idx)
        if idx == 1 then
            self:createItems(self.mStrongData)
        elseif idx == 2 then
            self:createItems(self.mLevelData)
        elseif idx == 3 then
            self:createItems(self.mMoneyData)
        end
    end

    self.mTabLayer = require("Common.TabView").new({
        normalImage = "c_10.png",
        selectedImage = "c_9.png",
        cellSize  = cc.size(0, 0),
        default = 1,
        isVert = false,
        tabList = {
            { x = 50, y = 0, text = TR("{sy_92.png}变强")},
            { x = 220, y = 0, text = TR("{db_1101.png}升级")},
            { x = 390, y = 0, text = TR("{db_1112.png}赚钱")},
        },
        cellHandler = cellOfPage,
        changedHandler = function()
        end
    })
    self.mTabLayer:setPosition(cc.p(0, 310))
    self.mBgSprite:addChild(self.mTabLayer)

    self.mBbgSize = self.mBgSprite:getContentSize()

    --横线
    local lineSprite = cc.Sprite:create("c_19.png")
    lineSprite:setPosition(cc.p(self.mBbgSize.width * 0.4, self.mBbgSize.height * 0.72))
    self.mBgSprite:addChild(lineSprite)

    --下滑箭头
    local jiantou = cc.Sprite:create("c_35.png")
    jiantou:setPosition(cc.p(self.mBbgSize.width * 0.5, self.mBbgSize.height * 0.02))
    self.mBgSprite:addChild(jiantou)


end

function BecomeStrongLayer:createListView()
    --奖励的listiew
    self.mListView = ccui.ListView:create()
    self.mListView:setContentSize(cc.size(self.mBgSize.width * 0.95, self.mBgSize.height * 0.65))
    self.mListView:setPosition(cc.p(self.mBgSize.width * 0.02, self.mBgSize.height * 0.05))
    self.mListView:setDirection(ccui.ScrollViewDir.vertical)
    self.mListView:setTouchEnabled(true)
    self.mListView:setBounceEnabled(true)
    self.mBgSprite:addChild(self.mListView)
end

function BecomeStrongLayer:createItems(data)
    if self.mListView then
        self.mListView:removeAllItems()
    end




    for i = 1, math.ceil(#data/2) do
        local cellSize = cc.size(self.mBgSize.width * 0.95, self.mBgSize.width * 0.19)
        local cell = ccui.Layout:create()
        cell:setContentSize(cellSize)

        for j = 1, 2 do

            if (i-1)*2 + j > #data then
                return
            end

            local tempData = data[ (i-1)*2 + j]
            --底图
            local huiBgSprite = cc.Sprite:create("sy_93.png")
            huiBgSprite:setScaleX(6.4)
            huiBgSprite:setScaleY(3.3)
            huiBgSprite:setPosition(cc.p(cellSize.width * (0.25 + (j-1) * 0.5), cellSize.height * 0.5))
            cell:addChild(huiBgSprite)
            --图标
            local tempCard
            if tempData.pic and tempData.pic ~= "" then
                local frameKey = tempData.pic .. ".png"
                local sfc = cc and cc.SpriteFrameCache and cc.SpriteFrameCache:getInstance()
                local inPlist = (type(self.mSpriteFrame) == "table" and type(self.mSpriteFrame["frames"]) == "table" and self.mSpriteFrame["frames"][frameKey])
                    or (sfc and pcall(function() return sfc:getSpriteFrame(frameKey) ~= nil end) and sfc:getSpriteFrame(frameKey) ~= nil)
                if inPlist then
                    if sfc then pcall(sfc.addSpriteFrames, sfc, "homeNaviBtn.plist") end
                    tempCard = cc.Sprite:createWithSpriteFrameName(frameKey)
                end
                if not tempCard then
                    tempCard = cc.Sprite:create(frameKey)
                end

                if tempCard then
                    tempCard:setPosition(cc.p(cellSize.width * ( 0.12 + (j-1) * 0.5), cellSize.height * 0.5))
                    tempCard:setScale(0.8)
                    cell:addChild(tempCard)
                end
            end

            --推荐二字
            local tuijian = ui.newLabel{
                text = TR("推荐:"),
                size = 24,
                needOutLine = true,
                font = _FONT_PANGWA,
            }
            tuijian:setPosition(cc.p(cellSize.width *  (0.21 + (j-1) * 0.5), cellSize.height * 0.78))
            cell:addChild(tuijian)

            --推荐星星(五颗)
            for k = 1, 5 do
                local star
                if k <= tempData.recommendStar then
                    star = cc.Sprite:create("star1.png")
                else
                    star = cc.Sprite:create("star2.png")
                end
                star:setPosition(cc.p(cellSize.width * ( 0.28 + (j-1) * 0.5 +(k-1) * 0.042),cellSize.height * 0.78))
                star:setScale(0.7)
                cell:addChild(star)
            end

            --前往
            local goButton = ui.newButton({
                normalImage = "c_8.png",
                text = TR("前往"),
                clickAction = function()
                    local isOpen, retInfo = NetworkResData:modulePlayerIsOpen(tempData.moduleID)
                    if not isOpen then
                        return ui.showFlashView{parent = self, text = retInfo.openMessage, }
                    end

                    ShowSubModule({
                        subModuleId = tempData.moduleID,

                    })

                end
            })
            goButton:setPosition(cc.p(cellSize.width *  (0.35 + (j-1) * 0.5), cellSize.height * 0.4))
            cell:addChild(goButton)

        end

        self.mListView:pushBackCustomItem(cell)
    end
end

return BecomeStrongLayer
