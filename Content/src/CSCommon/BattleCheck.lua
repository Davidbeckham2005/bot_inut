--[[
--    文件名：BattleCheck
--    描述：战役客户端和服务端调用一致性检测相关功能
--    创建人：饶建华
--    创建时间：2015-01-29 10:30
--    模块是否包含状态：有(无状态模块可以直接使用;有状态模块若需要在多线程环境使用，则必须重新实例化)
--]]

local BattleCheck = {mData = "", mDataLen = 0, mChecksum = 0}


--- 获取已生成的内部数据字符串
-- 返回已生成的内部数据字符串
function BattleCheck:getData()
    --[[
    返回结构:
    <操作数据长度(不包含校验和)>:<每步操作参数>:<校验和>
    ]]
    return tostring(mDataLen) .. ":" .. self.mData .. ":" .. tostring(mChecksum)
end

--- 记录BattleCalc:fightATimes(param)接口参数
-- @param param 本次BattleCalc:fightATimes调用参数
--[[
param = {
skill = {--使用主角技能时才有此参数(根据检测skill是否为空来确定是否主动使用技能)
posID = xxxx, --使用技能的英雄位置ID
},
autoPlay = (true or false),--是否处于托管状态(托管状态才有此参数)
}

*** 内部操作数据表示法 ***
一位表示一次调用的传入参数
0 -> Nop
1~7 -> Skill Pos
>= 8 -> AutoPlay true + Skill Pos OR Nop (最高位独立表示)
.Number. -> Repeat (Number >= 4) 目的：压缩重复数据 (暂时未实现)

检测是否合法规则：
只存在16进制字符"0~F"和"." (现有游戏若为"7"或"F"前3位当作Nop来处理)
”.“不能是首个字符，并且必须为偶数个
两个"."之间必须存在"0～F"之间的1个或以上字符(串)

--]]
--
function BattleCheck:stepFightATimes(param)
    local function createData(param)
    local data = 0

    if param and param.autoPlay then
        --托管状态，最高位置1
        data = data + 8
    end

    if param and param.skill and param.skill.posID then
        --主动释放技能的英雄位置
        data = data + param.skill.posID
    end

    return data
end

--将参数字符化后，添加到数据中
self.mData = self.mData .. string.format("%X", createData(param))
--记录数据长度
self.mDataLen = self.mDataLen + 1

--计算校验和
self:calcChecksum()
end

--- 计算校验和
--
function BattleCheck:calcChecksum()
    --暂时不做校验
end


--- 返回
--
return BattleCheck
