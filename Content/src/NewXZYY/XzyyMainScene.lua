--[[
    文件名：XzyyMainScene
	描述：血战妖域
	创建人：黄涛（大）
	创建时间：2015.05.20
-- ]]

require("Config.BddNodeModel")
require("Config.BddClearanceModel")
local XzyyMainScene = class("XzyyMainScene", function()
    return ui.newScene("XzyyMainScene")
end)

function XzyyMainScene:ctor(onCloseCallback,isNeedAction,isShowLimitStore)

    self.mIsNeedAction = isNeedAction

    --base继承
    self.mBgLayer = require("Common.CommonBgLayer").new({title = "", bgSprite = "xzyy_4.jpg", closeBtnImage = "c_15.png", useBgAsParent = true, returnAction=function()
    -- 关闭按钮执行不同的操作
        if onCloseCallback then
            onCloseCallback()
        else
            game.replaceRootScene(require("Home.HomeScene").new(), "CCtransitionCrossFade", 0.3)
        end
    end})
    self:addChild(self.mBgLayer)

    self.Bgsprite = self.mBgLayer:getBackgroundSprite()
    self.mBgSize = self.Bgsprite:getContentSize()

    self:createUi()

    self.mIsShowLimitStore = isShowLimitStore

end

function XzyyMainScene:createUi()

    --绳索
    local sheng = cc.Sprite:create("xzyy_2.png")
    sheng:setAnchorPoint(cc.p(0,1))
    sheng:setPosition(cc.p(0 , self.mBgSize.height ))
    self.Bgsprite:addChild(sheng,1)
    --桥
    local bgSprite = cc.Sprite:create("xzyy_3.png")
    self.Bgsprite:addChild(bgSprite,1)
    bgSprite:setPosition(cc.p(self.mBgSize.width * 0.5, self.mBgSize.height * 0.5))

    --龙头
    local long = cc.Sprite:create("xzyy_1.png")
    long:setAnchorPoint(cc.p(1,1))
    long:setPosition(cc.p(self.mBgSize.width , self.mBgSize.height ))
    self.Bgsprite:addChild(long,2)


    --战斗力底框
    local FTPSprite = cc.Sprite:create("xzyy_12.png")

    FTPSprite:setPosition(cc.p(310 * Adapter.AutoScaleX, display.height - 70 * Adapter.AutoScaleY))
    self.mBgLayer:addChild(FTPSprite)
    FTPSprite :setScale(Adapter.MinScale)

    --按钮
    self.mButtonInfo = {
        {
            --奖励
            normalImage   = "xzyy_9.png",
            clickAction = function()
                local rewardLayer = require("NewXZYY.XzyyRewardLayer").new({currentStar = self.mCurrentStar,curentFloor = self.mFloor})
                self:addChild(rewardLayer)
            end,
            position = cc.p(630 * Adapter.AutoScaleX, display.height - 70 * Adapter.AutoScaleY),
        },
        {
            --排名
            normalImage   = "xzyy_10.png",
            clickAction = function()
                self:requestRank()
            end,
            position = cc.p(780 * Adapter.AutoScaleX, display.height - 70 * Adapter.AutoScaleY),
        },
        {
            --妖灵商店
            normalImage   = "xzyy_37.png",
            clickAction = function()

--                game.replaceScene(require("NewXZYY.XzyyStoreScene").new({maxStar = self.mMaxStar,storeInfor = self.mShopInfor, feats = self.mFeats}), "CCtransitionCrossFade", 0);
                local tempLayer  = require("NewXZYY.XzyyStoreScene").new({maxStar = self.mMaxStar,
                    storeInfor = self.mShopInfor, feats = self.mFeats,
                    callFunc = function(temp,feats,shopInfor)
                        self:refreshRed(temp,feats,shopInfor)
                    end})
                display.getRunningScene():addChild(tempLayer)
            end,
            position = cc.p(930 * Adapter.AutoScaleX, display.height - 70 * Adapter.AutoScaleY),
        },
        {              --一键三星
            normalImage   = "c_77.png",
            text = TR("一键三星"),
            fontSize = 28,
            clickAction = function()
                local isOpen, retInfo = NetworkResData:modulePlayerIsOpen(ModuleSub.ePracticeOneKeyBDD)

                if not isOpen then
                    ui.showFlashView(retInfo.openMessage)
                else
                     --一键三星是否可用
                    if self.mMaxThreeFloor < (self.mFloor + 10) then
                        ui.showFlashView(TR("需要3星通过当前关卡才可使用！"))
                         
                    else
                        self:requestOnekey()
                    end
                end    
            end,
            position = cc.p(750 * Adapter.AutoScaleX, 50 * Adapter.AutoScaleY),
        },
        {
            normalImage   = "c_77.png",
            text = TR("一键通关"),
            fontSize = 28,
            clickAction = function()
                local isOpen, retInfo = NetworkResData:modulePlayerIsOpen(ModuleSub.ePracticeOneKeyBDD)

                if not isOpen then
                    ui.showFlashView(retInfo.openMessage)
                else
                     --一键三星是否可用
                    if self.mMaxThreeFloor < (self.mFloor + 10) then
                        ui.showFlashView(TR("需要3星通过当前关卡才可使用！"))
                         
                    else
                        self:requestOneKeyMax()
                    end
                end    
            end,
            position = cc.p(540 * Adapter.AutoScaleX, 50 * Adapter.AutoScaleY),
        },
        {
            --属性加成
            normalImage   = "c_77.png",
            text = TR("当前加成"),
            fontSize = 28,
            clickAction = function()
                local messageBoxLayer = require("Common.MessageBoxLayer").new({
                    bgImage = "c_43.png",
                    title = TR("属性加成"),
                    closeBtnImage = "c_15.png",
                    middleBtnTitle = TR("确定"),
                    middleBtnCallback = function(target)
                        target:removeFromParent()
                    end,

                    DIYUiCallback = function(target,BgSprite,mBgSize)

                    --当前可用
                        local currentStar = ui.newLabel({
                            text = string.format(TR("{fbfe00}当前可用:%d{c_30.png}"), self.mCanUseStar),
                            size = 22,
                            font = _FONT_DEFAULT,
                            needShadow = true
                        })
                        currentStar:setPosition(cc.p( mBgSize.width * 0.1,mBgSize.height * 0.75))
                        currentStar:setAnchorPoint(cc.p(0,0.5))
                        BgSprite:addChild(currentStar)


                        local tishi = cc.Sprite:create("xzyy_15.png")
                        BgSprite:addChild(tishi)
                        tishi:setPosition(cc.p(mBgSize.width * 0.5, mBgSize.height * 0.67))

                        local kuang = cc.Sprite:create("xzyy_16.jpg")
                        BgSprite:addChild(kuang)
                        kuang:setPosition(cc.p(mBgSize.width * 0.5, mBgSize.height * 0.46))
                        --当前加成信息
                        for i,v in ipairs(self.mHaveBuff) do

                            local name
                            for j,v2 in pairs(FightattrName) do
                                if j == v.FightattrId then
                                    name = v2
                                end
                            end



                            local buff
                            if v.FightattrId % 100 == 3 then
                                buff = ui.newLabel({
                                    text = name..string.format("{06ff00}+%d", v.AddValue),
                                    size = 22,
                                    font = _FONT_PANGWA,
                                    needOutLine = true
                                })
                            else
                                buff = ui.newLabel({
                                    text = name..string.format("{06ff00}+%d%s",math.ceil(v.AddValue / 100),"%"),
                                    size = 22,
                                    font = _FONT_PANGWA,
                                    needOutLine = true
                                })
                            end
                            buff:setPosition(cc.p( i % 2 ~= 0 and mBgSize.width * 0.15 or mBgSize.width * 0.55, mBgSize.height * (0.55 - (math.floor((i-1)/2)) * 0.05)))
                            buff:setAnchorPoint(cc.p(0,0.5))
                            BgSprite:addChild(buff)
                        end

                        if #self.mHaveBuff == 0 then
                            local buff = ui.newLabel({
                                text = TR("{ff7a00}没有任何属性加成"),
                                size = 24,
                                font = _FONT_PANGWA,
                                needOutLine = true
                            })
                            buff:setPosition(cc.p( mBgSize.width * 0.5 , mBgSize.height * 0.45))
                            BgSprite:addChild(buff)
                        end
                    end
                })
                self:addChild(messageBoxLayer,1)
            end,
            position = cc.p(960 * Adapter.AutoScaleX, 50 * Adapter.AutoScaleY),
        }
    }

    table.foreach(self.mButtonInfo, function(i, var)
        local pButton = ui.newButton(var)
        pButton:setScale(Adapter.MinScale)
        self.mBgLayer:addChild(pButton)

        --一键三星是否开启
        if i == 4 then
            self.mThreeButton = pButton
        elseif i == 5 then
            self.mOneKeyMax = pButton
        elseif i == 3 then
            self.mRed = ui.createBubble({
                hintStr = "",
                needFlash = true,
            })
            self.mRed:setVisible(false)
            self.mRed:setPosition(cc.p(pButton:getContentSize().width * 0.8, pButton:getContentSize().height * 0.8))
            pButton:addChild(self.mRed)
        end

    end)

    --战斗力
    self.mFTPText = ui.newLabel({
        text = "",
        size = 24,
        font = _FONT_PANGWA,
    })
    self.mFTPText:setPosition(cc.p( 120, 65))
    self.mFTPText:setAnchorPoint(cc.p(0,0.5))
    FTPSprite:addChild(self.mFTPText)
    --通关条件
    self.mCondition = ui.newLabel({
        text = "",
        size = 24,
        font = _FONT_DEFAULT,
        needShadow = true,
    })
    self.mCondition:setPosition(cc.p( 10, -20))
    self.mCondition:setColor(ColorList.ccOranger)
    self.mCondition:setAnchorPoint(cc.p(0,0.5))
    FTPSprite:addChild(self.mCondition)

    --历史最高星
    self.mHighStar = ui.newLabel({
        text = "{FBFE00}0{c_30.png}",
        size = 24,
        font = _FONT_DEFAULT,
        needShadow = true,
    })
    self.mHighStar:setPosition(cc.p( 400, 65))
    self.mHighStar:setAnchorPoint(cc.p(0,0.5))
    FTPSprite:addChild(self.mHighStar)
    --本次获得星
    self.mCurrentStarLable = ui.newLabel({
        text = "{FBFE00}0{c_30.png}",
        size = 24,
        font = _FONT_DEFAULT,
        needShadow = true,
    })
    self.mCurrentStarLable:setPosition(cc.p( 400, 20))
    self.mCurrentStarLable:setAnchorPoint(cc.p(0,0.5))
    FTPSprite:addChild(self.mCurrentStarLable)


