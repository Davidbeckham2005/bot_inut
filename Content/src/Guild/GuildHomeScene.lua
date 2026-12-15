--[[
    文件名：GuildHomeScene
    描述：  公会主界面
    创建人：yangke (大)
    创建时间：2014.10.08
-- ]]

-- local ChatMng = require("Chat.ChatMng")

local Ctrl = require("Common.Ctrl")
local GuildCommon = require("Guild.GuildCommonFunc")

local bgSize = Ctrl.getImageSize("gh_47.jpg")

-- 中心坐标
local middlePos = cc.p(bgSize.width / 2, bgSize.height / 2)

local GuildHomeScene = class("GuildHomeScene", function()
    return ui.newScene("GuildHomeScene")
end)

--[[
-- [params]:
--  {
--      [closeCallBack]         关闭按钮响应函数
--      [showSubModule]         显示子页面
--  }
-- ]]
function GuildHomeScene:ctor(params)
    params = params or {}
    params.closeCallBack = params.closeCallBack or function()
        game.replaceRootScene(require("Home.HomeScene").new(), "CCtransitionCrossFade", 0.3)
    end

    self.mShowSubModule = params.showSubModule

    -- 本地数据
    self.mRedDotInfo = {}   -- eg:{dot(sprite), func(function)}

    -- 界面
    self:createUI(params)

    --获取玩家的公会奖励信息
    self:requestGuildReward()
end

