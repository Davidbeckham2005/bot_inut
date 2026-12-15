--[[
filename: FollowWeChatLayer.lua
description: 精彩活动->关注微信
date: 2015.08.06

author: 杨科
email:  h3rvgo@gmail.com
-- ]]

local Ctrl = require("Common.Ctrl")

local FollowWeChatLayer = class("FollowWeChatLayer", function(params)
return ui.newSprite(params.background)
end)


function FollowWeChatLayer:ctor(params)
    -- 检查需要关注哪些公众帐号
    local platfomrInstance = IPlatform:getInstance()
    local followList = {
    ["Wechat"] = {icon = "jchd_13.png",},
    }
    for k, item in pairs(followList) do
        local followType = platfomrInstance:getConfigItem(string.format("follow_%s", k))
        if followType and (followType == "Uid" or followType == "UserName") then
            local account = platfomrInstance:getConfigItem(string.format("f_%s_%s", k, followType))
            item["Platform"] = k
            item[followType] = account
        else
        followList[k] = nil
    end
end
end


return FollowWeChatLayer
