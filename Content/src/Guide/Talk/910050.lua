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
            file = "wx.mp3",
        },
    },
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
                tag    = "Inuyasha",   -- 本剧情主将唯一标识
                heroID = 12011004, -- 主角
                pos    = DEFINE.left, -- 站左边
            },
            { -- 因为支持多个，所以这里多一层括号
                tag    = "Miroku",   -- 本剧情主将唯一标识
                heroID = 12011006, -- 主角
                pos    = DEFINE.right, -- 站左边
            },
            -- {  -- 第二个
            --     ...
            -- }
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
            tag       = "Miroku", -- 谁说话，使用"主将出现"时配置的tag
            text      = "……Không ngờ hắn dùng cách này để phong ấn Phong Huyệt của ta.",
            emotion = "4",
            sound     = "450.mp3",
        },
    },
    {
        -- 说话
        talk = {
            tag       = "Inuyasha", -- 谁说话，使用"主将出现"时配置的tag
            text      = "Hừ!",
            emotion = "4",
            sound     = "451.mp3",
        },
    },
    {
        heroOut = {
            {
                tag    = "Inuyasha",
            },
            {
                tag    = "Miroku",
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
            {
                tag    = "Sesshomaru",
                heroID = 12012005,
                pos    = DEFINE.right, -- 站右边
            },
        },
    },
    {
        -- 说话
        talk = {
            tag       = "Sesshomaru", -- 谁说话，使用"主将出现"时配置的tag
            text      = "Hừ……Đao này, cuối cùng cũng thuộc về Sesshomaru ta!",
            emotion = "9",
            sound     = "452.mp3",
        },
    },
                                {
                        -- 抖动
                        shake = {
                            type = DEFINE.shake1,
                        }
    },
    {
        -- 说话
        talk = {
            tag       = "Nhân Vật Chính", -- 谁说话，使用"主将出现"时配置的tag
            text      = "Cái gì...Sesshomaru nhờ sự hỗ trợ của cánh tay để có được Thiết Toái Nha!",
            emotion = "2",
            sound     = "453.mp3",
            sound1    = "4531.mp3",
        },
    },
    {
        heroOut = {
            {
                tag    = "Sesshomaru",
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
        },
    },
    {
        -- 说话
        talk = {
            tag       = "Kagome", -- 谁说话，使用"主将出现"时配置的tag
            text      = "Inuyasha!",
            emotion = "2",
            sound     = "454.mp3",
        },
    },
    {
        -- 说话
        talk = {
            tag       = "Nhân Vật Chính", -- 谁说话，使用"主将出现"时配置的tag
            text      = "Thiết Toái Nha ở trong tay của Sesshomaru, Inuyasha không phải đối thủ của hắn, hãy mau đến giúp nào!",
            emotion = "2",
            sound     = "455.mp3",
            sound1    = "4551.mp3",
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
