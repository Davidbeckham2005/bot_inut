--[[
    文件名：Guide.Talk.demo.lua
    描述：新手引导对话场景配置demo
    创建人：杨科
    创建时间：2016.05.11
-- ]]
local DEFINE = TalkView.DEF

local Talk_demo = {
        {
        music = {
            file = "xiee.mp3",
        },
    },
    {
        -- 切换地图
        map = {
            file = "xg.jpg",  -- 地图
            move = true,              -- 创建后是否移动
        },
    },
    {
        -- 切换天气
        weather = {
            type = DEFINE.snow,
        },
    },
    {
        -- 主将出现(可多个)
        heroIn = {
            { -- 因为支持多个，所以这里多一层括号
                tag    = "Sesshomaru",   -- 本剧情主将唯一标识
                heroID = 12012005, -- 主角
                pos    = DEFINE.left, -- 站左边
            },
            { -- 因为支持多个，所以这里多一层括号
                tag    = "Jaken",   -- 本剧情主将唯一标识
                heroID = 12012006, -- 主角
                pos    = DEFINE.right, -- 站左边
            },
            -- {  -- 第二个
            --     ...
            -- }
        },
    },
     {
        -- 打字机
        typer = {
            tag  = "line1",
            text = "Trên đường Tầm Ngọc",
            size = 35,     -- 字体大小
            y    = 420,    -- 高度(总高1136)
        },
    },
    {
        -- 延时
        delay = {
            time = 0.5, -- 时长 0.5 秒
        },
    },
    {
        -- 打字机
        typer = {
            tag  = "line2",
            text = "Nơi hoang dã",
            size = 35,
            y    = 320,
        },
    },
    {
        -- 延时
        delay = {
            time = 1.5,   -- 时长 1.5 秒
        },
    },
    {
        typer = { -- 删除文字
            tag = "__all__", -- 特殊tag,表示所有显示的字体
            -- 不传入text，表示删除文字
        },
    },
    {
        -- 黑幕控制
        curtain = {
            open = true,  -- 打开
            time = 0.5,   -- 开幕动作时长
        },
    },
    {
        -- 地图滚动
        mapMove = {
            move = true, -- 开始或者停止滚动
            time = 12,   -- 时长（变相控制速度）
        },
    },
    {
        -- 显示对话框面板(默认不显示，需要在talk前调用一次)
        textBD = {
            show = true,
            -- text = "xxx",  -- 如果加上text会将文字显示在面板上
        },
    },
    {
        -- 说话
        talk = {
            tag       = "Jaken", -- 谁说话，使用"主将出现"时配置的tag
            text      = "Thiếu gia Sesshomaru……",
            sound     = "165.mp3",
        },
    },
    {
        -- 说话
        talk = {
            tag       = "Sesshomaru", -- 谁说话，使用"主将出现"时配置的tag
            text      = "Chuyện gì?!",
            sound     = "166.mp3",
        },
    },
    {
        -- 说话
        talk = {
            tag       = "Jaken", -- 谁说话，使用"主将出现"时配置的tag
            text      = "Tôi nghĩ InuYasha biết chỗ chôn cất của cha ngài.",
            sound     = "167.mp3",
        },
    },
    {
        -- 说话
        talk = {
            tag       = "Sesshomaru", -- 谁说话，使用"主将出现"时配置的tag
            text      = "Inuyasha……Đừng khiến ta phải nhớ đến tên bán yêu đáng ghét đó.",
            emotion = "9",
            sound     = "168.mp3",
        },
    },
    {
        -- 说话
        talk = {
            tag       = "Jaken", -- 谁说话，使用"主将出现"时配置的tag
            text      = "Hãy tha thứ cho tôi……",
            emotion = "8",
            sound     = "169.mp3",
        },
    },
    {
        -- 说话
        talk = {
            tag       = "Sesshomaru", -- 谁说话，使用"主将出现"时配置的tag
            text      = "Tên này xem như đã chết, nghe bảo đã bị Kikyo phong ấn 50 năm trước",
            sound     = "170.mp3",
        },
    },
    {
        -- 说话
        talk = {
            tag       = "Jaken", -- 谁说话，使用"主将出现"时配置的tag
            text      = "Thuộc hạ nghe nói phong ấn đã được giải trừ…",
            sound     = "171.mp3",
        },
    },
    {
        -- 说话
        talk = {
            tag       = "Sesshomaru", -- 谁说话，使用"主将出现"时配置的tag
            text      = "Đã giải trừ?...... Hừ.",
            emotion = "9",
            sound     = "172.mp3",
        },
    },
    {
        delay = {
            time = 0.5,
        },
    },

    -- 结束后自动闭幕
}

return Talk_demo
