--[[
    文件名：RoleCreateScene.lua
	描述：角色创建页面
	创建人：shuaixitao
	创建时间：2014.04.03
-- ]]

local RUN_LAYER_BEGIN_POS = -120
-- 主角类别
local Gender = {
    male = 0,
    female = 1
}
local RoleCreateScene = class("RoleCreateScene", function()
    return ui.newScene("RoleCreateScene")
end)

local leftPos = cc.p(235, 370)
local rightPos = cc.p(900, 370)
local centerPos = cc.p(568, 300)

function RoleCreateScene:ctor()
    launchStepInfo(8, 0, "role beg")
    --
    self.mIsMove = false
    self.mFirstNameList = {}
    self.mLastNameList = {}

    -- 默认的主角类别
    self.mGender = Gender.female
    -- 页面内容区域的大小
    self.mContentSize = cc.size(CONFIG_SCREEN_WIDTH, CONFIG_SCREEN_HEIGHT)

    -- 创建大背景
    local bigBackground = cc.Sprite:create("sy_59.jpg")
    bigBackground:setPosition(cc.p(display.cx, display.cy))
    bigBackground:setScale(Adapter.AutoScaleY * 4)
    self:addChild(bigBackground)

    -- -- upper Sprite
    local bgSprite1 = cc.Sprite:create("dl_23.jpg")
    bgSprite1:setAnchorPoint(cc.p(0, 0))
    bgSprite1:setScale(Adapter.WidthScale)
    bgSprite1:setPosition(cc.p(0, display.top - Adapter.AutoScaleX * 120))
    self:addChild(bgSprite1)

    -- -- down sprite
    local bgSprite2 = cc.Sprite:create("dl_24.jpg")
    bgSprite2:setAnchorPoint(cc.p(0, 0))
    bgSprite2:setScale(Adapter.WidthScale)
    bgSprite2:setPosition(cc.p(0, 0))
    self:addChild(bgSprite2)

    -- 页面元素层(所有显示元素都放置在这上面，方便控制位置和缩放)
    self.mParentLayer = cc.Layer:create()
    self.mParentLayer:setAnchorPoint(cc.p(0.5, 0.5))
    self.mParentLayer:ignoreAnchorPointForPosition(false)
    self.mParentLayer:setContentSize(self.mContentSize)
    self.mParentLayer:setScale(Adapter.MinScale)
    self.mParentLayer:setPosition(cc.p(display.cx, display.cy))
    self:addChild(self.mParentLayer)
    
    -- 创建背景层（上面放置左背景和右背景）
    self:createBgLayer(self.mParentLayer)
    -- 设置页面触摸事件
    self:setTouchLayer(self.mParentLayer)
    -- 创建角色造型层
    self:createPlayerFigureLayer(self.mParentLayer)
    -- 创建操作元素层(上面放置“开始游戏”按钮、随机名字按钮、角色名输入框等)
    self:createOperateLayer(self.mParentLayer)
end

function RoleCreateScene:onEnter()
    for i = 1,PlayerNameModel.items_count do
        local v = PlayerNameModel.items[i]
        if v.type == 0 then
            table.insert(self.mFirstNameList, v)
        else
            table.insert(self.mLastNameList, v)
        end
    end
end

function RoleCreateScene:onEnterTransitionFinish()
    local tmpName = self:getRandomName()
    self.mRoleNameEditBox:setText(tmpName)
    self:setGender(Gender.female)
end

-- 创建背景层
function RoleCreateScene:createBgLayer()

    self.mOverlapWidth = self.mContentSize.height * math.tan(math.rad(18))

    -- 创建运动层
    --self.mRunLayer = cc.Layer:create()
    --self.mRunLayer:setPosition(cc.p(RUN_LAYER_BEGIN_POS,0))
    --self.mParentLayer:addChild(self.mRunLayer)
