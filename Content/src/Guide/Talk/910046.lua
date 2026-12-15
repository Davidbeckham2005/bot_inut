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
            file = "xz.jpg",  -- 地图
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
            tag       = "Kagome", -- 谁说话，使用"主将出现"时配置的tag
            text      = "Ai da? Nenju trên tay hắn, thì ra là phong ấn Phong Huyệt tay phải. Lúc nãy là hắn tự phong ấn Phong Huyệt đó.",
            emotion = "10",
            sound     = "417.mp3",
        },
    },
    {
        -- 说话
        talk = {
            tag       = "Nhân Vật Chính", -- 谁说话，使用"主将出现"时配置的tag
            text      = "Xem ra không phải người xấu. Này, sao ngươi muốn có Ngọc Tứ Hồn",
            sound     = "418.mp3",
            sound1    = "4181.mp3",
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
                tag    = "Miroku",
                heroID = 12011006,
                pos    = DEFINE.right, -- 站右边
            },
        },
    },
    {
        -- 说话
        talk = {
            tag       = "Miroku", -- 谁说话，使用"主将出现"时配置的tag
            text      = "Ta thu thập Ngọc Tứ Hồn, tìm một kẻ là Naraku để tiêu diệt.",
            sound     = "419.mp3",
        },
    },
    {
        -- 说话
        talk = {
            tag       = "Miroku", -- 谁说话，使用"主将出现"时配置的tag
            text      = "Yêu quái này thay đổi hình dạng để đánh lừa, Phong Huyệt tay phải của ta, là do hắn nguyền rủa mà ra.",
            emotion = "2",
            sound     = "420.mp3",
        },
    },
    {
        -- 说话
        talk = {
            tag       = "Miroku", -- 谁说话，使用"主将出现"时配置的tag
            text      = "Phong Huyệt này mỗi năm sẽ một lớn, cách duy nhất hóa giải phong ấn, chính là tiêu diệt Naraku.",
            emotion = "2",
            sound     = "421.mp3",
        },
    },
    {
        heroOut = {
            {
                tag    = "Miroku",
            },
        },
    },
    {
        -- 主将出现(可多个)
        heroIn = {
            {
                tag    = "Inuyasha",
                heroID = 12011004,
                pos    = DEFINE.right, -- 站右边
            },
        },
    },
    {
        -- 说话
        talk = {
            tag       = "Inuyasha", -- 谁说话，使用"主将出现"时配置的tag
            text      = "Đợi đã...Ngươi nói Naraku có thể thay đổi hình dạng? Chẳng lẽ hiểu lầm giữa ta và Kikyo...",
            emotion = "2",
            sound     = "422.mp3",
        },
    },
    {
        -- 说话
        talk = {
            tag       = "Nhân Vật Chính", -- 谁说话，使用"主将出现"时配置的tag
            text      = "Có khả năng là do Naraku đang phá đám!",
            emotion = "2",
            sound     = "423.mp3",
            sound1    = "4231.mp3",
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
