--[[
    文件名：BattleLoadingLayer
	描述：战斗场景的资源加载界面
	创建人：luoyibo
	创建时间：2015.05.06
-- ]]

local BattleLoadingLayer = class("BattleLoadingLayer", function()
    local layer = cc.Layer:create()
    local function onNodeEvent(event)
        if "enter" == event then
            if layer.onEnter then
                layer:onEnter()
            end
        elseif ("enterTransitionFinish" == event) and (layer.onEnterTransitionFinish) then
            layer:onEnterTransitionFinish()
        end
    end
    layer:registerScriptHandler(onNodeEvent)
    return layer
end)

--资源加载界面
--[[
	params:
		callback	完成回调
	return:
		NULL
]]
function BattleLoadingLayer:ctor(params)
	self.params = params
end

function BattleLoadingLayer:onEnter()
	--背景
	local bgList = {
		"loading01.jpg",
        "loading02.jpg",
        "loading03.jpg",
	}

    local rand = math.random(1,#bgList)
	local sprite = cc.Sprite:create(bgList[rand])
	sprite:setScaleX(bd.AutoScaleX)
    sprite:setScaleY(bd.AutoScaleY)
	sprite:setPosition(bd.cx , bd.cy)
	self:addChild(sprite)
end

function BattleLoadingLayer:onEnterTransitionFinish()
	local tips = {
		TR("人物重生返还培养人物的全部资源，请放心培养你的人物"),
        TR("寻宝免战时间可以叠加，但寻宝其他玩家会清除所有免战时间"),
        TR("紫色宝物可炼化成为精华石，用于精炼其他紫色宝物"),
        TR("每天完成日常任务可得到大量经验哦，升级如飞，根本停不下来"),
        TR("让你的上阵人物和小伙伴之间存在更多的羁绊，战力上涨更快"),
        TR("勇闯金库雇佣的佣兵还可以额外为你的人物提供基情搭配哦"),
        TR("人物进阶到6开场就可释放怒气技能，先发制人"),
        TR("寻宝不仅可以获得经验，还能获得装备提升实力"),
        TR("会员等级越高，装备强化暴击的范围越高，金币用不完，你值得拥有"),
        TR("会员2级就可以购买成长计划，超划算呢，数学老师教过我的"),
        TR("决斗挑战失败可以查看对方阵容哦，知己知彼，百战不殆"),
        TR("妖王来袭可获得大量宝贵道具，千万不要放跑一个"),
        TR("关卡达到对应星数，就可领取丰厚宝箱奖励，别忘了哦"),
        TR("挑战关卡技能自由释放，妈妈再也不用担心我无聊的挂机"),
        TR("加入厉害的公会，勇闯金库会轻松很多，土豪我们做朋友吧"),
        TR("斗武大会每次都会随机分组，山中无老虎，猴子称霸王哦"),
        TR("好友分享和邀请也能拿奖励，你不是一个人在战斗"),
        TR("好友可以互赠耐力，越多越好，相逢何必曾相识"),
        TR("妖王来袭打不过？没关系，全服邀战帮你速度解决妖王"),
        TR("勇闯金库难度大？去神将招募试试吧，大神带你轻松通关"),
        TR("宝箱是个好东西，装备，宝物，钻石样样有"),
        TR("冒险托管打不过？试试手动操作"),
        TR("主角套进阶到10就可以升品，不需要合成哦"),
        TR("释放技能的时候，怒气越多，伤害就越高"),
	}

	--文字描述
    local string = tips[math.random(1 , #tips)]

    -- 背景框
    -- local lineSprite1 = cc.Sprite:create("zd_txtbg.png")
    -- lineSprite1:setPosition(cc.p(bd.cx, 50*bd.AutoScaleY))
    -- lineSprite1:setScaleX(1.5)
    -- self:addChild(lineSprite1)

	local percentLabel = bd.createLabel({
		--font = _FONT_PANGWA,
        text = string,
        size = (22)*bd.MinScale,
        x = bd.cx,
        y = 50*bd.AutoScaleY,
		align = cc.TEXT_ALIGNMENT_CENTER,
        valign = cc.VERTICAL_TEXT_ALIGNMENT_CENTER,
        --color = cc.c3b(255,255,100),
        needShadow = true,
        --outlineColor = ColorList.ccOutline,
    })
    self:addChild(percentLabel)

    --创建进度条
	self.progress = require("Common.ProgressBar").new({
		bgImage = "c_55.png",
		barImage = "c_56.png",
		currValue = 0,
		maxValue = 100,
		needLabel = true,
		font = "Arial",
		color = cc.c3b(255,255,100),
	})
	self.progress:setScaleY(1.2)
    self.progress:setAnchorPoint(cc.p(0.5, 0.5))
    self.progress:setPosition(cc.p(bd.cx, 100*bd.AutoScaleY))
    self:addChild(self.progress)
    self.progress:setScaleX(bd.MinScale)
    self.progress:setScaleY(bd.MinScale)

    --浮标
   --  self.progressTag = cc.Sprite:create("l_5.png")
   --  local offset = self.progressTag:getContentSize().width/2*bd.MinScale + self.progress.mSize.width/2*bd.MinScale
   --  self.progressTag:setPosition(cc.p(bd.cx - offset, 110*bd.AutoScaleY))
   --  self.progressTag:setScale(bd.MinScale)
  	-- self:addChild(self.progressTag, 10)
  	-- self.progressTag:runAction(cc.RepeatForever:create(cc.Sequence:create({
  	-- 	cc.MoveBy:create(0.5 , cc.p(0 , 20)),
  	-- 	cc.MoveBy:create(1 , cc.p(0 , -40)),
  	-- 	cc.MoveBy:create(0.5 , cc.p(0 , 20)),
  	-- })))
	
    --延迟一帧开始加载
    performWithDelay(self, function ( ... )
    	--清理缓存
    	--cc.Director:getInstance():purgeCachedData()

    	--加载资源
    	--cc.SpriteFrameCache:getInstance():addSpriteFrames("effect_ui_skill_display.plist" , "effect_ui_skill_display.png")

    	if BattleData.battle.params.data.guider then
    		--剧情加载
    		self:guider_start()
    	else
    		--开始加载
    		self:start()
    	end
    end, 0)
end

--刷新进度条
function BattleLoadingLayer:updateProgress()
	self.progress:setMaxValue(100)
	self.progress:setCurrValue(self.current / self.total * 100)

	--local pStart = bd.cx - self.progress.mSize.width/2*bd.MinScale - self.progressTag:getContentSize().width/2*bd.MinScale
	--local pEnd = bd.cx + self.progress.mSize.width/2*bd.MinScale + self.progressTag:getContentSize().width/2*bd.MinScale
	--更新浮标位置
	--self.progressTag:setPosition(cc.p(self.current/self.total * (pEnd - pStart) + pStart, 110*bd.AutoScaleY))
end

--加载spine资源
function BattleLoadingLayer:loadSpineRes( file )
	--dump("加载文件"..file)
	return skeletonCache_insert(file..".skel" , file..".atlas" , 1 , SkeletonFileType.SP_FILETYPE_BINARY)
end

--加载音效文件
function BattleLoadingLayer:loadAudio(file)
	cc.SimpleAudioEngine:getInstance():preloadEffect(file)
end

--加载图片
function BattleLoadingLayer:loadPic(file)
	cc.Director:getInstance():getTextureCache():addImage(file)
end

function BattleLoadingLayer:convertHeroFile(list , heroFile)
	for i , v in pairs(heroFile) do
		bd.addListSingle(list , v)
	end
end

function BattleLoadingLayer:convertSkillFile(list , audioList , picList, skillFile)
	for i , v in pairs(skillFile) do
		local tmpFile = bd.getSkillConfigFileName(v)
		if tmpFile then
			BattleData:loadEffectRes(tmpFile)
			if BattleData.game.effectConfig[tmpFile] then
				local config = BattleData.game.effectConfig[tmpFile].res
				if config then
					for p , q in pairs(config) do
						bd.addListSingle(list , q)
					end
				end
				local audio = BattleData.game.effectConfig[tmpFile].audio
				if audio then
					for p , q in pairs(audio) do
						bd.addListSingle(audioList , q)
					end
				end
			end
		end
        local skillName = bd.getSkillNamePic(v)
        if skillName and skillName ~= "" then
            bd.addListSingle(picList , "ui/"..skillName..".png")
        end
	end
end

function BattleLoadingLayer:convertCommonFile(list , audioList , picList)
	local spineList = {
        --buff
        "effect_buff_busi",
        "effect_buff_qingchufumianzhuangtai",
        "effect_buff_siwang",
        "effect_buff_tongyichufa",
        "effect_buff_wudi",
        "effect_buff_jiagongjiafang",
        "effect_buff_zhongdu",
        "effect_buff_chenmo",
        "effect_buff_xuanyun",
        "effect_buff_huifushengming",
        "effect_buff_zengjianuqi",
        --skill
        "effect_buff_tongyinujichufa",
        "effect_zitiqieping",
        "effect_ui_shifang",
        "effect_ui_siwangxiaoshi",
        "effect_flashCamera",
        "effect_zitiqieping_ziti1",
        "effect_zitiqieping_ziti2",
        "effect_zitiqieping_ziti3",
        "effect_zitiqieping_ziti4",
        "effect_zitiqieping_ziti5",
        "effect_zitiqieping_ziti6",
	}
	for i , v in pairs(spineList) do
		bd.addListSingle(list , v)
	end

	local audio = {
		--"effect_c_nujichufa.mp3",
	}
	for i , v in pairs(audio) do
		bd.addListSingle(audioList , v)
	end

	local pic = {
		-- "ef_c_67.png",
		-- "ef_di.png",
		-- "kong_01.png",
  --       "kong_a.png",
  --       "kong_e.png",
        -- "zd_34.png",
        -- "zd_35.png",
        -- "zd_36.png",
        -- "zd_03.png",
        -- "zd_02.png",
        -- "zd_01.png",
	}
	for i , v in pairs(pic) do
		bd.addListSingle(picList , v)
	end

    if BattleData.battle.data then
    	for i , v in pairs(BattleData.battle.data) do
    		if v.petData then
    			if v.petData.friendsPets then
    				bd.addListSingle(list , v.petData.friendsPets.pic)
    			end
    			if v.petData.enemyPets then
    				bd.addListSingle(list , v.petData.enemyPets.pic)
    			end
    		end
    	end
    end
end

function BattleLoadingLayer:convertAudioFile(audioList , heroIdList)
	-- 播放技能音效
    for i, v in ipairs(heroIdList) do
        local sound = bd.getSkillSoundByHeroId(v)
        if sound then
			bd.addListSingle(audioList , sound)
        end
    end
end

function BattleLoadingLayer:initValue( ... )
	--需要初始化的人物列表
	local heroFile = {}
	for i , v in pairs(BattleData.battle.data) do
		for p ,q in pairs(v.heros) do
			bd.addListSingle(heroFile , q.figurePic)
		end
	end
	--dump(heroFile)

	--需要初始化的技攻列表
	local skillFile = {}
	for i , v in pairs(BattleData.battle.data) do
		for p , q in pairs(v.heros) do
			bd.addListSingle(skillFile,q:getRAID())
		end
	end

	--需要初始化的普攻列表
	for i , v in pairs(BattleData.battle.data) do
		for p , q in pairs(v.heros) do
			bd.addListSingle(skillFile,q:getNAID())
		end
	end
	--dump(skillFile)

	--需要初始化的音效文件
	local heroIdList = {}
	for i ,v in pairs(BattleData.battle.data) do
		for p , q in pairs(v.heros) do
			bd.addListSingle(heroIdList , q:getHeroID())
		end
	end

	return heroFile , skillFile , heroIdList
end

function BattleLoadingLayer:loadingSpineRes(fileList , audioList , picList , callback)
	local budgetMs = _G.__INU_NATIVE_CPP__ and 8.0 or 4.0
	local function circle()
		local started = _G.__host_now_ms and _G.__host_now_ms()
		local processed = 0
		local function overBudget()
			if processed == 0 then return false end
			if started and _G.__host_now_ms then
				return (_G.__host_now_ms() - started) >= budgetMs
			end
			return processed >= 4
		end

		for i , v in pairs(fileList) do
			self:loadSpineRes(v)
			fileList[i] = nil
			self.current = self.current + 1
			processed = processed + 1
			if overBudget() then
				self:updateProgress()
				performWithDelay(self , function( ... )
					circle()
				end , 0)
				return
			end
		end

		for i ,v in pairs(audioList) do
			self:loadAudio(v)
			audioList[i] = nil
			self.current = self.current + 1
			processed = processed + 1
			if overBudget() then
				self:updateProgress()
				performWithDelay(self , function( ... )
					circle()
				end , 0)
				return
			end
		end

		for i ,v in pairs(picList) do
			self:loadPic(v)
			picList[i] = nil
			self.current = self.current + 1
			processed = processed + 1
			if overBudget() then
				self:updateProgress()
				performWithDelay(self , function( ... )
					circle()
				end , 0)
				return
			end
		end

		self:updateProgress()
		performWithDelay(self, function ( ... )
			if callback then
				callback()
			end
		end , 0)
	end
	circle()
end

--开始加载
function BattleLoadingLayer:start( ... )
	--开始转化格式
	require("CSCommon.ServerInterface")
	local v1 , v2 ,v3 = ConvertDataToBattleData(BattleData.battle.params.data)
	bd.convertNameFromServer(v1)
	BattleData.battle.data = v1
	BattleData.stage.challenge = v2
	BattleData.stage.treasureId = v3

	local heroFile , skillFile , heroIdList = self:initValue()

	local audioList = {}
	local loadingList = {}
	local picList = {}
	self:convertHeroFile(loadingList , heroFile)
	self:convertSkillFile(loadingList , audioList , picList , skillFile)
	self:convertAudioFile(audioList , heroIdList)
	self:convertCommonFile(loadingList , audioList , picList)

	--统计总共的步数
	self.total = #loadingList + #audioList + #picList
	self.current = 0
	self:updateProgress()

	--加载人物资源
	local tmpList = clone(loadingList)
	local tmpList1 = clone(audioList)
	self:loadingSpineRes(loadingList  , audioList, picList , function( ... )
		if self.params.callback then
			self.params.callback(self , tmpList , tmpList1)
		end
	end)
end

----------------------------------------------------------------------

function BattleLoadingLayer:guider_start()
	local heroFile , skillFile , heroIdList = require("ComBattle.BattleGuider"):initValue()

	local audioList = {}
	local loadingList = {}
	local picList = {}
	self:convertHeroFile(loadingList , heroFile)

	local device = IPlatform:getInstance():getConfigItem("OldDevice")
	if not (device ~= nil and device == "1") then
		--第一场战斗不加载技能资源
        self:convertAudioFile(audioList , heroIdList)
		self:convertSkillFile(loadingList , audioList , picList , skillFile)
		self:convertCommonFile(loadingList , audioList , picList)
        require("ComBattle.BattleGuider"):loadRes(loadingList , audioList , picList)
	end

	require("ComBattle.BattleGuider"):convertGuiderFormation()

	--统计总共的步数
	self.total = #loadingList + #audioList + #picList
	self.current = 0
	self:updateProgress()
	--加载人物资源
	local tmpList = clone(loadingList)
	local tmpList1 = clone(audioList)
	self:loadingSpineRes(loadingList , audioList , picList , function( ... )
		if self.params.callback then
			self.params.callback(self , tmpList , tmpList1)
		end
	end)
end

----------------------------------------------------------------------

function BattleLoadingLayer:releaseSpineRes(fileList)
	if fileList then
		for i , v in pairs(fileList) do
			skeletonCache_delete(v..".skel")
		end
	end
end

function BattleLoadingLayer:releaseAudioRes(audioList)
	if audioList then
		for i , v in pairs(audioList) do
			cc.SimpleAudioEngine:getInstance():unloadEffect(v)
		end
	end
end

return BattleLoadingLayer
