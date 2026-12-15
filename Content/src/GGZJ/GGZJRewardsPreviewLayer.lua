--[[
    文件名：GGZJRewardsPreviewLayer
	描述：  过关斩将奖励预览
	创建人：yangke (大)
	创建时间：2015.01.09
-- ]]

local GGZJRewardsPreviewLayer = class("GGZJRewardsPreviewLayer", function()
	return require("Common.ModalColorLayer").new({
		bgImage       = "c_181.png",
		title         = TR("奖励预览"),
		useBgAsParent = true,
		closeBtnImage = "c_15.png",
	})
end)

function GGZJRewardsPreviewLayer:ctor(rewards)
	rewards = clone(rewards)
	table.sort(rewards, function(a, b)
		if not a or not b then
			return false
		end
		if a.typeID ~= b.typeID then
			return a.typeID < b.typeID
		else
			if a.typeID == 0 or b.typeID == 0 then
				return a.typeID == 0
			elseif a.modelID == b.modelID then
				return a.num < b.num
			else
				return a.modelID < b.modelID
			end
		end
	end)

	self:createUI(rewards)
end

function GGZJRewardsPreviewLayer:createUI(rewards)
	local listView = self:createListView(cc.size(680, 363), rewards)
	listView:setPosition(60, 10)
	self.mBgSprite:addChild(listView)
end

function GGZJRewardsPreviewLayer:createListView(viewSize, rewards)
	local list = ccui.ListView:create()
	-- set list view ex direction   horizontal    vertical
	list:setDirection(ccui.ScrollViewDir.vertical)
	list:setBounceEnabled(true)
	list:setContentSize(viewSize)

	for i = 1, math.ceil(#rewards / 5) do
		local custom_item = ccui.Layout:create()
		custom_item:setContentSize(cc.size(viewSize.width, 150))
		for k = 1, 5 do
			local index = 5 * (i - 1) + k
			if index <= #rewards then
				local item  = rewards[index]
				local tempCard = require("Common.CardNode").new({
					isBigCard = false,
					isTouchEnabled = false,
				})
				tempCard:setPosition(cc.p(60 + ((k - 1) * 130), 90))
				if item.typeID > 0 then
					tempCard:setCardData({
						modelId = item.modelID,
						resourceTypeSub = item.typeID,
						num = item.num,
						cardShowAttrs = { CardShowAttr.eBorder, CardShowAttr.eNum, CardShowAttr.eName }
					})
				else
					local attr = {CardShowAttr.eName,}
					if item.typeID == ResourcetypeSub.eHeroDebris or
						item.typeID == ResourcetypeSub.eEquipmentDebris then
						table.insert(attr, CardShowAttr.eDebris)
					end

					local res = tempCard:setEmpty(attr, "c_5.png", item.pic .. ".png")
					res[CardShowAttr.eName].label:setString(item.name)
					res[CardShowAttr.eName].label:setColor(GetColorByQuality(item.quality, 1))
				end
				custom_item:addChild(tempCard)
			end
		end
		list:addChild(custom_item)
	end

	return list
end

return GGZJRewardsPreviewLayer