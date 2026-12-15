--[[
    文件名：MqMath.lua
	描述：通用型数学计算
	创建人：yuechunlin
	创建时间：2017.05.27
--]]

local MqMath = {}

--[[
args:
	产生随机数范围 1-randomNum
	isDiff 是否互不相同   true 互不相同
]]

function MqMath.createGroupRandom( randomNum, isDiff )
	local ret = {}

	if isDiff then
		local tempList = {}
		for i = 1, randomNum do
			tempList[i] = i
		end

		local i = 1
		while(i <= randomNum) do
			local index = math.random(randomNum)
			if tempList[index] ~= 0 then
				ret[i] = tempList[index]
				tempList[index] = 0
				i = i + 1
			end
		end
	else
		for i = 1, randomNum do
			table.insert(ret, math.random(randomNum))
		end
	end
	return ret
end

return MqMath