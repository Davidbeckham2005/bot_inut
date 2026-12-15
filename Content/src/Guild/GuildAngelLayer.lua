--[[
    文件名：  GuildAngelLayer
    描述：    公会神兽
    创建人：  xiaoxiang
    创建时间：2015.8.17
-- ]]

--本地保存下神兽信息
local angelInfo

--保存下表里面的神兽信息 
--用等级排序 animalLV
local AngelLvModel
--用等阶排序 animalStep
local AngelStepModel

local GuildAngelLayer = class("GuildAngelLayer", function(params)
    params = params or {}

    local self
    self = require("Common.CommonBgLayer").new({
        bgSprite = "gh_98.jpg",
        --title = TR("公会神兽"),
        showPlayerAttrs = { ResourcetypeSub.eDiamond,},
        closeBtnImage = "c_15.png",
        useBgAsParent = true,
        needDealMargin = true,
        returnAction = function(self)
            --关闭按钮执行不同的操作 
            if params.onCloseCallback then
                params.onCloseCallback()
            end
            self:removeFromParent()
            
        end,
        isEnterAction = true,
        enterActionFunc = function(self)
            --获取公会神兽信息
            self:requestServer("Guild","GetGuildAngelInfo",function( response )
                -- body
                if response.Status == 0 then
                    angelInfo = response.Value
                    self:createAngelUI()
                end

            end)
        end
    })

  

    return self
end)