--
--    local buffLayer  = require("NewXZYY.XzyyBuffLayer").new()
--    self:addChild(buffLayer)

end

function XzyyMainScene:onEnterTransitionFinish()
    if not tolua.isnull(self.mBuffLayer) then
        self.mBuffLayer:removeFromParent()
    end

    self:requestInitData()
    self:createEffect()
end

function XzyyMainScene:createEffect()

    --岩浆
    ui.newEffect({
        parent = self.Bgsprite,
        effectName = "map/changjing_yanjiang",
        animation = "yanjiang",
        position = cc.p(self.mBgSize.width * 0.42, self.mBgSize.width * 0.295),
        loop = true,
        endRelease = true,
    })

    --光芒
    local effect =  ui.newEffect({
        parent = self.Bgsprite,
        effectName = "map/changjing_yanjiang",
        animation = "guangmang",
        position = cc.p(self.mBgSize.width * 0.85, self.mBgSize.width * 0.45),
        loop = true,
        endRelease = true,
    })
    effect:setLocalZOrder(1)

    --冒泡
    local posList ={
        cc.p(self.mBgSize.width * 0.3, self.mBgSize.width * 0.5),
        cc.p(self.mBgSize.width * 0.25, self.mBgSize.width * 0.45),
        cc.p(self.mBgSize.width * 0.35, self.mBgSize.width * 0.45),
        cc.p(self.mBgSize.width * 0.45, self.mBgSize.width * 0.45),
        cc.p(self.mBgSize.width * 0.6, self.mBgSize.width * 0.4),
        cc.p(self.mBgSize.width * 0.53, self.mBgSize.width * 0.37),
        cc.p(self.mBgSize.width * 0.53, self.mBgSize.width * 0.42),
        cc.p(self.mBgSize.width * 0.58, self.mBgSize.width * 0.12),
    }

    local actionArray = {}
    table.insert(actionArray, cc.CallFunc:create(function()
        for i = 1 ,3 do
           local index = math.random(1,8)
           self:runAction(cc.Sequence:create({
               cc.DelayTime:create(index * 0.1),
               cc.CallFunc:create(function()
                   local effect =  ui.newEffect({
                       parent = self.Bgsprite,
                       effectName = "map/changjing_yanjiang",
                       animation = "maopao",
                       position = posList[index],
                       loop = false,
                       endRelease = true,
                   })
               end)
           }))
        end
    end))
    table.insert(actionArray, cc.DelayTime:create(2))
    self:runAction(cc.RepeatForever:create(cc.Sequence:create(actionArray)))

