--[[
    文件名：GetGoldWayLayer
	描述：获得金币途径提示页面
	创建人：liaoyuangang
	创建时间：2015.11.24
-- ]]

local GetGoldWayLayer = class("GetGoldWayLayer", function()
    return CCLayerExtend.extend(require("Common.ModalColorLayer").new({
        bgImage = "c_43.png",
        title = TR("金币不足"),
    }))
end)

function GetGoldWayLayer:ctor()
    -- 提示信息
    local tempLabel = ui.newLabel({
        text = TR("降妖除魔什么都可以没有，没有金币可是万万不行的哦～"),
        font = _FONT_DEFAULT,
        size = 20,
        color = ColorList.ccWhite,
        needOutLine = true,
        align = ui.TEXT_ALIGN_LEFT,
        valign = ui.TEXT_VALIGN_TOP,
        x = 80,
        y = self.mBgSize.height - 135,
        dimensions = cc.size(self.mBgSize.width * 0.73, 80),      -- 显示区域大小，默认不设置大小
    })
    tempLabel:setAnchorPoint(cc.p(0, 1))
    self.mBgSprite:addChild(tempLabel)

    -- 显示提示文字和按钮
    local itemInfoList = {
        {
            title = "c_114.png",
            recommend = 5, -- 推荐指数
            text = TR("勇闯金库通关15关，就能获得大量的金币哦～"), -- 描述
            clickAction = function()
                local isOpen, retInfo = NetworkResData:modulePlayerIsOpen(ModuleSub.eChallengeGGZJ)
                if not isOpen then
                    ui.showFlashView({parent = self, text = retInfo.openMessage,})
                    return
                end

                game.replaceScene(require("GGZJ.GGZJHomeScene").new())
            end
        }, -- 勇闯金库
        {
            title = "c_220.png",
            recommend = 4, -- 推荐指数
            text = TR("招财猫，传说中财富的象征。只要献上祭品，天上掉金币不是梦"), -- 描述
            clickAction = function()
                local isOpen, retInfo = NetworkResData:modulePlayerIsOpen(ModuleSub.eExtraActivity)
                if not isOpen then
                    ui.showFlashView({parent = self, text = retInfo.openMessage,})
                    return
                end
                game.replaceScene(require("ExtraActivity.ExtraActivityScene").new({moduleId = ModuleSub.eLuckySymbol}),"CCTransitionShrinkGrow", 0.3)
            end
        }, -- 招财猫
        {
            title = "c_193.png",
            recommend = 3, -- 推荐指数
            text = "Kho Báu Thần Bí cất giữ kho tàng cổ xưa, chỉ cần vượt qua thử thách sẽ nhận được rất nhiều Vàng", -- 描述
            clickAction = function()
                local isOpen, retInfo = NetworkResData:modulePlayerIsOpen(ModuleSub.eXXBZ)
                if not isOpen then
                    ui.showFlashView({parent = self, text = retInfo.openMessage,})
                    return
                end
                game.replaceScene(require("Practice.TimedTreasure").new(), "CCtransitionCrossFade", 0.15)
            end
        }, -- 神秘宝藏
    }

    local beginTop = self.mBgSize.height - 200
    for index, item in pairs(itemInfoList) do
        local tempPos = cc.p(self.mBgSize.width * 0.5, beginTop - (index - 1) * 90)
        -- 条目的背景
        local tempBgSprite = ui.newSprite("gh_97.png")
        tempBgSprite:setAnchorPoint(cc.p(0.5, 1))
        tempBgSprite:setPosition(tempPos)
        self.mBgSprite:addChild(tempBgSprite)
        -- 按钮
        local tempBtn = ui.newButton({normalImage = "gh_97.png", clickAction = item.clickAction})
        tempBtn:setAnchorPoint(cc.p(0.5, 1))
        tempBtn:setPosition(tempPos)
        tempBtn:setOpacity(0)
        self.mBgSprite:addChild(tempBtn)

        -- 条目的title
        local tempSprite = ui.newSprite(item.title)
        tempSprite:setPosition(cc.p(40, 45))
        tempSprite:setScale(0.7)
        tempBgSprite:addChild(tempSprite)

        -- 推荐指数提示
        local tempLabel = ui.newLabel({
            text = TR("推荐指数："),
            size = 22,
            color = ColorList.ccBlack,
            font = _FONT_DEFAULT,
            align = ui.TEXT_ALIGN_LEFT,
            valign = ui.TEXT_VALIGN_CENTER,
            x = 100,
            y = 75,
        })
        tempLabel:setAnchorPoint(cc.p(0, 1))
        tempBgSprite:addChild(tempLabel)
        -- 推荐指数的星星
        for starIndex = 1, item.recommend do
            local starSprite = ui.newSprite("c_30.png")
            starSprite:setPosition(cc.p(220 + (starIndex - 1) * 30, 65))
            starSprite:setScale(0.6)
            tempBgSprite:addChild(starSprite)
        end

        -- 描述
        tempLabel = ui.newLabel({
            text = item.text,
            size = 19,
            color = ColorList.ccBlack,
            font = _FONT_DEFAULT,
            align = ui.TEXT_ALIGN_LEFT,
            valign = ui.TEXT_VALIGN_TOP,
            x = 100,
            y = 42,
            dimensions = cc.size(self.mBgSize.width * 0.55, 60)
        })
        tempLabel:setAnchorPoint(cc.p(0, 1))
        tempBgSprite:addChild(tempLabel)
    end
end

return GetGoldWayLayer
