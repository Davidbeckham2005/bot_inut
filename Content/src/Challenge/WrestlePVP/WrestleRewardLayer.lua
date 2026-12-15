--[[
    文件名：WrestleRewardLayer.lua
    描述：格斗大会奖励页面
    创建人：shuaixitao
    创建时间：2014.07.09
-- ]]

local CardNode = require("Common.CardNode")

local WinCount = 0--保存下玩家比武胜利的次数

local RewardEnum = {
    eDayReward = 1,
    eTwoDayReward = 2,
    eThreeDayReward = 3,
    eFixationReward = 4,
    eGuildTwoRankReward = 5,
    eGuildThreeRankReward = 6,
}

local PageButtonList = {
    [1] = {
        type = RewardEnum.eDayReward,
        text = TR("每日奖励"),
        pos = cc.p(420, 481)
    },
    [2] = {
        type = RewardEnum.eTwoDayReward,
        text = TR("二日奖励"),
        pos = cc.p(550, 481)
    }, 
    [3] = {
        type = RewardEnum.eThreeDayReward,
        text = TR("三日大奖"),       
        pos = cc.p(680, 481)
    },
    --[4] = {
    --    type = RewardEnum.eFixationReward,
    --    text = TR("保底奖励"),       
    --    pos = cc.p(810, 481)
    --},
    [4] = {
        type = RewardEnum.eGuildTwoRankReward,
        text = TR("公会二日"),       
        pos = cc.p(810, 481)
    },
    [5] = {
        type = RewardEnum.eGuildThreeRankReward,
        text = TR("公会三日"),       
        pos = cc.p(940, 481)
    },
}

local WrestleRewardLayer = class("WrestleRewardLayer", function()
    return CCLayerExtend.extend(require("Common.ModalColorLayer").new({
--        color4B = cc.c4b(0, 0, 0, 128),
        bgImage = "c_36.png",      
        closeBtnImage = "c_15.png"}))
end)