end

function XzyyMainScene:refeshData(needAction)
    self.mFTPText:setString(self.mFAP)

    self.mHighStar:setString(string.format("{FBFE00}%d{c_30.png}", self.mMaxStar))
    self.mCurrentStarLable:setString(string.format("{FBFE00}%d{c_30.png}", self.mCurrentStar))


    self.mNode = 0 
    self.mFloor = 0
    for i ,v in ipairs(self.mFloorInfor) do
        if v.StarCount == 0 then
            self.mNode = v.Id
            self.mFloor = math.floor(v.Id / 100 - 10)
            break
        end
    end
    if self.mNode == 0 and self.mFloorInfor and #self.mFloorInfor > 0 then
    self.mNode = self.mFloorInfor[1].Id
    self.mFloor = math.floor(self.mNode / 100 - 10)
    end
    
    local isOpen, retInfo = NetworkResData:modulePlayerIsOpen(ModuleSub.ePracticeOneKeyBDD)

     --一键三星是否可用
    if self.mMaxThreeFloor < (self.mFloor + 10) or not isOpen then 
        self.mThreeButton:loadTextures("c_84.png", "c_84.png")     
    else    
        self.mThreeButton:loadTextures("c_77.png", "c_77.png")
    end

    if self.mMaxThreeFloor < (self.mFloor + 10) or not isOpen then 
        self.mOneKeyMax:loadTextures("c_84.png", "c_84.png")     
    else    
        self.mOneKeyMax:loadTextures("c_77.png", "c_77.png")
    end 

    --重置界面
    if self.mIsReset == true then
        require("Config.VipModel")
        require("Config.BddResetUseRelation")
        self.mShanhu = cc.Sprite:create("xzyy_13.png")
        self.Bgsprite:addChild(self.mShanhu,2)
        self.mShanhu:setPosition(cc.p(self.mBgSize.width * 0.5,self.mBgSize.height * 0.5))

        local guan = (self.mFloor - 1) * 3 + self.mNode % 10 - 1


        local size = self.mShanhu:getContentSize()
        --显示得提示文字
        local tishi =  ui.newLabel({
            text = string.format(TR("{f5c535}恭喜通过%d关！重置后可重新挑战！"), guan),
            size = 22,
            font = _FONT_DEFAULT,
            needShadow = true,
        })
        tishi:setPosition(cc.p(size.width * 0.5, size.height * 0.55))
        self.mShanhu:addChild(tishi)

        local isOpen, retInfo = NetworkResData:modulePlayerIsOpen(ModuleSub.ePracticeOneKeyBDD)

        if retInfo.openLv > NetworkResData:getPlayerInfo(false).Lv then
            --一键三星提示语
            local oneKeyLable = ui.newLabel({
                text = string.format(TR("%d级可开启一键三星！"), retInfo.openLv),
                size = 22,
                font = _FONT_DEFAULT,
                needShadow = true,
            })
            oneKeyLable:setPosition(cc.p(size.width * 0.5, size.height * 0.35))
            self.mShanhu:addChild(oneKeyLable)
        else
            tishi:setPositionY(size.height * 0.5)
        end
        --重置按钮
        local button = ui.newButton({
            text = TR("重置"),
            normalImage   = "c_8.png",
            clickAction = function()
                self:requestReset()
            end,
        })
        button:setPosition(cc.p(size.width * 0.85, size.height * 0.4))
        self.mShanhu:addChild(button)

        if (VipModel.items[NetworkResData:getPlayerInfo(false).Vip].resetBDDNum - self.mResetCount) <= 0 then
            button:setTouchEnabled(false)
            button:loadTextures("c_183.png", "c_183.png")
            tishi:setString(string.format(TR("{f5c535}恭喜通过%d关！今日重置次数已用完！"), guan))
        else
            local huafei =  ui.newLabel({
                text = string.format("{db_1111.png} %d",BddResetUseRelation.items[self.mResetCount + 1].useDiamond),
                size = 22,
                font = _FONT_DEFAULT,
                needShadow = true,
            })
            huafei:setPosition(cc.p(size.width * 0.85, size.height * 0.6))
            self.mShanhu:addChild(huafei)
        end
        return
    end

    --弹出奖励领取界面
    if self.mIsHaveReward == true then
        --宝箱信息
        require("Config.BddRewardStarsRelation")
        local rewardList = {}
        local rewardTable = BddRewardStarsRelation.items
        for i ,v in ipairs(rewardTable) do
            if v.floorModelID == (self.mFloor + 10 - 1) then
                table.insert(rewardList, v)
            end
        end
        local tempReward = {}
        for i,v in pairs(rewardList) do
            if ((self.mLastFloorStar - v.stars) < 3) and ((self.mLastFloorStar - v.stars) >= 0) then
                tempReward = v
            end
        end

        local messageBoxLayer = require("Common.MessageBoxLayer").new({
            bgImage = "c_43.png",
            title = TR("关卡宝箱"),
            closeBtnImage = "",
            middleBtnTitle = TR("领取"),
            middleBtnCallback = function(target)
                LoadingWait:begin(target)
                HttpRequest("BddInfo","RewardBox", {self.mFloor + 10 - 1,tempReward.stars }, function(event)
                    LoadingWait:ends()
                    if event and event.Status == 0 then
                        --请求BUff信息
                        if self.mIsNeedBuff == true then
                            self:requestSelectBuffList()
                        end
                        target:removeFromParent()
                    end

                end)
            end,

            DIYUiCallback = function(target,BgSprite,mBgSize)
                local shanhu = cc.Sprite:create("xzyy_17.png")
                BgSprite:addChild(shanhu)
                shanhu:setPosition(cc.p(mBgSize.width * 0.26, mBgSize.height * 0.67))

                local kuang = cc.Sprite:create("xzyy_16.jpg")
                BgSprite:addChild(kuang)
                kuang:setPosition(cc.p(mBgSize.width * 0.5, mBgSize.height * 0.46))

                --提示语
                local tishi =  ui.newLabel({
                    text = string.format(TR("{fbfe00}恭喜通关本次获得%d星\n获得以下奖励:"), self.mLastFloorStar),
                    size = 23,
                    font = _FONT_PANGWA,
                    needOutLine = true,
                    align = ui.TEXT_ALIGN_LEFT,
                    valign = ui.TEXT_ALIGN_LEFT,
                    dimensions = cc.size(300,30),
                })
                tishi:setPosition(cc.p(mBgSize.width * 0.4, mBgSize.height * 0.65))
                tishi:setAnchorPoint(cc.p(0,0))
                BgSprite:addChild(tishi)


                --listiew
                local tempListView = ccui.ListView:create()
                tempListView:setContentSize(cc.size(mBgSize.width * 0.9, 180))
                tempListView:setPosition(cc.p(mBgSize.width * 0.15, mBgSize.height * 0.32))
                tempListView:setDirection(ccui.ScrollViewDir.horizontal)
                tempListView:setTouchEnabled(true)
                tempListView:setBounceEnabled(true)
                BgSprite:addChild(tempListView)

                local cardInfor = splitStrBySep(tempReward.reward,"||")
                local goodsInfor = {}
                for j,v in pairs(cardInfor) do
                    local temp = splitStrBySep(v,",")
                    table.insert(goodsInfor,temp)
                end
                for index, item in ipairs(goodsInfor) do

                    local cellSize = cc.size(120, 180)
                    local cell = ccui.Layout:create()
                    cell:setContentSize(cellSize)

                    local tempCard = createCardNode({resourceTypeSub = tonumber(item[1]), modelId = tonumber(item[2]),num = tonumber(item[3]),cardShowAttrs = { CardShowAttr.eBorder, CardShowAttr.eNum, CardShowAttr.eName},isTouch = true})
                    local tempSize = tempCard:getContentSize()
                    tempCard:setPosition(cc.p(tempSize.width / 2, 90))
                    cell:addChild(tempCard)
                    tempListView:pushBackCustomItem(cell)
                end

                if #goodsInfor < 4 then
                    tempListView:setBounceEnabled(false)
                end

            end
        })
        self:addChild(messageBoxLayer,1)
        return
    end
    --是否需要选择BUFF加成
    if self.mIsHaveReward == false and self.mIsNeedBuff == true then
        self:requestSelectBuffList()
        return
    end


    local currentNodeTable = BddNodeModel.items[self.mNode]
    self.mCondition:setString(BddClearanceModel.items[currentNodeTable.clearanceID].description)
    self:createBoss(needAction)


