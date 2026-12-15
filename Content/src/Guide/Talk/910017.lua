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
            file = "ym.mp3",
        },
    },
    {
        -- 切换地图
        map = {
            file = "chcz.jpg",  -- 地图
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
                tag    = "Inuyasha",   -- 本剧情主将唯一标识
                heroID = 12011004, -- 主角
                pos    = DEFINE.left, -- 站左边
            },
            { -- 因为支持多个，所以这里多一层括号
                tag    = "Kagome",   -- 本剧情主将唯一标识
                heroID = 12011005, -- 主角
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
            text = "Đánh lui Sesshomaru, mọi người tiếp tục hành trình",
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
            text = "Vài ngày sau……",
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
            tag       = "Inuyasha", -- 谁说话，使用"主将出现"时配置的tag
            text      = "Kagome...món này ngon quá!",
            sound     = "214.mp3",
        },
    },
    {
        -- 说话
        talk = {
            tag       = "Kagome", -- 谁说话，使用"主将出现"时配置的tag
            text      = "Chỉ có cậu mới ăn ngon lành ở một nơi thế này thôi!",
            emotion = "3",
            sound     = "215.mp3",
        },
    },
    {
        heroOut = {
            {
                tag    = "Inuyasha",
            },
            {
                tag    = "Kagome",
            },
        },
    },
    {
        -- 主将出现(可多个)
        heroIn = {
            {
                tag    = "Myoga",
                heroID = 12011010,
                pos    = DEFINE.right, -- 站右边
            },
            {
                tag    = "Nhân Vật Chính",
                heroID = 0,
                pos    = DEFINE.left, -- 站右边
            },
        },
    },
    {
        -- 说话
        talk = {
            tag       = "Nhân Vật Chính", -- 谁说话，使用"主将出现"时配置的tag
            text      = "Ừ, ít ra cũng phải tìm nơi có thác nước hoặc hoa đẹp để thưởng thức bữa trưa chứ!",
            sound     = "216.mp3",
            sound1    = "2161.mp3",
        },
    },
    {
        -- 说话
        talk = {
            tag       = "Myoga", -- 谁说话，使用"主将出现"时配置的tag
            text      = "Nghe nói nơi Kagome ở có rất nhiều phương tiện độc đáo, nhìn chiếc xe đạp thôi mà ta cũng ngạc nhiên rồi!",
            sound     = "217.mp3",
        },
    },
    {
        heroOut = {
            {
                tag    = "Nhân Vật Chính",
            },
            {
                tag    = "Myoga",
            },
        },
    },
    {
        -- 主将出现(可多个)
        heroIn = {
            {
                tag    = "Shippo",
                heroID = 12012054,
                pos    = DEFINE.right, -- 站右边
            },
            {
                tag    = "Kagome",
                heroID = 12011005,
                pos    = DEFINE.left, -- 站右边
            },
        },
    },
    {
        -- 说话
        talk = {
            tag       = "Kagome", -- 谁说话，使用"主将出现"时配置的tag
            text      = "Ừ? Sao thế, đột nhiên trời bỗng tối vậy?",
            emotion = "10",
            sound     = "218.mp3",
        },
    },
    {
        -- 说话
        talk = {
            tag       = "Shippo", -- 谁说话，使用"主将出现"时配置的tag
            text      = "Trên người các ngươi……có Ngọc Tứ Hồn đúng không……",
            sound     = "219.mp3",
        },
    },
    {
        heroOut = {
            {
                tag    = "Kagome",
            },
        },
    },
    {
        -- 主将出现(可多个)
        heroIn = {
            {
                tag    = "Nhân Vật Chính",
                heroID = 0,
                pos    = DEFINE.left, -- 站右边
            },
        },
    },
    {
        -- 说话
        talk = {
            tag       = "Nhân Vật Chính", -- 谁说话，使用"主将出现"时配置的tag
            text      = "Trò gì đây……",
            emotion = "4",
            sound     = "220.mp3",
            sound1    = "2201.mp3",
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
