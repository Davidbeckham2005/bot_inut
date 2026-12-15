
--[[
文件名：ui.lua
描述：该文件中存放创建UI控件的辅助函数，比如创建label、button...
创建人：liaoyuangang
创建时间：2014.08.28
-- ]]

ui = {}

-- Immediate OTA-deliverable Axmol 2.x FontAtlas protection (runs even on binaries booted
-- before native_boot_compat.lua restarts): block Director:purgeCachedData() across class tables,
-- tolua++ registry metatables, and Director peer table so FontAtlasCache is never wiped mid-session.
if _G.__INU_NATIVE_CPP__ then
    pcall(function()
        local function safeUnusedCleanup(self)
            pcall(function()
                local sfc = cc and cc.SpriteFrameCache and cc.SpriteFrameCache.getInstance and cc.SpriteFrameCache:getInstance()
                if sfc and type(sfc.removeUnusedSpriteFrames) == "function" then
                    pcall(sfc.removeUnusedSpriteFrames, sfc)
                end
                local dir = self or (cc and cc.Director and cc.Director.getInstance and cc.Director:getInstance())
                if dir and type(dir.getTextureCache) == "function" then
                    local tc = dir:getTextureCache()
                    if tc and type(tc.removeUnusedTextures) == "function" then
                        pcall(tc.removeUnusedTextures, tc)
                    end
                end
            end)
        end
        local reg = debug and type(debug.getregistry) == "function" and debug.getregistry() or nil
        local dirTargets = {
            [1] = cc and cc.Director,
            [2] = ax and ax.Director,
            [3] = reg and reg["ax.Director"],
            [4] = reg and reg["cc.Director"],
            [5] = reg and reg["ax::Director"],
            [6] = reg and reg["cc::Director"],
        }
        local okDir, dirInst = pcall(function()
            return cc and cc.Director and cc.Director:getInstance()
        end)
        if okDir and dirInst then
            local mt = (debug and debug.getmetatable and debug.getmetatable(dirInst)) or getmetatable(dirInst)
            dirTargets[7] = mt
            if tolua and type(tolua.getpeer) == "function" and type(tolua.setpeer) == "function" then
                local peer = tolua.getpeer(dirInst)
                if type(peer) ~= "table" then
                    peer = {}
                    tolua.setpeer(dirInst, peer)
                end
                peer.purgeCachedData = safeUnusedCleanup
            end
        end
        for i = 1, 7 do
            local tbl = dirTargets[i]
            if type(tbl) == "table" then
                rawset(tbl, "purgeCachedData", safeUnusedCleanup)
                local idx = rawget(tbl, "__index")
                if type(idx) == "table" then
                    rawset(idx, "purgeCachedData", safeUnusedCleanup)
                end
            end
        end

        -- Globally hide ScrollBar pills on all Axmol 2.x ScrollView / ListView / PageView instances
        local origSetBarMap = {}
        local function disableScrollBarOnInstance(inst)
            if not inst then return end
            local fn = origSetBarMap.fn or inst.setScrollBarEnabled
            if type(fn) == "function" then
                pcall(fn, inst, false)
            end
            if type(inst.setScrollBarOpacity) == "function" then
                pcall(inst.setScrollBarOpacity, inst, 0)
            end
        end
        local scrollTargets = {
            [1] = ccui and ccui.ScrollView,
            [2] = axui and axui.ScrollView,
            [3] = ccui and ccui.ListView,
            [4] = axui and axui.ListView,
            [5] = ccui and ccui.PageView,
            [6] = axui and axui.PageView,
            [7] = reg and reg["axui.ScrollView"],
            [8] = reg and reg["ccui.ScrollView"],
            [9] = reg and reg["axui.ListView"],
            [10] = reg and reg["ccui.ListView"],
            [11] = reg and reg["axui.PageView"],
            [12] = reg and reg["ccui.PageView"],
        }
        for i = 1, 12 do
            local tbl = scrollTargets[i]
            if type(tbl) == "table" then
                local existingSet = rawget(tbl, "setScrollBarEnabled")
                if type(existingSet) == "function" and not rawget(tbl, "__inuScrollBarHidden") then
                    if not origSetBarMap.fn then origSetBarMap.fn = existingSet end
                    rawset(tbl, "setScrollBarEnabled", function(self, _flag)
                        return existingSet(self, false)
                    end)
                end
                local origCreate = rawget(tbl, "create")
                if type(origCreate) == "function" and not rawget(tbl, "__inuScrollBarHidden") then
                    rawset(tbl, "create", function(self, ...)
                        local inst = origCreate(self, ...)
                        disableScrollBarOnInstance(inst)
                        return inst
                    end)
                end
                rawset(tbl, "__inuScrollBarHidden", true)
            end
        end
    end)
end

ui.DEFAULT_FONT_SIZE = 22

ui.TEXT_ALIGN_LEFT    = cc.TEXT_ALIGNMENT_LEFT
ui.TEXT_ALIGN_CENTER  = cc.TEXT_ALIGNMENT_CENTER
ui.TEXT_ALIGN_RIGHT   = cc.TEXT_ALIGNMENT_RIGHT
ui.TEXT_VALIGN_TOP    = cc.VERTICAL_TEXT_ALIGNMENT_TOP
ui.TEXT_VALIGN_CENTER = cc.VERTICAL_TEXT_ALIGNMENT_CENTER
ui.TEXT_VALIGN_BOTTOM = cc.VERTICAL_TEXT_ALIGNMENT_BOTTOM

-- 定义ListView action type
ui.LISTVIEW_ACTION_NONE = 0
ui.LISTVIEW_ACTION_LEFTTORIGHT = 1
ui.LISTVIEW_ACTION_LEFT1RIGHT2 = 2
ui.LISTVIEW_ACTION_RIGHT1LEFT2 = 3

-- 需要使用 Scale9Sprite 创建的图片列表
--[[
-- 各个字段的意义：
    originalSize: 该图片修改为 Scale9之前的大小，其他控件与该图片的相对位置需要使用该尺寸
    viewSize: 该图片修改为 Scale9之前，有效内容区域的大小，即去掉周围透明区域后的大小，
    offsetCenter: 图片有效内容区域相对于整张图片中心的偏移
    capRect: Scale9创建时可以拉伸的区域（以图片的左上角为原点）
    useImage: 是否需要用另外的图片来创建（如果遇到这种情况原来的图片只是作为页面设计的参考，不会加载到内存中）
 ]]
needScale9List = {
    ["c_25.jpg"] = {
        viewSize = cc.size(1136, 640),
        capRect = cc.rect(30, 60, 5, 5),
    },
    ["c_26.png"] = {
        viewSize = cc.size(133, 571),
        capRect = cc.rect(20, 20, 5, 5),
    },
    ["c_27.png"] = {
        viewSize = cc.size(637, 510),
        capRect = cc.rect(50, 50, 5, 5),
    },
    ["c_36.png"] = {
        originalSize = cc.size(1136, 640),
        offsetCenter = cc.p(2, -15),
        viewSize = cc.size(981, 539),
        capRect = cc.rect(70, 110, 5, 5),
    },
    ["c_42.png"] = {
        viewSize = cc.size(1127, 508),
        capRect = cc.rect(20, 20, 5, 5),
    },
    ["c_43.png"] = {
        originalSize = cc.size(573, 558),
        viewSize = cc.size(482, 427),
        capRect = cc.rect(50, 95, 5, 5),
    },
    ["c_54.png"] = {
        viewSize = cc.size(634, 226),
        capRect = cc.rect(20, 20, 5, 5),
    },
    ["c_64.png"] = {
        originalSize = cc.size(656, 640),
        viewSize = cc.size(548, 588),
        capRect = cc.rect(50, 100, 5, 5),
    },
    ["c_71.png"] = {
        viewSize = cc.size(366, 51),
        capRect = cc.rect(15, 15, 5, 5),
    },
    ["c_139.png"] = {
        originalSize = cc.size(833, 631),
        viewSize = cc.size(767, 576),
        capRect = cc.rect(50, 100, 5, 5),
    },
    ["c_181.png"] = {
        viewSize = cc.size(773, 428),
        capRect = cc.rect(50, 100, 5, 5),
    },
    ["c_185.png"] = {
        viewSize = cc.size(781, 436),
        capRect = cc.rect(50, 100, 5, 5),
    },
    -- 锻造页面相关
    ["dz_26.png"] = {
        viewSize = cc.size(135, 522),
        capRect = cc.rect(10, 10, 5, 5),
    },
    ["dz_27.png"] = {
        viewSize = cc.size(354, 522),
        capRect = cc.rect(10, 10, 5, 5),
        useImage = "dz_26.png",
    },
    ["dz_28.png"] = {
        viewSize = cc.size(554, 522),
        capRect = cc.rect(10, 10, 5, 5),
        useImage = "dz_26.png",
    },
    ["dz_31.png"] = {
        viewSize = cc.size(491, 483),
        capRect = cc.rect(10, 10, 5, 5),
    },
    ["yqd_2.png"] = {
        viewSize = cc.size(900, 490),
        capRect = cc.rect(100, 100, 5, 5),
    },
    ["sc_5.png"] = {
        viewSize = cc.size(498, 126),
        capRect = cc.rect(170, 60, 5, 5),
    },

    --- 自动生成的
    ["bb_3.png"] = {
        viewSize = cc.size(644, 506),
        capRect = cc.rect(58, 61, 5, 5),
    },
    ["dl_52.png"] = {
        viewSize = cc.size(457, 600),
        capRect = cc.rect(42, 37, 5, 5),
    },
    ["dm_1.png"] = {
        viewSize = cc.size(482, 84),
        capRect = cc.rect(23, 21, 5, 5),
    },
    ["dm_11.png"] = {
        viewSize = cc.size(596, 47),
        capRect = cc.rect(17, 13, 5, 5),
    },
    ["dwdh_24.png"] = {
        viewSize = cc.size(409, 123),
        capRect = cc.rect(65, 36, 5, 5),
    },
    ["gh_3.jpg"] = {
        viewSize = cc.size(449, 200),
        capRect = cc.rect(35, 40, 5, 5),
    },
    ["gh_46.png"] = {
        viewSize = cc.size(536, 166),
        capRect = cc.rect(57, 42, 5, 5),
    },
    ["gh_56.png"] = {
        viewSize = cc.size(339, 145),
        capRect = cc.rect(54, 37, 5, 5),
    },
    ["gh_87.png"] = {
        viewSize = cc.size(948, 130),
        capRect = cc.rect(44, 32, 5, 5),
    },
    ["gh_9.png"] = {
        viewSize = cc.size(450, 508),
        capRect = cc.rect(91, 79, 5, 5),
    },
    ["jd_2.png"] = {
        viewSize = cc.size(573, 494),
        capRect = cc.rect(110, 130, 5, 5),
    },
    ["jd_3.png"] = {
        viewSize = cc.size(519, 127),
        capRect = cc.rect(58, 30, 5, 5),
    },
    ["ldzt_2.png"] = {
        viewSize = cc.size(548, 211),
        capRect = cc.rect(80, 61, 5, 5),
    },
    ["ldzt_3.png"] = {
        viewSize = cc.size(548, 134),
        capRect = cc.rect(97, 55, 5, 5),
    },
    ["ldzt_4.png"] = {
        viewSize = cc.size(548, 144),
        capRect = cc.rect(123, 67, 5, 5),
    },
    ["lt_8.png"] = {
        viewSize = cc.size(420, 100),
        capRect = cc.rect(51, 44, 5, 5),
    },
    ["mainbg.png"] = {
        viewSize = cc.size(1080, 62),
        capRect = cc.rect(535, 11, 5, 5),
    },
    ["nm_1.png"] = {
        viewSize = cc.size(61, 467),
        capRect = cc.rect(7, 228, 5, 5),
    },
    ["nm_4.png"] = {
        viewSize = cc.size(1136, 640),
        capRect = cc.rect(41, 315, 5, 5),
    },
    ["sc_31.png"] = {
        viewSize = cc.size(748, 502),
        capRect = cc.rect(72, 66, 5, 5),
    },
    ["sy_55.png"] = {
        viewSize = cc.size(449, 217),
        capRect = cc.rect(68, 43, 5, 5),
    },
    ["sy_84.png"] = {
        viewSize = cc.size(451, 163),
        capRect = cc.rect(50, 24, 5, 5),
    },
    ["xsbz_2.png"] = {
        viewSize = cc.size(318, 398),
        capRect = cc.rect(74, 194, 5, 5),
    },
    ["xshd_34.png"] = {
        viewSize = cc.size(536, 384),
        capRect = cc.rect(80, 73, 5, 5),
    },
    ["xshd_56.png"] = {
        viewSize = cc.size(482, 428),
        capRect = cc.rect(80, 83, 5, 5),
    },
    ["xsrw_2.png"] = {
        viewSize = cc.size(718, 203),
        capRect = cc.rect(94, 76, 5, 5),
    },
    ["xy_2.png"] = {
        viewSize = cc.size(1136, 50),
        capRect = cc.rect(62, 20, 5, 5),
    },
    ["xyzy_2.png"] = {
        viewSize = cc.size(710, 268),
        capRect = cc.rect(22, 129, 5, 5),
    },
    ["xzyy_16.jpg"] = {
        viewSize = cc.size(428, 139),
        capRect = cc.rect(46, 27, 5, 5),
    },
    ["xzyy_35.png"] = {
        viewSize = cc.size(178, 276),
        capRect = cc.rect(41, 46, 5, 5),
    },
    ["yl_22.png"] = {
        viewSize = cc.size(467, 40),
        capRect = cc.rect(32, 15, 5, 5),
    },
    ["yl_3.png"] = {
        viewSize = cc.size(408, 325),
        capRect = cc.rect(62, 29, 5, 5),
    },
    ["zd_13.png"] = {
        viewSize = cc.size(800, 130),
        capRect = cc.rect(59, 27, 5, 5),
    },
    ["zdjd_17.png"] = {
        viewSize = cc.size(737, 144),
        capRect = cc.rect(69, 54, 5, 5),
    },
    ["zh_1.png"] = {
        viewSize = cc.size(491, 483),
        capRect = cc.rect(240, 236, 5, 5),
    },
    ["zy_6.png"] = {
        viewSize = cc.size(766, 126),
        capRect = cc.rect(378, 12, 5, 5),
    },

    --- 自动生成后需要手动调整的
    ["dm_10.png"] = {
        viewSize = cc.size(1075, 481),
        capRect = cc.rect(10, 10, 5, 5),
    },
    ["dw_7.jpg"] = {
        viewSize = cc.size(933, 235),
        capRect = cc.rect(461, 65, 5, 5),
    },
    ["dw_8.jpg"] = {
        viewSize = cc.size(932, 309),
        capRect = cc.rect(461, 65, 5, 5),
    },
    ["lt_3.png"] = {
        viewSize = cc.size(1075, 485),
        capRect = cc.rect(30, 30, 5, 5),
    },
    ["lt_4.png"] = {
        viewSize = cc.size(1075, 485),
        capRect = cc.rect(30, 30, 5, 5),
    },
    ["xshd_33.png"] = {
        viewSize = cc.size(275, 407),
        capRect = cc.rect(20, 80, 5, 5),
    },
}

