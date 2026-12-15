--[[
文件名：TerritoryLayer.lua
描述：领地征讨界面
创建人：xiaoxiang
创建时间：2015.05.19
-- ]]

local TerritoryLayer = class("TerritoryLayer", function()
return CCLayerExtend.extend(require("Common.ModalColorLayer").new({
bgImage = "c_37.png",
closeBtnImage = "c_15.png"}))
end)

pcall(require, "Config.CrusadeNodeModel")

function TerritoryLayer:ctor(param)



end


return TerritoryLayer