end

--[[
--needAction:执行动作
-- ]]
function XzyyMainScene:createBoss(needAction)
    if self.mBossNode then
        self.mBossNode:removeAllChildren()
    else
        self.mBossNode = cc.Node:create()
        self.Bgsprite:addChild(self.mBossNode,2)
    end

    local nodeTable = BddNodeModel.items

    local position = {
        cc.p(self.mBgSize.width * 0.5 - 360, self.mBgSize.height * 0.5 - 220),
        cc.p(self.mBgSize.width * 0.5 - 30, self.mBgSize.height * 0.5 - 150),
        cc.p(self.mBgSize.width * 0.5 + 260, self.mBgSize.height * 0.5 - 70),
    }

    local func = function()
        for i = 1, #self.mFloorInfor do
            local guan =  ui.newLabel({
                text = string.format(TR("第%d关"), (i + (self.mFloor - 1) * 3)),
                size = 24,
                font = _FONT_PANGWA,
                needOutLine = true,
            })
            guan:setPosition(cc.p(position[i].x,position[i].y + 260))
            guan:setColor(ColorList.ccGold)
            self.mBossNode:addChild(guan,3)

            --BOss名字
            local name =  ui.newLabel({
                text = nodeTable[self.mFloorInfor[i].Id].name,
                size = 24,
                font = _FONT_PANGWA,
                needOutLine = true,
            })
            name:setPosition(cc.p(position[i].x,position[i].y + 230))
            self.mBossNode:addChild(name,3)

            if self.mFloorInfor[i].StarCount ~= 0 then
                --墓碑动作
                if self.mIsNeedAction == true and self.mFloorInfor[i].Id == self.mNode - 1 then

                    --武将
                    local figurendoe = cc.Node:create()
                    self.mBossNode:addChild(figurendoe,2)

                    figurendoe.figure = figure.createFigure({
                        heroModelID = tonumber(nodeTable[self.mFloorInfor[i].Id].pic),
                        parent =  figurendoe,
                        position = cc.p(0, 0),
                        scale = 0.6,
                    })
                    figurendoe:setPosition(position[i])

                    SkeletonAnimation.action({skeleton = figurendoe.figure , action = "die" , loop = false ,
                        completeListener = function(p)
                            figurendoe.figure:runAction(cc.Sequence:create({
                                cc.FadeOut:create(1),
                                cc.CallFunc:create(function()
                                    figurendoe.figure:setVisible(false)
                                end),
                                cc.CallFunc:create(function()
                                    local mubei = cc.Sprite:create("xzyy_14.png")
                                    self.mBossNode:addChild(mubei,1)
                                    mubei:setPosition(cc.p(position[i].x,position[i].y + 30))
                                    local func
                                    func = function(j)
                                        ui.newEffect({
                                            parent = mubei,
                                            effectName = "effect_ui_zhaohuanduiwu_lanlvjiang",
                                            animation = "dianxing",
                                            position = cc.p(70 - math.ceil((self.mFloorInfor[i].StarCount or 1) - 1) * 17 + (j - 1) * 35, 0),
                                            loop = false,
                                            endRelease = false,
                                            scale = 0.7,
                                            startListener = function()

                                                if j+1 <= self.mFloorInfor[i].StarCount then
                                                    local actionArray = {}
                                                    table.insert(actionArray, cc.DelayTime:create(0.4))
                                                    table.insert(actionArray,cc.CallFunc:create(function()
                                                        func(j+1)
                                                    end))
                                                    mubei:runAction(cc.Sequence:create(actionArray))
                                                end
                                            end,
                                            completeListener = function()
                                            end
                                        })
                                    end

                                    func(1)
                                end)
                            }))
                        end,
                    })
                else
                    local mubei = cc.Sprite:create("xzyy_14.png")
                    self.mBossNode:addChild(mubei,1)
                    mubei:setPosition(cc.p(position[i].x,position[i].y + 30))

                    for j = 1, self.mFloorInfor[i].StarCount do
                        local star = cc.Sprite:create("c_30.png")
                        mubei:addChild(star)
                        star:setScale(0.7)
                        star:setPosition(cc.p(70 - math.ceil((self.mFloorInfor[i].StarCount or 1) - 1) * 17 + (j - 1) * 35, 0))
                    end
                end

            else
                --武将
                local figurendoe = cc.Node:create()
                self.mBossNode:addChild(figurendoe,2)

                figurendoe.figure = figure.createFigure({
                    heroModelID = tonumber(nodeTable[self.mFloorInfor[i].Id].pic),
                    parent =  figurendoe,
                    position = cc.p(0, 0),
                    scale = 0.6,
                    static = self.mFloorInfor[i].Id  ~= self.mNode,
                    buttonAction = function()
                        if  self.mFloorInfor[i].Id  ~= self.mNode then
                            return
                        end
                        local rewardLayer = require("NewXZYY.XzyyPrepareFightLayer").new(self.mFloorInfor[i].Id, self.mFloorInfor[i].Passed)
                        self:addChild(rewardLayer)
                    end
                })
                figurendoe:setPosition(position[i])

                if self.mFloorInfor[i].Id  == self.mNode then
                    --正在战斗的特效
                    ui.newEffect({
                        parent = figurendoe,
                        effectName = "effect_ui_zhanyijiaochadao",
                        position = cc.p(0, 300),
                        loop = true,
                        endRelease = true,
                    })

                    --创建文字框
                    local kuang = cc.Sprite:create("xzyy_8.png")
                    figurendoe:addChild(kuang)
                    kuang:setPosition(cc.p(-120, 220))

                    local speak  = ui.newLabel({
                        text = "{000000}"..nodeTable[self.mNode].NPCWords,
                        size = 15,
                        font = _FONT_DEFAULT,
                        align = ui.TEXT_ALIGN_CENTER,
                        valign = ui.TEXT_VALIGN_CENTER,
                        dimensions = cc.size(130, 60)
                    })
                    kuang:addChild(speak)
                    speak:setPosition(cc.p(kuang:getContentSize().width * 0.5, kuang:getContentSize().height * 0.4))
                end
            end
        end
    end

    if needAction then
        local actionArray = {}
        table.insert(actionArray,cc.CallFunc:create(function()
            for i = 1,3 do
                --出现
                local effect = ui.newEffect({
                    parent = self.Bgsprite,
                    effectName = "effect_tongyi_zhandouchuxian",
                    position = position[i],
                    loop = false,
                    endRelease = true,
                    startListener = function()
                        if i == 1 then
                            local actionArray = {}
                            table.insert(actionArray, cc.DelayTime:create(0.2))
                            table.insert(actionArray,cc.CallFunc:create(function()
                                func()
                            end))
                            self:runAction(cc.Sequence:create(actionArray))
                        end
                    end,
                    completeListener = function()
                    end
                })
                effect:setLocalZOrder(2)
            end
        end))

        self:runAction(cc.Sequence:create(actionArray))
    else
        func()
    end