local shareTextureCache = cc.Director:getInstance():getTextureCache()

-- 覆写 TextureCache:addImage
-- 检查display.TEXTURES_PIXEL_FORMAT是否对该图片已经指定绘制方式
-- 对未指定格式的jpg图片使用cc.TEXTURE2_D_PIXEL_FORMAT_RG_B888
if not shareTextureCache.__defalut_addImage then
    shareTextureCache.__defalut_addImage = shareTextureCache.addImage
end
shareTextureCache.addImage = function(_, filename)
    local ret
    if _G.__INU_NATIVE_CPP__ then
        return shareTextureCache:__defalut_addImage(filename)
    end
    local alphoFormat = display.TEXTURES_PIXEL_FORMAT[filename]
    if not alphoFormat and string.lower(filename):match("[^%s+]%.jpg") then
        alphoFormat = cc.TEXTURE2_D_PIXEL_FORMAT_RG_B888
    end
    if alphoFormat then
        cc.Texture2D:setDefaultAlphaPixelFormat(alphoFormat)
        ret = shareTextureCache:__defalut_addImage(filename)
        cc.Texture2D:setDefaultAlphaPixelFormat(cc.TEXTURE2_D_PIXEL_FORMAT_RGB_A8888)
    else
        ret = shareTextureCache:__defalut_addImage(filename)
    end

   return ret
end

-- 覆写 cc.Sprite:create
-- 检查display.TEXTURES_PIXEL_FORMAT是否对该图片已经指定绘制方式
-- 对未指定格式的jpg图片使用cc.TEXTURE2_D_PIXEL_FORMAT_RG_B888
if not cc.Sprite.__defalut_create then
    cc.Sprite.__defalut_create = cc.Sprite.create
end
cc.Sprite.create = function(_, filename)
    local sprite
    if not filename then
        sprite = cc.Sprite:__defalut_create(filename)
    else
        sprite = ui.newSprite(filename)
    end
    return sprite
end


--- 获取图片的大小
--[[
-- 参数
    filename: 图片文件名 或 图像帧名称 当 textureResType == ccui.TextureResType.plistType 时为图像帧名称，否则为图片文件名
    textureResType : 图片资源的类型（ccui.TextureResType = {localType = 0, plistType = 1,}），默认为 ccui.TextureResType.localType (图片文件)
    texturePlist : 图像帧资源对应的plist文件, 只有 textureResType == ccui.TextureResType.plistType 时，该参数有效
 ]]
function ui.getImageSize(filename, textureResType, texturePlist)
    if needScale9List[filename] then
        return needScale9List[filename].originalSize or needScale9List[filename].viewSize
    end

    local frameCache = cc.SpriteFrameCache:getInstance()
    local frame = frameCache:getSpriteFrame(filename)
    if textureResType == ccui.TextureResType.plistType then
        if not frame then
            if not texturePlist then
                print("ui.getImageSize not found SpriteFrame:", filename)
                return cc.size(0, 0)
            end
            frameCache:addSpriteFrames(texturePlist)
            frame = frameCache:getSpriteFrame(filename)
        end
        return frame:getOriginalSizeInPixels()
    else
        if frame then
            return frame:getOriginalSizeInPixels()
        else
            return shareTextureCache:addImage(filename):getContentSizeInPixels()
        end
    end
end


--[[
-- 创建一个图像帧对象。
-- 参数：
－   frameName：图像帧名称

-- 返回 SpriteFrameCache 对象
]]
function ui.newSpriteFrame(frameName)
    local tempFrameCache = cc.SpriteFrameCache:getInstance()
    local frame = tempFrameCache:getSpriteFrame(frameName)
    if not frame then
        printError("Display.newSpriteFrame() - invalid frameName %s", tostring(frameName))
    end
    return frame
end

--[[
-- 参数
    filename: 图片文件名 或 图像帧名称 当 textureResType == ccui.TextureResType.plistType 时为图像帧名称，否则为图片文件名
    textureResType : 图片资源的类型（ccui.TextureResType = {localType = 0, plistType = 1,}），默认为 ccui.TextureResType.localType (图片文件)
    texturePlist : 图像帧资源对应的plist文件, 只有 textureResType == ccui.TextureResType.plistType 时，该参数有效
 ]]
function ui.newSprite(filename, textureResType, texturePlist)
    local spriteClass_create = function(...)
        local create = cc.Sprite.__defalut_create or cc.Sprite.create
        return create(cc.Sprite, ...)
    end

    local sprite
    if needScale9List[filename] then
        local tempFilename = needScale9List[filename].useImage or filename
        local srcSize = shareTextureCache:addImage(tempFilename):getContentSizeInPixels()
        local viewSize = needScale9List[filename].viewSize
        local capRect = needScale9List[tempFilename].capRect or cc.rect(srcSize.width / 3, srcSize.height / 3, srcSize.width / 3, srcSize.height / 3)
        sprite = cc.Scale9Sprite:create(tempFilename, cc.rect(0, 0, srcSize.width, srcSize.height), capRect)
        sprite:setContentSize(viewSize)
        if needScale9List[filename].needTitle then
            local tempSize = shareTextureCache:addImage("test.png"):getContentSizeInPixels()
            local tempCount = math.ceil((viewSize.width - 10) / tempSize.width)
            for index = 1, tempCount do
                local tempSprite = spriteClass_create("test.png")
                tempSprite:setAnchorPoint(cc.p(0, 1))
                tempSprite:setPosition(cc.p((index - 1) * tempSize.width + 5, viewSize.height))
                if index == tempCount then
                    tempSprite:setTextureRect(cc.rect(0, 0, viewSize.width - 10 - (index - 1) * tempSize.width, tempSize.height))
                end
                sprite:addChild(tempSprite)
            end
        end
    else
        if textureResType == ccui.TextureResType.plistType then
            local frameCache = cc.SpriteFrameCache:getInstance()
            local frame = frameCache:getSpriteFrame(filename)
            if not frame then
                if not texturePlist then
                    print("ui.getImageSize not found SpriteFrame:", filename)
                    return
                end
                frameCache:addSpriteFrames(texturePlist)
            end
            sprite = cc.Sprite:createWithSpriteFrameName(filename)
        else
            require("Common.Display")
            if _G.__INU_NATIVE_CPP__ then
                sprite = spriteClass_create(filename)
            else
                local alphoFormat = display.TEXTURES_PIXEL_FORMAT[filename]
                if not alphoFormat and string.lower(filename):match("[^%s+]%.jpg") then
                    alphoFormat = cc.TEXTURE2_D_PIXEL_FORMAT_RG_B888
                end
                if alphoFormat then
                    cc.Texture2D:setDefaultAlphaPixelFormat(alphoFormat)
                    sprite = spriteClass_create(filename)
                    cc.Texture2D:setDefaultAlphaPixelFormat(cc.TEXTURE2_D_PIXEL_FORMAT_RGB_A8888)
                else
                    sprite = spriteClass_create(filename)
                end
            end
        end

    end

    if sprite == nil then
        print("file not exists: ", filename)
        return nil
    end

    function sprite:align(anchor, x, y)
        self:setAnchorPoint(display.ANCHOR_POINTS[anchor])
        if x and y then self:setPosition(x, y) end
        return self
    end

    return sprite
end

function ui.newScale9Sprite(filename)
    local sprite = cc.Scale9Sprite:create(filename)

    function sprite:align(anchor, x, y)
        self:setAnchorPoint(display.ANCHOR_POINTS[anchor])
        if x and y then self:setPosition(x, y) end
        return self
    end

    return sprite
end

--[[--

]]
function ui.newTilesSprite(filename, rect)
    if not rect then
        rect = cc.rect(0, 0, display.width, display.height)
    end
    local sprite = cc.Sprite:create(filename, rect)
    if not sprite then
        printError("Display.newTilesSprite() - create sprite failure, filename %s", tostring(filename))
        return
    end

    local tp = ccTexParams()
    tp.minFilter = 9729
    tp.magFilter = 9729
    tp.wrapS = 10497
    tp.wrapT = 10497
    sprite:getTexture():setTexParameters(tp)

    display.align(sprite, display.LEFT_BOTTOM, 0, 0)

    return sprite
end

--[[
-- 创建 ccui.Button
-- 参数params中各个字段为：
    {
        normalImage      : 正常图片，必须提供
        lightedImage     : 按下图片，可选设置，默认为normal
        disabledImage    : 不可用时图片，可选设置，默认为normal
        textureResType   : 图片资源的类型（ccui.TextureResType = {localType = 0, plistType = 1,}）
        texturePlist     : 图片资源对应的plist文件
        size        : 按钮大小，可选设置，默认为normal图片大小
        position    : 按钮位置, 可选设置，默认为(0，0)点
        clickAction : 点击事件，可选设置
        clickAudio  : 点击音效(clickAction有效)，默认为ButtonAudio.normal, 设置为""可取消音效
        text        : 显示的字符串(必须和fontSize同时提供)，可选设置
        fontSize    : 显示的字符串字体大小(必须和text同时提供)，可选设置
        fontName    : 字体名，可选设置，默认为 _FONT_BUTTON
        textColor   : 字体颜色，可选设置
        needShadow  = true, -- 是否需要阴影，可选设置，默认为 false
        shadowColor = nil,  -- 阴影的颜色，可选设置，默认为 ColorList.ccShadow，如果 needShadow 不为 true，该参数无效
        shadowOffset = nil, -- 阴影的偏移，可选设置，默认为 cc.size(1.5, -1.5)，如果 needShadow 不为 true，该参数无效
        needOutLine = false, -- 是否需要描边，可选设置，默认为false
        outlineColor = nil, -- 文字描边的颜色，可选设置，默认为 ColorList.ccOutline，如果 needOutLine 不为 true，该参数无效
        outlineSize = 2,    -- 文字描边的大小，可选设置，默认为 2，如果 needOutLine 不为 true，该参数无效

        titleImage  : 按钮上的图片，可选设置
        anchorPoint : 可选设置
        scale       : 可选设置

        titlePosRateX   : title图片或文字的X坐标相对按钮宽度的比例，默认为0.5
        titlePosRateY   : title图片或文字的Y坐标相对按钮高度的比例，默认为0.5
    }
]]
function ui.newButton(params)
    if not params or not params.normalImage then
        return
    end
    if params.textureResType and params.texturePlist and params.texturePlist ~= "" then
        cc.SpriteFrameCache:getInstance():addSpriteFrames(params.texturePlist)
    end

    local lightedImage = params.lightedImage or params.selectedImage or params.normalImage
    local disabledImage = params.disabledImage or ""
    local button = ccui.Button:create(params.normalImage, lightedImage, disabledImage, params.textureResType or ccui.TextureResType.localType)
    button:setPressedActionEnabled(true)

    if params.size then
        button:setScale9Enabled(true)
        button:setContentSize(params.size)
    end

    if not params.needOutLine and params.needOutLine ~= false then
        params.outlineColor = ColorList.ccOutline
    end

    if params.needShadow then
        params.shadowColor = ColorList.ccShadow
    end

    local titlePosRateX = params.titlePosRateX or 0.5
    local titlePosRateY = params.titlePosRateY or 0.5
    local buttonSize = button:getContentSize()

    button:getExtendNode2():setPosition(buttonSize.width/2, buttonSize.height/2)
    button:getExtendNode():setPosition(buttonSize.width/2, buttonSize.height/2)

    -- 判断是否带字符串显示
    if params.text then
        --[[
        自带文字没有提供描边方法
        button:setTitleText(params.text)
        button:setTitleColor(params.textColor or ColorList.ccBtnText)
        button:setTitleFontSize(params.fontSize or ui.DEFAULT_FONT_SIZE)
        button:setTitleFontName(params.fontName or _FONT_BUTTON)
        --]]
        local titleLabel = ui.newLabel({
            text = params.text,
            font = params.fontName or _FONT_BUTTON,
            size = params.fontSize or ui.DEFAULT_FONT_SIZE,
            color = params.textColor or ColorList.ccBtnText,

            needShadow  = params.needShadow, -- 是否需要阴影，可选设置，默认为 true
            shadowColor = params.shadowColor,  -- 阴影的颜色，可选设置，默认为 ColorList.ccShadow，如果 needShadow 不为 true，该参数无效
            shadowOffset = params.shadowOffset, -- 阴影的偏移，可选设置，默认为 cc.size(1.5, -1.5)，如果 needShadow 不为 true，该参数无效
            needOutLine = params.needOutLine ~= false or params.needOutLine, -- 是否需要描边，可选设置，默认为false
            outlineColor = params.outlineColor, -- 文字描边的颜色，可选设置，默认为 ColorList.ccOutline，如果 needOutLine 不为 true，该参数无效
            outlineSize = params.outlineSize or 2,    -- 文字描边的大小，可选设置，默认为 2，如果 needOutLine 不为 true，该参数无效

            x = buttonSize.width * (titlePosRateX - 0.5),
            y = buttonSize.height * (titlePosRateY - 0.5),
        })


        button:getExtendNode2():addChild(titleLabel, 1)
        button.mTitleLabel = titleLabel
    end

    -- 创建title image
    if params.titleImage then
        button.titleSprite = cc.Sprite:create(params.titleImage)
        button.titleSprite:setPosition(buttonSize.width * (titlePosRateX - 0.5), buttonSize.height * (titlePosRateY - 0.5))
        button:getExtendNode2():addChild(button.titleSprite, 1)
    end

    -- 修改titleImage
    button.setTitleImage = function(target, titleImage)
        if target.titleSprite == nil then
            target.titleSprite = cc.Sprite:create(titleImage)
            target:getExtendNode2():addChild(target.titleSprite, 1)
        else
            target.titleSprite:setTexture(titleImage)
        end
    end

    -- 设置位置
    if params.position then
        button:setPosition(params.position)
    end

    -- 设置缩放
    if params.scale then
        button:setScale(params.scale)
    end

    -- 设置瞄点
    if params.anchorPoint then
        button:setAnchorPoint(params.anchorPoint)
    end

    -- 修改Label
    function button:setTitleText(text)
        if self.mTitleLabel then
            self.mTitleLabel:setString(text)
        end
    end

    -- 修改颜色
    function button:setTitleColor(color)
        if self.mTitleLabel then
            self.mTitleLabel:setColor(color)
        end
    end

    -- 定位
    function button:align(anchor, x, y)
        self:setAnchorPoint(display.ANCHOR_POINTS[anchor])
        if x and y then self:setPosition(x, y) end
        return self
    end

    -- 点击事件
    function button:setClickAction(clickAction)
        self.mClickAction = clickAction
    end

    -- 设置点击事件
    button:setClickAction(params.clickAction)

    button:addTouchEventListener(function(sender, event)
        if event == ccui.TouchEventType.began then
            button.mBeginPos = sender:getTouchBeganPosition()
        elseif event == ccui.TouchEventType.ended then
            local endPos = sender:getTouchEndPosition()
            local beginPos = button.mBeginPos or endPos
            local distance = math.sqrt(math.pow(endPos.x - beginPos.x, 2) + math.pow(endPos.y - beginPos.y, 2))
            if distance < (55 * (Adapter.MinScale or 1)) then
                if not params.clickAudio then
                    playEffect("sound_dianji.mp3")
                elseif params.clickAudio ~= "" then
                    playEffect(params.clickAudio)
                end

                if button.mClickAction then
                    button.mClickAction(button)
                end
            end
        end
    end)

    return button
