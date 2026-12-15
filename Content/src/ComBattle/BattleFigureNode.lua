--[[
    文件名：BattleFigureNode
	描述：动画对象，node中会附带很多信息
	创建人：luoyibo
	创建时间：2015.04.24
-- ]]

local BattleFigureNode = {}

--创建节点
--[[
	params:
		node 		BattleData中的node
		shadow 		有没有阴影
		shadowScale 阴影缩放
		progressBar 是否有进度条
		name 		是否显示名字
	return:
		node 		战斗用节点
--]]
function BattleFigureNode.create(params)
	if not params.node then
		return
	end

	require("ComBattle.SkeletonAnimation")
	params.node.figure = SkeletonAnimation.create({
        file = params.node.config.figure,

        scale = bd.BattleFigureScale,
        parent = params.node,
    })
    SkeletonAnimation.update({skeleton = params.node.figure, speed = bd.BattleSpeedOriginal, skin = bd.changeSkin()})
    BattleFigureNode.daiji({posId = params.node.config.idx})

    --params.node.figure:setDebugBBoxEnabled(true)
    params.node.figure:setMix("aida", "daiji", 0.1)
    params.node.figure:setMix("daiji", "aida", 0.1)

    params.node:setScale(bd.MinScale * (params.node.config.scale or 1))
    params.node.originalScale = params.node:getScale()

	-- 加载外部事件
	if params.node.figure:eventLoaded() == false then
		params.node.figure:clearEvent()
		if cc.FileUtils:getInstance():isFileExist(params.node.config.figure .. ".event") then
			local eventPath = cc.FileUtils:getInstance():fullPathForFilename(params.node.config.figure .. ".event")
			params.node.figure:loadEvent(eventPath)
		else
			local defaultEventPath = cc.FileUtils:getInstance():fullPathForFilename("hero_default" .. ".event")
			params.node.figure:loadEvent(defaultEventPath)
		end
	end


	if params.shadow then
		params.node.shadow = cc.Sprite:create("c_67.png")

		params.node.shadow:setScale((params.shadowScale or 1))
		params.node:addChild(params.node.shadow)
		params.node.shadow:setLocalZOrder(-1)
	end

	-- 设置是否翻转
	if params.node.config.idx > 6 then
		params.node.figure:setRotationSkewY(180)
	end

	--设置生命进度条
	if params.progressBar then
		--if not params.node.config.isBoss then
			require("ComBattle.BattleFigureBar"):setup(params.node)
		--else
		--	require("ComBattle.BattleFigureBar"):setupBoss(params.node)
		--end
	end

	--跟随人物的节点
	params.node.followNode = cc.Node:create()
	BattleData.battle.layer.plant:addChild(params.node.followNode , bd.PlantLayerZorder.eFollowNode)

	--设置伤害字体节点
	params.node.hurtLabel = require("ComBattle.BattleFigureLabel").new()
	params.node.followNode:addChild(params.node.hurtLabel , bd.FollowNodeZorder.eHurtLabel)
	params.node.hurtLabel:setScale(bd.MinScale)
	--boss的位置
	params.node.hurtLabel:setPosition(0 , 100*params.node.config.scale*bd.MinScale)

	params.node.head = params.node.figure:getBindingNode("root_head" , 0)
	if params.node.head then
		params.node.head:scheduleUpdateWithPriorityLua(function(time)
			if not params.node or tolua.isnull(params.node) or not params.node.followNode or tolua.isnull(params.node.followNode) then
				if params.node and params.node.head and not tolua.isnull(params.node.head) then
					params.node.head:unscheduleUpdate()
				end
				return
			end
			if params.node then
				local height = BattleFigureNode.getHeadHeight({node = params.node})
				local fix = params.node.config.scale * bd.MinScale * 50

				if params.node.config.figure == "hero_jiuyouzangmao" or params.node.config.figure == "hero_xueao" then
					fix = params.node.config.scale * bd.MinScale * 180
				elseif params.node.config.figure == "hero_maner" or params.node.config.figure == "hero_xiuluoniao" then
					fix = params.node.config.scale * bd.MinScale * 90
				elseif params.node.config.figure == "hero_jumo" then
					fix = params.node.config.scale * bd.MinScale * 90
				elseif params.node.config.figure == "hero_yuanguelu" then
					fix = params.node.config.scale * bd.MinScale * 190
				end

				--if not params.node.config.isBoss then
					if height then
						--生命进度条位置
						require("ComBattle.BattleFigureBar"):setPosition({node = params.node , position = cc.p(0 ,height + fix)})
					end
				--end

				--更新跟随节点位置
				local pos = params.node:getPosition3D()
				params.node.followNode:setPosition3D(pos)

				--更新生命显示位置
				--if not params.node.config.isBoss then
					params.node.hurtLabel:setPosition(cc.p(0 ,height + fix))
				--end
			end
		end, 0)
	end
	--初始化可见
	params.node.followNode.visible = true

	--设置除人物外的部件是否可见
	params.node.setView = function(target , value)
		if target.shadow then
			target.shadow:setVisible(value)
		end

		if target.zhuansheng then
			target.zhuansheng:setVisible(value)
		end

		require("ComBattle.BattleFigureBar"):viewBar({node = target ,value = value})

		if target.followNode then
			target.followNode.visible = value
			for i ,v in pairs(target.followNode:getChildren()) do
				if v ~= params.node.hurtLabel then
					v:setVisible(target.followNode.visible)
				end
			end
		end
		if target.rageEffect then
			target.rageEffect:setVisible(value)
			target.rageEffect2:setVisible(value)
		end
		if target.stateList then
			for i , v in pairs(target.stateList) do
				if v.node then
					v.node:setVisible(value)
				end
			end
		end
	end

	--设置名字是否可见
	params.node.setViewName = function(target , value)
		if BattleData:getNodeState(target.config.idx) == bd.BattleHeroState.eDead then
			return
		end
		if target.progressBar and target.progressBar.nameLabel then
			target.progressBar.nameLabel:setVisible(target:isVisible() and value)
		end
	end

	params.node.setNodeVisible = function(target , value)
		target:setVisible(value)
		target:setView(value)
	end

	--刷新技能状态
	params.node.refreshTouchEnable = function( target )
		local enableTouch = target.config.enableTouch
		local function check( ... )
			--战斗结束
			if BattleData.stage.BattleFinishValue then
				target.config.enableTouch = false
				return
			end

			--不能使用技能状态
			if not BattleData.battle.params.skill.state then
				target.config.enableTouch = false
				return
			end

			--正在放技能
			if target.config.skillStay then
				target.config.enableTouch = false
				return
			end

			--晕眩、沉默
			if BattleFigureNode.checkStun({posId = target.config.idx}) or
				BattleFigureNode.checkSilence({posId = target.config.idx}) then
				target.config.enableTouch = false
				return
			end

			--死亡
			if BattleData:getNodeState(target.config.idx) == bd.BattleHeroState.eDead then
				target.config.enableTouch = false
				return
			end

			--敌方成员
			if target.config.standType == bd.StandType.eEnemy then
				target.config.enableTouch = false
				return
			end

			--判断怒气是否足够
			if target.config.cRage < target.config.mRage/2 then
		        target.config.enableTouch = false
		        return
		    end

		    target.config.enableTouch = true
		end
		check()

		if target.config.enableTouch ~= enableTouch then
			if target.config.enableTouch then
		        require("ComBattle.BattleFigureNode").fullRage({posId = target.config.idx})
		    else
		        require("ComBattle.BattleFigureNode").normalRage({posId = target.config.idx})
		    end
		end
	end

    if params.node.config.DemonLv then
    	local valuelv = nil
    	local effect = nil
    	if HeroModel.items[params.node.config.heroId] then
    		valuelv = HeroModel.items[params.node.config.heroId].valueLv
    	end
    	if DemonModel.items[valuelv] and DemonModel.items[valuelv][params.node.config.DemonLv] then
    		effect = DemonModel.items[valuelv][params.node.config.DemonLv].demonSpecial
    	end
    	if effect and effect ~= "" then
    		local e = bd.addEffect({
		        effectName = effect,
		        animation = "animation" ,
		        loop = true,
		        parent = params.node.followNode,
		        position = cc.p(0, 0),
                endRelease = false,
                scale = bd.MinScale * (params.node.config.scale or 1),
		    })
    	end
    end

	return params.node