--
    --self.mLeftBgSprite = cc.Sprite:create("dl_60.png")
    --self.mLeftBgSprite:setAnchorPoint(cc.p(0, 0))
    --self.mLeftBgSprite:setPosition(cc.p(0, 0))
    --self.mRunLayer:addChild(self.mLeftBgSprite)
--
    --local size = self.mLeftBgSprite:getContentSize()
    --  -- 创建右背景图片
    --self.mRightBgSprite = cc.Sprite:create("dl_61.png")
    --self.mRightBgSprite:setAnchorPoint(cc.p(0, 0))
    --self.mRightBgSprite:setPosition(cc.p(size.width - self.mOverlapWidth, 0))
    --self.mRunLayer:addChild(self.mRightBgSprite)
--
    ---- 创建遮罩层
    --self.mLeftColorLayer = cc.LayerColor:create(cc.c4b(0, 0, 0, 168))
    --self.mLeftColorLayer:setContentSize(cc.size(1136, 640))
    --self.mLeftColorLayer:setAnchorPoint(cc.p(0, 0))
    --self.mLeftColorLayer:setVisible(false)
    --self.mLeftBgSprite:addChild(self.mLeftColorLayer)
--
    --self.mRightColorLayer = cc.LayerColor:create(cc.c4b(0, 0, 0, 168))
    --self.mRightColorLayer:setContentSize(cc.size(1136, 640))
    --self.mRightColorLayer:setAnchorPoint(cc.p(0, 0))
    --self.mRightColorLayer:setVisible(false)
    --self.mRightBgSprite:addChild(self.mRightColorLayer)

    self._Bg1 = ui.newSprite("changjing_xuanzhejiemian_yuanjing_tiankong.jpg")
    self._Bg1:setPosition(cc.p(self.mContentSize.width / 2,self.mContentSize.height / 2))
    self.mParentLayer:addChild(self._Bg1)

    self._Bg4 = ui.newSprite("changjing_xuanzhejiemian_yuanjing_yunceng.png")
    self._Bg4:setPosition(cc.p(self.mContentSize.width / 2,self.mContentSize.height / 2 + 150))
    self.mParentLayer:addChild(self._Bg4)

    self._Bg2 = ui.newSprite("changjing_xuanzhejiemian_zhongjing.png")
    self._Bg2:setPosition(cc.p(self.mContentSize.width / 2,self.mContentSize.height / 2))
    self.mParentLayer:addChild(self._Bg2)

    self._Bg3 = ui.newSprite("changjing_xuanzhejiemian_qianjing.png")
    self._Bg3:setPosition(cc.p(self.mContentSize.width / 2,self.mContentSize.height / 2))
    self.mParentLayer:addChild(self._Bg3)

end

-- 创建角色造型层
function RoleCreateScene:createPlayerFigureLayer()
    -- 创建女主角造型
    --self.mFemaleSprite = mq.ImageWave:create("dl_62.png", "dl_62dh.png")
    --self.mFemaleSprite:setAnchorPoint(cc.p(0, 0))
    ---- self.mFemaleSprite:setPosition(cc.p(280, 0))
    --self.mFemaleSprite:setPosition(cc.p(80, 0))
    --self.mFemaleSprite:setWaveFactor(cc.p(0.008, 0.008))
    --self.mFemaleSprite:setWaveSpeed(0.05)
    --self.mLeftBgSprite:addChild(self.mFemaleSprite)
    --
    --local effect = ui.newEffect({
    --    parent = self.mFemaleSprite,
    --    effectName = "effect_ui_renwuxuanzejiemian",
    --    position = cc.p(280, 240),
    --    loop = false,
    --    endRelease = true,
    --})
    --effect:setLocalZOrder(-1)
