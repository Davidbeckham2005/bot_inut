--[[
    文件名：RoleInforLayer
	描述：角色信息
	创建人：黄涛（大）
	创建时间：2014.07.25
-- ]]

require("Config.VitConfig")
require("Config.StaConfig")

local RoleInforLayer = class("RoleInforLayer", function()
--    local bgSize = ui.getImageSize("c_43.png")
    return CCLayerExtend.extend(require("Common.ModalColorLayer").new({
--        color4B = cc.c4b(0, 0, 0, 180),
        bgImage = "c_181.png",
        closeBtnImage = "c_15.png",
        title = TR("角色信息"),
--        closeBtnPos = cc.p(bgSize.width, bgSize.height)
    }))
end)
--[[
--参数
 alterInforCallBack:成功修改玩家信息之后的回调函数
-- ]]
function RoleInforLayer:ctor(alterInforCallBack)

    self.mAlterCallBack = alterInforCallBack

    --获得角色信息
    local formationInfo = NetworkResData:getFormationInfo()
    local roleInforData = NetworkResData:getPlayerInfo()

    --自己的头像
    -- 玩家主角头像
    local headPos = cc.p(self.mBgSize.width * 0.1, self.mBgSize.height * 0.72)
    self.mHead = createCardNode({resourceTypeSub = ResourcetypeSub.eHero, 
        modelId = NetworkResData:getPlayerInfo().HeadImageId or 0, 
        cardShowAttrs = {CardShowAttr.eBorder,CardShowAttr.eRank},
        fashionModelId = roleInforData.FashionModelId,
        PVPInterLv = roleInforData.PVPInterLv
    })
    self.mHead:setPosition(headPos)
    self.mBgSprite:addChild(self.mHead)
    --名字
    local playerName = ui.newLabel({
        text = roleInforData.PlayerName,
        size = 24,
        color = ColorList.ccWhite,
        font = _FONT_DEFAULT,
        needOutLine = true,
    })
    playerName:setAnchorPoint(cc.p(0, 1))
    playerName:setPosition(cc.p(self.mBgSize.width * 0.18, self.mBgSize.height * 0.8))
    self.mBgSprite:addChild(playerName)

    -- 战斗力背景
    local fapSprite = cc.Sprite:create("sy_101.png")
    fapSprite:setPosition(cc.p(self.mBgSize.width * 0.18, self.mBgSize.height * 0.65))
    fapSprite:setAnchorPoint(cc.p(0, 0.5))
    self.mBgSprite:addChild(fapSprite)

    --战斗力
    self.mFAPLabel = ui.newLabel({
        text = " " .. NumberToBigUnit(roleInforData.FAP),
        font = _FONT_TITLE,
        size = 28,
        color = ColorList.ccWhite,
        needOutLine = true,                  -- 是否需要描边
        x = 100,
        y = 16,
    })
    self.mFAPLabel:setAnchorPoint(cc.p(0, 0.5))
    fapSprite:addChild(self.mFAPLabel)

    local info =  NetworkResData:getServerInfo(true)
    --服务器
    local infoLabel = ui.newLabel({
        text = TR("所在服务器: ") .. info.ServerName,
        size = 24,
        font = _FONT_TITLE,
        color = ColorList.ccOranger,
        needOutLine = true,
    })
    infoLabel:setPosition(cc.p(self.mBgSize.width * 0.04, self.mBgSize.height * 0.54))
    infoLabel:setAnchorPoint(cc.p(0,0.5))
    self.mBgSprite:addChild(infoLabel)


    --月卡所剩天数
    local monthDay = ui.newLabel({
        text = TR("{fbfe00}月卡所剩天数: {ffffff}未激活"),
        size = 24,
        font = _FONT_TITLE,
        needOutLine = true,
    })
    monthDay:setPosition(cc.p(self.mBgSize.width * 0.04, self.mBgSize.height * 0.44))
    monthDay:setAnchorPoint(cc.p(0,0.5))
    self.mBgSprite:addChild(monthDay)

    local monthCardDays = tonumber(roleInforData.MonthCardExpireTime) or 0
    if monthCardDays > 0 then
        monthDay:setString(string.format(TR("{fbfe00}月卡所剩天数: {ffffff}%d{fbfe00} 天"), monthCardDays))
    end

    local pInfo = NetworkResData:getPlayerInfo() or {}
    local rawUid = tostring(pInfo.PlayerId or NetworkResData:getUserLoginInfo().UserID or "")
    local shortUid = string.len(rawUid) > 20 and (string.sub(rawUid, 1, 18) .. "...") or rawUid
    if string.match(shortUid, "^%d+$") and string.len(shortUid) > 3 then
        local rev = string.reverse(shortUid)
        rev = string.gsub(rev, "(%d%d%d)", "%1.")
        rev = string.gsub(rev, "%.$", "")
        shortUid = string.reverse(rev)
    end
    local userIdLabel = ui.newLabel({
        text        = string.format("UID: %s", shortUid),
        size        = 19,
        needOutLine = true,
        font        = _FONT_PANGWA,
        color       = ColorList.ccGold,
    })
    userIdLabel:setAnchorPoint(cc.p(0,0.5))
    userIdLabel:setPosition(cc.p(self.mBgSize.width * 0.44, self.mBgSize.height * 0.54))
    self.mBgSprite:addChild(userIdLabel)

        --灰色底图
    local huiBgSprite = cc.Scale9Sprite:create("sy_93.png")
    huiBgSprite:setContentSize(cc.size(705,150))
    huiBgSprite:setPosition(cc.p(self.mBgSize.width * 0.5, self.mBgSize.height * 0.22))
    self.mBgSprite:addChild(huiBgSprite)

    --耐力体力节点
    self.mStaNode = cc.Node:create()
    self.mBgSprite:addChild(self.mStaNode)
    --更换头像节点
    self.mHeadNode = cc.Node:create()
    self.mBgSprite:addChild(self.mHeadNode)

    --更换头像，购买月卡，礼包兑换
    local btnInfos = {
        {
            normalImage = "c_7.png",
            text = TR("更换头像"),
            clickAction = function()
                self.mStaNode:setVisible(not self.mStaNode:isVisible())
                self.mHeadNode:setVisible(not self.mHeadNode:isVisible())
               if  self.mHeadNode:isVisible() then
                   self.mChangeNameBtn:setTitleText(TR("返回"))
               else
                   self.mChangeNameBtn:setTitleText(TR("更换头像"))
               end
            end
        },
    }
    if NetworkResData:moduleIsOpenInServer(ModuleSub.eMonthCard) then
        table.insert(btnInfos,{
                    normalImage = "c_77.png",
                    text = TR("购买月卡"),
                    clickAction = function()
                        local isOpen, retInfo = NetworkResData:modulePlayerIsOpen(ModuleSub.eMonthCard)
                        if not isOpen then
                            ui.showFlashView({parent = self, text = retInfo.openMessage,})
                            return
                        end
                        game.replaceScene(require("Store.RechargeScene").new(nil, ModuleSub.eMonthCard), "CCtransitionCrossFade", 0.15)
                    end
                })
    end
    -- 如果礼包兑换模块已开放则显示礼包兑换按钮
    if NetworkResData:moduleIsOpenInServer(ModuleSub.eExtraActivityCDK) then
        table.insert(btnInfos, {
            normalImage = "c_77.png",
            text = TR("礼包兑换"),
            clickAction = function()
                game.replaceScene(require("ExtraActivity.ExtraActivityScene").new({moduleId = ModuleSub.eExtraActivityCDK}),"CCTransitionShrinkGrow", 0.2)
            end
        })
    end

    for index, btnInfo in pairs(btnInfos) do
        local pButton = ui.newButton(btnInfo)
        pButton:setPosition(cc.p(self.mBgSize.width * 0.83, self.mBgSize.height * (0.79 - (index -1) * 0.15)))
        self.mBgSprite:addChild(pButton)
        if index == 1 then
            self.mChangeNameBtn =  pButton
        end
    end


    --改名按钮
    local changeNameButton = ui.newButton(
        {
            normalImage = "c_8.png",
            text = TR("更 名"),
            outlineColor = ColorList.ccOutline,
            position = cc.p(self.mBgSize.width * 0.5, self.mBgSize.height * 0.77),
            clickAction = function()
                self.messageBox = require("Common.MessageBoxLayer").new({
                    bgImage = "c_43.png",
                    title = TR("修改昵称"),
                    closeBtnImage = "",
                    DIYUiCallback = function(target, BgSprite, mBgSize)
                        local bgKuang = cc.Sprite:create("sy_55.png")
                        bgKuang:setPosition(cc.p(mBgSize.width * 0.5, mBgSize.height * 0.48))
                        BgSprite:addChild(bgKuang)

                        --提示
                        local lable =  ui.newLabel({
                            text = TR("随机一个昵称或输入新昵称"),
                            font = _FONT_DEFAULT,
                            size = 24,
                            needShadow = true
                        })
                        lable:setPosition(cc.p(mBgSize.width * 0.5, mBgSize.height * 0.72))
                        lable:setColor(cc.c3b(0xfb,0xfe,0x00))
                        BgSprite:addChild(lable)

                        self.mNameEditBox = ui.newEditBox({
                            image = "c_71.png",
                            multiLines = false,
                            size = cc.size(320, 40),
                            fontColor = ColorList.ccBlack,
                            listener = function()
                            end
                        })
                        self.mNameEditBox:setPlaceHolder(TR("请输入新的昵称"))
                        self.mNameEditBox:setPosition(cc.p(mBgSize.width * 0.4, mBgSize.height * 0.57))
                        BgSprite:addChild(self.mNameEditBox)

                        --骰子按钮
                        local randomName = ui.newButton(
                            {
                                normalImage = "c_65.png",
                                position = cc.p(mBgSize.width * 0.8, mBgSize.height * 0.57),
                                clickAction = function()
--                                    if self.nameList and #self.nameList >0 then
--                                        local  num = math.random(1, #self.nameList)
--                                        self.mNameEditBox:setText(self.nameList[num])
--                                    else
--                                        self:requestRandomName()
--                                    end
                                    local name = self:getRandomName()
                                    self.mNameEditBox:setText(name)
                                end,
                            }
                        )
                        BgSprite:addChild(randomName)
                        --关闭按钮
                        local closeButton = ui.newButton(
                            {
                                normalImage = "c_15.png",
                                position = cc.p(mBgSize.width * 0.91, mBgSize.height * 0.9),
                                clickAction = function()
                                    target:removeFromParentAndCleanup(true)
                                    self:removeFromParentAndCleanup(true)
                                end,
                            }
                        )
                        BgSprite:addChild(closeButton)

                        --消耗
                        local xiaohao =  ui.newLabel({
                            text = TR("消耗:"),
                            font = _FONT_DEFAULT,
                            size = 24,
                        })
                        xiaohao:setPosition(cc.p(mBgSize.width * 0.18, mBgSize.height * 0.45))
                        xiaohao:setColor(ColorList.ccBlack)
                        BgSprite:addChild(xiaohao)

                        local book = ui.createLabelWithBg(
                            {
                                bgFilename = "c_1122.png",
                                labelStr = "x 1",
                                alignType = ui.TEXT_ALIGN_LEFT,
                                offsetRate = 1.1,
                            }

                        )
                        book:setPosition(cc.p(mBgSize.width * 0.3, mBgSize.height * 0.45))
                        BgSprite:addChild(book)

                        --消耗
                        local huo =  ui.newLabel({
                            text = TR("或"),
                            font = _FONT_DEFAULT,
                            size = 26,
                        })
                        huo:setPosition(cc.p(mBgSize.width * 0.52, mBgSize.height * 0.45))
                        huo:setColor(cc.c3b(0xfb,0xfe,0x00))
                        BgSprite:addChild(huo)

                        local diamaond = ui.createLabelWithBg(
                            {
                                bgFilename = GetPlayerAttrImage(ResourcetypeSub.eDiamond, false),
                                labelStr = "X 100",
                                alignType = ui.TEXT_ALIGN_LEFT,
                                offsetRate = 1.1,
                            }

                        )
                        diamaond :setPosition(cc.p(mBgSize.width * 0.65, mBgSize.height * 0.45))
                        BgSprite:addChild(diamaond )

                        --拥有
                        local have =  ui.newLabel({
                            text = TR("拥有:"),
                            font = _FONT_DEFAULT,
                            size = 24,
                        })
                        have :setPosition(cc.p(mBgSize.width * 0.18, mBgSize.height * 0.35))
                        have :setColor(ColorList.ccBlack)
                        BgSprite:addChild(have)

                        local haveBook = ui.createLabelWithBg(
                            {
                                bgFilename = "c_1122.png",
                                labelStr = string.format("x %d",NetworkResData:getGoodsCountByModelId(16050002)),
                                alignType = ui.TEXT_ALIGN_LEFT,
                                offsetRate = 1.1,
                            }

                        )
                        haveBook:setPosition(cc.p(mBgSize.width * 0.3, mBgSize.height * 0.35))
                        BgSprite:addChild(haveBook)
                        --确定按钮

                        local sureButton = ui.newButton(
                            {
                                normalImage = "c_7.png",
                                position = cc.p(mBgSize.width * 0.5, mBgSize.height * 0.18),
                                text = TR("确定修改"),
                                fontSize = 30,
                                textColor = ColorList.ccBtnText,
                                outlineColor = ColorList.ccOutline,
                                clickAction = function()
                                    self:requestAlterName()
                                end,
                            }
                        )
                        BgSprite:addChild(sureButton)
                    end})
                self:setVisible(false)
                display.getRunningScene():addChild(self.messageBox)
            end,
        }
    )
    self.mBgSprite:addChild(changeNameButton)
--
    self:createSTAInfor()
    self:createHeadList()

    self.mStaNode:setVisible(true)
    self.mHeadNode:setVisible(false)

end

function RoleInforLayer:createSTAInfor()
    --体力，以及体力恢复，耐力，耐力恢复显示
    local textList ={
        string.format(TR("体力: %d/%d"), 0, 0),
        string.format(TR("体力恢复时间: %02d:%02d:%02d"), 0, 0, 0),
        string.format(TR("体力回满时间: %02d:%02d:%02d"), 0, 0, 0),
        string.format(TR("耐力: %d/%d"), 0, 0),
        string.format(TR("耐力恢复时间: %02d:%02d:%02d"), 0, 0, 0),
        string.format(TR("耐力回满时间: %02d:%02d:%02d"), 0, 0, 0),
    }
    local PositionList = {
        cc.p(self.mBgSize.width * 0.08,self.mBgSize.height * 0.32),
        cc.p(self.mBgSize.width * 0.28,self.mBgSize.height * 0.32),
        cc.p(self.mBgSize.width * 0.62,self.mBgSize.height * 0.32),
        cc.p(self.mBgSize.width * 0.08,self.mBgSize.height * 0.24),
        cc.p(self.mBgSize.width * 0.28,self.mBgSize.height * 0.24),
        cc.p(self.mBgSize.width * 0.62,self.mBgSize.height * 0.24),
    }
    self.refeshLableList = {}

    for i, v in pairs(textList) do
        local lable = ui.newLabel({
            text = v,
            font = _FONT_DEFAULT,
            size = 23,
            color = ColorList.ccBlack
        })
        lable:setAnchorPoint(cc.p(0, 0.5))
        lable:setPosition(PositionList[i])
        self.mStaNode:addChild(lable)
        table.insert(self.refeshLableList, lable)
    end

    local roleInforData = NetworkResData:getPlayerInfo()

    --计时器
    self.refeshLableList[1]:scheduleUpdateWithPriorityLua(function()
        self.refeshLableList[1]:setString(string.format(TR("体力: %d/%d"), roleInforData.VIT,VitConfig.items[1].maxNum))
        self.refeshLableList[4]:setString(string.format(TR("耐力: %d/%d"), roleInforData.STA,roleInforData.STAMaxNum))

        local serverTime = NetworkResData:getCurrentTime()
        local STAtime = roleInforData.STANextRecoverTime - serverTime
        local VITtime = roleInforData.VITNextRecoverTime - serverTime

        --体力
        if roleInforData.VIT >=  VitConfig.items[1].maxNum then
            self.refeshLableList[2]:setString(TR("体力已满!"))
            self.refeshLableList[2]:setPositionX(self.mBgSize.width * 0.4)
            self.refeshLableList[3]:setString("")
        else
            local h,m,s = getDateFromSeconds(VITtime, true)
            local h2,m2,s2 = getDateFromSeconds(VITtime + (VitConfig.items[1].maxNum - roleInforData.VIT - 1) * VitConfig.items[1].recoverCD, true)
            self.refeshLableList[2]:setString(string.format(TR("体力恢复时间: %02d:%02d:%02d"),h,m,s))
            self.refeshLableList[3]:setString(string.format(TR("体力回满时间: %02d:%02d:%02d"),h2,m2,s2))

        end

        --耐力
        if roleInforData.STA >= roleInforData.STAMaxNum then
            self.refeshLableList[5]:setString(TR("耐力已满!"))
            self.refeshLableList[5]:setPositionX(self.mBgSize.width * 0.4)
            self.refeshLableList[6]:setString("")
        else
            local h,m,s = getDateFromSeconds(STAtime , true)
            local h2,m2,s2 = getDateFromSeconds(STAtime + (roleInforData.STAMaxNum - roleInforData.STA - 1) * StaConfig.items[1].recoverCD, true)
            self.refeshLableList[5]:setString(string.format(TR("耐力恢复时间: %02d:%02d:%02d"),h,m,s))
            self.refeshLableList[6]:setString(string.format(TR("耐力回满时间: %02d:%02d:%02d"),h2,m2,s2))
        end
    end, 0)

    --横线
    local lineSprite = cc.Sprite:create("c_40.png")
    lineSprite:setPosition(cc.p(self.mBgSize.width * 0.45,self.mBgSize.height * 0.18))
    lineSprite:setScaleX(2.5)
    self.mStaNode:addChild(lineSprite)
    --创建钻石金币
    local tempLable = ui.newLabel({
        text = string.format("{db_1111.png}%s    {db_1112.png}%s    {db_1117.png}%s", NumberToBigUnit(roleInforData.Diamond), NumberToBigUnit(roleInforData.Gold), NumberToBigUnit(roleInforData.HeroEXP)),
        font = _FONT_DEFAULT,
        size = 23,
        color = ColorList.ccBlack
    })
    self.mStaNode:addChild(tempLable)
    tempLable:setPosition(cc.p(self.mBgSize.width * 0.08,self.mBgSize.height * 0.12))
    tempLable:setAnchorPoint(cc.p(0,0.5))

end

function RoleInforLayer:createHeadList()

    local heroList ={}
    for i, v in pairs(NetworkResData:getInFormationHero(true)) do
        table.insert(heroList, v.HeroModelId)
    end

    local listView = ccui.ListView:create()
    listView:setContentSize(cc.size(self.mBgSize.width * 0.76, self.mBgSize.height * 0.3))
    listView:setPosition(cc.p(self.mBgSize.width * 0.05, self.mBgSize.height * 0.05))
    listView:setDirection(ccui.ScrollViewDir.horizontal)
    listView:setTouchEnabled(true)
    listView:setBounceEnabled(true)
    local function listViewEvent(sender, eventType)
        if eventType == ccui.ListViewEventType.ons_selected_item then
            print("select child index = ",sender:getCurSelectedIndex())
        end
    end
    listView:addEventListener(listViewEvent)
    self.mHeadNode:addChild(listView)

    local playerInfo = NetworkResData:getPlayerInfo()
    for i , v in pairs(heroList) do
        local cellSize = cc.size(120, 180)
        local cell = ccui.Layout:create()
        cell:setContentSize(cellSize)

        local touchFunction = function(heroCard, data)
            LoadingWait:begin(self)
            HttpRequest("Player","AlterPlayerHeadId", {v}, function(event)
                LoadingWait:ends()
                if event and event.Status == 0 then
                    self.mHead:setHero({HeroModelId = NetworkResData:getPlayerInfo().HeadImageId or 0}, 
                        {CardShowAttr.eBorder,CardShowAttr.eRank}, false, nil, playerInfo.FashionModelId, playerInfo.PVPInterLv)
                    local sprite = heroCard and heroCard.getChildByTag and heroCard:getChildByTag(1)
                    if sprite and not tolua.isnull(sprite) and sprite.setTexture then
                        if self.mkuangSprite and not tolua.isnull(self.mkuangSprite) and self.mkuangSprite.setTexture then
                            self.mkuangSprite:setTexture(cc.Director:getInstance():getTextureCache():addImage("sy_53.png"))
                        end

                        sprite:setTexture(cc.Director:getInstance():getTextureCache():addImage("sy_54.png"))
                        self.mkuangSprite = sprite
                    end
NetworkResData:updateHeadImageId(v)

                    if self.mAlterCallBack then
                        self.mAlterCallBack()
                    end

                end

            end)
        end
        local card = createCardNode({resourceTypeSub = ResourcetypeSub.eHero, modelId = v, 
            cardShowAttrs = {}, isTouch = true, callFunc = touchFunction,
            fashionModelId = playerInfo.FashionModelId})  -- 模型Id})
        cell:addChild(card)
        card:setPosition(cc.p(cellSize.width * 0.5, cellSize.height * 0.5))

        local kuang =cc.Sprite:create("sy_53.png")
        card:addChild(kuang)
        kuang:setTag(1)
        kuang:setPosition(cc.p(card:getContentSize().width * 0.5, card:getContentSize().height * 0.5))

        listView:pushBackCustomItem(cell)
    end
