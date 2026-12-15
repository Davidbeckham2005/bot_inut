--[[
    文件名：EmailHelper
	描述：  邮件
	创建人：yangke (大)
	创建时间：2014.09.12
-- ]]

local Ctrl = require("Common.Ctrl")

-- 邮件分类
EmailTag = {
    eTotal      = 1,     -- 所有邮件
    eBattle     = 2,     -- 战斗..
    eFriends    = 3,     -- 好友..
    eSystem     = 4,     -- 系统..
}

-- 贵宾邮件类型
local SVipType = 4

local EmailHelper = class("EmailHelper", function()
    return {}
end)

function EmailHelper:ctor()
    print("EmailHelper:ctor")
end

--[[
--  显示邮件
-- [params]:
-- {
--      [type]      显示邮件类型    默认EmailTag.eTotal
--      [parent]    父节点         默认display.getRunningScene()
--      [onCloseCallback]       关闭该窗体时通知调用者的回调函数
-- }
-- 返回值：
    返回邮件页面对象
-- ]]
function EmailHelper:showEmail(params)
    params = params or {}
    local layer = require("Email.EmailListLayer").new({
        selectedTab = params.type or EmailTag.eTotal,
        helper = self,
        onCloseCallback = params.onCloseCallback,
    })

    local parent = params.parent or display.getRunningScene()
    parent:addChild(layer)
    return layer
end

-- 显示战斗类邮件
function EmailHelper:showBattleEmail()
    self:showEmail{
        type = EmailTag.eBattle,
    }
end

-- 显示好友类邮件
function EmailHelper:showFriedsEmail()
    self:showEmail{
        type = EmailTag.eFriends,
    }
end

-- 显示系统类邮件
function EmailHelper:showSystemEmail()
    self:showEmail{
        type = EmailTag.eSystem,
    }
end

------------------------------------------------------------------------------

--[[
-- <data>: 邮件数据
--  {
--      HeroModelId     主角模型Id (仅玩家邮件为有效值,其他邮件为0),
--      SendPlayerId    发件人玩家Id,
--      SendPlayerName  发件玩家名,
--      Subject         邮件主题,
--      Content         邮件内容,
--      Type            邮件类型,
--      SendTime        发件时间,
--      SubModuleId     子模块,
--      StartTime       开始时间,
--      EndTime         结束时间
--  }
-- ]]
-- 显示邮件详情
function EmailHelper:showEmailDetails(data, parent)
    parent = parent or display.getRunningScene()

    local messageBox = require("Common.MessageBoxLayer").new({
        bgImage         = "c_43.png",
        title           = TR("邮件详情"),
        closeBtnImage   = "c_15.png",
        DIYUiCallback   = function(target, bgSprite, bgSize)
            -- 头像
            local head
            if data.HeadImageId and data.HeadImageId > 0 then
                head = require("Common.CardNode").new{
                    isBigCard = false,
                    isTouchEnabled = false,
                }
                head:setHero({ HeroModelId = data.HeadImageId, Id = data.SendPlayerId, }, 
                    {CardShowAttr.eBorder,}, false, nil, data.FashionModelId)
            elseif data.Type == SVipType then
                head = ui.newSprite("c_50041.png")
            else
                head = cc.Sprite:create("yj_2.png")
            end
            head:setPosition(100, bgSize.height - 180)
            bgSprite:addChild(head)

            -- 邮件主题
            local titleText = TR("犬夜叉运营团队")
            local nameLabel = ui.newLabel{
                text    = data.SendPlayerName or titleText,
                color   = ColorList.ccBlack,
                size    = 28,
                x       = 160,
                y       = bgSize.height - 150,
            }
            nameLabel:setAnchorPoint(cc.p(0, 1))
            bgSprite:addChild(nameLabel)

            -- 发件时间
            local time = os.date("*t", data.SendTime)
            --[[
            {
                year = 1998,
                month = 9,
                day = 16,
                yday = 259,
                wday = 4,
                hour = 23,
                in = 48,
                sec = 10,
                isdst = false
            }
            --]]
            local timeLabel = ui.newLabel{
                text    = string.format("%d-%02d-%02d %d:%02d", time.year, time.month, time.day, time.hour, time.min),
                color   = cc.c3b(0x0A, 0x65, 0xB9),
                x       = 160,
                y       = bgSize.height - 190,
                font    = _FONT_DEFAULT,
            }
            timeLabel:setAnchorPoint(cc.p(0, 1))
            bgSprite:addChild(timeLabel)

            -- 内容底图
            local size = cc.size(460, 240) -- Ctrl.getImageSize("c_54.png")
            local framSprite = cc.Scale9Sprite:create("c_54.png")
            framSprite:setAnchorPoint(cc.p(0, 0))
            framSprite:setPreferredSize(cc.p(0, 0))
            framSprite:setContentSize(size)
            framSprite:setPosition(55, 80)
            bgSprite:addChild(framSprite)

            local scrViewWidth, scrViewHeight = size.width - 10, size.height - 8
            local listView = ccui.ListView:create()
            listView:setContentSize(cc.size(scrViewWidth, scrViewHeight))
            listView:setItemsMargin(5)
            listView:setDirection(ccui.ListViewDirection.vertical)
            listView:setPosition(cc.p(60, 83))
            listView:setBounceEnabled(true)
            bgSprite:addChild(listView)

            local contentList = splitStrBySep(data.Content, "\n")

            for index, item in ipairs(contentList or {}) do
                local lvItem = ccui.Layout:create()
                local tempLabel = ui.newLabel({
                    text = item == "" and " " or item,
                    color   = ColorList.ccBlack,
                    dimensions = cc.size(scrViewWidth, 0)
                })
                tempLabel:setAnchorPoint(cc.p(0, 0.5))
                local cellSize = tempLabel:getContentSize()
                tempLabel:setPosition(0, cellSize.height / 2)
                lvItem:addChild(tempLabel)

                lvItem:setContentSize(cellSize)
                listView:pushBackCustomItem(lvItem)
            end
        end,
    })
    parent:addChild(messageBox)
end

--[[
-- <PlayerId>       接收消息的玩家Id
--]]
-- 显示回复邮件的页面
function EmailHelper:textToPlayer(PlayerId, parent)
    parent = parent or display.getRunningScene()

    local layer = require("Email.ReplyEmailLayer").new{
        PlayerId = PlayerId,
    }
    parent:addChild(layer)
end

return EmailHelper