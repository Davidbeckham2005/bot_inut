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
            file = "btgs.jpg",  -- 地图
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
                tag    = "Bà Kaede",   -- 本剧情主将唯一标识
                heroID = 12011012, -- 主角
                pos    = DEFINE.right, -- 站左边
            },
            { -- 因为支持多个，所以这里多一层括号
                tag    = "Inuyasha",   --剧情主将唯一标识
                heroID = 12011004, -- 主角
                pos    = DEFINE.left, -- 站左边
            },
            -- {  -- 第二个
            --     ...
            -- }
        },
    },
    {
        -- 打字机
        typer = {
            tag  = "line2",
            text = "Sau khi Sesshomaru rời khỏi",
            size = 35,
            y    = 420,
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
            text = "Inuyasha sợ mất đi Kagome, đưa cô ấy trở về hiện tại……",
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
            text      = "Ui đau quá, ngươi không thể nhẹ tay chút sao?",
            emotion = "4",
            sound     = "469.mp3",
        },
    },
    {
        -- 说话
        talk = {
            tag       = "Bà Kaede", -- 谁说话，使用"主将出现"时配置的tag
            text      = "Xem thần sắc của ngươi, vết thương chắc không trở ngại gì nhỉ.",
            sound     = "470.mp3",
        },
    },
    {
        heroOut = {
            {
                tag    = "Inuyasha",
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
            text      = "Từ lúc Kikyo hồi sinh, ta luôn nghĩ đến một việc……Năm đó gây ra sự hiểu lầm giữa Inuyasha và Kikyo, có lẽ...",
            sound     = "471.mp3",
            sound1    = "4711.mp3",
        },
    },
    {
        -- 说话
        talk = {
            tag       = "Bà Kaede", -- 谁说话，使用"主将出现"时配置的tag
            text      = "Có thể liên quan đến 'người đó'.",
            sound     = "472.mp3",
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
            text      = "Người đó'?",
            emotion = "5",
            sound     = "473.mp3",
        },
    },
    {
        -- 说话
        talk = {
            tag       = "Bà Kaede", -- 谁说话，使用"主将出现"时配置的tag
            text      = "Một người tên là 'Nhện Quỷ', Kikyo từng cứu hắn.",
            sound     = "474.mp3",
        },
    },
    {
        heroOut = {
            {
                tag    = "Inuyasha",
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
            text      = "Nhện Quỷ?",
            sound     = "475.mp3",
            sound1    = "4751.mp3",
        },
    },
    {
        -- 说话
        talk = {
            tag       = "Bà Kaede", -- 谁说话，使用"主将出现"时配置的tag
            text      = "Các ngươi theo ta.",
            sound     = "476.mp3",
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