end

--[[
--获取基础数据
-- ]]
function XzyyMainScene:requestInitData()
    LoadingWait:begin(self)
    HttpRequest("BddInfo","Info", {1,1,1,1}, handler(self, self.responseInitData))
end

function XzyyMainScene:responseInitData(event)
    LoadingWait:ends()
    if event and event.Status == 0 then
        --当前星星
        self.mCurrentStar = event.Value.Info.StarCount
        --历史最高星星
        self.mMaxStar = event.Value.Info.MaxStarCount
        --战斗力
        self.mFAP = event.Value.Info.FAP
        --最高三星层数
        self.mMaxThreeFloor = event.Value.Info.MaxThreeFloor
        --层信息
        self.mFloorInfor = event.Value.NodeInfo
        --剩余重置次数
        self.mResetCount = event.Value.Info.ResetCount
        --是否需要重置
        self.mIsReset = event.Value.Info.NeedReset
        --是否有奖励
        self.mIsHaveReward = event.Value.Info.NeedDrawReward
        --是否需要选择BUFF加成
        self.mIsNeedBuff = event.Value.Info.NeedSelectBuff
        --上一层获得的星数
        self.mLastFloorStar = event.Value.Info.BeforeFloorStarCount

        self.mCanUseStar = event.Value.Info.CanUseStarCount

        --拥有的BUff信息
        self.mHaveBuff = event.Value.BuffInfo

        --战功
        self.mFeats = event.Value.Info.Feats

        self.mShopInfor = event.Value.BuyShopInfo

        self:refreshRed()

        self:refeshData()
        if self.mIsShowLimitStore then
            local delay = cc.DelayTime:create(0.5)
            local sequence = cc.Sequence:create(delay, cc.CallFunc:create(
                function()
                    self.mIsShowLimitStore = nil
                    self:addChild(require("Store.LimitStoreHintLayer").new(),1000)
                end
            ))
            self:runAction(sequence)
        end

    end

