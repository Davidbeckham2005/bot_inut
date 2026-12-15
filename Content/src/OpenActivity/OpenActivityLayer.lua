--[[
--    文件名：OpenActivityLayer.lua
--    描述：开服活动UI界面模块
--    创建人：肖湘
--    创建时间：2014-08-21
--]]

pcall(require, "Config.EarlytaskRewardRelation")
pcall(require, "Config.ElitebattleNodeModel")
pcall(require, "Config.EarlytaskModel")
require("Data.Equipment")
if not EarlytaskRewardRelation then EarlytaskRewardRelation = { items = {} } end
if not EarlytaskModel then EarlytaskModel = { items = {} } end

--   Status:奖励领取状态(0不能领取,1可领取,2已领取)
local Ctrl = require("Common.Ctrl")

local PositionArrange = require("System.SystemLayer"):getPositionArrange()

--判定开服活动界面是否存在
local alive = false

--等级礼包的服务器数据
local levelGiftData
--排序后的等级礼包配置数据
local levelGiftModelData = {}
--连续签到的服务器数据
local continuousSignData

--按钮和背景图的信息
local buttonPairs = {
    {["btImage"] = "kfhd_6.png",["bgImage"] = "kfhd_5.jpg"},
    {["btImage"] = "kfhd_8.png",["bgImage"] = "kfhd_7.jpg"},
    {["btImage"] = "kfhd_10.png",["bgImage"] = "kfhd_9.jpg"},
    {["btImage"] = "kfhd_12.png",["bgImage"] = "kfhd_11.jpg"},
    {["btImage"] = "kfhd_14.png",["bgImage"] = "kfhd_13.jpg"},
}

--分组信息，保存分组内活动ID和按钮图 背景图
local group = {
    {["title"] = TR("累计登陆"),["id"] = {2623,},["image"] = buttonPairs[4],},
    {["title"] = TR("等级礼包"),["id"] = {2800,},["image"] = buttonPairs[5],},
    {["title"] = TR("连续签到"),["id"] = {3600,},["image"] = buttonPairs[2],},
    {["title"] = TR("游戏达人"),["id"] = {2600,},["image"] = buttonPairs[1],},
}

local group_1 = {
    {["title"] = TR("活跃达人"),["id"] = {2614,2615,2616,2617,2622,},["image"] = buttonPairs[1],},
    {["title"] = TR("修炼达人"),["id"] = {2607,2619,2620,2624,2621,2625,2626},["image"] = buttonPairs[3],},
    {["title"] = TR("培养达人"),["id"] = {2601,2611,2612,2618,2610,},["image"] = buttonPairs[4],},
    {["title"] = TR("挑战达人"),["id"] = {2613,2606,2608,2603,2605,},["image"] = buttonPairs[5],},
}

local OpenActivityLayer = class("OpenActivityLayer", function(data,param)
    local self
    self = require("Common.ModalColorLayer").new({
        --color4B = cc.c4b(0, 0, 0, 0),
        bgImage = "c_25.jpg",
        title = TR("成就奖励"),
        closeBtnImage = "c_15.png",
        useBgAsParent = true,
        needDealMargin = false,
        showPlayerAttrs = {ResourcetypeSub.eDiamond, ResourcetypeSub.eGold},
        onCloseCallback = function()
            --关闭按钮执行不同的操作 
            if param.callBack then
                param.callBack()
            end
            self:removeFromParent()
        end,
        isEnterAction = true,
        enterActionFunc = function(self)
            LoadingWait:begin(self)
            HttpRequest("EarlytaskFinishRecord", "GetEarlytaskList", nil,
            function(response)
                LoadingWait:ends()
                local retVal = response
                if retVal and retVal.Status == 0 then
                    data = retVal.Value
                    
                    --require("OpenActivity.OpenActivityLayer").new(data,param)
                    self.data = data

                    --新的服务器数据没有RewardList 本地构造
                    for k,v in pairs(self.data.EarlytaskList or {}) do
                        v.RewardList = clone((EarlytaskRewardRelation and EarlytaskRewardRelation.items and EarlytaskRewardRelation.items[v.EarlyTaskModelId]) or {})
                        for x,y in pairs(v.RewardList) do
                            y.Status = 0
                            if (v.ReachedNum or 0) >= (y.needReachedNum or 0) then
                                --可以领取
                                y.Status = 1
                            end
                            y.NeedReachedNum = y.needReachedNum
                        end
                        --标记已经领取的项目
                        for m,n in pairs(v.DrawNumList or {}) do
                            if v.RewardList[n] then
                                v.RewardList[n].Status = 2
                            end
                        end
                    end

                    --按照ID排列服务器返回数据
                    self.data.EarlytaskListOrder = {}
                    for k,v in pairs(self.data.EarlytaskList) do
                        self.data.EarlytaskListOrder[v.EarlyTaskModelId] = v
                    end

                    self:uiInit()

                    --[[local id
                    id = cc.Director:getInstance():getScheduler():scheduleScriptFunc(function() 
                        cc.Director:getInstance():getScheduler():unscheduleScriptEntry(id)
                        if alive then
                           self:uiInit()
                        end
                    end,0,false)]]
                end
            end)
        end
    })
    return self
end)


-- 添加溜边提示效果
-- params.parent        节点
-- params.pos           位置
local function addLiubianHint(params)
    local node = cc.Node:create()
    node:setPosition(params.pos)
    --node:setAlphaThreshold(0.5)
    -- node:setInverted(true)
    params.parent:addChild(node)

    local scentiSprite = cc.Sprite:create("ui_tishikuang_suduxian_mask.png")
    scentiSprite:setPosition(0, 0)
    --node:setStencil(scentiSprite)

    local heightDv2 = 105 / 2 - 28


    local sprite1 = ScrollSprite:create(90, 0, "ui_tishikuang_suduxian.png")
    sprite1:setAnchorPoint(cc.p(0.5, 0))
    sprite1:setPosition(0, heightDv2)
    node:addChild(sprite1)

    local sprite3 = ScrollSprite:create(90, 0, "ui_tishikuang_suduxian.png")
    sprite3:setAnchorPoint(cc.p(0.5, 0))
    sprite3:setRotation(180)
    sprite3:setPosition(0, -heightDv2)
    node:addChild(sprite3)

    sprite1:setScaleX(0.8)
    sprite3:setScaleX(0.8)

    return node
end


--根据活动id检测是否已经全部领取完毕
function OpenActivityLayer:drawOver( id )
    -- body
    --先找到活动信息
  
    local info = self.data.EarlytaskListOrder[id]

   
    --是否有可以领取的项目
    for k,v in pairs(info.RewardList) do
        if v.Status ~= 2 then
            return false
        end
    end

    return true
end


--根据活动id检测是否有可以领取
function OpenActivityLayer:drawAvailable(id)

    --add
    if id == 2600 then
        for m,n in pairs(group_1) do
            for x,y in pairs(n.id) do
                local info = self.data.EarlytaskListOrder[y]
                --是否有可以领取的项目
                for k,v in pairs(info.RewardList) do
                    if v.Status == 1 then
                        return true
                    end
                end
            end
        end
        return false
    end


    --连续签到
    if id == 3600 then
        for k,v in pairs(continuousSignData.GiftList) do
            if v.Status == 1 then
                return true
            end
        end
    
        return false
    end

    --等级礼包
    if id == 2800 then
        for k,v in pairs(levelGiftModelData) do
            if NetworkResData:getPlayerInfo().Lv >= v.LV and v.drawFlag then
                return true
            end
        end 

        return false
    end



    --先找到活动信息
    local info = self.data.EarlytaskListOrder[id]
   
    --是否有可以领取的项目
    for k,v in pairs(info.RewardList) do
        if v.Status == 1 then
            return true
        end
    end

    --以个特殊情况 决斗高手活动与榜上有名活动合并
    --[[if id == 2605 or id == 2604 then
        local targetID = id == 2605 and 2604 or 2605
        --找到活动
        local data
        for k,v in pairs(self.data.EarlytaskList) do
            if v.EarlyTaskModelId == targetID then
                data = v
                break
            end
        end

        --是否有可以领取的项目
        for k,v in pairs(data.RewardList) do
            if v.Status == 1 then
                return true
            end
        end

    end]]



    return false
end

--当前的小红点检测函数
local redDotCheck1,redDotCheck2




