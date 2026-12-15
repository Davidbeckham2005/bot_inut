--[[
    文件名：System.Strategy.lua
    描述：游戏攻略界面
    创建人：xiaoxiang
    创建时间：2014.9.18
-- ]]

require("Data.Equipment")

local PositionArrange = require("System.SystemLayer"):getPositionArrange()

local alive = false

local Strategy = class("Strategy", function()
    local self
    self = require("Common.ModalColorLayer").new({
        color4B = cc.c4b(0, 0, 0, 120),
        title = TR("攻略"),
        bgImage = "c_64.png",     
        closeBtnImage = "c_15.png",       
        onCloseCallback = function()
            --关闭按钮执行不同的操作
            self:removeFromParent()
        end
    })
    return self
end)

function Strategy:ctor()
    alive = true
    self:registerScriptHandler(function(event)
        if event == "cleanup" then
            alive = false
        end
    end)

    local w,h = self.mBgSize.width,self.mBgSize.height
    --设置一下关闭按钮的位置
    self.mCloseButton:setPosition(w * 0.92,h * 0.95)

    --游戏设置的标题
       --[[local title = ui.createLabelWithBg({
        bgFilename = "c_20.png",
        labelStr = TR("攻略"),
        color = ColorList.ccWhite,
        outlineColor = ColorList.ccOutline,
        outlineSize = 2,
        fontSize = 30,
        offsetY = 10,
        offset = 50,  
        needOutLine  = true,            
    })
    title:setPosition(w * 0.5,h * 0.905)
    self.mBgSprite:addChild(title)]]


    local listView = ccui.ListView:create()
    listView:setBounceEnabled(true)
    listView:setContentSize(530,525)
    listView:setPosition(60,35)
    self.mBgSprite:addChild(listView)

    
    local function jumpBt(image,title,jumpID)
        -- body
        local bt =  ui.newButton({
            normalImage = image,
            clickAction = function(parameters)
                ShowSubModule({
                    subModuleId = jumpID,
                    callBack = function()
                        --self:removeFromParent()
                    end
                })
            end
        })
        local titleLabel = ui.newLabel({
                text = title,
                size = 22,
                color = ColorList.ccBlack,
            })
        titleLabel:setMaxLineWidth(200)
        titleLabel:setAnchorPoint(cc.p(0.5,1))
        titleLabel:setPosition(70,-10)
        bt:addChild(titleLabel)
        return bt
    end

    local function groupJumpBtWidget( imageVec,titleStrVec,jumpIDVec )
        -- body
         --创建提升战力的内容
        local contet = ccui.Widget:create()
        local node = ccui.Widget:create()
        contet:addChild(node)
        local arrange = PositionArrange:create(cc.p(150,-50),240,-190,400,9999999)
        for i = 1,#imageVec do
            bt = jumpBt(imageVec[i],titleStrVec[i],jumpIDVec[i])
            node:addChild(bt)
            bt:setPosition(arrange:arrange())
        end
        contet:setContentSize(cc.size(530,math.abs(arrange.curPos.y) + 140))
        node:setPositionY(math.abs(arrange.curPos.y) + 140)

        return contet
    end



    --创建提升战力
    local cell = ccui.Widget:create()
    cell:setContentSize(cc.size(530,525 * 0.2))
    
    local item1 = cell
    local title = ui.newButton({
            normalImage = "xt_9.png",
            text = TR("提升战力"),
            fontSize = 28,
            titlePosRateY = 0.45,
            outlineColor = ColorList.ccOutline,
            outlineSize = 2,
            position = cc.p(530 * 0.51,525 * 0.5 * 0.2),
            clickAction = function(parameters)
                local imageVec = {"c_113.png","c_140.png","c_117.png","c_127.png",}
                local titleStrVec = {
                    TR("装备强化进阶，提升大量属性"),
                    TR("人物升级和突破，提升大量属性"),
                    TR("提升主角属性资质，开启小伙伴位置"),
                    TR("提升上阵人物属性，增加耐力上限"),
                }
                local jumpIDVec = {
                        ModuleSub.eEquipLvUp,
                        ModuleSub.eHeroLvUp,
                        ModuleSub.ePracticeLightenStar,
                        ModuleSub.ePracticeShrine,
                }
                local index = listView:getIndex(item1)
                if item1.flag then
                    listView:removeItem(index + 1)
                    item1.flag = nil
                else
                    listView:insertCustomItem(groupJumpBtWidget(imageVec,titleStrVec,jumpIDVec),index + 1)
                    item1.flag = true
                end
            end
        })
    cell:addChild(title)
    title:setPressedActionEnabled(false)
    listView:pushBackCustomItem(cell)


    --创建装备获取
    cell = ccui.Widget:create()
    cell:setContentSize(cc.size(530,525 * 0.2))

    local item2 = cell
    title = ui.newButton({
            normalImage = "xt_10.png",
            text = TR("装备获取"),
            fontSize = 28,
            titlePosRateY = 0.45,
            outlineColor = ColorList.ccOutline,
            outlineSize = 2,
            position = cc.p(530 * 0.51,525 * 0.5 * 0.2),
            clickAction = function(parameters)
                local imageVec = {"c_108.png","c_118.png","c_114.png","c_146.png"}  -- ,"c_170.png"
                local titleStrVec = {
                    TR("获得蓝色装备，助你前期推图轻松"),
                    TR("挑战精英首领，可获得蓝色和紫色装备"),
                    TR("可获得和主角搭配的紫色套装碎片"),
                    TR("获得大量宝物和宝物碎片，运气好还有橙色宝物碎片哦"),
                    -- TR("装备铸造可获得紫色或橙色装备"),
                }
                local jumpIDVec = {
                    ModuleSub.eChallengeGrab,
                    ModuleSub.eBattleElite,
                    ModuleSub.eChallengeGGZJ,
                    ModuleSub.eBattleBoss,
                    -- ModuleSub.eEquipRecruit,
                    -- ModuleSub.ePracticeTeamCopy
                }
                local index = listView:getIndex(item2)
                if item2.flag then
                    listView:removeItem(index + 1)
                    item2.flag = nil
                else
                    listView:insertCustomItem(groupJumpBtWidget(imageVec,titleStrVec,jumpIDVec),index + 1)
                    item2.flag = true
                end
            end
        })
    cell:addChild(title)
    title:setPressedActionEnabled(false)
    listView:pushBackCustomItem(cell)

    --创建突破石
    cell = ccui.Widget:create()
    cell:setContentSize(cc.size(530,525 * 0.2))

    local item3 = cell
    title = ui.newButton({
            normalImage = "xt_11.png",
            text = TR("常用物品"),
            fontSize = 28,
            titlePosRateY = 0.45,
            outlineColor = ColorList.ccOutline,
            outlineSize = 2,
            position = cc.p(530 * 0.51,525 * 0.5 * 0.2),
            clickAction = function(parameters)
                --[[local imageVec = {"c_147.png","c_111.png","c_126.png",}
                local titleStrVec = {
                    TR("挑战冒险战役，有概率获得通关宝箱有大量突破石"),
                    TR("神秘商店有概率刷出突破石"),
                    TR("主角突破到一定阶数，可领取突破石"),                  
                }
                local jumpIDVec = {
                    ModuleSub.eBattleNormal,
                    ModuleSub.eMysteryShop,
                    ModuleSub.eOpenActivity,
                }]]
                local content = ccui.Widget:create()
                local contentLabel = ui.newLabel({
                    text = TR("\t\t突破石:用于人物突破\n获得途径:冒险战役,战役通关宝箱,神秘商店,\n开服活动\n\n\n\t\t魂晶:用于人物升级\n获得途径:冒险战役,人物转化,商城购买"),
                    size = 24,                       
                    color = ColorList.ccBlack,
                })
                contentLabel:setAnchorPoint(cc.p(0,0))
                contentLabel:setPositionX(50)
                contentLabel:setPositionY(0)
                --contentLabel:setPosition(cc.p(290,53))
                content:addChild(contentLabel)

                content:setContentSize(cc.size(contentLabel:getContentSize().width,contentLabel:getContentSize().height * 1.1))
                
                local goodImageVec = {
                    16050001,--突破石
                    --16050025,--铸造灵石
                    --16050021,--进阶石
                    16030003,--魂晶
                }
                local goodPosVec = {
                    --cc.p(65,410),
                    --cc.p(65,280),
                    cc.p(65,190),
                    cc.p(65,60),
                }

                --创建道具的图标
                for k,v in pairs(goodImageVec) do                
                    local tempCard,cardAtts = createCardNode({
                        resourceTypeSub = Resourcetype.eFunctionProps, -- 资源类型
                        modelId = v,  -- 模型Id
                        cardShowAttrs = {CardShowAttr.eBorder},
                        isTouch = false, --是否可点击
                    })
                    tempCard:setPosition(goodPosVec[k])
                    tempCard:setScale(0.6)
                    content:addChild(tempCard)
                end

                local index = listView:getIndex(item3)
                if item3.flag then
                    listView:removeItem(index + 1)
                    item3.flag = nil
                else
                    listView:insertCustomItem(content,index + 1)
                    item3.flag = true
                end
            end
        })
    cell:addChild(title)
    title:setPressedActionEnabled(false)
    listView:pushBackCustomItem(cell)

    --创建最强阵容
    cell = ccui.Widget:create()
    cell:setContentSize(cc.size(530,525 * 0.2))

    local item4 = cell
    title = ui.newButton({
            normalImage = "xt_12.png",
            text = TR("最强阵容"),
            fontSize = 28,
            titlePosRateY = 0.45,
            outlineColor = ColorList.ccOutline,
            outlineSize = 2,
            position = cc.p(530 * 0.51,525 * 0.5 * 0.2),
            clickAction = function(parameters)

                --创建一个组
                local function heroGroup(groupName,heroIDVec)
                    -- body
                    local content = ccui.Widget:create()
                    local titleBG = ccui.ImageView:create("xt_7.png")
                    titleBG:setAnchorPoint(cc.p(0,1))
                    titleBG:setPositionX(50)
                    content:addChild(titleBG)
                    local name = ui.newLabel({
                            text = groupName,
                            size = 24,
                            needOutLine = true,
                            outlineSize = 3,
                            font = _FONT_BUTTON,
                            color = cc.c3b(245,197,53),
                        })
                    name:setAnchorPoint(cc.p(0,1))
                    name:setPosition(65,-12)
                    content:addChild(name)

                    --创建英雄头像
                    local arrange = PositionArrange:create(cc.p(130,-110),150,-130,300,9999999)
                    for k,v in pairs(heroIDVec) do
                        local heroCardNode = createCardNode({resourceTypeSub = ResourcetypeSub.eHero,
                                                modelId = v,
                                                cardShowAttrs = {CardShowAttr.eName, CardShowAttr.eBorder,},
                                                isTouch = true,
                                                })
                        heroCardNode:setPosition(arrange:arrange())
                        content:addChild(heroCardNode)
                    end

                    return content,math.abs(arrange.curPos.y) + 80
                end

                --犬夜叉组
                local group1,h1 = heroGroup(TR("犬夜叉组"),{12011004,12011005,12011003,12011002,12011006})
                --杀生丸组
                local group2,h2 = heroGroup(TR("杀生丸组"),{12012005,12012003,12012004,12012007,12012006})
                --奈落组
                local group3,h3 = heroGroup(TR("奈落组"),{12013005,12013003,12013004,12013007,12013008})

                local widget = ccui.Widget:create()
                widget:addChild(group1) 
                group1:setPositionY(h1 + h2 + h3)
                widget:addChild(group2) 
                group2:setPositionY(h2 + h3)
                widget:addChild(group3) 
                group3:setPositionY(h3)

                widget:setContentSize(cc.size(530,h1 + h2 + h3))


                local index = listView:getIndex(item4)
                if item4.flag then
                    listView:removeItem(index + 1)
                    item4.flag = nil
                else
                    listView:insertCustomItem(widget,index + 1)
                    item4.flag = true
                end
            end
        })
    cell:addChild(title)
    title:setPressedActionEnabled(false)
    listView:pushBackCustomItem(cell)

    local upArrow,downArrow = nil,nil
    --添加指示箭头上面和下面各一个
    upArrow = ccui.ImageView:create("c_35.png")
    upArrow:setFlippedY(true) 
    self.mBgSprite:addChild(upArrow)
    upArrow:setPosition(w * 0.5,h * 0.85)
    upArrow:setVisible(false)
    downArrow = ccui.ImageView:create("c_35.png")
    self.mBgSprite:addChild(downArrow)
    downArrow:setPosition(w * 0.5,h * 0.09) 
    downArrow:setVisible(false)

    local a1 = cc.FadeOut:create(0.4)
    local a2 = cc.FadeIn:create(0.4)
    local a3 = cc.RepeatForever:create(cc.Sequence:create(a1,a2))
    upArrow:runAction(a3:clone())
    downArrow:runAction(a3)

    listView:addScrollViewEventListener(function(widget,event)  
        local id                       
        id = cc.Director:getInstance():getScheduler():scheduleScriptFunc(function() 
            cc.Director:getInstance():getScheduler():unscheduleScriptEntry(id) 
            if alive then
                local contentH = listView:getInnerContainer():getContentSize().height
                local posY = listView:getInnerContainer():getPositionY()

                --上面有内容
                if contentH > math.abs(posY) + listView:getContentSize().height then
                    upArrow:setVisible(true)
                else
                    upArrow:setVisible(false)
                end
                --下面有内容
                if posY < -5 then
                    downArrow:setVisible(true)
                else
                    downArrow:setVisible(false)
                end
            end
        end,0,false)       
    end)
end


return Strategy