end

--[[
--一键三星
-- ]]
function XzyyMainScene:requestOnekey()
    LoadingWait:begin(self)
    HttpRequest("BddInfo","OneKeyThreeStar", {}, handler(self, self.responseOneKey))
end
function XzyyMainScene:responseOneKey(event)
    LoadingWait:ends()
    if event and event.Status == 0 then
        --当前星星
        self.mCurrentStar = event.Value.Info.StarCount
        --历史最高星星
        self.mMaxStar = event.Value.Info.MaxStarCount
        --战斗力
        self.mFAP = event.Value.Info.FAP
        --最高三星层数
        self.mMaxThreeFloor = event.Value.Info.MaxThreeFloor
        --层信息
        self.mFloorInfor = event.Value.NodeInfo
        --剩余重置次数
        self.mResetCount = event.Value.Info.ResetCount
        --是否需要重置
        self.mIsReset = event.Value.Info.NeedReset
        --是否有奖励
        self.mIsHaveReward = event.Value.Info.NeedDrawReward
        --是否需要选择BUFF加成
        self.mIsNeedBuff = event.Value.Info.NeedSelectBuff
        --上一层获得的星数
        self.mLastFloorStar = event.Value.Info.BeforeFloorStarCount

        --战功
        self.mFeats = event.Value.Info.Feats

        self.mCanUseStar = event.Value.Info.CanUseStarCount


        local tempLayer = require("NewXZYY.XzyyOneKeyLayer").new({
            baseGetGameResourceList = event.Value.BaseGetGameResourceList, 
            boxGetGameResourceList  = event.Value.BoxGetGameResourceList, 
            callBack                = handler(self,self.refeshData),
            currentFloor            = self.mFloor,
            type                    = 1,
        })
        cc.Director:getInstance():getRunningScene():addChild(tempLayer)
    end
