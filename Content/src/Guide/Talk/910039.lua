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
                pos    = DEFINE.right, -- 站左边
            },
            { -- 因为支持多个，所以这里多一层括号
                tag    = "Nhân Vật Chính",   -- 本剧情主将唯一标识
                heroID = 0, -- 主角
                pos    = DEFINE.left, -- 站左边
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
            tag       = "Inuyasha", -- 谁说话，使用"主将出现"时配置的tag
            text      = "Kikyo, ngươi muốn đi đâu?!",
            emotion = "2",
            sound     = "369.mp3",
        },
    },
    {
        -- 说话
        talk = {
            tag       = "Nhân Vật Chính", -- 谁说话，使用"主将出现"时配置的tag
            text      = "Linh hồn Kikyo mang đầy hận thù, cơ thể được tạo ra từ xương và bùn đất từ ngôi mộ. Năm đó đã xảy ra chuyện gì?",
            sound     = "370.mp3",
            sound1    = "3701.mp3",
        },
    },
    {
        -- 说话
        talk = {
            tag       = "Inuyasha", -- 谁说话，使用"主将出现"时配置的tag
            text      = "Lúc đó ta cho rằng nhờ hỗ trợ của Ngọc Tứ Hồn để thành người, cùng Kikyo sống qua ngày.",
            emotion = "2",
            sound     = "371.mp3",
        },
    },
    {
        -- 说话
        talk = {
            tag       = "Inuyasha", -- 谁说话，使用"主将出现"时配置的tag
            text      = "Đến đúng ngày hẹn, Kikyo suýt chút là tiêu diệt ta rồi.",
            emotion = "2",
            sound     = "372.mp3",
        },
    },
    {
        -- 说话
        talk = {
            tag       = "Inuyasha", -- 谁说话，使用"主将出现"时配置的tag
            text      = "Cho nên ta tấn công Thôn Kaede, tính cướp Ngọc Tứ Hồn……Sau đó bị Kikyo phong ấn……",
            emotion = "2",
            sound     = "373.mp3",
        },
    },
    {
        -- 说话
        talk = {
            tag       = "Nhân Vật Chính", -- 谁说话，使用"主将出现"时配置的tag
            text      = "Vừa nãy Kikyo nói năm xưa ngươi phản bội ả",
            sound     = "374.mp3",
            sound1    = "3741.mp3",
        },
    },
    {
        -- 说话
        talk = {
            tag       = "Inuyasha", -- 谁说话，使用"主将出现"时配置的tag
            text      = "Ừ……Sao lại thành như vậy? Chuyện gì đã xảy ra?",
            emotion = "2",
            sound     = "375.mp3",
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
