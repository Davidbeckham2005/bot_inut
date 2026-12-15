--[[
文件名：CDKExchangeLayer
描述：精彩活动－礼品兑换
创建人：liaoyuangang
创建时间：2015.12.04
-- ]]


local Ctrl = require("Common.Ctrl")

local CDKExchangeLayer = class("CDKExchangeLayer", function(params)
return ui.newSprite(params.background)
end)


function CDKExchangeLayer:ctor(params)
    self.params = params

    self:initUI()
end


function CDKExchangeLayer:initUI()
    local parent = self
    local parentSize = parent:getContentSize()

    -- 礼品码输入框
    self.mCodeEditbox = ui.newEditBox({
    image= "null.png",
    size = cc.size(450, 50),
    fontSize = 28,
    fontColor= ColorList.ccBlack,
    listener = function(event, sender)
end,
})
self.mCodeEditbox:setAnchorPoint(cc.p(0,0.5))
self.mCodeEditbox:setPosition(cc.p(455, 195))
parent:addChild(self.mCodeEditbox)

-- 领取按钮
local obtainButton = ui.newButton({
normalImage= "c_7.png",
text= TR("立即领取"),
clickAction= function()
local rawCode = tostring(self.mCodeEditbox:getText() or "")
local code = rawCode:gsub("[^%a%d_%-]", "")
if #code > 0 then
    self:requestActiveGift(code)
else
    if #string.trim(rawCode) > 0 then
        ui.showFlashView(TR("邀请码无效"))
    else
        ui.showFlashView(TR("请输入邀请码"))
    end
end
end,
})
obtainButton:setPosition(650, 110)
parent:addChild(obtainButton)
end

-- 领取激活码网络请求
function CDKExchangeLayer:requestActiveGift(code)
    self.params.parent:newRequest({
    module= "ActiveGift",
    method= "ActiveGift",
    data= {code},
    callback= self.handleActiveGift,
    context= self,
    })
end

function CDKExchangeLayer:handleActiveGift(ok, content)
    if not ok then
        return
    end

    -- 给平台设置礼品码兑换的统计信息
    local codeTable = {Type = "GiftCode",
    Code = tostring(self.mCodeEditbox:getText() or ""):gsub("[^%a%d_%-]", ""),}
    IPlatform:getInstance():cpInfo(json.encode(codeTable))
    dump(codeTable, "Call IPlatform cpInfo GiftCode:")

    if self.params and type(self.params.updateHandler) == "function" then
        pcall(self.params.updateHandler)
    end
    pcall(Ctrl.showRewardList, content)
    ui.showFlashView(TR("领取成功"))
end

return CDKExchangeLayer