end


--[[
--重置
-- ]]
function XzyyMainScene:requestReset()
    LoadingWait:begin(self)
    HttpRequest("BddInfo","Reset", {}, handler(self, self.responseReset))
end

function XzyyMainScene:responseReset(event)
    LoadingWait:ends()
    if event and event.Status == 0 then
        --当前星星
        self.mCurrentStar = event.Value.Info.StarCount
        --历史最高星星
        self.mMaxStar = event.Value.Info.MaxStarCount
        --战斗力
        self.mFAP = event.Value.Info.FAP
        --最高三星层数
        self.mMaxThreeFloor = event.Value.Info.MaxThreeFloor
        --层信息
        self.mFloorInfor = event.Value.NodeInfo
        --剩余重置次数
        self.mResetCount = event.Value.Info.ResetCount
        --是否需要重置
        self.mIsReset = event.Value.Info.NeedReset
        --是否有奖励
        self.mIsHaveReward = event.Value.Info.NeedDrawReward
        --是否需要选择BUFF加成
        self.mIsNeedBuff = event.Value.Info.NeedSelectBuff
        --上一层获得的星数
        self.mLastFloorStar = event.Value.Info.BeforeFloorStarCount

        self.mCanUseStar = event.Value.Info.CanUseStarCount

        --战功
        self.mFeats = event.Value.Info.Feats

        --拥有的BUff信息
        self.mHaveBuff = event.Value.BuffInfo

        if self.mShanhu then
            self.mShanhu:removeFromParent()
            self.mShanhu = nil
        end

        self:refeshData(true)

    end
