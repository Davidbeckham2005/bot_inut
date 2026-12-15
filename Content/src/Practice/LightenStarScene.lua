--[[
    文件名：LightenStarScene
    描述：点星界面
    创建人：xiaoxiang
    创建时间：2014.9.16
-- ]]

require("Config.AttrtreeModel")
require("Config.HeroModel")
--require("Config.AttrtreeMateslotRelation")
require("Config.AttrtreeHeromodelRelation")
require("Config.HeroModel")
require("Config.QualityModel")

require("Config.AttrtreeSlotRelation")


--本地保存的玩家布阵信息
local formationInfo = {
}
--本地保存的玩家当前已经点过星的信息
local LightenStarInfo = {
}
--本地保存玩家一键点星前一个星的信息
local LightenStarInfoLast = {
}

--本地记录玩家当前需要点星的信息
local targetStarInfo = {
}

--保存6个slot面板的信息,从一号位到6号位
local slotPanel = {
}
--固定为界面上的6个移动对象
local curveNodeVec = {
}

--本地保存6个slot标示面板的位置,从当前位置顺时针
local slotPosVec = {

}

--用于运动的动画的控制点
local controlPoint = {

}

--保存玩家的属性，在升级为紫色的时候能能用到
local playerHeroInfo

--显示的当前slot的英雄动画
local heroAniNode

--玩家当前的战役星数量
local battleStarCount

local LightenStarScene = class("LightenStarScene",function()
    return ui.newScene("LightenStarScene")
end)

--能进行曲线运动的对象
local CurveTrackNode = {}
--创建一个新的实例,二次
function CurveTrackNode:create(...)
    local instance = cc.Node:create()
    for k,v in pairs(self) do
        instance[k] = v
    end
    return instance
end
function CurveTrackNode:onUpdate(p1,p2,p3,duration,dt)
    self.t = self.t + dt / duration
    --时间曲线
    local t = math.sqrt(self.t)
    local x = (1 - t) * (1 - t) * p1.x + 2 * t * (1 - t) * p2.x + t * t * p3.x
    local y = (1 - t) * (1 - t) * p1.y + 2 * t * (1 - t) * p2.y + t * t * p3.y
    self:setPosition(x,y)
    if t >= 1 then
        self:unscheduleUpdate()
        self:setPosition(p3)
    end
end
function CurveTrackNode:play(p1,p2,p3,duration)
    if self.t and self.t <= 1 then
        return false
    end
    self:setPosition(p1)
    self.t = 0
    self:scheduleUpdateWithPriorityLua(function(...)
        self:onUpdate(p1,p2,p3,duration,...)
    end,0)
    return true
end

--计算一下6个slot的位置坐标数据
local function calculatePos(centre,radius)
    --微调 不规整圆形
    slotPosVec[1] = cc.p(centre.x,centre.y - radius + 50)
    slotPosVec[4] = cc.p(centre.x,centre.y + radius - 35)
    local dis = math.sin(45) * radius
    slotPosVec[2] = cc.p(centre.x - dis,centre.y - dis * 0.5)
    slotPosVec[3] = cc.p(centre.x - dis,centre.y + dis * 0.5)
    slotPosVec[5] = cc.p(centre.x + dis,centre.y + dis * 0.5)
    slotPosVec[6] = cc.p(centre.x + dis,centre.y - dis * 0.5)
    --同时指定一下控制点的位置
    radius = radius * 0.7
    controlPoint[1] = cc.p(centre.x - radius,centre.y - radius)
    controlPoint[2] = cc.p(centre.x - radius * 1.4,centre.y)
    controlPoint[3] = cc.p(centre.x - radius * 1.1,centre.y + radius * 1.1)
    controlPoint[4] = cc.p(centre.x + radius * 1.1,centre.y + radius * 1.1)
    controlPoint[5] = cc.p(centre.x + radius * 1.4,centre.y)
    controlPoint[6] = cc.p(centre.x + radius,centre.y - radius)
end

--构造函数
function LightenStarScene:ctor(isPushScene, battleScene)
    --创建背景
    self.mIsPushScene = isPushScene
    self.mBattleScene = battleScene
    local bgLayer = require("Common.CommonBgLayer").new({
        bgSprite = "blwd_12.jpg",
        closeBtnImage = "c_15.png",
        useBgAsParent = true,
        needDealMargin = false,
        returnAction = function()
            --关闭按钮执行不同的操作
            if isPushScene then
                cc.Director:getInstance():popScene()
                return
            end
            game.replaceRootScene(require("Home.HomeScene").new(), "CCtransitionCrossFade", 0.3)
        end
    })
    self:addChild(bgLayer)
    --创建一个win大小的Layer
    local winLayer = cc.Layer:create()
    winLayer:setContentSize(cc.Director:getInstance():getWinSize())
    self:addChild(winLayer)
    --找到背景的宽高
    local layerW,layerH = cc.Director:getInstance():getWinSize().width,cc.Director:getInstance():getWinSize().height
    --找到背景图的宽和高
    local spriteW,spriteH = bgLayer.mBgSprite:getContentSize().width,bgLayer.mBgSprite:getContentSize().height


    --载入slot背景面板
    local slotBg = cc.Sprite:create("blwd_1.png")
    slotBg:setPosition(spriteW * 0.64,spriteH * 0.42)
    bgLayer.mBgSprite:addChild(slotBg)

    --载入slot面板上面的装饰图
    local modifySprite = cc.Sprite:create("blwd_2.png")
    modifySprite:setPosition(spriteW * 0.64,spriteW * 0.27)
    modifySprite:setLocalZOrder(10)
    bgLayer.mBgSprite:addChild(modifySprite)

    --创建悟道按钮
    self.mRealizeButton = ui.newButton({
        normalImage = "blwd_13.png",
        text = TR("悟道"),
        color = ColorList.ccWhite,
        outlineColor = ColorList.ccOutline,
        position = cc.p(300,80),
        fontSize = 44,
        needOutLine = true,
        clickAudio = "sound_bailingwudao.mp3",
        clickAction = function(parameters)

            --- 新手引导逻辑
            local otherGuideId = GuideMng:getOtherGuideId()
            if otherGuideId then
                local eventId = GuideMng:getGuideEventID(otherGuideId)  -- 需要进行的非主引导
                if eventId == 2243 then-- 箭头指向“悟道”按钮
                    self:nextStep(eventId, otherGuideId)
                end
            end
            --- 新手引导逻辑结束

            self:lightStar(self.mRealizeButton,"LightenStar")


           --self:levelUp()
        end,
    })
    self.mRealizeButton:setLocalZOrder(10)
    self.mRealizeButton:setPosition(spriteW * 0.64,spriteH * 0.20)
    bgLayer.mBgSprite:addChild(self.mRealizeButton)


    --创建一键悟道按钮
    self.mRealizeOneKeyButton = ui.newButton({
        normalImage = "blwd_15.png",
        clickAudio = "sound_bailingwudao.mp3",
        clickAction = function(parameters)
            --判定模块是否开放
            local isOpen, retInfo = NetworkResData:modulePlayerIsOpen(ModuleSub.eOneKeyPracticeLightenStar)
            if not isOpen then
                ui.showFlashView({parent = nil, text = retInfo.openMessage,})
                return
            end
            --进行一键悟道
            self:lightStar(self.mRealizeOneKeyButton,"LightenStarForOneKey")
        end,
    })
    self.mRealizeOneKeyButton:setLocalZOrder(10)
    self.mRealizeOneKeyButton:setPosition(spriteW * 0.88,spriteH * 0.32)
    bgLayer.mBgSprite:addChild(self.mRealizeOneKeyButton)



    --创建玩家slot英雄动画的显示节点
    heroAniNode = cc.Node:create()
    bgLayer.mBgSprite:addChild(heroAniNode)
    heroAniNode:setPosition(spriteW * 0.64,spriteH * 0.4)

    self.winLayer = {}
    self.winLayer.addChild = function(instance,target)
        -- body
        winLayer:addChild(target)
        local scaleX = cc.Director:getInstance():getWinSizeInPixels().width /  CONFIG_SCREEN_WIDTH
        local scaleY = cc.Director:getInstance():getWinSizeInPixels().height /  CONFIG_SCREEN_HEIGHT
        target:setScale(scaleX < scaleY and scaleX or scaleY)
    end
    self.bgSprite = bgLayer.mBgSprite


    --获得布阵信息和点星的信息
    self:requestServer("GetFormation",function(response)
        if response.Value and response.Status == 0 then
            --获取服务器玩家需要点的星的信息来设置界面
            self:requestServer("GetLightenStarInfo",handler(self,self.arrangeSlotPanel))
        end
    end)


    -- 执行该页面当前的新手引导
    self:executeGuide()
end