function WrestleRewardLayer:ctor(count)
    self.mCurrentPage = 0
    self.mPageButtonList = {}
    self.mEverDayRewardList = {}
    self.mBigRewardList = {}
    self.mTwoRewardList = {}
    self.mThreeGuildRankRewardList = {}
    self.mCurrentRewardList = {}
    self.mParentLayer = self.mBgSprite
    self.mParentSize = self.mBgSprite:getContentSize()

    --新增公会奖励
    self.mGuildRewardList = {}
    --新增公会排行奖励
    self.mGuildRankRewardList = {}

    WinCount = count or 0

    --添加保底奖励的列表
    self.mFixationReward = {}
    
    --背景图的高和宽
    local w,h = self.mBgSprite:getContentSize().width,self.mBgSprite:getContentSize().height

    --设置一下关闭按钮的位置
    self.mCloseButton:setPosition(w * 0.92,h * 0.9)
    

    self.mRewardsInfoList = self:initRewardsData()

    --- 获取数字图片的纹理尺寸
    --self.mNumTextSize = cc.Director:getInstance():getTextureCache():addImage("gddh_20.png"):getContentSize()
    
    local descBkg = cc.Node:create()
    descBkg:setPosition(cc.p(w * 0.13, h * 0.75))
    self.mParentLayer:addChild(descBkg)
   
    --每日奖励标题字体不同
    local titleDayReward = ui.newLabel({
        text = TR("每日奖励:"),
        x = 20,
        y = 0,
        font = _FONT_BUTTON,
        size = 24,
        align = ui.TEXT_ALIGN_LEFT,
        valign = ui.TEXT_ALIGN_CENTER,
        color = ColorList.ccWhite,
        outlineColor = ColorList.ccOutline,
        outlineSize = 2,
        needOutLine = true,
    })
    descBkg:addChild(titleDayReward)
    
    --三日大奖字体不相同
    local titleBigReward = ui.newLabel({
        text = TR("三日大奖:"),
        x = 20,
        y = -100,
        font = _FONT_BUTTON,
        size = 24,
        align = ui.TEXT_ALIGN_LEFT,
        valign = ui.TEXT_ALIGN_CENTER,
        color = ColorList.ccWhite,
        outlineColor = ColorList.ccOutline,
        outlineSize = 2,
        needOutLine = true,
    })
    descBkg:addChild(titleBigReward)

    --公会奖励
    local titleGuildReward = ui.newLabel({
        text = TR("公会奖励:"),
        x = 20,
        y = -215,
        font = _FONT_BUTTON,
        size = 24,
        align = ui.TEXT_ALIGN_LEFT,
        valign = ui.TEXT_ALIGN_CENTER,
        color = ColorList.ccWhite,
        outlineColor = ColorList.ccOutline,
        outlineSize = 2,
        needOutLine = true,
    })
    descBkg:addChild(titleGuildReward)
    
    ----保底奖励的描述
    --local fixationReward = ui.newLabel({
    --    text = TR("保底奖励:"),
    --    x = 20,
    --    y = -315,
    --    font = _FONT_BUTTON,
    --    size = 24,
    --    align = ui.TEXT_ALIGN_LEFT,
    --    valign = ui.TEXT_ALIGN_CENTER,
    --    color = ColorList.ccWhite,
    --    outlineColor = ColorList.ccOutline,
    --    outlineSize = 2,
    --    needOutLine = true,
    --})
    --descBkg:addChild(fixationReward)
    
    local lblDescDayReward = ui.newLabel({
        text = "{000000}" .. TR("每天") .. "{6c0101}23{000000}" .. TR("点发放一次奖励,积分不清") .. "{6c0101}0",
        x = -40,
        y = -15,
        --font = _FONT_BUTTON,
        size = 22,
        align = ui.TEXT_ALIGN_LEFT,
        --valign = cc.VERTICAL_TEXT_ALIGNMENT_TOP,
        color = ColorList.ccBlack,
        dimensions = cc.size(220,0),
        font = _FONT_LiSHU,      
    })
    lblDescDayReward:setAnchorPoint(cc.p(0,1))
    descBkg:addChild(lblDescDayReward)

    --获取公会奖励的数据
    local guildReward = AnalysisStrResList(GddhRankRewardRelation.items[1][1].guildReward)
    local lblDescBigReward = ui.newLabel({
        text = TR("大奖在赛季结束,根据排名发放,时间在当天的").."{6c0101}23{000000}"..TR("点"),
        x = -40,
        y = -115,
        size = 22,
        align = ui.TEXT_ALIGN_LEFT,
        color = ColorList.ccBlack,
        dimensions = cc.size(220,0),
        font = _FONT_LiSHU,      
    })
    lblDescBigReward:setAnchorPoint(cc.p(0,1))
    descBkg:addChild(lblDescBigReward)

    local lblGuildRankReward = ui.newLabel({
        text = "{000000}" .. TR("公会成员积分必须达到") .. "{6c0101}2000{000000}" .. TR("才能获取公会排名奖励"),
        x = -40,
        y = -235,
        --font = _FONT_BUTTON,
        size = 22,
        align = ui.TEXT_ALIGN_LEFT,
        --valign = cc.VERTICAL_TEXT_ALIGNMENT_TOP,
        color = ColorList.ccBlack,
        dimensions = cc.size(220,0),
        font = _FONT_LiSHU,      
    })
    lblGuildRankReward:setAnchorPoint(cc.p(0,1))
    descBkg:addChild(lblGuildRankReward)


    --local lblDescFixationReward = ui.newLabel({
    --    text = TR("每日比武达到规定挑战次数,可领取相对应的保底奖励"),
    --    x = -40,
    --    y = -335,
    --    --font = _FONT_BUTTON,
    --    size = 22,
    --    align = ui.TEXT_ALIGN_LEFT,
    --    --valign = cc.VERTICAL_TEXT_ALIGNMENT_TOP,
    --    color = ColorList.ccBlack,
    --    --dimensions = cc.size(250,0),
    --    font = _FONT_LiSHU,      
    --})
    --lblDescFixationReward:setAnchorPoint(cc.p(0,1))
    --lblDescFixationReward:setMaxLineWidth(230)
    --descBkg:addChild(lblDescFixationReward)
    
    --- 奖励背景图
    local separateBkg = CCSprite:create("dwdh_18.png")
    separateBkg:setPosition(w * 0.60,h * 0.4)
    separateBkg:setLocalZOrder(1)
    self.mParentLayer:addChild(separateBkg)

    --奖励背景图上下横线
    local lineAbove = cc.Sprite:create("dwdh_21.png")
    lineAbove:setPosition(separateBkg:getContentSize().width * 0.5,separateBkg:getContentSize().height * 1)
    local lineBelow = cc.Sprite:create("dwdh_21.png")
    lineBelow:setPosition(separateBkg:getContentSize().width * 0.5,separateBkg:getContentSize().height * 0)
    separateBkg:addChild(lineBelow)
    separateBkg:addChild(lineAbove)
      
    --- 创建tableview.
    self:createTableView()
    
    --- 创建页面按钮
    self:createPagesButton()

    self:setCurrentPage(RewardEnum.eDayReward)
    
    --蓝条上面的山
    local mountain = cc.Sprite:create("c_72.png")
    mountain:setPosition(self.mParentSize.width * 0.5,self.mParentSize.height * 0.89)
    self.mBgSprite:addChild(mountain)
    
    --创建新的标题
    local titleBgSprite = cc.Sprite:create("c_20.png")
    self.mBgSprite:addChild(titleBgSprite)
    titleBgSprite:setPosition(self.mParentSize.width * 0.5,self.mParentSize.height * 0.84)
    
    --创建新的标题
    local titleLabel = ui.newLabel({
        text = TR("排行奖励"),
        x = self.mParentSize.width * 0.5,
        y = self.mParentSize.height * 0.86,
        color = ColorList.ccWhite,
        outlineColor = ColorList.ccOutline,
        outlineSize = 2,
        size = 30,
        font = _FONT_BUTTON,
        needOutLine = true,
    })
    self.mBgSprite:addChild(titleLabel)
    
