--[[
    文件名: PetDetailViewLayer.lua
    描述: 战宠详情view
    创建人: wangzhi
    创建时间: 2016.11.15
-- ]]

-- 按钮tag
local OperateBtnTag = {
    eUpBtn     = 11,    --更换按钮
    eTalentBtn = 12,    --天赋按钮
    eRepBtn    = 13,    --更换按钮
    eSkillBtn  = 14,    --技能按钮
}

local PetDetailViewLayer = class("PetDetailViewLayer", function(params)
    return CCLayerExtend.extend(require("Common.ModalColorLayer").new({
        bgImage       = "c_25.jpg",
        closeBtnImage = "c_15.png",
        title         = TR("宠物信息"),
        showPlayerAttrs = {ResourcetypeSub.eDiamond, ResourcetypeSub.eGold},
      }))
end)

--[[
-- 参数 params 中各项为: 
	{
        ModelId/Id 二选1传入, 优先判断有无Id
        Id: 实例id
        ModelId: 模型id
        petInfo: 宠物详细信息 查看他人阵容中的宠物时传入

        slotIndex: 当前选中阵容插槽id

        needUpBtn: 是否需要升级按钮
        needTalentBtn: 是否需要天赋按钮
        needRepBtn: 是否需要更换按钮
        needSkillBtn: 是否需要技能按钮
        RepFunc: 更换宠物回调
        closeCallback: 关闭回调
	}
]]
function PetDetailViewLayer:ctor(params)
    -- 
    self.mParams        = params
    self.mParamsPetId   = params.Id
    self.mParamsPetInfo = params.petInfo
    self.mParamsModelId = params.ModelId

    self.mRepFunc = params.needRepBtn and params.RepFunc

    self:setUI()

    -- 注册onExit函数
    self:registerScriptHandler(function (event)
        if "exit" == event then
            if params.closeCallback then
                params.closeCallback(params.needRepBtn)
            end
        end
    end)
end

function PetDetailViewLayer:setUI()
    local bgSprite = self.mBgSprite
    self.mBgSize   = bgSprite:getContentSize()

    -- 战宠详情背景
    self.mLabelBackSprite = ui.newSprite("bb_2.png")
        :setAnchorPoint(cc.p(1, 0))
        :setPosition(self.mBgSize.width - 38, 90)
    self.mBgSprite:addChild(self.mLabelBackSprite)

    self.mLabelBackSize = self.mLabelBackSprite:getContentSize()

    -- 前往获取
    local btn = ui.newButton({
        normalImage = "c_7.png",
        text        = TR("前往获取"),
        position    = cc.p(self.mBgSize.width * 0.23, 50),
        clickAction = function()
            print("前往获取")
            game.replaceScene(require("Pet.PetTeamHuntScene").new())
        end})
    bgSprite:addChild(btn)

    -- 宠物详情
    self:showPetDetail()
end

