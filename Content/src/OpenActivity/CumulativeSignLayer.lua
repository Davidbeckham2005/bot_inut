--[[
文件名：CumulativeSignLayer
描述：精彩活动中的累计签到页面
创建人：liaoyuangang
创建时间：2014.06.20
-- ]]


-- 缓存玩家累计签到数据记录(为了确保在游戏登录期间只向服务器有且获取一次数据，应该用登录游戏服务器Session标识当前的数据)
local cumulativeSignData = {}

--
local CumulativeSignLayer = class("CumulativeSignLayer", function()
return display.newLayer()
end)

--- 控件显示在 CCRect(0, 0, contentSize.width, contentSize.height) 这个区域内
--[[
-- 参数
contentSize: 显示区域大小, 原型为CCSize
]]
function CumulativeSignLayer:ctor(contentSize)
    self.mContentSize = contentSize

    -- 创建与累计签到数据无关的控件
    local tempLabel = CCLabelTTF:create(TR("累计签到页面"), _FONT_DEFAULT, 30)
    tempLabel:setPosition(ccp(self.mContentSize.width / 2, self.mContentSize.height / 2))
    tempLabel:setColor(ccc3(0, 0, 255))
    self:addChild(tempLabel)

    -- Todo

    -- 创建与累计签到数据相关的控件
    self.mLoginSession = NetworkResData:getPlayerInfo().Session -- 本次登录游戏服务器的Session
    if not cumulativeSignData[self.mLoginSession] then  -- 说明本次登录没有获取过累计签到数据
        cumulativeSignData = {}
        self:getCumulativeSignRequest()
    else
    self:createSignDataControl()
end
end

-- 创建与累计签到缓存数据相关的空间
function CumulativeSignLayer:createSignDataControl()
    -- todo
end

-- 获取玩家累计签到的数据请求
--[[
-- 累计签到数据的格式为:
-- Todo
]]
function CumulativeSignLayer:getCumulativeSignRequest()
    --    LoadingWait:begin(self)    --
    --    HttpRequest("", "", {}, function(event)
    --        LoadingWait:ends()
    --        local retVal = HttpResponse(event)
    --        if retVal and retVal.Status == 0 then
    --            cumulativeSignData[self.mLoginSession] = retVal.Value
    --            self:createSignDataControl()
    --        end
    --    end)
end

return CumulativeSignLayer