end

function WrestleRewardLayer:createPagesButton()

    for i = 1, table.maxn(PageButtonList) do
        local btnData = PageButtonList[i]
        local pButton = ui.newButton({
            normalImage = "c_10.png",
            lightedImage = "c_9.png",
            text = btnData.text,
            fontSize = 25,
            scale = 0.8,
            position = btnData.pos,
            textColor = ColorList.ccBtnText,
            outlineColor = ColorList.ccOutline,
            outlineSize = 2,
            titlePosRateY = 0.4,
            clickAction = function()
                self:setCurrentPage(btnData.type)
            end
        })
        pButton.type = btnData.type       
        self.mParentLayer:addChild(pButton)
        table.insert(self.mPageButtonList, pButton)
    end
end

function WrestleRewardLayer:createTableView(type)

    local function cellSizeHandler()
        return (135), (685)
    end

    -- 辅助函数：返回列表的行数
    local function cellNumberHandler()
        return table.maxn(self.mCurrentRewardList)
    end

    local function cellInTableHandler(tableview, idx)
        local cell = ccui.Widget:create()       
        local itemList = self.mCurrentRewardList[idx + 1]
        if #itemList == 0 then
            return cell
        end
        local cellBkg = cc.Node:create()--CCSprite:create("gddh_18.png")
        cell:setContentSize(cc.size(685,150))
        cell:addChild(cellBkg)
        
        --创建分割线
        local endLine = cc.Sprite:create("c_19.png")     
        endLine:setAnchorPoint(cc.p(0,0.5))
        endLine:setPosition(30,0)
        cell:addChild(endLine)   
        
        for i = 1, table.maxn(itemList) do
            local item = itemList[i]

            local tempCard = CardNode.new({
                isBigCard = false,
                isTouchEnabled = false,
                nameOutlineColor = ColorList.ccOutline,
                isTouchEnabled = true,
            })

            --处理下原始金币            
            if item.resourcetypeSub == 2112 then
                item.resourcetypeSub = 1112
                item.count = item.count * NetworkResData:getPlayerInfo().Lv
            end

            tempCard:setCardData({               
                resourceTypeSub = item.resourcetypeSub,
                modelId = item.modelId,
                num = item.count,
                cardShowAttrs = {CardShowAttr.eName, CardShowAttr.eNum, CardShowAttr.eBorder}
            })
            tempCard:setPosition(cc.p(220 + (i - 1) * 120, 80))
            cell:addChild(tempCard)
        end

        if itemList.minRank == itemList.maxRank and type ~= RewardEnum.eFixationReward  then
            --花的背景图
            local bgSprite = cc.Sprite:create("c_60.png")   
            bgSprite:setScale(0.8) 
            bgSprite:setPosition(cc.p(100, 70))
            cell:addChild(bgSprite)  
            --添加字符
            local rankLabel = ui.newLabel({
                text = string.format(TR("第%d名"), itemList.minRank),
                size = 40,
                font = _FONT_BUTTON,
                color = ColorList.ccGold,
                outlineColor = ColorList.ccOutline,
                outlineSize = 2,
                needOutLine = true,
            })
            rankLabel:setAnchorPoint(cc.p(0,0.5))
            rankLabel:setPosition(30,70)
            cell:addChild(rankLabel)                          
        elseif type ~= RewardEnum.eFixationReward then                              
            --花的背景图
            local bgSprite = cc.Sprite:create("c_60.png")   
            bgSprite:setScale(0.8) 
            bgSprite:setPosition(cc.p(100, 70))
            cell:addChild(bgSprite)  
            --添加字符
            local rankLabel = ui.newLabel({
                text = itemList.minRank .. "~" .. itemList.maxRank .. TR("名"),
                size = 26,
                font = _FONT_BUTTON,
                color = ColorList.ccGold,
                outlineColor = ColorList.ccOutline,
                outlineSize = 2,
                needOutLine = true,
            })
            rankLabel:setPosition(100,70)
            if rankLabel:getContentSize().width * 0.5 > 100 then
                rankLabel:setPosition(rankLabel:getContentSize().width * 0.5,70)
            end

            cell:addChild(rankLabel)  
        elseif type == RewardEnum.eFixationReward then  
            --保底奖励的描述
            --花的背景图
            local bgSprite = cc.Sprite:create("c_60.png")   
            bgSprite:setScale(0.8) 
            bgSprite:setPosition(cc.p(100, 70))
            cell:addChild(bgSprite)  
            --添加字符
            local rankLabel = ui.newLabel({
                text = TR("挑战次数:"),
                size = 26,
                font = _FONT_BUTTON,
                color = ColorList.ccGold,
                outlineColor = ColorList.ccOutline,
                outlineSize = 2,
                align = cc.TEXT_ALIGNMENT_CENTER,
                needOutLine = true,
            })      
            rankLabel:setPosition(85,90)
            cell:addChild(rankLabel)    

            --达到要求的显示为绿色，不能的红色 
            local number = WinCount < itemList.needAttNums and WinCount or itemList.needAttNums
            local rankLabel1 = ui.newLabel({
                text = number .. "/" .. itemList.needAttNums,
                size = 26,
                font = _FONT_BUTTON,
                color = WinCount < itemList.needAttNums and cc.c3b(231,19,18) or ColorList.ccGreen,
                outlineColor = ColorList.ccOutline,
                outlineSize = 2,
                align = cc.TEXT_ALIGNMENT_CENTER,
                needOutLine = true,
            })      
            --rankLabel:setAnchorPoint(cc.p(0,0.5))
            rankLabel1:setPosition(85,55)
            cell:addChild(rankLabel1)    

        elseif type == RewardEnum.eGuildRankReward then
            --公会奖励

        end
        return cell
    end

    --创建cocos2d 3.2版本的listView
    self.mTableView = self.mTableView and self.mTableView:removeFromParent()
    local listView = ccui.ListView:create()
    listView:setContentSize(cc.size(650, 395))
    listView:setPosition(350, 58)
    listView:setLocalZOrder(1)
    listView:setBounceEnabled(true)
    self.mParentLayer:addChild(listView)

    for i = 1,table.maxn(self.mCurrentRewardList) do 
        --新的配置文件增加了个 0 排名区间
        if self.mCurrentRewardList[i].minRank and self.mCurrentRewardList[i].minRank > 0 then
            local widget = cellInTableHandler(nil,i - 1)
            listView:pushBackCustomItem(widget)
        elseif not self.mCurrentRewardList[i].minRank then
            local widget = cellInTableHandler(nil,i - 1)
            listView:pushBackCustomItem(widget)
        end
    end
    self.mTableView = listView
