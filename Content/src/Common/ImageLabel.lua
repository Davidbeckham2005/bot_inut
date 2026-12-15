--[[
-- 创建 LabelTTF 文字显示对象
-- 参数：
{
text = "",          -- 显示的内容
font = nil,         -- 显示的字体, 默认为 _FONT_DEFAULT
size = 24,          -- 显示字体的大小,默认为22号字
color = nil,        -- 显示的颜色，默认为 display.COLOR_WHITE
shadowColor = nil,  -- 阴影的颜色，可选设置，不设置表示不需要阴影
outlineColor = nil, -- 描边的颜色，可选设置，不设置表示不需要描边
outlineSize = 1,    -- 描边的大小，可选设置，如果 outlineColor 为nil，该参数无效，默认为 1
align = nil,        -- 水平对齐方式, 默认为 cc.TEXT_ALIGNMENT_LEFT
valign = nil,       -- 垂直对齐方式，默认为 cc.VERTICAL_TEXT_ALIGNMENT_CENTER
x = 0,              -- x坐标， 默认为0
y = 0,              -- y坐标，默认为0
dimensions = nil,   -- 显示区域大小，默认不设置大小, dimensions.height = 0 的时候，自动计算高度
}
]]--
-- setColor或setString会导致RichText重建，使用Node来保证使用者保存的变量是有效的
local ImageLabel = class("ImageLabel", function(params)
return cc.Node:create()
end)

function ImageLabel:ctor(params)
    local labelColor = params.color or cc.c3b(0xFF, 0xFF, 0xFF)
    local align, vAlign = params.textAlign or cc.TEXT_ALIGNMENT_LEFT, params.textValign or cc.VERTICAL_TEXT_ALIGNMENT_CENTER

    local createParams = {
    text = params.text,
    font = params.font,
    size = params.size,
    dimensions = params.dimensions,
    color = labelColor,
    align = align,
    vAlign = vAlign,
    outlineColor = params.outlineColor,
    outlineSize = params.outlineSize,
    shadowColor = params.shadowColor
    }
    self:setCascadeOpacityEnabled(true)

    local richLabel = self:createCustomRichText(createParams)
    --richLabel:formatText()
    self:addChild(richLabel, 0)
    self.richNode = richLabel
end

-- 6位字符串颜色转成cocos color
function ImageLabel:stringToColorFont(text)
    local resultColor, resultFont = cc.c3b(0xFF, 0xFF, 0xFF), nil
    if string.len(text) >= 6 then
        resultColor.r = tonumber(string.sub(text, 1, 2), 16)
        resultColor.g = tonumber(string.sub(text, 3, 4), 16)
        resultColor.b = tonumber(string.sub(text, 5, 6), 16)
        -- 获取font属性
        local font = string.sub(text, 7, string.len(text))
        if font and string.len(font)>0 then
            resultFont = string.gsub(font, " *, *", "")
        end
    end
    return resultColor, resultFont
end
-- cocos color转成6位字符串颜色
function ImageLabel:colorToString(color)
    return string.format("%02x%02x%02x", color.r, color.g, color.b)
end

-- 解析字符串, 返回字符串或图片列表 和 去掉标签后的总字符串
function ImageLabel:parseString(text, defaultColor)
    if not text or text == "" then
        return {}, {}
    end
    -- 兼容#FF00FF格式
    text = string.gsub(text, "#%x%x%x%x%x%x", function (s)
    return "{" .. string.sub(s, 2) .. "}"
end)

-- 定义颜色查找表达式和图片名表达式
local colorPattern, imagePattern = "{%x+ ?,? ?[%w-%.]*}", "{[%w_/]+%.[jpngJPNG]+}"
--[[ 以颜色值来划分字符串 --]]
local textList, colorList = self:split(text, colorPattern)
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
local textLineList = textLastList
-- for i, v in ipairs(textLastList) do
--     local textList, imageList = self:split(v.text, "\n+")
--     -- 判断是否以图片开头
--     local startPos, endPos = string.find(v.text, "\n+")
--     for i, text in ipairs(textList) do
--         local newText
--         if startPos == 1 and i == 1 then
--             newText = string.sub(v.text, startPos, endPos) .. text .. (imageList[i] or "")
--         else
--             newText = text .. (imageList[i] or "")
--         end
--         table.insert(textLineList, {text=newText, color=v.color})
--     end
-- end