end

function RoleInforLayer:requestAlterName()
    local playerName = self.mNameEditBox:getText()
    if string.utf8len(playerName) <= 0 then
        ui.showFlashView({parent = display.getRunningScene(), text = TR("名字不能为空！")})
        return
    elseif string.utf8len(playerName)  > PlayerNameMaxNum then
        ui.showFlashView({parent = display.getRunningScene(), text =string.format(TR("昵称不能超过%d个字符！"), PlayerNameMaxNum)})
        return
    end

    --获取玩家更名卡的数量
    --16050002:更名卡的模型ID
    local count = NetworkResData:getGoodsCountByModelId(16050002)
    --钻石是否足够的情况判断
    if count <= 0 then
        if 100 > NetworkResData:getPlayerAttr(ResourcetypeSub.eDiamond) then
            ShowBuyDiamondHint()
            return
        end
    end
    LoadingWait:begin(self)
    HttpRequest("Player","AlterPlayerName", {playerName, count >0 and 2 or 3}, handler(self, self.responseAlterName))
end

function RoleInforLayer:responseAlterName(event)
    LoadingWait:ends()
    if event and event.Status == 0 then
        ui.showFlashView({parent = display.getRunningScene(), text = TR("昵称修改成功！")})
        if self.mAlterCallBack then
            self.mAlterCallBack()
        end
        self.messageBox:removeFromParent()
        self:removeFromParent()

        -- 给平台设置角色名称变化的统计信息
        local nameTable = {Type = "UserNameChanged",
            IsCreate = "0",
            Name = NetworkResData:getPlayerInfo().PlayerName}
        IPlatform:getInstance():cpInfo(json.encode(nameTable))
        dump(nameTable, "Call IPlatform cpInfo UserNameChanged:")
    end

