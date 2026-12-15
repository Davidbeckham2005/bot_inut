--[[
    文件名：XzyyBuffLayer
	描述：选择BUFF加成
	创建人：黄涛（大）
	创建时间：2015.05.26
-- ]]
require("Config.BddBuffShopRelation")
local XzyyBuffLayer = class("XzyyBuffLayer", function()
    return CCLayerExtend.extend(require("Common.ModalColorLayer").new({
        --        color4B = cc.c4b(0, 0, 0, 180),
        bgImage = "xzyy_26.png",
        title = TR("选择加成"),
        closeBtnImage = "",
    }))
end)
--[[
--currentStar:当前拥有的星星
--buffInfor:选择的BUff信息
--haveBuff:已经用有的buff信息
-- ]]
function XzyyBuffLayer:ctor(currentStar,buffInfor,haveBuff)

   local bgSize = self.mBgSprite:getContentSize()
   local buffTable = BddBuffShopRelation.items

    --当前可用
   local currentStar = ui.newLabel({
        text = string.format(TR("{fbfe00}当前可用:%d{c_30.png}"),currentStar),
        size = 22,
        font = _FONT_DEFAULT,
    })
   currentStar:setPosition(cc.p( bgSize.width * 0.05,bgSize.height * 0.87))
   currentStar:setAnchorPoint(cc.p(0,0.5))
   self.mBgSprite:addChild(currentStar)


    local imageList = {"xzyy_24.png","xzyy_25.png","xzyy_23.png"}

    --ListView
    local function cellHandler(parent, index)
        local cellSize = parent:getContentSize()
        local bgSprite = cc.Sprite:create(imageList[index])
        bgSprite:setPosition(cc.p( cellSize.width * 0.5, cellSize.height * 0.5))
        parent:addChild(bgSprite)


        local buff
        for i,v in pairs(buffTable) do
            if v.ID == buffInfor[index].Id then
                buff = v
            end
        end
        --图片
        local imageName = buff.PIC..".png"

        local image = cc.Sprite:create(imageName)
        image:setPosition(cc.p(cellSize.width * 0.5,cellSize.height * 0.7))
        parent:addChild(image)

        --描述
        local miaoshu = ui.newLabel({
            text = buff.description,
            size = 22,
            font = _FONT_DEFAULT,
            needOutLine = true
        })
        miaoshu:setPosition(cc.p( cellSize.width * 0.5,cellSize.height * 0.35))
        parent:addChild(miaoshu)


        local xiaohaoStar = ui.newLabel({
            text = "{000000}"..tostring(buffInfor[index].NeedStars or (buff and buff.needStars) or 0),
            size = 22,
            font = _FONT_DEFAULT,
        })
        xiaohaoStar:setPosition(cc.p( cellSize.width * 0.56,bgSize.height * 0.082))
        parent:addChild(xiaohaoStar)

    end
    local selectBuffId = 0
    local listview = ui.newListView({
        direction= "horizontal",
        viewSize= cc.size(bgSize.width * 0.95, bgSize.height * 0.6),
        itemSize= cc.size(bgSize.width * 0.31, bgSize.height * 0.5),
        itemCount = 3,
        cellHandler= cellHandler,
        tapHandler= function(listview, event, index)
            local cell = listview:getItemAtIndex(index - 1)
            if self.mSelectKuang then
                self.mSelectKuang:removeFromParent()
                self.mSelectKuang = nil
            end
            self.mSelectKuang = cc.Sprite:create("xzyy_35.png")
            cell:addChild(self.mSelectKuang)
            self.mSelectKuang:setPosition(cc.p(bgSize.width * 0.31 * 0.5, bgSize.height * 0.5 * 0.5))

            local seletTag = cc.Sprite:create("xzyy_36.png")
            self.mSelectKuang:addChild(seletTag)
            seletTag:setPosition(cc.p(self.mSelectKuang:getContentSize().width * 0.15, self.mSelectKuang:getContentSize().height * 0.9))
            selectBuffId = buffInfor[index].Id
        end,
    })
    listview:setPosition(cc.p(bgSize.width * 0.03, bgSize.height * 0.29))
    self.mBgSprite:addChild(listview)
    listview:reloadData()
    listview:setBounceEnabled(false)

    --当前加成
    for i ,v in pairs(haveBuff) do
        local name
        for j,v2 in pairs(FightattrName) do
            if j == v.FightattrId then
                name = v2
            end
        end

        local buff
        if v.FightattrId < 300 then
            buff = ui.newLabel({
                text = name..string.format("{06ff00}+%d", v.AddValue),
                size = 22,
                font = _FONT_PANGWA,
                needOutLine = true
            })
        else
            buff = ui.newLabel({
                text = name..string.format("{06ff00}+%d%s",math.ceil(v.AddValue / 100),"%"),
                size = 22,
                font = _FONT_PANGWA,
                needOutLine = true
            })
        end
        buff:setPosition(cc.p( bgSize.width * (0.05 +  (i - 1) % 4 * 0.23) , bgSize.height * (0.24 - (math.floor((i-1)/4)) * 0.06)))
        buff:setAnchorPoint(cc.p(0,0.5))
        self.mBgSprite:addChild(buff)

    end

    --继续挑战按钮
    local button = ui.newButton({
        text = TR("继续挑战"),
        normalImage   = "c_7.png",
        clickAction = function()
            if selectBuffId == 0 then
                ui.showFlashView({parent = self, text = TR("请选择属性加成！")})
                return
            end
            self:requestAddBuff(selectBuffId)
        end,
    })
    button:setPosition(cc.p(bgSize.width * 0.5, bgSize.height * 0.08))
    self.mBgSprite:addChild(button)

end

function XzyyBuffLayer:requestAddBuff(buffId)
    LoadingWait:begin(self)
    HttpRequest("BddInfo","SelectBuff", {buffId}, handler(self, self.responseAddBuff))
end

function XzyyBuffLayer:responseAddBuff(event)
    LoadingWait:ends()
    if event and event.Status == 0 then
        self:getParent():alterBuffInfor(event.Value.BuffInfo, event.Value.Info.FAP, event.Value.Info.CanUseStarCount, event.Value.NodeInfo)
        self:removeFromParent()
    end
end

return XzyyBuffLayer
