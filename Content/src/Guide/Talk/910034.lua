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
            file = "nt.jpg",  -- 地图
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
                tag    = "Bà Kaede",   -- 本剧情主将唯一标识
                heroID = 12011012, -- 主角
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
            tag       = "Bà Kaede", -- 谁说话，使用"主将出现"时配置的tag
            text      = "Inuysha……Mọi người đã trở về……Urasue đã cướp đi linh cốt của Kikyo……",
            emotion = "9",
            sound     = "329.mp3",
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
            tag       = "Inuyasha", -- 谁说话，使用"主将出现"时配置的tag
            text      = "Cái gì?!",
            emotion = "5",
            sound     = "330.mp3",
        },
    },
    {
        heroOut = {
            {
                tag    = "Bà Kaede",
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
        },
    },
    {
        -- 说话
        talk = {
            tag       = "Myoga", -- 谁说话，使用"主将出现"时配置的tag
            text      = "50 năm trước tự tay phong ấn Inuyasha, là Kikyo bị trọng thương mà mất?",
            emotion = "2",
            sound     = "331.mp3",
        },
    },
    {
        -- 说话
        talk = {
            tag       = "Myoga", -- 谁说话，使用"主将出现"时配置的tag
            text      = "Urasue cần Linh Cốt của cô ấy làm gì?",
            emotion = "2",
            sound     = "332.mp3",
        },
    },
    {
        heroOut = {
            {
                tag    = "Myoga",
            },
        },
    },
    {
        -- 主将出现(可多个)
        heroIn = {
            {
                tag    = "Bà Kaede",
                heroID = 12011012,
                pos    = DEFINE.right, -- 站右边
            },
        },
    },
    {
        -- 说话
        talk = {
            tag       = "Bà Kaede", -- 谁说话，使用"主将出现"时配置的tag
            text      = "Yêu bà đó có bí mật đen tối, chúng ta phải giành lại Linh Cốt!",
            sound     = "333.mp3",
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