function OpenActivityLayer:ctor(data,param)
    alive = true
    self:registerScriptHandler(function(event)
        if event == "cleanup" then
            alive = false
            levelGiftData = nil
            continuousSignData = nil
            levelGiftModelData = {}
        end
    end)

    --加入当前场景
    cc.Director:getInstance():getRunningScene():addChild(self)
    --初始换界面
    --self.data = data
    --self:uiInit()

    --self:setLocalZOrder(param.zOrder or 0)

     --创建右边奖励列表的背景图
    local awardListBg = nil
    local function changeBgImage(imageStr)
        if awardListBg then
            local texture = cc.Director:getInstance():getTextureCache():addImage(imageStr)
            awardListBg:setTexture(texture)
        else
            awardListBg = cc.Sprite:create(imageStr)
            self.mBgSprite:addChild(awardListBg)
            awardListBg:setPosition(634,295)
            self.awardListBg = awardListBg

        end
    end
    --self.awardListBg = awardListBg

    self.changeBgImage = changeBgImage

    changeBgImage("kfhd_7.jpg")


    --按钮

    local listView = ccui.ListView:create()
    listView:setContentSize(cc.size(170,557))
    listView:setPosition(28,15)
    listView:setItemsMargin(0)
    listView:setLocalZOrder(1)
    --listView:setBounceEnabled(true)
    self.mBgSprite:addChild(listView)
    self.btVec = {}
    self.cellVec = {}
    self.listView = listView
    --想列表中添加选项
    for k,v in pairs(group) do
        local cell = ccui.Widget:create()
        --创建按钮
        local bgButton
        bgButton = ui.newButton({
        titlePosRateX = 0.55,
        normalImage = v.image.btImage,
        text = v.title,
        fontSize = 24,
        textColor = ColorList.ccWhite,
        outlineColor = ColorList.ccOutline,
        outlineSize = 2,
        ClickAction = function( ... )
            -- body
        end
        })
        bgButton:setPressedActionEnabled(false)
        bgButton:setPosition(bgButton:getContentSize().width * 0.5,bgButton:getContentSize().height * 0.5)

        cell:addChild(bgButton)
        cell:setContentSize(bgButton:getContentSize())
        listView:pushBackCustomItem(cell)

        --默认选中第一个选项
        if k == 1 then
            --bgButton.mClickAction()
            bt1 = bgButton
        end

        self.btVec[k] = bgButton
        self.cellVec[k] = cell

        --选中按钮需要个特效
        bgButton.effect = addLiubianHint({pos = cc.p(bgButton:getContentSize().width * 0.5 + 5,bgButton:getContentSize().height * 0.5 + 5),parent = bgButton})
        --[[ui.newEffect({
            parent = cell,
            effectName = "effect_ui_tishikuang",
            position = cc.p(bgButton:getContentSize().width * 0.5 + 5,bgButton:getContentSize().height * 0.5 + 5),
            loop = true,
            endRelease = true,
            endListener = function( ... )
                
            end
        })]]
        bgButton.effect:setVisible(false)


    end


end

function OpenActivityLayer:uiInit()
    --按钮效果函数
    local function focusButton(button,focus)
        local dis = focus and 5 or -5
        local rect = button:getVirtualRenderer():getSprite():getTextureRect()
        rect.width = rect.width + dis
        local contentSize = button:getVirtualRenderer():getSprite():getContentSize()
        button:getVirtualRenderer():getSprite():setTextureRect(rect)
        button:getVirtualRenderer():getSprite():setContentSize(contentSize)

        button.effect:setVisible(focus)
    end



    local data = self.data


--创建活动时间Label
            local timeLabel = ui.newLabel({
                    size = 24,
                    text = ""--[["{kfhd_16.png} {ff7a00}" .. TR("活动时间") .. ":{ffffff}"
                        .. os.date("%Y/%m/%d", data.StartTime)
                        .. "~"
                        .. os.date("%Y/%m/%d", data.EndTime)]]
                    ,
                    color = ColorList.ccWhite,
                    outlineColor = ColorList.ccOutline,
                    outlineSize = 2,
                    font = _FONT_PANGWA,
                    needOutLine  = true,
            })
            timeLabel:setPosition(460,520)
            self.awardListBg:addChild(timeLabel)


            --新模式需要改变提示标签
            self.tipLable = timeLabel



  
    
    local changeBgImage = self.changeBgImage
   

    
    --是否有选中的选项
    local selected = false
    local bt1 = self.btVec[1]

    --除了前三个活动如果领取完成不需要创建页签
    --[[for k,v in pairs(group) do
        if #v.id ~= 1 then
            for m,n in pairs(v.id) do
                if not self:drawOver(n) then
                    v.drawOverFlag = true
                    break
                end
            end
        end
    end]]


    --想列表中添加选项
    for k,v in pairs(group) do
        --创建按钮
        local bgButton = self.btVec[k]
        local bubble
       
        bgButton.mClickAction = function()
            if self.curBt == bgButton then
                return
            else
                if self.curBt then
                    self.curBt:setBrightStyle(1)
                    focusButton(self.curBt,false)
                    self.curBt:setBrightStyle(0)
                    focusButton(self.curBt,false)
                end
                self.curBt = bgButton
            end
            --改变背景图
            changeBgImage(v.image.bgImage)

            self:createView(v,bgButton)

            bgButton:setBrightStyle(1)
            focusButton(bgButton,true)
            bgButton:setBrightStyle(0)
            focusButton(bgButton,true)


            redDotCheck1 = function()
                local nt = #v.id
                for m,n in pairs(v.id) do
                    if not self:drawAvailable(n) then
                       --取消小红点显示
                       --bubble:setValue(-1)
                       nt = nt - 1
                    end
                end
                if nt <= 0 then
                    --取消小红点显示
                    bubble:setValue(-1)
                end
            end
        end
       
        bgButton:setPressedActionEnabled(false)
        bgButton:setPosition(bgButton:getContentSize().width * 0.5,bgButton:getContentSize().height * 0.5)

        --该按钮需要根据下属选项来显示小红点
        bubble = ui.createBubble({
                hintStr = "",
                needFlash = true,
            })
        bubble:setPosition(bgButton:getContentSize().width - 20,bgButton:getContentSize().height - 20)
        bubble.setValue = function( b,count )
            -- body
            if count == 0 then
                bubble:setVisible(true)
            else
                bubble:setVisible(false)
            end
        end

        bubble:setValue(-1)
        bgButton:addChild(bubble)

            
                    for k_,v_ in pairs(v.id) do
                        --local n = self:drawAvailable(v_)
                        local n = NetworkResData:getRedDotInfoById(v_)

                        --开服活动的红点 需要和 2623累计登陆拆分 
                        if v_ == 2600 then
                            for x,y in pairs(group_1) do
                                for x_,y_ in pairs(y.id) do
                                    n = NetworkResData:getRedDotInfoById(y_)
                                    if n > 0 then
                                        break
                                    end
                                end
                                if n > 0 then
                                    break
                                end
                            end
                        end


                        if n > 0 then
                            bubble:setValue(0)
                            --有小红点直接选中
                            --[[if not selected then
                                bgButton.mClickAction()
                                selected = true
                            end]]
                        end
                    end

                   
                    bgButton:setBrightStyle(1)
                    focusButton(bgButton,false)
                    bgButton:setBrightStyle(0)
                    focusButton(bgButton,false)


                    --如果没有选的选第一个
                    if not selected then
                        bt1.mClickAction()
                        selected = true
                    end
                    

                   


                    --没有可以领取的删除掉
                    if not v.drawOverFlag and #v.id ~= 1 then
                        self.listView:removeItem(self.listView:getIndex(self.cellVec[k]))
                    end

                    --id 为 1  模块未开启 的删除掉
                    if #v.id == 1 then
                        local isOpen, retInfo = NetworkResData:modulePlayerIsOpen(v.id[1])
                        if not isOpen then
                            self.listView:removeItem(self.listView:getIndex(self.cellVec[k]))
                        end 
                    end
                
        
    end

    --如果没有选的选第一个
    --[[if not selected then
        bt1.mClickAction()
    end]]

   


end

