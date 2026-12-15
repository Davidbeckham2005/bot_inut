--[[
-- 文件名：GuildBuildingLvUpLayer.lua
-- 描述：公会建筑升级界面
-- 创建人：xiaoxiang
-- 创建时间：2014.10.11
--]]

require("Config.GuildLvRelation")
require("Config.GuildBuildingLvRelation")
require("Config.GuildBuildingModel")

local GuildCommon = require("Guild.GuildCommonFunc")
local PositionArrange = require("System.SystemLayer"):getPositionArrange()


local newLabel = require("System.AnnouncementLayer"):getNewLabel()

--本地保存玩家的公会信息
local GuildInfo = {}

--公会资金的label
local guildFundlabel

--[[
-- [params]:
-- {
--      [closeCallBack]     关闭按钮响应
-- }
-- ]]
local GuildBuildingLvUpLayer = class("GuildBuildingLvUpLayer", function(params)
    params = params or {}

    local self
    self = require("Common.ModalColorLayer").new({
--        color4B = cc.c4b(0, 0, 0, 128),
        bgImage = "c_36.png",     
        closeBtnImage = "c_15.png",       
        onCloseCallback = params.closeCallBack or function()
            --关闭按钮执行不同的操作
            self:removeFromParent()
        end
    })
    return self
end)

--设置显示的玩家的公会资金
function GuildBuildingLvUpLayer:setGuildFund()
    --找到金币的图标   
    local goldIcon = "db_4003.png"--GetPlayerAttrImage(ResourcetypeSub)
    guildFundlabel:setString("{000000}" .. TR("公会资金:") .. "{6c0101}" .. GuildInfo.GuildInfo.GuildFund .. "{" .. goldIcon .. "}")
end