--        if not params or not params.normalImage then
--            return
--        end
--        if params.textureResType and params.texturePlist and params.texturePlist ~= "" then
--            cc.SpriteFrameCache:getInstance():addSpriteFrames(params.texturePlist)
--        end
--
--        local lightedImage = params.lightedImage or params.selectedImage or params.normalImage
--        local disabledImage = params.disabledImage or ""
--        local button = ccui.Button:create(params.normalImage, lightedImage, disabledImage, params.textureResType or ccui.TextureResType.localType)
--        button:setPressedActionEnabled(true)
--
--        if params.size then
--            button:setScale9Enabled(true)
--            button:setContentSize(params.size)
--        else
--            -- if params.text and not params.fixedSize then
--            --     local textCount = string.utf8len(params.text)
--            --     local size = ButtonSize[textCount]
--            --     if size then
--            --         button:setScale9Enabled(true)
--            --         button:setContentSize(size)
--            --     end
--            -- end
--        end
--
--        local titlePosRateX = params.titlePosRateX or 0.5
--        local titlePosRateY = params.titlePosRateY or 0.5
--        local buttonSize = button:getContentSize()
--
--        button:getExtendNode2():setPosition(buttonSize.width/2, buttonSize.height/2)
--
--        -- 判断是否带字符串显示·
--        if params.text then
--            local tempStr = params.text
--            if string.utf8len(tempStr) == 2 then
--                tempStr = string.utf8sub(params.text, 1, 1) .. " " .. string.utf8sub(params.text, 2, 2)
--            end
--            local titleLabel = ui.newLabel({
--                text = tempStr,
--                font = params.fontName or _FONT_BUTTON,
--                size = params.fontSize or ui.DEFAULT_FONT_SIZE,
--                color = params.textColor or ColorList.ccBtnText,
--                shadowColor = params.shadowColor,
--                outlineColor = params.outlineColor,
--                outlineSize = params.outlineSize,
--                x = buttonSize.width * (titlePosRateX - 0.5),
--                y = buttonSize.height * (titlePosRateY - 0.5),
--                dimensions = params.textWidth and cc.size(params.textWidth, 0),
--            })
--            titleLabel:setAnchorPoint(cc.p(0.5, 0.5))
--
--            button:getExtendNode2():addChild(titleLabel)
--            button.mTitleLabel = titleLabel
--        end
--
--        -- 创建title image
--        if params.titleImage then
--            button.titleSprite = ui.newSprite(params.titleImage)
--            button.titleSprite:setPosition(buttonSize.width * (titlePosRateX - 0.5), buttonSize.height * (titlePosRateY - 0.5))
--            button:getExtendNode2():addChild(button.titleSprite, 1)
--        end
--
--        -- 修改titleImage
--        button.setTitleImage = function(target, titleImage)
--            if target.titleSprite == nil then
--                target.titleSprite = ui.newSprite(titleImage)
--                target:getExtendNode2():addChild(target.titleSprite, 1)
--            else
--                target.titleSprite:setTexture(titleImage)
--            end
--        end
--
--        -- 设置位置
--        if params.position then
--            button:setPosition(params.position)
--        end
--
--        -- 设置缩放
--        if params.scale then
--            button:setScale(params.scale)
--        end
--
--        -- 设置瞄点
--        if params.anchorPoint then
--            button:setAnchorPoint(params.anchorPoint)
--        end
--
--        -- 修改Label
--        function button:setTitleText(text)
--            if self.mTitleLabel then
--                local tempStr = text
--                if string.utf8len(tempStr) == 2 then
--                    tempStr = string.utf8sub(text, 1, 1) .. " " .. string.utf8sub(text, 2, 2)
--                end
--
--                self.mTitleLabel:setString(tempStr)
--            end
--        end
--
--        -- 修改颜色
--        function button:setTitleColor(color)
--            if self.mTitleLabel then
--                self.mTitleLabel:setTextColor(color)
--            end
--        end
--
--        function button:setTitleRateY(posRateY)
--            local size  = button:getContentSize()
--            local y = size.height * (posRateY - 0.5)
--            self.mTitleLabel:setPositionY(y)
--        end
--
--        -- 定位
--        function button:align(anchorPoint, x, y)
--            if anchorPoint then
--                self:setAnchorPoint(anchorPoint)
--            end
--            if x and y then
--                self:setPosition(x, y)
--            end
--            return self
--        end
--
--        -- 点击事件
--        function button:setClickAction(clickAction)
--            self.mClickAction = clickAction
--        end
--
--        -- 设置点击事件
--        button:setClickAction(params.clickAction)
--
--        button:addTouchEventListener(function(sender, event)
--            if event == ccui.TouchEventType.began then
--                button.mBeginPos = sender:getTouchBeganPosition()
--            elseif event == ccui.TouchEventType.ended then
--                local beginPos = button.mBeginPos
--                local endPos = sender:getTouchEndPosition()
--                local distance = math.sqrt(math.pow(endPos.x - beginPos.x, 2) + math.pow(endPos.y - beginPos.y, 2))
--                if distance < (40 * Adapter.MinScale) then
--                    if not params.clickAudio then
--                        playEffect("sound_dianji.mp3")
--                    elseif params.clickAudio ~= "" then
--                        playEffect(params.clickAudio)
--                    end
--
--                    if button.mClickAction then
--                        button.mClickAction(button)
--                    end
--                end
--            end
--        end)
--
--        return button
end

--[[
-- 创建 LabelTTF 文字显示对象
-- 参数：
    {
        text = "",          -- 显示的内容
        font = nil,         -- 显示的字体, 默认为 _FONT_DEFAULT
        size = 24,          -- 显示字体的大小,默认为24号字
        color = nil,        -- 显示的颜色，默认为 ColorList.ccWhite

        needShadow  = false, -- 是否需要阴影，可选设置，默认为 false
        shadowColor = nil,  -- 阴影的颜色，可选设置，默认为 ColorList.ccShadow，如果 needShadow 为 true，该参数无效
        shadowOffset = nil, -- 阴影的偏移，可选设置，默认为 cc.size(1.5, -1.5)，如果 needShadow 不为 true，该参数无效
        needOutLine = nil, -- 是否需要描边，可选设置，默认为false
        outlineColor = nil, -- 文字描边的颜色，可选设置，默认为 ColorList.ccOutline，如果 needOutLine 不为 true，该参数无效
        outlineSize = params.outlineSize or 1,    -- 文字描边的大小，可选设置，默认为 1，如果 needOutLine 不为 true，该参数无效

        align = nil,        -- 水平对齐方式, 默认为 ui.TEXT_ALIGN_LEFT
        valign = nil,       -- 垂直对齐方式，默认为 ui.TEXT_VALIGN_CENTER
        x = 0,              -- x坐标， 默认为0
        y = 0,              -- y坐标，默认为0
        dimensions = nil,   -- 显示区域大小，默认不设置大小, dimensions.height = 0 的时候，自动计算高度
    }
]]--
-- Exact 151 non-ASCII UTF-8 glyphs supported by UTMCAFETA.ttf (all Vietnamese letters + 17 symbols).
-- Prevents UTMCAFETA.ttf .notdef ("Font chu UTM su dung Bang ma UNICODE...") warning stamp on APK/iOS/Win/Web.
local _UTM_SAFE_UTF8 = {}
do
    local safeList = {
        "\194\168","\194\169","\194\174","\194\180","\194\182","\194\188","\194\189","\194\190",
        "\195\128","\195\129","\195\130","\195\131","\195\136","\195\137","\195\138","\195\140",
        "\195\141","\195\146","\195\147","\195\148","\195\149","\195\153","\195\154","\195\157",
        "\195\160","\195\161","\195\162","\195\163","\195\168","\195\169","\195\170","\195\172",
        "\195\173","\195\178","\195\179","\195\180","\195\181","\195\183","\195\185","\195\186",
        "\195\189","\196\130","\196\131","\196\140","\196\141","\196\144","\196\145","\196\168",
        "\196\169","\197\168","\197\169","\198\160","\198\161","\198\175","\198\176",
        "\225\186\160","\225\186\161","\225\186\162","\225\186\163","\225\186\164","\225\186\165","\225\186\166","\225\186\167",
        "\225\186\168","\225\186\169","\225\186\170","\225\186\171","\225\186\172","\225\186\173","\225\186\174","\225\186\175",
        "\225\186\176","\225\186\177","\225\186\178","\225\186\179","\225\186\180","\225\186\181","\225\186\182","\225\186\183",
        "\225\186\184","\225\186\185","\225\186\186","\225\186\187","\225\186\188","\225\186\189","\225\186\190","\225\186\191",
        "\225\187\128","\225\187\129","\225\187\130","\225\187\131","\225\187\132","\225\187\133","\225\187\134","\225\187\135",
        "\225\187\136","\225\187\137","\225\187\138","\225\187\139","\225\187\140","\225\187\141","\225\187\142","\225\187\143",
        "\225\187\144","\225\187\145","\225\187\146","\225\187\147","\225\187\148","\225\187\149","\225\187\150","\225\187\151",
        "\225\187\152","\225\187\153","\225\187\154","\225\187\155","\225\187\156","\225\187\157","\225\187\158","\225\187\159",
        "\225\187\160","\225\187\161","\225\187\162","\225\187\163","\225\187\164","\225\187\165","\225\187\166","\225\187\167",
        "\225\187\168","\225\187\169","\225\187\170","\225\187\171","\225\187\172","\225\187\173","\225\187\174","\225\187\175",
        "\225\187\176","\225\187\177","\225\187\178","\225\187\179","\225\187\180","\225\187\181","\225\187\182","\225\187\183",
        "\225\187\184","\225\187\185",
        "\226\128\144","\226\128\152","\226\128\153","\226\128\156","\226\128\157","\226\128\166",
    }
    for i = 1, #safeList do
        _UTM_SAFE_UTF8[safeList[i]] = true
    end
end

local _UTM_REPLACE_UTF8 = {
    ["\239\188\140"] = ", ",   -- ，
    ["\239\188\155"] = "; ",   -- ；
    ["\239\188\154"] = ": ",   -- ：
    ["\227\128\130"] = ".",    -- 。
    ["\227\128\129"] = ", ",   -- 、
    ["\239\188\129"] = "!",    -- ！
    ["\239\188\159"] = "?",    -- ？
    ["\239\188\136"] = "(",    -- （
    ["\239\188\137"] = ")",    -- ）
    ["\239\189\158"] = "~",    -- ～
    ["\239\188\139"] = "+",    -- ＋
    ["\239\188\141"] = "-",    -- －
    ["\239\188\157"] = "=",    -- ＝
    ["\239\188\133"] = "%",    -- ％
    ["\239\188\143"] = "/",    -- ／
    ["\239\188\134"] = "&",    -- ＆
    ["\239\188\131"] = "#",    -- ＃
    ["\239\188\132"] = "$",    -- ＄
    ["\239\188\142"] = ".",    -- ．
    ["\239\188\187"] = "[",    -- ［
    ["\239\188\189"] = "]",    -- ］
    ["\227\128\138"] = "\"",   -- 《
    ["\227\128\139"] = "\"",   -- 》
    ["\194\171"]     = "\"",   -- «
    ["\194\187"]     = "\"",   -- »
    ["\227\128\144"] = "[",    -- 【
    ["\227\128\145"] = "]",    -- 】
    ["\227\128\140"] = "\"",   -- 「
    ["\227\128\141"] = "\"",   -- 」
    ["\226\128\162"] = "*",    -- •
    ["\226\151\143"] = "*",    -- ●
    ["\226\128\147"] = "-",    -- –
    ["\226\128\148"] = "-",    -- —
    ["\195\151"]     = "x",    -- ×
    ["\194\183"]     = ".",    -- ·
    ["\227\131\187"] = ".",    -- ・
    ["\194\160"]     = " ",    -- NBSP
    ["\227\128\128"] = " ",    -- ideographic space
    ["\226\128\139"] = "",     -- ZWSP
    ["\239\187\191"] = "",     -- BOM
    ["\226\133\160"] = "I", ["\226\133\161"] = "II", ["\226\133\162"] = "III",
    ["\226\133\163"] = "IV", ["\226\133\164"] = "V", ["\226\133\165"] = "VI",
    ["\226\133\166"] = "VII", ["\226\133\167"] = "VIII", ["\226\133\168"] = "IX", ["\226\133\169"] = "X",
    ["\226\133\176"] = "i", ["\226\133\177"] = "ii", ["\226\133\178"] = "iii", ["\226\133\179"] = "iv", ["\226\133\180"] = "v",
    ["\197\141"] = "o", ["\197\140"] = "O", ["\197\171"] = "u", ["\197\170"] = "U",
    ["\196\129"] = "a", ["\196\128"] = "A", ["\196\147"] = "e", ["\196\146"] = "E",
    ["\196\171"] = "i", ["\196\170"] = "I",
    ["\239\188\144"] = "0", ["\239\188\145"] = "1", ["\239\188\146"] = "2",
    ["\239\188\147"] = "3", ["\239\188\148"] = "4", ["\239\188\149"] = "5",
    ["\239\188\150"] = "6", ["\239\188\151"] = "7", ["\239\188\152"] = "8", ["\239\188\153"] = "9",
}

local _utmSanitizeCache = {}
local _utmSanitizeCount = 0

function SanitizeUtmText(text)
    local s = tostring(text or "")
    if not s:find("[\128-\255]") then
        return s
    end
    local cached = _utmSanitizeCache[s]
    if cached ~= nil then
        return cached
    end
    local out = s:gsub("[\194-\244][\128-\191]+", function(ch)
        if _UTM_SAFE_UTF8[ch] then
            return ch
        end
        local rep = _UTM_REPLACE_UTF8[ch]
        if rep ~= nil then
            return rep
        end
        return ""
    end)
    if _utmSanitizeCount >= 2048 then
        _utmSanitizeCache = {}
        _utmSanitizeCount = 0
    end
    _utmSanitizeCache[s] = out
    _utmSanitizeCount = _utmSanitizeCount + 1
    return out
