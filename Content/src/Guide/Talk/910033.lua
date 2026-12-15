--[[
    文件名：Guide.Talk.demo.lua
    描述：新手引导对话场景配置demo
    创建人：杨科
    创建时间：2016.05.11
-- ]]
local DEFINE = TalkView.DEF

local Talk_demo = {
    {
        -- 切换地图
        map = {
            file = "ywsl.jpg",  -- 地图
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
                tag    = "Nhân Vật Chính",   -- 本剧情主将唯一标识
                heroID = 0, -- 主角
                pos    = DEFINE.left, -- 站左边
            },
            { -- 因为支持多个，所以这里多一层括号
                tag    = "Myoga",   -- 本剧情主将唯一标识
                heroID = 12011010, -- 主角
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
            text = "Mọi người tiếp tục hành trình tầm ngọc",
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
            text = "Nhiều ngày sau……",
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
            tag       = "Nhân Vật Chính", -- 谁说话，使用"主将出现"时配置的tag
            text      = "Gần đây trong mơ của mình hay xuất hiện một người khoác áo lông.",
            sound     = "323.mp3",
            sound1    = "3231.mp3",
        },
    },
    {
        -- 说话
        talk = {
            tag       = "Myoga", -- 谁说话，使用"主将出现"时配置的tag
            text      = "Da Vượn?",
            emotion = "2",
            sound     = "324.mp3",
        },
    },
    {
        -- 说话
        talk = {
            tag       = "Nhân Vật Chính", -- 谁说话，使用"主将出现"时配置的tag
            text      = "Hắn thường nói những lời kỳ quái, lại còn phát ra yêu khí nồng nặc.",
            sound     = "325.mp3",
            sound1    = "3251.mp3",
        },
    },
    {
        heroOut = {
            {
                tag    = "Myoga",
            },
            {
                tag    = "Nhân Vật Chính",
            },
        },
    },
    {
        -- 主将出现(可多个)
        heroIn = {
            {
                tag    = "Kagome",
                heroID = 12011005,
                pos    = DEFINE.right, -- 站右边
            },
            {
                tag    = "Inuyasha",
                heroID = 12011004,
                pos    = DEFINE.left, -- 站右边
            },
        },
    },
    {
        -- 说话
        talk = {
            tag       = "Inuyasha", -- 谁说话，使用"主将出现"时配置的tag
            text      = "Ờ?!",
            emotion = "5",
            sound     = "326.mp3",
        },
    },
    {
        -- 说话
        talk = {
            tag       = "Kagome", -- 谁说话，使用"主将出现"时配置的tag
            text      = "Sao thế, Inuyasha?",
            emotion = "10",
            sound     = "327.mp3",
        },
    },
    {
        talk = {
            tag       = "Inuyasha", -- 谁说话，使用"主将出现"时配置的tag
            text      = "Bóng của một yêu quái vừa bay qua đầy mùi máu tanh. Chúng ta mau trở về Thôn Kaede nào.",
            emotion = "2",
            sound     = "328.mp3",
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