--生成每个建筑信息上的各种元素
function GuildBuildingLvUpLayer:createBuildInfo(widget,buildID)
    local w,h = widget:getContentSize().width,widget:getContentSize().height
    
    --找到金币的图标
    local goldIcon = "db_4003.png"--GetPlayerAttrImage(ResourcetypeSub.eContribution)
    
    --创建一个描述组合
    local function description(head, info, offsetRateY)
       local node = cc.Node:create()
       --创建标题头
        local headLabel = ui.newLabel({
            text        = head,
            size        = 16,
            font        = _FONT_PANGWA,  
            needOutLine = true,
        })    
        headLabel:setAnchorPoint(cc.p(0,0.5))   
        node:addChild(headLabel)

        --创建info
        --背景和label分开创建
        local bgSprite = cc.Sprite:create("c_63.png")
        bgSprite:setAnchorPoint(cc.p(0, 0.5))   
        bgSprite:setPosition(headLabel:getContentSize().width, 0)       
        node:addChild(bgSprite) 

        local label = ui.newLabel({
            text        = info,
            size        = 22,
            needOutLine = true,
            font        = _FONT_PANGWA,
        })
        local offY = offsetRateY or 0
        label:setPosition(cc.p(10, 3 - offY))
        label:setAnchorPoint(cc.p(0, 0))
        bgSprite:addChild(label)

        return node
    end
    
    --找到建筑的等级
    local buildLv
    for k,v in pairs(GuildInfo.GuildBuildInfo) do
        if v.BuildingId == buildID then
            buildLv = v.Lv
        end
    end
    
    --建筑的名字
    local buildName = ui.newLabel({            
        text        = GuildBuildingModel.items[buildID].name .. "{C8C599}" .. TR("等级:") .. buildLv,
        size        = 26,
        color       = ColorList.ccGreen,
        font        = _FONT_PANGWA,
        needOutLine = true,          
    })
    widget:addChild(buildName)
    buildName:setPosition(w * 0.5,h * 0.49)
    
    --界面上需要特殊的判定
    local specialCheckFunc = {
         --商店的特殊处理
        [34005000] = function()
            --找到大厅的的等级
            local hallLv
            for k,v in pairs(GuildInfo.GuildBuildInfo) do
                if v.BuildingId == 34004000 then
                    hallLv = v.Lv
                    break
                end
            end
            --判断大厅等级是否满足要求
            if hallLv <= buildLv then               
                return false,TR("需要公会大厅等级") .. buildLv + 1              
            end           
            return true              
        end,   
         --社团活动的特殊处理
        [34006000] = function()
            --找到大厅的的等级
            local hallLv
            for k,v in pairs(GuildInfo.GuildBuildInfo) do
                if v.BuildingId == 34004000 then
                    hallLv = v.Lv
                    break
                end
            end
            --判断大厅等级是否满足要求
            if hallLv <= buildLv then               
                return false,TR("需要公会大厅等级") .. buildLv + 1              
            end           
            return true              
        end, 
        --公会神兽的特殊处理 需要大厅等级 同商店
        [34007000] = function()
            --找到大厅的的等级
            local hallLv
            for k,v in pairs(GuildInfo.GuildBuildInfo) do
                if v.BuildingId == 34004000 then
                    hallLv = v.Lv
                    break
                end
            end
            --判断大厅等级是否满足要求
            if hallLv <= buildLv then               
                return false,TR("需要公会大厅等级") .. buildLv + 1              
            end           
            return true              
        end,     
        [34008000] = function()
            --找到大厅的的等级
            local hallLv
            for k,v in pairs(GuildInfo.GuildBuildInfo) do
                if v.BuildingId == 34004000 then
                    hallLv = v.Lv
                    break
                end
            end
            --判断大厅等级是否满足要求
            if hallLv <= buildLv then               
                return false,TR("需要公会大厅等级") .. buildLv + 1              
            end           
            return true              
        end, 
    }
    
    --界面需要特殊处理，每个建筑的界面显示内容不同
    local specialFunc = {
        --商店的特殊处理
        [34005000] = function()
            --下级开放商品
            local tempNode = description(string.format(TR("下级开放商品:")),buildLv + 1 .. TR("级商品"))
            tempNode:setPosition(w * 0.038,h * 0.33)
            widget:addChild(tempNode)
            --需要大厅等级
            --若大厅等级不足则显示为红色
            local needHallLvColor = specialCheckFunc[buildID]() and "{ffffff}" or "{e71312}"         
            tempNode = description(string.format(TR("需要大厅等级:")),needHallLvColor .. buildLv + 1 .. TR("级"))
            tempNode:setPosition(w * 0.038,h * 0.41)
            widget:addChild(tempNode)               
        end,
        --公会大厅的特殊处理
        [34004000] = function(parameters)
            --找到下级人数上限
            local limit = ""
            if GuildLvRelation.items[buildLv + 1] then
                limit = GuildLvRelation.items[buildLv + 1].memberNumMax  
            end         
            --下级人数上限          
            local tempNode = description(TR("下级人数上限:"),tostring(limit))
            tempNode:setPosition(w * 0.038,h * 0.33)
            widget:addChild(tempNode)            
        end,
        --社团活动特殊处理
        [34006000] = function(parameters)

            --需要大厅等级
            --若大厅等级不足则显示为红色
            local needHallLvColor = specialCheckFunc[buildID]() and "{ffffff}" or "{e71312}"         
            local tempNode = description(string.format(TR("需要大厅等级:")),needHallLvColor .. buildLv + 1 .. TR("级"))
            tempNode:setPosition(w * 0.038,h * 0.33)
            widget:addChild(tempNode)          
        end,
        --公会神兽的特殊处理 同商店
        [34007000] = function()
            --需要大厅等级
            --若大厅等级不足则显示为红色
            local needHallLvColor = specialCheckFunc[buildID]() and "{ffffff}" or "{e71312}"         
            local tempNode = description(string.format(TR("需要大厅等级:")),needHallLvColor .. buildLv + 1 .. TR("级"))
            tempNode:setPosition(w * 0.038,h * 0.33)
            widget:addChild(tempNode)               
        end,
        [34008000] = function ( ... )
            --需要大厅等级
            --若大厅等级不足则显示为红色
            local needHallLvColor = specialCheckFunc[buildID]() and "{ffffff}" or "{e71312}"         
            local tempNode = description(string.format(TR("需要大厅等级:")),needHallLvColor .. buildLv + 1 .. TR("级"))
            tempNode:setPosition(w * 0.038,h * 0.33)
            widget:addChild(tempNode)  
        end
        
    }
    local result = specialFunc[buildID] and specialFunc[buildID]()


    --找到需要的花费
    local cost = GuildBuildingLvRelation.items[buildID][buildLv].totalExp
    if GuildBuildingLvRelation.items[buildID][buildLv + 1] then
        cost = GuildBuildingLvRelation.items[buildID][buildLv + 1] and 
               GuildBuildingLvRelation.items[buildID][buildLv + 1].totalExp - cost or 0
    else
        cost = 0
    end
    
    --创建升级所需花费
    --若花费不够则显示为红色
    local spendCostColor = GuildInfo.GuildInfo.GuildFund < cost and "{e71312}" or "{06ff00}"    
    local tempNode = description(TR("升级所需花费:"), spendCostColor .. cost .."{" .. goldIcon .. "}", 5)
    tempNode:setPosition(w * 0.038, h * 0.25)
    widget:addChild(tempNode)  

    --创建升级按钮
    local lvUpButton = ui.newButton({
        normalImage = "c_8.png",
        text        = TR("升 级"),
        clickAction = function(parameters)
            --判定公会资金是否足够
            if GuildInfo.GuildInfo.GuildFund < cost then
                --资金不足
                ui.showFlashView({parent = self, text = TR("公会资金不足")})
            --判断是否有权限
            elseif not GuildCommon.isHavePowerByJob(2) then
                ui.showFlashView({parent = self, text = TR("没有权限")})
            else
                --需要添加特殊判定
                local able,str = true,""
                if specialCheckFunc[buildID] then
                    able,str = specialCheckFunc[buildID]()
                end

                --判断是否达到最大等级
                if buildLv >= #GuildBuildingLvRelation.items[buildID] then
                    able = false
                    str = TR("已升级到最大等级")
                end

                if not able then
                    ui.showFlashView({parent = self,text = str})
                else
                    --资金和特殊条件足够请求服务器升级建筑
                    self:requestServer("Guild","GuildBuildingLvUp",{buildID},function(response)
                        --建筑升级成功后需要更新界面上显示信息
                        if response.Status == 0 then
                             self.updataFunc()
                        end
                    end)
                end                                       
            end
        end
    })
    lvUpButton:setPosition(w * 0.5,h * 0.13)
    widget:addChild(lvUpButton)
