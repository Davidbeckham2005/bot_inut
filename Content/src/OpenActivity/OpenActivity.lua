--[[
--    文件名：OpenActivity.OpenActivity.lua
--    描述：开服活动模块
--    创建人：肖湘
--    创建时间：2014-08-21
--]]

local OpenActivity = {}

--保存本地数据,奖励的id
local data


--弹出UI界面Layer
function OpenActivity:popup(param)
    --require("OpenActivity.OpenActivityLayer").new(data)
    self:requestServers(param)
end

--向服务器请求数据
function OpenActivity:requestServers(param)
    local layer = require("OpenActivity.OpenActivityLayer").new(data,param)
    --在本场景上显示一个等待图标，以屏蔽用户操作及提示用户等待
    --LoadingWait:begin()
    --获取奖励数据
    --[[HttpRequest("EarlytaskFinishRecord", "GetEarlytaskList", nil,
    function(response)
    LoadingWait:ends()
    local retVal = response
    if retVal and retVal.Status == 0 then
        data = retVal.Value
        for k,v in pairs(data.EarlytaskList) do
            --黄涛
            if v.EarlyTaskModelId == 2623 then
                if v.ReachedNum > 7 then
                    LocalData:setLoginStatus(8)
                else
                local temp = 0
                for i, v2 in pairs(v.RewardList) do
                    if v2.Status == 2 then
                        temp = v2.NeedReachedNum > temp and v2.NeedReachedNum or temp
                    end
                end
                LocalData:setLoginStatus(temp, v.ReachedNum > temp)
            end
        end
    end
    --require("OpenActivity.OpenActivityLayer").new(data,param)
    layer.data = data
    if not layer.init and layer.finish then
        layer:uiInit()
    end
end
end)]]

end

--向服务器请求领取奖励
function OpenActivity:drawAward(OpenActivityModelId, NeedReachedNum, callBack)
    --在本场景上显示一个等待图标，以屏蔽用户操作及提示用户等待
    LoadingWait:begin()
    --获取奖励数据
    HttpRequest("EarlytaskFinishRecord", "DrawEarlytaskGift", {OpenActivityModelId,NeedReachedNum},
    function(response)
    LoadingWait:ends()
    local retVal = response
    local result = callBack and callBack(response)
end)


end





return OpenActivity