end

--[[
	params:
		node
	return:
		NULL
]]
function BattleFigureNode.getHeadHeight(params)
	if params.node and params.node.head then
		local pos_x , pos_y = params.node.head:getPosition()
		return pos_y * bd.BattleFigureScale * bd.MinScale * params.node.config.scale
	end
end

--挨打动作
--[[
	params:
		posId 	位置id
		callback 完成回调
	return:
		NULL
]]
function BattleFigureNode.aida(params)
	local function equalFloat(v1 , v2)
		return math.abs(v1 - v2) < 1e-4
	end
	local node = BattleData:findNodeByPos(params.posId)
	--待机和晕眩状态可以挨打
	if node and BattleData:getNodeState(params.posId) == bd.BattleHeroState.eNormal then
		local px , py = node:getPosition()
		local xy = bd.getBattlePos(node.config.idx)
		if equalFloat(px ,xy.x) and equalFloat(py, xy.y) then
			SkeletonAnimation.action({skeleton = node.figure , action = "aida" , loop = false ,
				completeListener = function(p)
			   		if params.callback then
			   			params.callback()
			   		end
			   	end
			})
		end
	end
end

--待机动作
--[[
	params:
		posId 	位置id
		force
	return:
		NULL
]]
function BattleFigureNode.daiji(params)
	local node = BattleData:findNodeByPos(params.posId)
	--正常状态才能待机
	if node then
		if BattleData.battle.allFinish then
			BattleFigureNode.win({posId = params.posId})
		elseif BattleFigureNode.checkStun({posId = params.posId}) then
			BattleFigureNode.yun({posId = params.posId})
		elseif BattleData:getNodeState(params.posId) == bd.BattleHeroState.eNormal then
			SkeletonAnimation.action({skeleton = node.figure , action = "daiji" , loop = true})
		else
			SkeletonAnimation.action({skeleton = node.figure , action = "daiji" , loop = true , delay = 0})
		end
	end
