--[[
filename: Guide.TalkView.Define.lua
description: TalkView常量定义
date: 2016.05.06
author: 杨科
email:  h3rvgo@gmail.com
-- ]]

local DEF = {}

TalkView.DEF = DEF

-- 人物位置
DEF.left  = 1          -- 人物对话站左边
DEF.right = 2          -- 人物对话站右边

-- 天气效果
DEF.snow    = 1        -- 下雪
DEF.rain    = 2        -- 下雨
DEF.sunny   = 3        -- 阳光
DEF.firefly = 4        -- 萤火虫

-- 抖动强度
DEF.shake1 = 1         -- 轻微
DEF.shake2 = 2         -- 强烈

-- 表情
DEF.normal = 1
DEF.angry = 2          -- 生气
DEF.mad   = 3          -- 抓狂
DEF.hurt  = 4          -- 受伤

return DEF
