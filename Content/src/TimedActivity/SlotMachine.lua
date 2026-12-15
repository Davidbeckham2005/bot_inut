--[[
-- 文件名：SlotMachine.lua
-- 描述：老虎机模型
-- 创建人：杨科
-- 创建时间：2015.05.27
--]]

-- 老虎机参数
local SlotMachine = class("SlotMachine", {})

--[[
params:
{
[nodeSize] = cc.size(90, 90), -- 单个节点大小
[margin]   = 5, -- 间隙
[width]    = 6,  -- 横向数量
[height]   = 4, -- 纵向数量
[reverse]  = false, -- 是否逆时针
}
--]]
--[[
+-----------------+
| 1| 2| 3| 4| 5| 6|
+-----------------+
|16|           | 7|
+--+           +--+
|15|           | 8|
+--+-----------+--+
|14|13|12|11|10| 9|
+-----------------+
--]]
function SlotMachine:ctor(params)
    local config = self:loadConfig(params)

    self._config = config
    self._pos = {}
    self._cursor = 1

    -- 初始化位置
    local part1 = config.width - 1
    local part2 = config.height - 1
    if config.reverse then
        part1, part2 = part2, part1
    end
    self._pos[1] = cc.p(config.left, config.top)
    local idx = 2
    while idx <= config.total do
        local pos = clone(self._pos[idx - 1])
        if idx <= 1 + part1 then
            -- 1 ~ 6
            pos = config.direction[1](pos)
        elseif idx <= 1 + part1 + part2 then
        -- 7 ~ 9
        pos = config.direction[2](pos)
    elseif idx <= 1 + part1 + part2 + part1 then
    -- 10 ~ 14
    pos = config.direction[3](pos)
else
-- 14 ~ 16
pos = config.direction[4](pos)
end
self._pos[idx] = pos
idx = idx + 1
end
end

function SlotMachine:loadConfig(input)
    input = input or {}

    local output = {}
    output.nodeSize = input.nodeSize or cc.size(90, 90) -- 单个节点大小
    output.margin   = input.margin or 5 -- 间隙
    output.width    = input.width or 6  -- 横向数量
    output.height   = input.height or 4 -- 纵向数量
    output.reverse  = input.reverse or false -- 是否逆时针

    output.total = (output.width + output.width + output.height + output.height) - 4

    output.left   = output.nodeSize.width / 2
    output.bottom = output.nodeSize.height / 2
    output.right  = output.left + (output.nodeSize.width + output.margin) * (output.width - 1)
    output.top    = output.bottom + (output.nodeSize.height + output.margin) * (output.height - 1)

    local function go_right(pos)
    pos.x = pos.x + output.nodeSize.width + output.margin
    return pos
end
local function go_left(pos)
pos.x = pos.x - output.nodeSize.width - output.margin
return pos
end
local function go_down(pos)
pos.y = pos.y - output.nodeSize.height - output.margin
return pos
end
local function go_up(pos)
pos.y = pos.y + output.nodeSize.height + output.margin
return pos
end

if output.reverse then
    output.direction = {go_down, go_right, go_up, go_left}
else
output.direction = {go_right, go_down, go_left, go_up}
end

return output
end

-- 跳到下一个点,返回下一个点坐标
function SlotMachine:go_next()
    self._cursor = (self._cursor % self._config.total) + 1
    return self:get_cur_pos()
end

-- 获取光标点坐标
function SlotMachine:get_cur_pos(idx)
    if not idx then
        idx = self._cursor
    end
    return clone(self._pos[idx])
end

-- 获取光标位置
function SlotMachine:get_cursor()
    return clone(self._cursor)
end

-- 设置光标位置
function SlotMachine:set_cursor(idx)
    if idx > self._config.total or idx < 1 then
        return nil
    end
    self._cursor = idx
    return self:get_cursor()
end

-- 获取数量
function SlotMachine:get_total()
    return clone(self._config.total)
end

-- 获取两点距离
--[[
data:
{
[start]
<stop>
}
--]]
function SlotMachine:get_distance(data)
    if not data.start then
        data.start = self._cursor
    end
    return ((self._config.total - data.start) + data.stop) % self._config.total
end

return SlotMachine