--
    ---- 创建男主角造型  
    --self.mMaleSprite = mq.ImageWave:create("dl_63.png", "dl_63dh.png")
    --self.mMaleSprite:setAnchorPoint(cc.p(1, 0))
    ---- self.mMaleSprite:setPosition(cc.p(720, 0))
    --self.mMaleSprite:setPosition(cc.p(940, 0))
    --self.mMaleSprite:setWaveFactor(cc.p(0.008, 0.008))
    --self.mMaleSprite:setWaveSpeed(0.05)
    --self.mMaleSprite:setEnableGray(true)
    --self.mMaleSprite:setScale(0.9)
    --self.mMaleSprite:stopAnimation()
    --self.mRightBgSprite:addChild(self.mMaleSprite)

    self.mFemaleSkeleton = figure.createFigure({
        heroModelID = 12010004,
        parent      = self.mParentLayer,
        position    = cc.p(570, 180),
        scale       = 0.9,
        shadow      = true,
        zorder      = 6,
    })

    self.mMaleSkeleton = figure.createFigure({
        heroModelID = 12010001,
        parent      = self.mParentLayer,
        position    = cc.p(270, 250),
        scale       = 0.4,
        shadow      = true,
    })
end

function RoleCreateScene:setGender(gender)
    local offset = 0

    local centerPoint = cc.p(570, 180)

    self.mMaleSkeleton:stopAllActions()
    self.mFemaleSkeleton:stopAllActions()

    if gender == Gender.male then
    --    offset = -300
    --    self.mLeftBgSprite:setLocalZOrder(1)
    --    self.mRightBgSprite:setLocalZOrder(2)
--
    --    self.mFemaleSprite:setEnableGray(true)
    --    self.mMaleSprite:setEnableGray(false)
--
    --    self.mMaleSprite:runAction(cc.ScaleTo:create(0.1, 1.0))
    --    self.mFemaleSprite:runAction(cc.ScaleTo:create(0.1, 0.9))
--
    --    self.mLeftColorLayer:setVisible(true)
    --    self.mRightColorLayer:setVisible(false)
--
    --    self.mMaleSprite:startAnimation()
    --    self.mFemaleSprite:stopAnimation()
        self.mMaleSkeleton:runAction(cc.ScaleTo:create(0.15, 0.9))
        self.mMaleSkeleton:runAction(cc.Sequence:create(
            cc.MoveTo:create(0.15,centerPoint),
            cc.CallFunc:create(function ( ... )
                self.mIsMove = false
            end)
            ))

        self.mFemaleSkeleton:runAction(cc.Spawn:create(cc.ScaleTo:create(0.15, 0.4), cc.MoveTo:create(0.15, cc.p(870,250))))
    else
    --    offset = RUN_LAYER_BEGIN_POS
    --    
    --    self.mFemaleSprite:setEnableGray(false)
    --    self.mMaleSprite:setEnableGray(true)
--
    --    self.mLeftBgSprite:setLocalZOrder(2)
    --    self.mRightBgSprite:setLocalZOrder(1)
--
    --    self.mMaleSprite:runAction(cc.ScaleTo:create(0.1, 0.9))
    --    self.mFemaleSprite:runAction(cc.ScaleTo:create(0.1, 1.0))
--
    --    self.mLeftColorLayer:setVisible(false)
    --    self.mRightColorLayer:setVisible(true)
--
    --    self.mFemaleSprite:startAnimation()
    --    self.mMaleSprite:stopAnimation()
        self.mFemaleSkeleton:runAction(cc.ScaleTo:create(0.15, 0.9))
        self.mFemaleSkeleton:runAction(cc.Sequence:create(
            cc.MoveTo:create(0.15,centerPoint),
            cc.CallFunc:create(function ( ... )
                self.mIsMove = false
            end)
            ))

        self.mMaleSkeleton:runAction(cc.Spawn:create(cc.ScaleTo:create(0.15, 0.4), cc.MoveTo:create(0.15, cc.p(270,250))))
    end

    --local modelId = (gender == Gender.male and 12010001 or 12010004)
    --local tempModel = HeroModel.items[modelId]
    --local staySound = tempModel and tempModel.staySound
