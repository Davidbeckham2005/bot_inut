
--[[
文件名：Display.lua
描述：与显示图像、场景有关的功能, 模块封装了绝大部分与显示有关的功能，并负责根据 config.lua 中定义的分辨率设定计算屏幕的设计分辨率。
创建人：liaoyuangang
创建时间：2014.08.29
-- ]]

--[[
框架初始化后，display 模块提供下列属性：
-   display.sizeInPixels.width,
-   display.sizeInPixels.height 屏幕的像素分辨率
-   display.widthInPixels,
-   display.heightInPixels 屏幕的像素分辨率
-   display.contentScaleFactor 内容缩放因子
-   display.size.width,
-   display.size.height 屏幕的设计分辨率
-   display.width,
-   display.height 屏幕的设计分辨率
-   display.cx,
-   display.cy 屏幕中央的 x 坐标和 y 坐标
-   display.left,
-   display.top,
-   display.right,
-   display.bottom 屏幕四边的坐标
-   display.c_left,
-   display.c_top,
-   display.c_right,
-   display.c_bottom 当父对象在屏幕中央时，屏幕四边的坐标

颜色：
-   display.COLOR_WHITE 白色, cc.c3b(255, 255, 255)
-   display.COLOR_BLACK 黑色, cc.c3b(0, 0, 0)
]]

display = {}

local sharedDirector = cc.Director:getInstance()

-- check device screen size
local glview = sharedDirector:getOpenGLView()
local size = glview:getFrameSize()
display.sizeInPixels = {width = size.width, height = size.height}

local w = display.sizeInPixels.width
local h = display.sizeInPixels.height

if CONFIG_SCREEN_WIDTH == nil or CONFIG_SCREEN_HEIGHT == nil then
    CONFIG_SCREEN_WIDTH = w
    CONFIG_SCREEN_HEIGHT = h
end

local winSize = sharedDirector:getWinSize()
display.size               = {width = winSize.width, height = winSize.height}
display.widthInPixels      = display.sizeInPixels.width
display.heightInPixels     = display.sizeInPixels.height

local isIOSNative = false
if _G.__INU_NATIVE_CPP__ then
    pcall(function()
        if _G.IPlatform and type(_G.IPlatform.getInstance) == "function" then
            local inst = _G.IPlatform:getInstance()
            if inst and type(inst.getOSType) == "function" then
                isIOSNative = (string.lower(tostring(inst:getOSType() or "")) == "ios")
            end
        end
    end)
end
display.isIOSNative = isIOSNative

if isIOSNative then
    -- iOS (iPhone 5..18 & iPad): Layer 1 full-bleed viewport with ZERO black pillarbox bars.
    -- Wide phones (>= 16:9) use FIXED_HEIGHT so backgrounds stretch edge-to-edge;
    -- narrower screens (iPad 4:3) use FIXED_WIDTH. Layer 2 interactive HUD anchors strictly inside
    -- iOS Safe Area via Director:getSafeAreaRect() in Adapter.lua (zero hardcoded notch constants).
    local designW = CONFIG_SCREEN_WIDTH or 1136
    local designH = CONFIG_SCREEN_HEIGHT or 640
    local frameAspect = (h > 0) and (w / h) or (designW / designH)
    local designAspect = designW / designH
    local pol = (frameAspect >= designAspect)
        and (cc.ResolutionPolicy.FIXED_HEIGHT or 3)
        or (cc.ResolutionPolicy.FIXED_WIDTH or 4)
    glview:setDesignResolutionSize(designW, designH, pol)
    local vis = (glview.getVisibleSize and glview:getVisibleSize())
        or (sharedDirector.getVisibleSize and sharedDirector:getVisibleSize())
        or sharedDirector:getWinSize()
    if vis and tonumber(vis.width) and tonumber(vis.width) > 0 and tonumber(vis.height) and tonumber(vis.height) > 0 then
        display.width = vis.width
        display.height = vis.height
    else
        display.width = (frameAspect >= designAspect) and (designH * frameAspect) or designW
        display.height = (frameAspect >= designAspect) and designH or (designW / frameAspect)
    end
elseif display.widthInPixels==2048 and display.heightInPixels==1536 then
    -- ipad高清时
    display.width = display.widthInPixels/2.0
    display.height = display.heightInPixels/2.0
    glview:setDesignResolutionSize(display.width, display.height, cc.ResolutionPolicy.NO_BORDER)
else
    display.width = display.widthInPixels
    display.height = display.heightInPixels
    -- 重设显示区域
    glview:setDesignResolutionSize(display.width, display.height, cc.ResolutionPolicy.NO_BORDER)
end


display.size               = {width = display.width, height = display.height}
display.cx                 = display.width / 2
display.cy                 = display.height / 2
display.c_left             = -display.width / 2
display.c_right            = display.width / 2
display.c_top              = display.height / 2
display.c_bottom           = -display.height / 2
display.left               = 0
display.right              = display.width
display.top                = display.height
display.bottom             = 0

-- cclog(string.format("# CONFIG_SCREEN_AUTOSCALE      = %s", CONFIG_SCREEN_AUTOSCALE))
-- cclog(string.format("# CONFIG_SCREEN_WIDTH          = %0.2f", CONFIG_SCREEN_WIDTH))
-- cclog(string.format("# CONFIG_SCREEN_HEIGHT         = %0.2f", CONFIG_SCREEN_HEIGHT))
-- cclog(string.format("# display.widthInPixels        = %0.2f", display.widthInPixels))
-- cclog(string.format("# display.heightInPixels       = %0.2f", display.heightInPixels))
-- cclog(string.format("# display.width                = %0.2f", display.width))
-- cclog(string.format("# display.height               = %0.2f", display.height))
-- cclog(string.format("# display.cx                   = %0.2f", display.cx))
-- cclog(string.format("# display.cy                   = %0.2f", display.cy))
-- cclog(string.format("# display.left                 = %0.2f", display.left))
-- cclog(string.format("# display.right                = %0.2f", display.right))
-- cclog(string.format("# display.top                  = %0.2f", display.top))
-- cclog(string.format("# display.bottom               = %0.2f", display.bottom))
-- cclog(string.format("# display.c_left               = %0.2f", display.c_left))
-- cclog(string.format("# display.c_right              = %0.2f", display.c_right))
-- cclog(string.format("# display.c_top                = %0.2f", display.c_top))
-- cclog(string.format("# display.c_bottom             = %0.2f", display.c_bottom))
-- cclog("#")

