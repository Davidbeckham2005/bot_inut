--[[
--    文件名：System.IllustratedHandbookLayer.lua
--    描述：图鉴界面
--    创建人：肖湘
--    创建时间：2014-09-19
--]]

require("Config.EquipModel")
require("Config.QualityModel")
require("Config.HeroModel")
require("Config.TreasureModel")

--本地的玩家获得物品数据
local info

local PageTag = {
    eHero      = 1,
    eTreasure  = 2,
    eEquipment = 3,
    ePet       = 4,
    eYaoHun    = 5,
}

local btInfo = {
    {title = TR("人物"), tag = PageTag.eHero,     createFunc = "createHero"},
    {title = TR("宝物"), tag = PageTag.eTreasure, createFunc = "createTreasure"},
    {title = TR("宠物"), tag = PageTag.ePet,      createFunc = "createPet"},
    {title = TR("妖魂"), tag = PageTag.eYaoHun,   createFunc = "createYaoHun"},
}

table.sort(btInfo, function ( l, r )
    return l.tag < r.tag
end)

local viewVec = {}
local createFunc = {}

local alive

local PositionArrange = require("System.SystemLayer"):getPositionArrange()

local IllustratedHandbookLayer = class("IllustratedHandbookLayer", function()
    local self
    self = require("Common.ModalColorLayer").new({
        color4B         = cc.c4b(0, 0, 0, 120),
        title           = TR("图鉴"),
        bgImage         = "c_36.png",
        closeBtnImage   = "c_15.png",
        onCloseCallback = function()
            --关闭按钮执行不同的操作
            alive = false
            self:removeFromParent()
        end
    })
    return self
end)

function IllustratedHandbookLayer:ctor( ... )
    local w,h = self.mBgSize.width, self.mBgSize.height

    self:requestServer("Handbook","GetHandbook",{},function( response )
        if response.Value and response.Status == 0 then
            self:ctorUI()
        else
            self:removeFromParent()
        end
    end)

    alive = true
end

--[[{
    [
        HandBookType:图鉴类型(装备:1 宝物:2 学员:3)
        HandBookList:模型Id的List
    ]
}]]
function IllustratedHandbookLayer:valid(id,type)
    -- body
    for k,v in pairs(info) do
        if v.HandBookType == type then
            for m,n in pairs(v.HandBookList) do             
                if n == id then
                    return true
                end
            end
        end
    end
    return false
end

function IllustratedHandbookLayer:ctorUI()
    local w,h = self.mBgSize.width,self.mBgSize.height
    viewVec = {}

    local arrange = PositionArrange:create(cc.p(w * 0.2, h * 0.748), 160, 50, 1000, 1000)
    for _, v in ipairs(btInfo) do
        local bt
        bt = ui.newButton({
            normalImage     = "c_10.png",
            lightedImage    = "c_9.png",
            text            = v.title,
            textColor       = ColorList.ccWhite,
            outlineColor    = ColorList.ccOutline,
            outlineSize     = 2,
            position        = arrange:arrange(),
            titlePosRateY   = 0.4,
            fontSize        = 26,
            clickAction     = function()
                if self.curBt == bt then
                    return
                else
                   bt:getExtendNode():stopAllActions()
                   bt:getRendererClicked():setVisible(true)
                   bt:getRendererClicked():setScale(1.1)
                   bt:setHighlighted(true)

                   local result = self.curBt and self.curBt:setHighlighted(false)
                   result = self.curBt and self.curBt:setEnabled(true)

                   self.curBt = bt
                end

                for _, v in pairs(viewVec) do
                    local _ = v and v:setVisible(false)
                end

                --创建界面
                if viewVec[v.tag] then
                    viewVec[v.tag]:setVisible(true)
                    viewVec[v.tag]:jumpToTop()
                else
                    local _ = self[v.createFunc] and self[v.createFunc](self, v.tag)
                end
            end
        })
        self.mBgSprite:addChild(bt)

        --默认选项
        local _ = v.tag == btInfo[1].tag and bt.mClickAction()
    end

    --创建按钮下面的横线
    local lineSprite = cc.Sprite:create("c_38.png")
    lineSprite:setPosition(w * 0.5,h * 0.7 + 1)
    self.mBgSprite:addChild(lineSprite)
end