function GuildHomeScene:createUI(params)
    --base继承
    self.mBgLayer = require("Common.CommonBgLayer").new{
        title       = "",
        bgSprite    = "gh_47.jpg",
        closeBtnImage = "c_15.png",
        useBgAsParent = true,
        returnAction  = params.closeCallBack ,
    }
    self:addChild(self.mBgLayer)

    -- 背景图
    self.mBgSprite = self.mBgLayer.mBgSprite
    self.mSafeTopLeft = self.mBgSprite:convertToNodeSpace(cc.p(Adapter.SafeLeft or 0, Adapter.SafeTop or display.height))
    self.mSafeBottomRight = self.mBgSprite:convertToNodeSpace(cc.p(Adapter.SafeRight or display.width, Adapter.SafeBottom or 0))
    local leftTopPos = self.mSafeTopLeft
    -- 左边按钮大小
    local leftBtnSize = Ctrl.getImageSize("gh_40.png")
    leftBtnSize.height = leftBtnSize.height + 10    -- 增加间隙
    local btnInfo = {
        ------------------- 建筑 -------------------
        {   -- 商城
            img     = "gh_49.png",
            pos     = cc.p(middlePos.x - 410, middlePos.y - 145),
            text    = TR("商城"),
            textBg  = "shsk_13.png",
            effect  = {
                animation   = "hongdenglong",
                position    = cc.p(-53, -73),
            },
            action  = function()
                self:addChild(require("Guild.GuildShopLayer").new{
                    onCloseCallback = function(layer)
                        self:refreshView()
                        layer:removeFromParent(true)
                    end
                })
            end,
        },
        {   -- 公会建设
            img     = "gh_48.png",
            pos     = cc.p(middlePos.x - 355, middlePos.y + 135),
            text    = TR("建设"),
            textBg  = "shsk_13.png",
            redDotFunc = function()
                local needLv = GuildConfig.items[1].buildNeedGuildLv
                local gInfo = NetworkResData:getGuildInfo()
                local info = gInfo and gInfo.PlayerGuildInfo
                local lv = tonumber(gInfo and gInfo.GuildInfo and gInfo.GuildInfo.Lv) or 0
                return ((info and info.IfCanBuildTime) or 0) > 0 and lv >= needLv
            end,
            effect  = {
                animation   = "pubu",
                position    = cc.p(127, -210),
            },
            action  = function()
                local needLv = GuildConfig.items[1].buildNeedGuildLv
                local lv = tonumber((NetworkResData:getGuildInfo().GuildInfo or {}).Lv) or 0
                if lv < needLv then
                    ui.showFlashView({parent = self,text = string.format(TR("公会建设公会%d级开启"),needLv)})
                    return
                end

                self:addChild(require("Guild.GuildBuildLayer").new{
                    onCloseCallback = function(layer)
                        self:refreshView()
                        layer:removeFromParent(true)
                    end
                })
            end
        },
        {   -- 佣兵
            img     = "gh_52.png",
            pos     = cc.p(middlePos.x + 425, middlePos.y - 115),
            text    = TR("佣兵"),
            textBg  = "shsk_13.png",
            redDotFunc = function()
                local info = NetworkResData:getGuildInfo().PlayerGuildInfo
                return ((info and info.IfCanShare) or 0) > 0
            end,
            effect  = {
                animation   = "qizhi",
                position    = cc.p(80, -90),
            },
            action  = function()
                game.replaceScene(require("Guild.GuildSlaveScene").new(), "CCtransitionCrossFade", 0.15);
            end
        },
        {   -- 公会管理
            img     = "gh_50.png",
            pos     = cc.p(middlePos.x + 22, middlePos.y + 38),
            text    = TR("公会管理"),
            textBg  = "shsk_13.png",
            effect  = {
                animation   = "baidenglong",
                position    = cc.p(-5, -26),
            },
            redDotFunc = function()
                local redInfo = NetworkResData:getGuildInfo().GlobalGuildRedInfo
                -- 先检查权限
                local isBuildingLv = GuildCommon.isHavePowerByJob(2) and redInfo.BuildingLv or 0
                local isApplyList  = GuildCommon.isHavePowerByJob(4) and redInfo.ApplyList or 0
                -- 检查建筑升级和审核列表是否有小红点
                return (isBuildingLv + isApplyList) > 0
            end,
            action  = function()
                game.replaceScene(require("Guild.GuildManageScene").new(), "CCtransitionCrossFade", 0.3);
            end
        },
        ------------------- 左边按钮 -------------------
        {   -- 成员
            img     = "gh_40.png",
            pos     = cc.p(leftTopPos.x + leftBtnSize.width/2 + 10,
                leftTopPos.y - leftBtnSize.height / 2),
            action  = function()
                self:addChild(require("Guild.GuildMemberLayer").new({
                    updateHandler = function()
                        self:refreshView()
                    end
                }))
            end,
        },
        {   -- 排行
            img     = "gh_43.png",
            pos     = cc.p(leftTopPos.x + leftBtnSize.width/2 + 10,
                leftTopPos.y - leftBtnSize.height / 2 - leftBtnSize.height),
            action  = function()
                self:addChild(require("Guild.GuildApplyLayer").new(true))
            end
        },
        {
            img     = "gh_51.png",
            pos     = cc.p(middlePos.x + 410, middlePos.y + 170),
            text    = TR("公会活动"),
            textBg  = "shsk_13.png",
            effect  = {
                animation   = "lingdang",
                position    = cc.p(-10, -1),
            },
            action  = function()
                self:addChild(require("Guild.GuildActivityLayer").new())
            end,
            redDotFunc = function ( ... )
                local redCount = NetworkResData:getRedDotInfoById(ModuleSub.eGuildFBPoints)
                redCount = NetworkResData:getRedDotInfoById(ModuleSub.eGuildFB) + redCount
                return redCount > 0
            end
        },
    }

    --如果服务器开放了神兽
    if NetworkResData:moduleIsOpenInServer(ModuleSub.eGodBeastGuild) then
        table.insert(btnInfo,
            {   -- 神兽
                img     = "gh_95.png",
                pos     = cc.p(leftTopPos.x + leftBtnSize.width/2 + 10,
                    leftTopPos.y - leftBtnSize.height / 2 - leftBtnSize.height * 2),
                action  = function()
                    --服务器功能模块是否开放 公会神兽
                    if NetworkResData:moduleIsOpenInServer(ModuleSub.eGodBeastGuild) then
                        self:addChild(require("Guild.GuildAngelLayer").new())
                    else
                        ui.showFlashView{parent = self, text = TR("功能未开放"),}
                    end
                end
            })
    end


    -- 创建按钮
    for i, v in ipairs(btnInfo) do
        -- 按钮大小
        local btnSize = Ctrl.getImageSize(v.img)

        local btn = ui.newButton{
            normalImage   = v.img,
            position      = v.pos or cc.p(((i - 1) % 5 + 1) * 110,  600 - math.ceil(i / 5) * 80),
            clickAction = function(...)
                if v.authId and not GuildCommon.isHavePowerByJob(v.authId) then
                    return ui.showFlashView{parent = self, text = TR("权限不足"),}
                end
                v.action(...)
            end,
        }

        -- 按钮名?
        if v.textBg then
            -- 创建名字底图
            local textLabel = ui.createLabelWithBg{
                bgFilename = "gh_54.png",
                labelStr = v.text,
                fontSize = 32,
                fontName = _FONT_PANGWA,
                alignType = ui.TEXT_ALIGN_LEFT,
                offset = 18,
            }
            textLabel:setPosition(btnSize.width / 2 + 20, 50)
            btn:addChild(textLabel)
        end
        self.mBgSprite:addChild(btn)

        -- 小红点?
        if v.redDotFunc then
            local dot = ui.createBubble{ needFlash = true, }
            dot:setPosition(btnSize.width * 0.85, btnSize.height * 0.8)
            dot:setVisible(false)
            btn:addChild(dot)

            table.insert(self.mRedDotInfo, {
                dot = dot,
                func = v.redDotFunc,
            })
        end

        -- 特效
        if v.effect then
            local params = {
                parent      = btn:getExtendNode(),
                effectName  = "effect_ui_quanyecagonghui",
                scale       = 1,
                loop        = true,
                endRelease  = false,
            }
            params = table.deepMerge(params, v.effect)
            -- params.position = cc.p(btnSize.width / 2 + v.effect.position.x, btnSize.height / 2 + v.effect.position.y)
            ui.newEffect(params)
        end
    end