-- 展示详情
function PetDetailViewLayer:showPetDetail()
    local bottomHeight = 30 
    local petId      = self.mParamsPetId or EMPTY_ENTITY_ID                                -- 战宠实例id
    local petInfo    = (petId~=EMPTY_ENTITY_ID and not(self.mParamsPetInfo)) and 
                        NetworkResData:getPet(petId) or self.mParamsPetInfo                -- 战宠实例信息
    if not petInfo and petId ~= EMPTY_ENTITY_ID then
        local slotInfos = NetworkResData:getFormationInfo(true).SlotInfos or {}
        for _, s in pairs(slotInfos) do
            if s.Pet and type(s.Pet) == "table" and s.Pet.Id == petId then
                petInfo = s.Pet
                break
            end
        end
    end
    local petModelId = (petInfo and petInfo.ModelId) or self.mParamsModelId                -- 战宠模型id
    local petConfig  = petModelId and PetModel.items[petModelId]                           -- 战宠配置
    if not petConfig then
        return
    end
    local petAttr    = (petInfo and PetHelper.getPetAttrs({petInfo=petInfo})) or
                        PetHelper.getPetBaseAttrs(petModelId)                              -- 战宠属性
    -- 宠物大图框（复用节点，从培养界面返回时不再叠加创建新节点）
    local cardNode = self.mCardNode
    if tolua.isnull(cardNode) then
        cardNode = require("Common.CardNode").new({isBigCard=true, isTouchEnabled=false})
        cardNode:setPosition(cc.p(self.mBgSize.width * 0.23, self.mBgSize.height * 0.5))
        self.mBgSprite:addChild(cardNode)
        self.mCardNode = cardNode
    end
    local showAttrs = petInfo and {CardShowAttr.eLevel, CardShowAttr.eLayer,
                CardShowAttr.eQuality, CardShowAttr.eName, CardShowAttr.eBorder, CardShowAttr.eStar}
                or {CardShowAttr.eQuality, CardShowAttr.eName, CardShowAttr.eStar, CardShowAttr.eBorder}
    
    cardNode:setCardData(
        {
            isBigCard       = true,
            resourceTypeSub = ResourcetypeSub.ePet,
            modelId         = petModelId,
            cardShowAttrs   = showAttrs,
            instanceData    = petInfo or {},
        }
    )

    self:reloadBottomBtn(petId, petConfig)

	-- 创建详情列表
	--[[
	params:
	    Table params:
	    {
	        size    : 显示页面的大小,
	        anchor  : scrollView的锚点,
	        position: scrollView的位置,
	    }
	return：
	    scrollView：返回scrollView
	]]--
	local function createPetDetailViewLayer(params)
		-- 处理传递进来的数据
    	local contentHeight, nodeList = 0, {}

    	-- 创建基础属性
	    local subNode_1 = self:createPetNature({petAttr=petAttr})
	    table.insert(nodeList, subNode_1)

	    -- 创建技能属性
	    local subNode_2 = self:createPetSkill({petInfo=petInfo, petConfig=petConfig})
	    table.insert(nodeList, subNode_2)

	    -- 创建天赋属性
	    local subNode_3 = self:createPetTalent({petInfo=petInfo, petConfig=petConfig})
	    table.insert(nodeList, subNode_3)

	    -- 创建战宠简介
	    local subNode_4 = self:createPetIntro({petConfig=petConfig})
	    table.insert(nodeList, subNode_4)

	    -- 创建listView
	    local listView = ccui.ListView:create()
	    listView:setDirection(ccui.ScrollViewDir.vertical)
	    listView:setBounceEnabled(true) -- 设置弹力
	    listView:setGravity(ccui.ListViewGravity.centerVertical) -- 设置重力
	    listView:setItemsMargin(15) -- 改变两个cell之间的边界
	    listView:setContentSize(params.size)

	    -- 将node添加到scrollView上
	    for i,node in ipairs(nodeList) do
	        node:setPosition(0, 0)
	        listView:pushBackCustomItem(node)
	    end
	    -- 设置位置和锚点
	    if (params.anchor) then
	        listView:setAnchorPoint(params.anchor)
	    end
	    if (params.position) then
	        listView:setPosition(params.position)
	    end

	    return listView
	end

	-- 判断scrollView是否存在，创建scrollView
    if self.mPetScrollView ~= nil then
        self.mPetScrollView:removeFromParent()
        self.mPetScrollView = nil
    end
    self.mPetScrollView = createPetDetailViewLayer({
        size     = cc.size(self.mLabelBackSize.width, self.mLabelBackSize.height - bottomHeight - 30),
        anchor   = cc.p(0.5, 0),
        index    = self.mIndex,
        position = cc.p(320, bottomHeight),
    })
    self.mLabelBackSprite:addChild(self.mPetScrollView)
end