--
    --if self.mSoundId then
    --    stopEffect(self.mSoundId)
    --    self.mSoundId = nil
    --end
    --
    ---- 播放待机音效
    --if staySound and staySound ~= "" then
    --    local tempStr = string.format("%s.mp3", staySound)
    --    self.mSoundId = playEffect(tempStr)
    --end

    self.mGender = gender

    return offset
end

-- 设置页面触摸事件
function RoleCreateScene:setTouchLayer()
    local function onTouchBegin(touch, event)
        local tempPos = touch:getLocation()
        return (not self.mIsMove)
    end

    local function onTouchEnd(touch, event)
        self.mIsMove = true
        local gender = (self.mGender == Gender.female) and Gender.male or Gender.female
        self:setGender(gender)
    end

    local listener = cc.EventListenerTouchOneByOne:create()
    listener:setSwallowTouches(true)
    listener:registerScriptHandler(onTouchBegin, cc.Handler.EVENT_TOUCH_BEGAN)
    listener:registerScriptHandler(onTouchEnd, cc.Handler.EVENT_TOUCH_ENDED)

    local dispatcher = self.mParentLayer:getEventDispatcher()
    dispatcher:addEventListenerWithSceneGraphPriority(listener, self.mParentLayer)
end

-- 创建操作元素层
function RoleCreateScene:createOperateLayer(parentLayer)
    local tempLayer = cc.Layer:create()
    parentLayer:addChild(tempLayer)

    -- 页面的Title
    local tempLabel = ui.newLabel({
        text = TR("创建角色"),
        x = 568,
        y = 580,
        font = _FONT_TITLE,
        size = 42,
        needOutLine = true,
        color = ColorList.ccWhite,
        outlineColor = ColorList.ccOutline,
        align = ui.TEXT_ALIGN_CENTER,
        valign = ui.TEXT_ALIGN_CENTER,
    })
    tempLayer:addChild(tempLabel)

    local bkgEditBox = cc.Sprite:create("dl_64.png")
    bkgEditBox:setPosition(cc.p(568, 105))
    tempLayer:addChild(bkgEditBox)

    --角色名称输入框
    self.mRoleNameEditBox = ui.newEditBox({
        image = "dl_65.png",
        size = cc.size(280, 50),
        x = 0,
        y = 0,
        fontColor = ColorList.ccWhite
    })
    self.mRoleNameEditBox:setAnchorPoint(0, 0)
    self.mRoleNameEditBox:setText("")
    bkgEditBox:addChild(self.mRoleNameEditBox)
    
    local size1 = bkgEditBox:getContentSize()
    local size2 = self.mRoleNameEditBox:getContentSize()
    local editBoxPos = cc.p((size1.width - size2.width)/2,  (size1.height - size2.height)/2)
    self.mRoleNameEditBox:setPosition(editBoxPos)

    -- 随机角色名按钮的背景
    local randNameSprite = cc.Sprite:create("dl_1.png")
    randNameSprite:setPosition(cc.p(780, 105))
    tempLayer:addChild(randNameSprite, 2)
    -- 随机角色名按钮
    local randNameBtn = ui.newButton({
        normalImage = "dl_4.png",
        position = cc.p(31.5, 32.5),
        clickAction = function()
            local name = self:getRandomName()
            self.mRoleNameEditBox:setText(name)
        end
    })
    randNameSprite:addChild(randNameBtn)

    -- 开始游戏按钮
    local enterGameBtn = ui.newButton({
        normalImage = "c_7.png",
        text = TR("开始游戏"),
        fontSize = 22,
        position = cc.p(568, 40),
        textColor = ColorList.ccWhite,
        clickAction = function()
            local rawName = tostring(self.mRoleNameEditBox:getText() or "")
            local nameStr = string.trim and string.trim(rawName) or rawName:match("^%s*(.-)%s*$")
            local nameLen = (string.utf8len and string.utf8len(nameStr)) or #nameStr
            if nameLen <= 0 then
                ui.showFlashView({parent = self, image = nil, text = "Vui lòng nhập tên nhân vật!"})
                return
            end
            if nameLen > 16 then
                ui.showFlashView({parent = self, image = nil, text = "Tên nhân vật tối đa 16 ký tự!"})
                return
            end
            self.mRoleNameEditBox:setText(nameStr)
            launchStepInfo(8, 1, "click enter game: role")
            self:requesetCreatePlayer()
        end
    })
    tempLayer:addChild(enterGameBtn)