--创建每个项目的活动
function OpenActivityLayer:createView(info,button)
   --设置一个显示节点包保存当前显示项目
   if not self.showNodeView then
       self.showNodeView = cc.Node:create()
       self.mBgSprite:addChild(self.showNodeView)
   else
       self.showNodeView:removeAllChildren()
       --清理下显示奖励列表的数据
       self.awardShowNode = nil
   end

   local function focusButton(button,isFocus)
        if not button then
            return
        end
        if isFocus then
            button:getExtendNode():stopAllActions()
            button:getRendererClicked():setVisible(true)
            button:getRendererClicked():setScale(1.1)
            button:setHighlighted(true)
            button:setEnabled(false)
        else
            button:setHighlighted(false)
            button:setEnabled(true)
        end
   end


    --是否有选中的选项
    local selected = false
    local bt1


   local function createButton()
        --可能会超出显示范围,需要创建listView
        local listView = ccui.ListView:create()
        listView:setContentSize(cc.size(840,60))
        listView:setPosition(225,433)
        --listView:setItemsMargin(10)
        listView:setLocalZOrder(1)
        listView:setDirection(ccui.ListViewDirection.horizontal)
        self.showNodeView:addChild(listView)
        for k,v in pairs(info.id) do
            --找到活动在配置表中的信息
            local data = EarlytaskModel.items[v]
            --模块是否开启
            local isOpen = ModuleSubModel.items[v].ifOpen
            if data and isOpen == 1 then
                local cell = ccui.Widget:create()
                --创建按钮
                local bgButton
                local bubble
                bgButton = ui.newButton({
                normalImage = "c_10.png",
                lightedImage = "c_9.png",
                text = data.name,
                fontSize = 26,
                textColor = ColorList.ccWhite,
                outlineColor = ColorList.ccOutline,
                outlineSize = 2,
                titlePosRateY = 0.40,
                clickAction = function()
                    if listView.curBt == bgButton then
                        return
                    else
                        focusButton(listView.curBt,false)
                        listView.curBt = bgButton
                        focusButton(listView.curBt,true)


                        --创建详细的奖励列表
                        self:createAwardList(v)

                        redDotCheck2 = function()
                            if not self:drawAvailable(v) then
                               --取消小红点显示
                               bubble:setValue(-1)
                            end
                        end
                    end
                end
                })
                local w,h = bgButton:getContentSize().width,bgButton:getContentSize().height
                bgButton:setPosition(w * 0.55,h * 0.5)
                cell:addChild(bgButton)
                cell:setContentSize(cc.size(w * 1.1,h))
                listView:pushBackCustomItem(cell)



                --小红点
                bubble = ui.createBubble({
                    hintStr = "",
                    needFlash = true,
                })
                bubble.setValue = function( b,count )
                    -- body
                    if count == 0 then
                        bubble:setVisible(true)
                    else
                        bubble:setVisible(false)
                    end
                end
                bubble:setVisible(false)
                --bubble:loadValue(v)
                --使用本地检测
                if self:drawAvailable(v) then
                    bubble:setValue(0)
                    
                    --[[if not selected then
                        bgButton.mClickAction()
                        selected = true
                    end]]
                end

                --以个特殊情况 决斗高手活动有有2个情况
                --[[if v == 2605 then
                    if self:drawAvailable(2604) then
                        bubble:setValue(0)
                    end
                end]]


                bubble:setPosition(w,h - 15)
                cell:addChild(bubble)

                --默认选中第一个选项
                if k == 1 then
                    --bgButton.mClickAction()
                    bt1 = bgButton
                end
            end
        end

        --如果没有选的选第一个
        if not selected then
            bt1.mClickAction()
        end

   end

   --需要把有奖励可以领取的项目排在前面
   local curIndex = 1
   for k,v in pairs(info.id) do
        --找到该项目是否可以领取
        if EarlytaskModel.items[v] then
            local value = self:drawAvailable(v)
            if value then
                table.remove(info.id,k)
                table.insert(info.id,curIndex,v)
                curIndex = curIndex + 1
            end
        end
   end

   --一个特殊情况 累计登陆
   if #info.id == 1 then
        --这里不用创建按钮直接创建奖励列表
        if info.id[1] == 2623 then
            self:createAwardList(info.id[1],true)
            redDotCheck2 = nil

            self.tipLable:setString("")

        elseif info.id[1] == 2800 then
            --等级礼包
            self:createLevelGift()

            self.tipLable:setString(TR("等级达到对应需求就可领取相应奖励"))

        elseif info.id[1] == 3600 then
            --连续签到

            self:createContinuousSign()

            self.tipLable:setString(TR("连续登录达7天,可领取最高档奖励,中间断掉要重来"))

        elseif info.id[1] == 2600 then

            --开服活动的所有活动都集中在游戏达人
            local listView = ccui.ListView:create()
            listView:setContentSize(cc.size(840,70))
            listView:setPosition(225,495)
            --listView:setItemsMargin(10)
            listView:setLocalZOrder(1)
            listView:setDirection(ccui.ListViewDirection.horizontal)
            self.showNodeView:addChild(listView) 

             
            for k,v in pairs(group_1) do
                local cell = ccui.Widget:create()
                --创建按钮
                local bgButton
                local bubble
                bgButton = ui.newButton({
                normalImage = "c_10.png",
                lightedImage = "c_9.png",
                text = v.title,
                fontSize = 26,
                textColor = ColorList.ccWhite,
                outlineColor = ColorList.ccOutline,
                outlineSize = 2,
                titlePosRateY = 0.40,
                clickAction = function()
                    if listView.curBt == bgButton then
                        return
                    else
                        focusButton(listView.curBt,false)
                        listView.curBt = bgButton
                        focusButton(listView.curBt,true)


                        --创建详细的奖励列表
                        self:createGroupAwardList(v)

                        redDotCheck2 = function()
                            --更新小红点
                            local flag = false
                            for m,n in pairs(v.id) do
                                if self:drawAvailable(n) then
                                    flag = true
                                    break
                                end
                            end
                            bubble:setVisible(flag)    
                        end
                    end
                end
                })
                local w,h = bgButton:getContentSize().width,bgButton:getContentSize().height
                bgButton:setPosition(w * 0.55,h * 0.5)
                cell:addChild(bgButton)
                cell:setContentSize(cc.size(w * 1.1,h))
                listView:pushBackCustomItem(cell)
                bubble = ui.createBubble({
                    hintStr = "",
                    needFlash = true,
                })
                bubble:setPosition(w,h - 15)
                cell:addChild(bubble)
                --默认选中第一个选项
                if k == 1 then
                    bgButton.mClickAction()
                end

                --更新小红点
                local flag = false
                for m,n in pairs(v.id) do
                    if self:drawAvailable(n) then
                        flag = true
                        break
                    end
                end
                bubble:setVisible(flag)  
                
            end

            self.tipLable:setString(TR(""))

        end

   else
        --需要创建上排的按钮
        --createButton()
        --self:createGroupAwardList(info)

        --self.tipLable:setString(TR("完成对应任务可领取相应奖励"))
   end
end