end

function ui.newLabel(params)
    if not params then params = NULL end

    local text       = SanitizeUtmText(tostring(params.text or ""))
    if not params.noAutoFormat and type(FormatLargeNumbersWithDots) == "function" then
        text = FormatLargeNumbersWithDots(text)
    end
    local font       = params.font or _FONT_DEFAULT
    local size       = params.size or ui.DEFAULT_FONT_SIZE
    local textAlign  = params.align or ui.TEXT_ALIGN_LEFT
    local textValign = params.valign or ui.TEXT_VALIGN_CENTER

    if params.needOutLine then
        if not params.outlineColor then
            params.outlineColor = ColorList.ccOutline
        end
    end

    if params.needShadow then
        params.shadowColor = ColorList.ccShadow
    end

    -- 初始化设置label大小
    local dimensions = params.dimensions
    if not dimensions then
        dimensions = cc.size(0, 0)
    end
    dimensions = cc.size(dimensions.width, 0)

    local label
    local extension = font:match("%.([^%.]+)$")

    local fontImageMark = text:find(".ttf") or text:find("{[%w_/]+%.[jpngJPNG]+}")
    -- or text:find("#%x%x%x%x%x%x") or text:find("{%x+ ?,? ?[%w-%.]*}")
    if not extension and not fontImageMark then
        label = cc.Label:createWithSystemFont(text, font, size, dimensions, textAlign, textValign)
    else
        extension = extension and string.lower(extension)
        if extension == "ttf" or fontImageMark then
            label = require("Common.ImageLabel").new({text=text, font=font, size=size, dimensions=dimensions,
                textAlign = textAlign, textValign = textValign, color=params.color, outlineColor= params.outlineColor, outlineSize=params.outlineSize, shadowColor=params.shadowColor})
            label.isRichText = true
        elseif extension == "fnt" then
            label = cc.Label:createWithBMFont(font, text, textAlign, 0, cc.p(0, 0))
        elseif extension == "png" and params.charSize then
            label = cc.Label:createWithCharMap(font, params.charSize.width, params.charSize.height, params.startChar)
            label:setString(text)
        end
    end

    -- system label参数设置
    if not label.isRichText then
        if params.color then
            label:setColor(params.color)
        end
        if params.outlineColor then
            if _G.__INU_NATIVE_CPP__ then
                local oc = params.outlineColor
                if type(label.enableShadow) == "function" then
                    pcall(label.enableShadow, label, cc.c4b(oc.r or 0, oc.g or 0, oc.b or 0, oc.a or 255), cc.size(1.5, -1.5), 0)
                end
            else
                label:enableOutline(params.outlineColor, params.outlineSize or 1)
            end
        end
        if params.shadowColor then
            label:enableShadow(cc.c4b(params.shadowColor.r,params.shadowColor.g,params.shadowColor.b,255))
        end
        if params.scale then
            label:setSystemFontSize(size * params.scale)
            if params.dimensions then
                label:setDimensions(dimensions.width * params.scale, dimensions.height * params.scale)
            end
        end
    end

