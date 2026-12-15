--[[
--    文件名：System.AnnouncementLayer.lua
--    描述：系统公告界面
--    创建人：肖湘
--    创建时间：2014-09-18
--]]

--避免跟ui.newLabel冲突
local function newLabel(params)
    if not params then params = NULL end

    local text       = params.text or ""
    local font       = params.font or _FONT_DEFAULT
    local size       = params.size or ui.DEFAULT_FONT_SIZE
    local textAlign  = params.align or ui.TEXT_ALIGN_LEFT
    local textValign = params.valign or ui.TEXT_VALIGN_CENTER

    -- 初始化设置label大小
    local dimensions = params.dimensions
    if not dimensions then
        dimensions = cc.size(0, 0)
    elseif dimensions.height == 0 then
        params.fontSize = fontSize
        params.fontName = fontName
        params.valign = ui.TEXT_VALIGN_TOP
        params.width = dimensions.width
        --dimensions.height = Platform.getStringDrawHeight(params)
        --dimensions.height = 100
    end

    -- 6位字符串颜色转成cocos color
    local function stringToColorFont(text)
        local resultColor, resultFont, resultSize, outlineColor, outlineSize = cc.c3b(0xFF, 0xFF, 0xFF), nil, nil, cc.c3b(0xFF, 0xFF, 0xFF), nil
     
        if string.len(text) >= 6 then
            resultColor.r = tonumber(string.sub(text, 1, 2), 16)
            resultColor.g = tonumber(string.sub(text, 3, 4), 16)
            resultColor.b = tonumber(string.sub(text, 5, 6), 16)
            
           
            if text:find(",") then
                --颜色属性截取掉             
                text = text:sub(text:find(",") + 1,string.len(text))
                -- 获取font属性
                local font = text:sub(1,text:find(",") and text:find(",") - 1 or text:len())
                if font and string.len(font) > 0 then
                    resultFont = string.gsub(font, " *, *", "")
                end    
            end
            if text:find(",") then
                --font属性截取
                text = text:sub(text:find(",") + 1,string.len(text))
                --获取size属性              
                local size = text:sub(1,text:find(",") and text:find(",") - 1 or text:len())
                if size and string.len(size) > 0 then
                    resultSize = string.gsub(size, " *, *", "")
                end     
            end
            --如果有outline的参数
            if text:find(",") then
                --size属性截取
                text = text:sub(text:find(",") + 1,string.len(text))
                --获取outLineSize属性              
                local color = text:sub(1,text:find(",") and text:find(",") - 1 or text:len())
                if color and string.len(color) > 0 then
                    outlineColor.r = tonumber(string.sub(color, 1, 2), 16)
                    outlineColor.g = tonumber(string.sub(color, 3, 4), 16)
                    outlineColor.b = tonumber(string.sub(color, 5, 6), 16)
                end
            else
                outlineColor = nil             
            end
            --如果有outLine的size参数
            if text:find(",") then
                --outLine的颜色属性截取
                text = text:sub(text:find(",") + 1,string.len(text))
                --获取size属性              
                local size = text:sub(1,text:find(",") and text:find(",") - 1 or text:len())
                if size and string.len(size) > 0 then
                    outlineSize = string.gsub(size, " *, *", "")
                end                
            end
        end
       
        return resultColor, resultFont, tonumber(resultSize), outlineColor, tonumber(outlineSize)
    end
    -- cocos color转成6位字符串颜色
    local function colorToString(color)
        return string.format("%02x%02x%02x", color.r, color.g, color.b)
    end

    -- 解析字符串, 返回字符串或图片列表 和 去掉标签后的总字符串
    local function parseString(text, defaultColor)
        -- 定义颜色查找表达式和图片名表达式
        local colorPattern, imagePattern = "{%x+ ?,? ?[%w-%.]* *,?%d*,?%x*,?%d* *}", "{[%w_]+%.[jpngJPNG]+}"
        --[[ 以颜色值来划分字符串 --]]
        local textList, colorList = splitStrBySep(text, colorPattern)
        -- 判断是否以颜色开头
        local startPos, endPos = string.find(text, colorPattern)
        if startPos == 1 then
            table.insert(colorList, 1, string.sub(text, startPos, endPos))
        else
            table.insert(colorList, 1, "{" .. defaultColor .. "}")
        end
        -- 格式化输出结构
        local textLastList = {}
        for i, v in ipairs(textList) do
            table.insert(textLastList, {text = v, color = string.sub(colorList[i], 2, #colorList[i]-1)})
        end

        --[[ 每个颜色划分后text中，以\n再次划分字符串 --]]
        local textLineList = {}
        for i, v in ipairs(textLastList) do
            local textList, imageList = splitStrBySep(v.text, "\n+")
            -- 判断是否以图片开头
            local startPos, endPos = string.find(v.text, "\n+")
            for i, text in ipairs(textList) do
                local newText
                if startPos == 1 and i == 1 then
                    newText = string.sub(v.text, startPos, endPos) .. text .. (imageList[i] or "")
                else
                    newText = text .. (imageList[i] or "")
                end
                table.insert(textLineList, {text=newText, color=v.color})
            end
        end

        --[[ 每个颜色划分后text中，以Image再次划分字符串 --]]
        local textImageList = {}
        for i, v in ipairs(textLineList) do
            --[[ 以图片名来划分字符串，存入table textList中 --]]
            local textList, imageList = splitStrBySep(v.text, imagePattern)
            -- 判断是否以图片开头
            local startPos, endPos = string.find(v.text, imagePattern)
            if startPos == 1 then
                table.insert(textImageList, {image=string.sub(v.text, startPos+1, endPos-1)})
            end
            for i,text in ipairs(textList) do
                table.insert(textImageList, {text=text, color=v.color})
                if imageList[i] then
                    local imageName = string.sub(imageList[i], 2, string.len(imageList[i])-1)
                    table.insert(textImageList, {image=imageName})
                end
            end
        end
        -- 拼凑祼字符串，带\n
        local fullText = ""
        for i, v in ipairs(textImageList) do
            if v.text then
                fullText = fullText .. v.text
            end
        end
        return textImageList, fullText
    end

    -- 创建RichText, 参数为table列表
    local function createCustomRichText(params)
        local richText = ccui.RichText:create()
        -- 解析字符串
        local richStageList, nudeText = parseString(params.text, colorToString(params.color))
        for i, v in ipairs(richStageList) do
            -- 创建具体控件内容
            if v.text and v.color then
                local color, font, size, outlineColor, outlineSize = stringToColorFont(v.color)                      
                local richLabel = ccui.RichElementText:create(i, color, 255, v.text, font or params.font, size or params.size)               
                richText:pushBackElement(richLabel)

                if outlineColor then    
                    --需要描边                  
                    richLabel:setLabelOutline(cc.c4b(outlineColor.r,outlineColor.g,outlineColor.b,255),outlineSize or 2)       
                end        
            elseif v.image then
                local richImage = ccui.RichElementImage:create(i, ColorList.ccWhite, 255, v.image)
                richText:pushBackElement(richImage)
            end
        end
        -- 设置控件大小
        if params.dimensions.width > 0 or params.dimensions.height > 0 then
            richText:setContentSize(params.dimensions)
            richText:ignoreContentAdaptWithSize(false)
        end
        -- 设置控件布局方式
        if params.align and params.vAlign then
            richText:setAlignment(params.align, params.vAlign)
        end
        -- 设置描边显示
        if params.needOutLine then
            richText:setLabelOutline(params.outlineColor or ColorList.ccOutline, params.outlineSize or 2)
        end
        -- 设置阴影显示
        if params.needShadow then
            richText:enableShadow(params.shadowColor or ColorList.ccShadow, params.shadowOffset or cc.size(1.5, -1.5), 0)
        end

        -- 保存除去标签后的字符串
        richText.nudeText = nudeText
        return richText
    end

    local function newRichLabel()
        -- setColor或setString会导致RichText重建，使用Node来保证使用者保存的变量是有效的
        local labelNode = cc.Node:create()
        local labelColor = params.color or cc.c3b(0xFF, 0xFF, 0xFF)
        local createParams = {text=text, font=font, size=size, dimensions=dimensions, color=labelColor,
            align=textAlign, vAlign=textValign,
            needShadow = params.needShadow, shadowColor = params.shadowColor, shadowOffset = params.shadowOffset,
            needOutLine = params.needOutLine, outlineColor=params.outlineColor, outlineSize=params.outlineSize}
        local richLabel = createCustomRichText(createParams)
        --richLabel:formatText()
        labelNode:addChild(richLabel)
        labelNode.richNode = richLabel
        -- 标识为RichText
        labelNode.isRichText = true
        --可能会使用到richlabel对象
        labelNode.richLabel = richLabel
        -- 保存创建参数
        labelNode.params = createParams
        return labelNode
    end

    local label
    local extension = font:match("%.([^%.]+)$")
    if not extension then
        if type(text) == "string" and text:match("{.+}") then
            label = newRichLabel()
        else
            label = cc.Label:createWithSystemFont(text, font, size, dimensions, textAlign, textValign)
        end
    else
        extension = string.lower(extension)
        if extension == "ttf" then
            if type(text) == "string" and text:match("{.+}") then
                label = newRichLabel()
            else
                label = cc.Label:createWithTTF(text, font, size, dimensions, textAlign, textValign)
            end
        elseif extension == "fnt" then
            label = cc.Label:createWithBMFont(font, text, textAlign, dimensions)
        elseif extension == "plist" then
            label = cc.Label:createWithCharMap(font)
            label:setString(text)
        else
            label = cc.LabelAtlas:create(tostring(text), font, size.width, size.height, params.startChar)
        end
    end

    if label.isRichText then
        -- 添加重置方法，color,text,dimension变化都会引起label重建
        function label.recreateRichText(target)
            target:removeAllChildren()
            target.richNode = createCustomRichText(target.params)
            if target.anchorPos then
                -- 重设anchor point
                target.richNode:setAnchorPoint(target.anchorPos)
            end
            target:addChild(target.richNode)
        end

        -- 重载setColor方法，RichText需要重建，因为它没有setColor方法(囧...)
        function label.setColor(target, color)
            target.params.color = color
            target:recreateRichText()
        end

        -- 重载setString方法，RichText需要重建，因为text变化可能会导致内部结构变化
        function label.setString(target, text)
            target.params.text = text
            target:recreateRichText()
        end

        -- RichText返回的字符串为去掉标签之后的内容
        function label.getString(target)
            return target.richNode.nudeText
        end

        -- 重截设置Dimensions方法
        function label.setDimensions(target, size)
            target.params.dimensions = size
            target:recreateRichText()
            --target.richNode:formatText()
        end

        -- 重置获取Dimensions方法
        function label.getDimensions(target)
            target.richNode:formatText()
            return target.richNode:getContentSize()
        end

        -- 重载设置anchor方法
        function label.setAnchorPoint(target, pos)
            target.richNode:setAnchorPoint(pos)
            target.anchorPos = pos
        end
    end

    -- 设置label颜色，RichText创建时设置
    if params.color and not label.isRichText then
        label:setColor(params.color)
    end
    -- 设置否显示描边，RichText创建时设置
    if params.needOutLine and not label.isRichText then
        label:enableOutline(params.outlineColor or ColorList.ccOutline, params.outlineSize or 2)
    end

    if params.needShadow and not label.isRichText then
        label:enableShadow(params.shadowColor or ColorList.ccShadow, params.shadowOffset or cc.size(1.5, -1.5), 0)
    end

    -- RichText 或 label都可setPosition
    if params.x and params.y then
        label:setPosition(params.x, params.y)
    end

    -- RichText需要在node内设置anchor point
    function label:align(anchor, x, y)
        if self.isRichText and self.isRichText == true then
            self.richNode:setAnchorPoint(display.ANCHOR_POINTS[anchor])
            self.anchorPos = pos
        else
            self:setAnchorPoint(display.ANCHOR_POINTS[anchor])
        end
        if x and y then self:setPosition(x, y) end
        return self
    end

    --保存下label的参数
    label.mParams = params

    return label
end

--
local id

local AnnouncementLayer = class("AnnouncementLayer", function()
    local tempLayer = CCLayerExtend.extend(require("Common.ModalColorLayer").new({
        color4B = cc.c4b(0, 0, 0, 120),
        bgImage = "c_36.png",     
        closeBtnImage = "c_15.png",       
        onCloseCallback = function(self)
            --关闭按钮执行不同的操作
            if id then
                IPlatform:getInstance():closeWebView(id)
                id = nil
            end
            if self.onCloseCallback then
                self.onCloseCallback(self)
            else
                self:removeFromParent()
            end
        end
    }))
    return tempLayer
end)

function AnnouncementLayer:getNewLabel( ... )
    -- body
    return newLabel
end


--保存在本地的公告数据
local AnnouncementData


function AnnouncementLayer:ctor(params)
    self.onCloseCallback = params and params.onCloseCallback  -- 关闭该窗体时通知调用者的回调函数
    local w,h = self.mBgSize.width,self.mBgSize.height
    --需要设置下关闭按钮的位置
    --self.mCloseButton:setPosition(w,h)
        
    --创建公告的标题
    local titleBg = cc.Sprite:create("c_74.png")
    self.mBgSprite:addChild(titleBg)
    local titleLabel = ui.newLabel({
            text = TR("公告"),
            size = 45,
            font = _FONT_TITLE,
            needOutLine = true,
        }) 
    titleLabel:setPosition(titleBg:getContentSize().width * 0.55,titleBg:getContentSize().height * 0.45)
    titleBg:addChild(titleLabel)
    titleBg:setPosition(w * 0.5,h * 0.89)

    --创建右边webview的背景图
    local webBg = cc.Sprite:create("gg_1.png")
    self.mBgSprite:addChild(webBg)
    webBg:setPosition(w * 0.61,h * 0.44)

    
    self:requestData()
   

    --[[local moveAction = cc.DelayTime:create(0.3)
    local callFunc = cc.CallFunc:create(function()
        if isClosed then
            return
        end

        local serverInfo = LocalData:getLoginServer()
        local url = serverInfo.ServerUrl .. "/Notice.aspx"

        --计算下web的适配大小
        local bgSize = ui.getImageSize("gg_3.jpg")
        local winSize = cc.Director:getInstance():getWinSizeInPixels()
        local x,y,h,w
        w = bgSize.width
        h = bgSize.height + 50
        w = w * Adapter.MinScale
        h = h * Adapter.MinScale
        x = (winSize.width - w) * 0.5
        y = (winSize.height - h) * 0.5

        y = y + (30 * Adapter.MinScale)

        id = IPlatform:getInstance():openWebView(x, y, w, h, url)
    end)
    self:runAction(cc.Sequence:create(moveAction, callFunc))]]

    self:registerScriptHandler(function(event)
        if "enter" == event then
            -- todo
        elseif "exit" == event then
            -- todo
        elseif "enterTransitionFinish" == event then
            -- todo
        elseif "exitTransitionStart" == event then
            -- Todo
        elseif "cleanup" == event then
            if id then
                IPlatform:getInstance():closeWebView(id)
                id = nil
            end
        end
    end)
end

--获取服务器公告数据
function AnnouncementLayer:requestData( ... )
    -- body
    LoadingWait:begin()
    HttpRequest("Notice", "GetNoticeList", {},function( response )
        -- body
        LoadingWait:ends()
        if response and response.Status == 0 then
            AnnouncementData = response.Value
            if not tolua.isnull(self) then
                self:createUI()
            end
        end
    end)
end

--创建UI界面
function AnnouncementLayer:createUI( ... )
    -- body
    --创建Listview
    local listView = ccui.ListView:create()
    -- set list view ex direction
    listView:setBounceEnabled(true)
    listView:setContentSize(260, 470)
    listView:setPosition(90,47)
    self.mBgSprite:addChild(listView)

    local lastBt
    for k,v in pairs(AnnouncementData) do
        local cell = ccui.Widget:create()
        cell:setContentSize(260,110)

        local bt
        bt = ui.newButton({
                normalImage = "xshd_2.png",
                lightedImage = "xshd_2.png",
                text = v.TagName,
                fontSize = 35,
                titlePosRateX = 0.65,
                clickAction = function( ... )
                    -- body
                    --选中
                    if bt == lastBt then
                        return
                    end
                    bt:loadTextureNormal("xshd_1.png")
                    bt:loadTexturePressed("xshd_1.png")
                    if lastBt then
                        lastBt:loadTextureNormal("xshd_2.png")
                        lastBt:loadTexturePressed("xshd_2.png")
                    end
                    lastBt = bt

                    --打开webview 计算webview的大小
                    -- local winSize = cc.Director:getInstance():getWinSizeInPixels()
                    -- local bgSize = ui.getImageSize("gg_1.png")
                    -- local x,y,h,w
                    -- w = bgSize.width * 0.95
                    -- h = bgSize.height * 0.95
                    -- w = w * Adapter.MinScale
                    -- h = h * Adapter.MinScale
                    -- x = (winSize.width - w) * 0.5
                    -- y = (winSize.height - h) * 0.5

                    -- --位置有一点偏移
                    -- x = x + self.mBgSize.width * 0.12 * Adapter.MinScale
                    -- y = y + self.mBgSize.height * 0.06 * Adapter.MinScale

                    local glview = cc.Director:getInstance():getOpenGLView()
                    local visibleSize = glview:getFrameSize()
                    -- 计算缩放比例
                    local scaleX = visibleSize.width / 1136
                    local scaleY = visibleSize.height / 640
                    local minScale = ((scaleX>scaleY) and scaleY) or scaleX

                    local x,y,w,h
                    local size = cc.Director:getInstance():getWinSize()

                    w = 658 * minScale
                    h = 436 * minScale 
                    x = (568 - 330) * minScale
                    y = visibleSize.height / 2 - 210 * minScale

                    x = x + self.mBgSize.width * 0.12 * minScale
                    y = y + self.mBgSize.height * 0.06 * minScale
                    
                    if self.jumpBt then
                        self.jumpBt:removeFromParent()
                        self.jumpBt = nil
                    end
                    --如果有跳转按钮 且玩家模块已经开放
                    local isOpen, retInfo = NetworkResData:modulePlayerIsOpen(v.SubModuleId)
                    if v.SubModuleId and isOpen then
                        self.jumpBt = ui.newButton({
                                normalImage = "c_8.png",
                                text = TR("前往"),
                                clickAction = function( ... )
                                    -- body
                                    self:removeFromParent()
                                    ShowSubModule({
                                           subModuleId = v.SubModuleId,
                                    })
                                end
                            })
                        self.mBgSprite:addChild(self.jumpBt)
                        self.jumpBt:setPosition(700,70)

                        --有跳转按钮需要调整webview的大小
                        h = h - 80 * Adapter.MinScale
                    else
                    

                    end
                    if id then
                        IPlatform:getInstance():closeWebView(id)
                    end
                    -- Render notice directly in Cocos canvas (Web does not have native Android WebView)
                    if self.mNoticeContentScroll and not tolua.isnull(self.mNoticeContentScroll) then
                        self.mNoticeContentScroll:removeFromParent()
                        self.mNoticeContentScroll = nil
                    end
                    local viewW = 620
                    local viewH = (self.jumpBt and 340 or 420)
                    local scroll = ccui.ScrollView:create()
                    scroll:setDirection(ccui.ScrollViewDir.vertical)
                    scroll:setBounceEnabled(true)
                    scroll:setContentSize(cc.size(viewW, viewH))
                    scroll:setPosition(cc.p(385, self.jumpBt and 120 or 65))
                    self.mBgSprite:addChild(scroll, 5)
                    self.mNoticeContentScroll = scroll

                    local titleStr = tostring(v.Title or v.TagName or TR("游戏公告"))
                    local bodyStr = tostring(v.Content or "")
                    bodyStr = string.gsub(bodyStr, "<[^>]+>", "")

                    local titleLbl = ui.newLabel({
                        text = titleStr,
                        size = 28,
                        color = cc.c3b(0x7A, 0x16, 0x0A),
                        font = _FONT_PANGWA,
                        dimensions = cc.size(viewW - 24, 0),
                    })
                    titleLbl:setAnchorPoint(cc.p(0, 1))
                    local bodyLbl = ui.newLabel({
                        text = bodyStr,
                        size = 22,
                        color = cc.c3b(0x2B, 0x1B, 0x10),
                        font = _FONT_DEFAULT,
                        dimensions = cc.size(viewW - 24, 0),
                    })
                    bodyLbl:setAnchorPoint(cc.p(0, 1))

                    local tH = math.max(36, titleLbl:getContentSize().height)
                    local bH = math.max(60, bodyLbl:getContentSize().height)
                    local innerH = math.max(viewH, tH + bH + 40)
                    scroll:setInnerContainerSize(cc.size(viewW, innerH))
                    titleLbl:setPosition(cc.p(12, innerH - 12))
                    bodyLbl:setPosition(cc.p(12, innerH - 12 - tH - 14))
                    scroll:addChild(titleLbl)
                    scroll:addChild(bodyLbl)

                end
            })
        bt:setAnchorPoint(cc.p(0,0))
        bt:setScale(0.75)
        bt:setPositionX(30)
        cell:addChild(bt)


        --创建左边的人物
        local picName = (v.Pic and v.Pic ~= "") and v.Pic or "npcbs_12011004.png"
        local actor = cc.Sprite:create(picName)
        if actor then
            actor:setScale(0.36)
            bt:getExtendNode2():addChild(actor)
            actor:setPosition(-40,-50)
            actor:setAnchorPoint(1,0)
            if picName == "npcbs_12011009.png" then
                actor:setScale(0.4)
            end
        end

        --创建TAG
        if v.SmallPic and v.SmallPic ~= "" then
            local tag = cc.Sprite:create(v.SmallPic)
            if tag then
                tag:setPosition(85,25)
                tag:setScale(1.5)
                tag:setLocalZOrder(1)
                bt:getExtendNode2():addChild(tag)
            end
        end




        listView:pushBackCustomItem(cell)

        --默认选中第一个
        if k == 1 then
            bt.mClickAction()
        end
    end

    
end




return AnnouncementLayer