-- 创建底部按钮 需传入战宠实例id 战宠配置
function PetDetailViewLayer:reloadBottomBtn(petId, petConfig)
    local petInfo = NetworkResData:getPet(petId)

	local upBtn     = self.mBgSprite:getChildByTag(OperateBtnTag.eUpBtn)      -- 升级按钮
	local talentBtn = self.mBgSprite:getChildByTag(OperateBtnTag.eTalentBtn)  -- 天赋按钮
	local repBtn    = self.mBgSprite:getChildByTag(OperateBtnTag.eRepBtn)     -- 更换按钮
    local skillBtn  = self.mBgSprite:getChildByTag(OperateBtnTag.eSkillBtn)   -- 技能按钮

	-- 删除重建
	if upBtn     then self.mBgSprite:removeChildByTag(OperateBtnTag.eUpBtn, true) end
	if talentBtn then self.mBgSprite:removeChildByTag(OperateBtnTag.eTalentBtn, true) end
	if repBtn    then self.mBgSprite:removeChildByTag(OperateBtnTag.eRepBtn, true) end
    if skillBtn  then self.mBgSprite:removeChildByTag(OperateBtnTag.eSkillBtn, true) end

	local btnInfos  = {} --按钮的创建信息

    -- 升级按钮
    if self.mParams.needUpBtn then
        table.insert(btnInfos, {
            normalImage = "c_8.png",
            text        = TR("升 级"),
            btnTag      = OperateBtnTag.eUpBtn,
            clickAction = function()
                print("升级页面")
                local layer = require("Pet.PetTrainLayer").new({
                    petId    = petId,
                    callBack = handler(self, self.showPetDetail)
                    })
                self:addChild(layer)
            end,
        })
    end

    -- 天赋按钮
    if self.mParams.needTalentBtn then
        table.insert(btnInfos, {
            normalImage = "c_8.png",
            text        = TR("天 赋"),
            btnTag      = OperateBtnTag.eTalentBtn,
            clickAction = function()
                if petConfig.quality>=6 then
                    print("天赋页面")
                    local layer = require("Pet.PetTrainLayer").new({
                        petId=petId, 
                        selectTag=2, 
                        callBack = handler(self, self.showPetDetail)
                        })
                    self:addChild(layer)
                else
                    ui.showFlashView({parent = self, text = TR("蓝色以上品质战宠才有天赋系统")})  
                end
            end,
        })
    end

    -- 技能按钮
    if self.mParams.needSkillBtn then
        table.insert(btnInfos, {
            normalImage = "c_8.png",
            text        = TR("技 能"),
            btnTag      = OperateBtnTag.eSkillBtn,
            clickAction = function()
                print("技能顺序")
                local layer = require("Pet.PetSkillOrderLayer").new({
                    callBack = function()
                        self:showPetDetail()
                    end
                    })
                self:addChild(layer)
            end,
        })
    end

    -- 去更换
    if self.mParams.needRepBtn then
        table.insert(btnInfos, {
            normalImage = "c_8.png",
            text        = TR("更 换"),
            btnTag      = OperateBtnTag.eRepBtn,
            clickAction = function()
                self.mRepFunc()
                dump(self.mRepFunc, "self.mRepFunc")
                self:removeFromParent()
            end,
        })
    end

    -- 根据按钮信息table中的数据创建按钮
    local btnStartPosX = 800 - (#btnInfos - 1) / 2 * 160
    for index, item in ipairs(btnInfos) do
        item.position = cc.p(btnStartPosX + (index - 1) * 160, 50)

        local tempBtn = ui.newButton(item)
        self.mBgSprite:addChild(tempBtn, 0, item.btnTag)

        if item.btnTag == OperateBtnTag.eTalentBtn then
            if petInfo and PetHelper.ifPetCanStep(petInfo) then
                local tempSize   = tempBtn:getContentSize()
                local tempSprite = ui.createBubble({needFlash=true})
                tempSprite:setPosition(tempSize.width * 0.9, tempSize.height * 0.8)
                tempBtn:addChild(tempSprite)
            end
        end
    end
end

--[[
params:
    Table params:
    {
        petConfig  : 战宠配置,
        petAttr    : 战宠属性,
    }
return：
	ccui.Layout
]]--
function PetDetailViewLayer:createPetNature(params)
    local height = 0
    local petConfig, petAttr = params.petConfig, params.petAttr
    local itemList = {}
    -- 创建layout
    local custom_item = ccui.Layout:create()

    -- 标题
    local titleSprite = self:createTitleSprite(TR("基本属性"))
    local titleSize   = titleSprite:getContentSize()
    custom_item:addChild(titleSprite)

    -- 属性
    local attrs    = {Fightattr.eAP, Fightattr.eDEF, Fightattr.eHP}
    local labelHeight = 0
    for index, attr in ipairs(attrs) do
        local attrLabel = ui.newLabel({
            text        = string.format("%s%s:%s+%d", ColorList.black, FightattrName[attr], ColorList.red, petAttr[attr]),
        })
        table.insert(itemList, attrLabel)
        custom_item:addChild(attrLabel)

        labelHeight = attrLabel:getContentSize().height
    end

    -- 分割线
    local tmpSprite = cc.Sprite:create("c_19.png"):setScale(0.9)
    local tmpSpriteHeght = tmpSprite:getContentSize().height
    custom_item:addChild(tmpSprite)

    -- 设置大小
    height = titleSize.height+labelHeight+tmpSpriteHeght+40
    custom_item:setContentSize(cc.size(620, height))
    -- 设置位置
    titleSprite:setPosition(cc.p(210, height)):setAnchorPoint(cc.p(0, 1))
    for i = 1, #itemList do
        local item = itemList[i]
        local x = 100 + ((i - 1) / 3) * 560
        local y = height - titleSize.height - 40
        item:setPosition(cc.p(x, y))
    end
    tmpSprite:setPosition(300, 0)

    return custom_item
end

--[[
params:
    Table params:
    {
    	petInfo    : 战宠实例信息
        petConfig  : 战宠配置
    }
return：
	ccui.Layout
]]--
function PetDetailViewLayer:createPetSkill(params)
	local height = 0
	local petInfo, petConfig = params.petInfo, params.petConfig
    -- 创建layout
    local custom_item = ccui.Layout:create()

    -- 标题
    local titleSprite = self:createTitleSprite(TR("技能属性"))
    local titleSize   = titleSprite:getContentSize()
    custom_item:addChild(titleSprite)

    -- 技能面板
    local skillNode = cc.Node:create()
    custom_item:addChild(skillNode)
    
    -- 技能图标
    local skillIcon = PetHelper.createPetSkillIcon(petConfig.ID)
    skillNode:addChild(skillIcon)

    -- 技能名字
    local skillNameLabel = ui.newLabel({
        text        = petConfig.skillName,
        color       = ColorList.ccPurple,
        size        = 28,
        anchorPoint = cc.p(0, 0.5),
    })
    skillNode:addChild(skillNameLabel)

    -- 第几回合释放
    local skillOrdLabel
    if petInfo then 
        local petSkillOrd = PetHelper.getPetskillOrd(petInfo.Id)
        if petSkillOrd ~= 0 then
            skillOrdLabel = ui.newLabel({
                text        = string.format(TR("[第%d回合后释放]"), petSkillOrd),
                size        = 22,
                color       = ColorList.ccRed,
                anchorPoint = cc.p(0, 0.5)
                })
            skillNode:addChild(skillOrdLabel)
        end
    end

    -- 非实例时赋值buffId
    local buffId
    if not petInfo then
    	local relation = PetExtraBuffRelation.items[petConfig.ID]
        if relation and relation[0] then
            buffId = relation[0].buffIDs
        end
    end

    -- 技能介绍
    local skillIntroLabel = ui.newLabel({
        text        = petInfo and PetHelper.getPetSkillDes(petInfo) or PetHelper.getPetSkillDes({ModelId=petConfig.ID, BuffId=buffId}),
        color       = ColorList.ccBlack,
        anchorPoint = cc.p(0, 0.5),
        dimensions  = cc.size(390, 0)
    })
    skillNode:addChild(skillIntroLabel)

    -- 分割线
    local tmpSprite = cc.Sprite:create("c_19.png"):setScale(0.9):setPosition(300, 0)
    custom_item:addChild(tmpSprite)

    -- 设置面板大小
    local nodeSize = cc.size(620, skillNameLabel:getContentSize().height
    	+ skillIntroLabel:getContentSize().height 
    	+ 50)
    skillNode:setContentSize(nodeSize)

   	-- 设置位置
   	skillIcon:setPosition(cc.p(nodeSize.width*0.15, nodeSize.height*0.5))
   	skillNameLabel:setPosition(cc.p(nodeSize.width*0.25, nodeSize.height*0.8))
    if skillOrdLabel then skillOrdLabel:setPosition(cc.p(nodeSize.width*0.52, nodeSize.height*0.8)) end
   	skillIntroLabel:setPosition(cc.p(nodeSize.width*0.25, nodeSize.height*0.4))

    -- 设置大小
    height = titleSize.height+nodeSize.height
    custom_item:setContentSize(cc.size(620, height))
    -- 设置位置
    titleSprite:setPosition(cc.p(300, height)):setAnchorPoint(cc.p(0.5, 1))
    skillNode:setAnchorPoint(cc.p(0.5, 1))
    skillNode:setPosition(cc.p(320, height-titleSize.height))

    return custom_item
end

--[[
params:
    Table params:
    {
        petInfo    : 战宠实例信息,
        petConfig  : 战宠配置,
    }
return：
	ccui.Layout
]]--
function PetDetailViewLayer:createPetTalent(params)
	local height = 0
	local petInfo, petConfig = params.petInfo, params.petConfig
    -- 创建layout
    local custom_item = ccui.Layout:create()

    -- 标题
    local titleSprite = self:createTitleSprite(TR("天赋属性"))
    local titleSize   = titleSprite:getContentSize()
    custom_item:addChild(titleSprite)

    local function createTalentNode()
    	local node = cc.Node:create()

    	if not petInfo or not petInfo.TalentInfoList or next(petInfo.TalentInfoList) == nil then
    		local introLabel = ui.newLabel({
		        text        = TR("暂未激活任何天赋"),
		        color       = ColorList.ccBlue,
		    })
            node:addChild(introLabel)

		    local introLabelSize = introLabel:getContentSize()
		    local nodeSize       = cc.size(620, introLabelSize.height+40)
		    node:setContentSize(nodeSize)
		    introLabel:setPosition(cc.p(nodeSize.width*0.5, nodeSize.height*0.5))

		    return node
    	end

        -- 天赋列表
        local listHeight = 0   -- 列表高度
        local rowHeight  = 60  -- 单行高度
        for k, t in ipairs(petInfo.TalentInfoList) do
            -- 天赋描述信息
            local talentIntro = PetHelper.getPetTalentIntroduce({petInfo=petInfo, talentId=t.TalentID})

            -- 天赋+n
            local numLabel = ui.newLabel({
                color = ColorList.ccBlack,
                text  = string.format(TR("天赋+%s"), k),
                anchorPoint = cc.p(0, 1),
            })
            node:addChild(numLabel, 0, t.TalentID)

            -- 天赋描述
            local introLabel = ui.newLabel({
                color = ColorList.ccBlack,
                text  = talentIntro,
                anchorPoint = cc.p(0, 1),
                dimensions  = cc.size(400, 0)
            })
            node:addChild(introLabel, 0, t.TalentID+1000)

            -- 列表高度
            listHeight = listHeight+rowHeight
        end

        -- 设置大小
        local nodeSize = cc.size(620, listHeight)
        node:setContentSize(nodeSize)

        -- 设置位置
        for k, t in ipairs(petInfo.TalentInfoList) do
            local tag_1, tag_2 = t.TalentID, t.TalentID+1000

            node:getChildByTag(tag_1):setPosition(cc.p(nodeSize.width*0.1, listHeight-rowHeight*(k-1)))
            node:getChildByTag(tag_2):setPosition(cc.p(nodeSize.width*0.3, listHeight-rowHeight*(k-1)))
        end

        return node
    end

    -- 天赋列表
    local talentNode = createTalentNode()
    custom_item:addChild(talentNode)

    -- 分割线
    local tmpSprite = cc.Sprite:create("c_19.png"):setScale(0.9):setPosition(300, 0)
    custom_item:addChild(tmpSprite)
    
    -- 设置大小
    height = titleSize.height+talentNode:getContentSize().height+20
    custom_item:setContentSize(cc.size(620, height))
    -- 设置位置
    titleSprite:setPosition(cc.p(300, height)):setAnchorPoint(cc.p(0.5, 1))
    talentNode:setAnchorPoint(cc.p(0.5, 1))
    talentNode:setPosition(cc.p(310, height-titleSize.height-20))

    return custom_item
end

--[[
params:
    Table params:
    {
        petConfig  : 战宠配置,
    }
return：
	ccui.Layout
]]--
function PetDetailViewLayer:createPetIntro(params)
	local height = 0
	local petConfig = params.petConfig
    -- 创建layout
    local custom_item = ccui.Layout:create()

    -- 标题
    local titleSprite = self:createTitleSprite(TR("战宠简介"))
    local titleSize   = titleSprite:getContentSize()
    custom_item:addChild(titleSprite)

    local introLabel = ui.newLabel({
        text        = petConfig.intro,
        color       = ColorList.ccBlack,
        anchorPoint = cc.p(0.5, 1),
        dimensions  = cc.size(550, 0)
    })
    custom_item:addChild(introLabel)

    -- 计算高度
    height = titleSize.height+introLabel:getContentSize().height+20
    -- 设置大小
    custom_item:setContentSize(cc.size(620, height))
    -- 设置位置
    titleSprite:setPosition(cc.p(300, height)):setAnchorPoint(cc.p(0.5, 1))
    introLabel:setPosition(cc.p(320, height-titleSize.height-20))

    return custom_item
end

--=================辅助函数=======================
-- 创建详情列表小标题
function PetDetailViewLayer:createTitleSprite(tilteStr)
    local tempSprite, tempLabel = ui.createLabelWithBg({
        bgFilename  = "c_20.png",
        labelStr    = tilteStr,
        fontSize    = 28,
        color       = cc.c3b(0xFF, 0xFF, 0xFF),
        alignType   = ui.TEXT_ALIGN_CENTER,
        valignType  = ui.TEXT_VALIGN_BOTTOM,
        offsetRateY = 0.4,
        needOutLine = true,
    })

    tempSprite:setContentSize(cc.size(176, 40))
    return tempSprite, tempLabel
end

-- 将当前选中阵容插槽编号转换为战宠列表编号
function PetDetailViewLayer:getIndex(slotIndex)
    for k, v in ipairs(self.mPetList) do
        if slotIndex == v.slotIndex then return k end
    end

    return 1
end

function PetDetailViewLayer:createInfoItem(height, hideLine)
    local item = ccui.Widget:create()
    item:setContentSize(cc.size(650, height))

    --[[
        self.mGoodsInfoViewSize.width宽度增加了50，现在listView比bb_2.png底图宽,
        这样可以使人物形象的骨骼动画可以超出底图范围显示
        为了不一一调整位置,这里增加一个baseNode放在cc.p(50, 0)
        覆写item:addChilde，使字节点添加在baseNode上
    ]]
    local baseNode = ccui.Widget:create()
    baseNode:setPosition(50, 0)
    baseNode:setAnchorPoint(0, 0)
    baseNode:setContentSize(cc.size(600, height))
    item:addChild(baseNode)

    local __addChild = item.addChild

    function item:addChild(...)
        baseNode:addChild(...)
    end

    if not hideLine then
        local lineSprite = cc.Sprite:create("c_40.png")
        lineSprite:setScaleX(2.5)
        lineSprite:setPosition(650 / 2, 1)
        item:addChild(lineSprite)
    end

    return item
end

return PetDetailViewLayer