end


function WrestleRewardLayer:setCurrentPage(type)
    --改变按钮的模式
    local function switchButton(button,on)
        if on then
            button:getExtendNode2():stopAllActions()
            button:getRendererClicked():setVisible(true)
            button:getRendererClicked():setScale(1.1)
            button:setHighlighted(true)
            --button:setEnabled(false)
        else
            button:setHighlighted(false)
            --button:setEnabled(true)
        end       
    end
    
    if self.mCurrentPage == type then
        print("then same page,return")
        for _, button in pairs(self.mPageButtonList) do
            if  button.type == type then
                --button:setHighlighted(true)
                return
            end
        end
    end
    self.mCurrentPage = type
    for _, button in pairs(self.mPageButtonList) do
        --button:setHighlighted(button.type == type)
        if button.type == type then
            switchButton(button,true)
        else
            switchButton(button,false) 
        end    
    end

    if type == RewardEnum.eDayReward then
        self.mCurrentRewardList = self.mEverDayRewardList
    elseif type == RewardEnum.eTwoDayReward then
        self.mCurrentRewardList = self.mTwoRewardList
    elseif type == RewardEnum.eThreeDayReward then
        self.mCurrentRewardList = self.mBigRewardList
    elseif type == RewardEnum.eFixationReward then
        --创建保底奖励的列表
        self.mCurrentRewardList = self.mFixationReward
    elseif type == RewardEnum.eGuildTwoRankReward then
        --公会奖励
        self.mCurrentRewardList = self.mGuildRankRewardList
    elseif type == RewardEnum.eGuildThreeRankReward then
        self.mCurrentRewardList = self.mThreeGuildRankRewardList
    end
    self:createTableView(type)