--新的创建奖励列表
function OpenActivityLayer:createGroupAwardList( groupInfo )
    -- body
    --创建奖励的显示节点
    if self.awardShowNode then
        self.awardShowNode:removeAllChildren()
    else
        self.awardShowNode = cc.Node:create()
        self.showNodeView:addChild(self.awardShowNode)
    end
    --创建奖励列表的listView
    local contentSize = cc.size(850,150)
    local listView = ccui.ListView:create()
    local addValue =  flag and 45 or 0
    listView:setContentSize(cc.size(contentSize.width + 5, 465 + addValue))
    listView:setPosition(205,27)
    listView:setBounceEnabled(true)
    self.awardShowNode:addChild(listView)



    --获取活动的第一个未被领取的奖励
    -- id 活动id Info 活动服务器数据
    local getFirstUi
    getFirstUi = function( id )
        local info = self.data.EarlytaskListOrder[id]
        --找到第一个未领取的数据
        local v
        for x,y in pairs(info.RewardList) do
            if not v and y.Status ~= 2 then
                v = y
            end
            if v and y.Status ~= 2 and y.needReachedNum < v.needReachedNum then
                v = y
            end
        end

        --该活动没有可以领取的项目
        if not v then
            return 
        end 

        local localID = info.EarlyTaskModelId
        local localInfo = info

        -- body
        --一个cell的大小
        
        local cell = ccui.Widget:create()
        cell:setContentSize(contentSize)
        local bgSprite = cc.Sprite:create("c_38.png")
        cell:addChild(bgSprite)
        bgSprite:setAnchorPoint(cc.p(0,0))


        local function getStr()
            if v.Status == 0 and EarlytaskModel.items[localInfo.EarlyTaskModelId].moduleID ~= 0 then
                return TR("前往")
            else
                return TR("领取")
            end
        end

        local function getImage( ... )
            -- body
            if v.Status == 0 then
                if EarlytaskModel.items[localInfo.EarlyTaskModelId].moduleID ~= 0 then
                    return "c_151.png"
                else
                    return "c_84.png"
                end
            else
                return "c_7.png"                
            end
        end

        local conditionStr

        --界面上的领取按钮
        local drowButton = ui.newButton{
            --不可领取显示前往
            text = getStr(),
            fontSize = 26,
            textColor = ColorList.ccWhite,
            normalImage = getImage(),
            --disabledImage = "c_43.png",
            outlineColor = ColorList.ccOutline,
            outlineSize = 2,
            --状态不可领取跳至相应的模块
            clickAction = v.Status == 0 and
                function()
                    if EarlytaskModel.items[localInfo.EarlyTaskModelId].moduleID == 0 then
                        --未达到领取条件且不能跳转
                    ui.showFlashView({parent = self,text = TR("需要") .. conditionStr})
                    else
                        --召唤学员特殊处理下
                        if EarlytaskModel.items[localID].moduleID == 3800 then
                             game.replaceScene(require("Store.RecruitScene").new(), "CCtransitionCrossFade", 0.0);
                        else
                            ShowSubModule({
                                   subModuleId = EarlytaskModel.items[localID].moduleID,
                                   callBack = function()
                                        self:removeFromParent()
                                   end
                            })

                        end
                    end
                end
                or
                function()
                    --需要对背包进行一次检查
                    if not checkBagSpace({expantCallback = function()
                        --需要跟新下钻石的数量
                        self:refreshPlayerAttrs()
                    end}) then
                        return
                    end

                    --领取奖励
                    require("OpenActivity.OpenActivity"):drawAward(localID, v.NeedReachedNum,

                    function(response)
                        --成功领取奖励
                        if response and response.Status == 0 then

                            --累计登陆黄涛
                            if localID == 2623 then                                     
                                if localInfo.ReachedNum > 7 then
                                    LocalData:setLoginStatus(8)
                                else
                                    LocalData:setLoginStatus(v.NeedReachedNum, localInfo.ReachedNum > v.NeedReachedNum)
                                end                                   
                            end


                            --删除该项目
                            --ui.showFlashView({parent = self,text = TR("成功领取奖励")})

                            --需要显示messagebox来显示物品
                            self.mMessageBoxLayer = require("Common.MessageBoxLayer").new({
                                bgImage = "c_43.png",
                                title = TR("奖励"),
                                closeBtnImage = "c_15.png",
                                middleBtnTitle = TR("确定"),
                                middleBtnCallback = function(target)
                                    local eventId = GuideMng:getGuideEventID(GuideMng.mainGuideId)
                                    if eventId == 126 then -- 精灵引导指向奖励界面的确定按钮
                                        self:nextStep(eventId)
                                    end

                                    self.mMessageBoxLayer:removeFromParent()
                                    self.mMessageBoxLayer = nil
                                end,

                                DIYUiCallback = function(target, BgSprite, mBgSize)
                                end
                            })
                            self:addChild(self.mMessageBoxLayer)
                            self.mMessageBoxLayer:showGetGameResoureList(response.Value.BaseGetGameResourceList, nil, nil)

                            local index = listView:getIndex(cell)
                            listView:removeItem(listView:getIndex(cell))
                            
                            --修改本地数据
                            v.Status = 2

                             --小红点检查
                            local result = redDotCheck1 and redDotCheck1()
                            result = redDotCheck2 and redDotCheck2()

                            --是否有下一个需要领取的奖励
                            local item = getFirstUi(id)
                            if item then
                                listView:insertCustomItem(item,index) 
                            end
                        end
                        --刷新界面
                        self:refreshPlayerAttrs()

                    end)
                end
        }
        drowButton:setPosition(contentSize.width * 0.85, contentSize.height * 0.5)
        cell:addChild(drowButton)



        --创建奖励的cardnode
        if EarlytaskRewardRelation.items[localInfo.EarlyTaskModelId]
            and EarlytaskRewardRelation.items[localInfo.EarlyTaskModelId][v.NeedReachedNum] then
            --创建奖励的CardNode
            local goodlist =  splitStrBySep(EarlytaskRewardRelation.items[localInfo.EarlyTaskModelId][v.NeedReachedNum].resourceList, "||")
            local xOrigin, yOrigin, xStep = contentSize.width * 0.35, contentSize.height * 0.55, 130
            if #goodlist > 3 then
                    --奖励需要放在listview里面                   
                    local goodListView = ccui.ListView:create()
                    goodListView:setContentSize(cc.size(400,120))
                    goodListView:setPosition(230,15)
                    goodListView:setItemsMargin(0)
                    goodListView:setDirection(ccui.ScrollViewDir.horizontal)
                    --goodListView:setBounceEnabled(true)                         
                    cell:addChild(goodListView)
                    for k,v in pairs(goodlist) do
                        local good = splitStrBySep(v, ",")
                        local card = createCardNode({resourceTypeSub = good[1], modelId = good[2], num = good[3], cardShowAttrs = {CardShowAttr.eNum, CardShowAttr.eName,CardShowAttr.eBorder},isTouch = true})                                                         
                        local cell1 = ccui.Widget:create()
                        cell1:setContentSize(cc.size(card:getContentSize().width * 1.32,card:getContentSize().height * 1.4))
                        card:setPositionX(card:getContentSize().width * 0.66)
                        card:setPositionY(card:getContentSize().height * 0.85)
                        cell1:addChild(card)
                        goodListView:pushBackCustomItem(cell1)
                    end
            else
                for k,v in pairs(goodlist) do
                    local good = splitStrBySep(v, ",")
                    local card = createCardNode({resourceTypeSub = good[1], modelId = good[2], num = good[3], cardShowAttrs = {CardShowAttr.eNum, CardShowAttr.eName,CardShowAttr.eBorder},isTouch = true})
                    cell:addChild(card)
                    card:setPosition(xOrigin, yOrigin)
                    xOrigin = xOrigin + xStep                        
                end
            end
            
        end

        --创建左边的描述信息
        --根据id取得左边的奖励获取条件描述字符串
        conditionStr = EarlytaskModel.items[localInfo.EarlyTaskModelId].reachedIntroFormat



        --取得该cell奖励应该达到的数量
        conditionStr = string.format(conditionStr, v.NeedReachedNum)

        --精英猛将活动需要特殊处理下
        if localInfo.EarlyTaskModelId == 2608 then
            conditionStr = EarlytaskModel.items[localInfo.EarlyTaskModelId].reachedIntroFormat
            --找到该精英关卡的名字
            local name = ElitebattleNodeModel.items[v.NeedReachedNum].name
            conditionStr = string.format(conditionStr, name)
        end


        --伙伴成群活动描述需要特殊处理下
        if localInfo.EarlyTaskModelId == 2626 then
            --NeedReachedNum 大于6 的需要处理成小伙伴
            if v.NeedReachedNum > 6 then
                conditionStr = TR("上阵") .. (v.NeedReachedNum - 6) .. TR("个小伙伴")
            else
                conditionStr = TR("第") .. v.NeedReachedNum .. TR("个人物上阵")
            end
        end


        --处理下换行符与策划约定为LB
        conditionStr = string.gsub(conditionStr,"LB","\n")

        --创建描述字符串
        local conditionLabel = ui.newLabel({
            size = localInfo.EarlyTaskModelId == 2608 and 25 or 28,
             text = conditionStr,
             x = contentSize.width * 0.15,
             y = contentSize.height * 0.65,
             outlineColor = ColorList.ccOutline,
             outlineSize = 2,
             color = ColorList.ccGold,
             font = _FONT_BUTTON,
             --dimensions = cc.size(180,0),
             align = cc.TEXT_ALIGNMENT_CENTER,
             needOutLine  = true,
        })
        conditionLabel:setMaxLineWidth(210)
        cell:addChild(conditionLabel)

        --进度的字符串
        --能领取的显示绿色不能的红色
        local c = v.Status == 0 and "{e71312}" or ColorList.green
        local progressStr = TR("进度:") .. c .. localInfo.ReachedNum .."/" .. v.NeedReachedNum

        --榜上有名需要特殊处理下
        if localInfo.EarlyTaskModelId == 2604 then
            progressStr = TR("最高名次") .. c .. localInfo.ReachedNum
        end

        --精英猛将活动需要特殊处理下
        if localInfo.EarlyTaskModelId == 2608 then
            local count = v.Status == 0 and 0 or 1
            progressStr = TR("进度:") .. c .. count .."/" .. "1"
        end

        --伙伴成群活动也需要处理下
         if localInfo.EarlyTaskModelId == 2626 then
            --小伙伴
            if v.NeedReachedNum > 6 then
                local reachedNum = localInfo.ReachedNum - 6
                reachedNum = reachedNum < 0 and 0 or reachedNum 
                progressStr = TR("进度:") .. c .. reachedNum .."/" .. (v.NeedReachedNum - 6)
            else
                local count = v.Status == 0 and 0 or 1
                progressStr = TR("进度:") .. c .. count .."/" .. "1"
            end
        end

        local progressStrLabel = ui.newLabel({
            size = 28,
            text = progressStr,
            x = contentSize.width * 0.15,
            y = contentSize.height * 0.65 - conditionLabel:getContentSize().height * 0.5 - 20,
            outlineColor = ColorList.ccOutline,
            outlineSize = 2,
            color = ColorList.ccWhite,
            font = _FONT_BUTTON,
            needOutLine  = true,
        })

        cell:addChild(progressStrLabel)

        return cell,v.Status
    end

   


    for k,v in pairs(groupInfo.id) do
        --模块是否开启
        local isOpen = ModuleSubModel.items[v].ifOpen
        if isOpen == 1 then
            local item,status = getFirstUi(v)
            if item then
                --可以领取的奖励放在前面
                if status == 1 then
                    listView:insertCustomItem(item,0)
                else
                    listView:pushBackCustomItem(item)
                end
            end
        end
    end

    --没有可以领取的进行提示
    if #listView:getItems() == 0 then
        --ui.showFlashView({parent = self,text = TR("没有可以领取的奖励")})
        local function noneTip( parent )
            local sprite = cc.Sprite:create("c_136.png")
            local label = ui.newLabel({
                    text = TR("没有可以领取的奖励"),
                    size = 40,
                    outlineSize = 3,                  
                    needOutLine = true,
                    font = _FONT_PANGWA,
                })
            label:setPosition(sprite:getContentSize().width * 0.65,sprite:getContentSize().height * 0.4)
            sprite:addChild(label)
            sprite:setPosition(parent:getContentSize().width * 0.5,parent:getContentSize().height * 0.5)
            parent:addChild(sprite)
            sprite:setScale(0.8)
        end
       
        noneTip(listView)
    end