--创建shader
function IllustratedHandbookLayer:createGrayShader( ... )
    if not rawget(self, "_grayProgram") then
        local ok, program = pcall(function()
            if not cc or not cc.GLProgram or not cc.GLProgram.createWithFilenames then
                return nil
            end
            local p = cc.GLProgram:createWithFilenames("example_greyScale.vsh", "example_greyScale.fsh")
            if p then
                if p.bindAttribLocation then
                    p:bindAttribLocation(cc.ATTRIBUTE_NAME_POSITION, cc.VERTEX_ATTRIB_POSITION)
                    p:bindAttribLocation(cc.ATTRIBUTE_NAME_COLOR, cc.VERTEX_ATTRIB_COLOR)
                    p:bindAttribLocation(cc.ATTRIBUTE_NAME_TEX_COORD, cc.VERTEX_ATTRIB_TEX_COORDS)
                end
                if p.link then p:link() end
                if p.updateUniforms then p:updateUniforms() end
            end
            return p
        end)
        self._grayProgram = (ok and program) or nil
        self.program = self._grayProgram
    end
    return rawget(self, "_grayProgram")
end


--创建英雄列表
function IllustratedHandbookLayer:createHero()
    local w,h = self.mBgSize.width,self.mBgSize.height

    local view = ccui.ListView:create()
    view:setPosition(w * 0.1, h * 0.068)
    view:setBounceEnabled(true)
    view:setContentSize(900, 401)
    self.mBgSprite:addChild(view)
    
    --英雄的显示需要分5个等级,等级从小到大，先查找英雄的信息
    local heroInfo = {
        {},{},{},{},{},
    }

    --分阵营排列橙色和红色的英雄 1,2,3
    local raceInfo = {
        [0] = {},
        [1] = {},
        [2] = {},
        [3] = {},
    } 

    --需要特殊处理下排序的位置
    local arrangeList = {
        12011004,--犬夜叉
        12012005,--杀生丸
        12013005,--奈落
        12011003,--桔梗
        12012004,--翠子
        12012003,--奏姬
        12011002,-- 斗牙王
        12013003,--刹那猛丸
        12013004,--神久夜
        12011005,--戈薇
        12011006,--弥勒
        12011007,--珊瑚
        12011008,--钢牙
        12012006,-- 邪见
        12012007,-- 娑罗
        12012008,--琥珀
        12012009,-- 瞳子
        12013007,--魍魉丸
        12013006,--神无
        12013008,--神乐
        12013009,--白童子
        12011009,--七宝
        12012010,-- 小玲
        12013010,--白夜
    }

    --不显示出来的英雄
    local ignoreHeroList = {
        [12011054] = true,  --妖犬夜叉
        --[12011002] = true,    --豆芽王
        --[12012004] = true,    --翠子
        --[12013003] = true,    --刹那猛丸
    }

    for k, v in pairs (HeroModel.items) do
        local starLV = QualityModel.items[v.quality].starLV
        if v.specialType == 0 then
            local item = clone(v)
            --删除不显示出来的英雄
            if not ignoreHeroList[v.ID] then
                table.insert(heroInfo[starLV],item)
            end

            for m,n in pairs(arrangeList) do
                if item.ID == n then
                    item.quality = item.quality + #arrangeList - m + 1
                end
            end
        end
    end

    --把橙色人物分阵营排列
    for k, v in pairs(heroInfo[5]) do
        table.insert(raceInfo[v.raceID],v)
    end

    --插入阵营 目前3个阵营
    heroInfo[5] = raceInfo[3]
    heroInfo[6] = raceInfo[2]
    heroInfo[7] = raceInfo[1]
    heroInfo[8] = raceInfo[0]
    
    --创建显示对象
    local colorList = {ColorList.ccWhite, ColorList.ccGreen, ColorList.ccBlue, 
        ColorList.ccPurple, ColorList.ccOranger,ColorList.ccOranger,ColorList.ccOranger,ColorList.ccOranger}

    local nameList = {TR("白色人物"), TR("绿色人物"),TR("蓝色人物"),TR("紫色人物"),TR("奈落"), TR("杀生丸"),TR("犬夜叉"),TR("中立")}
    local titleBgSize = ui.getImageSize("xt_7.png")

    for i = #heroInfo, 1, -1 do
        local widget = ccui.Widget:create()
        local titleH = 120
        local lineH = 120
        local h  = titleH + lineH * math.ceil(#heroInfo[i] / 7) - 30

        --创建星级标题
        local starBg = cc.Sprite:create("xt_7.png")
        starBg:setPosition(220,h - 40)
        widget:addChild(starBg)

        local tempLabel = ui.newLabel({
            text        = nameList[i] or "",
            x           = 25,
            y           = titleBgSize.height / 2,
            font        = _FONT_PANGWA,
            size        = 22,
            color       = colorList[i] or ColorList.ccOranger,
            needOutLine = true,
        })
        tempLabel:setAnchorPoint(cc.p(0, 0.5))
        starBg:addChild(tempLabel)

        --创建cardnode
        local cardNodeArrange = PositionArrange:create(cc.p(80, h - titleH), 125, -120, 800, 9999999)

        --依照资质排序从高到低
        table.sort(heroInfo[i], function( a, b ) 
            return a.quality > b.quality 
        end)

        local id
        id = cc.Director:getInstance():getScheduler():scheduleScriptFunc(function() 
            cc.Director:getInstance():getScheduler():unscheduleScriptEntry(id)
          
            if not alive then
                return
            end

            for k,v in pairs(heroInfo[i]) do
                local heroCardNode = createCardNode({
                    resourceTypeSub     = ResourcetypeSub.eHero,
                    modelId             = v.ID,
                    cardShowAttrs       = {CardShowAttr.eName, CardShowAttr.eBorder, CardShowAttr.eHeroRace},
                    isTouch             = true,
                    --没有获得的不显示边框上的动画效果
                    superHeroNeedEffect = self:valid(v.ID,3),
                    callFunc            = function()
                        --创建英雄详细信息界面
                        local HeroInforLayer = require("Hero.HeroInforLayer").new({modelId = v.ID})
                        HeroInforLayer:setLocalZOrder(9999999)
                        cc.Director:getInstance():getRunningScene():addChild(HeroInforLayer)
                    end
                })
                heroCardNode:setPosition(cardNodeArrange:arrange())
                widget:addChild(heroCardNode)

                --判定玩家是否获得过该英雄
                if not self:valid(v.ID,3) then                
                    heroCardNode:setGray(true)
                    heroCardNode.mShowAttrControl[CardShowAttr.eName].label:setColor(cc.c3b(100, 100, 100))
                end
            end            
        end,(5 - i) * 0.2, false) 

        widget:setContentSize(cc.size(view:getContentSize().width, h))
        --没有的不显示
        local result = #heroInfo[i] ~= 0 and view:pushBackCustomItem(widget)
    end

    viewVec[PageTag.eHero] = view
end

--创建装备列表
function IllustratedHandbookLayer:createEquipment()
    local w,h = self.mBgSize.width,self.mBgSize.height

    local view = ccui.ListView:create()
    view:setPosition(w * 0.1,h * 0.068)
    view:setContentSize(900,401)
    self.mBgSprite:addChild(view)
    view:setBounceEnabled(true)

    local infoVec = {
        {["str"] = TR("武 器:"),["typeID"] = ResourcetypeSub.eWeapon},
        {["str"] = TR("盔 甲:"),["typeID"] = ResourcetypeSub.eClothes},
        {["str"] = TR("头 盔:"),["typeID"] = ResourcetypeSub.eHelmet},
        {["str"] = TR("项 链:"),["typeID"] = ResourcetypeSub.eNecklace},
    }
    local cardInfo = {
        {},{},{},{}
    }
    --找到所有的物品
    for k, v in pairs (EquipModel.items) do
       for m,n in pairs(infoVec) do
            local result = n.typeID == v.typeID and table.insert(cardInfo[m],v)
       end
    end

    --创建显示对象
    --创建显示对象
    for k,v in pairs(cardInfo) do
        --依照资质排序从高到低
        table.sort(v,function(a,b) return a.quality > b.quality end)

        local count = 0
        for x,y in pairs(v) do
            if y.ifLead then
                for i = x + 1,#v do
                    if v[i].name == y.name then
                        y.removeFlag = 1
                        count = count + 1
                    end
                end
            end
        end

        local widget = ccui.Widget:create()
        --[[
        计算contentSize高参数
        ]]
        local titleH = 120
        local lineH = 120
        local h  = titleH + lineH * math.ceil((#v - count) / 7) - 30
        --创建标题
        local title = ui.createLabelWithBg({
            bgFilename  = "xt_7.png",
            labelStr    = infoVec[k].str,
            size        = 26,
            color       = cc.c3b(251,254,0),
            outlineColor = ColorList.ccOutline,
            outlineSize = 2,
            font        = _FONT_BUTTON,
            offset      = 20,
            needOutLine = true,
        })
        title:setPosition(220,h - 40)
        widget:addChild(title)

        --创建cardnode
        local cardNodeArrange = PositionArrange:create(cc.p(80,h - titleH),125,-120,800,9999999)

        local id
        id = cc.Director:getInstance():getScheduler():scheduleScriptFunc(function() 
            cc.Director:getInstance():getScheduler():unscheduleScriptEntry(id)
            for m,n in pairs(v) do
                if not n.removeFlag then
                    local nameOutlineColor = QualityModel.items[n.quality].colorLV == 1 and ColorList.ccOutline or nil
                    local cardNode = createCardNode({
                        resourceTypeSub     = infoVec[k].typeID,
                        modelId             = n.ID,
                        cardShowAttrs       = {CardShowAttr.eName, CardShowAttr.eBorder,},
                        nameOutlineColor    = nameOutlineColor,
                        isTouch             = true,
                        --没有获得的不显示边框上的动画效果
                        superHeroNeedEffect = self:valid(n.ID,1),
                        callFunc            = function()
                            --创建装备属性显示界面
                            local layer = require("Equipment.EquipmentInfoLayer").new({
                                modelId = n.ID,
                                resourceTypeSub = infoVec[k].typeID,
                            })
                            layer:setLocalZOrder(9999999)
                            cc.Director:getInstance():getRunningScene():addChild(layer)
                        end
                    })
                    cardNode:setPosition(cardNodeArrange:arrange())
                    widget:addChild(cardNode)

                    --判断玩家是否获得该装备
                    if not self:valid(n.ID,1) then
                       cardNode:setGray(true)
                       cardNode.mShowAttrControl[CardShowAttr.eName].label:setColor(cc.c3b(100,100,100))
                    end
                end
            end
        end,(k - 1) * 0.1,false) 

        widget:setContentSize(cc.size(view:getContentSize().width,h))
        view:pushBackCustomItem(widget)
    end

    viewVec[PageTag.eEquipment] = view
end

--创建宝物列表
function IllustratedHandbookLayer:createTreasure()
    local w,h = self.mBgSize.width,self.mBgSize.height

    local view = ccui.ListView:create()
    view:setPosition(w * 0.1, h * 0.068)
    view:setContentSize(900, 401)
    view:setBounceEnabled(true)
    self.mBgSprite:addChild(view)

    local infoVec = {
        {["str"] = TR("妖笺:"),["typeID"] = ResourcetypeSub.eBook},
        {["str"] = TR("御驾:"),["typeID"] = ResourcetypeSub.eHorse},
    }
    local cardInfo = {
        {},{}
    }

    --找到所有的物品
    for k, v in pairs (TreasureModel.items) do
        for m,n in pairs(infoVec) do
            local result = n.typeID == v.typeID and table.insert(cardInfo[m],v)
        end
    end

    --创建显示对象
    --创建显示对象
    for k,v in pairs(cardInfo) do
        --依照资质排序从高到低
        table.sort(v,function(a,b) return a.quality > b.quality end)

        local widget = ccui.Widget:create()
        --[[
        计算contentSize高参数
        ]]
        local titleH = 120
        local lineH = 120
        local h  = titleH + lineH * math.ceil(#v / 7) - 30
        --创建标题
        local title = ui.createLabelWithBg({
            bgFilename      = "xt_7.png",
            labelStr        = infoVec[k].str,
            size            = 26,
            color           = cc.c3b(251,254,0),
            outlineColor    = ColorList.ccOutline,
            outlineSize     = 2,
            font            = _FONT_BUTTON,
            offset          = 20,
            needOutLine     = true,
        })
        title:setPosition(220,h - 40)
        widget:addChild(title)

        --创建cardnode
        local cardNodeArrange = PositionArrange:create(cc.p(80,h - titleH), 125, -120, 800, 9999999)
        local id
        id = cc.Director:getInstance():getScheduler():scheduleScriptFunc(function() 
            cc.Director:getInstance():getScheduler():unscheduleScriptEntry(id)
            for m,n in pairs(v) do
                local nameOutlineColor = QualityModel.items[n.quality].colorLV == 1 and ColorList.ccOutline or nil
                local cardNode = createCardNode({
                    resourceTypeSub     = infoVec[k].typeID,
                    modelId             = n.ID,
                    cardShowAttrs       = {CardShowAttr.eName, CardShowAttr.eBorder,},
                    nameOutlineColor    = nameOutlineColor,
                    isTouch             = true,
                    superHeroNeedEffect = self:valid(n.ID,2),
                    callFunc            = function()
                        --创建宝物属性显示界面
                        local layer = require("Equipment.EquipmentInfoLayer").new({
                            modelId         = n.ID,
                            resourceTypeSub = infoVec[k].typeID,
                        })
                        layer:setLocalZOrder(9999999)
                        cc.Director:getInstance():getRunningScene():addChild(layer)
                    end
                })
                cardNode:setPosition(cardNodeArrange:arrange())
                widget:addChild(cardNode)

                --判断玩家是否获得该宝物
                if not self:valid(n.ID,2) then 
                    cardNode:setGray(true)
                    cardNode.mShowAttrControl[CardShowAttr.eName].label:setColor(cc.c3b(100,100,100))
                end
            end
            
        end,(k - 1) * 0.1,false) 

        widget:setContentSize(cc.size(view:getContentSize().width,h))
        view:pushBackCustomItem(widget)
    end
    viewVec[PageTag.eTreasure] = view
end

-- 宠物图鉴
function IllustratedHandbookLayer:createPet( ... )
    local w,h = self.mBgSize.width,self.mBgSize.height

    local view = ccui.ListView:create()
    view:setPosition(w * 0.1, h * 0.068)
    view:setBounceEnabled(true)
    view:setContentSize(900, 401)
    self.mBgSprite:addChild(view)

    -- 宠物根据颜色品级来分组
    local petList = {}
    for k,v in pairs(PetModel.items) do
        local colorLv = getColorLvByQuality(v.quality)
        if not petList[colorLv] then
            petList[colorLv] = {}
        end
        table.insert(petList[colorLv], v)
    end

    local titleBgSize = ui.getImageSize("xt_7.png")

    for i = table.maxn(petList), 1, -1 do
        if petList[i] then
            local widget = ccui.Widget:create()
            local titleH = 120
            local lineH = 120
            local h  = titleH + lineH * math.ceil(#petList[i] / 7) - 30
    
            --创建星级标题
            local groupBg = cc.Sprite:create("xt_7.png")
            groupBg:setPosition(220, h - 40)
            widget:addChild(groupBg)
    
            local tempLabel = ui.newLabel({
                text        = colorLV2Text(i) .. " " .. TR("宠物"),
                x           = 25,
                y           = titleBgSize.height / 2,
                font        = _FONT_PANGWA,
                size        = 22,
                color       = GetColorByColorLv(i, 1),
                needOutLine = true,
            })
            tempLabel:setAnchorPoint(cc.p(0, 0.5))
            groupBg:addChild(tempLabel)
    
            --创建cardnode
            local cardNodeArrange = PositionArrange:create(cc.p(80, h - titleH), 125, -120, 800, 9999999)
    
            --依照资质排序从高到低
            table.sort(petList[i], function( a, b ) 
                return a.quality > b.quality 
            end)
    
            local id
            id = cc.Director:getInstance():getScheduler():scheduleScriptFunc(function() 
                cc.Director:getInstance():getScheduler():unscheduleScriptEntry(id)
              
                if not alive then
                    return
                end
    
                for k, v in ipairs(petList[i]) do
                    local petCardNode = createCardNode({
                        resourceTypeSub     = ResourcetypeSub.ePet,
                        modelId             = v.ID,
                        cardShowAttrs       = {CardShowAttr.eName, CardShowAttr.eBorder},
                        isTouch             = true,
                        callFunc            = function()
                            local layer = require("Pet.PetDetailViewLayer").new({
                                    ModelId = v.ID,
                                })
                            cc.Director:getInstance():getRunningScene():addChild(layer, 256)
                        end
                    })
                    petCardNode:setPosition(cardNodeArrange:arrange())
                    widget:addChild(petCardNode)
    
                    --判定玩家是否获得过该英雄
                    if not self:valid(v.ID, 6) then                
                        petCardNode:setGray(true)
                        petCardNode.mShowAttrControl[CardShowAttr.eName].label:setColor(cc.c3b(100, 100, 100))
                    end
                end            
            end,(5 - i) * 0.2, false) 
    
            widget:setContentSize(cc.size(view:getContentSize().width, h))
            --没有的不显示
            local result = #petList[i] ~= 0 and view:pushBackCustomItem(widget)
        end
    end

    viewVec[PageTag.ePet] = view
end

-- 妖魂图鉴
function IllustratedHandbookLayer:createYaoHun( ... )
    local w,h = self.mBgSize.width,self.mBgSize.height

    local view = ccui.ListView:create()
    view:setPosition(w * 0.1, h * 0.068)
    view:setBounceEnabled(true)
    view:setContentSize(900, 401)
    self.mBgSprite:addChild(view)

    -- 宠物根据颜色品级来分组
    local yaoHunList = {}
    for k, v in pairs(ZhenjueModel.items) do
        if not yaoHunList[v.colorLV] then
            yaoHunList[v.colorLV] = {}
        end
        table.insert(yaoHunList[v.colorLV], v)
    end

    local titleBgSize = ui.getImageSize("xt_7.png")

    for i = table.maxn(yaoHunList), 1, -1 do
        if yaoHunList[i] then
            local widget = ccui.Widget:create()
            local titleH = 120
            local lineH = 120
            local h  = titleH + lineH * math.ceil(#yaoHunList[i] / 7) - 30
    
            --创建星级标题
            local groupBg = cc.Sprite:create("xt_7.png")
            groupBg:setPosition(220, h - 40)
            widget:addChild(groupBg)
    
            local tempLabel = ui.newLabel({
                text        = colorLV2Text(i) .. " " .. TR("妖魂"),
                x           = 25,
                y           = titleBgSize.height / 2,
                font        = _FONT_PANGWA,
                size        = 22,
                color       = GetColorByColorLv(i, 1),
                needOutLine = true,
            })
            tempLabel:setAnchorPoint(cc.p(0, 0.5))
            groupBg:addChild(tempLabel)
    
            --创建cardnode
            local cardNodeArrange = PositionArrange:create(cc.p(80, h - titleH), 125, -120, 800, 9999999)
    
            --依照资质排序从高到低
            table.sort(yaoHunList[i], function( a, b )
                if a.typeID == b.typeID then
                    return a.quality > b.quality
                else
                    return a.typeID < b.typeID
                end
            end)
    
            local id
            id = cc.Director:getInstance():getScheduler():scheduleScriptFunc(function() 
                cc.Director:getInstance():getScheduler():unscheduleScriptEntry(id)
              
                if not alive then
                    return
                end
    
                for k, v in ipairs(yaoHunList[i]) do
                    local yaoHunCardNode = createCardNode({
                        resourceTypeSub     = ResourcetypeSub.eZhenjue,
                        modelId             = v.ID,
                        cardShowAttrs       = {CardShowAttr.eName, CardShowAttr.eBorder, CardShowAttr.eZhenJueType},
                        isTouch             = true,
                    })
                    yaoHunCardNode:setPosition(cardNodeArrange:arrange())
                    widget:addChild(yaoHunCardNode)
    
                    --判定玩家是否获得过该英雄
                    if not self:valid(v.ID, 7) then                
                        yaoHunCardNode:setGray(true)
                        yaoHunCardNode.mShowAttrControl[CardShowAttr.eName].label:setColor(cc.c3b(100, 100, 100))
                    end
                end            
            end,(5 - i) * 0.2, false) 
    
            widget:setContentSize(cc.size(view:getContentSize().width, h))
            --没有的不显示
            local result = #yaoHunList[i] ~= 0 and view:pushBackCustomItem(widget)
        end
    end

    viewVec[PageTag.eYaoHun] = view
end

--需要从服务器获取玩家获取过的物品信息
function IllustratedHandbookLayer:requestServer(module, method, arg, callBack)
    -- body
    local methodVec = {
        ["Handbook"] = {
            ["GetHandbook"] = {
                ["callBack"] = function(response)
                    -- body
                    if response.Value and response.Status == 0 then
                        info = response.Value
                    else
                    end
                end
            }
        },
    }

    LoadingWait:begin(self)
    HttpRequest(module, method, arg, function(response)
        LoadingWait:ends()
        --执行本地回调函数
        methodVec[module][method].callBack(response)
        --执行外部回调函数
        local result = callBack and callBack(response)
    end)
end

return IllustratedHandbookLayer