display.CENTER        = 1
display.LEFT_TOP      = 2; display.TOP_LEFT      = 2
display.CENTER_TOP    = 3; display.TOP_CENTER    = 3
display.RIGHT_TOP     = 4; display.TOP_RIGHT     = 4
display.CENTER_LEFT   = 5; display.LEFT_CENTER   = 5
display.CENTER_RIGHT  = 6; display.RIGHT_CENTER  = 6
display.BOTTOM_LEFT   = 7; display.LEFT_BOTTOM   = 7
display.BOTTOM_RIGHT  = 8; display.RIGHT_BOTTOM  = 8
display.BOTTOM_CENTER = 9; display.CENTER_BOTTOM = 9

display.ANCHOR_POINTS = {
cc.p(0.5, 0.5),  -- CENTER
cc.p(0.0, 1.0),  -- TOP_LEFT
cc.p(0.5, 1.0),  -- TOP_CENTER
cc.p(1.0, 1.0),    -- TOP_RIGHT
cc.p(0.0, 0.5),    -- CENTER_LEFT
cc.p(1.0, 0.5),    -- CENTER_RIGHT
cc.p(0.0, 0.0),    -- BOTTOM_LEFT
cc.p(1.0, 0.0),    -- BOTTOM_RIGHT
cc.p(0.5, 0.0),    -- BOTTOM_CENTER
}


display.SCENE_TRANSITIONS = {
CROSSFADE       = {cc.TransitionCrossFade, 2},
FADE            = {cc.TransitionFade, 3, cc.c3b(0, 0, 0)},
FADEBL          = {cc.TransitionFadeBL, 2},
FADEDOWN        = {cc.TransitionFadeDown, 2},
FADETR          = {cc.TransitionFadeTR, 2},
FADEUP          = {cc.TransitionFadeUp, 2},
FLIPANGULAR     = {cc.TransitionFlipAngular, 3, cc.TRANSITION_ORIENTATION_LEFT_OVER},
FLIPX           = {cc.TransitionFlipX, 3, cc.TRANSITION_ORIENTATION_LEFT_OVER},
FLIPY           = {cc.TransitionFlipY, 3, cc.TRANSITION_ORIENTATION_UP_OVER},
JUMPZOOM        = {cc.TransitionJumpZoom, 2},
MOVEINB         = {cc.TransitionMoveInB, 2},
MOVEINL         = {cc.TransitionMoveInL, 2},
MOVEINR         = {cc.TransitionMoveInR, 2},
MOVEINT         = {cc.TransitionMoveInT, 2},
PAGETURN        = {cc.TransitionPageTurn, 3, false},
ROTOZOOM        = {cc.TransitionRotoZoom, 2},
SHRINKGROW      = {cc.TransitionShrinkGrow, 2},
SLIDEINB        = {cc.TransitionSlideInB, 2},
SLIDEINL        = {cc.TransitionSlideInL, 2},
SLIDEINR        = {cc.TransitionSlideInR, 2},
SLIDEINT        = {cc.TransitionSlideInT, 2},
SPLITCOLS       = {cc.TransitionSplitCols, 2},
SPLITROWS       = {cc.TransitionSplitRows, 2},
TURNOFFTILES    = {cc.TransitionTurnOffTiles, 2},
ZOOMFLIPANGULAR = {cc.TransitionZoomFlipAngular, 2},
ZOOMFLIPX       = {cc.TransitionZoomFlipX, 3, cc.TRANSITION_ORIENTATION_LEFT_OVER},
ZOOMFLIPY       = {cc.TransitionZoomFlipY, 3, cc.TRANSITION_ORIENTATION_UP_OVER},
PROGRESSHORIZONTAL = {cc.TransitionProgressHorizontal, 2},
SHRINKGROW = {cc.TransitionShrinkGrow, 2}
}