end

--创建详细的奖励列表
function OpenActivityLayer:createAwardList(id,flag)
    --一个cell的大小
    local contentSize = cc.size(850,150)


    --创建奖励的显示节点
    if self.awardShowNode then
        self.awardShowNode:removeAllChildren()
    else
        self.awardShowNode = cc.Node:create()
        self.showNodeView:addChild(self.awardShowNode)
    end

    --累计登陆显示标题
    if id == 2623 then
        local s = cc.Sprite:create("kfhd_1.png")
        self.awardShowNode:addChild(s)
        s:setScale(1.2)
        s:setPosition(cc.p(620,530))
    end



    --创建奖励列表的listView
    local listView = ccui.ListView:create()
    local addValue =  flag and 45 or 0
    listView:setContentSize(cc.size(contentSize.width + 5, 420 + addValue))
    listView:setPosition(205,27)
    listView:setBounceEnabled(true)
    self.awardShowNode:addChild(listView)
    --从服务器返回数据中找到具体数据
    local info = self.data.EarlytaskListOrder[id]
    

    local addUIFuncVec = {}


    local function addReward()

        local localID = info.EarlyTaskModelId
        local localInfo = info

        local insertPos = 0
        --添加奖励信息
        for k,v in pairs(localInfo.RewardList) do
            local cell = ccui.Widget:create()
            cell:setContentSize(contentSize)
            local bgSprite = cc.Sprite:create("c_38.png")
            cell:addChild(bgSprite)
            bgSprite:setAnchorPoint(cc.p(0,0))


            local function getStr()
                if v.Status == 0 and EarlytaskModel.items[localInfo.EarlyTaskModelId].moduleID ~= 0 then
                    return TR("前往")
                elseif v.Status == 2 then
                    return TR("已领取")
                else
                    return TR("领取")
                end
            end

            local function getImage( ... )
                -- body
                if v.Status == 0 then
                    if EarlytaskModel.items[localInfo.EarlyTaskModelId].moduleID ~= 0 then
                        return "c_151.png"
                    else
                        return "c_84.png"
                    end
                elseif v.Status == 1 then
                    return "c_7.png"     
                elseif v.Status == 2 then
                    return "c_84.png"                 
                end
            end

            local function addUI( ... )                     
                local conditionStr

                --界面上的领取按钮
                local drowButton
                drowButton = ui.newButton{
                    --不可领取显示前往
                    text = getStr(),
                    fontSize = 26,
                    textColor = ColorList.ccWhite,
                    normalImage = getImage(),
                    --disabledImage = "c_43.png",
                    outlineColor = ColorList.ccOutline,
                    outlineSize = 2,
                    --状态不可领取跳至相应的模块
                    clickAction = v.Status == 0 and
                        function()
                            if EarlytaskModel.items[localInfo.EarlyTaskModelId].moduleID == 0 then
                                --未达到领取条件且不能跳转
                            ui.showFlashView({parent = self,text = TR("需要") .. conditionStr})
                            else
                                --召唤学员特殊处理下
                                if EarlytaskModel.items[localID].moduleID == 3800 then
                                     game.replaceScene(require("Store.RecruitScene").new(), "CCtransitionCrossFade", 0.0);
                                else
                                    ShowSubModule({
                                           subModuleId = EarlytaskModel.items[localID].moduleID,
                                           callBack = function()
                                                self:removeFromParent()
                                           end
                                    })

                                end
                            end
                        end
                        or
                        function()
                            --需要对背包进行一次检查
                            if not checkBagSpace({expantCallback = function()
                                --需要跟新下钻石的数量
                                self:refreshPlayerAttrs()
                            end}) then
                                return
                            end

                            --已经领取了奖励
                            if v.Status == 2 then
                                ui.showFlashView({parent = self,text = TR("已经领取该奖励")})
                                return
                            end


                            --领取奖励
                            require("OpenActivity.OpenActivity"):drawAward(localID, v.NeedReachedNum,

                            function(response)
                                --成功领取奖励
                                if response and response.Status == 0 then

                                    --累计登陆黄涛
                                    if localID == 2623 then                                     
                                        if localInfo.ReachedNum > 7 then
                                            LocalData:setLoginStatus(8)
                                        else
                                            LocalData:setLoginStatus(v.NeedReachedNum, localInfo.ReachedNum > v.NeedReachedNum)
                                        end                                   
                                    end


                                    --删除该项目
                                    --ui.showFlashView({parent = self,text = TR("成功领取奖励")})

                                    --需要显示messagebox来显示物品
                                    self.mMessageBoxLayer = require("Common.MessageBoxLayer").new({
                                        bgImage = "c_43.png",
                                        title = TR("奖励"),
                                        closeBtnImage = "c_15.png",
                                        middleBtnTitle = TR("确定"),
                                        middleBtnCallback = function(target)
                                            local eventId = GuideMng:getGuideEventID(GuideMng.mainGuideId)
                                            if eventId == 126 then -- 精灵引导指向奖励界面的确定按钮
                                                self:nextStep(eventId)
                                            end

                                            self.mMessageBoxLayer:removeFromParent()
                                            self.mMessageBoxLayer = nil
                                        end,

                                        DIYUiCallback = function(target, BgSprite, mBgSize)
                                        end
                                    })
                                    self:addChild(self.mMessageBoxLayer)
                                    self.mMessageBoxLayer:showGetGameResoureList(response.Value.BaseGetGameResourceList, nil, nil)


                                    --listView:removeItem(listView:getIndex(cell))
                                    if addUIFuncVec[1] then                                        
                                        addUIFuncVec[1]()
                                        table.remove(addUIFuncVec,1)                                 
                                    end
                                    --从表中删除该项目
                                    --新的模式 不删除项目 领取的奖励显示为已领取
                                    --[[for m,n in pairs(localInfo.RewardList) do
                                        if n.NeedReachedNum == v.NeedReachedNum then
                                            table.remove(localInfo.RewardList,m)
                                            break
                                        end
                                    end]]

                                    --修改本地数据
                                    v.Status = 2
                                    --修改按钮
                                    drowButton:loadTextureNormal("c_84.png")
                                    drowButton:loadTexturePressed("c_84.png")
                                    drowButton:setTitleText(TR("已领取"))


                                     --小红点检查
                                    local result = redDotCheck1 and redDotCheck1()
                                    result = redDotCheck2 and redDotCheck2()
                                end
                                --刷新界面
                                self:refreshPlayerAttrs()

                            end)
                        end
                }
                drowButton:setPosition(contentSize.width * 0.85, contentSize.height * 0.5)
                cell:addChild(drowButton)



                --创建奖励的cardnode
                if EarlytaskRewardRelation.items[localInfo.EarlyTaskModelId]
                    and EarlytaskRewardRelation.items[localInfo.EarlyTaskModelId][v.NeedReachedNum] then
                    --创建奖励的CardNode
                    local goodlist =  splitStrBySep(EarlytaskRewardRelation.items[localInfo.EarlyTaskModelId][v.NeedReachedNum].resourceList, "||")
                    local xOrigin, yOrigin, xStep = contentSize.width * 0.35, contentSize.height * 0.55, 130
                    if #goodlist > 3 then
                            --奖励需要放在listview里面                   
                            local goodListView = ccui.ListView:create()
                            goodListView:setContentSize(cc.size(400,120))
                            goodListView:setPosition(230,15)
                            goodListView:setItemsMargin(0)
                            goodListView:setDirection(ccui.ScrollViewDir.horizontal)
                            --goodListView:setBounceEnabled(true)                         
                            cell:addChild(goodListView)
                            for k,v in pairs(goodlist) do
                                local good = splitStrBySep(v, ",")
                                local card = createCardNode({resourceTypeSub = good[1], modelId = good[2], num = good[3], cardShowAttrs = {CardShowAttr.eNum, CardShowAttr.eName,CardShowAttr.eBorder},isTouch = true})                                                         
                                local cell1 = ccui.Widget:create()
                                cell1:setContentSize(cc.size(card:getContentSize().width * 1.32,card:getContentSize().height * 1.4))
                                card:setPositionX(card:getContentSize().width * 0.66)
                                card:setPositionY(card:getContentSize().height * 0.85)
                                cell1:addChild(card)
                                goodListView:pushBackCustomItem(cell1)
                            end
                    else
                        for k,v in pairs(goodlist) do
                            local good = splitStrBySep(v, ",")
                            local card = createCardNode({resourceTypeSub = good[1], modelId = good[2], num = good[3], cardShowAttrs = {CardShowAttr.eNum, CardShowAttr.eName,CardShowAttr.eBorder},isTouch = true})
                            cell:addChild(card)
                            card:setPosition(xOrigin, yOrigin)
                            xOrigin = xOrigin + xStep                        
                        end
                    end
                    
                end

                --创建左边的描述信息
                --根据id取得左边的奖励获取条件描述字符串
                conditionStr = EarlytaskModel.items[localInfo.EarlyTaskModelId].reachedIntroFormat



                --取得该cell奖励应该达到的数量
                conditionStr = string.format(conditionStr, v.NeedReachedNum)

                --精英猛将活动需要特殊处理下
                if localInfo.EarlyTaskModelId == 2608 then
                    conditionStr = EarlytaskModel.items[localInfo.EarlyTaskModelId].reachedIntroFormat
                    --找到该精英关卡的名字
                    local name = ElitebattleNodeModel.items[v.NeedReachedNum].name
                    conditionStr = string.format(conditionStr, name)
                end


                --伙伴成群活动描述需要特殊处理下
                if localInfo.EarlyTaskModelId == 2626 then
                    --NeedReachedNum 大于6 的需要处理成小伙伴
                    if v.NeedReachedNum > 6 then
                        conditionStr = TR("上阵") .. (v.NeedReachedNum - 6) .. TR("个小伙伴")
                    else
                        conditionStr = TR("第") .. v.NeedReachedNum .. TR("个人物上阵")
                    end
                end


                --处理下换行符与策划约定为LB
                conditionStr = string.gsub(conditionStr,"LB","\n")

                --创建描述字符串
                local conditionLabel = ui.newLabel({
                    size = localInfo.EarlyTaskModelId == 2608 and 25 or 28,
                     text = conditionStr,
                     x = contentSize.width * 0.15,
                     y = contentSize.height * 0.65,
                     outlineColor = ColorList.ccOutline,
                     outlineSize = 2,
                     color = ColorList.ccGold,
                     font = _FONT_BUTTON,
                     --dimensions = cc.size(180,0),
                     align = cc.TEXT_ALIGNMENT_CENTER,
                     needOutLine  = true,
                })
                conditionLabel:setMaxLineWidth(210)
                cell:addChild(conditionLabel)

                --进度的字符串
                --能领取的显示绿色不能的红色
                local c = v.Status == 0 and "{e71312}" or ColorList.green
                local progressStr = TR("进度:") .. c .. localInfo.ReachedNum .."/" .. v.NeedReachedNum

                --榜上有名需要特殊处理下
                if localInfo.EarlyTaskModelId == 2604 then
                    progressStr = TR("最高名次") .. c .. localInfo.ReachedNum
                end

                --精英猛将活动需要特殊处理下
                if localInfo.EarlyTaskModelId == 2608 then
                    local count = v.Status == 0 and 0 or 1
                    progressStr = TR("进度:") .. c .. count .."/" .. "1"
                end

                --伙伴成群活动也需要处理下
                 if localInfo.EarlyTaskModelId == 2626 then
                    --小伙伴
                    if v.NeedReachedNum > 6 then
                        local reachedNum = localInfo.ReachedNum - 6
                        reachedNum = reachedNum < 0 and 0 or reachedNum 
                        progressStr = TR("进度:") .. c .. reachedNum .."/" .. (v.NeedReachedNum - 6)
                    else
                        local count = v.Status == 0 and 0 or 1
                        progressStr = TR("进度:") .. c .. count .."/" .. "1"
                    end
                end

                local progressStrLabel = ui.newLabel({
                    size = 28,
                    text = progressStr,
                    x = contentSize.width * 0.15,
                    y = contentSize.height * 0.65 - conditionLabel:getContentSize().height * 0.5 - 20,
                    outlineColor = ColorList.ccOutline,
                    outlineSize = 2,
                    color = ColorList.ccWhite,
                    font = _FONT_BUTTON,
                    needOutLine  = true,
                })

                cell:addChild(progressStrLabel)
            end

          


            --已经领取的不显示
            --可以领取的排在前面
            --[[if v.Status == 0 then
                listView:pushBackCustomItem(cell)
                table.insert(addUIFuncVec,addUI)
            elseif v.Status == 1 then
                listView:insertCustomItem(cell,insertPos)
                table.insert(addUIFuncVec,insertPos + 1,addUI)
                insertPos = insertPos + 1
            end]]
            listView:pushBackCustomItem(cell)
            table.insert(addUIFuncVec,addUI)
        end
    end


    addReward()
    --以个特殊情况决斗高手后面直接添加榜上有名活动
    --[[if info.EarlyTaskModelId == 2605 then
        --找到榜上有名的活动
        for m,n in pairs(self.data.EarlytaskList) do
            if n.EarlyTaskModelId == 2604 then
                info = n
                --需要排次序，从大到小
                table.sort(info.RewardList,function(a,b) return a.NeedReachedNum > b.NeedReachedNum  end)
                addReward()
            end
        end
    end]]

   
    --list元素需要动态生成
    --获得contaner
    local container = listView:getInnerContainer()
    local curY
    listView:addScrollViewEventListener(function(widget,event)  
        if event == ccui.ScrollviewEventType.scrolling then  
            --初始化
            local n
            if not curY then
                curY = -container:getContentSize().height
                n = math.ceil(listView:getContentSize().height / contentSize.height)
                if n  > 0 then
                    curY = curY + contentSize.height * (n - 1) 
                end  
            else
                n = math.floor((container:getPositionY() - curY) / contentSize.height)    
                if n > 0 then
                    curY = curY + contentSize.height * n
                end          
            end
           
            for i = 1,n do
                if addUIFuncVec[1] then                                        
                    addUIFuncVec[1]()
                    table.remove(addUIFuncVec,1)                                 
                end
            end                  
        end                       
    end)    


    --直接跳到可领取的项目
    local firstIndex
    for k,v in pairs(info.RewardList) do
        --可以领取
        if not firstIndex and v.Status == 1 then
            firstIndex = k
            break
        end
    end
   
    

    if firstIndex then
        for i = 1,firstIndex do
            if addUIFuncVec[1] then                                        
                addUIFuncVec[1]()
                table.remove(addUIFuncVec,1)                          
            end
        end 
        container:setPositionY( container:getPositionY() + contentSize.height * (firstIndex - 1))
    end


    --如果奖励列表为空进行提示
    if #listView:getItems() == 0 then
        --ui.showFlashView({parent = self,text = TR("没有可以领取的奖励")})
        local function noneTip( parent )
            local sprite = cc.Sprite:create("c_136.png")
            local label = ui.newLabel({
                    text = TR("没有可以领取的奖励"),
                    size = 40,
                    outlineSize = 3,                  
                    needOutLine = true,
                    font = _FONT_PANGWA,
                })
            label:setPosition(sprite:getContentSize().width * 0.65,sprite:getContentSize().height * 0.4)
            sprite:addChild(label)
            sprite:setPosition(parent:getContentSize().width * 0.5,parent:getContentSize().height * 0.5)
            parent:addChild(sprite)
            sprite:setScale(0.8)
        end
       
        noneTip(listView)
    end