end

--排行榜
function XzyyMainScene:requestRank()

    LoadingWait:begin(self)
    HttpRequest("BddInfo","Ranking", {}, handler(self, self.responseRank))
end

function XzyyMainScene:responseRank(event)

    LoadingWait:ends()
    if event and event.Status == 0 then
        local rankLayer = require("NewXZYY.XzyyRankLayer").new(event.Value, self.mCurrentStar)
        self:addChild(rankLayer)
    end
end

--请求需要选择得BUff
function XzyyMainScene:requestSelectBuffList()
    LoadingWait:begin(self)
    HttpRequest("BddInfo","GetBuffs", {}, handler(self, self.reponseSelectBuffList))
end

function XzyyMainScene:reponseSelectBuffList(event)
    LoadingWait:ends()
    if event and event.Status == 0 then
        self.mBuffLayer = require("NewXZYY.XzyyBuffLayer").new(self.mCanUseStar, event.Value,self.mHaveBuff)
        self:addChild(self.mBuffLayer)
    end
end

-- 一键最大
function XzyyMainScene:requestOneKeyMax( ... )
    LoadingWait:begin(self)
    HttpRequest("BddInfo","OneKeyMax", {}, function ( response )
        LoadingWait:ends()
        if response and response.Status == 0 then
            --当前星星
            self.mCurrentStar = response.Value.Info.StarCount
            --历史最高星星
            self.mMaxStar = response.Value.Info.MaxStarCount
            --战斗力
            self.mFAP = response.Value.Info.FAP
            --最高三星层数
            self.mMaxThreeFloor = response.Value.Info.MaxThreeFloor
            --层信息
            self.mFloorInfor = response.Value.NodeInfo
            --剩余重置次数
            self.mResetCount = response.Value.Info.ResetCount
            --是否需要重置
            self.mIsReset = response.Value.Info.NeedReset
            --是否有奖励
            self.mIsHaveReward = response.Value.Info.NeedDrawReward
            --是否需要选择BUFF加成
            self.mIsNeedBuff = response.Value.Info.NeedSelectBuff
            --上一层获得的星数
            self.mLastFloorStar = response.Value.Info.BeforeFloorStarCount
            
            -- buff 信息
            self.mHaveBuff = response.Value.BuffInfo

            --战功
            self.mFeats = response.Value.Info.Feats
    
            self.mCanUseStar = response.Value.Info.CanUseStarCount

            local tempLayer = require("NewXZYY.XzyyOneKeyLayer").new({
                baseGetGameResourceList = response.Value.BaseGetGameResourceList, 
                boxGetGameResourceList  = response.Value.BoxGetGameResourceList, 
                callBack                = handler(self, self.refeshData),
                currentFloor            = self.mFloor,
                type                    = 2,
            })
            cc.Director:getInstance():getRunningScene():addChild(tempLayer)
        end
    end)
end

--修改当前拥有的BUFF,战斗力,当前可用星数(当选择完buff加成之后调用)

function XzyyMainScene:alterBuffInfor(buffInfor,FAP,canUseStar,nodeInfo)
    self.mHaveBuff = {}
    self.mHaveBuff = buffInfor
    self.mFAP = FAP
    self.mFTPText:setString(self.mFAP)
    self.mIsHaveReward = false
    self.mIsNeedBuff = false
    self.mCanUseStar = canUseStar
    if nodeInfo and #nodeInfo > 0 then
    self.mFloorInfor = nodeInfo
    end
    self:refeshData(true)
end

function XzyyMainScene:refreshRed(isTempRed,feats,shopInfor)

    if shopInfor then
        self.mShopInfor = shopInfor
    end

    if feats then
        self.mFeats = feats
    end
    if isTempRed and isTempRed == 1 then
        self.mRed:setVisible(true)
        return
    elseif isTempRed and isTempRed == 0 then
        self.mRed:setVisible(false)
        return
    end

    for i,v in pairs(BddWraithShopRelation.items) do
        if v.tabOrder == 3 then
            if v.needNum <= self.mFeats and v.needStarNum <= self.mCurrentStar then
                local isFull = false

                for j,v2 in pairs(self.mShopInfor) do
                    if v.ID == v2.ShopId then
                        if v.perMaxNum ~=0 and v2.TodayBuyCount >= v.perMaxNum then
                            isFull = true
                            break
                        end

                        if v.totalMaxNum ~=0 and v2.TotalBuyCount >= v.totalMaxNum then
                            isFull = true
                            break
                        end
                    end
                end

                if isFull == false then
                    self.mIsRed = true
                    break
                end
            end
        end
    end

    if self.mIsRed == true then
        self.mRed:setVisible(true)
    else
        self.mRed:setVisible(false)
    end
end

return XzyyMainScene
