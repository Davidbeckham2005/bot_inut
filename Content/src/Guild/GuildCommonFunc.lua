--[[
-- 文件名：GuildCommonFunc.lua
-- 描述：公共方法
-- 创建人：zhangwei
-- 创建时间：2014.09.16
--]]
require("Config.GuildPostModel")

local Guild = {}


Guild.postIds = {34001001, 34001002, 34001003, 34001004}


--[[
-- 格式化离线时间
--]]
function Guild.outtimeFormat(time)
    time = tonumber(time) or 0
    local oneMinute = 60
    local oneHour = 60 * oneMinute
    local oneDay = 24 * oneHour
    local oneMonth = 30 * oneDay

    local text

    if time < oneMinute then
        text = ""
    elseif time < oneHour then
    text = string.format(TR("%s分钟"), math.floor(time / oneMinute))
elseif time < oneDay then
text = string.format(TR("%s小时"), math.floor(time / oneHour))
elseif time < oneMonth then
text = string.format(TR("%s天"), math.floor(time / oneDay))
else
text = string.format(TR("%s月"), math.floor(time / oneMonth))
end

return text
end



--[[
-- @return Post = {
--  ID= xx,
--  name= "",
--  access= function(auth),
--  index= function(),
-- }
--]]
function Guild.newPost(postId)
    local rawModel = GuildPostModel.items[postId] or GuildPostModel.items[34001004]
    local model = copyTable(rawModel)

    local authList = string.split(model.authIDList or "", ",")
    for i=1, #authList do
        authList[i] = tonumber(authList[i])
    end
    model.authList = authList

    -- 是否可以使用某权限
    function model:access(auth)
        for i, v in ipairs(self.authList) do
            if v == auth then
                return true
            end
        end
        return false
    end

    -- 未知：0，会长：1，副会长：2，精英：3，成员：4
    function model:index()
        local idx = 0
        for i, v in ipairs(Guild.postIds) do
            if v == self["ID"] then
                idx = i
                break
            end
        end
        return idx
    end

    return model
end


--[[
-- @param params = {
-- text= "",
-- }
-]]
function Guild.newTitleNode(params)
    local typename = type(params)
    if typename == "string" then
        params = {text= params}
    elseif typename == "nil" then
    params = NULL
end

local mountainSprite = ui.newSprite("c_72.png")
local mountainSize = mountainSprite:getContentSize()

local titleSprite = ui.newSprite("zc_13.png")
local titleSize = titleSprite:getContentSize()
titleSprite:setPosition(mountainSize.width/2, 15)
mountainSprite:addChild(titleSprite)

local titleLabel = ui.newLabel({
text= params.text,
font= _FONT_PANGWA,
size= 38,
needOutLine = true,
--outlineColor= ColorList.ccOutline,
})
titleLabel:align(display.CENTER_BOTTOM, titleSize.width/2, 5)
titleSprite:addChild(titleLabel)

return mountainSprite
end



--- 判断指定职位是否具备相应权限
-- 返回true/false
--[[
--参数
<authId>:权限Id
[postId]:职位Id

------ authId 权限Id ------
1	PostChange	职务任免
2	BuildingUp	建筑升级
3	MemberOut	人员踢出
4	MemberIn	人员审核
5	MemberInAuto	免审核
6	ReleaseNotice	发布公告
7	ReleaseDeclaration	发布宣告
-- ]]
function Guild.isHavePowerByJob(authId, postId)
    if not postId then
        postId = NetworkResData:getGuildInfo().PlayerGuildInfo.PostId
    end
    if not postId then
        return false
    end

    local PostTable = GuildPostModel.items
    if PostTable[postId] then
        local powerList = splitStrBySep(PostTable[postId].authIDList, ",")
        for i ,v in pairs(powerList) do
            if tonumber(v) == authId then
                return true
            end
        end
    end

    return false
end


return Guild