end


--创建等级礼包页面
function OpenActivityLayer:createLevelGift( ... )
    -- body
    --创建奖励的显示节点
    if self.awardShowNode then
        self.awardShowNode:removeAllChildren()
    else
        self.awardShowNode = cc.Node:create()
        self.showNodeView:addChild(self.awardShowNode)
    end
    --创建奖励列表的listView
    local contentSize = cc.size(850,150)
    local listView = ccui.ListView:create()
    local addValue =  flag and 45 or 0
    listView:setContentSize(cc.size(contentSize.width + 5, 465 + addValue))
    listView:setPosition(205,27)
    listView:setBounceEnabled(true)
    self.awardShowNode:addChild(listView)

    --创建界面
    local function createItems( ... )
        -- body

        local addUIFuncVec = {}

        for k,v in pairs(levelGiftModelData) do
            --已经领取的不显示
            if v.drawFlag or NetworkResData:getPlayerInfo().Lv < v.LV then
                local cell = ccui.Widget:create()
                cell:setContentSize(contentSize)
                local bgSprite = cc.Sprite:create("c_38.png")
                cell:addChild(bgSprite)
                bgSprite:setAnchorPoint(cc.p(0,0))
                listView:pushBackCustomItem(cell)



                table.insert(addUIFuncVec,function( ... )
                    -- 显示等级的背景
                    local tempSprite = cc.Sprite:create("djlb_1.png")
                    tempSprite:setScale(0.8)
                    tempSprite:setPosition(cc.p(contentSize.width * 0.125, contentSize.height * 0.5))
                    cell:addChild(tempSprite)
                    -- 显示等级
                    local tempLabel = ui.newLabel({
                        text = string.format("%d ", v.LV),
                        font = _FONT_TITLE,                -- 显示的字体, 默认为 _FONT_DEFAULT
                        size = 32,                          -- 显示字体的大小,默认为24号字
                        color = cc.c3b(0xFB, 0xFE, 0x00),   -- 显示的颜色，默认为 ColorList.ccWhite
                        needOutLine = true,
                        align = ui.TEXT_ALIGN_RIGHT,         -- 水平对齐方式, 默认为 ui.TEXT_ALIGN_LEFT
                        valign = ui.TEXT_VALIGN_CENTER,     -- 垂直对齐方式，默认为 ui.TEXT_VALIGN_CENTER
                        x = contentSize.width * 0.12,           -- x坐标， 默认为0
                        y = contentSize.height * 0.62,            -- y坐标，默认为0
                        --            dimensions = cc.size(150, 100),      -- 显示区域大小，默认不设置大小
                    })
                    tempLabel:setAnchorPoint(cc.p(1, 0.5))
                    cell:addChild(tempLabel)

                    -- 奖励预览列表
                    local cardStartPosX = contentSize.width * 0.27
                    local resourceList = AnalysisStrResList(v.resourceList)
                    for index, item in ipairs(resourceList) do
                        -- 创建卡牌
                        local tempCard = createCardNode({resourceTypeSub = item.resourcetypeSub, modelId = item.modelId, num = item.count, cardShowAttrs = {CardShowAttr.eNum, CardShowAttr.eName,CardShowAttr.eBorder},isTouch = true})

                        tempCard:setPosition(cc.p(cardStartPosX + (index - 1) * 120, contentSize.height * 0.55))
                        cell:addChild(tempCard)
                    end

                    --可以领取
                    local drawFlag = NetworkResData:getPlayerInfo().Lv >= v.LV and v.drawFlag

                  
                    -- 领取按钮
                    local tempButton 
                    tempButton = ui.newButton({
                        normalImage = (drawFlag) and "c_7.png" or "c_84.png",
                        text = (not v.drawFlag and NetworkResData:getPlayerInfo().Lv >= v.LV) and TR("已领取") or TR("领取"),
                        fontSize = 24,
                        textColor = ColorList.ccWhite, -- getBtnTitleColor(),
                        outlineColor = (v.drawFlag) and ColorList.ccOutline or nil,
                        position = cc.p(contentSize.width - 110, contentSize.height * 0.5),
                        clickAction = function()
                            if NetworkResData:getPlayerInfo().Lv < v.LV then
                                ui.showFlashView({parent = self, text = string.format(TR("升级到%d级后可领取"), v.LV),})
                                return
                            elseif not v.drawFlag then
                                ui.showFlashView({parent = self, text = TR("该礼包已领取"),})
                                return
                            end

                            if checkBagSpace() then
                                --领取该礼包
                                LoadingWait:begin(self)
                                HttpRequest("GiftLv", "DrawGiftBags", {v.LV},
                                function(response)
                                    LoadingWait:ends()
                                    local retVal = response
                                    if retVal and retVal.Status == 0 then
                                        -- 提示获得的物品                              
                                        self.mMessageBoxLayer = require("Common.MessageBoxLayer").new({
                                            bgImage = "c_43.png",
                                            title = TR("奖励"),
                                            closeBtnImage = "c_15.png",
                                            middleBtnTitle = TR("确定"),
                                            middleBtnCallback = function(target)
                                                
                                                self.mMessageBoxLayer:removeFromParent()
                                                
                                            end,

                                            DIYUiCallback = function(target, BgSprite, mBgSize)
                                            end
                                        })
                                        self:addChild(self.mMessageBoxLayer)
                                        self.mMessageBoxLayer:showGetGameResoureList(retVal.Value.BaseGetGameResourceList, nil, nil, function()
                                            -- 执行该页面当前的新手引导
                                            --self:executeGuide()
                                        end)

                                        --修改本地数据
                                        v.drawFlag = nil
                                        
                                        --修改按钮显示
                                        --[[tempButton:loadTextureNormal("c_84.png")
                                        tempButton:loadTexturePressed("c_84.png")
                                        tempButton:setTitleText(TR("已领取"))]]
                                        --直接删除该条目
                                        listView:removeItem(listView:getIndex(cell))


                                        --需要跟新下钻石的数量
                                        self:refreshPlayerAttrs()


                                         --小红点检查
                                        local result = redDotCheck1 and redDotCheck1()

                                    end
                                end)
                            end
                        end,
                    })
                    cell:addChild(tempButton)
                end)
            end


        end


        local container = listView:getInnerContainer()
        local curY
        listView:addScrollViewEventListener(function(widget,event)  
            if event == ccui.ScrollviewEventType.scrolling then  
                --初始化
                local n
                if not curY then
                    curY = -container:getContentSize().height
                    n = math.ceil(listView:getContentSize().height / contentSize.height)
                    if n  > 0 then
                        curY = curY + contentSize.height * (n - 1) 
                    end  

                else
                    n = math.floor((container:getPositionY() - curY) / contentSize.height)    
                    if n > 0 then
                        curY = curY + contentSize.height * n
                    end          
                end
               
                for i = 1,n do
                    if addUIFuncVec[1] then                                        
                        addUIFuncVec[1]()
                        table.remove(addUIFuncVec,1)                          
                    end
                end                  
            end                       
        end)    
    
        --[[local firstIndex
        for k,v in pairs(levelGiftModelData) do
            --可以领取
            local drawFlag = NetworkResData:getPlayerInfo().Lv >= v.LV and v.drawFlag
            if not firstIndex and drawFlag then
                firstIndex = k
                break
            end
        end
       
        

        if firstIndex then
            for i = 1,firstIndex do
                if addUIFuncVec[1] then                                        
                    addUIFuncVec[1]()
                    table.remove(addUIFuncVec,1)                          
                end
            end 
            container:setPositionY( container:getPositionY() + contentSize.height * (firstIndex - 1))
        end]]


        --没有可以领取的进行提示
        if #listView:getItems() == 0 then
            --ui.showFlashView({parent = self,text = TR("没有可以领取的奖励")})
            local function noneTip( parent )
                local sprite = cc.Sprite:create("c_136.png")
                local label = ui.newLabel({
                        text = TR("没有可以领取的奖励"),
                        size = 40,
                        outlineSize = 3,                  
                        needOutLine = true,
                        font = _FONT_PANGWA,
                    })
                label:setPosition(sprite:getContentSize().width * 0.65,sprite:getContentSize().height * 0.4)
                sprite:addChild(label)
                sprite:setPosition(parent:getContentSize().width * 0.5,parent:getContentSize().height * 0.5)
                parent:addChild(sprite)
                sprite:setScale(0.8)
            end
           
            noneTip(listView)
        end
    end 



    --如果没有服务器数据需要请求
    if not levelGiftData then
        LoadingWait:begin(self)
        HttpRequest("GiftLv", "LvGiftBags", nil,
        function(response)
            LoadingWait:ends()
            local retVal = response
            if retVal and retVal.Status == 0 then
                levelGiftData = retVal.Value

                for k,v in pairs(GiftLvRelation.items) do
                    levelGiftModelData[#levelGiftModelData + 1] = clone(v)

                    --查询该等级的礼包是否被领取
                    for m,n in pairs(levelGiftData.Bags) do
                        if n == v.LV then
                            levelGiftModelData[#levelGiftModelData].drawFlag = true
                        end 
                    end

                end
                table.sort(levelGiftModelData , function( a,b )
                    -- body
                    return a.LV < b.LV
                end )

                --可以领取的排在前面


                createItems()
            end
        end)
    else

        createItems()

    end

end

--创建连续签到的页面
function OpenActivityLayer:createContinuousSign( ... )
    -- body
    --创建奖励的显示节点
    if self.awardShowNode then
        self.awardShowNode:removeAllChildren()
    else
        self.awardShowNode = cc.Node:create()
        self.showNodeView:addChild(self.awardShowNode)
    end
    --创建奖励列表的listView
    local contentSize = cc.size(850,150)
    local listView = ccui.ListView:create()
    local addValue =  flag and 45 or 0
    listView:setContentSize(cc.size(contentSize.width + 5, 465 + addValue))
    listView:setPosition(205,27)
    listView:setBounceEnabled(true)
    self.awardShowNode:addChild(listView)

    --创建界面
    local function createItems( ... )
        -- body

        local addUIFuncVec = {}

        for k,v in pairs(continuousSignData.GiftList) do
            local cell = ccui.Widget:create()
            cell:setContentSize(contentSize)
            local bgSprite = cc.Sprite:create("c_38.png")
            cell:addChild(bgSprite)
            bgSprite:setAnchorPoint(cc.p(0,0))
            listView:pushBackCustomItem(cell)



            table.insert(addUIFuncVec,function( ... )
                -- 显示的背景
                local tempSprite = cc.Sprite:create("c_60.png")
                tempSprite:setScale(0.8)
                tempSprite:setPosition(cc.p(contentSize.width * 0.125, contentSize.height * 0.5))
                cell:addChild(tempSprite)

                -- 签到天数
                local tempLabel = ui.newLabel({
                    text = string.format(TR("%d天"), v.Id),
                    font = _FONT_TITLE,                -- 显示的字体, 默认为 _FONT_DEFAULT
                    size = 32,                          -- 显示字体的大小,默认为24号字
                    color = cc.c3b(0xFB, 0xFE, 0x00),   -- 显示的颜色，默认为 ColorList.ccWhite
                    needOutLine = true,
                    align = ui.TEXT_ALIGN_CENTER,         -- 水平对齐方式, 默认为 ui.TEXT_ALIGN_LEFT
                    valign = ui.TEXT_VALIGN_CENTER,     -- 垂直对齐方式，默认为 ui.TEXT_VALIGN_CENTER
                    x = contentSize.width * 0.1,           -- x坐标， 默认为0
                    y = contentSize.height * 0.5,            -- y坐标，默认为0
            --        dimensions = cc.size(self.mBgSize.width * 0.7, 50),      -- 显示区域大小，默认不设置大小
                })
                tempLabel:setAnchorPoint(cc.p(0.5, 0.5))
                cell:addChild(tempLabel)

                require("Config.GiftLoginRelation")
                local tempItem = GiftLoginRelation.items[v.Id]
                if tempItem then
                    local tempList = AnalysisStrResList(tempItem.resourceList)
                    local cardStartPosX = contentSize.width * 0.27
                    for index, item in pairs(tempList) do
                        -- 创建卡牌
                        local tempCard = createCardNode({resourceTypeSub = item.resourcetypeSub, modelId = item.modelId, num = item.count, cardShowAttrs = {CardShowAttr.eNum, CardShowAttr.eName,CardShowAttr.eBorder},isTouch = true})

                        tempCard:setPosition(cc.p(cardStartPosX + (index - 1) * 120, contentSize.height * 0.55))
                        cell:addChild(tempCard)
                    end
                end

                 -- 领取按钮
                local tempButton 
                tempButton = ui.newButton({
                    normalImage = (v.Status == 1) and "c_7.png" or "c_84.png",
                    text = (v.Status == 2) and TR("已领取") or TR("领取"),
                    fontSize = 24,
                    textColor = ColorList.ccWhite, --getBtnTitleColor(),
                    outlineColor = ColorList.ccOutline,
                    position = cc.p(contentSize.width - 110, contentSize.height * 0.5),
                    clickAction = function()
                        if v.Status == 0 then
                            ui.showFlashView({parent = self, text = string.format(TR("连续签到%d天后领取"), v.Id)})
                            return
                        elseif v.Status == 2 then
                            ui.showFlashView({parent = self, text = TR("该礼包已领取")})
                            return
                        end
                        if checkBagSpace() then
                            --领取礼包
                            LoadingWait:begin(self)    --
                            HttpRequest("GiftLogin", "DrawGiftBox", {v.Id}, function( retVal )
                                -- body
                                LoadingWait:ends()
                                if retVal and retVal.Status == 0 then
                                    -- 提示获得的物品
                                    if retVal.Value then
                                        self.mMessageBoxLayer = require("Common.MessageBoxLayer").new({
                                            bgImage = "c_43.png",
                                            title = TR("奖励"),
                                            closeBtnImage = "c_15.png",
                                            middleBtnTitle = TR("确定"),
                                            middleBtnCallback = function(target)                                        
                                                self.mMessageBoxLayer:removeFromParent()                                                
                                            end,
                                        })
                                        self:addChild(self.mMessageBoxLayer)
                                        self.mMessageBoxLayer:showGetGameResoureList(retVal.Value.BaseGetGameResourceList)
                                    
                                        --修改本地数据
                                        v.Status = 2

                                        --修改按钮显示
                                        tempButton:loadTextureNormal("c_84.png")
                                        tempButton:loadTexturePressed("c_84.png")
                                        tempButton:setTitleText(TR("已领取"))


                                        --需要跟新下钻石的数量
                                        self:refreshPlayerAttrs()


                                        --小红点检查
                                        local result = redDotCheck1 and redDotCheck1()
                                    end
                                end
                            end)
                        end
                    end,
                })
                cell:addChild(tempButton)
                
            end)



        end


        local container = listView:getInnerContainer()
        local curY
        listView:addScrollViewEventListener(function(widget,event)  
            if event == ccui.ScrollviewEventType.scrolling then  
                --初始化
                local n
                if not curY then
                    curY = -container:getContentSize().height
                    n = math.ceil(listView:getContentSize().height / contentSize.height)
                    if n  > 0 then
                        curY = curY + contentSize.height * (n - 1) 
                    end  
                else
                    n = math.floor((container:getPositionY() - curY) / contentSize.height)    
                    if n > 0 then
                        curY = curY + contentSize.height * n
                    end          
                end
               
                for i = 1,n do
                    if addUIFuncVec[1] then                                        
                        addUIFuncVec[1]()
                        table.remove(addUIFuncVec,1)                          
                    end
                end                  
            end                       
        end)    

        local firstIndex
        for k,v in pairs(continuousSignData.GiftList) do
            --可以领取
            if not firstIndex and v.Status == 1 then
                firstIndex = k
                break
            end
        end
       
        

        if firstIndex then
            for i = 1,firstIndex do
                if addUIFuncVec[1] then                                        
                    addUIFuncVec[1]()
                    table.remove(addUIFuncVec,1)                          
                end
            end 
            container:setPositionY( container:getPositionY() + contentSize.height * (firstIndex - 1))
        end

        
    end 



    --如果没有服务器数据需要请求
    if not continuousSignData then
        LoadingWait:begin(self)
        HttpRequest("GiftLogin", "SignInfo", nil,
        function(response)
            LoadingWait:ends()
            local retVal = response
            if retVal and retVal.Status == 0 then
                --保存下连续签到的服务器数据
                continuousSignData = retVal.Value

                createItems()

            end
        end)
    else

        createItems()

    end
end

return OpenActivityLayer