--界面构造函数
function GuildAngelLayer:ctor(params)

    self:initData()

    local w,h = self.mBgSprite:getContentSize().width,self.mBgSprite:getContentSize().height


    local layer = cc.LayerColor:create(cc.c4b(0,0,0,0))
    layer:setContentSize(cc.Director:getInstance():getWinSizeInPixels())
    layer:setTouchEnabled(true)
    self.mBgSprite:addChild(layer)
    layer:registerScriptTouchHandler(function( event )
        return true
    end)



    --创建大的背景图
    --[[local bg1 = cc.Sprite:create("gh_98.png")
    self.mBgSprite:addChild(bg1)
    bg1:setPosition(w * 0.5,h * 0.55)]]


    --创建神兽经验条
    local expBar = require("Common.ProgressBar").new({
        bgImage = "c_55.png",
        barImage = "c_56.png",
        currValue = 0,
        maxValue = 100,
        barType = ProgressBarType.eHorizontal,
        needLabel = true,
        needShadow = true,                  -- 是否需要阴影
        --percentView = true,
        font = _FONT_BUTTON,
        color = ColorList.ccWhite,
    })
    expBar:setPosition(w * 0.42,h * 0.07)
    expBar:setScaleX(0.9)
    self.mBgSprite:addChild(expBar)

    self.expBar = expBar

    --创建培养按钮
    local trainBt = ui.newButton({
        normalImage = "c_7.png",
        text = TR("培养"),
        clickAction = function( ... )
            if not angelInfo or not angelInfo.GuildAngelInfo then
                ui.showFlashView{parent = self, text = TR("正在加载神兽信息，请稍候"),}
                return
            end

            --如果神兽达到最高阶
            local maxStepCfg = (GuildAngelStepModel and GuildAngelStepModel.items and GuildAngelStepModel.items[GuildAngelStepModel.items_count])
                or (AngelStepModel and AngelStepModel[#AngelStepModel])
            local maxStepVal = (maxStepCfg and maxStepCfg.animalStep) or 10
            if (angelInfo.GuildAngelInfo.Step or 0) >= maxStepVal then
                ui.showFlashView{parent = self, text = TR("神兽等级已达到上限"),}
                return
            end

            --圣兽等阶不能超过神兽等级
            if angelInfo.GuildAngelInfo.Step >= angelInfo.GuildAngelInfo.Lv then
                ui.showFlashView{parent = self, text = TR("神兽等级已达到上限,请先在公会建设里面升级神兽建筑"),}
                return
            end 


            local count = NetworkResData:getGoodsCountByModelId(16050028)
            --玩家拥有超过消耗数量的神兽丹
            if count >= GuildConfig.items[1].animalRaised then
                --使用神兽丹
                self:requestServer("Guild","GuildAngelStepUp",function( response )
                    -- body 
                    if response.Status == 0 then

                        --检测公会神兽是否升阶 若升阶需要升阶动画
                        local needUpdateAni = false

                        if response.Value.GuildAngelInfo.Step > angelInfo.GuildAngelInfo.Step then
                            needUpdateAni = true
                        end

                        angelInfo = response.Value
                        --更新神兽UI
                        self:createAngelUI(needUpdateAni)

                        ui.showFlashView{parent = self, text = TR("成功培养神兽"),}

                    end

                end,
                {"00000000-0000-0000-0000-000000000000",16050028,GuildConfig.items[1].animalRaised})

            else
                ui.showFlashView{parent = self, text = TR("神兽丹数量不足"),}
                return
            end
        end
    })
    self.mBgSprite:addChild(trainBt)
    trainBt:setPosition(w * 0.9,h * 0.15)

    --显示培养消耗的神兽丹
    --神兽丹的图标
    local costPointSprite = cc.Sprite:create("dj_" .. GoodsModel.items[16050028].pic .. ".png")
    self.mBgSprite:addChild(costPointSprite)
    costPointSprite:setPosition(w * 0.88,h * 0.07)
    costPointSprite:setScale(0.6)
    local costPointCountLabel = ui.newLabel({
            text = GuildConfig.items[1].animalRaised,
            color = ColorList.ccWhite,
            size = 24,
            needOutLine = true,
            font = _FONT_BUTTON,
        })
    self.mBgSprite:addChild(costPointCountLabel)
    costPointCountLabel:setAnchorPoint(cc.p(0,0.5))
    costPointCountLabel:setPosition(cc.p(w * 0.88 + 20,h * 0.07))


    --创建神兽的背景图
    --[[local angelBg = cc.Sprite:create("yl_15.png")
    self.mBgSprite:addChild(angelBg)
    angelBg:setPosition(w * 0.225,h * 0.55)
    angelBg:setScaleY(0.85)
    angelBg:setScaleX(0.7)]]

    --创建右边的背景图
    local attrBg = cc.Scale9Sprite:create("gh_99.png")
    self.mBgSprite:addChild(attrBg)
    attrBg:setPosition(w * 0.705,h * 0.55)
    attrBg:setContentSize(w * 0.54,h * 0.7)

    local brushwork1,brushwork2 = cc.Sprite:create("c_20.png"),cc.Sprite:create("c_20.png")
    brushwork1:setPosition(w * 0.705,h * 0.84)
    brushwork2:setPosition(w * 0.705,h * 0.63)
    self.mBgSprite:addChild(brushwork1)
    self.mBgSprite:addChild(brushwork2)

     --创建神兽增益属性描述
    local addAttributeDescribe = ui.newLabel({
        text = TR("提升公会全员属性"),
        size = 26,
        color = ColorList.ccGold,
        font = _FONT_BUTTON,
        outlineColor = ColorList.ccOutline,
        needOutLine = true,
    })
    addAttributeDescribe:setPosition(w * 0.705,h * 0.85)
    self.mBgSprite:addChild(addAttributeDescribe)


    --创建神兽光环描述
    local haloDescribe = ui.newLabel({
        text = TR("神兽光环"),
        size = 26,
        color = ColorList.ccGold,
        font = _FONT_BUTTON,
        outlineColor = ColorList.ccOutline,
        needOutLine = true,
    })
    haloDescribe:setPosition(w * 0.705,h * 0.64)
    self.mBgSprite:addChild(haloDescribe)

    local line = cc.Sprite:create("c_19.png")
    self.mBgSprite:addChild(line)
    line:setPosition(w * 0.705,h * 0.68)

    --显示玩家拥有神兽丹的数量
    local picStr = "dj_" .. GoodsModel.items[16050028].pic .. ".png"
    --神兽丹的图标
    local pointSprite = cc.Sprite:create(picStr)
    self.mBgSprite:addChild(pointSprite)
    pointSprite:setPosition(w * 0.62,h * 0.96)
    pointSprite:setScale(0.6)
    local pointCountLabel = ui.newLabel({
            text = NumberToBigUnit(NetworkResData:getGoodsCountByModelId(16050028)),
            color = ColorList.ccWhite,
            size = 24,
            needOutLine = true,
            font = _FONT_BUTTON,
        })
    self.mBgSprite:addChild(pointCountLabel)
    pointCountLabel:setAnchorPoint(cc.p(0,0.5))
    pointCountLabel:setPosition(cc.p(w * 0.62 + 30,h * 0.96))

    self.pointCountLabel = pointCountLabel



    --创建当前公会属性加成的描述
    local curAddLabel = ui.newLabel({
        text = TR("当前加成"),
        size = 20,
        color = ColorList.ccBlack,
    })
    curAddLabel:setAnchorPoint(cc.p(0,0.5))
    curAddLabel:setPosition(w * 0.47,h * 0.78)
    self.mBgSprite:addChild(curAddLabel)

   

    --创建下级新增属性加成
    local nextAddLabel = ui.newLabel({
        text = TR("下级属性"),
        size = 20,
        color = ColorList.ccBlack,
    })
    nextAddLabel:setAnchorPoint(cc.p(0,0.5))
    nextAddLabel:setPosition(w * 0.47,h * 0.72)
    self.mBgSprite:addChild(nextAddLabel)


    --获取公会神兽信息
    --[[self:requestServer("Guild","GetGuildAngelInfo",function( response )
        -- body
        if response.Status == 0 then
            angelInfo = response.Value
            self:createAngelUI()
        end

    end)]]

end

--创建公会神兽界面
-- needUpdateAni 是否需要升阶动画
function GuildAngelLayer:createAngelUI( needUpdateAni )
    -- body
    --创建神兽动画
    --[[local angelFigure = figure.createFigure({
        heroModelID = 12010054,
        parent = self.mBgSprite,
        position = cc.p(0, 0),
        scale = 1,
    })]]
    local w,h = self.mBgSprite:getContentSize().width,self.mBgSprite:getContentSize().height

    --angel UI节点 方便更新
    if not self.angelUINode then
        self.angelUINode = cc.Node:create()
        self.mBgSprite:addChild(self.angelUINode)
    else
        self.angelUINode:removeAllChildren()
    end


    --设置当前玩家神兽丹的数量
    self.pointCountLabel:setString(NumberToBigUnit(NetworkResData:getGoodsCountByModelId(16050028)))
    
   
    --创建神兽光图标,一共有20级技能 用scrollview
    local iconView = ccui.ScrollView:create()
    iconView:setPosition(w * 0.47 - 2,h * 0.22)
    iconView:setContentSize(w * 0.48,h * 0.39)
    self.angelUINode:addChild(iconView)

    --创建光环图标
    local PositionArrange = require("System.SystemLayer"):getPositionArrange()
    --计算view的高度
    local viewH = 110 * math.ceil(#AngelStepModel / 5)
    --计算view的宽度
    local viewW = 110 * 5

    local arrange = PositionArrange:create(cc.p(50,viewH - 50),110,-110,500,99999999)

    for k,v in pairs(AngelStepModel) do
        
        local bg = ui.newButton({
            normalImage = v.pic .. ".png",
            clickAction = function( ... )
                --创建技能介绍messagebox
                local messageBox = require("Common.MessageBoxLayer").new({
                    bgImage = "c_43.png",
                    closeBtnImage = "c_15.png",
                    title = TR("光环属性"),
                    DIYUiCallback = function(target, BgSprite, mBgSize)
                        --创建光环图标
                        local icon = cc.Sprite:create(v.pic .. ".png")
                        BgSprite:addChild(icon)
                        icon:setPosition(mBgSize.width * 0.3,mBgSize.height * 0.65)
                        --光环名字
                        local nameLabel = ui.newLabel({
                                text = v.name,
                                needOutLine = true,
                                color = ColorList.ccPurple,
                                size = 36,
                                font = _FONT_BUTTON,
                            })
                        BgSprite:addChild(nameLabel)
                        nameLabel:setPosition(mBgSize.width * 0.6,mBgSize.height * 0.65)
                        --光环的描述的背景
                        local desLabelBg = cc.Sprite:create("gh_97.png")
                        BgSprite:addChild(desLabelBg)
                        desLabelBg:setPosition(mBgSize.width * 0.5,mBgSize.height * 0.45)

                        --创建光环的描述
                        local desLabel = ui.newLabel({
                            text = v.des,
                            x = mBgSize.width * 0.2,
                            y = mBgSize.height * 0.5,
                            size = 24,
                            align = ui.TEXT_ALIGN_LEFT,
                            color = ColorList.ccBlack,
                            dimensions = cc.size(mBgSize.width * 0.65,0),
                            font = _FONT_LiSHU,      
                        })
                        desLabel:setAnchorPoint(cc.p(0,1))
                        BgSprite:addChild(desLabel)


                        --创建确认按钮
                        local confirmBt = ui.newButton({
                                normalImage = "c_7.png",
                                text = TR("确定"),
                                clickAction = function( ... )
                                    target:removeFromParent()
                                end
                            })
                        confirmBt:setPosition(mBgSize.width * 0.5,mBgSize.height * 0.2)
                        BgSprite:addChild(confirmBt)
                    end    
                })
                self:addChild(messageBox)

            end
        })

        iconView:addChild(bg)
        bg:setPosition(arrange:arrange())


        --未激活的技能显示为灰色
        if angelInfo.GuildAngelInfo.Step < v.animalStep then
            bg:getRendererNormal():getSprite():setGray(true)
            bg:getRendererClicked():getSprite():setGray(true)
        end
    
    end

    iconView:setInnerContainerSize(cc.size(w * 0.45,viewH))
    iconView:setBounceEnabled(true)


    --创建神兽的图片
    local angelPic = cc.Sprite:create(AngelLvModel[angelInfo.GuildAngelInfo.Lv].animalPic .. ".png")
    self.angelUINode:addChild(angelPic)
    angelPic:setAnchorPoint(0.5,0)
    angelPic:setPosition(w * 0.225,h * 0.32)


     -- 创建神兽名字底图
    local angelNameBg = cc.Sprite:create("c_11.png")
    angelNameBg:setPosition(w * 0.225,h * 0.9)
    self.angelUINode:addChild(angelNameBg)
    


    --创建神兽的名字
    local angelNameLabel = ui.newLabel({
            text = ColorList.gold .. angelInfo.GuildAngelInfo.Lv .. ColorList.purple .. AngelLvModel[angelInfo.GuildAngelInfo.Lv].animalName,
            font = _FONT_BUTTON,
            size = 26,

        })
    self.angelUINode:addChild(angelNameLabel)
    angelNameLabel:setPosition(w * 0.225,h * 0.9)
    

    --创建神兽的星星 用等阶 step
    local starPos = cc.p(w * 0.1,h * 0.15)
    for i = 1,10 do
        local starPic = cc.Sprite:create("c_30.png")
        starPic:setPosition(starPos)
        self.angelUINode:addChild(starPic)
        
        --计算玩家当前星的位置
        local curStarIndex = angelInfo.GuildAngelInfo.Step % 10
        if angelInfo.GuildAngelInfo.Step > 0 and curStarIndex == 0 then
            curStarIndex = 10
        end


        --未达到等级显示为灰色
        if i > curStarIndex then
            starPic:setGray(true)
        end

        if i == curStarIndex and needUpdateAni then

            local effect = ui.newEffect({
                parent = bgSprite,
                effectName = "effect_ui_zhaohuanduiwu_lanlvjiang",
                position = cc.p(starPos.x + 1,starPos.y - 2),
                loop = false,
                endRelease = true,                       
                animation = "dianxing",
                endListener = function( ... )
                   
                end
            })
        
            self.angelUINode:addChild(effect)
        end
     
        starPos.x = starPos.x + 80

    end

    --计算神兽的经验

    --上一级用到的经验
    local lastStep = angelInfo.GuildAngelInfo.Step
    local lastStepExp = lastStep > 0 and AngelStepModel[lastStep].needExp or 0
    --当前需要达到的经验
    local nextStep = angelInfo.GuildAngelInfo.Step + 1
    nextStep = nextStep > #AngelStepModel and #AngelStepModel or nextStep
    local nextStepExp = AngelStepModel[nextStep].needExp
    --经验条需要显示的总经验
    local expTotal = nextStepExp - lastStepExp

    --当前经验
    local expCur = angelInfo.GuildAngelInfo.StepExp - lastStepExp

    if expTotal <= 0 then
        self.expBar:setMaxValue(1)
        self.expBar:doProgress(1, 0.2)
    else
        self.expBar:setMaxValue(expTotal)
        self.expBar:doProgress(expCur,0.2)
    end

    --计算当前神兽的总属性加成
    local vec = {
            [Fightattr.eAPADD] = TR("攻击:"),
            [Fightattr.eHPADD] = TR("血量:"),
            [Fightattr.eDEFADD] = TR("防御:"),
    }
    local curAddAP,curAddDF,curAddHP = 0,0,0
    --遍历等阶表计算增加属性
    for i = 1,angelInfo.GuildAngelInfo.Lv do
        if AngelLvModel[i].addAttrID == Fightattr.eAPADD then
            curAddAP = curAddAP + AngelLvModel[i].addAttrNum
        elseif AngelLvModel[i].addAttrID == Fightattr.eHPADD then
            curAddHP = curAddHP + AngelLvModel[i].addAttrNum
        elseif AngelLvModel[i].addAttrID == Fightattr.eDEFADD then
            curAddDF = curAddDF + AngelLvModel[i].addAttrNum
        end
    end

    --创建攻击TAG
    local apLabelTag = ui.newLabel({
        text = TR("攻击:"),
        size = 20,
        color = ColorList.ccBlack,
    })
    apLabelTag:setAnchorPoint(cc.p(0,0.5))
    apLabelTag:setPosition(w * 0.55,h * 0.78)
    self.angelUINode:addChild(apLabelTag)

    local curPos = cc.p(w * 0.55 + apLabelTag:getContentSize().width,h * 0.78)

    --创建攻击加成标签
    local apLabel = ui.newLabel({
            text = "+" .. curAddAP,
            color = ColorList.ccGreen,
            font = _FONT_BUTTON,
            size = 20,
            needOutLine = true,
        })
    apLabel:setAnchorPoint(cc.p(0,0.5))
    apLabel:setPosition(curPos)
    self.angelUINode:addChild(apLabel)

    curPos = cc.p(curPos.x + apLabel:getContentSize().width,h * 0.78)

     --创建防御TAG
    local dfLabelTag = ui.newLabel({
        text = TR("     防御:"),
        size = 20,
        color = ColorList.ccBlack,
    })
    dfLabelTag:setAnchorPoint(cc.p(0,0.5))
    dfLabelTag:setPosition(curPos)
    self.angelUINode:addChild(dfLabelTag)

    curPos = cc.p(curPos.x + dfLabelTag:getContentSize().width,h * 0.78)

    --创建防御加成标签
    local dfLabel = ui.newLabel({
            text = "+" .. curAddDF,
            color = ColorList.ccGreen,
            font = _FONT_BUTTON,
            size = 20,
            needOutLine = true,
        })
    dfLabel:setAnchorPoint(cc.p(0,0.5))
    dfLabel:setPosition(curPos)
    self.angelUINode:addChild(dfLabel)

    curPos = cc.p(curPos.x + dfLabel:getContentSize().width,h * 0.78)

    --创建血量TAG
    local hpLabelTag = ui.newLabel({
        text = TR("     血量:"),
        size = 20,
        color = ColorList.ccBlack,
    })
    hpLabelTag:setAnchorPoint(cc.p(0,0.5))
    hpLabelTag:setPosition(curPos)
    self.angelUINode:addChild(hpLabelTag)

    curPos = cc.p(curPos.x + hpLabelTag:getContentSize().width,h * 0.78)

    --创建血量加成标签
    local hpLabel = ui.newLabel({
            text = "+" .. curAddHP,
            color = ColorList.ccGreen,
            font = _FONT_BUTTON,
            size = 20,
            needOutLine = true,
        })
    hpLabel:setAnchorPoint(cc.p(0,0.5))
    hpLabel:setPosition(curPos)
    self.angelUINode:addChild(hpLabel)

    --创建下级属性增加的数量
    local nextLvInfo = AngelLvModel[angelInfo.GuildAngelInfo.Lv + 1]
    --如果有下一级的属性
    if nextLvInfo then

        --如果是属性加成
        if nextLvInfo.addAttrID == 0 then
            --属性ID为0 加成为buflist
            curPos = cc.p(w * 0.55,h * 0.72)

            local nextAttrTag = ui.newLabel({
                text = nextLvInfo.des,
                color = ColorList.ccGreen,
                font = _FONT_BUTTON,
                size = 20,
                needOutLine = true,
            })
            nextAttrTag:setAnchorPoint(cc.p(0,0.5))
            nextAttrTag:setPosition(curPos)
            self.angelUINode:addChild(nextAttrTag)

        else
            curPos = cc.p(w * 0.55,h * 0.72)

            local nextAttrTag = ui.newLabel({
                text = vec[nextLvInfo.addAttrID],
                size = 20,
                color = ColorList.ccBlack,
            })
            nextAttrTag:setAnchorPoint(cc.p(0,0.5))
            nextAttrTag:setPosition(curPos)
            self.angelUINode:addChild(nextAttrTag)

            curPos = cc.p(curPos.x + nextAttrTag:getContentSize().width,h * 0.72)

            --下级属性的加成数量
            local nextAttrLabel = ui.newLabel({
                text = "+" .. nextLvInfo.addAttrNum,
                color = ColorList.ccGreen,
                font = _FONT_BUTTON,
                size = 20,
                needOutLine = true,
            })
            nextAttrLabel:setAnchorPoint(cc.p(0,0.5))
            nextAttrLabel:setPosition(curPos)
            self.angelUINode:addChild(nextAttrLabel)
        end

    end

end

--初始化配置表数据
function GuildAngelLayer:initData( ... )
    -- body
    pcall(require, "Config.GuildAngelLvModel")
    pcall(require, "Config.GuildAngelStepModel")
    if not AngelLvModel then
        AngelLvModel = {}
        if GuildAngelLvModel and GuildAngelLvModel.items then
            for k,v in pairs(GuildAngelLvModel.items) do
                AngelLvModel[v.animalLV] = v
            end
        else
            for lv = 1, 10 do
                AngelLvModel[lv] = { animalLV = lv, animalName = TR("Thần Thú Công Hội"), animalPic = "c_105.png", addAttrID = 1, needGuildLv = lv }
            end
        end
    end
    if not AngelStepModel then
        AngelStepModel = {}
        --从step 1开始计数
        if GuildAngelStepModel and GuildAngelStepModel.items then
            for k,v in pairs(GuildAngelStepModel.items) do
                if v.animalStep > 0 then
                    AngelStepModel[v.animalStep] = v
                end
            end
        else
            for st = 1, 10 do
                AngelStepModel[st] = { animalStep = st, needExp = st * 1000, addAttrValue = st * 100 }
            end
        end
    end
end

--请求服务器数据
function GuildAngelLayer:requestServer(module,method,callBack,arg)
    local localCallBack = {
       ["Guild"] = {
           ["GetGuildAngelInfo"] = {
               ["callBack"] = function(response)
                   --获取玩家的公会神兽信息
                   if response.Status == 0 then
                       angelInfo = response.Value.GuildAngelInfo
                   end
               end
           },
           ["GuildAngelStepUp"] = {
               ["callBack"] = function(response)
                    --培养公会神兽
                    if response.Status == 0 then
                        
                    end
               end
           },                        
       },
       
    }
    LoadingWait:begin()
    HttpRequest(module, method, arg or {}, 
        function(response)
            LoadingWait:ends()
            localCallBack[module][method].callBack(response)
            local result = callBack and callBack(response)
        end  
    )
    
end



return GuildAngelLayer