end

--晕眩动作
--[[
	params:
		posId 	位置id
	return:
		NULL
]]
function BattleFigureNode.yun(params)
	local node = BattleData:findNodeByPos(params.posId)
	--正在动作不能晕眩
	if node and BattleData:getNodeState(params.posId) ~= bd.BattleHeroState.eSkill then
		SkeletonAnimation.action({skeleton = node.figure , action = "yun" , loop = true})
	end
end

--胜利动作
--[[
	params:
		posId 	位置id
	return:
		NULL
]]
function BattleFigureNode.win( params )
	local node = BattleData:findNodeByPos(params.posId)
	--正在动作不能胜利
	if node and BattleData:getNodeState(params.posId) ~= bd.BattleHeroState.eSkill then
		SkeletonAnimation.action({skeleton = node.figure , action = "win" , loop = true})
	end
end

--死亡
--[[
	params:
		posId 	位置id
		callback
	return:
		NULL
]]
function BattleFigureNode.dead(params)
	local node = BattleData:findNodeByPos(params.posId)
	if not node then
		return
	end

    node:setView(false)
    --设置死亡状态
    BattleData:fixNodeState(params.posId , bd.BattleHeroState.eDead)
    node:refreshTouchEnable()

    SkeletonAnimation.action({skeleton = node.figure , action = "die" , loop = false ,
		completeListener = function(p)
			node.figure:runAction(cc.Spawn:create({
        		cc.FadeTo:create(0.5, 0)
        	}))
			local dead = bd.addEffect({
		        effectName = "effect_ui_siwangxiaoshi",
		        animation = "animation" ,
		        loop = false,
		        parent = node,
		        position = cc.p(0, -50),
                endRelease = true,
                scale = 1.2,
                speed = 0.7,
		        completeListener = function(trackIndex, loopCount)
		        	if params.callback then
		        		params.callback()
		        	end
		        end,
		    })
	   	end
	})
end