end

function RoleInforLayer:getRandomName()

    if (not self.mFirstNameList) or (not self.mLastNameList) then
        self.mFirstNameList = {}
        self.mLastNameList = {}
        for i = 1,PlayerNameModel.items_count do
            local v = PlayerNameModel.items[i]
            if v.type == 0 then
                table.insert(self.mFirstNameList, v)
            else
                table.insert(self.mLastNameList, v)
            end
        end
    end

    local firstName = ""
    local lastName = ""
    local findex = math.random(1, #self.mFirstNameList)
    firstName = self.mFirstNameList[findex].value

    local lindex = math.random(1, #self.mLastNameList)
    lastName = self.mLastNameList[lindex].value

--    print(findex, lindex, firstName, lastName)

    return firstName..lastName
end

function RoleInforLayer:onEnterTransitionFinish()
end

--function RoleInforLayer:requestRandomName()
--    LoadingWait:begin(self)
--    HttpRequest("Player","GetRandNameList", nil, handler(self, self.responseRandomName))
--
--end
--
--function RoleInforLayer:responseRandomName(event)
--    LoadingWait:ends()
--    if event and event.Status == 0 then
--        local gender =  NetworkResData:getPlayerInfo().Gender
--        self.nameList = (gender == 0 and event.Value.Male or  event.Value.Female)
--        local  num = math.random(1, #self.nameList)
--        self.mNameEditBox:setText(getRandomName)
--    end
--
--end

return RoleInforLayer