end



function GuildBuildingLvUpLayer:ctor()
    
    --蓝条上面的山
    local mountain = cc.Sprite:create("c_72.png")
    mountain:setPosition(self.mBgSprite:getContentSize().width * 0.5,self.mBgSprite:getContentSize().height * 0.89)
    self.mBgSprite:addChild(mountain)
    --标题的背景图
    local titleBgSprite = cc.Sprite:create("c_20.png")
    titleBgSprite:setPosition(self.mBgSprite:getContentSize().width * 0.5,self.mBgSprite:getContentSize().height * 0.84)
    self.mBgSprite:addChild(titleBgSprite)


    --从resdata中获取玩家的公会信息
    GuildInfo = NetworkResData:getGuildInfo(true)

    local w,h = self.mBgSize.width,self.mBgSize.height
    local decorateSpirte = ui.newLabel({
        text        = TR("建筑升级"),
        size        = 30,
        font        = _FONT_BUTTON,
        outlineSize = 2,
        needOutLine = true,
    }) 
    decorateSpirte:setPosition(w * 0.5,h * 0.86)
    self.mBgSprite:addChild(decorateSpirte)    

    --设置一下关闭按钮的位置
    self.mCloseButton:setPosition(w * 0.92,h * 0.9)

    --找到金币的图标
    local goldIcon = "db_4003.png"--GetPlayerAttrImage(ResourcetypeSub.eContribution)
    --显示玩家的公会资金GuildFund    
    guildFundlabel = newLabel({  
        dimensions = cc.size(self.mBgSprite:getContentSize().width,0), 
        text        = TR("公会资金:") .. "{00FF00}" .. NumberToBigUnit(GuildInfo.GuildInfo.GuildFund or 0) .. " {" .. goldIcon .. "}",     
        font        = _FONT_PANGWA,
        size        = 24,
        needOutLine = true,
    })
    guildFundlabel:setAnchorPoint(cc.p(0, 0))
    guildFundlabel:setPosition(w * 0.09, h * 0.74)
    self.mBgSprite:addChild(guildFundlabel)
    
    --创建listview
    local view = ccui.ListView:create()
    view:setContentSize(cc.size(970,435))
    view:setPosition(73,45)
    view:setItemsMargin(20)
    view:setDirection(ccui.ScrollViewDir.horizontal)
    self.mBgSprite:addChild(view)

    --界面更新函数数组
    local updataFuncVec = {}

    --从GuildBuildingModel中找出可以进行升级的社团建筑生成pageview
    for k,v in pairs(GuildBuildingModel.items) do
        --如果可以升级
        if v.ifLvUp then     

            --建筑的图标
            local iconStr = GuildBuildingModel.items[v.ID].pic .. ".png"
            local widget = ccui.Widget:create()
            local bgView = ccui.ImageView:create(iconStr)
            local size = bgView:getContentSize()
            bgView:setPosition(size.width * 0.5,size.height * 0.5)
            widget:addChild(bgView)          
            widget:setContentSize(size)
            view:pushBackCustomItem(widget)
            
            --处理下第一个item
            if #view:getItems() == 1 then
                widget:setContentSize(size.width * 1.1,size.height)
                bgView:setPositionX(size.width * 0.6)
            end          
            
            --创建建筑上的具体内容
            table.insert(updataFuncVec,function( ... )
                bgView:removeAllChildren()
                self:createBuildInfo(bgView,v.ID)
            end)
            
        end
    end

    self.updataFunc = function( ... )
        for k,v in pairs(updataFuncVec) do
            v()
        end
    end

    self.updataFunc()

    --排满界面需要3个建筑面板，如果没有显示为未开放
    while #view:getItems() < 3 do
        local widget = ccui.Widget:create()
        local bgView = ccui.ImageView:create("gh_19.png")
        local size = bgView:getContentSize()
        bgView:setPosition(size.width * 0.5,size.height * 0.5)
        widget:addChild(bgView)          
        widget:setContentSize(size)
        view:pushBackCustomItem(widget)

        local label = ui.newLabel({
            text        = TR("暂未开放"),
            size        = 40,
            font        = _FONT_BUTTON,
            needOutLine = true,
        })
        label:setMaxLineWidth(50)
        label:setPosition(size.width * 0.5,size.height * 0.3)
        widget:addChild(label)
    end
    
end

--请求服务器
function GuildBuildingLvUpLayer:requestServer(module,method,arg,callBack)
    local localCallBack = {
        ["Guild"] = {
            ["GuildBuildingLvUp"] = {
                ["callBack"] = function(response)
                    --升级建筑成功
                    if response.Status == 0 then
                        ui.showFlashView({parent = self, text = TR("升级成功")}) 
                        --从resdata中获取玩家的公会信息
                        GuildInfo = NetworkResData:getGuildInfo(true)
                        --更新下公会的资金
                        self:setGuildFund()
                    end
                end
            },                          
        },
    }
    LoadingWait:begin(self)
    HttpRequest(module, method, arg or {}, 
        function(response)
            LoadingWait:ends()
            localCallBack[module][method].callBack(response)
            local result = callBack and callBack(response)
        end  
    )
end

return GuildBuildingLvUpLayer