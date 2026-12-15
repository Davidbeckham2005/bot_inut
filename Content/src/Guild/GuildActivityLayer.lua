--[[
    文件名: GuildActivityLayer.lua
    描述：公会活动选择界面
    创建人：yuechunlin
    创建时间：2017.02.17
-- ]]

local GuildActivityLayer = class("GuildActivityLayer", function ( ... )
	return require("Common.ModalColorLayer").new({
        	bgImage	= "c_43.png",
        	title 	= TR("公会活动"),
    	})
end)

function GuildActivityLayer:ctor(  )
	local listSize = cc.size(self.mBgSize.width * 0.9, self.mBgSize.height * 0.62)
	local cellSize = cc.size(listSize.width , listSize.height / 2.2)

    local tempListView = ccui.ListView:create()
    tempListView:setContentSize(listSize)
    tempListView:setPosition(cc.p(self.mBgSize.width * 0.05, self.mBgSize.height * 0.16))
    tempListView:setDirection(ccui.ScrollViewDir.vertical)
    tempListView:setBounceEnabled(true)
    tempListView:setTouchEnabled(true)
    self.mBgSprite:addChild(tempListView)

    --  公会活动的信息
	local activityInfo = {
        {
            bgFile      = "ghfb_28.png",
            name        = TR("公会对战"),
            modulelId   = ModuleSub.eGuildWarfare,
            intro       = TR("获得排名奖励珍惜道具"),
            clickAction = function ( ... )
                local isOpen = NetworkResData:moduleIsOpenInServer(ModuleSub.eGuildWarfare)
                if not isOpen then
                    ui.showFlashView{parent = self, text = TR("公会对战暂未开启")}
                    return
                end

                local isOpen,retInfo = NetworkResData:modulePlayerIsOpen(ModuleSub.eGuildWarfare)
                if not isOpen then
                    ui.showFlashView({parent = self, text = retInfo.openMessage,})
                    return
                end

                local timeIsOpen = require("Guild.GuildPVP.GuildPvpCalcTime").seasonIsOpen()
                if timeIsOpen then
                    -- 跳转到公会pvp
                    game.replaceScene(require("Guild.GuildPVP.GuildPvpScene").new())
                else
                    ui.showFlashView({text = TR("休战中,请在跨服公会战名单公布后尝试")})
                end
            end
        },
		{
			bgFile 		= "ghfb_2.png",
			name 		= TR("公会妖王"),
			modulelId 	= ModuleSub.eGuildBoss,
			intro 		= TR("每日挑战获得大量钻石"),
			clickAction = function ( ... )
				local isOpen = NetworkResData:moduleIsOpenInServer(ModuleSub.eGuildBoss)
                if not isOpen then
                    ui.showFlashView{parent = self, text = TR("公会妖王暂未开启")}
                    return
                end

                local isOpen,retInfo = NetworkResData:modulePlayerIsOpen(ModuleSub.eGuildBoss)
                if not isOpen then
                    ui.showFlashView({parent = self, text = retInfo.openMessage,})
                    return
                end

                if NetworkResData:getGuildInfo().GuildInfo.Lv < GuildConfig.items[1].needGuildLv then
                    ui.showFlashView{parent = self, text = TR("公会等级不够哦!")}
                    return
                end

                local time = os.date("*t", NetworkResData:getCurrentTime())
                local todaySec = time.hour * 60 * 60 + time.min * 60 + time.sec
                local config = GuildConfig.items[1]

                if todaySec >= config.bossStartTime * 24 * 60 * 60 and todaySec <= config.bossEndTime * 24 * 60 * 60 then
                    local layer = require("Guild.GuildBossLayer").new()
                    self:addChild(layer)
                else
                    ui.showFlashView{parent = self, text = TR("公会妖王正在休战中...")}
                end
			end
		},
		{
			bgFile 		= "ghfb_1.png",
			name 		= TR("公会副本"),
			modulelId 	= ModuleSub.eGuildFB,
			intro 		= TR("获得妖魂令,兑换妖魂"),
			clickAction = function ( ... )
				local isOpen = NetworkResData:moduleIsOpenInServer(ModuleSub.eGuildFB)
                if not isOpen then
                    ui.showFlashView{parent = self, text = TR("公会副本暂未开启")}
                    return
                end

                local isOpen,retInfo = NetworkResData:modulePlayerIsOpen(ModuleSub.eGuildFB)
                if not isOpen then
                    ui.showFlashView({parent = self, text = retInfo.openMessage})
                    return
                end

                -- 跳转到公会副本
                game.replaceScene(require("Guild.GuildFB.GuildFBScene").new())
			end,
			redDotFunc = function (  )
                local redCount = NetworkResData:getRedDotInfoById(ModuleSub.eGuildFBPoints)
                redCount = NetworkResData:getRedDotInfoById(ModuleSub.eGuildFB) + redCount
                return redCount > 0
            end
		},
	}

	for i,v in ipairs(activityInfo) do
		local tempLayout = ccui.Layout:create()
		tempLayout:setContentSize(cellSize)

		local tempBtn = ui.newButton({
			normalImage = v.bgFile,
			clickAction = v.clickAction,
		})
		tempBtn:setPosition(cc.p(cellSize.width / 2, cellSize.height / 2))
		tempLayout:addChild(tempBtn)

		local tempSprite = ui.newSprite("ghfb_3.png")
		tempSprite:setPosition(cc.p(125, 125))
		tempLayout:addChild(tempSprite)

		local tempLabel = ui.newLabel({
			text 		= v.name,
			color  		= ColorList.ccRed,
			font		= _FONT_PANGWA,
			size 		= 24,
		})
		tempLabel:setPosition(cc.p(115, 125))
		tempLayout:addChild(tempLabel)

		tempLabel = ui.newLabel({
			text 		= v.intro,
			color 		= ColorList.ccGold,
			font 		= _FONT_PANGWA,
			needOutLine = true,
			size 		= 22,
		})
		tempLabel:setAnchorPoint(cc.p(1, 0.5))
		tempLabel:setPosition(cc.p(cellSize.width - 40, 35))
		tempLayout:addChild(tempLabel)

		-- 小红点?
        if v.redDotFunc then
            local dotSprite = ui.createBubble{needFlash = true}
            dotSprite:setPosition(cellSize.width * 0.9, cellSize.height * 0.85)
            dotSprite:setVisible(v.redDotFunc())
            tempLayout:addChild(dotSprite)
        end

		tempListView:pushBackCustomItem(tempLayout)
	end
end

return GuildActivityLayer