display.TEXTURES_PIXEL_FORMAT = {
----------------------  物品边框  ----------------------
["c_1.png"]     = cc.TEXTURE2_D_PIXEL_FORMAT_RGB_A4444,
["c_2.png"]     = cc.TEXTURE2_D_PIXEL_FORMAT_RGB_A4444,
["c_3.png"]     = cc.TEXTURE2_D_PIXEL_FORMAT_RGB_A4444,
["c_4.png"]     = cc.TEXTURE2_D_PIXEL_FORMAT_RGB_A4444,
["c_5.png"]     = cc.TEXTURE2_D_PIXEL_FORMAT_RGB_A4444,
["c_6.png"]     = cc.TEXTURE2_D_PIXEL_FORMAT_RGB_A4444,
["c_158.png"]   = cc.TEXTURE2_D_PIXEL_FORMAT_RGB_A4444,
["c_34.png"]    = cc.TEXTURE2_D_PIXEL_FORMAT_RGB_A4444,
["kfhd_24.png"] = cc.TEXTURE2_D_PIXEL_FORMAT_RGB_A4444,
["c_92.png"]    = cc.TEXTURE2_D_PIXEL_FORMAT_RGB_A4444,
-------------------------------------------------------

-------------------  各种黑色底图和线条 -----------------
-- ["blwd_14.png"] = cc.TEXTURE2_D_PIXEL_FORMAT_RGB_A4444,
["bx0.png"]     = cc.TEXTURE2_D_PIXEL_FORMAT_RGB_A4444,
["bz_1.png"]    = cc.TEXTURE2_D_PIXEL_FORMAT_RGB_A4444,
["bz_5.png"]    = cc.TEXTURE2_D_PIXEL_FORMAT_RGB_A4444,
-- ["c_12.png"]    = cc.TEXTURE2_D_PIXEL_FORMAT_RGB_A4444,
["c_19.png"]    = cc.TEXTURE2_D_PIXEL_FORMAT_RGB_A4444,
-- ["c_20.png"]    = cc.TEXTURE2_D_PIXEL_FORMAT_RGB_A4444,
["c_38.png"]    = cc.TEXTURE2_D_PIXEL_FORMAT_RGB_A4444,
["c_40.png"]    = cc.TEXTURE2_D_PIXEL_FORMAT_RGB_A4444,
["c_49.png"]    = cc.TEXTURE2_D_PIXEL_FORMAT_RGB_A4444,
["c_55.png"]    = cc.TEXTURE2_D_PIXEL_FORMAT_RGB_A4444,  -- 进度条背景
["c_61.png"]    = cc.TEXTURE2_D_PIXEL_FORMAT_RGB_A4444,  -- 进度条背景
-- ["c_63.png"]    = cc.TEXTURE2_D_PIXEL_FORMAT_RGB_A4444,
["db_5.png"]    = cc.TEXTURE2_D_PIXEL_FORMAT_RGB_A4444,
["dl_1.png"]    = cc.TEXTURE2_D_PIXEL_FORMAT_RGB_A4444,
-- ["dl_2.png"]    = cc.TEXTURE2_D_PIXEL_FORMAT_RGB_A4444,
["dl_7.png"]    = cc.TEXTURE2_D_PIXEL_FORMAT_RGB_A4444,  -- 登录界面选择的服务器名背景
["dwdh_8.png"]  = cc.TEXTURE2_D_PIXEL_FORMAT_RGB_A4444,
["dwdh_17.png"] = cc.TEXTURE2_D_PIXEL_FORMAT_RGB_A4444,
["dwdh_21.png"] = cc.TEXTURE2_D_PIXEL_FORMAT_RGB_A4444,
["dz_2.png"]    = cc.TEXTURE2_D_PIXEL_FORMAT_RGB_A4444,
-- ["dz_4.png"]    = cc.TEXTURE2_D_PIXEL_FORMAT_RGB_A4444,
["ggzj_3.png"]  = cc.TEXTURE2_D_PIXEL_FORMAT_RGB_A4444,
["ggzj_8.png"]  = cc.TEXTURE2_D_PIXEL_FORMAT_RGB_A4444,
-- ["gh_10.png"]   = cc.TEXTURE2_D_PIXEL_FORMAT_RGB_A4444,
["gh_24.png"]   = cc.TEXTURE2_D_PIXEL_FORMAT_RGB_A4444,
["gh_54.png"]   = cc.TEXTURE2_D_PIXEL_FORMAT_RGB_A4444,
["hy_1.png"]    = cc.TEXTURE2_D_PIXEL_FORMAT_RGB_A4444,
["jchd_5.png"]  = cc.TEXTURE2_D_PIXEL_FORMAT_RGB_A4444,
["jchd_6.png"]  = cc.TEXTURE2_D_PIXEL_FORMAT_RGB_A4444,
["jd_12.png"]   = cc.TEXTURE2_D_PIXEL_FORMAT_RGB_A4444,
["sc_10.png"]   = cc.TEXTURE2_D_PIXEL_FORMAT_RGB_A4444,
["sc_11.png"]   = cc.TEXTURE2_D_PIXEL_FORMAT_RGB_A4444,
["sc_25.png"]   = cc.TEXTURE2_D_PIXEL_FORMAT_RGB_A4444,
["shsk_10.png"] = cc.TEXTURE2_D_PIXEL_FORMAT_RGB_A4444,
["shsk_13.png"] = cc.TEXTURE2_D_PIXEL_FORMAT_RGB_A4444,
["sy_45.png"]   = cc.TEXTURE2_D_PIXEL_FORMAT_RGB_A4444,
["sy_85.png"]   = cc.TEXTURE2_D_PIXEL_FORMAT_RGB_A4444,
["xy_5.png"]    = cc.TEXTURE2_D_PIXEL_FORMAT_RGB_A4444, -- 寻玉经验条底图
["xyzy_10.png"] = cc.TEXTURE2_D_PIXEL_FORMAT_RGB_A4444,
["xyzy_16.png"] = cc.TEXTURE2_D_PIXEL_FORMAT_RGB_A4444,
["yl_39.png"]   = cc.TEXTURE2_D_PIXEL_FORMAT_RGB_A4444, -- 妖灵经验条底图
["ylt_8..png"]  = cc.TEXTURE2_D_PIXEL_FORMAT_RGB_A4444,
["zc_12.png"]   = cc.TEXTURE2_D_PIXEL_FORMAT_RGB_A4444,
-- ["zc_13.png"]   = cc.TEXTURE2_D_PIXEL_FORMAT_RGB_A4444,
["zd_12.png"]   = cc.TEXTURE2_D_PIXEL_FORMAT_RGB_A4444,
["zd_25.png"]   = cc.TEXTURE2_D_PIXEL_FORMAT_RGB_A4444,
["zdjd_6.png"]  = cc.TEXTURE2_D_PIXEL_FORMAT_RGB_A4444,
["zdjd_16.png"] = cc.TEXTURE2_D_PIXEL_FORMAT_RGB_A4444,
["zdjs_11.png"] = cc.TEXTURE2_D_PIXEL_FORMAT_RGB_A4444,
["zdjs_12.png"] = cc.TEXTURE2_D_PIXEL_FORMAT_RGB_A4444,  -- 战斗结束经验条底图
["zhh_47.png"]  = cc.TEXTURE2_D_PIXEL_FORMAT_RGB_A4444,
-------------------------------------------------------

-----------------------  各种文字 ----------------------
["c_159.png"]   = cc.TEXTURE2_D_PIXEL_FORMAT_RGB_A4444,  -- 可激活
["c_166.png"]   = cc.TEXTURE2_D_PIXEL_FORMAT_RGB_A4444,  -- 简单
["c_167.png"]   = cc.TEXTURE2_D_PIXEL_FORMAT_RGB_A4444,  -- 普通
["c_168.png"]   = cc.TEXTURE2_D_PIXEL_FORMAT_RGB_A4444,  -- 困难
["c_185.png"]   = cc.TEXTURE2_D_PIXEL_FORMAT_RGB_A4444,  -- 战役掉落
["c_191.png"]   = cc.TEXTURE2_D_PIXEL_FORMAT_RGB_A4444,  -- 三倍攻击
["dl_32.png"]   = cc.TEXTURE2_D_PIXEL_FORMAT_RGB_A4444,  -- 忘记密码?
["dl_44.png"]   = cc.TEXTURE2_D_PIXEL_FORMAT_RGB_A4444,  -- 忘记密码?
["dl_58.png"]   = cc.TEXTURE2_D_PIXEL_FORMAT_RGB_A4444,  -- 修改密码
["dw_16.png"]   = cc.TEXTURE2_D_PIXEL_FORMAT_RGB_A4444,  -- 已拥有
["dwdh_22.png"] = cc.TEXTURE2_D_PIXEL_FORMAT_RGB_A4444,  -- 所在组
["ggzj_17.png"] = cc.TEXTURE2_D_PIXEL_FORMAT_RGB_A4444,  -- 获取途径
["gh_25.png"]   = cc.TEXTURE2_D_PIXEL_FORMAT_RGB_A4444,  -- 会长
["gh_26.png"]   = cc.TEXTURE2_D_PIXEL_FORMAT_RGB_A4444,  -- 副会长
["gh_27.png"]   = cc.TEXTURE2_D_PIXEL_FORMAT_RGB_A4444,  -- 精英
["gh_55.png"]   = cc.TEXTURE2_D_PIXEL_FORMAT_RGB_A4444,  -- 已共享
["gh_78.png"]   = cc.TEXTURE2_D_PIXEL_FORMAT_RGB_A4444,  -- 暂未开启
["guide_10.png"]= cc.TEXTURE2_D_PIXEL_FORMAT_RGB_A4444,  -- 跳过剧情
["mrrw_1.png"]  = cc.TEXTURE2_D_PIXEL_FORMAT_RGB_A4444,  -- 每日任务 完成
["rw_3.png"]    = cc.TEXTURE2_D_PIXEL_FORMAT_RGB_A4444,  -- 人物
["sc_2.png"]    = cc.TEXTURE2_D_PIXEL_FORMAT_RGB_A4444,  -- 折
["shc_2.png"]   = cc.TEXTURE2_D_PIXEL_FORMAT_RGB_A4444,  -- 霸气首充大礼包
["smsd_4.png"]  = cc.TEXTURE2_D_PIXEL_FORMAT_RGB_A4444,  -- 神秘商店
["smsd_7.png"]  = cc.TEXTURE2_D_PIXEL_FORMAT_RGB_A4444,  -- 推荐
["sy_40.png"]   = cc.TEXTURE2_D_PIXEL_FORMAT_RGB_A4444,  -- EXP
["sy_57.png"]   = cc.TEXTURE2_D_PIXEL_FORMAT_RGB_A4444,  -- NEW
["sy_58.png"]   = cc.TEXTURE2_D_PIXEL_FORMAT_RGB_A4444,  -- NEW
["wmtg.png"]    = cc.TEXTURE2_D_PIXEL_FORMAT_RGB_A4444,  -- 完美通关
["xshd_10.png"] = cc.TEXTURE2_D_PIXEL_FORMAT_RGB_A4444,  -- 累计消费
["xshd_11.png"] = cc.TEXTURE2_D_PIXEL_FORMAT_RGB_A4444,  -- 限时兑换
["xshd_12.png"] = cc.TEXTURE2_D_PIXEL_FORMAT_RGB_A4444,  -- 限时招募
["xshd_13.png"] = cc.TEXTURE2_D_PIXEL_FORMAT_RGB_A4444,  -- 天数累累累!
["xshd_14.png"] = cc.TEXTURE2_D_PIXEL_FORMAT_RGB_A4444,  -- 累积充值
["xshd_15.png"] = cc.TEXTURE2_D_PIXEL_FORMAT_RGB_A4444,  -- 单笔充值
["xshd_16.png"] = cc.TEXTURE2_D_PIXEL_FORMAT_RGB_A4444,  -- 充值翻翻翻
["xshd_19.png"] = cc.TEXTURE2_D_PIXEL_FORMAT_RGB_A4444,  -- 暴击爽爽爽
["xshd_21.png"] = cc.TEXTURE2_D_PIXEL_FORMAT_RGB_A4444,  -- 打折降降降
["xshd_22.png"] = cc.TEXTURE2_D_PIXEL_FORMAT_RGB_A4444,  -- 福利多多多
["xshd_24.png"] = cc.TEXTURE2_D_PIXEL_FORMAT_RGB_A4444,  -- 许愿树
["xshd_29.png"] = cc.TEXTURE2_D_PIXEL_FORMAT_RGB_A4444,  -- 再召唤 次比得紫装
["xshd_30.png"] = cc.TEXTURE2_D_PIXEL_FORMAT_RGB_A4444,  -- 限时神兵
["xshd_50.png"] = cc.TEXTURE2_D_PIXEL_FORMAT_RGB_A4444,  -- 暴击x2
["xshd_51.png"] = cc.TEXTURE2_D_PIXEL_FORMAT_RGB_A4444,  -- 暴击x3
["xshd_57.png"] = cc.TEXTURE2_D_PIXEL_FORMAT_RGB_A4444,  -- 额外积分
["xsrw_3.png"]  = cc.TEXTURE2_D_PIXEL_FORMAT_RGB_A4444,  -- 限时任务
["xssd_3.png"]  = cc.TEXTURE2_D_PIXEL_FORMAT_RGB_A4444,  -- 限时商店
["xy_6.png"]    = cc.TEXTURE2_D_PIXEL_FORMAT_RGB_A4444,  -- 暴击x2
["xy_7.png"]    = cc.TEXTURE2_D_PIXEL_FORMAT_RGB_A4444,  -- 暴击x4
["xy_8.png"]    = cc.TEXTURE2_D_PIXEL_FORMAT_RGB_A4444,  -- 暴击x8
["xyzy_38.png"] = cc.TEXTURE2_D_PIXEL_FORMAT_RGB_A4444,  -- 可领取
["xzyy_15.png"] = cc.TEXTURE2_D_PIXEL_FORMAT_RGB_A4444,  -- 加成属性对全体上阵武将有效
["xzyy_18.png"] = cc.TEXTURE2_D_PIXEL_FORMAT_RGB_A4444,  -- 简单
["xzyy_19.png"] = cc.TEXTURE2_D_PIXEL_FORMAT_RGB_A4444,  -- 普通
["xzyy_20.png"] = cc.TEXTURE2_D_PIXEL_FORMAT_RGB_A4444,  -- 困难
["xzyy_21.png"] = cc.TEXTURE2_D_PIXEL_FORMAT_RGB_A4444,  -- 首通100钻
["xzyy_36.png"] = cc.TEXTURE2_D_PIXEL_FORMAT_RGB_A4444,  -- 选中
["ytg.png"]     = cc.TEXTURE2_D_PIXEL_FORMAT_RGB_A4444,  -- 已通关
["zd_11.png"]   = cc.TEXTURE2_D_PIXEL_FORMAT_RGB_A4444,  -- 取消托管
["zd_18.png"]   = cc.TEXTURE2_D_PIXEL_FORMAT_RGB_A4444,  -- 跳过战斗
["zd_20.png"]   = cc.TEXTURE2_D_PIXEL_FORMAT_RGB_A4444,  -- 阵亡
["zd_22.png"]   = cc.TEXTURE2_D_PIXEL_FORMAT_RGB_A4444,  -- 托管加速
["zd_23.png"]   = cc.TEXTURE2_D_PIXEL_FORMAT_RGB_A4444,  -- 开启弹幕
["zd_24.png"]   = cc.TEXTURE2_D_PIXEL_FORMAT_RGB_A4444,  -- 关闭弹幕
["zdjd_1.png"]  = cc.TEXTURE2_D_PIXEL_FORMAT_RGB_A4444,  -- 战斗节点
["zdjd_26.png"] = cc.TEXTURE2_D_PIXEL_FORMAT_RGB_A4444,  -- 暂未开放
["zdjs_1.png"]  = cc.TEXTURE2_D_PIXEL_FORMAT_RGB_A4444,  -- 挑战结束
["zdjs_2.png"]  = cc.TEXTURE2_D_PIXEL_FORMAT_RGB_A4444,  -- 战斗胜利
["zh_2.png"]    = cc.TEXTURE2_D_PIXEL_FORMAT_RGB_A4444,  -- 转化
["zhh_4.png"]   = cc.TEXTURE2_D_PIXEL_FORMAT_RGB_A4444,  -- 召唤
["zhh_14.png"]  = cc.TEXTURE2_D_PIXEL_FORMAT_RGB_A4444,  -- 再召 次必得五星
["zhh_15.png"]  = cc.TEXTURE2_D_PIXEL_FORMAT_RGB_A4444,  -- 钻石首抽必得四星
["zhh_16.png"]  = cc.TEXTURE2_D_PIXEL_FORMAT_RGB_A4444,  -- 本次必得五星
["zhh_19.png"]  = cc.TEXTURE2_D_PIXEL_FORMAT_RGB_A4444,  -- 钻石首抽必得五星
["zhh_20.png"]  = cc.TEXTURE2_D_PIXEL_FORMAT_RGB_A4444,  -- 梦境召唤
["zhh_23.png"]  = cc.TEXTURE2_D_PIXEL_FORMAT_RGB_A4444,  -- 宿命召唤
["zhh_26.png"]  = cc.TEXTURE2_D_PIXEL_FORMAT_RGB_A4444,  -- 灵魂召唤
["zhh_43.png"]  = cc.TEXTURE2_D_PIXEL_FORMAT_RGB_A4444,  -- 本次必得橙装
["zhh_45.png"]  = cc.TEXTURE2_D_PIXEL_FORMAT_RGB_A4444,  -- 首次钻石召必得紫装
["zhh_51.png"]  = cc.TEXTURE2_D_PIXEL_FORMAT_RGB_A4444,  -- 召唤预览
["zhh_52.png"]  = cc.TEXTURE2_D_PIXEL_FORMAT_RGB_A4444,  -- 再召唤 次必得橙装
["zhh_53.png"]  = cc.TEXTURE2_D_PIXEL_FORMAT_RGB_A4444,  -- 再召唤 次必得紫装
["zhh_54.png"]  = cc.TEXTURE2_D_PIXEL_FORMAT_RGB_A4444,  -- 本次必出紫装
["zy_1.png"]    = cc.TEXTURE2_D_PIXEL_FORMAT_RGB_A4444,  -- 战役
["zy_10.png"]   = cc.TEXTURE2_D_PIXEL_FORMAT_RGB_A4444,  -- 冒险
["zy_11.png"]   = cc.TEXTURE2_D_PIXEL_FORMAT_RGB_A4444,  -- 妖王来袭!
["zhh_55.png"]  = cc.TEXTURE2_D_PIXEL_FORMAT_RGB_A4444,  -- 免费
["yqd_4.png"]   = cc.TEXTURE2_D_PIXEL_FORMAT_RGB_A4444,  -- 双倍(月签到)
["jchd_55.png"] = cc.TEXTURE2_D_PIXEL_FORMAT_RGB_A4444,  -- 两种月卡可同时生效
-------------------------------------------------------

["bz_2.png"]    = cc.TEXTURE2_D_PIXEL_FORMAT_RGB_A4444,
["bz_6.png"]    = cc.TEXTURE2_D_PIXEL_FORMAT_RGB_A4444,

["c_15.png"]    = cc.TEXTURE2_D_PIXEL_FORMAT_RGB_A4444,  -- 关闭按钮

["bb_3.png"]    = cc.TEXTURE2_D_PIXEL_FORMAT_RGB_A4444,
["bz_6.png"]    = cc.TEXTURE2_D_PIXEL_FORMAT_RGB_A4444,
["c_10.png"]    = cc.TEXTURE2_D_PIXEL_FORMAT_RGB_A4444,
["c_25.jpg"]    = cc.TEXTURE2_D_PIXEL_FORMAT_RG_B888,  -- 背景框
["c_26.png"]    = cc.TEXTURE2_D_PIXEL_FORMAT_RGB_A4444,
["c_27.png"]    = cc.TEXTURE2_D_PIXEL_FORMAT_RGB_A4444,
["c_31.png"]    = cc.TEXTURE2_D_PIXEL_FORMAT_RGB_A4444,
["c_36.png"]    = cc.TEXTURE2_D_PIXEL_FORMAT_RGB_A4444,  -- 背景框
["c_42.png"]    = cc.TEXTURE2_D_PIXEL_FORMAT_RGB_A4444,
["c_43.png"]    = cc.TEXTURE2_D_PIXEL_FORMAT_RGB_A4444,  -- 背景框
["c_44.png"]    = cc.TEXTURE2_D_PIXEL_FORMAT_RGB_A4444,  -- 碎片标识
["c_47.png"]    = cc.TEXTURE2_D_PIXEL_FORMAT_RGB_A4444,  -- checkbox
["c_48.png"]    = cc.TEXTURE2_D_PIXEL_FORMAT_RGB_A4444,  -- checkbox
["c_51.png"]    = cc.TEXTURE2_D_PIXEL_FORMAT_RGB_A4444,
["c_54.png"]    = cc.TEXTURE2_D_PIXEL_FORMAT_RGB_A4444,
["c_57.png"]    = cc.TEXTURE2_D_PIXEL_FORMAT_RGB_A4444,
["c_64.png"]    = cc.TEXTURE2_D_PIXEL_FORMAT_RGB_A4444,
["c_69.png"]    = cc.TEXTURE2_D_PIXEL_FORMAT_RGB_A4444,
["c_70.png"]    = cc.TEXTURE2_D_PIXEL_FORMAT_RGB_A4444,
["c_141.png"]   = cc.TEXTURE2_D_PIXEL_FORMAT_RGB_A4444,
["c_142.png"]   = cc.TEXTURE2_D_PIXEL_FORMAT_RGB_A4444,
["c_175.png"]   = cc.TEXTURE2_D_PIXEL_FORMAT_RGB_A4444,
["c_181.png"]   = cc.TEXTURE2_D_PIXEL_FORMAT_RGB_A4444,  -- 背景框
["dl_36.png"]   = cc.TEXTURE2_D_PIXEL_FORMAT_RGB_A4444,
["dl_37.png"]   = cc.TEXTURE2_D_PIXEL_FORMAT_RGB_A4444,
["dl_39.png"]   = cc.TEXTURE2_D_PIXEL_FORMAT_RGB_A4444,
["dl_40.png"]   = cc.TEXTURE2_D_PIXEL_FORMAT_RGB_A4444,
["dl_51.png"]   = cc.TEXTURE2_D_PIXEL_FORMAT_RGB_A4444,
["dl_52.png"]   = cc.TEXTURE2_D_PIXEL_FORMAT_RGB_A4444,
["dl_53.png"]   = cc.TEXTURE2_D_PIXEL_FORMAT_RGB_A4444,
["dl_56.png"]   = cc.TEXTURE2_D_PIXEL_FORMAT_RGB_A4444,
["dl_57.png"]   = cc.TEXTURE2_D_PIXEL_FORMAT_RGB_A4444,
["dl_59.png"]   = cc.TEXTURE2_D_PIXEL_FORMAT_RGB_A4444,  -- 透明图
["dl_65.png"]   = cc.TEXTURE2_D_PIXEL_FORMAT_RGB_A4444,  -- 透明图
["dm_1.png"]    = cc.TEXTURE2_D_PIXEL_FORMAT_RGB_A4444,
["dm_11.png"]   = cc.TEXTURE2_D_PIXEL_FORMAT_RGB_A4444,
["dw_15.png"]   = cc.TEXTURE2_D_PIXEL_FORMAT_RGB_A4444,
["dwdh_6.png"]  = cc.TEXTURE2_D_PIXEL_FORMAT_RGB_A4444,
["dz_8.png"]    = cc.TEXTURE2_D_PIXEL_FORMAT_RGB_A4444,
["dz_16.png"]   = cc.TEXTURE2_D_PIXEL_FORMAT_RGB_A4444,
["dz_26.png"]   = cc.TEXTURE2_D_PIXEL_FORMAT_RGB_A4444,
["dz_27.png"]   = cc.TEXTURE2_D_PIXEL_FORMAT_RGB_A4444,
["dz_28.png"]   = cc.TEXTURE2_D_PIXEL_FORMAT_RGB_A4444,
-- ["dz_31.png"]   = cc.TEXTURE2_D_PIXEL_FORMAT_RGB_A4444,
["dz_35.png"]   = cc.TEXTURE2_D_PIXEL_FORMAT_RGB_A4444,
["dz_36.png"]   = cc.TEXTURE2_D_PIXEL_FORMAT_RGB_A4444,
["gg_2.png"]    = cc.TEXTURE2_D_PIXEL_FORMAT_RGB_A4444,
["gh_3.jpg"]    = cc.TEXTURE2_D_PIXEL_FORMAT_RG_B888,
["gh_9.png"]    = cc.TEXTURE2_D_PIXEL_FORMAT_RGB_A4444,
["gh_28.png"]   = cc.TEXTURE2_D_PIXEL_FORMAT_RGB_A4444,
["gh_33.png"]   = cc.TEXTURE2_D_PIXEL_FORMAT_RGB_A4444,
["gh_38.png"]   = cc.TEXTURE2_D_PIXEL_FORMAT_RGB_A4444,
["gh_46.png"]   = cc.TEXTURE2_D_PIXEL_FORMAT_RGB_A4444,
["gh_59.png"]   = cc.TEXTURE2_D_PIXEL_FORMAT_RGB_A4444,
["gh_76.png"]   = cc.TEXTURE2_D_PIXEL_FORMAT_RGB_A4444,
["jchd_4.png"]  = cc.TEXTURE2_D_PIXEL_FORMAT_RGB_A4444,
["jd_2.png"]    = cc.TEXTURE2_D_PIXEL_FORMAT_RGB_A4444,  -- 决斗右边框框
["ldzt_2.png"]  = cc.TEXTURE2_D_PIXEL_FORMAT_RGB_A4444,
["ldzt_3.png"]  = cc.TEXTURE2_D_PIXEL_FORMAT_RGB_A4444,
["ldzt_4.png"]  = cc.TEXTURE2_D_PIXEL_FORMAT_RGB_A4444,
["ldzt_21.png"] = cc.TEXTURE2_D_PIXEL_FORMAT_RGB_A4444,
["mrrw_8.png"]  = cc.TEXTURE2_D_PIXEL_FORMAT_RGB_A4444,
["sc_31.png"]   = cc.TEXTURE2_D_PIXEL_FORMAT_RGB_A4444,
["sy_53.png"]   = cc.TEXTURE2_D_PIXEL_FORMAT_RGB_A4444,
["sy_54.png"]   = cc.TEXTURE2_D_PIXEL_FORMAT_RGB_A4444,
["sy_55.png"]   = cc.TEXTURE2_D_PIXEL_FORMAT_RGB_A4444,
["sy_84.png"]   = cc.TEXTURE2_D_PIXEL_FORMAT_RGB_A4444,
["xsbz_2.png"]  = cc.TEXTURE2_D_PIXEL_FORMAT_RGB_A4444,
["xshd_3.png"]  = cc.TEXTURE2_D_PIXEL_FORMAT_RGB_A4444,
["xshd_33.png"] = cc.TEXTURE2_D_PIXEL_FORMAT_RGB_A4444,
["xshd_34.png"] = cc.TEXTURE2_D_PIXEL_FORMAT_RGB_A4444,
["xshd_56.png"] = cc.TEXTURE2_D_PIXEL_FORMAT_RGB_A4444,
["xsrw_2.png"]  = cc.TEXTURE2_D_PIXEL_FORMAT_RGB_A4444,
["xyzy_12.png"] = cc.TEXTURE2_D_PIXEL_FORMAT_RGB_A4444,
["xzyy_8.png"]  = cc.TEXTURE2_D_PIXEL_FORMAT_RGB_A4444,
["yl_2.png"]    = cc.TEXTURE2_D_PIXEL_FORMAT_RGB_A4444,
["yl_3.png"]    = cc.TEXTURE2_D_PIXEL_FORMAT_RGB_A4444,
["yl_22.png"]   = cc.TEXTURE2_D_PIXEL_FORMAT_RGB_A4444,
["yl_30.png"]   = cc.TEXTURE2_D_PIXEL_FORMAT_RGB_A4444,
["yl_31.png"]   = cc.TEXTURE2_D_PIXEL_FORMAT_RGB_A4444,
["zd_1.png"]    = cc.TEXTURE2_D_PIXEL_FORMAT_RGB_A4444,
["zd_2.png"]    = cc.TEXTURE2_D_PIXEL_FORMAT_RGB_A4444,
["zd_3.png"]    = cc.TEXTURE2_D_PIXEL_FORMAT_RGB_A4444,
["zd_4.png"]    = cc.TEXTURE2_D_PIXEL_FORMAT_RGB_A4444,
["zdjd_17.png"] = cc.TEXTURE2_D_PIXEL_FORMAT_RGB_A4444,
["zh_1.png"]    = cc.TEXTURE2_D_PIXEL_FORMAT_RGB_A4444,
["zy_2.png"]    = cc.TEXTURE2_D_PIXEL_FORMAT_RGB_A4444,
["zy_7.png"]    = cc.TEXTURE2_D_PIXEL_FORMAT_RGB_A4444,
}


