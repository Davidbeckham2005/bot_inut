--[[
    filename: BagExHeroDebris.lua
    description: 宠物碎片相关
    date: 2017.3.16

    author: wangzhi
-- ]]

local propsConfig = require("Bag.BagExProps")

local myConfig = clone(propsConfig)

myConfig.name          = TR("宠物碎片")
myConfig.getOptBtnFunc = function(self, data, OptionBtnTag)
    -- 合成按钮
    return {OptionBtnTag.eFuse}
end
myConfig.createItemFunc = function(self, data)
    local isNew = NetworkResData:goodsInNewGoodsIdList(data.Id)
    return "setPetDebris", {CardShowAttr.eNum, CardShowAttr.eBorder}, isNew
end

return myConfig
