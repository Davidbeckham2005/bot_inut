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
            file = "xy.jpg",  -- 地图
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
                tag    = "Urasue",   -- 本剧情主将唯一标识
                heroID = 12012034, -- 主角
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
            tag       = "Urasue", -- 谁说话，使用"主将出现"时配置的tag
            text      = "Giống Kikyo quá! Cô gái này có mang linh hồn của Kikyo!",
            emotion = "6",
            sound     = "334.mp3",
        },
    },
    {
        -- 说话
        talk = {
            tag       = "Nhân Vật Chính", -- 谁说话，使用"主将出现"时配置的tag
            text      = "Kagome, cẩn thận!",
            emotion = "2",
            sound     = "335.mp3",
            sound1    = "3351.mp3",
        },
    },
    {
        heroOut = {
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
                pos    = DEFINE.left, -- 站右边
            },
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
            tag       = "Kagome", -- 谁说话，使用"主将出现"时配置的tag
            text      = "A...! Thả ta ra!",
            emotion = "9",
            sound     = "336.mp3",
        },
    },
    {
        -- 说话
        talk = {
            tag       = "Urasue", -- 谁说话，使用"主将出现"时配置的tag
            text      = "Linh hồn không dễ mà có được, sao lại dễ dàng bỏ qua!",
            emotion = "6",
            sound     = "337.mp3",
        },
    },
    {
        -- 说话
        talk = {
            tag       = "Urasue", -- 谁说话，使用"主将出现"时配置的tag
            text      = "Ta phải làm cho Kikyo hồi sinh! Giúp ta tìm Ngọc Tứ Hồn!",
            sound     = "338.mp3",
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
            text      = "Hồi sinh?!",
            emotion = "2",
            sound     = "339.mp3",
        },
    },
    {
        -- 说话
        talk = {
            tag       = "Urasue", -- 谁说话，使用"主将出现"时配置的tag
            text      = "Hihihi……Mình chơi với người gốm nào!",
            emotion = "6",
            sound     = "340.mp3",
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
