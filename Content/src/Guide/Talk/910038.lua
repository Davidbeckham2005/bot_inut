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
            file = "jg.mp3",
        },
    },
    {
        -- 切换地图
        map = {
            file = "sl.jpg",  -- 地图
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
                tag    = "Kikyo",   -- 本剧情主将唯一标识
                heroID = 12011003, -- 主角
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
            tag       = "Kikyo", -- 谁说话，使用"主将出现"时配置的tag
            text      = "Inuyasha……50 năm trước, sao ngươi phản bội ta……",
            emotion = "2",
            sound     = "353.mp3",
        },
    },
    {
        -- 说话
        talk = {
            tag       = "Inuyasha", -- 谁说话，使用"主将出现"时配置的tag
            text      = "Cái gì?",
            emotion = "2",
            sound     = "354.mp3",
        },
    },
    {
        -- 说话
        talk = {
            tag       = "Kikyo", -- 谁说话，使用"主将出现"时配置的tag
            text      = "Ngươi từng nói muốn trở thành người, ta tin ngươi.",
            sound     = "355.mp3",
        },
    },
    {
        -- 说话
        talk = {
            tag       = "Kikyo", -- 谁说话，使用"主将出现"时配置的tag
            text      = "Khi ta mang Ngọc Tứ Hồn đi tìm ngươi, ngươi đánh ta trọng thương, cướp đi Ngọc Tứ Hồn!!!",
            emotion = "2",
            sound     = "356.mp3",
        },
    },
    {
        -- 说话
        talk = {
            tag       = "Inuyasha", -- 谁说话，使用"主将出现"时配置的tag
            text      = "Kikyo, ta không hề phản bội ngươi!",
            emotion = "2",
            sound     = "357.mp3",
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
            tag       = "Kikyo", -- 谁说话，使用"主将出现"时配置的tag
            text      = "Là ta quá ngốc! Đã có lúc ta lại muốn sống cùng ngươi cả đời này……",
            emotion = "7",
            sound     = "358.mp3",
        },
    },
    {
        -- 说话
        talk = {
            tag       = "Kikyo", -- 谁说话，使用"主将出现"时配置的tag
            text      = "Ta hận ngươi, nếu ngươi còn sống, ta sẽ không thể hồi sinh!",
            emotion = "7",
            sound     = "359.mp3",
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