--怒气满的状态
--[[
	params:
		posId	位置id
	return:
		NULL
]]
function BattleFigureNode.fullRage(params)
	if BattleData.battle.layer.uiLayer and (not BattleData.battle.params.data.guider) then
		require("ComBattle.BattleControl"):fullRage(params.posId)
	end
	--[[local node = BattleData:findNodeByPos(params.posId)
	--已经死亡不用加怒气效果
	if node and not node.rageEffect and BattleData:getNodeState(params.posId) ~= bd.BattleHeroState.eDead and params.posId <= 6 then
        --前面的半圈
		node.rageEffect = bd.addEffect({
            effectName = "effect_tongyinujiman",
            --animation = "qian",
            loop = true,
            parent = node,
            scale = 0.5,
            position = cc.p(0 , 0),
            zorder = -1,
        })

        --前面的半圈
		node.rageEffect2 = bd.addEffect({
            effectName = "effect_tongyinujiman",
            animation = "huo",
            loop = true,
            parent = node,
            scale = 0.85,
            position = cc.p(0 , 0),
            zorder = 1,
        })
	end--]]
end

--正常怒气状态
--[[
	params:
		posId	位置id
	return:
		NULL
]]
function BattleFigureNode.normalRage(params)
	if BattleData.battle.layer.uiLayer and (not BattleData.battle.params.data.guider) then
		require("ComBattle.BattleControl"):normalRage(params.posId)
	end
	--[[local node = BattleData:findNodeByPos(params.posId)
	if node then
		if node.rageEffect then
			node.rageEffect:removeFromParent()
			node.rageEffect = nil

			node.rageEffect2:removeFromParent()
			node.rageEffect2 = nil
		end
	end--]]
end

--击败怒气效果
--[[
	params:
		posId
		rage
	return:
		NULL
]]
function BattleFigureNode.killAddRage(params)
	if params.posId and params.rage then
		local node = BattleData:findNodeByPos(params.posId)
		if node then
			--显示击败文字
			--node.hurtLabel:killAddRage({delta = params.rage})
			--进度条
			BattleFigureNode.changeAction({
	            idx = params.posId,
	            rp = params.rage,
	        })
		end
	end
end

--检查当前目标是否在晕眩状态
--[[
	params:
		posId
	return:
		bool
]]
function BattleFigureNode.checkStun(params)
	local node = BattleData:findNodeByPos(params.posId)
	if node then
		if node.stateList then
			return require("ComBattle.BattleStateAction"):checkStun(node)
		end
	end
	return false
end

--检查当前目标是否在沉默
--[[
	params:
		posId
	return:
		bool
]]
function BattleFigureNode.checkSilence(params)
	local node = BattleData:findNodeByPos(params.posId)
	if node then
		if node.stateList then
			return require("ComBattle.BattleStateAction"):checkSilence(node)
		end
	end
	return false
end

--生命怒气变换
--[[
	params:
		idx
		hp 		生命变化
		rp 		怒气变化
		effect 	生命特效
		isView
	return:
		NULL
]]
function BattleFigureNode.changeAction(params)
	if params.isView == nil then
		params.isView = true
	end
	require("CSCommon.FightEnum")
	if params.rp then
	    --修改缓存数据
	    BattleData:fixValue(params.idx , FightEnum_FightAttr.rp ,params.rp)
	    if BattleData:findNodeByPos(params.idx) then
	    	BattleData:findNodeByPos(params.idx):refreshTouchEnable()
	    end
	end
	if params.hp then
    	--修改缓存的数据
    	BattleData:fixValue(params.idx , FightEnum_FightAttr.hp ,params.hp)
    end

    local node = BattleData:findNodeByPos(params.idx)
    if node and node.progressBar  then
    	--刷新攻击者怒气和生命进度条
		require("ComBattle.BattleFigureBar"):rageAction({node = node , delta = params.rp})
		require("ComBattle.BattleFigureBar"):hpAction({node = node , delta = params.hp})
	end

	if node and node.bossBar then
		--刷新boss血条
		require("ComBattle.BattleFigureBar"):rageBossAction({node = node , delta = params.rp})
		require("ComBattle.BattleFigureBar"):hpBossAction({node = node , delta = params.hp})
	end

	--显示生命文字
	if node and params.isView and node.hurtLabel then
		node.hurtLabel:lableAction({delta = params.hp , type = params.effect})
	end
end

--受伤动作
--[[
	params:
		posId 	位置id
	return:
		NULL
]]
function BattleFigureNode.hurt(params)
	local node = BattleData:findNodeByPos(params.posId)
	if node then
		SkeletonAnimation.action({skeleton = node.figure , action = "shoushang" , loop = true})
	end
end

return BattleFigureNode