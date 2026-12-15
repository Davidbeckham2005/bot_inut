--[[
    filename: BagExZhenJue.lua
    description: 背包->阵决相关
    date: 2017.2.10

    author: yuechunlin
--]]

local propsConfig = require("Bag.BagExProps")

local myConfig = clone(propsConfig)

myConfig.name          = BagModel.items[BagType.eZhenJueDebris].name
myConfig.bagType       = BagType.eZhenJueDebris
myConfig.getOptBtnFunc = function(self, data, OptionBtnTag)
    -- 合成按钮
    local enableBtns = {OptionBtnTag.eFuse}

    for _, v in ipairs(propsConfig.getOptBtnFunc(self, data, OptionBtnTag)) do
        table.insert(enableBtns, v)
    end

    -- 查看详情
    table.insert(enableBtns, OptionBtnTag.eDetails)

    return enableBtns
end

myConfig.createItemFunc = function ( self, data )
    local func, showAttr, isNew = propsConfig.createItemFunc(self, data)
    table.insert(showAttr, CardShowAttr.eDebris)
    return func, showAttr, isNew
end

return myConfig