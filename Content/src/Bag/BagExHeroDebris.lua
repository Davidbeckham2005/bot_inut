--[[
filename: BagExHeroDebris.lua
description: 背包->人物碎片相关
date: 2015.07.23

author: 杨科
email:  h3rvgo@gmail.com
-- ]]

local propsConfig = require("Bag.BagExProps")

local myConfig = clone(propsConfig)

myConfig.name          = BagModel.items[BagType.eHeroDebris].name
myConfig.bagType       = BagType.eHeroDebris
myConfig.getOptBtnFunc = function(self, data, OptionBtnTag)
-- 合成按钮 / 一键合成按钮
local enableBtns = {OptionBtnTag.eFuse, OptionBtnTag.eQuickFuse}

for _, v in ipairs(propsConfig.getOptBtnFunc(self, data, OptionBtnTag)) do
    if v ~= OptionBtnTag.eSell then
        table.insert(enableBtns, v)
    end
end

-- 查看详情
table.insert(enableBtns, OptionBtnTag.eDetails)

return enableBtns
end

return myConfig