--    -- 6位字符串颜色转成cocos color
--    local function stringToColorFont(text)
--        local resultColor, resultFont = cc.c3b(0xFF, 0xFF, 0xFF), nil
--        if string.len(text) >= 6 then
--            resultColor.r = tonumber(string.sub(text, 1, 2), 16)
--            resultColor.g = tonumber(string.sub(text, 3, 4), 16)
--            resultColor.b = tonumber(string.sub(text, 5, 6), 16)
--            -- 获取font属性
--            local font = string.sub(text, 7, string.len(text))
--            if font and string.len(font)>0 then
--                resultFont = string.gsub(font, " *, *", "")
--                resultFont = string.trim(resultFont)
--            end
--        end
--        return resultColor, resultFont
--    end
--    -- cocos color转成6位字符串颜色
--    local function colorToString(color)
--        return string.format("%02x%02x%02x", color.r, color.g, color.b)
--    end
--
--    -- 解析字符串, 返回字符串或图片列表 和 去掉标签后的总字符串
--    local function parseString(text, defaultColor)
--        -- 定义颜色查找表达式和图片名表达式
--        local colorPattern, imagePattern = "{%x+ ?,? ?[%w-%.]*}", "{[%w_]+%.[jpngJPNG]+}"
--        --[[ 以颜色值来划分字符串 --]]
--        local textList, colorList = splitStrBySep(text, colorPattern)
--        -- 判断是否以颜色开头
--        local startPos, endPos = string.find(text, colorPattern)
--        if startPos == 1 then
--            table.insert(colorList, 1, string.sub(text, startPos, endPos))
--        else
--            table.insert(colorList, 1, "{" .. defaultColor .. "}")
--        end
--        -- 格式化输出结构
--        local textLastList = {}
--        for i, v in ipairs(textList) do
--            table.insert(textLastList, {text = v, color = string.sub(colorList[i], 2, #colorList[i]-1)})
--        end
--
--        --[[ 每个颜色划分后text中，以\n再次划分字符串 --]]
--        local textLineList = {}
--        for i, v in ipairs(textLastList) do
--            local textList, imageList = splitStrBySep(v.text, "\n+")
--            -- 判断是否以图片开头
--            local startPos, endPos = string.find(v.text, "\n+")
--            for i, text in ipairs(textList) do
--                local newText
--                if startPos == 1 and i == 1 then
--                    newText = string.sub(v.text, startPos, endPos) .. text .. (imageList[i] or "")
--                else
--                    newText = text .. (imageList[i] or "")
--                end
--                table.insert(textLineList, {text=newText, color=v.color})
--            end
--        end
--
--        --[[ 每个颜色划分后text中，以Image再次划分字符串 --]]
--        local textImageList = {}
--        for i, v in ipairs(textLineList) do
--            --[[ 以图片名来划分字符串，存入table textList中 --]]
--            local textList, imageList = splitStrBySep(v.text, imagePattern)
--            -- 判断是否以图片开头
--            local startPos, endPos = string.find(v.text, imagePattern)
--            if startPos == 1 then
--                table.insert(textImageList, {image=string.sub(v.text, startPos+1, endPos-1)})
--            end
--            for i,text in ipairs(textList) do
--                table.insert(textImageList, {text=text, color=v.color})
--                if imageList[i] then
--                    local imageName = string.sub(imageList[i], 2, string.len(imageList[i])-1)
--                    table.insert(textImageList, {image=imageName})
--                end
--            end
--        end
--        -- 拼凑祼字符串，带\n
--        local fullText = ""
--        for i, v in ipairs(textImageList) do
--            if v.text then
--                fullText = fullText .. v.text
--            end
--        end
--        return textImageList, fullText
--    end
--
--    -- 创建RichText, 参数为table列表
--    local function createCustomRichText(params)
--        local richText = ccui.RichText:create()
--        richText:setCascadeOpacityEnabled(true)
--        -- 解析字符串
--        local richStageList, nudeText = parseString(params.text, colorToString(params.color))
--        for i, v in ipairs(richStageList) do
--            -- 创建具体控件内容
--            if v.text and v.color then
--                local color, font = stringToColorFont(v.color)
--                local richLabel = ccui.RichElementText:create(i, color, 255, v.text, font or params.font, params.size)
--                richText:pushBackElement(richLabel)
--            elseif v.image then
--                local richImage = ccui.RichElementImage:create(i, ColorList.ccWhite, 255, v.image)
--                if richImage then
--                    richText:pushBackElement(richImage)
--                end
--            end
--        end
--        -- 设置控件大小
--        if params.dimensions.width > 0 then
--            richText:setContentSize(params.dimensions)
--            richText:ignoreContentAdaptWithSize(false)
--        end
--        -- 设置控件布局方式
--        if params.align and params.vAlign then
--            richText:setAlignment(params.align, params.vAlign)
--        end
--        -- 设置描边显示
--        if params.needOutLine then
--            richText:setLabelOutline(params.outlineColor or ColorList.ccOutline, params.outlineSize or 2)
--        end
--        -- 设置阴影显示
--        if params.needShadow then
--            richText:enableShadow(params.shadowColor or ColorList.ccShadow, params.shadowOffset or cc.size(1.5, -1.5), 0)
--        end
--
--        -- 保存除去标签后的字符串
--        richText.nudeText = nudeText
--        return richText
--    end
--
--    local function newRichLabel()
--        -- setColor或setString会导致RichText重建，使用Node来保证使用者保存的变量是有效的
--        local labelNode = cc.Node:create()
--        labelNode:setCascadeOpacityEnabled(true)
--        local labelColor = params.color or cc.c3b(0xFF, 0xFF, 0xFF)
--        local createParams = {text=text, font=font, size=size, dimensions=dimensions, color=labelColor,
--            align=textAlign, vAlign=textValign,
--            needShadow = params.needShadow, shadowColor = params.shadowColor, shadowOffset = params.shadowOffset,
--            needOutLine = params.needOutLine, outlineColor=params.outlineColor, outlineSize=params.outlineSize}
--        local richLabel = createCustomRichText(createParams)
--        --richLabel:formatText()
--        labelNode:addChild(richLabel)
--        labelNode.richNode = richLabel
--        -- 标识为RichText
--        labelNode.isRichText = true
--        -- 保存创建参数
--        labelNode.params = createParams
--        return labelNode
--    end
--
--    local label
--    local extension = font:match("%.([^%.]+)$")
--    if not extension then
--        if type(text) == "string" and text:match("{.+}") then
--            label = newRichLabel()
--        else
--            label = cc.Label:createWithSystemFont(text, font, size, dimensions, textAlign, textValign)
--        end
--    else
--        extension = string.lower(extension)
--        dump(extension)
--        dump("哦次奥")
--        if extension == "ttf"  then
--            if type(text) == "string" and text:match("{.+}") then
--                label = newRichLabel()
--            else
--                label = cc.Label:createWithTTF(text, font, size, dimensions, textAlign, textValign)
--            end
--        elseif extension == "fnt" then
--            label = cc.Label:createWithBMFont(font, text, textAlign, dimensions)
--        elseif extension == "plist" then
--            label = cc.Label:createWithCharMap(font)
--            label:setString(text)
--        else
--            label = cc.LabelAtlas:create(tostring(text), font, size.width, size.height, params.startChar)
--        end
--    end

    if params.x and params.y then
        label:setPosition(params.x, params.y)
    end
    if params.anchorPoint then
        label:setAnchorPoint(cc.p(params.anchorPoint))
    end
    if not params.noAutoFormat and type(label) == "table" and type(label.setString) == "function" and type(FormatLargeNumbersWithDots) == "function" then
        local _origSetString = label.setString
        label.setString = function(selfNode, newStr, ...)
            if newStr ~= nil then
                newStr = FormatLargeNumbersWithDots(tostring(newStr))
            end
            return _origSetString(selfNode, newStr, ...)
        end
    end

--    if label.isRichText then
--        -- 添加重置方法，color,text,dimension变化都会引起label重建
--        function label.recreateRichText(target)
--            target:removeAllChildren()
--            target.richNode = createCustomRichText(target.params)
--            if target.anchorPos then
--                -- 重设anchor point
--                target.richNode:setAnchorPoint(target.anchorPos)
--            end
--            target:addChild(target.richNode)
--        end
--
--        -- 重载setColor方法，RichText需要重建，因为它没有setColor方法(囧...)
--        function label.setColor(target, color)
--            target.params.color = color
--            target:recreateRichText()
--        end
--
--        -- 重载setString方法，RichText需要重建，因为text变化可能会导致内部结构变化
--        function label.setString(target, text)
--            target.params.text = text
--            target:recreateRichText()
--        end
--
--        -- RichText返回的字符串为去掉标签之后的内容
--        function label.getString(target)
--            return target.richNode.nudeText
--        end
--
--        -- 重截设置Dimensions方法
--        function label.setDimensions(target, size)
--            target.params.dimensions = size
--            target:recreateRichText()
--            --target.richNode:formatText()
--        end
--
--        -- 设置单行显示的最大宽度
--        function label.setMaxLineWidth(target, maxWidth)
--            target.params.dimensions = cc.size(maxWidth, 0)
--            target:recreateRichText()
--        end
--
--        -- 重置获取ContentSize方法
--        function label.getContentSize(target)
--            target.richNode:formatText()
--            return target.richNode:getContentSize()
--        end
--
--    	-- 重置获取Dimensions方法
--    	function label.getDimensions(target)
--            target.richNode:formatText()
--            return target.richNode:getContentSize()
--        end
--
--        -- 重载设置anchor方法
--        function label.setAnchorPoint(target, pos)
--            target.richNode:setAnchorPoint(pos)
--            target.anchorPos = pos
--        end
--    end
--
--    -- 设置label颜色，RichText创建时设置
--    if params.color and not label.isRichText then
--        label:setColor(params.color)
--    end
--    -- 设置否显示描边，RichText创建时设置
--    if params.needOutLine and not label.isRichText then
--        label:enableOutline(params.outlineColor or ColorList.ccOutline, params.outlineSize or 2)
--    end
--
--    if params.needShadow and not label.isRichText then
--        label:enableShadow(params.shadowColor or ColorList.ccShadow, params.shadowOffset or cc.size(1.5, -1.5), 0)
--    end
--
--    -- RichText 或 label都可setPosition
--    if params.x and params.y then
--        label:setPosition(params.x, params.y)
--    end
--
--    -- RichText需要在node内设置anchor point
--    function label:align(anchor, x, y)
--        if self.isRichText and self.isRichText == true then
--            self.richNode:setAnchorPoint(display.ANCHOR_POINTS[anchor])
--            self.anchorPos = pos
--        else
--            self:setAnchorPoint(display.ANCHOR_POINTS[anchor])
--        end
--        if x and y then self:setPosition(x, y) end
--        return self
--    end

    -- 设置数字变化效果
    --[[
    -- 参数
        fromNumber: 初始需要的数字
        toNumber: 最终需要显示的数字
        formatStr: label上需要显示内容的格式字符串，如: "血量: %d", “战力: %d”, "%d" 等，默认为："%d"
    ]]
    function label:numberChangeEffect(fromNumber, toNumber, formatStr)
        ui.setLabelNumberChangeEffect(self, fromNumber, toNumber, formatStr)
    end

    --保存下label的参数
    label.mParams = params

    return label
end

--- 设置Label的数字变化的效果
--[[
-- 参数
    label: 需要设置效果的Label
    fromNumber: 初始需要的数字
    toNumber: 最终需要显示的数字
    formatStr: label上需要显示内容的格式字符串，如: "血量: %d", “战力: %d”, "%d" 等，默认为："%d"
 ]]
function ui.setLabelNumberChangeEffect(label, fromNumber, toNumber, formatStr)
    if not label then
        return
    end
    formatStr = formatStr or "%d"

    -- 设置变化效果 (capped to <=10 redraw steps so Web PIXI.Text never stutters during upgrades)
    local diff = math.abs((tonumber(toNumber) or 0) - (tonumber(fromNumber) or 0))
    if diff == 0 then
        label:setString(string.format(formatStr, toNumber))
        return
    end
    local changeCount = math.min(diff, 10)
    local changeDelaytime = 0.045
    local changeIndex = 1
    label:stopAllActions()
    label:runAction(cc.Repeat:create(cc.Sequence:create({
        cc.CallFunc:create(function()
            local tempNumber = (changeIndex == changeCount) and toNumber or (fromNumber + math.ceil((toNumber - fromNumber) * changeIndex / changeCount))
            label:setString(string.format(formatStr, tempNumber))
            changeIndex = changeIndex + 1
        end),

        cc.DelayTime:create(changeDelaytime),
    }), changeCount))
end

--- 创建带背景的文字显示, label的parent为背景图(背景图和文字的位置关系在X方向上可以通过参数任意调整)
--[[
-- 参数params中的各个字段
    {
        bgFilename = nil,   -- 背景图片的文件名
        labelStr = nil,     -- 需要显示的字符串
        fontSize = nil,     -- 字体大小(可选参数), 默认为24
        fontName = nil,     -- 显示文字的字体(可选参数), 默认为_FONT_DEFAULT
        labelWidth = nil,   --  显示label的宽度(可选参数)，默认为背景图的宽度
        labelHeight = nil,  -- 显示Label的高度（可选参数），默认为背景的宽度
        color = nil,        --  label显示的颜色(可选参数)， 默认为 display.COLOR_WHITE
        alignType = nil,    --  label X 方向与背景图的对齐方式(可选参数)，默认为左对齐(ui.TEXT_ALIGN_LEFT)
        offset = nil,       --  label X坐标相对图片的偏移量(可选参数), 默认为0
        offsetRate = nil,   --  如果offset为nil，那么偏移为bgWidth * offsetRate，(可选参数)

        valignType = nil,    --  label Y 方向与背景图的对齐方式(可选参数)，默认为中间对齐(ui.TEXT_VALIGN_CENTER)
        offsetY = nil,       --  label Y坐标相对图片的偏移量(可选参数), 默认为0
        offsetRateY = nil,   --  如果offsetY为nil，那么偏移为bgHeight * offsetRateY，(可选参数)

        needShadow  = false, -- 是否需要阴影，可选设置，默认为 false
        shadowColor = nil,  -- 阴影的颜色，可选设置，默认为 ColorList.ccShadow，如果 needShadow 为 true，该参数无效
        shadowOffset = nil, -- 阴影的偏移，可选设置，默认为 cc.size(1.5, -1.5)，如果 needShadow 不为 true，该参数无效
        needOutLine = nil, -- 是否需要描边，可选设置，默认为false
        outlineColor = nil, -- 文字描边的颜色，可选设置，默认为 ColorList.ccOutline，如果 needOutLine 不为 true，该参数无效
        outlineSize = 1,    -- 文字描边的大小，可选设置，默认为 1，如果 needOutLine 不为 true，该参数无效
    }
-- 返回值
    第一个返回值：背景sprite
    第二个返回值：label
 ]]
function ui.createLabelWithBg(params)
    if (not params or not params.bgFilename) then
        print("ui.createLabelOnBgSprite params or bgFilename is nil, so return")
        return
    end
    local bgSize = ui.getImageSize(params.bgFilename)
    local bgSprite = ui.newSprite(params.bgFilename)
    bgSprite:setCascadeOpacityEnabled(true)
    local fontSize = params.fontSize or 24

    local labeSize = cc.size(params.labelWidth or bgSize.width > 150 and bgSize.width or 150,
                            params.labelHeight or bgSize.height > 40 and bgSize.height or 40)
    local alignType, valignType = ui.TEXT_ALIGN_LEFT, ui.TEXT_VALIGN_CENTER
    local labelPosX, labelPosY = labeSize.width / 2, bgSize.height / 2
    if params.alignType then
        if params.alignType == ui.TEXT_ALIGN_CENTER then
            alignType = ui.TEXT_ALIGN_CENTER
            labelPosX = bgSize.width / 2
        elseif params.alignType == ui.TEXT_ALIGN_RIGHT then
            alignType = ui.TEXT_ALIGN_RIGHT
            labelPosX = bgSize.width - labeSize.width / 2
        end
    end
    if params.valignType then
        if params.valignType == ui.TEXT_VALIGN_TOP then
            valignType = ui.TEXT_VALIGN_TOP
            labelPosY = bgSize.height - fontSize / 2
        elseif params.valignType == ui.TEXT_VALIGN_BOTTOM then
            valignType = ui.TEXT_VALIGN_BOTTOM
            labelPosY = fontSize / 2
        end
    end

    local tempOffsetX = params.offset or params.offsetRate and params.offsetRate * bgSize.width or 0
    local tempOffsetY = params.offsetY or params.offsetRateY and params.offsetRateY * bgSize.height or 0

    local tempLabel = ui.newLabel({
        text = params.labelStr,
        font = params.fontName or _FONT_BUTTON,
        size = params.fontSize or 24,
        color = params.color or ColorList.ccWhite,
        needShadow  = params.needShadow,
        shadowColor = params.shadowColor,
        shadowOffset = params.shadowOffset,
        needOutLine = params.needOutLine,
        outlineColor = params.outlineColor,
        outlineSize = params.outlineSize,
        align = alignType,
        valign = valignType,
        x = labelPosX + tempOffsetX,
        y = labelPosY + tempOffsetY,
        dimensions = labeSize,
    })
    bgSprite:addChild(tempLabel)
    bgSprite:setCascadeOpacityEnabled(true)


    function bgSprite:setString(str)
        tempLabel:setString(str)
    end

    return bgSprite, tempLabel
end

--- 创建弹泡泡组合显示
--[[
-- 参数 params 的每项为：
    {
        imgName = "",       -- 泡泡的图片名
        needFlash = false,  -- 是否需要动画
        position = cc.p(x, y),  -- 相对于parent的位置
    }

-- 返回的Sprite对象提供的成员函数
    runFlash : 执行动画效果（就是上下跳动的效果）
    stopFlash : 停止动画效果

-- 返回值
    第一个返回值：显示泡泡的sprite
 ]]
function ui.createBubble(params)
    local tempSprite = ui.newSprite(params and params.imgName or "c_31.png")
    if params and params.position then
        tempSprite:setPosition(params.position)
    end

    -- 执行上下跳动的动画效果
    tempSprite.runFlash = function(self)
        self.needFlash = true

        local array = {
            cc.MoveBy:create(0.2, cc.p(0, 10)),
            cc.MoveBy:create(0.3, cc.p(0, -10)),
            cc.DelayTime:create(2),
            cc.CallFunc:create(function()
                if not self.needFlash then
                    self:stopAllActions()
                end
            end)
        }
        self:runAction(cc.RepeatForever:create(cc.Sequence:create(array)))
    end

    -- 停止上下跳动的效果
    tempSprite.stopFlash = function(self)
        self.needFlash = false
    end

    if not params or params.needFlash ~= false then
        tempSprite:runFlash()
    end
    return tempSprite
end

--- 创建“new”标识
--[[
-- 参数
    params中各项为：
        parent = nil, -- 如果为nil，则需要调用设置其parent
        scale = nil, -- 缩放参数，默认为1
        pos = nil, -- 位置cc.p(x, y),如果为nil，则需要调用者设置

-- 返回值
    返回显示new标识的Sprite对象
 ]]
function ui.createNewSprite(params)
    local scale = params and params.scale or 1
    local tempSprite = cc.Sprite:create("sy_58.png")
    tempSprite:setScale(scale)
    if params and params.pos then
        tempSprite:setPosition(params.pos)
    end
    if params and params.parent then
        params.parent:addChild(tempSprite)
    end

    local array = {
        cc.Spawn:create({
            cc.ScaleTo:create(0.5, scale * 0.9),
            cc.FadeTo:create(0.5, 160)
        }),
        cc.CallFunc:create(function()
            tempSprite:setTexture("sy_57.png")
        end),
        cc.Spawn:create({
            cc.ScaleTo:create(0.2, scale * 0.85),
            cc.FadeTo:create(0.2, 120)
        }),
        cc.DelayTime:create(0.1),
        cc.Spawn:create({
            cc.ScaleTo:create(0.2, scale * 0.9),
            cc.FadeTo:create(0.2, 160)
        }),
        cc.CallFunc:create(function()
            tempSprite:setTexture("sy_58.png")
        end),
        cc.Spawn:create({
            cc.ScaleTo:create(0.5, scale),
            cc.FadeTo:create(0.5, 255)
        }),
        cc.DelayTime:create(0.2),
    }
    tempSprite:runAction(cc.RepeatForever:create(cc.Sequence:create(array)))

    return tempSprite
end

--- 创建闪烁动画图片
--[[
-- 参数
    params中各项为：
        parent = nil, -- 如果为nil，则需要调用设置其parent
        scale = nil, -- 缩放参数，默认为1
        pos = nil, -- 位置cc.p(x, y),如果为nil，则需要调用者设置
        zorder = nil

-- 返回值
    返回显示new标识的Sprite对象
 ]]
function ui.createGlitterSprite(params)
    params = params or {}
    local tempSprite = cc.Sprite:create(params.filename or "c_152.png")
    tempSprite:setPosition(params.position or cc.p(0, 0))

    params.zorder = params.zorder or 0
    if params.parent then
        params.parent:addChild(tempSprite,params.zorder)
    end

    tempSprite:setOpacity(100)
    -- 执行动画
    local array = {
        cc.Spawn:create({
            cc.ScaleTo:create(1, 1.2),
            cc.FadeTo:create(1, 255)
        }),
        cc.Spawn:create({
            cc.ScaleTo:create(1, 1),
            cc.FadeTo:create(1, 100)
        }),
    }
    tempSprite:runAction(cc.RepeatForever:create(cc.Sequence:create(array)))
end

--[[
-- 飘窗提示，支持带背景的文字提示，也可以不要背景只提示文字. 提示的内容可以是图片文件名，也可以是字符串内容
-- 参数params中各个字段
    {
        parent = nil,       -- 飘窗的parent(默认为当前scene)
        image = nil,        -- 飘窗的图片
        scale = nil,        -- 缩放比例
        text = nil,         -- 显示的文字
        textColor = nil,    -- 显示文字的颜色(默认为白色)
        textSize = nil,     -- 显示文字的大小(默认为24)
        fontName = nil, -- 显示文字的字体(可选参数), 默认为_FONT_DEFAULT
        beginPos = nil,     -- 飘窗的开始位置(默认为屏幕的中央)
        delayTime = nil,    -- 飘窗开始的延迟时间(默认为 0)
        duration = nil,     -- 飘窗的持续时间(默认为1秒)

        needShadow  = true, -- 是否需要阴影，可选设置，默认为 true
        shadowColor = nil,  -- 阴影的颜色，可选设置，默认为 ColorList.ccShadow，如果 needShadow 为 true，该参数无效
        shadowOffset = nil, -- 阴影的偏移，可选设置，默认为 cc.size(1.5, -1.5)，如果 needShadow 不为 true，该参数无效
        needOutLine = nil,  -- 是否需要描边，可选设置，默认为false
        outlineColor = nil, -- 文字描边的颜色，可选设置，默认为 ColorList.ccOutline，如果 needOutLine 不为 true，该参数无效
        outlineSize = 1,    -- 文字描边的大小，可选设置，默认为 1，如果 needOutLine 不为 true，该参数无效
        callback = nil,     -- 提示完成后的回调操作
    }
]]
function ui.showFlashView(params)
    if not params then
        params = NULL
    elseif type(params) == "string" then
        params = {text= params}
    end

    local parent = params.parent or display.getRunningScene()
    local beginPos = params.beginPos or cc.p(display.cx, display.cy)

    -- 如果params.image传入空字符串表示不需要背景图
    local actionControl = nil
    if params.image and params.image == "" then
        actionControl = ui.newLabel({
            text = params.text,
            font = params.fontName,
            size = (params.textSize or 24) * Adapter.MinScale,
            color = params.textColor or cc.c3b(255, 255, 255),
            outlineColor = params.outlineColor,
            needOutLine = true,
        })
        actionControl:setPosition(beginPos)
        parent:addChild(actionControl, 256)
    else
        local tempImage = params.image or "c_129.png"
        local tempSprite, tempLabel = ui.createLabelWithBg({
            bgFilename = tempImage,   -- 背景图片的文件名
            labelStr = params.text,     -- 需要显示的字符串
            fontSize = params.textSize or 24,     -- 字体大小(可选参数), 默认为24
            fontName = params.fontName or _FONT_DEFAULT,     -- 显示文字的字体(可选参数), 默认为_FONT_DEFAULT
            labelWidth = CONFIG_SCREEN_WIDTH,   --  显示label的宽度(可选参数)，默认为背景图的宽度
            color = params.textColor or cc.c3b(255, 255, 255),        --  label显示的颜色(可选参数)， 默认为 display.COLOR_WHITE
            alignType = ui.TEXT_ALIGN_CENTER,    --  label X 方向与背景图的对齐方式(可选参数)，默认为左对齐(ui.TEXT_ALIGN_LEFT)

            needShadow  = params.needShadow ~= false,
            shadowColor = params.shadowColor,
            shadowOffset = params.shadowOffset,
            needOutLine = params.needOutLine,
            outlineColor = params.outlineColor,
            outlineSize = params.outlineSize,
        })
        tempSprite:setPosition(beginPos)
        tempSprite:setScale(params.scale or Adapter.MinScale)
        parent:addChild(tempSprite, 256)

        actionControl = tempSprite
    end

    -- 执行动画
    actionControl:setVisible(false)
    local array = {}
    if params.delayTime then
        table.insert(array, cc.DelayTime:create(params.delayTime))
    end
    table.insert(array, cc.CallFunc:create(function() actionControl:setVisible(true) end))
    table.insert(array, cc.ScaleTo:create(0.1, (params.scale or Adapter.MinScale) + 0.5))
    table.insert(array, cc.ScaleTo:create(0.1, params.scale or Adapter.MinScale))
    table.insert(array, cc.MoveBy:create(params.duration or 1.3, cc.p(0, 50)))
    table.insert(array, cc.CallFunc:create(function()
        actionControl:removeFromParent()
        if params.callback then
            params.callback()
        end
    end))

    actionControl:runAction(cc.Sequence:create(array))
end

-- 创建一个新场景，并返回 Scene 场景对象, 指定场景名称方便调试。
--[[
-- 参数
    name：场景名称
-- 返回值
    Scene 场景对象
]]
function ui.newScene(name)
    local scene = cc.Scene:create()
    scene.name = name or "<unknown-scene>"
    release_print("scene ", scene.name, " create")

    local noneMarqueeMsgScene = {
        ["BootLoadingScene"] = true,
        ["CheckUpdateScene"] = true,
        ["StartGameScene"] = true,
        ["RoleCreateScene"] = true,
        ["GameBootScene"] = true,
        ["GameLoginScene"] = true,
    }
    -- 特殊页面背景音乐配置表
    local specialSceneMusic = {
        -- 挑战相关
--        ["GrabTreasureScene"] = "music_challenge.mp3",
--        ["GrabListScene"] = "music_challenge.mp3",
--        ["ArenaHomeScene"] = "music_challenge.mp3",
--        ["GGZJHomeScene"] = "music_challenge.mp3",
--        ["WrestleRaceScene"] = "music_challenge.mp3",
--        ["XzyyMainScene"] = "music_challenge.mp3",
--        ["XzyyStoreScene"] = "music_challenge.mp3",

        -- 修炼相关
--        ["LightenStarScene"] = "cg_music_AB.mp3",
--        ["ShrineScene"] = "cg_music_AB.mp3",
--        ["GoddessKissScene"] = "cg_music_AB.mp3",
--        ["TerritoryMapScene"] = "cg_music_AB.mp3",
--        ["TerritoryScene"] = "cg_music_AB.mp3",
--        ["TimedTreasure"] = "cg_music_AB.mp3",
        ["HomeScene"] = "music_uimain.mp3",

        -- 登陆页面
        ["BootLoadingScene"] = "music_login.mp3",
        ["CheckUpdateScene"] = "music_login.mp3",
        ["StartGameScene"] = "music_login.mp3",
        ["RoleCreateScene"] = "music_login.mp3",
        ["GameBootScene"] = "music_login.mp3",
        ["GameLoginScene"] = "music_login.mp3",
    }

    local function onNodeEvent(event)
        if "enter" == event then
            release_print("scene ", scene.__cname, " enter")
            if scene.onEnter then
                scene:onEnter()
            end
        elseif "enterTransitionFinish" == event then
            release_print("scene ", scene.__cname, " enterTransitionFinish")
            if scene.onEnterTransitionFinish then
                scene:onEnterTransitionFinish()
            end
            if scene.__cname == "BattleScene" then -- 因为战斗页面会预加载资源，所以需要在预加载资源之前清空引用计数为0的资源，其他页面是定时释放。
                if _G.__INU_NATIVE_CPP__ then
                    pcall(function()
                        local sfc = cc.SpriteFrameCache and cc.SpriteFrameCache.getInstance and cc.SpriteFrameCache:getInstance()
                        if sfc and sfc.removeUnusedSpriteFrames then sfc:removeUnusedSpriteFrames() end
                        local tc = cc.Director:getInstance():getTextureCache()
                        if tc and tc.removeUnusedTextures then tc:removeUnusedTextures() end
                    end)
                else
                    cc.Director:getInstance():purgeCachedData()
                end
            end
            local tempMusic = getCurrGameMusicName()
            local tempStr = specialSceneMusic[scene.__cname]
            if tempStr then
                if tempStr ~= tempMusic then
                    playGameBackgroundMusic(tempStr)
                end
            elseif scene.__cname ~= "BattleScene" then
                if tempMusic ~= "music_practice.mp3" then
                    playGameBackgroundMusic("music_practice.mp3")
                end
            end
        elseif "exit" == event then
            release_print("scene ", scene.__cname, " exit")
            if scene.onExit then
                scene:onExit()
            end
        elseif "exitTransitionStart" == event and (scene.onExitTransitionStart) then
            release_print("scene ", scene.__cname, " exitTransitionStart")
            scene:onExitTransitionStart()
        end
    end
    scene:registerScriptHandler(onNodeEvent)

    if not scene.marqueeMessageLayer and not noneMarqueeMsgScene[name] then
        scene.marqueeMessageLayer = require("Common.MarqueeMessageLayer").new()
        scene.marqueeMessageLayer:setPosition(cc.p(display.cx, 530 * Adapter.AutoScaleY))
        scene:addChild(scene.marqueeMessageLayer, 256)
    end

    return scene
end

-- 创建一个新场景，并返回 Scene 场景对象。
--[[--
-- 参数
    name：场景名称
-- 返回值
    Scene 场景对象
]]
function ui.newPhysicsScene(name)
    local scene = cc.Scene:createWithPhysics()
    -- scene:setNodeEventEnabled(true)
    -- scene:setAutoCleanupEnabled()
    scene.name = name or "<unknown-scene>"
    return scene
end


-- 创建一个文字输入框，并返回 EditBox 对象。
--[[
-- 说明：请使用getText/setText函数获取/修改编辑框的文字，或者通过 editNode.editBox 来访问editbox的全部接口
-- 参数 params 中各项为：
    {
        image   : 背景图片，必须提供
        size        : 按钮大小，必须提供

        maxLength   : 最大字符长度，可选参数，默认不设立
        multiLines  : 是否允许多行, 可选参数, 默认为false
        anchor      : 锚点位置，可选设置
        position    : 按钮位置, 可选设置，默认为(0，0)点
        fontName    : 字体名，可选设置，默认为 _FONT_DEFAULT
        fontSize    : 字体大小，可选设置
        fontColor   : 字体颜色，可选设置
        placeHolder : 提示文字，可选设置
        placeColor  : 提示文字的颜色，可选设置
    }
]]
function ui.newEditBox(params)
    local imageNormal = params.image
    local isMultiLines = params.multiLines or false
    local imagePressed = params.imagePressed
    local imageDisabled = params.imageDisabled
    local labelAlignment = params.labelAlignment or ui.TEXT_ALIGN_LEFT

    if type(imageNormal) == "string" then
        imageNormal = cc.Scale9Sprite:create(imageNormal)
    end
    if type(imagePressed) == "string" then
        imagePressed = cc.Scale9Sprite:create(imagePressed)
    end
    if type(imageDisabled) == "string" then
        imageDisabled = cc.Scale9Sprite:create(imageDisabled)
    end

    -- local editbox = cc.EditBox:create(params.size, isMultiLines, imageNormal, imagePressed, imageDisabled, labelAlignment)
    local editbox = ccui.EditBox:create(params.size, imageNormal, imagePressed, imageDisabled)

    if editbox then
        -- 设置默认回调函数
        params.listener = params.listener or function(event, editbox) end
        editbox:registerScriptEditBoxHandler(params.listener)
        if params.x and params.y then
            editbox:setPosition(params.x, params.y)
        end

        local fontSize = params.fontSize or 24 -- * Adapter.MinScale
        local validName = params.fontName or _FONT_DEFAULT
        editbox:setFont(validName, fontSize)
        editbox:setPlaceholderFont(validName, fontSize)

        if params.fontColor then
            editbox:setFontColor(params.fontColor)
        end
    end

    --保存下背景图
    editbox.imageNormal = imageNormal

    function editbox:align( anchor,x,y )
        self:setAnchorPoint(display.ANCHOR_POINTS[anchor])
        if x and y then self:setPosition(x, y) end
        return self
    end

    return editbox
end

local function formatExactCountValue(val)
    local n = tonumber(val) or 0
    if n ~= n then n = 0 end
    if n < 0 then n = 0 end
    return string.format("%.0f", math.floor(n))
end

--[[
-- Direct-input numeric EditBox for all quantity selectors (-10/-1/[N]/+1/+10).
-- Exposes :setValue(v), :getValue(), and :setString(v) so callers can swap out
-- static count labels with minimal changes while supporting direct typing.
--]]
function ui.newCountEditBox(params)
    params = params or {}
    local image = params.image or "sc_3.png"
    local size = params.size
    if not size then
        local imgSize = ui.getImageSize and ui.getImageSize(image) or nil
        if imgSize and imgSize.width and imgSize.width > 0 and imgSize.height and imgSize.height > 0 then
            size = cc.size(imgSize.width, imgSize.height)
        else
            size = cc.size(110, 45)
        end
    end

    local function resolveBound(bound, fallback)
        if type(bound) == "function" then
            local ok, v = pcall(bound)
            if ok and v ~= nil then return tonumber(v) end
            return fallback
        end
        if bound ~= nil then return tonumber(bound) end
        return fallback
    end

    local curValue = math.floor(tonumber(params.value) or resolveBound(params.minValue, 1) or 1)
    local isInternalSync = false
    local editbox

    local function applyInputText(rawText, isFinal)
        if isInternalSync or not editbox then return end
        local digits = string.gsub(tostring(rawText or ""), "%D", "")
        local minVal = resolveBound(params.minValue, 1) or 0
        local maxVal = resolveBound(params.maxValue, nil)
        if maxVal ~= nil and maxVal < minVal then
            maxVal = minVal
        end

        if digits == "" then
            if isFinal then
                local clamped = curValue
                if clamped < minVal then clamped = minVal end
                if maxVal ~= nil and clamped > maxVal then clamped = maxVal end
                if params.onChange then
                    local ret = params.onChange(clamped, true)
                    if type(ret) == "number" then
                        clamped = math.floor(ret)
                    end
                end
                curValue = clamped
                isInternalSync = true
                editbox:setText(formatExactCountValue(curValue))
                isInternalSync = false
            end
            return
        end

        local parsed = tonumber(digits)
        local num = (parsed and parsed == parsed) and math.floor(parsed) or minVal
        if num < minVal then num = minVal end
        if maxVal ~= nil and num > maxVal then num = maxVal end

        local actual = num
        if params.onChange then
            local ret = params.onChange(num, isFinal)
            if ret == false then
                actual = curValue
            elseif type(ret) == "number" then
                actual = math.floor(ret)
            end
        end
        curValue = actual

        if isFinal or actual ~= parsed then
            isInternalSync = true
            editbox:setText(formatExactCountValue(curValue))
            isInternalSync = false
        end
    end

    editbox = ui.newEditBox({
        image = image,
        size = size,
        x = params.x,
        y = params.y,
        fontName = params.fontName or _FONT_PANGWA,
        fontSize = params.fontSize or 26,
        fontColor = params.fontColor or ColorList.ccWhite,
        listener = function(event, sender)
            if event == "changed" then
                applyInputText(sender:getText(), false)
            elseif event == "ended" or event == "return" then
                applyInputText(sender:getText(), true)
            end
        end,
    })

    if editbox.setInputMode then
        pcall(editbox.setInputMode, editbox, cc.EDITBOX_INPUT_MODE_NUMERIC or 2)
    end
    if editbox.setReturnType and cc.KEYBOARD_RETURNTYPE_DONE then
        pcall(editbox.setReturnType, editbox, cc.KEYBOARD_RETURNTYPE_DONE)
    end
    if editbox.setMaxLength then
        pcall(editbox.setMaxLength, editbox, params.maxLength or 15)
    end
    if editbox.setTextHorizontalAlignment then
        pcall(editbox.setTextHorizontalAlignment, editbox, cc.TEXT_ALIGNMENT_CENTER or 1)
    end
    isInternalSync = true
    editbox:setText(formatExactCountValue(curValue))
    isInternalSync = false

    function editbox:setValue(v)
        local num = math.floor(tonumber(v) or 0)
        curValue = num
        isInternalSync = true
        self:setText(formatExactCountValue(curValue))
        isInternalSync = false
        return self
    end

    function editbox:getValue()
        return curValue
    end

    function editbox:setString(v)
        return self:setValue(v)
    end

    return editbox
end



--[[
--
-- @param params = {
-- image= "",
-- size= cc.size(),
-- }
--
-- @return ccui.ImageView
--]]
function ui.newImageView(params)
    local typename = type(params)
    if typename == "nil" then
        params = NULL
    elseif typename == "string" then
        params = {image= params}
    end

    local widget = ccui.ImageView:create()

    if params.image then
        widget:loadTexture(params.image)
    end

    if params.size then
        item.widget:setScale9Enabled(true)
        item.widget:setContentSize(params.size)
    end

    function widget:align(anchor, x, y)
        self:setAnchorPoint(display.ANCHOR_POINTS[anchor])
        if x and y then self:setPosition(x, y) end
        return self
    end

    return widget
end


--[[
-- @param params = {
-- image= "",
-- direction= "right"/"left",
-- percent= 100,
-- }
--]]
function ui.newLoadingBar(params)
    local typename = type(params)
    if typename == "nil" then
        params = NULL
    elseif typename == "string" then
        params = {image= params, percent= 100}
    end

    local loadingbar = ccui.LoadingBar:create(params.image, params.percent)
    loadingbar:setDirection(params.direction == "right" and ccui.LoadingBarDirection.RIGHT or ccui.LoadingBarDirection.LEFT)

    function loadingbar:align(anchor, x, y)
        self:setAnchorPoint(display.ANCHOR_POINTS[anchor])
        if x and y then self:setPosition(x, y) end
        return self
    end

    return loadingbar
end


--[[
-- @param params = {
-- normalImage, selectedImage, disabledImage,
-- crossNormal, crossDisabled,
-- tapHandler= function(sender, event),
-- }
--]]
function ui.newCheckBox(params)
    if not params then params = NULL end
    local checkbox = ccui.CheckBox:create()

    checkbox:loadTextures(
        params.normalImage,
        params.selectedImage,
        params.crossNormal,
        params.disabledImage,
        params.crossDisabled
    )

    checkbox:addEventListener(function(sender, event)
        if event == ccui.CheckBoxEventType.selected then
            event = "selected"
        elseif event == ccui.CheckBoxEventType.unselected then
            event = "unselected"
        end
        params.tapHandler(sender, event)
    end)

    function checkbox:align(anchor, x, y)
        self:setAnchorPoint(display.ANCHOR_POINTS[anchor])
        if x and y then self:setPosition(x, y) end
        return self
    end

    return checkbox
end


--[[
-- @param params = {
-- background = {color=cc.c3b(), image, },
-- direction= "horizontal"/"vertical",
-- viewSize = cc.size(0, 0),
-- scrollHandler= function(sender, event),
-- }
--]]
function ui.newScrollView(params)
    if not params then params = NULL end

    local direction, layout
    if params.direction == "horizontal" then
        direction = ccui.ScrollViewDir.horizontal
        layout = ccui.LayoutType.HORIZONTAL
    elseif params.direction == "vertical" then
        direction = ccui.ScrollViewDir.vertical
        layout = ccui.LayoutType.VERTICAL
    else
        direction = ccui.ScrollViewDir.both
        layout = ccui.LayoutType.ABSOLUTE
    end

    local scrollview = ccui.ScrollView:create()
    scrollview:setDirection(direction)
    scrollview:setTouchEnabled(true)
    scrollview:setBounceEnabled(true)
    scrollview:setLayoutType(layout)

    if params.background then
        local background = params.background
        if background.color then
            scrollview:setBackGroundColor(background.color)
        elseif background.image then
            scrollview:setBackGroundImage(background.image)
            scrollview:setBackGroundImageScale9Enabled(true)
        end
    end

    if params.viewSize then scrollview:setContentSize(params.viewSize) end
    if params.scrollHandler then scrollview:addEventListener(params.scrollHandler) end

    function scrollview:align(anchor, x, y)
        self:setAnchorPoint(display.ANCHOR_POINTS[anchor])
        if x and y then self:setPosition(x, y) end
        return self
    end

    return scrollview
end



--[[
-- 用tablview 的方式创建 ListView
-- 使用 itemCount 或者 dataset 控制
--
-- @param bundle = {
--
-- 滑动方向
-- direction= "horizontal"/"vertical",
--
-- Listview 的大小
-- viewSize= cc.size(),
--
-- 条目间隔
-- margin= 0,
--
-- 指定条目大小
-- itemSize= cc.size(),
--
-- 创建的条目数量
-- itemCount= 0,
-- dataset= {},
-- numberHandler = function(listview),
--
-- 条目创建函数
-- cellHandler= function(parent, index, model),
--
-- 事件响应
-- tapHandler=function(sender, event, index),
-- scrollHandler= function(sender, event),
--
-- 选中框
-- selectedImage= "",
--
-- 滚动条
-- scrollImage= "",
--
-- 创建的方向
-- reverse = true/false,
-- }
--]]
function ui.newListView(bundle)
    if not bundle then bundle = NULL end

    local params = {
        reverse = bundle.reverse,
        background= bundle.background,
        direction= bundle.direction,
        viewSize= bundle.viewSize,
        margin= bundle.margin or 0,
        itemSize = bundle.itemSize,
        itemCount = bundle.itemCount or 0,
        dataset = bundle.dataset,
        selectedImage = bundle.selectedImage,
        cellHandler = bundle.cellHandler,
        tapHandler= bundle.tapHandler,
        scrollHandler= bundle.scrollHandler,
    }

    local direction
    --local gravity
    if params.direction == "horizontal" then
        params.jumpcall = ccui.ScrollView.jumpToLeft
        direction = ccui.ScrollViewDir.horizontal
        --gravity = ccui.ListViewGravity.left
    else
        params.jumpcall = ccui.ScrollView.jumpToTop
        direction = ccui.ScrollViewDir.vertical
        --gravity = ccui.ListViewGravity.bottom
    end

    local listview = ccui.ListView:create()
    --listview.__selectedImage = params.selectedImage
    --listview:jumpToTop()
    --listview:setGravity(gravity)
    listview:setDirection(direction)
    listview:setBounceEnabled(true)
    listview.params = params


    if params.selectedImage then
        local cursor = ui.newSprite(params.selectedImage)
        cursor:setVisible(false)
        cursor:setLocalZOrder(17)
        listview:addChild(cursor)
        listview.__cursor = cursor
    end

    --[[
    if params.background then
        local background = params.background
        if background.color then
            listview:setBackGroundColor(background.color)
        elseif background.image then
            listview:setBackGroundImage(background.image)
            listview:setBackGroundImageScale9Enabled(true)
        end
    end
    --]]

    if params.viewSize then
        listview:setContentSize(params.viewSize)
    end

    if params.tapHandler then
        listview:addEventListener(function(sender, event)
            if event == ccui.ListViewEventType.ONSELECTEDITEM_START then
            elseif event == ccui.ListViewEventType.ONSELECTEDITEM_END then
                local index = sender:getCurSelectedIndex()+1
                if params.reverse then
                    local listItems = sender:getItems()
                    index = #listItems - index + 1
                end
                params.tapHandler(sender, event, index)
            end
        end)
    end


    if params.scrollHandler then
        listview:addScrollViewEventListener(params.scrollHandler)
    end

    --[[
    -- 滚动条
    listview:addProtectedChild(ui.newScale9Sprite("c_142.png"), 77, 10086)
    listview:addScrollViewEventListener(function(sender, event)
        --if event == ccui.ScrollviewEventType.scrolling then
        local direction = sender:getDirection()
        local viewSize = sender:getContentSize()

        local container = sender:getInnerContainer()
        local nodeSize = container:getContentSize()
        local x, y = container:getPosition()

        local slider = sender:getProtectedChildByTag(10086)
        local sliderSize = slider:getOriginalSize()

        if direction == ccui.ScrollViewDir.horizontal then
            local size = viewSize.width / nodeSize.width * viewSize.width
            if size > viewSize.width then
                size = viewSize.width
            elseif size < sliderSize.width then
                size = sliderSize.width
            end

            if size < viewSize.width and size > 0 then
                local ratio = x / (viewSize.width - nodeSize.width)
                if ratio > 1 then
                    ratio = 1
                elseif ratio < 0 then
                    ratio = 0
                end

                if sliderSize.width ~= size then
                    --slider:setPreferredSize(cc.size(size, sliderSize.height))
                    slider:setContentSize(cc.size(size, sliderSize.height))
                end
                slider:align(display.LEFT_BOTTOM, ratio * (viewSize.width - size), 0)
                slider:setVisible(true)
            else
                slider:setVisible(false)
            end
        elseif direction == ccui.ScrollViewDir.vertical then
            local size = viewSize.height / nodeSize.height * viewSize.height
            if size > viewSize.height then
                size = viewSize.height
            elseif size < sliderSize.height then
                size = sliderSize.height
            end

            if size < viewSize.height and size > 0 then
                local ratio = y / (viewSize.height - nodeSize.height)
                if ratio > 1 then
                    ratio = 1
                elseif ratio < 0 then
                    ratio = 0
                end
                if sliderSize.height ~= size then
                    --slider:setPreferredSize(cc.size(sliderSize.width, size))
                    slider:setContentSize(cc.size(sliderSize.width, size))
                end
                slider:align(display.TOP_RIGHT, viewSize.width, ratio * (viewSize.height - size) + size)
                slider:setVisible(true)
            else
                slider:setVisible(false)
            end
        end

        slider:stopAllActions()
        slider:runAction(cc.Sequence:create({
            cc.FadeIn:create(0.05), cc.DelayTime:create(0.5), cc.FadeOut:create(0.2)
        }))
        --end
    end)
    --]]

    -- 条目大小
    local cell = ccui.Layout:create()
    cell:setTouchEnabled(true)
    cell:setContentSize(params.itemSize)
    listview:setItemModel(cell)

    -- 间隔
    if params.margin then
        listview:setItemsMargin(params.margin)
    end

    function listview:reloadData(data, offset, animate)
        local dataset = data or params.dataset
        local itemCount = params.itemCount
        local reverse = params.reverse
        local cell, node

        -- 确定数据源
        if dataset then
            itemCount = #dataset
        elseif params.numberHandler then
            itemCount = params.numberHandler(self)
        end
        params.dataset = dataset
        if not dataset then dataset = NULL end

        -- 删除多余节点，不足则添加新节点
        local listItems = self:getItems()
        local prevCount = #listItems
        if prevCount > itemCount then
            for i=prevCount, itemCount+1, -1 do
                self:removeItem(i-1)
            end
        elseif prevCount < itemCount then
            for i=prevCount+1, itemCount, 1 do
                self:pushBackDefaultItem()
            end
            listItems = self:getItems()
        end

        -- 反向创建列表
        if reverse then
            local backward = {}
            for i, v in ipairs(listItems) do
                table.insert(backward, 1, v)
            end
            listItems = backward
        end

        if animate then
            -- 使用列表动画
            local Ctrl = require("Common.Ctrl")
            local templist = Ctrl.array(itemCount)

            Ctrl.foreach(templist,
            function(i, v, nextcall)
                local cell = listItems[i]
                cell:removeAllChildren()
                params.cellHandler(cell, i, dataset[i], nextcall)
            end)
        else
            -- 循环创建列表
            for i=1, itemCount do
                local cell = listItems[i]
                cell:removeAllChildren()
                params.cellHandler(cell, i, dataset[i])
            end

            --self:requestDoLayout()
            --self:requestRefreshView()
            --self:doLayout()
            self:forceDoLayout()

            if offset then
                -- 保留上次滑动位置
                local viewSize = self:getContentSize()
                local container = self:getInnerContainer()
                local x, y = container:getPosition()
                local innerSize = container:getContentSize()

                local h = -(viewSize.height - innerSize.height)
                local w = innerSize.width - viewSize.width

                self:jumpToPercentBothDirection(cc.p(x/w*100, y/h*100))
            else
                -- 回到初始位置
                params.jumpcall(self)
            end
        end
    end

    -- 使用 reverse 时，Listview:getItem 不对
    function listview:getItemAtIndex(index)
        if params.reverse then
            local listItems = self:getItems()
            index = #listItems - index
        end
        return self:getItem(index)
    end

    function listview:reloadItem(i)
        local cell = self:getItem(i-1)
        --cell = cell:getChildren()[1]
        cell:removeAllChildren()
        params.cellHandler(cell, i, params.dataset[i])
    end

    function listview:setHighlightedIndex(index)
        local cursor = self.__cursor
        local cell = self:getItem(index-1)
        if not cell or not cursor then return end

        local size = cell:getContentSize()
        local x, y = cell:getPosition()
        x, y = x+size.width/2, y+size.height/2

        cursor:setVisible(true)
        cursor:stopAllActions()
        cursor:runAction(cc.MoveTo:create(0.3, cc.p(x, y)))
    end

    function listview:jumpToIndex(index)
        local viewSize = self:getContentSize()
        local innerSize = self:getInnerContainerSize()
        local cellSize = params.itemSize
        --local itemList = self:getItems()
        local itemMargin = self:getItemsMargin()

        local lower, upper = 0, 0
        local offsetX, offsetY = 0, 0

        if params.reverse then
            local listItems = self:getItems()
            index = #listItems - index + 1
        end

        --print("inner size:", innerSize.width, innerSize.height)
        --print("view size:", viewSize.width, viewSize.height)
        --print("cellSize:", cellSize.width, cellSize.height)

        if params.direction == "horizontal" then
            -- 代码还没测试过
            offsetX = (index-0.5) * cellSize.height + itemMargin * (index-1)
            offsetX = offsetX - viewSize.height/2
            if offsetX > 0 then
                offsetX = 0
            elseif offsetX < (innerSize.height-viewSize.height) then
                offsetX = (innerSize.height-viewSize.height)
            end
        elseif params.direction == "vertical" then
            -- 装备用的这个，工作正常
            offsetY = innerSize.height - (index-0.5) * cellSize.height - itemMargin * (index-1)
            offsetY = viewSize.height/2 - offsetY
            if offsetY > 0 then
                offsetY = 0
            elseif offsetY < (viewSize.height-innerSize.height) then
                offsetY = (viewSize.height-innerSize.height)
            end
        end

        self:getInnerContainer():setPosition(cc.p(offsetX, offsetY))
    end

    function listview:align(anchor, x, y)
        self:setAnchorPoint(display.ANCHOR_POINTS[anchor])
        if x and y then self:setPosition(x, y) end
        return self
    end

    --listview:reloadData()

    return listview
end

--播放特效
--params.parent         父节点(可选)
--params.effectName     动画效果
--params.position       坐标（可选）
--params.scale          缩放（可选）
--params.loop           是否循环（可选）
--params.animation      动作名（可选）
--params.speed          播放速度（可选）
--params.skin           皮肤（可选）
--params.rotationY      翻转
--params.startListener  动作开始回调
--params.endListener    动作结束回调
--params.completeListener 动作完成回调
--params.eventListener  事件回调
--params.endRelease     结束时释放
function ui.newEffect(params)
    require("ComBattle.SkeletonAnimation")
    if not params.effectName then
        dump("------ERROR--------")
        return
    end

    if params.endRelease == nil then
        params.endRelease = true
    end

    --循环
    params.loop = params.loop or false
    --缩放
    params.scale = (params.scale or 1)
    --动作名
    params.animation = params.animation or "animation"

    local effect =  SkeletonAnimation.create({
        file = params.effectName , parent = params.parent ,
        position = params.position , scale = params.scale
    })

    local startListener = nil
    local endListener = nil
    local completeListener = nil
    local eventListener = nil
    if params.startListener then
        startListener = function(p)
            p.self = effect
            params.startListener(p)
        end
    end

    local function deferNativeCallback(fn)
        if _G.__INU_NATIVE_CPP__ then
            local sched = cc.Director:getInstance():getScheduler()
            local h = nil
            h = sched:scheduleScriptFunc(function()
                if h then
                    sched:unscheduleScriptEntry(h)
                    h = nil
                end
                fn()
            end, 0, false)
        else
            fn()
        end
    end

    endListener = function(p)
        local evCopy = p
        deferNativeCallback(function()
            if params.endListener then
                if type(evCopy) == "table" then evCopy.self = effect end
                params.endListener(evCopy)
            end
            if params.endRelease and effect and not tolua.isnull(effect) then
                effect:removeFromParent()
            end
        end)
    end

    if params.completeListener then
        completeListener = function(p)
            local evCopy = p
            deferNativeCallback(function()
                if type(evCopy) == "table" then evCopy.self = effect end
                params.completeListener(evCopy)
            end)
        end
    end
    if params.eventListener then
        eventListener = function(p)
            local evCopy = p
            deferNativeCallback(function()
                if type(evCopy) == "table" then evCopy.self = effect end
                params.eventListener(evCopy)
            end)
        end
    end
    SkeletonAnimation.action({
        skeleton = effect , action = params.animation , loop = params.loop,
        startListener = startListener,
        endListener = endListener,
        completeListener = completeListener,
        eventListener = eventListener,
    })

    if (params.speed) then
        SkeletonAnimation.update({skeleton = effect , speed = params.speed})
    end

    if (params.skin) then
        SkeletonAnimation.update({skeleton = effect , skin = params.skin})
    end

    if (params.rotationY) then
        effect:setRotationSkewY(180)
    end

    if (params.rotation) then
        effect:setRotation(params.rotation)
    end

    return effect
end

-- 花落飘落效果
-- param.file       -- 文件名
-- param.parent     -- 父节点
-- param.zOrder     -- 层级
-- param.action {
     -- downtime,  --花瓣下落的时间
     -- roTime,    --花瓣单向摆动一次时间
     -- fAngle1,   --花瓣逆时针摆动角度
     -- fAngle2,   --顺时针摆动角度
     -- minX,      -- 随机x方向的起点
     -- maxX,      -- 随机x方向的终点
     -- minY,      -- 随机y方向的起点
     -- maxY,      -- 随机y方向的终点
--}
function ui.newPetalDropEffect(param)
    local playAction
    local cratePetal

    cratePetal = function()
        local randPosX = (math.random(param.action.minX, param.action.maxX))
        local randPosY = (math.random(param.action.minY, param.action.maxY))

        local petal = cc.Sprite:create(param.file)
        petal:setAnchorPoint(cc.p(0.5, 3))
        petal:setPosition(cc.p(randPosX, randPosY))
        param.parent:addChild(petal, param.zOrder)
        return petal
    end

    local function reset(sender)
        sender:removeFromParent(true)
        local petal = cratePetal(param)
        playAction(petal, param.action) --//重置后的树叶再次执行飘落动作
    end

    playAction = function(self, action)
        --随机生成花瓣横向偏移值
        local iRandPos = math.random(param.action.minX, param.action.maxX)
        --花瓣所运动到的位置
        local moveTo = cc.MoveTo:create(param.action.downtime, cc.p(iRandPos, 30))
        local actDone = cc.CallFunc:create(reset)
        local putdown = cc.Sequence:create(moveTo, actDone)
        --花瓣旋转动作
        local rotaBy1 = cc.RotateBy:create(param.action.roTime, param.action.fAngle1)
        local rotaBy2 = cc.RotateBy:create(param.action.roTime, param.action.fAngle2)
        --花瓣翻转动作
        self:setPositionZ(60) --设置深度抬高60，避免出现使用CCOrbitCamera实现空间翻转时产生错位和遮挡等问题
        local orbit = cc.OrbitCamera:create(8, 1, 0, 0, 360, 45, 0)
        --让花瓣精灵始终执行三维翻转的动作
        local fz3d = cc.RepeatForever:create(orbit) --无限循环执行叶片翻转的动作
        --用CCEaseInOut包装落叶摆动的动作，让花瓣的进入、出现更自然（淡入淡出效果）
        local ease1 = cc.EaseInOut:create(rotaBy1, 3)
        local ease2 = cc.EaseInOut:create(rotaBy2, 3)
        --摆动动作合成
        local seq2 = cc.Sequence:create(ease1, ease2)--依次执行顺时针、逆时针摆动
        local baidong = cc.Repeat:create(seq2, 1024)--摆动合成

        --动作执行:同时执行所有动作
        self:runAction(cc.Spawn:create(putdown, baidong, fz3d))
    end

    local petal = cratePetal(param.file)
    playAction(petal, param.action)
end

--[[  遮罩动画
parmas.parent   父节点
parmas.maskSprite  蒙版
parmas.lightSprite  刀光
parmas.fromPos      刀光开始位置
parmas.toPos        刀光结束位置
parmas.time         移动时间
parmas.callback     回调函数
parmas.rotation     高光图旋转
]]
function ui.showMaskEffect(parmas)
    local clippingNode = cc.ClippingNode:create()
    clippingNode:setAlphaThreshold(0.5)
    parmas.parent:addChild(clippingNode)


    local blade1 = cc.Sprite:create(parmas.maskSprite)
    blade1:setPosition(0, 0)
    clippingNode:setStencil(blade1)

    --
    local light1 = cc.Sprite:create(parmas.lightSprite)
    clippingNode:addChild(light1)

    if parmas.rotation then
        light1:setRotation(parmas.rotation)
    end

    local posx, posy = blade1:getPosition()
    local actionArray = {
        cc.CallFunc:create(function() light1:setPosition(parmas.fromPos) end),
        cc.MoveTo:create(parmas.time, parmas.toPos),
        cc.CallFunc:create(function()
            if parmas.callback then parmas.callback() end
        end)
    }
    light1:runAction(cc.RepeatForever:create(cc.Sequence:create(actionArray)))

    return clippingNode
end

-- 上下卷轴展开的显示
function ui.createVertScrollView( title,callback )
    local layer = ccui.Layout:create()
    layer:setContentSize(cc.size(display.width,display.height))
    layer:setBackGroundColorType(ccui.LayoutBackGroundColorType.solid)
    layer:setBackGroundColor(cc.c3b(0,0,0))
    layer:setBackGroundColorOpacity(200)
    layer:setTouchEnabled(true)
    layer:setOpacity(0)

    local autoWidget = ccui.Widget:create()
    autoWidget:setAnchorPoint(cc.p(0.5,0.5))
    autoWidget:setContentSize(cc.size(display.width,display.height))
    autoWidget:setPosition(cc.p(display.width / 2,display.height / 2))
    autoWidget:setScale(Adapter.MinScale * 0)
    layer:addChild(autoWidget)

    local clipSize = require("Common.Ctrl").getImageSize("c_50035.png")

    local clippingNode = ccui.Layout:create()
    clippingNode:setContentSize(cc.size(clipSize.width,0))
    clippingNode:setAnchorPoint(cc.p(0.5,0.5))
    clippingNode:setClippingEnabled(true)
    clippingNode:setPosition(cc.p(display.width / 2,display.height / 2))
    autoWidget:addChild(clippingNode)

    local bgSprite = ui.newSprite("c_50035.png")
    bgSprite:setPosition(cc.p(clipSize.width / 2,clipSize.height / 2))
    clippingNode:addChild(bgSprite)

    local topSprite = ui.newSprite("c_50033.png")
    topSprite:setPosition(cc.p(display.width / 2,display.height / 2))
    autoWidget:addChild(topSprite,5)

    if title then
        if strIsImageFilename(title) then
            local titleSprite = ui.newSprite(title)
            titleSprite:setPosition(cc.p(clipSize.width / 2,clipSize.height - 40))
            clippingNode:addChild(titleSprite)
        else
            local titleLabel = ui.newLabel({
                text        = title,
                color       = ColorList.ccGold,
                size        = 26,
                font        = _FONT_PANGWA,
                needOutLine = true,
            })
            titleLabel:setPosition(cc.p(clipSize.width / 2,clipSize.height - 40))
            clippingNode:addChild(titleLabel)
        end
    end

    local circleEffect = ui.newEffect({
        effectName = "effect_ui_qiqiutishi",
        animation  = "daiji",
        loop       = true,
        endRelease = false,
    })
    circleEffect:setScale(0.8)
    circleEffect:setPosition(cc.p(20,0))
    topSprite:addChild(circleEffect)

    local bottomSprite = ui.newSprite("c_50034.png")
    bottomSprite:setPosition(cc.p(display.width / 2,display.height / 2))
    autoWidget:addChild(bottomSprite)

    local actionFuntion
    local closeBtn
    closeBtn = ui.newButton({
        normalImage = "c_15.png",
        clickAction = function ( ... )
            if tolua.isnull(autoWidget) or autoWidget._isClosing then return end
            autoWidget._isClosing = true
            autoWidget:stopAllActions()
            if not tolua.isnull(circleEffect) then circleEffect:setVisible(false) end
            if not tolua.isnull(closeBtn) then closeBtn:setVisible(false) end
            actionFuntion(-1,function ( ... )
                if not tolua.isnull(layer) then
                    layer:removeFromParent()
                end
            end)
        end
    })
    closeBtn:setPosition(cc.p(display.width / 2 + clipSize.width / 2,display.height / 2 + clipSize.height / 2 + 12))
    closeBtn:setVisible(false)
    autoWidget:addChild(closeBtn,10)

    local startSpeed = 40
    local aSpeed = 10
    actionFuntion = function ( dir,endCallback )
        local curClipSize = clippingNode:getContentSize()
        local topPosY = topSprite:getPositionY()
        local bottomPosY = bottomSprite:getPositionY()

        local speed = startSpeed

        autoWidget:stopAllActions()
        schedule(autoWidget,function ( ... )
            if tolua.isnull(autoWidget) or tolua.isnull(clippingNode) or tolua.isnull(topSprite) or tolua.isnull(bottomSprite) then
                return
            end
            local diffY = dir * speed
            speed = speed + aSpeed
            
            if curClipSize.height + diffY >= clipSize.height then
                diffY = clipSize.height - curClipSize.height
            elseif curClipSize.height + diffY <= 0 then
                diffY = 0 - curClipSize.height
            end

            curClipSize = cc.size(curClipSize.width,curClipSize.height + diffY)
            topPosY     = topPosY + diffY / 2
            bottomPosY  = bottomPosY - diffY / 2

            clippingNode:setContentSize(curClipSize)
            topSprite:setPositionY(topPosY)
            bottomSprite:setPositionY(bottomPosY)

            if curClipSize.height == clipSize.height or curClipSize.height == 0 then
                autoWidget:stopAllActions()
                if endCallback then
                    endCallback()
                end
            end
        end,0)
    end
    layer:runAction(cc.FadeIn:create(0.15))
    autoWidget:runAction(cc.Sequence:create(cc.ScaleTo:create(0.15,Adapter.MinScale),cc.CallFunc:create(function ( ... )
        actionFuntion(1,function ( ... )
            closeBtn:setVisible(true)

            SkeletonAnimation.action({
                skeleton = circleEffect,
                action   = "luoxia",
                loop     = false,
                startListener = function ( ... )
                    circleEffect:setPositionY(-clipSize.height)
                end,
                completeListener = function ( ... )
                    SkeletonAnimation.action({
                        skeleton = circleEffect,
                        action   = "daiji",
                        loop     = true,
                    })
                end
            })
            if callback then
                callback(clippingNode)
            end
        end)
    end)))
    local runScene = cc.Director:getInstance():getRunningScene()
    if runScene then
        local oldScroll = runScene._inuVertScrollLayer
        if oldScroll and not tolua.isnull(oldScroll) then
            pcall(oldScroll.removeFromParent, oldScroll)
        end
        runScene._inuVertScrollLayer = layer
        runScene:addChild(layer, 50)
    end
end

function ui.createVertListView( desInfo,parent )
    local parentSize = parent:getContentSize()
    local listSize = cc.size(parentSize.width * 0.9, parentSize.height * 0.8 - 20)
    local listView = ccui.ListView:create()
    listView:setContentSize(listSize)
    listView:setBounceEnabled(true)
    listView:setItemsMargin(30)
    listView:setPosition(cc.p(parentSize.width * 0.05, parentSize.height * 0.09));
    listView:setDirection(ccui.ListViewDirection.vertical)
    parent:addChild(listView)

    for index, item in ipairs(desInfo or {}) do
        local lvItem = ccui.Layout:create()
        local tempLabel = ui.newLabel({
            text = item,
            font = _FONT_DEFAULT,
            size = 24,
            color = ColorList.ccBlack,
            dimensions = cc.size(parentSize.width * 0.9, 0)
        })
        tempLabel:setAnchorPoint(cc.p(0, 0.5))

        local cellSize = tempLabel:getContentSize()
        tempLabel:setPosition(-cellSize.width, cellSize.height / 2)
        lvItem:addChild(tempLabel)
        lvItem:setContentSize(cellSize)
        listView:pushBackCustomItem(lvItem)
        tempLabel:runAction(cc.Sequence:create(cc.DelayTime:create((index - 1) * 0.15),cc.MoveBy:create(0.2,cc.p(cellSize.width,0))))
    end
end

function ui.showRole(desInfo)
    ui.createVertScrollView("c_50040.png",function ( parent )
        ui.createVertListView(desInfo,parent)
    end)
end

--注册屏蔽下层点击事件的方法
--[[
    params:
    Table params:
    {
        node: 需要屏蔽下层的结点
        swallowTouch: 可选参数，是否屏蔽下层触摸(是否吞噬触摸事件)
        beganEvent: 可选参数，TOUCH_BEGAN事件回调
        movedEvent: 可选参数，TOUCH_MOVED事件回调
        endedEvent: 可选参数，TOUCH_ENDED事件回调
        cancelledEvent: 可选参数，EVENT_TOUCH_CANCELLED事件回调
    }
--]]
function ui.registerSwallowTouch(params)
    local swallowTouch = params.swallowTouch
    if swallowTouch==nil then
        swallowTouch = true
    end

    local  listenner = cc.EventListenerTouchOneByOne:create()
    listenner:setSwallowTouches(swallowTouch)
    listenner:registerScriptHandler(function(touch, event)
        if params.beganEvent then
            return params.beganEvent(touch, event)
        end
        return true
    end, cc.Handler.EVENT_TOUCH_BEGAN )
    listenner:registerScriptHandler(function(touch, event)
        if params.movedEvent then
            params.movedEvent(touch, event)
        end
    end,cc.Handler.EVENT_TOUCH_MOVED )
    listenner:registerScriptHandler(function(touch, event)
        dump("11111")
        dump(params)
        if params.endedEvent then
            params.endedEvent(touch, event)
        end
    end,cc.Handler.EVENT_TOUCH_ENDED )
    listenner:registerScriptHandler(function(touch, event)
        if params.cancelledEvent then
            params.cancelledEvent(touch, event)
        end
    end,cc.Handler.EVENT_TOUCH_CANCELLED)

    local eventDispatcher = params.node:getEventDispatcher()
    eventDispatcher:addEventListenerWithSceneGraphPriority(listenner, params.node)
    return listenner
end

function ui.createUnRequireBtn( fileName,parent )
    local btn = ui.newButton({
        normalImage = "c_8.png",
        text        = "UnRequire",
        clickAction = function ( ... )
            package.loaded[fileName] = nil
        end
    })
    btn:setPosition(cc.p(60,320))
    
    if parent then
        parent:addChild(btn,50)
    else
        cc.Director:getInstance():getRunningScene():addChild(btn,100)
    end
end

-- 给一个节点加上左右晃动的特效
function ui.createShakeAction( parent )
    if tolua.isnull(parent.flash) then -- 可领取发光
        parent.flash = ui.newEffect({
            parent     = parent,
            effectName = "effect_ui_meirihuodong",
            position   = cc.p(parent:getContentSize().width / 2, 40),
            loop       = true,
        })
        parent.flash:setAnchorPoint(cc.p(0.5, 0.5))
    end

    -- 宝箱晃动actions
    local digress = 5
    local rotateLeft = cc.RotateTo:create(0.1, -digress)
    local rotateRight = cc.RotateTo:create(0.1, digress)
    
    local act = cc.Sequence:create(rotateLeft,rotateRight,rotateLeft,rotateRight,rotateLeft,cc.RotateTo:create(0.05, 0),cc.DelayTime:create(1.2))
    parent:runAction(cc.RepeatForever:create(act))
end

-- 绘制出节点的大小,可以选择是否给其子节点也绘制
function ui.drawRect( parent, toChild )
    local function draw( parent )
        local tempSize = parent:getContentSize()
        local anchorPoint = parent:getAnchorPoint()

        local tempNode = cc.DrawNode:create()
        parent:addChild(tempNode)
        
        tempNode:drawRect(cc.p(-anchorPoint.x, -anchorPoint.y), cc.p(tempSize.width, tempSize.height), cc.c4f(1, 0, 0, 1))
        return tempNode
    end

    local tempNode = draw(parent)
    if toChild then
        local _child = parent:getChildren()
        for i, v in ipairs(_child) do
            if v ~= tempNode then
                ui.drawRect(v, true)
            end
        end
    end
end

return ui