end

function WrestleRewardLayer:initRewardsData()
    for min, v1 in pairs(GddhRankRewardRelation.items) do
        for max, v2 in pairs(v1) do
            --每日奖励变为玩家等级 乘以 金币系数 perRewardGoldR
            local tempData = v2[0]
            if not tempData then
                tempData = v2[1]
            end

            if tempData then
                local count = (tempData.perRewardRawGold or 0) * NetworkResData:getPlayerInfo().Lv
                local goldItem = {}
                goldItem[1] = {["modelId"] = 0,["resourcetypeSub"] = ResourcetypeSub.eGold,["count"] = count}
                goldItem.minRank = min
                goldItem.maxRank = max
                table.insert(self.mEverDayRewardList, goldItem)          
        
                --公会奖励
                local l = AnalysisStrResList(tempData.guildReward or "")     
                l.minRank = min
                l.maxRank = max
                table.insert(self.mGuildRewardList, l)
            end     

            if v2[1] then
                --2日奖励
                local tempTab = AnalysisStrResList(v2[1].seasonReward)
                tempTab.minRank = min
                tempTab.maxRank = max
                table.insert(self.mTwoRewardList,tempTab)
            end

            if v2[0] then
                --3日奖励
                local bList = AnalysisStrResList(v2[0].seasonReward)
                bList.minRank = min
                bList.maxRank = max
                table.insert(self.mBigRewardList,bList)
            end
        end
    end

    table.sort(self.mEverDayRewardList, function(a, b) return a.minRank < b.minRank end)
    table.sort(self.mBigRewardList, function(a, b) return a.minRank < b.minRank end)
    table.sort(self.mGuildRewardList, function(a, b) return a.minRank < b.minRank end)
    table.sort(self.mTwoRewardList, function(a, b) return a.minRank < b.minRank end)

    --初始化保底奖励的列表
    for k,v in pairs(GddhAttackRewardRelation.items) do
        local bList = AnalysisStrResList(v.reward)   
        bList.needAttNums = v.needAttNums
        table.insert(self.mFixationReward, bList)    
    end

    --排下序
    table.sort(self.mFixationReward, function(a, b) return a.needAttNums < b.needAttNums end)

    --初始换公会排行奖励
    for min, v1 in pairs(GddhGuildrewardRelation.items) do
        for max, v2 in pairs(v1) do
            if v2[0] then
                local bList = AnalysisStrResList(v2[0].guildRewards)
                bList.minRank = min
                bList.maxRank = max
                table.insert(self.mThreeGuildRankRewardList, bList)
            end

            if v2[1] then
                local bList = AnalysisStrResList(v2[1].guildRewards)
                bList.minRank = min
                bList.maxRank = max
                table.insert(self.mGuildRankRewardList, bList)
            end
        end
    end

    table.sort(self.mGuildRankRewardList, function(a, b) return a.minRank < b.minRank end)
    table.sort(self.mThreeGuildRankRewardList, function(a, b) return a.minRank < b.minRank end)
end

return WrestleRewardLayer