end

--创建新玩家的请求
function RoleCreateScene:requesetCreatePlayer()
    LoadingWait:begin(self)
    HttpRequest("Player", "NewPlayer",{self.mRoleNameEditBox:getText(), self.mGender},handler(self, self.responseCreatePlayer))
end

function RoleCreateScene:responseCreatePlayer(response)
    launchStepInfo(8, 2, "responseCreatePlayer")
    if response and (response.Status == 0 or response.Status == -1114) then
        -- 给平台设置角色名称变化的统计信息
        local nameTable = {Type = "UserNameChanged",
            IsCreate = "1",
            Name = self.mRoleNameEditBox:getText()}
        IPlatform:getInstance():cpInfo(json.encode(nameTable))
        dump(nameTable, "Call IPlatform cpInfo UserNameChanged:")

        self:requestGameInitData()
    else
        LoadingWait:ends()
    end
end

function RoleCreateScene:requestGameInitData()
    HttpRequest("Player", "GetInitData", NetworkResData.InitLoginData, handler(self, self.responseGameInitData))
end

function RoleCreateScene:responseGameInitData(response)
    launchStepInfo(8, 3, "responseGameInitData")
    LoadingWait:ends()
    if response and response.Status == 0 then
        NetworkResData:updateInitData(response.Value)

        -- 登陆聊天服务器
        require("Chat.ChatMng")
        ChatMng:new()

        -- 给平台设置进入游戏的统计信息
        local serverInfo = LocalData:getLoginServer()
        local playerInfo = NetworkResData:getPlayerInfo()
        local enterTable = {
            Type="EnterGame",
            ServerID = tostring(serverInfo.ServerID),
            ServerName = serverInfo.ServerName,
            PlayerID = playerInfo.PlayerId,
            PlayerName = playerInfo.PlayerName,
            PlayerLevel = tostring(playerInfo.Lv),
            IsNewPlayer = "1",            
            UserID = NetworkResData:getUserLoginInfo().UserID,
            RoleID = NetworkResData:getPlayerInfo().PlayerId,
        }
        IPlatform:getInstance():cpInfo(json.encode(enterTable))
        dump(enterTable, "Call IPlatform cpInfo EnterGame:")
        launchStepInfo(8, 4, "role end")
        -- 播放 片头动画，然后再进入主界面
        if NetworkResData:moduleIsOpenInServer(ModuleSub.eCartoonSwitch) then
            game.replaceScene(require("Login.CgScene").new({playPart = "1"}), "CCtransitionCrossFade", 0)
        else
            GuideMng:enterGamePage()
        end

    end
end

function RoleCreateScene:getRandomName()
    local function pick(list)
        if not list or #list == 0 then
            return ""
        end
        local entry = list[Random(#list)]
        return entry and type(entry.value) == "string" and entry.value or ""
    end

    for _ = 1, 8 do
        local full = (pick(self.mFirstNameList) .. pick(self.mLastNameList)):match("^%s*(.-)%s*$")
        local len = (string.utf8len and string.utf8len(full)) or #full
        if len > 0 and len <= 16 then
            return full
        end
    end
    local shortFirst = pick(self.mFirstNameList):match("^%s*(.-)%s*$")
    local len = (string.utf8len and string.utf8len(shortFirst)) or #shortFirst
    if len > 0 and len <= 16 then
        return shortFirst
    end
    return "HànhGiả" .. tostring(Random(999))
end

return RoleCreateScene
