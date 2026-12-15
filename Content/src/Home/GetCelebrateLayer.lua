--[[
文件名：GetRedBagLayer
描述：组队邀请界面
创建人：黄涛（大）
创建时间：2016.02.27
-- ]]


local GetRedBagLayer = class("GetRedBagLayer", function()
return CCLayerExtend.extend(require("Common.ModalColorLayer").new{
bgImage = "c_43.png",
title = TR("普天同庆"),
closeBtnImage = "c_15.png",
onCloseCallback = function(self)
self:removeFromParent()
end
})
end)

function GetRedBagLayer:ctor(celebrateInfo)
    self.mCelebrateInfor = NetworkResData:getCelebrateInfor()
    self:createListView()
    self:createItems()
end

function GetRedBagLayer:createListView()
    self.mListView = ccui.ListView:create()
    self.mListView:setContentSize(cc.size(460, 360))
    self.mListView:setPosition(cc.p(70, 70))
    self.mListView:setDirection(ccui.ScrollViewDir.vertical)
    self.mListView:setTouchEnabled(true)
    self.mListView:setBounceEnabled(true)
    self.mBgSprite:addChild(self.mListView)
end

function GetRedBagLayer:createItems()
    self.mListView:removeAllItems()


    for i, v in ipairs(self.mCelebrateInfor) do

        local cellSize = cc.size(440, 130)
        local cell = ccui.Layout:create()
        cell:setContentSize(cellSize)

        local bgSprite = cc.Sprite:create("zdfb_13.png")
        bgSprite:setPosition(cc.p(220,65))
        cell:addChild(bgSprite)

        --加入提示语
        local label = ui.newLabel({
        text = v.PlayerName..TR("单笔充值达到了648, 发送了普天同庆红包"),
        size = 26,
        color = ColorList.ccGreen,
        font = _FONT_DEFAULT,
        needShadow = true,
        dimensions = cc.size(320, 0),
        })
        label:setAnchorPoint(cc.p(0, 1))
        label:setPosition(cc.p(10, 90))
        bgSprite:addChild(label)

        --加入按钮
        local button = ui.newButton(
        {
        normalImage =  "c_50030.png",
        text = TR("点击开抢"),
        fontSize = 24,
        position = (cc.p(385, 56)),
        clickAction = function()
        self:requestRedBag(v.WechatGiftBagId)
    end,
    }
    )
    button.mTitleLabel:setPositionY(button.mTitleLabel:getPositionY() - 40)
    bgSprite:addChild(button)

    self.mListView:pushBackCustomItem(cell)
end
end


--领取普天同庆
function GetRedBagLayer:requestRedBag(Id)

    LoadingWait:begin(self)
    HttpRequest("WechatGiftBagRecord","GetWechatGiftBag", {Id}, function(event)
    LoadingWait:ends()
    if event and event.Status == 0 then
        local win = false
        if event.Value.WechatGiftBagError == 0 then       --成功领取
            win = true
            NetworkResData:deleteOneCelebrate(Id)
        elseif event.Value.WechatGiftBagError == -7103 then          --领取失败,但是红包还在
        win = false
    elseif event.Value.WechatGiftBagError == -7104 then          --彻底领取完了
    win = false
    NetworkResData:deleteOneCelebrate(Id)
end

local layer = require("Home.ShowRedBagLayer").new(win)
self:getParent():addChild(layer)
self:removeFromParent()
end

end)


end

return GetRedBagLayer