--[[--

用场景切换过渡效果包装场景对象，并返回场景过渡对象。

~~~ lua

-- 创建一个新场景
local nextScene = display.newScene("NextScene")
-- 包装过渡效果
local transition = display.wrapSceneWithTransition(nextScene, "fade", 0.5)
-- 切换到新场景
display.replaceScene(nextScene)

~~~

可用的过渡效果有：

-   crossFade 淡出当前场景的同时淡入下一个场景
-   fade 淡出当前场景到指定颜色，默认颜色为 cc.c3b(0, 0, 0)，可用 wrapSceneWithTransition() 的最后一个参数指定颜色
-   fadeBL 从左下角开始淡出场景
-   fadeDown 从底部开始淡出场景
-   fadeTR 从右上角开始淡出场景
-   fadeUp 从顶部开始淡出场景
-   flipAngular 当前场景倾斜后翻转成下一个场景，默认从左边开始翻转，可以指定为：
-   cc.TRANSITION_ORIENTATION_LEFT_OVER 从左边开始
-   cc.TRANSITION_ORIENTATION_RIGHT_OVER 从右边开始
-   cc.TRANSITION_ORIENTATION_UP_OVER 从顶部开始
-   cc.TRANSITION_ORIENTATION_DOWN_OVER 从底部开始
-   flipX 水平翻转，默认从左往右翻转，可用的附加参数同上
-   flipY 垂直翻转，默认从上往下翻转，可用的附加参数同上
-   zoomFlipAngular 倾斜翻转的同时放大，可用的附加参数同上
-   zoomFlipX 水平翻转的同时放大，可用的附加参数同上
-   zoomFlipY 垂直翻转的同时放大，可用的附加参数同上
-   jumpZoom 跳跃放大切换场景
-   moveInB 新场景从底部进入，现有场景同时从顶部退出
-   moveInL 新场景从左侧进入，现有场景同时从右侧退出
-   moveInR 新场景从右侧进入，现有场景同时从左侧退出
-   moveInT 新场景从顶部进入，现有场景同时从底部退出
-   pageTurn 翻页效果，如果指定附加参数为 true，则表示从左侧往右翻页
-   rotoZoom 旋转放大切换场景
-   shrinkGrow 收缩交叉切换场景
-   slideInB 新场景从底部进入，直接覆盖现有场景
-   slideInL 新场景从左侧进入，直接覆盖现有场景
-   slideInR 新场景从右侧进入，直接覆盖现有场景
-   slideInT 新场景从顶部进入，直接覆盖现有场景
-   splitCols 分成多列切换入新场景
-   splitRows 分成多行切换入新场景，类似百叶窗
-   turnOffTiles 当前场景分成多个块，逐渐替换为新场景

@param Scene scene 场景对象
@param string transitionType 过渡效果名
@param number time 过渡时间
@param string more 过渡效果附加参数

@return Scene 场景对象

]]
function display.wrapSceneWithTransition(scene, transitionType, time, more)
    local key = string.upper(tostring(transitionType))
    if string.sub(key, 1, 12) == "CCTRANSITION" then
        key = string.sub(key, 13)
    end

    if key == "RANDOM" then
        local keys = table.keys(display.SCENE_TRANSITIONS)
        key = keys[math.random(1, #keys)]
    end

    if display.SCENE_TRANSITIONS[key] then
        local cls, count, default = unpack(display.SCENE_TRANSITIONS[key])
        time = time or 0.2

        if count == 3 then
            scene = cls:create(time, scene, more or default)
        else
        scene = cls:create(time, scene)
    end
else
printError("display.wrapSceneWithTransition() - invalid transitionType %s", tostring(transitionType))
end
return scene
end

--[[--

切换到新场景

~~~ lua

-- 使用红色做过渡色
display.replaceScene(nextScene, "fade", 0.5, cc.c3b(255, 0, 0))

~~~

@param Scene newScene 场景对象
@param string transitionType 过渡效果名
@param number time 过渡时间
@param mixed more 过渡效果附加参数

]]
function display.replaceScene(newScene, transitionType, time, more)
    if sharedDirector:getRunningScene() then
        sharedDirector:replaceScene(newScene)
    else
    sharedDirector:runWithScene(newScene)
end

-- 放到了 ui.newScene 函数中处理。
--    -- 主要用于安卓系统，防止因为内存不足而宕机；IOS系统具有内存不足时的警告，所以可以不用实现获取剩余内存大小的函数，直接返回 －1 就可以。
--    if true or IPlatform:getInstance():isLowMemory() then
--        release_print("ReceiveMemoryWarning, freeMemory:")
--        sharedDirector:purgeCachedData()
--    else
--        release_print("isLowMemory: false")
--    end
end

--[[--

返回当前正在运行的场景对象

@return Scene 场景对象

]]
function display.getRunningScene()
    return sharedDirector:getRunningScene()
end

--[[--

暂停当前场景

]]
function display.pause()
    sharedDirector:pause()
end

--[[--

恢复当前暂停的场景

]]
function display.resume()
    sharedDirector:resume()
end



local function isFloatColor(c)
return (c.r <= 1 and c.g <= 1 and c.b <= 1) and (math.ceil(c.r) ~= c.r or math.ceil(c.g) ~= c.g or math.ceil(c.b) ~= c.b)
end

function cc.convertColor(input, typ)
    assert(type(input) == "table" and input.r and input.g and input.b, "cc.convertColor() - invalid input color")
    local ret
    if typ == "3b" then
        if isFloatColor(input) then
            ret = {r = math.ceil(input.r * 255), g = math.ceil(input.g * 255), b = math.ceil(input.b * 255)}
        else
        ret = {r = input.r, g = input.g, b = input.b}
    end
elseif typ == "4b" then
if isFloatColor(input) then
    ret = {r = math.ceil(input.r * 255), g = math.ceil(input.g * 255), b = math.ceil(input.b * 255)}
else
ret = {r = input.r, g = input.g, b = input.b}
end
if input.a then
    if math.ceil(input.a) ~= input.a or input.a <= 1 then
        ret.a = input.a * 255
    else
    ret.a = input.a
end
else
ret.a = 255
end
elseif typ == "4f" then
if isFloatColor(input) then
    ret = {r = input.r, g = input.g, b = input.b}
else
ret = {r = input.r / 255, g = input.g / 255, b = input.b / 255}
end
if input.a then
    if math.ceil(input.a) ~= input.a or input.a <= 1 then
        ret.a = input.a
    else
    ret.a = input.a / 255
end
else
ret.a = 255
end
else
error(string.format("cc.convertColor() - invalid type %s", typ), 0)
end
return ret
end

function display.newLayer(...)
    local params = {...}
    local c = #params
    local layer
    if c == 0 then
        -- /** creates a fullscreen black layer */
        -- static Layer *create();
        layer = cc.Layer:create()
    elseif c == 1 then
    -- /** creates a Layer with color. Width and height are the window size. */
    -- static LayerColor * create(const Color4B& color);
    layer = cc.LayerColor:create(cc.convertColor(params[1], "4b"))
elseif c == 2 then
-- /** creates a Layer with color, width and height in Points */
-- static LayerColor * create(const Color4B& color, const Size& size);
--
-- /** Creates a full-screen Layer with a gradient between start and end. */
-- static LayerGradient* create(const Color4B& start, const Color4B& end);
local color1 = cc.convertColor(params[1], "4b")
local p2 = params[2]
assert(type(p2) == "table" and (p2.width or p2.r), "display.newLayer() - invalid paramerter 2")
if p2.r then
    layer = cc.LayerGradient:create(color1, cc.convertColor(p2, "4b"))
else
layer = cc.LayerColor:create(color1, p2.width, p2.height)
end
elseif c == 3 then
-- /** creates a Layer with color, width and height in Points */
-- static LayerColor * create(const Color4B& color, GLfloat width, GLfloat height);
--
-- /** Creates a full-screen Layer with a gradient between start and end in the direction of v. */
-- static LayerGradient* create(const Color4B& start, const Color4B& end, const Vec2& v);
local color1 = cc.convertColor(params[1], "4b")
local p2 = params[2]
local p2type = type(p2)
if p2type == "table" then
    layer = cc.LayerGradient:create(color1, cc.convertColor(p2, "4b"), params[3])
else
layer = cc.LayerColor:create(color1, p2, params[3])
end
end

-- 添加enterTransitionFinish事件
local function onNodeEvent(event)
if "enter" == event and layer.onEnter then
    layer:onEnter()
    return
end
if "exit" == event and layer.onExit then
    layer:onExit()
    return
end
if "enterTransitionFinish" == event and layer.onEnterTransitionFinish then
    layer:onEnterTransitionFinish()
    return
end
if "cleanup" == event and layer.onCleanup then
    layer:onCleanup()
    return
end
end
layer:registerScriptHandler(onNodeEvent)

return layer
end

return display
