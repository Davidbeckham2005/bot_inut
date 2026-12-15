--[[
    filename: TalkLoader.lua
    description: 读取新手引导对话配置数据
    date: 2015.10.10

    author: 杨科
    email:  h3rvgo@gmail.com
-- ]]

local TalkLoader = {}

--[[
将地图数据加载为链表格式：
{
    action = "map", -- 第一个动作
    data = {...},
    next = {
        action = "xxx", -- 第二个动作
        data = {...},
        next = {
            ...
        },
    },
}
--]]
function TalkLoader:load(map, cur_head_ptr)
    if type(map) == "string" or type(map) == "number" then
        local map_name = string.format("Guide.Talk.%s", map)
        map = clone(require(map_name))
        package.loaded[map_name] = nil
    end

    -- 获取唯一字段作为事件名
    local get_action_name = next

    -- 数据"指针"
    local tail_ptr

    -- 逆序遍历事件，生成链表
    for i = #map, 1, -1 do
        local v = map[i]
        local act = get_action_name(v) -- 获取动作名
        if act then
            local data = v[act] -- 数据

            -- 找到self.load_xxx
            local proc_name = "load_" .. act
            local proc = self[proc_name]

            -- 分支尾"指针"
            if proc then
                -- 加载数据
                data = proc(self, data, cur_head_ptr)
            end

            -- 链表节点
            local link_node = {
                action = act,
                data   = data,
            }

            if not tail_ptr then
                tail_ptr = link_node
            end
            if act ~= "pick" then
                link_node.next = cur_head_ptr
            end
            cur_head_ptr = link_node
        end
    end

    -- 返回首指针和尾指针
    return cur_head_ptr, tail_ptr
end

-- 预创建主将
function TalkLoader:load_heroCreate(data)
    local result = {}
    for k, heroID in ipairs(data) do
        if not heroID or heroID == 0 then
            -- 主角
            if NetworkResData:getPlayerInfo().Gender == 1 then -- (男0,女1)
                heroID = 12010004 -- 主角女ID
            else
                heroID = 12010001 -- 主角男ID
            end
        end

        result[k] = heroID
    end

    return result
end

-- 主将入
function TalkLoader:load_heroIn(data)
    for _, v in ipairs(data) do
        v.origin = true
        if v.heroID == 0 then
            -- 主角
            if NetworkResData:getPlayerInfo().Gender == 1 then -- (男0,女1)
                v.heroID = 12010004 -- 主角女ID
            else
                v.heroID = 12010001 -- 主角男ID
            end
            v.name = NetworkResData:getPlayerInfo().PlayerName
        else
            -- 非主角
            if not v.name or v.name == "" then
                v.name = ConfigFunc:getHeroName(v.heroID)
            end
            if not v.name or v.name == "" then
                v.name = v.tag or ""
            end
        end
    end

    return data
end

-- 解析对话数据
function TalkLoader:load_talk(data)
    local gender = NetworkResData:getPlayerInfo().Gender
    if data.sound1 and (gender == 1) then -- (男0,女1)
        data.sound = data.sound1
        data.sound1 = nil
    end

    if data.text1 and (gender == 1) then
        data.text = data.text1
        data.text1 = nil
    end

    -- 替换主角名
    if data.text then
        data.text = string.gsub(data.text, "?=@",
            string.format("%s{664235}", NetworkResData:getPlayerInfo().PlayerName))
    end

    if not NetworkResData:moduleIsOpenInServer(ModuleSub.eDubbing) then   --服务器开关控制配音
        local AudioLength = require("Guide.AudioLength")
        if data.sound then
            data.delay = AudioLength and AudioLength[data.sound]
        end
        data.sound = nil
    end

    return data
end

function TalkLoader:load_textBD(data)
    return self:load_talk(data)
end

-- 选择
function TalkLoader:load_pick(data, cur_head_ptr)
    local result = {tips = data.tips, effect = data.effect}
    for i, v in ipairs(data) do
        local head, tail = self:load(v.next, cur_head_ptr)

        result[i] = {
            action = "__pick__",
            next   = head,
            giftID = v.pickID or v.giftID,
            text   = v.text,  -- 选项上的文字
        }

        tail.next = cur_head_ptr
    end
    return result
end

return TalkLoader
