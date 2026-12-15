--[[
--    文件名：LMOperation.PrintCtrl
--    描述：打印信息控制
--    创建人：饶建华
--    创建时间：2014-07-18 15:55
--]]

local locMathMax = math.max
local locMathHuge = math.huge

--输出等级控制
PrintCtrl_OutputCtrlLevel = {
eOutputNone = 1, --任何数据都不输出
eOutputError = 2, --只输出错误数据(错误)
eOutputWarning = 3, --输出警告及错误数据(错误、警告)
eOutputInfo = 4, --输出所有数据(错误、警告、信息)
}

local PRINT_TEST_DATA = false --控制是否打印测试数据

local currentOutputCtrlLevel = PrintCtrl_OutputCtrlLevel.eOutputError --只输出错误数据(错误)


if PRINT_TEST_DATA then
    PrintCtrl_OutputCtrlLevel.eOutputTest = PrintCtrl_OutputCtrlLevel.eOutputError
else
PrintCtrl_OutputCtrlLevel.eOutputTest = locMathHuge
end

--- 设置输出控制等级(控制输出数据)
-- @param outputCtrlLevel 输出控制等级[PrintCtrl_OutputCtrlLevel枚举] (eOutputTest为变值，这里不能作为参数)
--
function PrintCtrl_setOutputCtrlLevel(outputCtrlLevel)
    currentOutputCtrlLevel = outputCtrlLevel
end

--- 数据输出(受控于PrintCtrl_setOutputCtrlLevel设置值)
-- @param outputCtrlLevel 输出等级
-- @param ... 输出数据
--
function PrintCtrl_PrintData(outputCtrlLevel, ...)
    outputCtrlLevel = locMathMax(outputCtrlLevel, PrintCtrl_OutputCtrlLevel.eOutputError)
    if outputCtrlLevel <= currentOutputCtrlLevel then
        --输出数据
        print(...)
    end
end