--[[ 每个颜色划分后text中，以Image再次划分字符串 --]]
local textImageList = {}
for i, v in ipairs(textLineList) do
    --[[ 以图片名来划分字符串，存入table textList中 --]]
    local textList, imageList = self:split(v.text, imagePattern)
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
function ImageLabel:createCustomRichText(params)
    -- 解析字符串
    local rawText = tostring(params.text or "")
    if type(SanitizeUtmText) == "function" then
        rawText = SanitizeUtmText(rawText)
    elseif type(_G.__inuSanitizeUtmText) == "function" then
        rawText = _G.__inuSanitizeUtmText(rawText)
    end
    local richStageList, nudeText = self:parseString(rawText, self:colorToString(params.color))

    self._outlineLabels = nil

    -- On Pure C++ (Axmol 2.x), fast-path plain single-color text to direct FreeType cc.Label:createWithTTF
    -- using ONLY the rock-solid R8/LABEL_NORMAL pipeline (never Axmol's fragile RG8/LABLE_OUTLINE shader,
    -- which can render completely invisible across Windows/Android/iOS after re-entry, resume, or cache purge).
    -- Crisp 360-degree outlines are rendered with 4 diagonal offset plain R8 labels sharing the same FontAtlas.
    if _G.__INU_NATIVE_CPP__ and cc.Label and cc.Label.createWithTTF then
        local singleSeg = (#richStageList == 1 and richStageList[1].text ~= nil and not richStageList[1].image) and richStageList[1] or nil
        if singleSeg or #richStageList == 0 then
            local displayText = singleSeg and singleSeg.text or ""
            local segColor = params.color or cc.c3b(0xFF, 0xFF, 0xFF)
            local segFont = params.font or _FONT_DEFAULT or "UTMCAFETA.ttf"
            if singleSeg and singleSeg.color then
                local parsedColor, parsedFont = self:stringToColorFont(singleSeg.color)
                if parsedColor then segColor = parsedColor end
                if parsedFont and parsedFont ~= "" then segFont = parsedFont end
            end
            if not tostring(segFont):lower():match("%.ttf$") and not tostring(segFont):lower():match("%.otf$") then
                segFont = "UTMCAFETA.ttf"
            end
            local dims = params.dimensions or cc.size(0, 0)
            local ha = params.align or cc.TEXT_ALIGNMENT_LEFT
            local va = params.vAlign or cc.VERTICAL_TEXT_ALIGNMENT_CENTER
            local fontSize = tonumber(params.size) or 24
            local okLbl, lbl = pcall(cc.Label.createWithTTF, cc.Label, displayText, segFont, fontSize, dims, ha, va)
            if okLbl and lbl then
                if type(lbl.setTextColor) == "function" then
                    lbl:setTextColor(cc.c4b(segColor.r or 255, segColor.g or 255, segColor.b or 255, 255))
                else
                    lbl:setColor(segColor)
                end
                if params.outlineColor then
                    local oc = params.outlineColor
                    local oSize = math.max(1, tonumber(params.outlineSize) or 2)
                    local d = math.max(1.0, math.min(2.2, oSize * 0.75))
                    local oc4 = cc.c4b(oc.r or 0, oc.g or 0, oc.b or 0, oc.a or 255)
                    local offsets = {
                        { -d, -d },
                        {  d, -d },
                        { -d,  d },
                        {  d,  d },
                    }
                    local outList = {}
                    for oi = 1, 4 do
                        local okOl, ol = pcall(cc.Label.createWithTTF, cc.Label, displayText, segFont, fontSize, dims, ha, va)
                        if okOl and ol then
                            if type(ol.setTextColor) == "function" then
                                ol:setTextColor(oc4)
                            else
                                ol:setColor(cc.c3b(oc.r or 0, oc.g or 0, oc.b or 0))
                            end
                            ol:setPosition(offsets[oi][1], offsets[oi][2])
                            self:addChild(ol, -1)
                            outList[#outList + 1] = ol
                        end
                    end
                    if #outList > 0 then
                        self._outlineLabels = outList
                    end
                elseif params.shadowColor and type(lbl.enableShadow) == "function" then
                    local sc = params.shadowColor
                    pcall(lbl.enableShadow, lbl, cc.c4b(sc.r or 0, sc.g or 0, sc.b or 0, sc.a or 255), cc.size(2, -2), 0)
                end
                lbl.nudeText = nudeText or displayText
                self._isSimpleLabel = true
                self.innerParams = params
                return lbl
            end
        end
    end

    self._isSimpleLabel = false
    local richText = ccui.RichText:create()
    for i, v in ipairs(richStageList) do
        -- 创建具体控件内容
        if v.text and v.color then
            local color, font = self:stringToColorFont(v.color)
            -- Never pass Axmol 2.x OUTLINE_FLAG (32) here: RG8/LABLE_OUTLINE can vanish on re-entry/resume.
            -- Outline readability on native is handled safely via R8/LABEL_NORMAL shadow in setLabelOutline.
            local richLabel = ccui.RichElementText:create(i, color, 255, v.text, font or params.font, params.size)
            richText:pushBackElement(richLabel)
        elseif v.image then
            local richImage = ccui.RichElementImage:create(i, cc.c3b(255, 255, 255), 255, v.image)
            if richImage then
                richText:pushBackElement(richImage)
            end
        end
    end
    -- 设置控件大小
    if params.dimensions and params.dimensions.width > 0 then
        richText:setContentSize(params.dimensions)
        richText:ignoreContentAdaptWithSize(false)
    end
    -- 设置控件布局方式
    if params.align and params.vAlign then
        richText:setAlignment(params.align, params.vAlign)

        --0居中 1置顶排列 2放在底部
        local convertMap = {
            [cc.VERTICAL_TEXT_ALIGNMENT_BOTTOM] = 1, --= 0x2
            [cc.VERTICAL_TEXT_ALIGNMENT_CENTER] = 0, --= 0x1
            [cc.VERTICAL_TEXT_ALIGNMENT_TOP   ] = 2, --= 0x0
        }
        richText:setTextArrange(convertMap[params.vAlign] or 0)
    end
    -- 设置描边显示
    if params.outlineColor then
        richText:setLabelOutline(params.outlineColor, params.outlineSize or 2)
    end
    -- 设置阴影显示
    if params.shadowColor then
        richText:enableShadow(params.shadowColor, cc.size(2, -2))
    end
    -- 保存除去标签后的字符串
    richText.nudeText = nudeText

    --保存下label的参数
    self.innerParams = params
    return richText
end


-- 添加重置方法，color,text,dimension变化都会引起label重建
function ImageLabel:recreateRichText()
    self:removeAllChildren()
    self._outlineLabels = nil
    self.richNode = self:createCustomRichText(self.innerParams)
    if self.anchorPos then
        -- 重设anchor point (both foreground and native outline siblings)
        self:setAnchorPoint(self.anchorPos)
    end
    if self.imageElementScale and not self._isSimpleLabel then
        self.richNode:setImageElementScale(self.imageElementScale)
    end
    self:addChild(self.richNode, 0)
end

-- 重载setColor方法，RichText需要重建，因为它没有setColor方法(囧...)
function ImageLabel:setColor(color)
    self.innerParams.color = color
    if self._isSimpleLabel and self.richNode and not tolua.isnull(self.richNode) and color then
        if type(self.richNode.setTextColor) == "function" then
            self.richNode:setTextColor(cc.c4b(color.r or 255, color.g or 255, color.b or 255, 255))
        else
            self.richNode:setColor(color)
        end
        return
    end
    self:recreateRichText()
end

--
function ImageLabel:setTextColor(color)
    self.innerParams.color = color
    if self._isSimpleLabel and self.richNode and not tolua.isnull(self.richNode) and color then
        if type(self.richNode.setTextColor) == "function" then
            self.richNode:setTextColor(cc.c4b(color.r or 255, color.g or 255, color.b or 255, color.a or 255))
        else
            self.richNode:setColor(color)
        end
        return
    end
    self:recreateRichText()
end

-- 重载setString方法，RichText需要重建，因为text变化可能会导致内部结构变化
function ImageLabel:setString(text)
    local str = tostring(text or "")
    if type(SanitizeUtmText) == "function" then
        str = SanitizeUtmText(str)
    elseif type(_G.__inuSanitizeUtmText) == "function" then
        str = _G.__inuSanitizeUtmText(str)
    end
    self.innerParams.text = str
    if self._isSimpleLabel and self.richNode and not tolua.isnull(self.richNode) then
        if not str:find("{", 1, true) and not str:find("#%x%x%x%x%x%x") then
            self.richNode:setString(str)
            self.richNode.nudeText = str
            if self._outlineLabels then
                for _, ol in ipairs(self._outlineLabels) do
                    if ol and not tolua.isnull(ol) then
                        ol:setString(str)
                    end
                end
            end
            return
        end
    end
    self:recreateRichText()
end

-- RichText返回的字符串为去掉标签之后的内容
function ImageLabel:getString()
    return self.richNode and self.richNode.nudeText or ""
end

function ImageLabel:setMaxLineWidth(width)
    self:setDimensions(width, 0)
end
-- 重截设置Dimensions方法
function ImageLabel:setDimensions(width, height)
    self.innerParams.dimensions = cc.size(width, height)
    self:recreateRichText()
    --target.richNode:formatText()
end

-- 重截设置setSystemFontSize方法
function ImageLabel:setSystemFontSize(size)
    self.innerParams.size = size
    self:recreateRichText()
    --target.richNode:formatText()
end

-- 重置获取Dimensions方法
function ImageLabel:getDimensions()
    if self._isSimpleLabel then
        return self.richNode and self.richNode:getContentSize() or cc.size(0, 0)
    end
    self.richNode:formatText()
    return self.richNode:getContentSize()
end

-- 重置获取ContentSize方法
function ImageLabel:getContentSize()
    return self:getDimensions()
end

-- 重载设置anchor方法
function ImageLabel:setAnchorPoint(pos)
    if self.richNode and not tolua.isnull(self.richNode) then
        self.richNode:setAnchorPoint(pos)
    end
    if self._outlineLabels then
        for _, ol in ipairs(self._outlineLabels) do
            if ol and not tolua.isnull(ol) then
                ol:setAnchorPoint(pos)
            end
        end
    end
    self.anchorPos = pos
end

function ImageLabel:setImageElementScale(scale)
    self.imageElementScale = scale
    if self.richNode and not self._isSimpleLabel then
        self.richNode:setImageElementScale(scale)
    end
end

function ImageLabel:align(anchor, x, y)
    self:setAnchorPoint(display.ANCHOR_POINTS[anchor])
    if x and y then self:setPosition(x, y) end
    return self
end


-- function ImageLabel:setAnchorPoint(x, y)
--     self.richNode:setAnchorPoint(cc.p(x, y))
--     self.anchorPos = cc.p(x, y)
-- end

function ImageLabel:split(srcStr, separator)
    local ret, sepArray = {}, {}
    if not srcStr or not separator then
        return ret
    end
    while string.len(srcStr) > 0 do
        local i, j = string.find(srcStr, separator)
        if (not i) then
            ret[#ret + 1] = srcStr
            break
        end
        if (i > 1) then
            ret[#ret + 1] = string.sub(srcStr, 1, i - 1)
            table.insert(sepArray, string.sub(srcStr, i, j))
        end
        if (string.len(srcStr) <= j) then
            srcStr = ""
        else
        srcStr = string.sub(srcStr, j + 1, string.len(srcStr))
    end
end

return ret, sepArray
end



return ImageLabel
