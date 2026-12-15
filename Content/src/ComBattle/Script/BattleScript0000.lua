local delaytime = 0.5
local BattleScript = {
-----------打百足妖妇战斗
	map = "xiagu",
	guider = true,
	hero = {
		[11] = {
			cHP = 8000,
			mHP = 8000,
			cRP = 50,
			figureName = "hero_boss_baizuyaofu",
			normalId = {1001072},
			skillId = {1002072},
			scale = 1.7,
			name = TR("百足妖妇"),
		},
		[12] = {
			cHP = 25000,
			mHP = 30000,
			cRP = 100,
			figureName = "hero_boss_baozoubaizhuyaofu",
			normalId = {1001072},
			skillId = {1002072},
			scale = 2,
			name = TR("百足妖妇"),
		},
		[1] = {
			cHP = 8000,
			mHP = 8000,
			cRP = 75,
			figureName = "hero_gewei",
			normalId = {1001009},
			skillId = {1002009},
			scale = 1,
			name = TR("戈薇"),
		},
		[2] = {
			cHP = 5000,
			mHP = 5000,
			cRP = 75,
			figureName = "hero_quanyecha",
			normalId = {1001008},
			skillId = {1002008},
			scale = 1,
			name = TR("犬夜叉"),
		},
		[3] = {
			cHP = 8000,
			mHP = 8000,
			cRP = 75,
			figureName = "hero_fengnaonao",
			normalId = {1001009},
			skillId = {1001007},
			scale = 1,
			name = TR("枫姥姥"),
		},
		[4] = {------------list01(改成玩家选择形象)
			formationId = 1,--主角默认显示在阵容1号位
            scale       = 1,
		},
	},
	formation = {
		[8] = 11,
		[3] = 2,
		[1] = 4,
		[4] = 3,
		[6] = 1,
	},
	action = {
            {
            music = {--加载音乐
                file = "zd.mp3",
            },
        },
		-----对话1
		{
            message = {
                messageId = 930001,
            },
        },
        {
			chat = {
				delay = 5.33,
				content = TR("真痛快，全身充满了妖力！!"),
				type = 1,
				pos = 8,
                sound = "106.mp3",
			},
		},
		{
			delay = {
				time = 5.33,
			},
		},
		{
			fight = {
				fromPos = 3,
				skillId = 1001008,
				rage = 25,
				affect = {
					{
						toPos = 8,
						hp = -1724,
						rage = 0,
						effect = 4,
					},
				},
				dead = {},
			},
		},
		{
			delay = {
				time = 0.3,
			},
		},
		{
			fight = {------------------list02
				fromPos = 1,
				skillId = "pugong",
				rage = 25,
				affect = {
					{
						toPos = 8,
						hp = -1236,
						rage = 0,
						effect = 3,
					},
				},
				dead = {},
			},
		},
				{
			delay = {
				time = 0.3,
			},
		},
		{
			fight = {
				fromPos = 4,
				skillId = 1001009,
				rage = 25,
				affect = {
					{
						toPos = 8,
						hp = -1724,
						rage = 0,
						effect = 3,
					},
				},
				dead = {},
			},
		},
				{
			delay = {
				time = 0.3,
			},
		},
		{
			fight = {
				fromPos = 6,
				skillId = 1001009,
				rage = 25,
				affect = {
					{
						toPos = 8,
						hp = -1724,
						rage = 0,
						effect = 4,
					},
				},
				dead = {},
			},
		},
		{
			delay = {
				time = 0.5,
			},
		},
		{
			fight = {
				fromPos = 8,
				skillId = 1001072,
				rage = 25,
				affect = {
					{
						toPos = 1,
						hp = -1,
						rage = 0,
						effect = 2,
					},
					{
						toPos = 3,
						hp = -2328,
						rage = 0,
						effect = 2,
					},
					{
						toPos = 4,
						hp = -2515,
						rage = 0,
						effect = 2,
					},
					{
						toPos = 6,
						hp = -2332,
						rage = 0,
						effect = 2,
					},
				},
				dead = {},
			},
		},
		{
			delay = {
				time = 1,
			},
		},
		----对话2
		{
            message = {
                messageId = 930002,
            },
        },
		-- {
		-- 	chat = {
		-- 		delay = 3.19,
		-- 		content = TR("什麼？！这妖妇的力量怎么会这么强！!"),
		-- 		type = 2,
		-- 		pos = 3,
		-- 		sound = "audio/guide/p_0001.mp3",
		-- 	},
		-- },
		-- {
		-- 	delay = {
		-- 		time = 1,
		-- 	},
		-- },
		-- {
		-- 	chat = {
		-- 		delay = 3.19,
		-- 		content = TR("呵呵呵呵……四魂之玉的力量果然强大啊！!"),
		-- 		type = 2,
		-- 		pos = 8,
		-- 		sound = "audio/guide/p_0001.mp3",
		-- 	},
		-- },
		-------妖妇变身 差变身特效
		 {
            shake = {
                time = 10,
                duration = 0.08,
                directionX = 40,
                directionY = 40,
                directionZ = 10,
            },
        },
         {
            shake = {
                time = 10,
                duration = 0.08,
                directionX = 40,
                directionY = 40,
                directionZ = 10,
            },
        },
         {
            shake = {
                time = 10,
                duration = 0.08,
                directionX = 40,
                directionY = 40,
                directionZ = 10,
            },
        },
		{
			aout = {
				posId = 8,
				time = 0.8,
				type = 8,
			},
		},
		 {
            shake = {
                time = 10,
                duration = 0.08,
                directionX = 40,
                directionY = 40,
                directionZ = 10,
            },
        },
         {
            shake = {
                time = 10,
                duration = 0.08,
                directionX = 40,
                directionY = 40,
                directionZ = 10,
            },
        },
         {
            shake = {
                time = 10,
                duration = 0.08,
                directionX = 40,
                directionY = 40,
                directionZ = 10,
            },
        },
		{
			ain = {
				heroId = 12,
				posId = 8,
				time = 0.1,
				type = 8,
			},
		},
		 {
            shake = {
                time = 10,
                duration = 0.08,
                directionX = 40,
                directionY = 40,
                directionZ = 10,
            },
        },
         {
            shake = {
                time = 10,
                duration = 0.08,
                directionX = 40,
                directionY = 40,
                directionZ = 10,
            },
        },
		{
			effect = {
	            file = "hero_boss_baozoubaizhuyaofu",
	            animation = "shang",
	            pos = 1,
	            loop = true,
	        }
		},
		{
			effect = {
	            file = "hero_boss_baozoubaizhuyaofu",
	            animation = "xia",
	            pos = 1,
	            loop = true,
	        }
		},
		 {
            shake = {
                time = 10,
                duration = 0.08,
                directionX = 40,
                directionY = 40,
                directionZ = 10,
            },
        },
         {
            shake = {
                time = 10,
                duration = 0.08,
                directionX = 40,
                directionY = 40,
                directionZ = 10,
            },
        },
         {
            shake = {
                time = 10,
                duration = 0.08,
                directionX = 40,
                directionY = 40,
                directionZ = 10,
            },
        },
        		{
			delay = {
				time = 1.5,
			},
		},
		{
			chat = {
				delay = 4.26,
				content = TR("……觉悟吧，你们这些臭小鬼！"),
				type = 2,
				pos = 8,
                sound = "109.mp3",
			},
		},
		 {
            shake = {
                time = 10,
                duration = 0.08,
                directionX = 40,
                directionY = 40,
                directionZ = 10,
            },
        },
         {
            shake = {
                time = 10,
                duration = 0.08,
                directionX = 40,
                directionY = 40,
                directionZ = 10,
            },
        },
		{
			delay = {
				time = 4.26,
			},
		},
				{
			fight = {
				fromPos = 8,
				skillId = 1002072,
				rage = -100,
				affect = {
					{
						toPos = 1,
						hp = -1,
						rage = 25,
						effect = 2,
					},
					{
						toPos = 3,
						hp = -2277,
						rage = 25,
						effect = 2,
					},
					{
						toPos = 4,
						hp = -3491,
						rage = 25,
						effect = 2,
					},
					{
						toPos = 6,
						hp = -2735,
						rage = 25,
						effect = 2,
					},
				},
				dead = {},
			},
		},
		{
			delay = {
				time = 1,
			},
		},
		{
			chat = {
				delay = 2.01,
				content = TR("该结束了！臭老妖婆！"),
				type = 2,
				pos = 3,
                sound = "110.mp3",
			},
		},
		{
			delay = {
				time = 2.01,
			},
		},
		----新手引导释放技能
		{
			skill = {
				pos = {1,3,4,6},
				skillguide = 2,
	            content = "Khi đầy Nộ, nhấn vào ảnh đại diện để thi triển tuyệt kỹ!",
	            --sound = "9801.mp3",
			},
		},
		{
			fight = {
				fromPos = 3,
				skillId = 1002008,
				rage = -100,
				affect = {
					{
						toPos = 8,
						hp = -10436,
						rage = 0,
						effect = 2,
					},
				},
				dead = {},
			},
		},
		{
			fight = {
				fromPos = 1,
				skillId = "nuji",
				rage = -100,
				affect = {
					{
						toPos = 8,
						hp = -7243,
						rage = 0,
						effect = 2,
					},
				},
				dead = {},
			},
		},
		{
			fight = {
				fromPos = 6,
				skillId = 1002009,
				rage = -100,
				affect = {
					{
						toPos = 8,
						hp = -9027,
						rage = 0,
						effect = 2,
					},
				},
				dead = {},
			},
		},
		{
			fight = {
				fromPos = 4,
				skillId = 1001007,
				rage = -100,
				affect = {
					{
						toPos = 8,
						hp = -8853,
						rage = 0,
						effect = 2,
					},
				},
				dead = {8},
			},
		},
		{
			clearEffect = true,
		},
		{
			delay = {
				time = 2,
			},
		},
		{
            message = {
                messageId = 930003,
            },
        },
	},
}
return BattleScript