end

function GuildHomeScene:onEnterTransitionFinish( ... )
    if not self.mOnEnterTransitionFinished then
        self.mOnEnterTransitionFinished = true

        -- 背景图大小
        local bgSize = self.mBgLayer.mBgSize

        -- 创建顶部信息
        local safeTopLeft = self.mSafeTopLeft or cc.p(0, bgSize.height)
        local safeBottomRight = self.mSafeBottomRight or cc.p(bgSize.width, 0)
        local centerX = (safeTopLeft.x + safeBottomRight.x) * 0.5
        self.mTopInfoView = self:createTopInfoView()
        self.mTopInfoView:setPosition(centerX, safeTopLeft.y - self.mTopInfoView:getContentSize().height / 2)
        self.mBgSprite:addChild(self.mTopInfoView)

        -- 创建底部信息
        self.mBottomInfoView = self:createBottomInfoView()
        self.mBottomInfoView:setAnchorPoint(cc.p(0.5, 0))
        self.mBottomInfoView:setPosition(centerX, safeBottomRight.y)
        self.mBgSprite:addChild(self.mBottomInfoView)

        -- 网络数据
        if not NetworkResData:getGuildInfo().GuildInfo["Id"] then -- 没有缓存的公会数据则请求
            NetworkResData:clearGuildInfo()     -- 清除公会缓存数据(包括IsEnterGuild)
            self:requestGuildInfo()
        else
            local curDate = os.date("*t", NetworkResData:getGuildInfo().TimeTick or 0)
            if NetworkResData:getServerData().day ~= curDate.day then
                NetworkResData:clearGuildInfo()     -- 清除公会缓存数据(包括IsEnterGuild)
                self:requestGuildInfo()
                return
            end

            self:refreshView()
        end
    end
end

