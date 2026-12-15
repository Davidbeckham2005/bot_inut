--[[
    文件名：PetChallengeScene.lua
    描述： 封印之洞界面
    创建人：yejiyun
    创建时间：2016.6.17
-- ]]
require("Data.Rule")
local heroCount = 4 --挑战数量

local PetChallengeScene = class("PetChallengeScene", function(params)
   return ui.newScene("PetChallengeScene")
end)

function PetChallengeScene:ctor(params)
    --行动力刷新时间(分钟)
    self.mPowerFreshTime = PetoutConfig.items[PetoutConfig.items_count].stepNums
    --挑战需要消耗行动力
    self.mChanllengeNeedPower = PetoutConfig.items[PetoutConfig.items_count].stepUse
    --挑战需要耐力
    self.mChanllengeNeedEdurance = PetoutConfig.items[PetoutConfig.items_count].needSTA
    --需要挑战几个怪物
    self.mNeedChanllegeNum = PetoutConfig.items[PetoutConfig.items_count].enemyNums
    --获得的宠物信息
    self.mParams = params 
    --宝箱最大购买次数
    self.mUseBoxNum = PetoutConfig.items[1].useBoxNum
    --宝箱奖励 
    local boxRewards = {}
    self.mBoxRewards = {}
    for i, v in ipairs(PetoutBoxModel.items) do
        if not boxRewards[v.boxID]  then 
            boxRewards[v.boxID] = {}
        end
        boxRewards[v.boxID][#boxRewards[v.boxID] + 1] = v.rewardResource
    end
    for i, v in ipairs(boxRewards) do
        self.mBoxRewards[i] = table.concat(v, "||")
    end
    self:createUI()
    self:requestInfo()
end

--加载服务器数据
function PetChallengeScene:loadData(data)
    --原始数据
    self.mServerData = data
    --重组服务器数据
    self.mData = {}
    --挑战时的信息
    if data.PetOutInfo then 
        --当前关卡数
        self.mData.mNodeNum = data.PetOutInfo.CurrentNodeId - 10
        --关卡信息
        self.mData.mNodeInfo = data.PetOutInfo.NodeInfo
        --自己的排名
        self.mData.mRank = data.PetOutInfo.Rank
        --公会排名
        self.mData.mGuildRank = data.PetOutInfo.GuildRank
        --积分
        self.mData.mScore = data.PetOutInfo.Score
        --当前行动力
        self.mData.mPowerNum = data.PetOutInfo.StepNum
        --已购买次数
        self.mData.mBuyedStepNum = data.PetOutInfo.BuyStepCount
        --当前关卡
        self.mData.mCurNodeId = data.PetOutInfo.CurrentNodeId
        --行动力重置时间
        self.mData.mStepResetDate = data.PetOutInfo.StepResetDate
        --关卡重置时间
        self.mData.mNodeResetDate = data.PetOutInfo.NodeResetDate
        --宠物信息
        self.mData.mPetInfos = data.PetOutInfo.NodeInfo.NodePetInfo
        --当前难度挑战队伍信息
        self.mData.mCurTargetInfo = data.PetOutInfo.NodeInfo.TargetInfo
    else --开宝箱时的信息
        --当前关卡数
        self.mData.mNodeNum = data.CurrentNodeId - 10
        --宝箱ID
        self.mData.mBoxId = data.BoxId
        --自己的排名
        self.mData.mRank = data.Rank
        --公会排名
        self.mData.mGuildRank = data.GuildRank
        --积分
        self.mData.mScore = data.Score
        --当前行动力
        self.mData.mPowerNum = data.StepNum
        --已购买次数
        self.mData.mBuyedStepNum = data.BuyStepCount
        --行动力重置时间
        self.mData.mStepResetDate = data.StepResetDate
        --关卡重置时间
        self.mData.mNodeResetDate = data.NodeResetDate
        --领取宝箱免费次数
        self.mData.mFreeCount = data.FreeCount
        --已领取次数
        self.mData.mOpenBoxNum = data.OpenBoxNum
    end

end

--创建界面
function PetChallengeScene:createUI()
    --背景层
    local layer = require("Common.CommonBgLayer").new({
        bgSprite = "cw_1.jpg",    
        closeBtnImage = "c_15.png",       
        returnAction = function()
            if self.mParams and self.mParams.returnCallback then 
                self.mParams.returnCallback()
            else
                game.replaceRootScene(require("Home.HomeScene").new(), "CCtransitionCrossFade", 0.3)
            end
        end
    })
    self.mBgSprite = layer.mBgSprite 
    self.mBgSize = layer.mBgSize
    self:addChild(layer)
    --宝箱
    local boxBtn = ui.newButton({
        normalImage = "",
        position = cc.p(self.mBgSize.width / 2, self.mBgSize.height / 2 - 55),
        clickAction = function()
            if self.mData.mOpenBoxNum < self.mData.mFreeCount then 
                self:requestOpenBox()
            elseif self.mData.mOpenBoxNum >= self.mUseBoxNum then 
                 ui.showFlashView({text = TR("已达最大购买次数")})
            else
                self:createBoxLayer()
            end
        end
    })
    self.mBgSprite:addChild(boxBtn)
    boxBtn:setVisible(false)
    self.mBoxBtn = boxBtn
    --石头
    local stoneSprite = ui.newSprite("cw_2.png")
    stoneSprite:setAnchorPoint(cc.p(0, 0))
    stoneSprite:setPosition(cc.p(0, 0))
    self.mBgSprite:addChild(stoneSprite)
    self.mStoneSprite = stoneSprite
    --个人信息
    self:createPersonalInfo()
    --箭头
    local arrowSprite = ui.newSprite("c_29.png")
    arrowSprite:setPosition(cc.p(430, 250))
    self.mBgSprite:addChild(arrowSprite)
    self.mArrowSprite = arrowSprite
    --帮助
    local helpBtn = ui.newButton({
        normalImage = "cw_12.png",
        position = cc.p(430, 450),
        clickAction = function()
            ui.showRole(RuleDescription.ePetChanllenge.desInfor)
        end
    })
    self.mBgSprite:addChild(helpBtn)
    --宠物
    self:createPet()
    --挑战阵容
    self:createChanllengeTeam()
    --按钮
    self:createEventButtons()
    --提示
    self:createTips()
end

--创建提示
function PetChallengeScene:createTips()
    local size = cc.size(420, 45)
    local size1 = cc.size(600, 45)
    --背景
    local bgSprite = ui.newScale9Sprite("phb_6.png")
    bgSprite:setContentSize(size)
    bgSprite:setPosition(cc.p(810, 525))
    self.mBgSprite:addChild(bgSprite)
    local tipLabel = ui.newLabel{
        text = string.format(TR("需要战胜%s%d%s名抓捕者才能解锁灵宠"), ColorList.green, self.mNeedChanllegeNum, ColorList.white),
        size = 22,
        needOutLine = true,
        align = ui.TEXT_ALIGN_CENTER,
        color = ColorList.ccWhite,
        font = _FONT_DEFAULT,
    }
    tipLabel:setPosition(cc.p(size.width / 2, size.height / 2))
    bgSprite:addChild(tipLabel)
    --背景
    local bgSprite = ui.newScale9Sprite("phb_6.png")
    bgSprite:setContentSize(size1)
    bgSprite:setPosition(cc.p(800, 50))
    self.mBgSprite:addChild(bgSprite)
    local tipLabel1 = ui.newLabel{
        text = string.format(TR("点击头像可以进行挑战,消耗%s%d%s点行动力,%s%d%s点耐力值"), ColorList.green, self.mChanllengeNeedPower, ColorList.white, ColorList.green, self.mChanllengeNeedEdurance, ColorList.white),
        size = 22,
        needOutLine = true,
        align = ui.TEXT_ALIGN_CENTER,
        color = ColorList.ccWhite,
        font = _FONT_DEFAULT,
    }
    tipLabel1:setPosition(cc.p(size1.width / 2, size1.height / 2))
    bgSprite:addChild(tipLabel1)
end

--创建按钮
function PetChallengeScene:createEventButtons()
    --排行奖励
    local rankRewardBtn = ui.newButton({
        normalImage = "c_7.png",
        text = TR("排行奖励"),
        position = cc.p(700, self.mBgSize.height - 60),
        clickAction = function()
            self:addChild(require("Pet.PetChallengeRankLayer").new())
        end
    })
    self.mBgSprite:addChild(rankRewardBtn)
    --神兽商店
    local rankRewardBtn = ui.newButton({
        normalImage = "c_7.png",
        text = TR("神兽商店"),
        position = cc.p(900, self.mBgSize.height - 60),
        clickAction = function()
            self:addChild(require("Pet.PetShopLayer").new())
        end
    })
    self.mBgSprite:addChild(rankRewardBtn)
    --下一关
    local nextLevelBtn = ui.newButton({
        normalImage = "c_7.png",
        text = TR("下一关"),
        position = cc.p(1010, 110),
        clickAction = function()
            self:requestNextNode()
        end
    })
    self.mBgSprite:addChild(nextLevelBtn)
    nextLevelBtn:setVisible(false)
    self.mNextLevelBtn = nextLevelBtn
    --重置
    local resetBtn = ui.newButton({
        normalImage = "c_7.png",
        text = TR("重置"),
        position = cc.p(1010, 110),
        clickAction = function()
            if PetoutNodeModel.items[(self.mData.mNodeNum + 11) * 100 + 11] then
                if not self.mData or not self.mData.mNodeInfo then return end
            end
            local hintLayer
            hintLayer = require("Common.MessageBoxLayer").new({
                    bgImage = "c_43.png",
                    content = TR("\n\n重置会将所有的关卡重置到第一关，确定要重置?"),
                    title = TR("提示"),
                    leftBtnTitle = TR("取消"),
                    rightBtnTitle = TR("确定"),
                    rightBtnCallback = function(target)
                        self:requestResetNodeInfo()
                        target:removeFromParent()
                    end,
                    leftBtnCallback = function(target)
                       target:removeFromParent()
                    end
                })
            self:addChild(hintLayer)
        end
    })
    resetBtn:setVisible(false)
    self.mBgSprite:addChild(resetBtn)
    self.mResetBtn = resetBtn
end

--个人信息
function PetChallengeScene:createPersonalInfo()
    local size = cc.size(570, 130)
    local offestY = 32
    --容器
    local widget = ccui.Widget:create()
    widget:setAnchorPoint(cc.p(0, 1))
    widget:setContentSize(size)
    widget:setPosition(cc.p(30, self.mBgSize.height - 15))
    self.mBgSprite:addChild(widget)
    --容器背景
    local widgetBgSprite = ui.newScale9Sprite("phb_6.png")
    widgetBgSprite:setContentSize(size)
    widgetBgSprite:setPosition(cc.p(size.width / 2, size.height / 2))
    widget:addChild(widgetBgSprite)
    --当前关卡背景
    local challNumBgSprite = ui.newSprite("cw_3.png")
    challNumBgSprite:setAnchorPoint(cc.p(0, 0.5))
    challNumBgSprite:setPosition(cc.p(10, size.height / 2))
    widget:addChild(challNumBgSprite)
    --当前关卡
    self.mChallNumLabel = ui.newLabel{
        text = string.format(TR("第%d关"), 0),
        size = 25,
        needOutLine = true,
        align = ui.TEXT_ALIGN_CENTER,
        color = ColorList.ccGold,
        font = _FONT_DEFAULT,
    }
    self.mChallNumLabel:setPosition(cc.p(challNumBgSprite:getContentSize().width / 2, challNumBgSprite:getContentSize().height / 2))
    challNumBgSprite:addChild(self.mChallNumLabel)
    --行动力
    self.mPowerValueLabel = ui.newLabel{
        text = string.format(TR("当前行动力:%s%d"), ColorList.green, 0),
        size = 20,
        needOutLine = true,
        color = ColorList.ccWhite,
        font = _FONT_DEFAULT,
    }
    self.mPowerValueLabel:setAnchorPoint(cc.p(0, 0.5))
    self.mPowerValueLabel:setPosition(cc.p(130, size.height - offestY))
    widget:addChild(self.mPowerValueLabel)
    --+号
    local addBtn = ui.newButton({
        normalImage = "dwdh_20.png",
        position = cc.p(320, size.height - offestY),
        clickAction = function()
            if not self.mServerData then return end
            self:createBuyBattleTimes()
        end
    })
    addBtn:setAnchorPoint(cc.p(0, 0.5))
    widget:addChild(addBtn)
    --重置天数
    self.mResetLabel = ui.newLabel{
        text = string.format(TR("%d分钟后刷新"), self.mPowerFreshTime),
        size = 20,
        needOutLine = true,
        color = ColorList.ccGold,
        font = _FONT_DEFAULT,
    }
    self.mResetLabel:setPosition(cc.p(380, size.height - offestY))
    self.mResetLabel:setAnchorPoint(cc.p(0, 0.5))
    widget:addChild(self.mResetLabel)
    --当前排名
    self.mRankLabel = ui.newLabel{
        text = string.format(TR("当前排名:%s%s"), ColorList.green, TR("暂无排名")),
        size = 20,
        needOutLine = true,
        color = ColorList.ccWhite,
        font = _FONT_DEFAULT,
    }
    self.mRankLabel:setPosition(cc.p(130, size.height - offestY * 2))
    self.mRankLabel:setAnchorPoint(cc.p(0, 0.5))
    widget:addChild(self.mRankLabel)
    --帮派排名
    self.mGuideRankLabel = ui.newLabel{
        text = string.format(TR("帮派排名:%s%s"), ColorList.green, TR("暂无排名")),
        size = 20,
        needOutLine = true,
        color = ColorList.ccWhite,
        font = _FONT_DEFAULT,
    }
    self.mGuideRankLabel:setPosition(cc.p(360, size.height - offestY * 2))
    self.mGuideRankLabel:setAnchorPoint(cc.p(0, 0.5))
    widget:addChild(self.mGuideRankLabel)
    --当前积分
    self.mScoreLabel = ui.newLabel{
        text = string.format(TR("当前积分:%s%d"), ColorList.green, 0),
        size = 20,
        needOutLine = true,
        color = ColorList.ccWhite,
        font = _FONT_DEFAULT,
    }
    self.mScoreLabel:setAnchorPoint(cc.p(0, 0.5))
    self.mScoreLabel:setPosition(cc.p(130, size.height - offestY * 3))
    widget:addChild(self.mScoreLabel)

end

--创建购买行动力界面
function PetChallengeScene:createBuyBattleTimes()
    -- 创建匹配次数购买界面
    local layer 
    layer = CCLayerExtend.extend(require("Common.ModalColorLayer").new({
        bgImage = "c_43.png",
        closeBtnImage = "c_15.png",
        returnAction = function()
        --关闭按钮执行不同的操作
            layer:removeFromParent()
        end
    }))
    self:addChild(layer,10)
    local w,h = layer.mBgSprite:getContentSize().width,layer.mBgSprite:getContentSize().height

    layer.mCloseButton:setPosition(w * 0.92,h * 0.88)
    --请选择购买斗舞的次数
    local titleLabel = ui.createLabelWithBg({
        bgFilename = "c_20.png",
        labelStr = TR("购买次数"),
        color = ColorList.ccWhite,
        outlineColor = ColorList.ccOutline,
        outlineSize = 2,
        fontSize = 30,
        offsetY = 10,
        offset = 20,
        needOutLine  = true,
    })
    titleLabel:setPosition(w * 0.5,h * 0.82)
    layer.mBgSprite:addChild(titleLabel)

    --请选择购买斗舞的次数
    local tipLabel = ui.newLabel({
        text = TR("请选择购买的次数"),
        x = w * 0.5,
        y = h * 0.7,
        color = ColorList.ccBlack,
        font = _FONT_LiSHU,
        size = 30,
    })
    layer.mBgSprite:addChild(tipLabel)

    --找到钻石的图标
    local imageStr = GetPlayerAttrImage(ResourcetypeSub.eDiamond)
    --创建总价的描述
    local priceLabel = ui.newLabel({
        text = TR("总价:") .. "{" .. imageStr .. "}" .. "{6c0101}" .. "0",
        font = _FONT_LiSHU,
        size = 30,
        color = ColorList.ccBlack,
    })
    priceLabel:setPosition(w * 0.5,h * 0.36)
    layer.mBgSprite:addChild(priceLabel)

    local limitTimes = VipModel.items[NetworkResData:getPlayerInfo().Vip].buyPetOutNum
    local canBuyCount = limitTimes - self.mData.mBuyedStepNum

    local count = 1
    --计算总价格
    local totalPrice = 0
    local function getPrice()
        --超过11次都按11次的价格计算
        totalPrice = 0
        if self.mData.mBuyedStepNum > PetoutBuystepUseRelation.items_count then
            local strRes = AnalysisStrResList(PetoutBuystepUseRelation.items[PetoutBuystepUseRelation.items_count].useResource)
            totalPrice = count * strRes[1].count
        else
            local start = self.mData.mBuyedStepNum
            for i = 1,count do
                start = start + 1
                if start > PetoutBuystepUseRelation.items_count then
                    local strRes = AnalysisStrResList(PetoutBuystepUseRelation.items[PetoutBuystepUseRelation.items_count].useResource)
                    totalPrice = totalPrice + strRes[1].count
                else
                    local strRes = AnalysisStrResList(PetoutBuystepUseRelation.items[start].useResource)
                    totalPrice = totalPrice + strRes[1].count
                end
            end
        end
        priceLabel:setString(TR("总价:") .. "{" .. imageStr .. "}" .. totalPrice)
    end

    --显示玩家当前需要购买的次数（支持直接输入数字）
    local buyCountLable = ui.newCountEditBox({
        image     = "sc_3.png",
        x         = w * 0.5,
        y         = h * 0.54,
        fontName  = _FONT_DEFAULT,
        fontSize  = 26,
        fontColor = ColorList.ccWhite,
        value     = count,
        minValue  = 1,
        maxValue  = math.max(1, canBuyCount),
        onChange  = function(val)
            count = val
            getPrice()
        end,
    })
    layer.mBgSprite:addChild(buyCountLable)

    local function onClick(n)
        if canBuyCount <= 0 then
            ui.showFlashView({parent = self,text = TR("购买次数已用完,会员等级越高购买次数越多")})
        else
            count = count + n
            count = count < 1 and 1 or count
            if canBuyCount <= count then
                ui.showFlashView({parent = self,text = string.format(TR("你当前的会员只能购买%d次"),canBuyCount)})
            end

            count = count <= canBuyCount and count or canBuyCount
        end
        buyCountLable:setString(count)
    end

    --创建4个按钮
    local btInfo = {
        {[1] = "-10",[2] = -10,[3] = cc.p(w * 0.18,h * 0.54)},
        {[1] = "-1", [2] = -1, [3] = cc.p(w * 0.32,h * 0.54)},
        {[1] = "+1", [2] = 1,  [3] = cc.p(w * 0.68,h * 0.54)},
        {[1] = "+10",[2] = 10, [3] = cc.p(w * 0.82,h * 0.54)},
    }

    for k,v in pairs(btInfo) do
        local bt = ui.newButton({
            normalImage = "dwdh_14.png",
            text = v[1],
            position = v[3],
            textColor = cc.c3b(250,250,200),
            outlineColor = ColorList.ccOutline,
            fontSize = 24,
            clickAction = function()
                onClick(v[2])
                 --计算价格
                getPrice()
            end
        })
        layer.mBgSprite:addChild(bt)
    end

    --创建确定按钮
    local confirmBt = ui.newButton({
        normalImage = "c_7.png",
        text = TR("确定"),
        outlineColor = ColorList.ccOutline,
        fontSize = 28,
        outlineSize = 2,
        clickAction = function()
            if self.mData.mBuyedStepNum >= limitTimes then
                ui.showFlashView({parent = self,text = TR("购买次数已用完,会员等级越高购买次数越多")})
                return
            end
            --需要判断下玩家的钻石是否足够
            if NetworkResData:getPlayerInfo().Diamond >= totalPrice then
                --请求服务器购买挑战次数
                self:requestBuyBattleTims(count)
                layer:removeFromParent()
            else
                layer:removeFromParent()
                ShowBuyDiamondHint()
            end
        end
    })
    confirmBt:setPosition(w * 0.68,h * 0.2)
    layer.mBgSprite:addChild(confirmBt)

    --创建取消按钮
    local cancelBt = ui.newButton({
        normalImage = "c_7.png",
        text = TR("取消"),
        outlineColor = ColorList.ccOutline,
        fontSize = 28,
        outlineSize = 2,
        clickAction = function()
            layer:removeFromParent()
        end
    })
    cancelBt:setPosition(w * 0.32,h * 0.2)
    layer.mBgSprite:addChild(cancelBt)

    getPrice()
end

--创建宠物蛋
function PetChallengeScene:createPet()
    local petSprite = ui.newSprite("cw_29.png")
    petSprite:setAnchorPoint(cc.p(0, 0))
    petSprite:setPosition(cc.p(70, 130))
    petSprite:setScale(0.9)
    self.mBgSprite:addChild(petSprite)
    self.mPetSprite = petSprite
end

--创建挑战阵容
function PetChallengeScene:createChanllengeTeam()
    local infos = {{name = "cw_8.png", pos = cc.p(550, 250)}, {name = "cw_9.png", pos = cc.p(780, 180)}, {name = "cw_10.png", pos = cc.p(1010, 240)}, {name = "cw_11.png", pos = cc.p(780, 370)}}
    self.mChanllengeTeam = {}
    for i ,v in ipairs(infos) do
        local button 
        button = ui.newButton({
        normalImage = v.name,
        position = v.pos,
        clickAction = function()
            if not self.mData or not self.mData.mCurTargetInfo then return end
            if self.mData.mCurTargetInfo[i].CurrentHP == 0 then 
                ui.showFlashView{text = TR("已挑战成功")}
                return 
            end
            self:addChild(require("Pet.PetChallengeInfoLayer").new({curNodeId = self.mData.mCurNodeId, targetId = self.mData.mCurTargetInfo[i].TargetId, 
                isOver = self.mData.mCurTargetInfo[i].CurrentHP == 0, powerNum = self.mData.mPowerNum}))
        end})
        self.mBgSprite:addChild(button)
        local headCard = require("Common.CardNode").new()
        headCard:setPosition(cc.p(button:getContentSize().width / 2, (i == 3 and button:getContentSize().height * 0.6)  or button:getContentSize().height * 0.5))
        button:addChild(headCard)
        button.headCard = headCard
        --血量背景
        local posX, posY = headCard:getPosition()
        local hpBgSprite = ui.newSprite("c_55.png")
        hpBgSprite:setScaleX(0.08)
        hpBgSprite:setScaleY(0.9)
        hpBgSprite:setPosition(cc.p(button:getContentSize().width / 2, posY - 55))
        button:addChild(hpBgSprite)
        hpBgSprite:setVisible(false)
        button.hpBgSprite = hpBgSprite
        --血量前景
        local hpFrontSprite = ui.newSprite("c_56.png")
        hpFrontSprite:setAnchorPoint(cc.p(0, 0))
        hpFrontSprite:setPosition(cc.p(0, 0))
        hpBgSprite:addChild(hpFrontSprite)
        button.hpFrontSprite = hpFrontSprite
        --百分比
        local percentLabel = ui.newLabel({
        text = TR(""),
        size = 15,
        color = ColorList.ccWhite,
        align = ui.TEXT_ALIGN_CENTER,
        needOutLine = true,
        })
        percentLabel:setPosition(cc.p(button:getContentSize().width / 2, posY - 55))
        button:addChild(percentLabel)
        button.percentLabel = percentLabel
        self.mChanllengeTeam[#self.mChanllengeTeam + 1] = button
    end
end

--创建需花钱购买宝箱提示界面
function PetChallengeScene:createBoxLayer()
    local layer = cc.LayerColor:create(cc.c4b(0,0,0,180))
    layer:setContentSize(cc.Director:getInstance():getWinSizeInPixels())
    layer:setTouchEnabled(true)
    local tempListener = cc.EventListenerTouchOneByOne:create()
    tempListener:setSwallowTouches(true)
    tempListener:registerScriptHandler(function()
        return true
    end, 
    cc.Handler.EVENT_TOUCH_BEGAN )
    tempListener:registerScriptHandler(function ()
    end,
    cc.Handler.EVENT_TOUCH_MOVED )
    local eventDispatcher = layer:getEventDispatcher()
    eventDispatcher:addEventListenerWithSceneGraphPriority(tempListener, layer)

    local scaleX = cc.Director:getInstance():getWinSizeInPixels().width /  CONFIG_SCREEN_WIDTH
    local scaleY = cc.Director:getInstance():getWinSizeInPixels().height /  CONFIG_SCREEN_HEIGHT
    local mixScale = scaleX < scaleY and scaleX or scaleY
    --有一个背景图
    local bgSprite = cc.Sprite:create("rw_7.png")
    bgSprite:setPosition(display.cx,display.cy)
    bgSprite:setScale(mixScale)
    local bgW,bgH = bgSprite:getContentSize().width,bgSprite:getContentSize().height
    layer:addChild(bgSprite)
    self:addChild(layer, 100)
    local effect = ui.newEffect({
            parent = bgSprite,
            effectName = "effect_ui_renwutupo_beijingguang",
            position = cc.p(bgW * 0.5,bgH * 0.6),
            loop = true,
            endRelease = true,
            animation = "guang",
            endListener = function()
            end
        })
    --提示
    local tipLabel = ui.newLabel({
            text        = TR("提示"),
            size        = 40,
            color       = ColorList.ccWhite,
            needOutLine = true,
            align = ui.TEXT_ALIGN_CENTER,
    })
    tipLabel:align(display.CENTER, 480, 530)
    bgSprite:addChild(tipLabel)
    --获得奖励提示
    local rewardTipLabel = ui.newLabel({
            text        = TR("开启宝箱可获得以下奖励"),
            size        = 22,
            color       = ColorList.ccWhite,
            needOutLine = true,
        })
    rewardTipLabel:align(display.CENTER, 480, 460)
    bgSprite:addChild(rewardTipLabel)
    --奖励
    local rewards = AnalysisStrResList(self.mBoxRewards[self.mData.mBoxId] or {})
    local list = ccui.ListView:create()
    list:setBounceEnabled(true)
    list:setTouchEnabled(true)
    list:setContentSize(math.min(#rewards * 120, 345), 200)
    list:setAnchorPoint(cc.p(0.5, 0))
    list:setPosition(470, 260)
    list:setDirection(ccui.ListViewDirection.horizontal)
    bgSprite:addChild(list)

    for k, v in pairs(rewards) do
        local item = ccui.Widget:create()
        item:setContentSize(cc.size(120, 130))
        local node = require("Common.CardNode").new()
        node:setCardData({
            resourceTypeSub = v.resourcetypeSub,
            modelId         = v.modelId,
            num             = v.count,
            cardShowAttrs   = {CardShowAttr.eName, CardShowAttr.eNum, CardShowAttr.eBorder},
        })
        node:setPosition(60, 68)
        item:addChild(node)
        list:pushBackCustomItem(item)
    end
    local index = (self.mData.mOpenBoxNum - self.mData.mFreeCount + 1 > #PetoutBuyboxRelation.items[self.mData.mBoxId] and #PetoutBuyboxRelation.items[self.mData.mBoxId]) or (self.mData.mOpenBoxNum - self.mData.mFreeCount + 1)
    local item = PetoutBuyboxRelation.items[self.mData.mBoxId][index]
    local strRes = AnalysisStrResList(item.useResource)
    --花费提示
    local consumeTipLabel = ui.newLabel({
        text        = string.format(TR("确定花费%d%s开启宝箱么?"),  strRes[1].count , GetResourceName(strRes[1].resourcetypeSub, strRes[1].modelId)),
        size        = 22,
        color       = ColorList.ccWhite,
        needOutLine = true,
    })
    consumeTipLabel:align(display.CENTER, 480, 250)
    bgSprite:addChild(consumeTipLabel)
    --确定
    local okBtn = ui.newButton({
        normalImage = "c_7.png",
        text = TR("确定"),
        position = cc.p(380, 170),
        clickAction = function()
            if NetworkResData:getPlayerAttr(ResourcetypeSub.eDiamond) < strRes[1].count then 
                ui.showFlashView({text = TR("钻石不足")})
            else
                self:requestOpenBox()
            end
            layer:removeFromParent()
        end
    })
    bgSprite:addChild(okBtn)
    --取消
    local cancleBtn = ui.newButton({
        normalImage = "c_7.png",
        text = TR("取消"),
        position = cc.p(580, 170),
        clickAction = function()
            layer:removeFromParent()
        end
    })
    bgSprite:addChild(cancleBtn)

end

--创建获得了宠物的界面
function PetChallengeScene:createGetPetLayer()
    local petModelId = self.mParams.pet[1].ModelId
    self.mParams.pet = nil
    local layer = cc.LayerColor:create(cc.c4b(0,0,0,180))
    layer:setContentSize(cc.Director:getInstance():getWinSizeInPixels())
    layer:setTouchEnabled(true)
    local tempListener = cc.EventListenerTouchOneByOne:create()
    tempListener:setSwallowTouches(true)
    tempListener:registerScriptHandler(function()
        return true
    end, 
    cc.Handler.EVENT_TOUCH_BEGAN )
    tempListener:registerScriptHandler(function ()
    end,
    cc.Handler.EVENT_TOUCH_MOVED )
    tempListener:registerScriptHandler(function()
        self:refreshView()
        layer:removeFromParent()
    end, cc.Handler.EVENT_TOUCH_ENDED)   
    local eventDispatcher = layer:getEventDispatcher()
    eventDispatcher:addEventListenerWithSceneGraphPriority(tempListener, layer)

    local scaleX = cc.Director:getInstance():getWinSizeInPixels().width /  CONFIG_SCREEN_WIDTH
    local scaleY = cc.Director:getInstance():getWinSizeInPixels().height /  CONFIG_SCREEN_HEIGHT
    local mixScale = scaleX < scaleY and scaleX or scaleY
    --有一个背景图
    local bgSprite = cc.Sprite:create("rw_7.png")
    bgSprite:setPosition(display.cx,display.cy)
    bgSprite:setScale(mixScale)
    local bgW,bgH = bgSprite:getContentSize().width,bgSprite:getContentSize().height
    layer:addChild(bgSprite)
    self:addChild(layer, 100)
    local effect = ui.newEffect({
            parent = bgSprite,
            effectName = "effect_ui_renwutupo_beijingguang",
            position = cc.p(bgW * 0.5, bgH * 0.6),
            loop = true,
            endRelease = true,
            animation = "guang",
            endListener = function()
            end
        })
    --提示
    local tipLabel = ui.newLabel({
        text        = TR("恭喜获得宠物"),
        size        = 40,
        color       = ColorList.ccWhite,
        needOutLine = true,
    })
    tipLabel:setPosition(cc.p(480, 580))
    bgSprite:addChild(tipLabel)
    --宠物
    local petCard = require("Common.CardNode").new()
    petCard:setPosition(cc.p(480, 400))
    petCard:setPet({ModelId = petModelId}, {}, true)
    bgSprite:addChild(petCard)
    --名字
    local name = PetModel.items[petModelId].name
    local nameLabel = ui.newLabel({
        text        = name,
        size        = 30,
        color       = ColorList.ccWhite,
        needOutLine = true,
    })
    nameLabel:setPosition(cc.p(480, 185))
    bgSprite:addChild(nameLabel)
    --稀有度
    local rareLabel = ui.newLabel({
        text        = string.format(TR("稀有度:%d"), PetModel.items[petModelId].rare),
        size        = 30,
        color       = ColorList.ccWhite,
        needOutLine = true,
    })
    rareLabel:setPosition(cc.p(480, 135))
    bgSprite:addChild(rareLabel)
    --星星
    for i = 1, PetModel.items[petModelId].colorLV do
        local starSprite = ui.newSprite("c_30.png")
        starSprite:setPosition(cc.p(420 + (i - 1) * 50, 85))
        bgSprite:addChild(starSprite)
    end
 end 

--刷新挑战阵容
function PetChallengeScene:refreshChanllengeTeam(data)
    for i, v in ipairs(self.mChanllengeTeam) do 
        if self.mData.mCurTargetInfo and self.mData.mCurTargetInfo[i] then 
            if self.mData.mCurTargetInfo[i].CurrentHP <= 0 then 
                v.headCard:setVisible(false)
                v.hpBgSprite:setVisible(false)
                v.percentLabel:setVisible(false)
            else
                v.headCard:setHero({HeroModelId = self.mData.mCurTargetInfo[i].HeroModelId, Num = 1},{CardShowAttr.eBorder})
                v.headCard:setVisible(true)
                v.hpBgSprite:setVisible(true)
                v.percentLabel:setVisible(true)
                v.percentLabel:setString(string.format("%.2f%%", self.mData.mCurTargetInfo[i].CurrentHP / self.mData.mCurTargetInfo[i].TotalHP * 100))
                v.hpFrontSprite:setScaleX(self.mData.mCurTargetInfo[i].CurrentHP / self.mData.mCurTargetInfo[i].TotalHP)
            end
        else
            v.headCard:setVisible(false)
            v.hpBgSprite:setVisible(false)
            v.percentLabel:setVisible(false)
        end 
    end
end

--刷新界面
function PetChallengeScene:refreshView()
    self.mChallNumLabel:setString(string.format(TR("第%d关"), self.mData.mNodeNum))
    self.mPowerValueLabel:setString(string.format(TR("当前行动力:%s%d"), ColorList.green, self.mData.mPowerNum))
    self.mRankLabel:setString(string.format(TR("当前排名:%s%s"), ColorList.green, self.mData.mRank == 0 and TR("暂无排名") or tostring(self.mData.mRank)))
    self.mGuideRankLabel:setString(string.format(TR("帮派排名:%s%s"), ColorList.green, self.mData.mGuildRank == 0 and TR("暂无排名") or tostring(self.mData.mGuildRank)))
    self.mScoreLabel:setString(string.format(TR("当前积分:%s%d"), ColorList.green, self.mData.mScore))
    --获得了宠物需要播放动画
    if self.mParams and self.mParams.pet then 
        self.mPetSprite:setVisible(false)
        local effect = ui.newEffect({
            parent = self.mBgSprite,
            effectName = "effect_ui_zadan",
            position = cc.p(self.mBgSize.width * 0.5, self.mBgSize.height * 0.5),
            loop = false,
            endRelease = true,
            endListener = function()
                self:createGetPetLayer()
            end
        })
        effect:setLocalZOrder(100)
        return
    end
    if self.mData.mBoxId then --有宝箱
        for i, v in ipairs(self.mChanllengeTeam) do
            v:setVisible(false)
        end
        self.mStoneSprite:setVisible(false)
        self.mPetSprite:setVisible(false)
        self.mNextLevelBtn:setVisible(true)
        self.mResetBtn:setVisible(false)
        self.mArrowSprite:setVisible(false)
        self.mBoxBtn:setVisible(true)
        self.mBoxBtn:loadTextureNormal(self.mData.mOpenBoxNum < self.mData.mFreeCount and "cw_25.png" or "cw_27.png")
        self.mBoxBtn:loadTexturePressed(self.mData.mOpenBoxNum < self.mData.mFreeCount and "cw_25.png" or "cw_27.png")

        if not PetoutNodeModel.items[(self.mData.mNodeNum + 11) * 100 + 11] then
            self.mNextLevelBtn:setVisible(false)
            self.mResetBtn:setVisible(true)
        end
    else --无宝箱
        for i, v in ipairs(self.mChanllengeTeam) do
            v:setVisible(true)
        end
        self.mBoxBtn:setVisible(false)
        self.mArrowSprite:setVisible(true)
        self.mStoneSprite:setVisible(true)
        self.mPetSprite:setVisible(true)
        self.mNextLevelBtn:setVisible(false)
        self.mResetBtn:setVisible(true)
        self:refreshChanllengeTeam()
    end
end

--请求关卡信息
function PetChallengeScene:requestInfo()
    LoadingWait:begin(self)
    HttpRequest("PetOutInfo", "GetPetOutInfo", {}, function(result)
        LoadingWait:ends()
        self:responseInfo(result)
    end)
end

--请求关卡信息回复
function PetChallengeScene:responseInfo(result)
    if result and result.Status == 0 then 
        self:loadData(result.Value)
        self:refreshView()
    end
end

--请求下一关
function PetChallengeScene:requestNextNode()
    LoadingWait:begin(self)
    HttpRequest("PetOutInfo", "NextNode", {}, function(result)
        LoadingWait:ends()
        self:responseNextNode(result)
    end)
end

--下一关回复
function PetChallengeScene:responseNextNode(result)
     if result and result.Status == 0 then
        self:loadData(result.Value)
        self:refreshView()
    end
end

--请求购买行动力
function PetChallengeScene:requestBuyBattleTims(count)
    LoadingWait:begin(self)
    HttpRequest("PetOutInfo", "BuyStep", {count}, function(result)
        LoadingWait:ends()
        self:responseBuyBattleTims(result)
    end)
end

--购买行动力回复
function PetChallengeScene:responseBuyBattleTims(result)  
    if result and result.Status == 0 then 
        self:loadData(result.Value)
        self:refreshView()
    end
end

--请求开宝箱
function PetChallengeScene:requestOpenBox()
    LoadingWait:begin(self)
    HttpRequest("PetOutInfo", "OpenBox", {}, function(result)
        LoadingWait:ends()
        self:responseOpenBox(result)
    end)
end

--开宝箱回复
function PetChallengeScene:responseOpenBox(result)  
    if result and result.Status == 0 then 
        self.mData.mOpenBoxNum = self.mData.mOpenBoxNum + 1
        result.Value.BaseGetGameResourceList = result.Value.BaseGetGameResourceList or {{}}
        if table.nums(result.Value.BaseGetGameResourceList[1] or {}) > 0 then
            ShowRewardGoods(result.Value.BaseGetGameResourceList)
        end
        self:refreshView()
    end
end

--请求重置
function PetChallengeScene:requestResetNodeInfo()
    LoadingWait:begin(self)
    HttpRequest("PetOutInfo", "ResetNodeInfo", {}, function(result)
        LoadingWait:ends()
        self:responseResetNodeInfo(result)
    end)
end

--重置回复
function PetChallengeScene:responseResetNodeInfo(result)  
    if result and result.Status == 0 then 
        self:loadData(result.Value)
        self:refreshView()
    end
end

return PetChallengeScene