--主角升级特效up
function LightenStarScene:levelUp(callBack)
    --播放主角升级的特效

    local function effctFunc(pos,call)
        -- body
        local effect = ui.newEffect({
            parent = self.bgSprite,
            effectName = "effect_bailingwudao_quan",
            position = pos,
            loop = false,
            endRelease = true,
            endListener = function( ... )
                if call then
                    call()
                end
            end
        })

        --音效
        playEffect("sound_bailingwudao2.mp3")
    end

    for k,v in pairs(slotPosVec) do
        local a1 = cc.DelayTime:create(k * 0.2)
        local a2 = cc.CallFunc:create(function( ... )
            -- body
            local function ani( ... )
                --最后一个动画弹出主角升级面板特效

                    local layer = cc.LayerColor:create(cc.c4b(0,0,0,180))
                    layer:setContentSize(cc.Director:getInstance():getWinSizeInPixels())
                    layer:setTouchEnabled(true)
                    layer:registerScriptTouchHandler(function( ... )
                        return true
                    end)

                    local scaleX = cc.Director:getInstance():getWinSizeInPixels().width /  CONFIG_SCREEN_WIDTH
                    local scaleY = cc.Director:getInstance():getWinSizeInPixels().height /  CONFIG_SCREEN_HEIGHT
                    local mixScale = scaleX < scaleY and scaleX or scaleY


                    --有一个背景图
                    local bgSprite = cc.Sprite:create("rw_7.png")
                    bgSprite:setPosition(display.cx,display.cy)
                    bgSprite:setScale(mixScale)
                    local bgW,bgH = bgSprite:getContentSize().width,bgSprite:getContentSize().height
                    layer:addChild(bgSprite)
                    self:addChild(layer)

                    local effect = ui.newEffect({
                            parent = bgSprite,
                            effectName = "effect_ui_renwutupo_beijingguang",
                            position = cc.p(bgW * 0.5,bgH * 0.6),
                            loop = true,
                            endRelease = true,
                            animation = "guang",
                            endListener = function( ... )

                            end
                        })

                    local function createInfo( ... )

                        --创建主角动画
                        local tempFormationInfo = NetworkResData:getFormationInfo()
                        local heroInfo = tempFormationInfo.SlotInfos[1]
                        --如果该slot存在英雄
                        if heroInfo and IdIsValid(heroInfo.HeroId) then
                            local heroAni = figure.createFigure({
                                    heroModelID = heroInfo.HeroModelId,
                                    parent = bgSprite,
                                    scale = 0.7,
                                })
                            heroAni:setPosition(bgW * 0.5,bgH * 0.5)


                        end

                        --需要显示从xx色提升为xx色
                        local heroInfo = tempFormationInfo.SlotInfos[1]
                        local starLV = QualityModel.items[HeroModel.items[heroInfo.HeroModelId].quality].starLV

                        local starLVTip = {}
                        starLVTip[1] = ColorList.white .. TR("白色")
                        starLVTip[2] = ColorList.green .. TR("绿色")
                        starLVTip[3] = ColorList.blue .. TR("蓝色")
                        starLVTip[4] = ColorList.purple .. TR("紫色")
                        starLVTip[5] = ColorList.oranger .. TR("橙色")
                        starLVTip[6] = ColorList.oranger .. TR("橙色")

                        local text = TR("品质从") .. starLVTip[starLV - 1] .. ColorList.green .. TR("提升为") .. starLVTip[starLV]
                        if self.starLVBefore == starLV then
                            --显示资质提升到多少
                            text = TR("资质提升为") .. GetColorByQuality(HeroModel.items[heroInfo.HeroModelId].quality,2) .. HeroModel.items[heroInfo.HeroModelId].quality
                        end

                        --创建升紫成功字符
                        local tipLabel = ui.newLabel({
                                text = text,
                                font = _FONT_BUTTON,
                                color = ColorList.ccGreen,
                                needOutLine = true,
                                size = 40,
                            })
                        tipLabel:setPosition(bgW * 0.5,bgH * 0.5 - 70)
                        bgSprite:addChild(tipLabel)

                        --创建一条属性变化信息
                        local function createAttribute( a,b,c,pos )
                            local label = ui.newLabel({
                                    text = a .. "{f5c535,UTMCAFETA.ttf}" .. b .. "   {c_32.png}",
                                    font = _FONT_BUTTON,
                                    size = 26,
                                    needOutLine = true,
                                })
                            local label1 = ui.newLabel({
                                    text = "   {06ff00,UTMCAFETA.ttf}" .. c .. "   {c_91.png}",
                                    font = _FONT_BUTTON,
                                    size = 26,
                                    needOutLine = true,
                                })
                            label:setAnchorPoint(cc.p(1,0.5))
                            label1:setAnchorPoint(cc.p(0,0.5))
                            label:setPosition(pos)
                            label1:setPosition(pos)
                            bgSprite:addChild(label)
                            bgSprite:addChild(label1)
                        end

                        --需要找出玩家升级钱的资质HeroModelId


                        --[[createAttribute(TR("资质: "),HeroModel.items[playerHeroInfo.HeroModelId].quality,
                            HeroModel.items[heroInfo.HeroModelId].quality,cc.p(bgW * 0.5 + 27,bgH * 0.5 - 100))
                        createAttribute(TR("生命: "),playerHeroInfo.Property.HP,heroInfo.Property.HP,cc.p(bgW * 0.5 + 27,bgH * 0.5 - 150))
                        createAttribute(TR("攻击: "),playerHeroInfo.Property.AP,heroInfo.Property.AP,cc.p(bgW * 0.5 + 27,bgH * 0.5 - 200))
                        createAttribute(TR("防御: "),playerHeroInfo.Property.DEF,heroInfo.Property.DEF,cc.p(bgW * 0.5 + 27,bgH * 0.5 - 250))
                        ]]

                        --只显示战斗力
                        createAttribute(TR("战斗力: "),playerHeroInfo.Property.FAP,heroInfo.Property.FAP,cc.p(bgW * 0.5 + 27,bgH * 0.5 - 150))


                        layer:registerScriptTouchHandler(function( event )
                            if event == "ended" then
                                layer:removeFromParent()
                            end
                            return true
                        end)
                        if callBack then
                            callBack()
                        end
                    end


                      local effect = ui.newEffect({
                            parent = bgSprite,
                            effectName = "effect_ui_renwutupo",
                            position = cc.p(bgW * 0.5,bgH * 0.2),
                            loop = false,
                            endRelease = true,
                            animation = "bao",
                            endListener = function( ... )
                               createInfo()
                            end
                        })

            end

            effctFunc(v,k == #slotPosVec and ani or nil)
        end)
        self:runAction(cc.Sequence:create(a1,a2))
    end

end

--更新属性面板
function LightenStarScene:updataAttributePanel()


    if not self.attributePanel then
        self.attributePanel = cc.Sprite:create("blwd_4.png")
        local w,h = self.bgSprite:getContentSize().width,self.bgSprite:getContentSize().height
        self.attributePanel:setPosition(w * 0.2,h * 0.57)
        self.bgSprite:addChild(self.attributePanel)

        --6个显示界面用listView
        local listView = ccui.ListView:create()
        local w,h = self.attributePanel:getContentSize().width * 0.86,self.attributePanel:getContentSize().height * 0.67
        listView:setContentSize(cc.size(w,h))
        listView:setPosition(self.attributePanel:getContentSize().width * 0.07,self.attributePanel:getContentSize().height * 0.18)

        --创建属性面板更新数组用于更新界面
        self.attributePanelUpdatFuncVec = {}

        --需要创建的page总页数
        for i = 1,1 do
            local widget = ccui.Widget:create()
            widget:setContentSize(cc.size(w,h))
            listView:pushBackCustomItem(widget)

            --获得当前slot的属性加成
            --local a,d,l = self:getSlotAttribute(i)
            --获得玩家当前的属性加成
            local a,d,l = LightenStarInfo.curAPADDTotal,LightenStarInfo.curDEFADDTotal,LightenStarInfo.curHPADDTotal

            --属性加成tip
            local tip = ui.newLabel({
                text = TR("主角属性加成:"),--TR(i .. "号位属性加成:"),
                font = _FONT_LiSHU,
                size = 26,
                color = ColorList.ccWhite,
                outlineColor = ColorList.ccOutline,
                outlineSize = 2,
                --needShadow  = true,
                needOutLine = true,
            })
            tip:setPosition(w * 0.5,h * 0.9)
            widget:addChild(tip)


            local function createAttribute(image,title,value,n)
                local node = cc.Node:create()
                local title = ui.newLabel({
                    text = "{" .. image .. "}" .. title,
                    font = _FONT_BUTTON,
                    size = 28,
                    color = ColorList.ccWhite,
                    outlineColor = ColorList.ccOutline,
                    outlineSize = 2,
                    needOutLine = true,
                })
                node:addChild(title)
                local attribute = ui.createLabelWithBg({
                    bgFilename = "c_12.png",
                    labelStr = "+" .. value,
                    color = ColorList.ccGreen,
                    offsetRate = 0.1,
                    fontSize = 28,
                    fontName = _FONT_LiSHU,
                    needShadow  = true,
                })
                attribute:setPosition(130,0)
                node:addChild(attribute)

                table.insert(self.attributePanelUpdatFuncVec,function()
                    local attributeVec = {}
                    --attributeVec[1],attributeVec[2],attributeVec[3] = self:getSlotAttribute(i)
                    --获得玩家当前的属性加成
                    attributeVec[1],attributeVec[2],attributeVec[3] = LightenStarInfo.curAPADDTotal,LightenStarInfo.curDEFADDTotal,LightenStarInfo.curHPADDTotal
                    attribute:setString("+" .. attributeVec[n])
                end)


                return node
            end
            local attackNode = createAttribute("c_22.png",TR("攻"),a,1)
            attackNode:setPosition(w * 0.15,h * 0.7)
            widget:addChild(attackNode)
            local defenseNode = createAttribute("c_23.png",TR("防"),d,2)
            defenseNode:setPosition(w * 0.15,h * 0.45)
            widget:addChild(defenseNode)
            local lifeNode = createAttribute("c_24.png",TR("血"),l,3)
            lifeNode:setPosition(w * 0.15,h * 0.2)
            widget:addChild(lifeNode)
        end
        self.attributePanel:addChild(listView)

        --[[local visibleCheck

        local curPage = 0
        local pagePercent = 100 / (#listView:getItems() - 1)
        local starY = 0
        --处理一下拖动事件
        listView:addScrollViewEventListener(function(widget,event)
            if event == 9 then
                starY = listView:getInnerContainer():getPositionY()
            elseif event == 10 then
                local deltaY = listView:getInnerContainer():getPositionY() - starY
                if deltaY > 40 then
                    curPage = curPage + 1
                    listView:scrollToPercentVertical(pagePercent * curPage,0.3,true)
                elseif deltaY < -40 then
                    curPage = curPage - 1
                    listView:scrollToPercentVertical(pagePercent * curPage,0.3,true)
                else
                    listView:scrollToPercentVertical(pagePercent * curPage,0.2,true)
                end

                visibleCheck()
            end
        end)

        ---
        local upButton,downButton
        visibleCheck = function()
            if curPage == 0 then
                upButton:setVisible(false)
                downButton:setVisible(true)
            elseif curPage == 5 then
                upButton:setVisible(true)
                downButton:setVisible(false)
            else
                upButton:setVisible(true)
                downButton:setVisible(true)
            end

        end
        ---

        --创建2个箭头点击按钮
        upButton = ui.newButton({
            normalImage = "c_35.png",
            clickAction = function(parameters)
                curPage = curPage - 1 >= 0 and curPage - 1 or 0
                listView:scrollToPercentVertical(pagePercent * curPage,0.2,true)
                visibleCheck()
            end
        })
        upButton:setFlippedY(true)
        self.attributePanel:addChild(upButton)
        upButton:setPosition(self.attributePanel:getContentSize().width * 0.5,self.attributePanel:getContentSize().height)

        downButton = ui.newButton({
            normalImage = "c_35.png",
            clickAction = function(parameters)
                curPage = curPage + 1 <= 5 and curPage + 1 or 5
                listView:scrollToPercentVertical(pagePercent * curPage,0.2,true)
                visibleCheck()
            end
        })
        self.attributePanel:addChild(downButton)
        downButton:setPosition(self.attributePanel:getContentSize().width * 0.5,self.attributePanel:getContentSize().height * 0.1)

        visibleCheck()
        --需要一个属性面板设置位置的函数
        self.setAttributePanel = function(page,time,attenuated)
            -- body
            curPage = page
            listView:scrollToPercentVertical(pagePercent * page,time,attenuated)
            visibleCheck()
        end

        --设置显示当前需要点的slot

        local a1 = cc.DelayTime:create(0.2)
        local a2 = cc.CallFunc:create(function( ... )
            curPage = targetStarInfo.addSlotID - 1
            listView:jumpToPercentVertical(pagePercent * curPage)
            visibleCheck()
        end)
        self:runAction(cc.Sequence:create(a1,a2))]]




    else

       --更新属性面板
       for k,v in pairs(self.attributePanelUpdatFuncVec) do
           v()
       end
    end
end


--初始化的时候根据玩家当前需要点的星来设置各个slot面板的位置
function LightenStarScene:arrangeSlotPanel()

    calculatePos(cc.p(725,500),240)

    local imageVec = {
        "blwd_5.png","blwd_6.png","blwd_7.png","blwd_8.png","blwd_9.png","blwd_10.png",
    }
    --创建6个面板，从一号位到6号位
    for k,v in pairs(imageVec) do
        local bg = cc.Sprite:create("blwd_3.png")
        --local tip = cc.Sprite:create("blwd_5.png")
        --tip:setPosition(70,55)
        local number = cc.Sprite:create(v)
        number:setPosition(bg:getContentSize().width * 0.5,bg:getContentSize().height * 0.5)
        bg:addChild(number)
        --bg:addChild(tip)
        --插入表中
        slotPanel[k] = bg
    end
    --根据玩家当前需要点的星设置面板的位置
    local curSlotID = targetStarInfo.addSlotID
    for k,v in pairs(slotPosVec) do
        --创建移动对象
        local moveNode = CurveTrackNode:create()
        moveNode:addChild(slotPanel[curSlotID])
        moveNode:setPosition(v)
        curSlotID = curSlotID - 1 < 1 and 6 or curSlotID - 1
        --插入表中
        curveNodeVec[k] = moveNode
        --加入场景
        self.bgSprite:addChild(moveNode)
    end

    --设置完了更新一下界面
    self:updataUi()

end

--播放点星动画,不需要实现队列应对连续play的情况
function LightenStarScene:playAni(callBack)
    --播放一次点星特效再进行旋转
     local effect = ui.newEffect({
        parent = self.bgSprite,
        effectName = "effect_bailingwudao",
        position = slotPosVec[1],
        loop = false,
        endRelease = true,
        endListener = function( ... )
            -- body
            for k,v in pairs(curveNodeVec) do
                local p1 = slotPosVec[k]
                local p3 = k == 6 and slotPosVec[1] or slotPosVec[k + 1]
                v:play(p1,controlPoint[k],p3,0.2)
            end

            --交换位置 6个
            local function circulation(t)
                t[1], t[2], t[3], t[4], t[5], t[6] = t[6], t[1], t[2], t[3], t[4], t[5]
            end
            circulation(curveNodeVec)

            local result = callBack and callBack()
        end
    })



end

--刷新界面上的显示信息
function LightenStarScene:updataUi()

    --跟新玩家当前slot的英雄动画
    --heroAniNode:removeAllChildren()
    --取得玩家当前需要点星的slotID
    local curSlotID = targetStarInfo.addSlotID
    local tempFormationInfo = NetworkResData:getFormationInfo()
    local heroInfo = tempFormationInfo.SlotInfos[1]
    playerHeroInfo = heroInfo
    --如果该slot存在英雄
    if not self.heroAni and heroInfo and IdIsValid(heroInfo.HeroId) then
        local heroAni
        heroAni = figure.createFigure({
            heroModelID = heroInfo.HeroModelId,
            parent = heroAniNode,
            scale = 0.7,
        })
        self.heroAni = heroAni



        local name = require("Formation.EmbattleLayer"):createNameLabel(NetworkResData:getPlayerInfo().PlayerName,GetColorByQuality(HeroModel.items[heroInfo.HeroModelId].quality,1,true))
        heroAniNode:addChild(name)
        name:setPosition(-100,280)
        name:setLocalZOrder(1)


    end

    -- 模块判断升红是否开启
    if NetworkResData:moduleIsOpenInServer(ModuleSub.eUpRed) then
        local isOpen, retInfo = NetworkResData:modulePlayerIsOpen(ModuleSub.eUpRed)

        if not isOpen then
            ui.showFlashView({parent = self, text = retInfo.openMessage})
        else
            if HeroModel.items[heroInfo.HeroModelId] and 
                HeroModel.items[heroInfo.HeroModelId].quality >= 15 and
                (not self.shenHongBtn) then

                self.shenHongBtn = ui.newButton({
                    normalImage  = "c_7.png",
                    text         = TR("升华"),
                    outlineColor = ColorList.ccOutline,
                    fontSize     = 26,
                    outlineSize  = 2,
                    clickAction  = function()
                        local ok, err = xpcall(function()
                            local ShenHongCls = require("Practice.ShenHongScene")
                            local scene = ShenHongCls.new(true)
                            if not scene then
                                error("ShenHongScene.new returned nil")
                            end
                            game.replaceScene(scene, "CCtransitionCrossFade", 0.15)
                        end, function(e)
                            return debug and debug.traceback and debug.traceback(tostring(e), 2) or tostring(e)
                        end)
                        if not ok then
                            if ui and ui.showFlashView then
                                ui.showFlashView({
                                    parent = self,
                                    text = "Lỗi mở Thăng Hoa: " .. tostring(err):sub(1, 140),
                                })
                            end
                            if release_print then
                                pcall(release_print, "[ShenHong] open error: " .. tostring(err))
                            end
                        end
                    end
                })

                if self.shenHongBtn.setTouchEnabled then
                    self.shenHongBtn:setTouchEnabled(true)
                end
                if self.shenHongBtn.setSwallowTouches then
                    self.shenHongBtn:setSwallowTouches(true)
                end
                self.shenHongBtn:setLocalZOrder(100)
                self.shenHongBtn:setPosition(self.bgSprite:getContentSize().width * 0.4,self.bgSprite:getContentSize().height * 0.32)
                self.bgSprite:addChild(self.shenHongBtn, 100)
            end
        end
    end
    
    local safeRight = Adapter.SafeRight or display.width
    local costRight = safeRight - Adapter.SafeWidth(16)
    --显示玩家的金币数量和战役星
    if not self.goldIcon then
        --找到金币的图标
        local imageStr = GetPlayerAttrImage(ResourcetypeSub.eGold)
        --找到玩家的金币数量
        local goldCount =  NetworkResData:getPlayerAttr(ResourcetypeSub.eGold)
        self.goldIcon = ui.newLabel({
            text = "{" .. imageStr .. "} x" .. NumberToBigUnit(goldCount),
            font = _FONT_BUTTON,
            size = 24,
            color = ColorList.ccWhite,
            needShadow  = true,
        })
        self.goldIcon:setAnchorPoint(cc.p(0,0.5))
        self.winLayer:addChild(self.goldIcon)
        self.goldIcon:setPosition(Adapter.SafePos(CONFIG_SCREEN_WIDTH * 0.20, CONFIG_SCREEN_HEIGHT - 40))
    else
        --找到金币的图标
        local imageStr = GetPlayerAttrImage(ResourcetypeSub.eGold)
        --找到玩家的金币数量
        local goldCount =  NetworkResData:getPlayerAttr(ResourcetypeSub.eGold)
        self.goldIcon:setString("{" .. imageStr .. "} x" .. NumberToBigUnit(goldCount))
    end

    --显示玩家的战役星数
    if not self.battleStarIcon then
        --找到星的图标 目前是固定的
        local imageStr = "c_30.png"--GetPlayerAttrImage(ResourcetypeSub)
        self.battleStarIcon = ui.newLabel({
            text = "{" .. imageStr .. "} x" .. NumberToBigUnit(battleStarCount),
            font = _FONT_BUTTON,
            size = 24,
            color = ColorList.ccWhite,
            needShadow  = true,
        })
        self.winLayer:addChild(self.battleStarIcon)
        self.battleStarIcon:setAnchorPoint(cc.p(0,0.5))
        self.battleStarIcon:setPosition(Adapter.SafePos(CONFIG_SCREEN_WIDTH * 0.05, CONFIG_SCREEN_HEIGHT - 40))
    else
        local imageStr = "c_30.png"
        self.battleStarIcon:setString("{" .. imageStr .. "} x" .. NumberToBigUnit(battleStarCount))
    end

    --显示当前点的星消耗的资源
    if not self.costGoldIcon then
        --找到金币的图标
        local imageStr = GetPlayerAttrImage(ResourcetypeSub.eGold)
        --找到点星消耗的金币
        local costGold = targetStarInfo.needGold
        self.costGoldIcon = ui.newLabel({
            text = "{" .. imageStr .. "} x" .. NumberToBigUnit(costGold),
            font = _FONT_BUTTON,
            size = 24,
            color = ColorList.ccWhite,
            outlineColor = ColorList.ccOutline,
            outlineSize = 2,
            needShadow  = true,
        })
        self.winLayer:addChild(self.costGoldIcon)
        self.costGoldIcon:setAnchorPoint(cc.p(1, 0.5))
        self.costGoldIcon:setPosition(costRight, Adapter.SafePosY(40))
    else
        --找到金币的图标
        local imageStr = GetPlayerAttrImage(ResourcetypeSub.eGold)
        --找到点星消耗的金币
        local costGold = targetStarInfo.needGold
        self.costGoldIcon:setString("{" .. imageStr .. "} x" .. NumberToBigUnit(costGold))
    end

    --显示当前点星消耗的星数
    if not self.costStarIcon then
        --找到星的图标 目前是固定的
        local imageStr = "c_30.png"--GetPlayerAttrImage(ResourcetypeSub)
        --找到需要消耗的星数
        local costStar = targetStarInfo.needStar
        self.costStarIcon = ui.newLabel({
            text = "{" .. imageStr .. "} x" .. NumberToBigUnit(costStar),
            font = _FONT_BUTTON,
            size = 24,
            color = ColorList.ccWhite,
            outlineColor = ColorList.ccOutline,
            outlineSize = 2,
            needShadow  = true,
        })
        self.winLayer:addChild(self.costStarIcon)
        self.costStarIcon:setAnchorPoint(cc.p(1, 0.5))
        self.costStarIcon:setPosition(costRight, Adapter.SafePosY(80))

        --字消耗
        local xiaohao = ui.newLabel({
            text = TR("消耗:"),
            font = _FONT_BUTTON,
            size = 28,
            color = ColorList.ccWhite,
            outlineColor = ColorList.ccOutline,
            outlineSize = 2,
            needOutLine = true,
        })
        xiaohao:setPosition(Adapter.SafePos(CONFIG_SCREEN_WIDTH * 0.78, 80))
        self.winLayer:addChild(xiaohao)
    else
        local imageStr = "c_30.png"
        --找到需要消耗的星数
        local costStar = targetStarInfo.needStar
        self.costStarIcon:setString("{" .. imageStr .. "} x" .. NumberToBigUnit(costStar))
    end

    --更新属性面板
    self:updataAttributePanel()


    --需要显示当前点星的属性加成
    if not self.curStarAddInfo then
        --找到当前属性的描述
        --加成属性改为解析字符
        local sepArray = splitStrBySep(targetStarInfo.addAttrList,"||")
        local str = ""
        for k,v in pairs(sepArray) do

            local addAttrEnumID = v:sub(v:find("%d+,"))
            addAttrEnumID = addAttrEnumID:sub(1,addAttrEnumID:len() - 1)
            local addValue = v:sub(v:find(",%d+"))
            addValue = addValue:sub(2,addValue:len())

            str = str .. ColorList.white .. FightattrName[tonumber(addAttrEnumID)] .. ColorList.green .. addValue
        end



        --local str = FightattrName[targetStarInfo.addAttrEnumID] .. ColorList.green .. targetStarInfo.addValue
        self.curStarAddInfo = ui.createLabelWithBg({
            bgFilename = "blwd_14.png",
            labelStr = str,
            color = ColorList.ccWhite,
            fontSize = 32,
            fontName = _FONT_LiSHU,
            alignType = cc.TEXT_ALIGNMENT_CENTER,
            needShadow = true,
        })
        self.curStarAddInfo:setLocalZOrder(20)
        self.curStarAddInfo:setPosition(self.bgSprite:getContentSize().width * 0.64,self.bgSprite:getContentSize().height * 0.28)
        self.bgSprite:addChild(self.curStarAddInfo)
    else
        --找到当前属性的描述
        local sepArray = splitStrBySep(targetStarInfo.addAttrList,"||")
        local str = ""
        for k,v in pairs(sepArray) do

            local addAttrEnumID = v:sub(v:find("%d+,"))
            addAttrEnumID = addAttrEnumID:sub(1,addAttrEnumID:len() - 1)
            local addValue = v:sub(v:find(",%d+"))
            addValue = addValue:sub(2,addValue:len())

            str = str .. ColorList.white .. FightattrName[tonumber(addAttrEnumID)] .. ColorList.green .. addValue
        end

        self.curStarAddInfo:setString(str)
    end


    local function getSlotInfoLabel( flag )




        -- body
        local newLabel = require("System.AnnouncementLayer"):getNewLabel()
        local w,h = self.bgSprite:getContentSize().width,self.bgSprite:getContentSize().height



         --显示玩家已经悟道的次数
        if self.totalSlotInfoLable then
            self.totalSlotInfoLable:setString(TR("已悟道") .. "{06ff00}" .. LightenStarInfo.ID .. "{ffffff}" ..TR("次"))

        else
            self.totalSlotInfoLable = ui.newLabel({
                text = TR("已悟道") .. "{06ff00}" .. LightenStarInfo.ID .. "{ffffff}" ..TR("次"),
                font = _FONT_BUTTON,
                size = 26,
                needOutLine = true,
            })


            self.totalSlotInfoLable:setPosition(w * 0.2,h * 0.34)
            self.bgSprite:addChild(self.totalSlotInfoLable)
        end

        --找到需要点星多少增加寻玉次数
        local xunyuTreeNeed
        --寻玉增加的次数
        local xunyuAdd
        for i = LightenStarInfo.ID + 1,#AttrtreeModel.items do
            if AttrtreeModel.items[i].xunyuAddNum > AttrtreeModel.items[LightenStarInfo.ID + 1].xunyuAddNum then
                xunyuTreeNeed = AttrtreeModel.items[i].ID - LightenStarInfo.ID
                xunyuAdd = AttrtreeModel.items[i].xunyuAddNum - AttrtreeModel.items[LightenStarInfo.ID + 1].xunyuAddNum
                break
            end
        end
        local xunyuFlag

        --检测是否是寻玉
        --如果当前目标是寻玉
        --[[if LightenStarInfo.xunyuAddNum > LightenStarInfoLast.xunyuAddNum and flag then   
            --提示玩家增加寻玉次数
            local layer = CCLayerExtend.extend(require("Common.ModalColorLayer").new({
--                        color4B = cc.c4b(0, 0, 0, 128),
                bgImage = "c_43.png",
                closeBtnImage = "c_15.png"}))
                layer:setLocalZOrder(10)
                self:addChild(layer)
                local w,h = layer.mBgSize.width,layer.mBgSize.height
                --设置一下关闭按钮的位置
                layer.mCloseButton:setPosition(w * 0.92,h * 0.88)
            --标题
            local titleLabel = ui.newLabel({
                    text = TR("寻玉"),
                    font = _FONT_BUTTON,
                    size = 28,
                    needOutLine = true,
                })
            titleLabel:setPosition(w * 0.5,h * 0.835)
            layer.mBgSprite:addChild(titleLabel)
              --icon
            cc.SpriteFrameCache:getInstance():addSpriteFrames("homeNaviBtn.plist")
            local icon = cc.Sprite:create("c_182.png")

            icon:setPosition(w * 0.5,h * 0.62)
            layer.mBgSprite:addChild(icon)

            --前往查看按钮
            local bt = ui.newButton({
                normalImage = "c_7.png",
                text = TR("前往查看"),
                outlineColor = ColorList.ccOutline,
                fontSize = 26,
                outlineSize = 2,
                clickAction = function()
                    --跳转寻玉
                    layer:removeFromParent()
                    ShowSubModule({
                                   subModuleId = ModuleSub.ePracticeExplore,
                            })
                    
                end
            })
            bt:setPosition(w * 0.5,h * 0.2)
            layer.mBgSprite:addChild(bt)

            local tipLabel = ui.newLabel({
                text = TR("恭喜你增加寻玉次数");
                color = ColorList.ccBlack,
                size = 24,
                align = cc.TEXT_ALIGNMENT_CENTER,
            })


            tipLabel:setPosition(w * 0.5,h * 0.42)
            layer.mBgSprite:addChild(tipLabel)

            xunyuFlag = true
        end]]



        local need,mateslotID
        --找到需要多少激活小伙伴

        --保存一个本地数据
        local myAttrtreeSlotRelation = {}
        for k,v in pairs(AttrtreeSlotRelation.items) do
            table.insert(myAttrtreeSlotRelation,v)
        end
        table.sort(myAttrtreeSlotRelation,function( a,b )
            -- body
            return a.needAttrTreeID < b.needAttrTreeID
        end)

        --ID 1开头是slot 2开头是小伙伴
        local noticeStr


        for i = 1,#myAttrtreeSlotRelation do
            local k,v = i, myAttrtreeSlotRelation[i]

            local function notice( ... )
                -- body
                --提示玩家开启了小伙伴
                if LightenStarInfo.ID == v.needAttrTreeID
                    and flag
                    then

                    --v.ID 1开头是slot 2开头是小伙伴
                    noticeStr = v.ID / 10 >= 2 and TR("个\n小伙伴位置") or TR("个\n人物上阵位")



                    local layer = CCLayerExtend.extend(require("Common.ModalColorLayer").new({
--                        color4B = cc.c4b(0, 0, 0, 128),
                        bgImage = "c_43.png",
                        closeBtnImage = "c_15.png"}))
                        layer:setLocalZOrder(10)
                        self:addChild(layer)
                        local w,h = layer.mBgSize.width,layer.mBgSize.height
                        --设置一下关闭按钮的位置
                        layer.mCloseButton:setPosition(w * 0.92,h * 0.88)
                    --标题
                    local titleLabel = ui.newLabel({
                            text = TR("新功能开启"),
                            font = _FONT_BUTTON,
                            size = 28,
                            needOutLine = true,
                        })
                    titleLabel:setPosition(w * 0.5,h * 0.835)
                    layer.mBgSprite:addChild(titleLabel)
                    --icon
                    cc.SpriteFrameCache:getInstance():addSpriteFrames("homeNaviBtn.plist")
                    local icon = v.ID / 10 >= 2 and cc.Sprite:create("c_122.png") or cc.Sprite:createWithSpriteFrameName("sy_41.png")

                    icon:setPosition(w * 0.5,h * 0.62)
                    layer.mBgSprite:addChild(icon)
                    --tip

                    --ID超过20都为小伙伴
                    local countStr = v.ID / 10 >= 2 and v.ID - 20 or v.ID - 10

                    local tipLabel = ui.newLabel({
                        text = TR("恭喜你开启第") .. countStr .. noticeStr;
                        color = ColorList.ccBlack,
                        size = 24,
                        align = cc.TEXT_ALIGNMENT_CENTER,
                    })

                    noticeStr = v.ID / 10 >= 2 and TR("个小伙伴位置") or TR("个人物上阵位")

                    tipLabel:setPosition(w * 0.5,h * 0.42)
                    layer.mBgSprite:addChild(tipLabel)
                    --前往查看按钮
                    local bt = ui.newButton({
                        normalImage = "c_7.png",
                        text = TR("前往查看"),
                        outlineColor = ColorList.ccOutline,
                        fontSize = 26,
                        outlineSize = 2,
                        clickAction = function()
                            --跳转到阵容界面
                            layer:removeFromParent()
                            --[[ShowSubModule({
                                           subModuleId = ModuleSub.eFormation,
                                    })]]
                            local layer = require("Formation.MyFormationLayer").new({
                                    defaultViewMate = v.ID / 10 >= 2 and true or nil,
                                    initViewSlot = v.ID / 10 >= 2 and 0 or v.ID % 10,
                                })
                            display.getRunningScene():addChild(layer)
                        end
                    })
                    bt:setPosition(w * 0.5,h * 0.2)
                    layer.mBgSprite:addChild(bt)
                end
            end


            if k < #myAttrtreeSlotRelation
                and LightenStarInfo.ID >= v.needAttrTreeID
                and LightenStarInfo.ID < myAttrtreeSlotRelation[k + 1].needAttrTreeID
                then
                need = myAttrtreeSlotRelation[k + 1].needAttrTreeID - LightenStarInfo.ID
                --ID大于20的都为小伙伴
                mateslotID = myAttrtreeSlotRelation[k + 1].ID / 10 >= 2 and myAttrtreeSlotRelation[k + 1].ID - 20 or myAttrtreeSlotRelation[k + 1].ID - 10
                notice()
                noticeStr = myAttrtreeSlotRelation[k + 1].ID / 10 >= 2 and TR("个小伙伴位置") or TR("个人物上阵位")
                break
            elseif LightenStarInfo.ID < myAttrtreeSlotRelation[1].needAttrTreeID then
                --ID大于20的都为小伙伴
                mateslotID = myAttrtreeSlotRelation[k + 1].ID / 10 >= 2 and myAttrtreeSlotRelation[k + 1].ID - 20 or myAttrtreeSlotRelation[k + 1].ID - 10
                mateslotID = myAttrtreeSlotRelation[k].ID % 10
                notice()
                noticeStr = myAttrtreeSlotRelation[k].ID / 10 >= 2 and TR("个小伙伴位置") or TR("个人物上阵位")
                break
            end
            notice()

        end
        local mateslotStr = ""
        if need and mateslotID then
            mateslotStr = mateslotStr .. "{ffffff,UTMCAFETA.ttf,30}" .. TR("再悟道") .. "{06ff00,UTMCAFETA.ttf,36}" .. need .. "{ffffff,UTMCAFETA.ttf,30}" .. TR("次可以开启\n第") .. "{06ff00,UTMCAFETA.ttf,36}" .. mateslotID .. "{ffffff,UTMCAFETA.ttf,30}" .. noticeStr
        end

        --开启上阵和小伙伴显示在下面
        local slotStr = mateslotStr
        local slotNeed = need
        local slotFlag = true

        --上面需要显示开启slot
        --need = nil
        --如果当前目标是寻玉
        if xunyuTreeNeed and need and xunyuTreeNeed < need then
            mateslotStr = "{ffffff,UTMCAFETA.ttf,30}" .. TR("再悟道") .. "{06ff00,UTMCAFETA.ttf,36}" .. xunyuTreeNeed .. "{ffffff,UTMCAFETA.ttf,30}" .. TR("次\n寻玉次数上限{06ff00,UTMCAFETA.ttf,36}+") .. xunyuAdd
            --上面不是显示的开启slot
            slotFlag = false
        end  

        --如果没有开启功能只有寻玉
        if xunyuTreeNeed and not need then
            mateslotStr = "{ffffff,UTMCAFETA.ttf,30}" .. TR("再悟道") .. "{06ff00,UTMCAFETA.ttf,36}" .. xunyuTreeNeed .. "{ffffff,UTMCAFETA.ttf,30}" .. TR("次\n寻玉次数上限{06ff00,UTMCAFETA.ttf,36}+") .. xunyuAdd
            --上面不是显示的开启slot
            slotFlag = false
        end


        --需要提示还有多少星升为紫色
        local item
        local items = {}
        for k,v in pairs(AttrtreeHeromodelRelation.items) do
            if v.attrTreeID > LightenStarInfo.ID then
                table.insert(items,v)
            end
        end
        table.sort(items,function(a,b)
            -- body
            return a.attrTreeID < b.attrTreeID
        end)
        item = items[1]
        local visibleFlag = true
        if item then
            if  (not need or LightenStarInfo.ID + need >= item.attrTreeID)
                and (not xunyuTreeNeed or LightenStarInfo.ID + xunyuTreeNeed >= item.attrTreeID)
                and LightenStarInfo.ID < item.attrTreeID
                then
                need = item.attrTreeID - LightenStarInfo.ID

                --找到将要提升到的资质星数
                local nextHeroModelID = NetworkResData:getPlayerInfo().Gender == 0 and item.boyHeroModelID or item.girlHeroModelID
                local starLV = QualityModel.items[HeroModel.items[nextHeroModelID].quality].starLV

                local starLVTip = {}
                starLVTip[1] = TR("白色")
                starLVTip[2] = TR("绿色")
                starLVTip[3] = TR("蓝色")
                starLVTip[4] = TR("紫色")
                starLVTip[5] = TR("橙色")
                starLVTip[6] = TR("橙色")

                mateslotStr = "{ffffff,UTMCAFETA.ttf,30}" .. TR("再悟道") .. "{06ff00,UTMCAFETA.ttf,36}" .. need .. "{ffffff,UTMCAFETA.ttf,30}" .. TR("次\n主角升阶为") .. GetColorByQuality(HeroModel.items[nextHeroModelID].quality,2) .. starLVTip[starLV]

                --如果玩家的星级没有提升需要提示为资质提升为多少
                local starLVBefore = QualityModel.items[HeroModel.items[playerHeroInfo.HeroModelId].quality].starLV
                if starLVBefore == starLV then
                    mateslotStr = "{ffffff,UTMCAFETA.ttf,30}" .. TR("再悟道") .. "{06ff00,UTMCAFETA.ttf,36}" .. need .. "{ffffff,UTMCAFETA.ttf,30}" .. TR("次\n主角资质提升为") .. GetColorByQuality(HeroModel.items[nextHeroModelID].quality,2):sub(1,7) ..",UTMCAFETA.ttf,36}" .. HeroModel.items[nextHeroModelID].quality
                end

                visibleFlag = false
            end
        end

        self.slotInfoLabel = newLabel({
                dimensions = cc.size(400,0),
                --text = "已悟道 {06ff00}" .. LightenStarInfo.ID .. " {ffffff}次\n" .. mateslotStr,
                text = mateslotStr,
                font = _FONT_BUTTON,
                size = 32,
                align = cc.TEXT_ALIGNMENT_CENTER,
                needOutLine = true,
            })
        self.slotInfoLabel:setAnchorPoint(cc.p(0.5,1))
        self.slotInfoLabel:setPosition(w * 0.2,h * 0.32)
        self.bgSprite:addChild(self.slotInfoLabel)
        self.slotInfoLabel:setVisible(visibleFlag)

        --升阶需要显示开启slot
        if item then
            --显示在下面的时候用小号默认字体
            local lineBreak = visibleFlag and "" or "\n"
            local fontStr = visibleFlag and _FONT_DEFAULT or _FONT_PANGWA
            local fontSize = visibleFlag and 22 or 32
            local function getFontFormat( color,size )
                -- body
                return "{" .. color .. "," .. fontStr .. "," .. size .. "}"
            end


            --始终会显示玩家升阶的提示
            need = item.attrTreeID - LightenStarInfo.ID
            --找到将要提升到的资质星数
            local nextHeroModelID = NetworkResData:getPlayerInfo().Gender == 0 and item.boyHeroModelID or item.girlHeroModelID
            local starLV = QualityModel.items[HeroModel.items[nextHeroModelID].quality].starLV

            local starLVTip = {}
            starLVTip[1] = TR("白色")
            starLVTip[2] = TR("绿色")
            starLVTip[3] = TR("蓝色")
            starLVTip[4] = TR("紫色")
            starLVTip[5] = TR("橙色")
            starLVTip[6] = TR("橙色")

            --如果没有小伙伴或卡槽开启的信息
            if mateslotStr:len() == 0 then
                visibleFlag = false
            end

            mateslotStr = getFontFormat("ffffff",fontSize - 2) .. TR("再悟道") .. getFontFormat("06ff00",fontSize + 4) .. need .. getFontFormat("ffffff",fontSize - 2) .. TR("次") .. lineBreak .. TR("主角升阶为") .. GetColorByQuality(HeroModel.items[nextHeroModelID].quality,2) .. starLVTip[starLV]

            --如果玩家的星级没有提升需要提示为资质提升为多少
            local starLVBefore = QualityModel.items[HeroModel.items[playerHeroInfo.HeroModelId].quality].starLV
            if starLVBefore == starLV then
                mateslotStr = getFontFormat("ffffff",fontSize - 2) .. TR("再悟道") .. getFontFormat("06ff00",fontSize + 4) .. need .. getFontFormat("ffffff",fontSize - 2) .. TR("次") .. lineBreak .. TR("主角资质提升为") .. getFontFormat(GetColorByQuality(HeroModel.items[nextHeroModelID].quality,2):sub(2,7),fontSize + 4) .. HeroModel.items[nextHeroModelID].quality
            end
            --保存下星级 升阶后使用
            self.starLVBefore = starLVBefore

            if self.breakInfoLabel then
                self.breakInfoLabel:removeFromParent()
            end

            --检测是否将升阶 更换为 开启slot
            if slotNeed and slotNeed < need and not slotFlag then
                mateslotStr = "{ffffff,UTMCAFETA.ttf,20}" .. TR("再悟道") .. "{06ff00,UTMCAFETA.ttf,24}" .. slotNeed .. "{ffffff,UTMCAFETA.ttf,20}" .. TR("次开启第") .. "{06ff00,UTMCAFETA.ttf,24}" .. mateslotID .. "{ffffff,UTMCAFETA.ttf,20}" .. noticeStr
            end

            self.breakInfoLabel = newLabel({
                    dimensions = cc.size(600,0),
                    --text = "已悟道 {06ff00}" .. LightenStarInfo.ID .. " {ffffff}次\n" .. mateslotStr,
                    text = mateslotStr,
                    font = fontStr,
                    size = fontSize,
                    align = cc.TEXT_ALIGNMENT_CENTER,
                    needOutLine = true,
                    needShadow = visibleFlag,
                })
            local posY = visibleFlag and 0.22 or 0.32
            self.breakInfoLabel:setAnchorPoint(cc.p(0.5,1))
            self.breakInfoLabel:setPosition(w * 0.2,h * posY)
            self.bgSprite:addChild(self.breakInfoLabel)
        elseif not item and slotNeed and not slotFlag then
            --没有升阶 直接显示开启slot
            if self.breakInfoLabel then
                self.breakInfoLabel:removeFromParent()
            end
            mateslotStr = "{ffffff,UTMCAFETA.ttf,20}" .. TR("再悟道") .. "{06ff00,UTMCAFETA.ttf,24}" .. slotNeed .. "{ffffff,UTMCAFETA.ttf,20}" .. TR("次开启第") .. "{06ff00,UTMCAFETA.ttf,24}" .. mateslotID .. "{ffffff,UTMCAFETA.ttf,20}" .. noticeStr
            self.breakInfoLabel = newLabel({
                    dimensions = cc.size(600,0),
                    --text = "已悟道 {06ff00}" .. LightenStarInfo.ID .. " {ffffff}次\n" .. mateslotStr,
                    text = mateslotStr,
                    font = fontStr,
                    size = fontSize,
                    align = cc.TEXT_ALIGNMENT_CENTER,
                    needOutLine = true,
                    needShadow = visibleFlag,
                })
            local posY = visibleFlag and 0.22 or 0.32
            self.breakInfoLabel:setAnchorPoint(cc.p(0.5,1))
            self.breakInfoLabel:setPosition(w * 0.2,h * posY)
            self.bgSprite:addChild(self.breakInfoLabel)

        else
            if self.breakInfoLabel then
                self.breakInfoLabel:setVisible(false)
            end
        end
    end

    --需要显示悟道的次数和开启小伙伴的信息
    if not self.slotInfoLabel then
        getSlotInfoLabel()
    else
        self.slotInfoLabel:removeFromParent()
        getSlotInfoLabel(true)
    end

end

--执行点星操作
function LightenStarScene:lightStar(bt,funcStr)
    local function callBack(response)
        --点星成功
        if response.Value and response.Status == 0 then


            local layer = cc.Layer:create()
            layer:setContentSize(cc.Director:getInstance():getWinSizeInPixels())
            layer:setTouchEnabled(true)
            layer:registerScriptTouchHandler(function( ... )
                return true
            end)
            self:addChild(layer)



            --需要显示点星成功加成的属性
            --找到加成的属性
            local vec = {
                [Fightattr.eAPADD] = TR("攻击+"),
                [Fightattr.eHPADD] = TR("血量+"),
                [Fightattr.eDEFADD] = TR("防御+"),
                }

            local addAttrName = vec[LightenStarInfo.addAttrEnumID]

            --local str = LightenStarInfo.addSlotID .. "号位" .. addAttrName .. LightenStarInfo.addValue
            --local str = addAttrName .. LightenStarInfo.addValue


            --ui.showFlashView({parent = self, text = TR("点星成功," .. str),})
            --特效处理需要跟队伍人物升级的特效相同
            local function localFlash( str )
                -- body
                local strLabel = ui.newLabel({
                        text = str,
                        font = _FONT_BUTTON,
                        size = 26,
                        color = ColorList.ccGreen,
                        outlineColor = ColorList.ccOutline,
                        outlineSize = 2,
                        needOutLine = true,
                        --needShadow  = true,
                    })
                local position = slotPosVec[1]
                self.bgSprite:addChild(strLabel)
                strLabel:setPosition(position)
                strLabel:setLocalZOrder(100)
                --
                local a1 = cc.MoveBy:create(1.5,cc.p(0,(slotPosVec[4].y - slotPosVec[1].y) * 0.6))
                local a2 = cc.ScaleTo:create(0.1,1.4)
                local a3 = cc.ScaleTo:create(0.1,1)
                local a4 = cc.RemoveSelf:create()
                local a5 = cc.FadeOut:create(0.5)
                strLabel:runAction(cc.Sequence:create(a2,a3,a1,a5,a4))

            end

            --一键悟道需要计算总的属性加成
            local sepArray = {}
            if LightenStarInfo.curAPADDTotal - LightenStarInfoLast.curAPADDTotal > 0 then
                table.insert(sepArray,"" .. Fightattr.eAPADD .. "," .. LightenStarInfo.curAPADDTotal - LightenStarInfoLast.curAPADDTotal)
            end
            if LightenStarInfo.curHPADDTotal - LightenStarInfoLast.curHPADDTotal > 0 then
                table.insert(sepArray,"" .. Fightattr.eHPADD .. "," .. LightenStarInfo.curHPADDTotal - LightenStarInfoLast.curHPADDTotal)
            end
            if LightenStarInfo.curDEFADDTotal - LightenStarInfoLast.curDEFADDTotal > 0 then
                table.insert(sepArray,"" .. Fightattr.eDEFADD .. "," .. LightenStarInfo.curDEFADDTotal - LightenStarInfoLast.curDEFADDTotal)
            end


            --local sepArray = splitStrBySep(LightenStarInfo.addAttrList,"||")
            local str = ""

            for k,v in pairs(sepArray) do

                local addAttrEnumID = v:sub(v:find("%d+,"))
                addAttrEnumID = addAttrEnumID:sub(1,addAttrEnumID:len() - 1)
                local addValue = v:sub(v:find(",%d+"))
                addValue = addValue:sub(2,addValue:len())

                str = str .. vec[tonumber(addAttrEnumID)] .. addValue

                local a1 = cc.DelayTime:create((k - 1) * 0.3)
                local a2 = cc.CallFunc:create(function( ... )
                    -- body
                    localFlash(vec[tonumber(addAttrEnumID)] .. addValue)
                end)
                self:runAction(cc.Sequence:create(a1,a2))

                --检测玩家是否增加了寻玉次数
                if k == #sepArray then
                     --如果有寻玉次数的增加
                    if LightenStarInfo.xunyuAddNum > LightenStarInfoLast.xunyuAddNum then
                        local a1 = cc.DelayTime:create(k * 0.3)
                        local a2 = cc.CallFunc:create(function( ... )
                            -- body
                            localFlash(TR("寻玉次数+") .. (LightenStarInfo.xunyuAddNum - LightenStarInfoLast.xunyuAddNum))
                        end)
                        self:runAction(cc.Sequence:create(a1,a2))
                    end
                end
            end


            --localFlash(str)

            --更新属性面板
            --self:updataAttributePanel()


            --如果玩家升级为紫色
            local flag
            for k,v in pairs(AttrtreeHeromodelRelation.items) do
                if LightenStarInfo.ID == v.attrTreeID then
                    flag = true
                    --动画删掉 需要更新
                    self.heroAni:removeFromParent()
                    heroAniNode:removeAllChildren()
                    self.heroAni = nil
                    bt:setEnabled(false)

                    --升级动画
                    self:levelUp(function( ... )
                        for k,v in pairs(curveNodeVec) do
                            local p1 = slotPosVec[k]
                            local p3 = k == 6 and slotPosVec[1] or slotPosVec[k + 1]
                            v:play(p1,controlPoint[k],p3,0.2)
                        end

                        --交换位置 6个
                        local function circulation(t)
                            t[1], t[2], t[3], t[4], t[5], t[6] = t[6], t[1], t[2], t[3], t[4], t[5]
                        end
                        circulation(curveNodeVec)


                        local a1 = cc.DelayTime:create(0.3)
                        local a2 = cc.CallFunc:create(function()
                            bt:setEnabled(true)
                            layer:removeFromParent()
                            --更新一下界面
                            self:updataUi()
                        end)
                        local sq = cc.Sequence:create(a1,a2)
                        bt:runAction(sq)
                    end)
                end
            end


            if not flag then
                --播放点星成功的动画
                self:playAni(function( ... )
                    local a1 = cc.DelayTime:create(0.3)
                    local a2 = cc.CallFunc:create(function()
                        bt:setEnabled(true)
                        layer:removeFromParent()
                        --更新一下界面
                        self:updataUi()
                    end)
                    local sq = cc.Sequence:create(a1,a2)
                    bt:runAction(sq)

                    --把属性面板设为当前的slot
                    --self.setAttributePanel(targetStarInfo.addSlotID - 1,0.2,true)

                end)
            end

            --
            bt:setEnabled(false)

        else
            --点星失败
            --ui.showFlashView({parent = self, text = TR("悟道失败"),})
            --更新一下界面
            self:updataUi()
        end

    end

    --本地判定玩家资源是否足够 星数和金币数
    local playerGold = NetworkResData:getPlayerInfo(true).Gold
    --玩家的等级
    local lv = NetworkResData:getPlayerInfo(true).Gold
    --找到玩家的星数
    local starCount = battleStarCount
    if starCount < targetStarInfo.needStar then
        --ui.showFlashView({parent = self, text = TR("战役星数不足"),})
        --星数不足弹出提示是否跳转到战役
        local messageBox = require("Common.MessageBoxLayer").new({
                bgImage = "c_43.png",
                title = TR("提示"),
                closeBtnImage = "c_15.png",
                middleBtnTitle = TR("前往"),
                middleBtnCallback = function(target)
                    if self.mIsPushScene then
                        cc.Director:getInstance():popScene()
                        return
                    end
                    game.replaceScene(require("Adventure.AdventureScene").new(BattleType.eNormal), "CCTransitionShrinkGrow", 0.1)
                end,

                DIYUiCallback = function(target, BgSprite, mBgSize)
                    local tipLabe = ui.newLabel({
                         text = TR("星数不足\n通关战役可获得星数\n是否现在前往"),
                         x = mBgSize.width * 0.5,
                         y = mBgSize.height * 0.55,
                         font = _FONT_BUTTON,
                         align = cc.TEXT_ALIGNMENT_CENTER,
                         color = ColorList.ccBlack,
                         size = 30,
                    })
                    BgSprite:addChild(tipLabe)

                end
        })
        self:addChild(messageBox)

    elseif playerGold < targetStarInfo.needGold then
--        ui.showFlashView({parent = self, text = TR("金币不足"),})
        showGoldNotEnough()
    elseif NetworkResData:getPlayerInfo().Lv < targetStarInfo.needLV then
        --等级限制
        ui.showFlashView({parent = self, text = TR("需要等级Lv") .. targetStarInfo.needLV,})
    elseif LightenStarInfo.ID == AttrtreeModel.items[#AttrtreeModel.items].ID then
        --点星已经达到最大
        ui.showFlashView({parent = self, text = TR("悟道已完成"),})
    else
        self:requestServer(funcStr,callBack)
        return true
    end
end

--计算总的属性加成

function LightenStarScene:getSlotAttribute(slotID)
    local a,d,l = 0,0,0
    for k, v in pairs(LightenStarInfo.AddValueInfo) do
        --攻击加成
        if v.FightAttr == Fightattr.eAPADD and v.SlotId == slotID  then
            a = a + v.AddValue
            --生命加成
        elseif v.FightAttr == Fightattr.eHPADD and v.SlotId == slotID then
            l = l + v.AddValue
            --防御加成
        elseif v.FightAttr == Fightattr.eDEFADD and v.SlotId == slotID then
            d = d + v.AddValue
        end
    end
    return a,d,l
end

--获取或则上传数据到服务器
function LightenStarScene:requestServer(method,callBack)

    local methodVec = {
            ["GetFormation"] = {["arg"] = {},["Module"] = "SlotFormation",["callBack"] = function(response)
                if response.Value and response.Status == 0 then
                    formationInfo = response.Value.SlotFormationInfo
                else

                end
            end},
            ["GetLightenStarInfo"] = {["arg"] = {},["Module"] = "LightenStar",["callBack"] = function(response)
                if response.Value and response.Status == 0 then
                    local id = response.Value.StarId  + 1
                    LightenStarInfo = AttrtreeModel.items[id]
                    LightenStarInfoLast = LightenStarInfo
                    LightenStarInfo.AddValueInfo = response.Value.AddValueInfo

                    LightenStarInfo.addSlotID = math.mod(LightenStarInfo.ID,6) + 1
                    --获取当前需要点星的信息
                    --根据配置表顺序是从，配置表ID是从0开始
                    local id2 = id + 1
                    targetStarInfo = AttrtreeModel.items[id2] or LightenStarInfo

                    targetStarInfo.addSlotID = math.mod(targetStarInfo.ID,6) + 1

                    --更新玩家的星数
                    battleStarCount = response.Value.StarCount

                else

                end
            end
            },
            ["LightenStar"] = {["arg"] = {},["Module"] = "LightenStar",["callBack"] = function(response)
                if response.Value and response.Status == 0 then
                    local id = response.Value.StarId  + 1
                    LightenStarInfoLast = LightenStarInfo
                    LightenStarInfo = AttrtreeModel.items[id]
                    LightenStarInfo.AddValueInfo = response.Value.AddValueInfo

                    LightenStarInfo.addSlotID = math.mod(LightenStarInfo.ID,6) + 1
                    --获取当前需要点星的信息
                    --根据配置表顺序是从，配置表ID是从0开始
                    local id2 = id + 1
                    targetStarInfo = AttrtreeModel.items[id2] or LightenStarInfo

                    targetStarInfo.addSlotID = math.mod(targetStarInfo.ID,6) + 1

                    --更新玩家的星数
                    battleStarCount = response.Value.StarCount
                else

                end
            end
            },
            ["LightenStarForOneKey"] = {["arg"] = {},["Module"] = "LightenStar",["callBack"] = function(response)
                if response.Value and response.Status == 0 then
                    local id = response.Value.StarId  + 1
                    LightenStarInfoLast = LightenStarInfo
                    LightenStarInfo = AttrtreeModel.items[id]
                    LightenStarInfo.AddValueInfo = response.Value.AddValueInfo

                    LightenStarInfo.addSlotID = math.mod(LightenStarInfo.ID,6) + 1
                    --获取当前需要点星的信息
                    --根据配置表顺序是从，配置表ID是从0开始
                    local id2 = id + 1
                    targetStarInfo = AttrtreeModel.items[id2] or LightenStarInfo

                    targetStarInfo.addSlotID = math.mod(targetStarInfo.ID,6) + 1

                    --更新玩家的星数
                    battleStarCount = response.Value.StarCount
                else

                end
            end
            },
    }



    LoadingWait:begin(self)
    HttpRequest(methodVec[method].Module, method, methodVec[method].arg, function(response)
        LoadingWait:ends()
        --执行本地回调函数
        methodVec[method].callBack(response)
        --执行外部回调函数
        local result = callBack and callBack(response)
    end)
end

-- =============================== 新手引导相关逻辑 ============================
--- 执行该页面当前的引导步骤
function LightenStarScene:executeGuide()
    local function createGuideLayer(eventId)
        if self.mGuideLayer then
            self.mGuideLayer:setGuideInfo({
                eventID = eventId,
                getCrystalRectCb = handler(self, self.getGuideCrystalRect),
                getClickRectCb = handler(self, self.getClickRect),
                nextStepCb = handler(self, self.nextStep),
            })
        else
            self.mGuideLayer = require("Guide.GuideLayer").new({
                eventID = eventId,
                getCrystalRectCb = handler(self, self.getGuideCrystalRect),
                getClickRectCb = handler(self, self.getClickRect),
                nextStepCb = handler(self, self.nextStep),
            })
            self.mGuideLayer:setPosition(cc.p(0, 0))
            self:addChild(self.mGuideLayer)
        end
    end

    local otherGuideId = GuideMng:getOtherGuideId()  -- 需要进行的非主引导
    if otherGuideId then
        local eventId = GuideMng:getGuideEventID(otherGuideId)
--        if eventId == 224 then -- 箭头指向“悟道”按钮
        if eventId == 2241 -- 箭头指向加成数值
                or eventId == 2242 -- 箭头指向“再悟道X次，可以开启一个小伙伴位置”的介绍文本
                or eventId == 2243 then-- 箭头指向“悟道”按钮
            createGuideLayer(eventId)
            return
        end
    end

    -- 如果当前步骤没有在该页面内，则不需要引导页面对象了
    if self.mGuideLayer then
        self.mGuideLayer:removeFromParent()
        self.mGuideLayer = nil
    end
end

--- 获取引导的透明区域
--[[
-- 参数：
    eventId：事件ID
 ]]
function LightenStarScene:getGuideCrystalRect(eventId)
--    if eventId == 224 then -- 箭头指向“悟道”按钮
--        return getControlWorldSpaceRect(self.mRealizeButton)
    if eventId == 2241 then -- 箭头指向加成数值
        return getControlWorldSpaceRect(self.attributePanel)
    elseif eventId == 2242 then -- 箭头指向“再悟道X次，可以开启一个小伙伴位置”的介绍文本
        return getControlWorldSpaceRect(self.slotInfoLabel)
    elseif eventId == 2243 then-- 箭头指向“悟道”按钮
        return getControlWorldSpaceRect(self.mRealizeButton)
    end

    return cc.rect(0, 0, 0, 0)
end

--- 获取引导的点击区域
--[[
-- 参数：
    eventId：事件ID
 ]]
function LightenStarScene:getClickRect(eventId)
--    if eventId == 224 then -- 箭头指向“悟道”按钮
--        return getControlWorldSpaceRect(self.mRealizeButton)
    if eventId == 2241 then -- 箭头指向加成数值
        return cc.rect(0, 0, 0, 0)
    elseif eventId == 2242 then -- 箭头指向“再悟道X次，可以开启一个小伙伴位置”的介绍文本
        return cc.rect(0, 0, 0, 0)
    elseif eventId == 2243 then-- 箭头指向“悟道”按钮
        return getControlWorldSpaceRect(self.mRealizeButton)
    end

    return cc.rect(0, 0, 0, 0)
end

--- 执行下一步引导
--[[
-- 参数：
    eventId：事件ID
 ]]
function LightenStarScene:nextStep(eventId, guideId)
--    if eventId == 224 then -- 箭头指向“悟道”按钮
    if eventId == 2241 -- 箭头指向加成数值
            or eventId == 2242 -- 箭头指向“再悟道X次，可以开启一个小伙伴位置”的介绍文本
            or eventId == 2243 then-- 箭头指向“悟道”按钮
        local otherGuideId = guideId or GuideMng:getOtherGuideId()  -- 需要进行的非主引导
        GuideMng:addGuideOrdinal(otherGuideId)
    end

    self:executeGuide()
end


return LightenStarScene
