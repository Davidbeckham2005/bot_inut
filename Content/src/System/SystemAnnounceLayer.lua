--[[
    文件名: System.SystemAnnounceLayer.lua
    描述: 系统预告界面
    创建人: wangzhi
    创建时间: 2017.9.25
-- ]]

local SystemAnnounceLayer = class("SystemAnnounceLayer", function()
    return require("Common.ModalColorLayer").new({
        bgImage          = "xssj_23.png",
        title            = TR("活动预告"),
        titlePos         = cc.p(514, 530),
        closeBtnImage    = "c_15.png",
        onCloseCallback  = function(self)
            self:removeFromParent()
        end,
        isEnterAction   = true,
    })
end)

function SystemAnnounceLayer:ctor()
	local bgSprite     = self.mBgSprite
	local bgSize       = self.mBgSprite:getContentSize()
	local AnnounceList = ActivityNoticeRelation.items

	if #AnnounceList <= 4 then
		for index, value in ipairs(AnnounceList) do
			local posX, posY = 300+(index+1)%2*450, 370 - math.floor((index-1)/2) * 230
			local cellBgSprite = self:createOneAnnounce(AnnounceList[index])
			cellBgSprite:setPosition(posX, posY)
			bgSprite:addChild(cellBgSprite)
		end
	else
		local listView = ccui.ListView:create()
	    listView:setBounceEnabled(true)
	    listView:setContentSize(cc.size(960, 430))
	    listView:setAnchorPoint(0.5, 0)
	    listView:setPosition(cc.p(bgSize.width*0.5, 50))
	    bgSprite:addChild(listView)

	    for rows=1, math.floor((#AnnounceList+1)/2), 1 do
			local width, height = 960, 220
			local lvItem = ccui.Layout:create()
	        lvItem:setContentSize(cc.size(width, height))

	        for key = 1, 0, -1 do
	        	local index = rows * 2 - key
	        	local value = AnnounceList[index]
	        	local posX, posY = 270+(1-key)*450, height/2

	        	if value then
	        		local cellBgSprite = self:createOneAnnounce(value)
					cellBgSprite:setPosition(posX, posY)
	        		lvItem:addChild(cellBkg)
	        	end
	        end

	        listView:pushBackCustomItem(lvItem)
		end
	end
end

function SystemAnnounceLayer:createOneAnnounce(value)
	local cellBgSprite = ui.newSprite("xssj_22.png")

	-- 名字
	local nameLabel = ui.newLabel({
        text = value.name,
        x    = 200,
        y    = 215,
        font = _FONT_TITLE,
        size = 32,
        outlineColor = ColorList.ccOutline,
    })
    cellBgSprite:addChild(nameLabel)

    -- 图片
    if CheckFileExist(value.pic) then
	    local namePic = ui.newSprite(value.pic)
	    namePic:setPosition(90, 160)
	    cellBgSprite:addChild(namePic)
	end

    -- 简介
    local decLabel = ui.newLabel({
        text = value.des,
        x    = 260,
        y    = 160,
        size = 22,
        needShadow = true,
        dimensions = cc.size(230, 0)
    })
    cellBgSprite:addChild(decLabel)

  	-- 活动期间可获得
  	local sprite = ui.newSprite("xssj_24.png")
  	sprite:setPosition(80, 80)
    cellBgSprite:addChild(sprite)

    local tempListView = ccui.ListView:create()
    tempListView:setContentSize(cc.size(210, 70))
    tempListView:setPosition(cc.p(145, 55))
    tempListView:setDirection(ccui.ScrollViewDir.horizontal)
    tempListView:setTouchEnabled(true)
    tempListView:setBounceEnabled(true)
    cellBgSprite:addChild(tempListView)

   	local rewardList = AnalysisStrResList(value.rewardShow)
    for index, item in pairs(rewardList) do
        local cellSize = cc.size(66, 66)
        local cell = ccui.Layout:create()
        cell:setContentSize(cellSize)

        local tempCard = require("Common.CardNode").new()
        tempCard:setScale(0.6)
        tempCard:setCardData({
            resourceTypeSub = item.resourcetypeSub, 
            num             = item.count,
            modelId         = item.modelId,
            cardShowAttrs   = {CardShowAttr.eBorder}
        })
        local tempSize = tempCard:getContentSize()
        tempCard:setPosition(cc.p(tempSize.width / 2, 33))
        cell:addChild(tempCard)
        tempListView:pushBackCustomItem(cell)
    end

    -- 活动时间
    local timeLabel = ui.newLabel({
        text = self:getTimeLabelStr(value),
        x    = 200,
        y    = 42,
        size = 22,
        needShadow = true,
    })
    cellBgSprite:addChild(timeLabel)

	return cellBgSprite
end

function SystemAnnounceLayer:getTimeLabelStr(value)
	local startTimeStr = value.startTime
	local endTimeStr   = value.endTime
	local timeZoneD    = getTimeZoneD()
	local str          = ""

	local endTime, startTime
	local remainTime2Start, remainDays2Start
	local remainTime2End, remainDays2End

	-- 解析时间字符串
	local function AnalysisStrTime(str)
		local date = {}
		for k, v in ipairs(string.split(str, "/")) do
			if k == 1 then
				date.year = tonumber(v)
			elseif k == 2 then
				date.month = tonumber(v)
			elseif k == 3 then
				for i, value in ipairs(string.split(v, " ")) do
					if i == 1 then
						date.day = tonumber(value)
					elseif i == 2 then
						for j, num in ipairs(string.split(value, ":")) do
							if j == 1 then
								date.hour = tonumber(num)
							elseif j == 2 then
								date.min  = tonumber(num)
							elseif j == 3 then
								date.sec  = tonumber(num)
							end
						end
					end
				end
			end
		end

		return date
	end

	startTime  = os.time(AnalysisStrTime(startTimeStr))
	endTime    = os.time(AnalysisStrTime(endTimeStr))
 	remainTime2Start = startTime - NetworkResData:getCurrentTime() - timeZoneD
	remainDays2Start = math.floor(remainTime2Start/86400)
	remainTime2End   = endTime - NetworkResData:getCurrentTime() - timeZoneD
	remainDays2End   = math.floor(remainTime2End/86400)

	if remainDays2Start > 1 then
		str = string.format(TR("{FFFFFF}还有{FBFE00}%d{FFFFFF}天开启"), remainDays2Start)
	else
		if remainTime2Start > 0 then
			local hours, minutes = getDateFromSeconds(remainTime2Start, true)
			if hours > 0 then
				str = string.format(TR("{FFFFFF}还有{FBFE00}%d{FFFFFF}小时开启"), hours)
			else
				str = string.format(TR("{FFFFFF}还有{FBFE00}%d{FFFFFF}分钟开启"), minutes)
			end
		else
			if remainDays2End > 0 then
				str = string.format(TR("{FFFFFF}还有{FBFE00}%d{FFFFFF}天结束"), remainDays2End)
			else
				if remainTime2End > 0 then
					local hours, minutes = getDateFromSeconds(remainTime2End, true)
					if hours > 0 then
						str = string.format(TR("{FFFFFF}还有{FBFE00}%d{FFFFFF}小时结束"), hours)
					else
						str = string.format(TR("{FFFFFF}还有{FBFE00}%d{FFFFFF}分钟结束"), minutes)
					end
				else
					str = TR("活动结束")
				end
			end
		end
	end

	return str
end

return SystemAnnounceLayer