-- 创建顶部信息
function GuildHomeScene:createTopInfoView()
    local bgSize = Ctrl.getImageSize("gh_45.png")
    local bgSprite = cc.Sprite:create("gh_45.png")

    -- 姓名底图
    local nameBg = cc.Sprite:create("c_11.png")
    nameBg:setPosition(bgSize.width / 2, bgSize.height / 2 + 2)
    bgSprite:addChild(nameBg)

    --  贡献底图
    local ctributeBgSize = Ctrl.getImageSize("dwdh_19.png")
    local ctributeBg = cc.Sprite:create("dwdh_19.png")
    ctributeBg:setPosition(bgSize.width / 2, 0)
    ctributeBg:setAnchorPoint(cc.p(0.5, 1))
    ctributeBg:setScaleX(2.5)
    ctributeBg:setScaleY(0.5)
    bgSprite:addChild(ctributeBg)

    local labelInfo = {
        [1] = {   -- 公会名
            text    = "",
            font    = _FONT_PANGWA,
            size    = 28,
            pos     = cc.p(bgSize.width / 2, bgSize.height / 2 + 2),
            anchor  = cc.p(0.5, 0.5),
            needOutLine = true,
        },
        [2] = {   -- 等级
            text    = "",
            font    = _FONT_PANGWA,
            size    = 29,
            pos     = cc.p(105, bgSize.height / 2),
            anchor  = cc.p(0, 0.5),
            color   = ColorList.ccGreen,
            needOutLine = true,
        },
        [3] = {   -- 排名
            text    = "",
            font    = _FONT_PANGWA,
            size    = 29,
            pos     = cc.p(bgSize.width - 75, bgSize.height / 2),
            anchor  = cc.p(0, 0.5),
            color   = ColorList.ccGreen,
            needOutLine = true,
        },
        [4] = {  -- 公会资金数值
            text    = "",
            font    = _FONT_PANGWA,
            size    = 24,
            pos     = cc.p(230, 0),
            anchor  = cc.p(0, 1),
            color   = ColorList.ccGold,
            needOutLine = true,

        },
        [5] = {  -- 成员数量
            text    = "",
            font    = _FONT_PANGWA,
            size    = 24,
            pos     = cc.p(500, 0),
            anchor  = cc.p(0, 1),
            color   = ColorList.ccGold,
            needOutLine = true,
        },
        [6] = {   -- "等级:"
            text    = TR("等级:"),
            size    = 26,
            pos     = cc.p(100, bgSize.height / 2),
            anchor  = cc.p(1, 0.5),
            font    = _FONT_PANGWA,
            color   = ColorList.ccGold,
            needOutLine = true,
        },
        [7] = {   -- "排名:"
            text    = TR("排名:"),
            size    = 26,
            pos     = cc.p(bgSize.width - 75, bgSize.height / 2),
            anchor  = cc.p(1, 0.5),
            font    = _FONT_PANGWA,
            color   = ColorList.ccGold,
            needOutLine = true,
        },
        [8] = {   -- "公会贡献:"
            text    = TR("公会资金:"),
            size    = 24,
            pos     = cc.p(230, 0),
            font    = _FONT_PANGWA,
            anchor  = cc.p(1, 1),
            needOutLine = true,
        },
        [9] = {
            text    = TR("会员:"),
            size    = 24,
            font    = _FONT_PANGWA,
            pos     = cc.p(500, 0),
            anchor  = cc.p(1, 1),
            needOutLine = true,
        },
    }

    local labels = {}
    for i, v in ipairs(labelInfo) do
        v.x = v.pos.x
        v.y = v.pos.y
        v.pos = nil
        local label = ui.newLabel(v)
        if v.anchor then
            label:setAnchorPoint(v.anchor)
        end
        bgSprite:addChild(label)

        labels[i] = label
    end

    -- 设置公会名
    function bgSprite:setGuildName(name)
        labels[1]:setString(name)
    end

    -- 设置公会等级
    function bgSprite:setGuildLevel(lv)
        labels[2]:setString(tostring(lv))
    end

    -- 设置公会排名
    function bgSprite:setGuildRank(lv)
        labels[3]:setString(tostring(lv))
    end

    -- 设置公会资金
    function bgSprite:setGuildBund(num)
        labels[4]:setString(tostring(num))
    end

    -- 设置成员数量
    function bgSprite:setMemberCount(num, guildLv)
        require("Config.GuildLvRelation")
        local lv = tonumber(guildLv) or 1
        local row = GuildLvRelation.items[lv] or GuildLvRelation.items[#GuildLvRelation.items]
        local maxNum = (row and row.memberNumMax) or 20
        labels[5]:setString(string.format("%s/%s", tostring(num or 0), tostring(maxNum)))
    end

    return bgSprite
end

-- 创建底部信息
function GuildHomeScene:createBottomInfoView()
    local pageViewSize = Ctrl.getImageSize("gh_46.png")
    -- 背景框
    local bgSprite = cc.Sprite:create("gh_46.png")

    local tabType = {
        eChat = 1,
        eNotice = 2,
    }
    -- 公会聊天、公会公告
    local TabView = require("Common.TabView")
    local tempTabView = TabView.new({
        normalImage = "c_10.png",
        selectedImage = "c_9.png",
        disabledImage = "c_10.png",
        default = tabType.eChat,
        tabList= {{text = TR("聊天"), tag = tabType.eChat, x = 0, y = pageViewSize.height},
            {text = TR("公告"), tag = tabType.eNotice, x = 120, y = pageViewSize.height},
        },    -- 需要显示tab 按钮的列表
        tabMargin = 5,              -- tab 按钮间的间隙
        tabPosition = TabView.eTop, -- tab 按钮相对于cell的位置
        tabAlign = TabView.eCenter,  -- tab 按钮相对于cell的排列方式
        cellSize = pageViewSize,         -- cell 显示区域大小
        cellHandler= function(parent, index)    -- 属性cell页面的回调
            if not tolua.isnull(self.mChatLayer) then
                self.mChatLayer:removeFromParent()
            end

            if index == tabType.eChat then
                -- 聊天发送消息按钮
                local sendBtnHalfW = Ctrl.getImageSize("gh_44.png").width * 0.5
                local btnSendMsg = ui.newButton{
                    normalImage = "gh_44.png",
                    position    = cc.p(pageViewSize.width - sendBtnHalfW - 8, 30),
                    clickAction = function()
                        self:createSendMsgInputLayer(TR("公会聊天"), "", function(text)
                        -- 判断权限
                            if not GuildCommon.isHavePowerByJob(7) then
                                return ui.showFlashView{parent = self, text = TR("权限不足")}
                            elseif string.asciilen(text) > 40 then
                                return ui.showFlashView{parent = self, text = TR("最多输入20字")}
                            end
                            self:requestModifyNotice(text)
                        end)
                    end
                }
                parent:addChild(btnSendMsg, 2)

                self.mChatLayer = require("Chat.ChatLayer").new({
                        guild = true,
                        pageViewSize = cc.size(pageViewSize.width - 10, pageViewSize.height - 10),
                    })
                self:addChild(self.mChatLayer)
                --创建公会聊天信息
                -- parent:addChild(require("Chat.ChatLayer").createGuildChatListView(pageViewSize))
            elseif index == tabType.eNotice then
                local guidInfo = NetworkResData:getGuildInfo()
                local tempNotice = guidInfo and guidInfo.GuildInfo and guidInfo.GuildInfo.Notice or ""
                local tempLabel = ui.newLabel({
                    text = tempNotice,
                    size = 22,          -- 显示字体的大小,默认为24号字
                    color = ColorList.ccBlue,

                    align = ui.TEXT_ALIGN_LEFT,
                    valign = ui.TEXT_VALIGN_TOP,
                    dimensions = cc.size(pageViewSize.width - 20, pageViewSize.height - 20),
                })
                tempLabel:setPosition(cc.p(pageViewSize.width / 2, pageViewSize.height / 2))
                parent:addChild(tempLabel)
                -- 编辑公告按钮
                local editBtnHalfW = Ctrl.getImageSize("gh_44.png").width * 0.5
                local btnSendMsg = ui.newButton{
                    normalImage = "gh_44.png",
                    position    = cc.p(pageViewSize.width - editBtnHalfW - 8, 30),
                    clickAction = function()
                        if not GuildCommon.isHavePowerByJob(6) then
                            return ui.showFlashView({parent = self, text = TR("权限不足")})
                        end
                        self:createNoticeInputLayer(TR("公告修改"), tempNotice, function(text)
                            self:requestUpdateNotice(text, function(retRes)
                                tempNotice = text
                                tempLabel:setString(text)
                            end)
                        end)
                    end
                }
                parent:addChild(btnSendMsg, 2)
            end
        end,
    })
    tempTabView:setPosition(0, 0)
    bgSprite:addChild(tempTabView)
    for _, item in pairs(tempTabView:getTabs() or {}) do
        item:setScale(0.7)
    end

    return bgSprite
end

-- 解析表情字符为 {bq_1.png} 格式
function GuildHomeScene:faceStrUnpack( str )
   --转换后的字符长度
    local len = 0

    local function splitStrBySep(srcStr, separator)
        local ret, sepArray = {}, {}
        if not srcStr or not separator then
            return ret
        end
        while string.len(srcStr) > 0 do
            local i, j = string.find(srcStr, separator)
            if (not i) then
                ret[#ret + 1] = srcStr
                break
            end
            if (i >= 1) then
                ret[#ret + 1] = string.sub(srcStr, 1, i - 1)
                table.insert(sepArray, string.sub(srcStr, i, j))
            end
            if (string.len(srcStr) <= j) then
                srcStr = ""
            else
                srcStr = string.sub(srcStr, j + 1, string.len(srcStr))
            end
        end
        return ret, sepArray
    end

    local textList, faceList = splitStrBySep(str, "@%d+ ?")
    local function faceStrFormat( faceStr ,sLen)
        local number = faceStr:sub(faceStr:find("%d+"))
        if tonumber(number) > 40 then
            sLen = sLen + faceStr:utf8len()
            return faceStr
        else
            sLen = sLen  + 1
            return " {bq_" .. number .. ".png}"
        end
    end

    local result = ""
    for k,v in pairs(textList) do
        result = result .. v
        len = len + v:utf8len()
        if faceList[k] then
            result = result .. faceStrFormat(faceList[k],len)
        end
    end
    if not faceList then
        faceList = {}
    end
    return result,len + #faceList
end

-- 创建发送聊天消息输入框
function GuildHomeScene:createSendMsgInputLayer(title, context, callBack)
    local bgSize = Ctrl.getImageSize("c_43.png")

    local ChatLayer = require("Chat.ChatLayer")


    local layer = require("Common.MessageBoxLayer").new{
        bgImage           = "c_43.png",
        closeBtnImage     = "c_15.png",
        closeBtnPos       = cc.p(bgSize.width - 50, bgSize.height - 80),
        title             = title,
        middleBtnTitle    = TR("发送"),
        middleBtnCallback = function(layer)
            local text = layer.mEditBox:getText()
            --callBack(string.trim(text))
 
            --判定长度
            local  temp,len = self:faceStrUnpack(text)

            if ChatMng:isConnected() then
                if len == 0 then
                    ui.showFlashView({parent = self, text = TR("消息不能为空")})
                elseif len > ChatLayer.getMaxChatLen() then
                    ui.showFlashView({parent = self,
                        text = string.format(TR("消息长度不能超过%s"), ChatLayer.getMaxChatLen())})
                elseif self.lastChatTime
                        and NetworkResData:getCurrentTime() - self.lastChatTime <= ChatLayer.getChatCD()
                    then
                    local timeLeft = ChatLayer.getChatCD() - (NetworkResData:getCurrentTime() - self.lastChatTime)
                    timeLeft = math.ceil(timeLeft)
                    ui.showFlashView({parent = self, image = nil, text = TR("发送消息过于频繁,请") .. timeLeft .. TR("秒后重试")})
                else
                    ChatMng:sendMessage(ChatMng.CHANNEL_TYPE_UNION, text)
                    layer:removeFromParent()
                    self.lastChatTime = NetworkResData:getCurrentTime()
                end
            else
                ui.showFlashView({parent = self, image = nil, text = TR("网络未连接")})
            end
        end,
        DIYUiCallback = function(layer, bgSprite, bgSize)
            local function onEdit(event, editbox)
                if event == "began" then
                    -- 开始输入
                elseif event == "changed" then
                    -- 输入框内容发生变化
                    local _text = editbox:getText()
                    local _trimed = string.trim(_text)
                    if _trimed ~= _text then
                        editbox:setText(_trimed)
                    end
                elseif event == "ended" then
                    -- 输入结束
                elseif event == "return" then
                    -- 从输入框返回
                end
            end

            -- 创建编辑框
            local size = cc.size(bgSize.width - 130, bgSize.height - 300)
            layer.mEditBox = ui.newEditBox{
                image      = "c_54.png",
                size       = size,
                x          = bgSize.width / 2,
                y          = 170,
                fontSize   = 24,
                multiLines = true,
                listener   = onEdit,
            }
            layer.mEditBox:setAnchorPoint(cc.p(0.5, 0))
            layer.mEditBox:setText(context or "")
            layer.mEditBox:setPlaceHolder(TR("请点击输入..."))
            bgSprite:addChild(layer.mEditBox)

            layer.w = bgSprite:getContentSize().width
            layer.h = bgSprite:getContentSize().height
            layer.updateEditBox = function(instance, index )
                -- body
                layer.mEditBox:setRichText(layer.mEditBox:getText() .. "@" .. index .. " ")
            end

            --editbox使用richtext
            local imageSize = ui.getImageSize("c_54.png")
            ChatLayer:richTextEditBox(layer.mEditBox,imageSize.width,imageSize.height)

            --表情按钮
            local faceButton = ui.newButton({
                    normalImage = "lt_6.png",
                    position = cc.p(bgSize.width * 0.78, bgSize.height * 0.22),
                     clickAction = function( ... )
                        -- 添加表情选择框
                        local faceLayer
                        faceLayer = self:showFaceContainer(function (faceIndex)
                            layer.mEditBox:setVisible(true)
                            layer.mEditBox:setRichText(layer.mEditBox:getText() .. "@" .. faceIndex .. " ")
                            faceLayer:removeFromParent()
                        end)
                        faceLayer:setPosition(cc.p(bgSize.width * 0.75, 150))
                        bgSprite:addChild(faceLayer)
                        layer.mEditBox:setVisible(false)
                     end
                })
            bgSprite:addChild(faceButton)
        end
    }

    self:addChild(layer)
end

-- 添加表情选择框
function GuildHomeScene:showFaceContainer(callback)
    local bgSprite = cc.Sprite:create("lt_7.png")
    bgSprite:setAnchorPoint(cc.p(0.875, 0))

    --表情图片为 bq_1 - 40.png
    local w,h = bgSprite:getContentSize().width,bgSprite:getContentSize().height

    --一共40个 4排 一排10个
    local PositionArrange = require("System.SystemLayer"):getPositionArrange()
    local arrange = PositionArrange:create(cc.p(w * 0.074,h * 0.85),55,-55,500,500)
    for i = 1,40 do
        local faceImage = "bq_" .. i .. ".png"
        local faceBt = ui.newButton({
            normalImage = faceImage,
            position = arrange:arrange(),
            clickAction = function( ... )
                -- 回调
                callback(i)
            end
        })
        faceBt:setScale(0.43)
        bgSprite:addChild(faceBt)
    end

    return bgSprite
end

-- 创建修改公告输入框
function GuildHomeScene:createNoticeInputLayer(title, context, callBack)
    local bgSize = Ctrl.getImageSize("c_43.png")
    local layer = require("Common.MessageBoxLayer").new{
        bgImage           = "c_43.png",
        closeBtnImage     = "c_15.png",
        closeBtnPos       = cc.p(bgSize.width - 50, bgSize.height - 80),
        title             = title,
        middleBtnTitle    = TR("修改"),
        middleBtnCallback = function(layer)
            local text = layer.mEditBox:getText()
            if string.asciilen(text) > 40 then
                return ui.showFlashView{parent = self, text = TR("最多输入40字")}
            end
            callBack(text)
            layer:removeFromParent()
        end,
        DIYUiCallback = function(layer, bgSprite, bgSize)
            -- 创建编辑框
            local size = cc.size(bgSize.width - 130, bgSize.height - 300)
            layer.mEditBox = ui.newEditBox{
                image      = "c_54.png",
                size       = size,
                x          = bgSize.width / 2,
                y          = 170,
                fontSize   = 24,
                multiLines = true,
            }
            layer.mEditBox:setAnchorPoint(cc.p(0.5, 0))
            layer.mEditBox:setText(context or "")
            bgSprite:addChild(layer.mEditBox)
        end
    }
    self:addChild(layer)
end

-- 刷新界面数据
function GuildHomeScene:refreshView()
    local guildInfo = NetworkResData:getGuildInfo().GuildInfo
    if not guildInfo or not guildInfo.Id then
        return
    end

    -- 公会名
    self.mTopInfoView:setGuildName(guildInfo["Name"] or "")
    -- 公会等级
    self.mTopInfoView:setGuildLevel(guildInfo["Lv"] or 1)
    -- 公会排名
    self.mTopInfoView:setGuildRank(guildInfo["RandNum"] or 0)
    -- 公会资金
    self.mTopInfoView:setGuildBund(guildInfo["GuildFund"] or 0)
    -- 公会成员数量
    self.mTopInfoView:setMemberCount(guildInfo["MemberCount"] or 0, guildInfo["Lv"] or 1)

    -- 小红点
    self:refreshRedDot()

    if self.mShowSubModule then
        if self.mShowSubModule == "contribute" then
            -- 公会捐献
            self:addChild(require("Guild.GuildContributeLayer").new())
        end

        self.mShowSubModule = nil
    end
end

-- 刷新小红点
function GuildHomeScene:refreshRedDot()
    for _, v in ipairs(self.mRedDotInfo) do
        v.dot:setVisible(v.func())
    end
end

--[[-- * * * * * 网络 * * * * * --]]--

-- 请求公会信息
function GuildHomeScene:requestGuildInfo()
    LoadingWait:begin(self)
    HttpRequest("Guild", "GetGuildInfo", nil, function(res)
        LoadingWait:ends()
        if res and res.Status == 0 and res.Value and res.Value["GuildInfo"] and res.Value["GuildInfo"].Id then
            NetworkResData:getPlayerInfo().GuildId = res.Value["GuildInfo"].Id
            NetworkResData:getPlayerInfo().GuildName = res.Value["GuildInfo"].Name
            NetworkResData:updateGuildInfo(res.Value)
            NetworkResData:updateGuildInfo({
                TimeTick = res.TimeTick,
            })

            self:refreshView()
        end
    end)
end

-- 修改公告数据请求
function GuildHomeScene:requestUpdateNotice(notice, callback)
    LoadingWait:begin(self)
    HttpRequest("Guild", "UpdateNotice", {notice}, function(retRes)
        LoadingWait:ends()
        if retRes and retRes.Status == 0 then

            callback(retRes.Status)
        end
    end)
end

--获取玩家的公会奖励列表 都是斗舞大会发的奖励
function GuildHomeScene:requestGuildReward( ... )
    -- body
    LoadingWait:begin(self)
    HttpRequest("GuildReward", "Rewars", {}, function(retRes)
        LoadingWait:ends()
        if retRes and retRes.Status == 0 then
            --保存获取玩家的公会奖励
            self.GuildRewardList = retRes.Value

            --[[local list = {
                [1] = {
                    ["PlayerAttr"] = {
                        [1] = {
                            ["ResourceTypeSub"] = 1112,
                            ["Num"] = 12750,
                        },
                    },
                },
            }

            self.GuildRewardList = {}
            self.GuildRewardList[1] = {}
            self.GuildRewardList[1].ResourceList = list
            self.GuildRewardList[2] = {}
            self.GuildRewardList[2].ResourceList = list]]

            if #self.GuildRewardList ~= 0 then
                self:createDrawGuildReward()
            end

        end
    end)
end

--创建领取公会奖励按钮
function GuildHomeScene:createDrawGuildReward( ... )
    -- body
    local drawBt
    drawBt = ui.newButton({
            normalImage = "c_106.png",
            clickAction = function( ... )
                -- body
                --弹出领取奖励提示框
                local mMessageBoxLayer
                mMessageBoxLayer = require("Common.MessageBoxLayer").new({
                        bgImage = "c_43.png",
                        title = TR("提示"),
                        closeBtnImage = "c_15.png",
                        middleBtnTitle = TR("领取"),
                        middleBtnCallback = function(target)
                            --领取全部奖励
                            local idVec = {}

                            for k,v in pairs(self.GuildRewardList) do
                                table.insert(idVec,v.Id)
                            end  

                            LoadingWait:begin(self)
                            HttpRequest("GuildReward", "DrawGiftBags", {idVec}, function(retRes)
                                LoadingWait:ends()
                                if retRes and retRes.Status == 0 then
                                    --成功领取奖励
                                    ui.showFlashView{parent = self, text = TR("成功领取奖励"),}
                                    --删掉按钮
                                    if not tolua.isnull(drawBt) then
                                        drawBt:removeFromParent()
                                    end
                                end
                            end)
                            
                            mMessageBoxLayer:removeFromParent()

                        end,
                        DIYUiCallback = function(target, BgSprite, mBgSize)
                        end
                    })
                self:addChild(mMessageBoxLayer)

                --描述字
                local lableText = ui.newLabel{
                    text = TR("你的公会在斗武大会获得出色排名，殿下你也有出色表现，获得如下奖励"),
                    size = 24,
                    outlineColor = nil,
                    color = ColorList.ccBlack
                }
                lableText:setMaxLineWidth(400)
                lableText:setPosition(cc.p(mMessageBoxLayer.mBgSize.width / 2, mMessageBoxLayer.mBgSize.height * 0.68))
                mMessageBoxLayer.mBgSprite:addChild(lableText) 

                local function concatTable( desk,src )
                    -- body
                    for k,v in pairs(src) do
                        desk[#desk + 1] = clone(v)
                    end
                end

                --显示奖励
                local newList = {}
                for k,v in pairs(self.GuildRewardList or {}) do
                    if type(v.ResourceList) == "table" then
                        concatTable(newList, v.ResourceList)
                    end
                end
                
                local mCellSize = mMessageBoxLayer.mBgSprite:getContentSize()

                local subCellSize = cc.size(120, 140)
                local subListView = ccui.ListView:create()
                subListView:setDirection(ccui.ScrollViewDir.horizontal)
                subListView:setBounceEnabled(true)
                subListView:setContentSize(cc.size(mCellSize.width * 0.8, subCellSize.height))
                subListView:setPosition(cc.p(mCellSize.width * 0.1, mCellSize.height * 0.35))
                mMessageBoxLayer.mBgSprite:addChild(subListView)
                for index, item in pairs(newList) do
                    local subLvItem = ccui.Layout:create()
                    subLvItem:setContentSize(subCellSize)
                    subListView:pushBackCustomItem(subLvItem)
                    -- 创建卡牌
                    local tempCard = require("Common.CardNode").new({isBigCard = false, isTouchEnabled = false,})
                    tempCard:setCardData({
                        resourceTypeSub = item.ResourceTypeSub, -- 资源类型
                        modelId = item.ModelId,  -- 模型Id
                        num = item.Count or item.Num or 0, -- 资源数量
                        cardShowAttrs = {CardShowAttr.eBorder, CardShowAttr.eName, CardShowAttr.eNum, CardShowAttr.eDebris}, -- 卡牌上需要显示的属性，枚举 CardShowAttr 值的集合
                    })
                    local cardSize = tempCard:getContentSize()
                    tempCard:setPosition(cc.p(cardSize.width / 2, cardSize.height / 2 + 30))
                    subLvItem:addChild(tempCard)
                end
            end
        })
    local leftTopPos = self.mSafeTopLeft or cc.p(0, bgSize.height)
    self.mBgSprite:addChild(drawBt)
    drawBt:setPosition(leftTopPos.x + 50,leftTopPos.y - 270)

    --添加小红点
    local dot = ui.createBubble{ needFlash = true, }
    drawBt:addChild(dot)
    dot:setPosition(drawBt:getContentSize().width * 0.8,drawBt:getContentSize().height * 0.8)
end

return GuildHomeScene

--[[
--
*职位任免、成员列表
*佣兵

*商城
*建筑升级

*人事审批、申请、创建、公会排行
*公告、宣言
*建设、捐献记录

*捐献、公会管理页

--
-----------------------------------
1   PostChange  职务任免
2   BuildingUp  建筑升级
3   MemberOut   人员踢出
4   MemberIn    人员审核
5   MemberInAuto    免审核
6   ReleaseNotice   发布公告
7   ReleaseDeclaration  发布宣告
-- ]]
