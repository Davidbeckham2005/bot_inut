-- design resolution 按照 IPhone 的屏幕大小做
CONFIG_SCREEN_WIDTH  = 1136
CONFIG_SCREEN_HEIGHT = 640


-- sina
local SinaWeibo = {
appName = "SinaWeibo",
appKey= "2191887514",
appSecret= "bd04a1ffc83d07151db417d8257005fc",
redirectUri= "https://api.weibo.com/oauth2/default.html",
}

-- tencent
local TencentWeibo = {
appName= "TencentWeibo",
appKey= "801373665",
appSecret= "ec5dc114d77ea5d544d1af204d46dd5e",
redirectUri= "http://m.jiaodong.net",
}

-- wechat
local WechatMoments = {
appName= "WechatMoments",
appKey= "wx1b4314c4cfb4239b",
appSecret= "cd9310057b24795579b7ff4c7ed542f8",
redirectUri= "",
}

-- qzone
local QZone = {
appName= "QZone",
appKey= "100497289",
appSecret= "3373fc627de22237a075dd1a0b4757e2",
redirectUri= "",
}

-- facebook
local Facebook = {
appName= "Facebook",
appKey= "",
appSecret= "",
redirectUri= "",
}


-- IOS 渠道配置信息
iPhoneSdkInfo = {
-- ios官方 PartnerID=101
[1001] = {
GameCfg = "Channel=MQKK|LoginKey=a0482eaf-14e8-4a65-950e-864214f62da5|Version=120",
ShareCfg = {Facebook,},
},
-- 同步推  PartnerID=113
[113] = {
GameCfg="Channel=TBT|LoginKey=7221818C-BD20-6659-6A6D-4A6FD71FD2A5|Version=100",
ShareCfg = {SinaWeibo, WechatMoments,},
},
-- 海马    PartnerID=118
[118] = {
GameCfg="Channel=HM|LoginKey=BC64B140-024B-7312-8112-080C81B14CC3|Version=100",
ShareCfg = {SinaWeibo, WechatMoments,},
},
-- XY     PartnerID=116
[116] = {
GameCfg="Channel=XY|LoginKey=BCCC8E89-3205-3D44-D094-290C1440EDEF|Version=100",
ShareCfg = {SinaWeibo, WechatMoments,},
},
-- 快用    PartnerID=115
[115] = {
GameCfg="Channel=KY|LoginKey=A345F5C5-BB94-56B5-C1A6-F17D5D9817EE|Version=100|UserCenter=true|ThirdLogo1=ThirdLog1.png",
ShareCfg = {SinaWeibo, WechatMoments,},
},
-- PP     PartnerID=112
[112] = {
GameCfg="Channel=PP|LoginKey=C0FCE500-CCB9-FEFA-1D7E-D9EB41FAAF31|Version=100|UserCenter=true",
ShareCfg = {SinaWeibo, WechatMoments,},
},
-- ITools PartnerID=111
[111] = {
GameCfg="Channel=ITOOLS|LoginKey=4BDB3E1E-A302-A617-7620-5FD2A9E8C4DE|Version=100",
ShareCfg = {},
},
-- 百度91  PartnerID=114
[114] = {
GameCfg="Channel=91|LoginKey=89F5E9C3-4CB1-7748-5064-4E46EEA525AA|Version=100",
ShareCfg = {SinaWeibo, WechatMoments,},
},
-- 爱思    PartnerID=117
[117] = {
GameCfg="Channel=AS|LoginKey=FD3A29F4-6024-6FBD-F3A3-906A03994991|Version=100|UserCenter=true",
ShareCfg = {SinaWeibo, WechatMoments,},
},
-- i苹果 PartnerID=120
[120] = {
GameCfg="Channel=iapple|LoginKey=88091C8A-8399-53ED-F3DE-57E414C452C6|Version=100",
ShareCfg = {SinaWeibo, WechatMoments,},
},
-- 360 ios
[119] = {
GameCfg = "Channel=ios360|LoginKey=86B30EB6-4EC2-88F3-B747-119FD207034F|Version=100",
ShareCfg = {},
},
-- 台湾黑桃
[1121] = {
GameCfg = "Channel=HT|LoginKey=1d7f0abf-7822-4c68-a18a-48522680cfdf|Version=100",
ShareCfg = {},
},
[100] = {
GameCfg = "Channel=VN|LoginKey=1d7f0abf-7822-4c68-a18a-48522680cfdf|Version=100",
ShareCfg = {},
},
}
