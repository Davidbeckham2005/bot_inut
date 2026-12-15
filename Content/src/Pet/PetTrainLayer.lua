--[[
    文件名: PetTrainLayer.lua
    描述: 战宠培养页面  战宠升级/战宠天赋
    创建人: wangzhi
    创建时间: 2016.11.15
-- ]]
local PetTrainLayer = class("PetTrainLayer", function(params)
    local layer
    layer = CCLayerExtend.extend(require("Common.ModalColorLayer").new({
        bgImage         = "c_25.jpg",
        closeBtnImage   = "c_15.png",
        title           = TR("宠物培养"),
        showPlayerAttrs = {ResourcetypeSub.eDiamond, ResourcetypeSub.eGold, ResourcetypeSub.ePetEXP},
        onCloseCallback = function()
            if params.callBack then params.callBack() end
        
            layer:removeFromParent()
        end
    }))

    return layer
end)


local Ctrl = require("Common.Ctrl")

-- TabLayer枚举
local TabType = {
	LvUp   = 1, -- 战宠升级
	Talent = 2, -- 战宠天赋
}

-- 按钮类型：激活/升级
local BtnType = {
    eActive = 1,
    eLvUp   = 2
}

local bgpic = {"ui/fy_03.jpg", "ui/fy_09.jpg"}

--[[
-- 参数 params 中各项为: 
	{	
        Id = 实例id
		selectTag: 选中标签页 1:战宠升级,2:战宠天赋 默认战宠升级
        slotIndex: 当前选中id，对应阵容插槽
	}
]]
function PetTrainLayer:ctor(params)
    self.mParams    = params
    self.mPetId     = params.petId
    self.mSelectTag = params.selectTag or TabType.LvUp

    self.mCurrAttr = {} -- 当前等级属性label列表
    self.mNextAttr = {} -- 下一等级属性label列表
    self.mTempInforList = {} -- 属性label列表

    self.mTalNodeList = {}  -- 天赋node列表
    self.mRedDotList  = {}  -- 天赋红点列表
    self.mCurrLayer   = 0   -- 当前天赋层数
    self.mPetInfo = NetworkResData:getPet(self.mPetId) or {} -- 选中战宠信息

    self:setUI()
end

function PetTrainLayer:setUI(params)
	-- 背景图
	local bgSprite = self.mBgSprite

    -- 分割线
    local tmpSprite = cc.Sprite:create("c_19.png")
    tmpSprite:setAnchorPoint(cc.p(0, 0.5))
    tmpSprite:setPosition(10, 516)
    tmpSprite:setScaleX(1.6)
    self.mBgSprite:addChild(tmpSprite, 1)

    local bg = cc.Sprite:create("c_85.jpg")
    bg:setAnchorPoint(cc.p(0.5, 0))
    bg:setPosition(self.mBgSize.width / 2, 20)
    self.mBgSprite:addChild(bg)

    -- tabview
    self.mTabLayer = self:createTabView(cc.size(460, 503))
    self.mTabLayer:setPosition(32, 15)
    self.mBgSprite:addChild(self.mTabLayer)

    -- 创建宠物大图框
    self:refreshPetBigCard(self.mPetInfo)

    -- 刷新天赋按钮
    self:refreshTalenBtn()
end

function PetTrainLayer:getCurrentPetInfo()
    local latest = self.mPetId and NetworkResData:getPet(self.mPetId, false)
    if latest then
        self.mPetInfo = latest
    end
    return self.mPetInfo
end

-- 宠物大图框
function PetTrainLayer:refreshPetBigCard(petInfo)
    local petModelId = petInfo and petInfo.ModelId

    if not tolua.isnull(self.mBigCardNode) and self.mBigCardModelId == petModelId then
        self:updatePetBigCardLabels(petInfo)
        return
    end

    if tolua.isnull(self.mBigCardNode) then
        self.mBigCardNode = require("Common.CardNode").new({isBigCard=true, isTouchEnabled=false})
        self.mBigCardNode:setPosition(cc.p(self.mBgSize.width * 0.23, self.mBgSize.height * 0.4))
        self.mBgSprite:addChild(self.mBigCardNode)
    end

    self.mBigCardModelId = petModelId
    local showAttrs = petInfo and {CardShowAttr.eLevel, CardShowAttr.eLayer,
        CardShowAttr.eQuality, CardShowAttr.eName, CardShowAttr.eBorder, CardShowAttr.eStar}
        or {CardShowAttr.eQuality, CardShowAttr.eName, CardShowAttr.eStar, CardShowAttr.eBorder}

    self.mBigCardNode:setCardData(
        {
            isBigCard       = true,
            resourceTypeSub = ResourcetypeSub.ePet,
            modelId         = petModelId,
            cardShowAttrs   = showAttrs,
            instanceData    = petInfo,
        }
    )
end

-- 仅原地更新大卡上的等级与天赋层数标签（不重建整张卡牌节点）
function PetTrainLayer:updatePetBigCardLabels(petInfo)
    if tolua.isnull(self.mBigCardNode) or not petInfo then
        return
    end
    local petModel = petInfo.ModelId and PetModel.items[petInfo.ModelId]
    self.mBigCardNode:setCardLevel(petInfo.Lv or 1)
    self.mBigCardNode:setCardStep(petInfo.Layer or 0, petModel and petModel.quality)
end

-- 创建tabview
function PetTrainLayer:createTabView(viewSize)
    local function ensureContentRoot()
        if tolua.isnull(self.mTabContentRoot) and not tolua.isnull(self.mTabLayer) then
            self.mTabContentRoot = cc.Node:create()
            self.mTabContentRoot:setContentSize(viewSize)
            self.mTabLayer:addChild(self.mTabContentRoot)
        end
    end

    local function showTab(tag)
        ensureContentRoot()
        if tolua.isnull(self.mTabContentRoot) then
            return
        end
        if tag == TabType.LvUp then
            if not tolua.isnull(self.mTalentView) then
                self.mTalentView:setVisible(false)
            end
            if tolua.isnull(self.mLvUpView) then
                self.mLvUpView = cc.Node:create()
                self.mLvUpView:setContentSize(viewSize)
                self.mTabContentRoot:addChild(self.mLvUpView)
                self:reBuildLvUpView(self.mLvUpView)
                self.mLvUpDirty = false
            else
                self.mLvUpView:setVisible(true)
                if self.mLvUpDirty then
                    self.mLvUpDirty = false
                    self:refreshLvUpTabInfo()
                end
            end
        elseif tag == TabType.Talent then
            if not tolua.isnull(self.mLvUpView) then
                self.mLvUpView:setVisible(false)
            end
            if tolua.isnull(self.mTalentView) then
                self.mTalentView = cc.Node:create()
                self.mTalentView:setContentSize(viewSize)
                self.mTabContentRoot:addChild(self.mTalentView)
                self:reBuildTalentView(self.mTalentView)
                self.mTalentDirty = false
            else
                self.mTalentView:setVisible(true)
                if self.mTalentDirty then
                    self.mTalentDirty = false
                    self:refreshTalentViewInPlace()
                end
            end
        end
    end

    local function tabCellHandler(parent, tag)
        -- 首次构建在 setUI 添加 mTabLayer 后触发，这里延后一帧或直接检查 mTabLayer
        if not tolua.isnull(self.mTabLayer) then
            showTab(tag)
        else
            self._pendingInitTab = tag
        end
    end

    local function tabChangedHandler(toIdx, fromIdx)
    end

    local tabInfo = {
        {tag=TabType.LvUp,   text=TR("升级")},
        {tag=TabType.Talent, text=TR("天赋")},
    }

    local tabView = require("Common.TabView").new({
        selectedImage  = "c_9.png",
        normalImage    = "c_10.png",
        cellSize       = viewSize,
        tabMargin      = 0,
        tabAlign       = 4,                -- 按钮左对齐
        default        = self.mSelectTag,  -- 默认选中页
        itemScaleY     = 0.8,
        itemScaleX     = 0.8,
        cellHandler    = tabCellHandler,
        changedHandler = tabChangedHandler,
        tabList        = tabInfo,
    })
    self.mTabCtrl = tabView
    self.mTabLayer = tabView
    if self._pendingInitTab then
        local initTag = self._pendingInitTab
        self._pendingInitTab = nil
        showTab(initTag)
    end

    return tabView
end

-- 刷新tabLayer天赋按钮
function PetTrainLayer:refreshTalenBtn()
    local petInfo   = self:getCurrentPetInfo()     -- 战宠信息
    local petConfig = petInfo and PetModel.items[petInfo.ModelId]        -- 战宠配置
    local calTalent = petConfig and petConfig.quality >= 6 or false      -- 蓝色以上品质才有天赋系统

    self.mTabCtrl:setTabVisibled(TabType.Talent, calTalent)
end

-- 展示升级
function PetTrainLayer:reBuildLvUpView(parent)
    -- 重建
    parent:removeAllChildren()
    self.mTalNodeList = {}
    -- 数字变换缓存
    self.mEffectInfor = nil
    self.mTempInforList = {}

    -- 战宠升级面板
    local lvUpBackSprite = cc.Sprite:create("bb_2.png"):setAnchorPoint(cc.p(0.5, 0)):setPosition(cc.p(760, 13))
    local lvUpBackSize   = lvUpBackSprite:getContentSize()
    parent:addChild(lvUpBackSprite)

    --标签列表
    local lableInforList = {
        {text = TR("等级:"), pos = cc.p(lvUpBackSize.width * 0.15, lvUpBackSize.height * 0.8), color = ColorList.ccWhite},
        {text = TR("攻击:"), pos = cc.p(lvUpBackSize.width * 0.15, lvUpBackSize.height * 0.7), color = ColorList.ccWhite},
        {text = TR("血量:"), pos = cc.p(lvUpBackSize.width * 0.15, lvUpBackSize.height * 0.6), color = ColorList.ccWhite},
        {text = TR("防御:"), pos = cc.p(lvUpBackSize.width * 0.15, lvUpBackSize.height * 0.5), color = ColorList.ccWhite},
    }

    for i, v in pairs(lableInforList) do
        local inforLable = ui.newLabel({
            text        = v.text,
            font        = _FONT_PANGWA,
            size        = 28,
            needOutLine = true,
        })
        inforLable:setPosition(v.pos)
        inforLable:setAnchorPoint(cc.p(0, 0.5))
        inforLable:setColor(v.color)
        lvUpBackSprite:addChild(inforLable)
    end

    for i = 1, 4 do
        --创建剪头
        local arrawSprite = cc.Sprite:create("c_29.png")
        arrawSprite:setPosition(cc.p(lvUpBackSize.width * 0.52, lvUpBackSize.height * (0.8 - (i - 1)* 0.1 )))
        arrawSprite:setScale(0.6)
        lvUpBackSprite:addChild(arrawSprite)

        arrawSprite = cc.Sprite:create("c_29.png")
        arrawSprite:setPosition(cc.p(lvUpBackSize.width * 0.56, lvUpBackSize.height * (0.8 - (i - 1)* 0.1 )))
        arrawSprite:setScale(0.6)
        lvUpBackSprite:addChild(arrawSprite)
    end

    --属性信息
    local tempInfor = {
        {text = "", pos = cc.p(lvUpBackSize.width * 0.27, lvUpBackSize.height * 0.8), color = ColorList.ccWhite},
        {text = "", pos = cc.p(lvUpBackSize.width * 0.27, lvUpBackSize.height * 0.7), color = ColorList.ccWhite},
        {text = "", pos = cc.p(lvUpBackSize.width * 0.27, lvUpBackSize.height * 0.6), color = ColorList.ccWhite},
        {text = "", pos = cc.p(lvUpBackSize.width * 0.27, lvUpBackSize.height * 0.5), color = ColorList.ccWhite},
        {text = "", pos = cc.p(lvUpBackSize.width * 0.7, lvUpBackSize.height * 0.8), color = ColorList.ccGreen},
        {text = "", pos = cc.p(lvUpBackSize.width * 0.7, lvUpBackSize.height * 0.7), color = ColorList.ccGreen},
        {text = "", pos = cc.p(lvUpBackSize.width * 0.7, lvUpBackSize.height * 0.6), color = ColorList.ccGreen},
        {text = "", pos = cc.p(lvUpBackSize.width * 0.7, lvUpBackSize.height * 0.5), color = ColorList.ccGreen},
    }
    for i, v in ipairs(tempInfor) do
        local inforLable = ui.newLabel({
            text        = v.text,
            font        = _FONT_DEFAULT,
            size        = 28,
            needShadow  = true,
        })
        inforLable:setPosition(v.pos)
        inforLable:setAnchorPoint(cc.p(0, 0.5))
        inforLable:setColor(v.color)
        lvUpBackSprite:addChild(inforLable)

        table.insert(self.mTempInforList, inforLable)
    end

    self.mLvUpTenTimeBtn = ui.newButton({
        normalImage = "c_7.png",
        text        = TR("升10次"),
        position    = cc.p(114, 50),
        clickAction = function()
            local curPetInfo = self:getCurrentPetInfo()
            local playerLv = (NetworkResData.mPlayerInfo and NetworkResData.mPlayerInfo.Lv) or 1
            if curPetInfo and (curPetInfo.Lv or 1) >= playerLv then
                ui.showFlashView({text = TR("战宠等级不能超过玩家等级")})
            else
                self:LvUpBtnClicked(10)
            end
        end
        })
    lvUpBackSprite:addChild(self.mLvUpTenTimeBtn)

    -- Tăng cấp tối đa
    self.mLvUpMaxBtn = ui.newButton({
        normalImage = "c_7.png",
        text        = "Tăng Tối Đa",
        fontSize    = 21,
        position    = cc.p(306, 50),
        clickAction = function()
            local curPetInfo = self:getCurrentPetInfo()
            local petCfg = curPetInfo and curPetInfo.ModelId and PetModel.items[curPetInfo.ModelId]
            local playerLv = (NetworkResData.mPlayerInfo and NetworkResData.mPlayerInfo.Lv) or 1
            if curPetInfo and (curPetInfo.Lv or 1) >= playerLv then
                ui.showFlashView({text = TR("战宠等级不能超过玩家等级")})
            elseif curPetInfo and petCfg and (curPetInfo.Lv or 1) >= (petCfg.lvMax or 100) then
                ui.showFlashView({text = "Sủng Vật đã đạt cấp tối đa!"})
            else
                self:LvUpMaxBtnClicked()
            end
        end
        })
    lvUpBackSprite:addChild(self.mLvUpMaxBtn)

    -- 还需升x级可以获得1点天赋点
    self.mNeedLvLabel = ui.newLabel({
        text        = "",
        size        = 26,
        x           = 320,
        y           = 430,
        needShadow  = true,
        })
    lvUpBackSprite:addChild(self.mNeedLvLabel)

    -- 升级按钮
    self.mLvUpBtn = ui.newButton({
        normalImage = "c_7.png",
        text        = TR("升级"),
        position    = cc.p(499, 50),
        clickAction = function()
            local curPetInfo = self:getCurrentPetInfo()
            local playerLv = (NetworkResData.mPlayerInfo and NetworkResData.mPlayerInfo.Lv) or 1
            if curPetInfo and (curPetInfo.Lv or 1) >= playerLv then
                ui.showFlashView({text = TR("战宠等级不能超过玩家等级")})
            else
                self:LvUpBtnClicked()
            end
        end
        })
    lvUpBackSprite:addChild(self.mLvUpBtn)

    -- 消耗
    self.mCostLabel = ui.newLabel{
        text  = "",
        align = ui.TEXT_ALIGN_CENTER,
        color = ColorList.ccBlack,
        size  = 28,
        x = 320, 
        y = 140
    }
    lvUpBackSprite:addChild(self.mCostLabel)

    -- 刷新一次
    self:refreshLvUpTabInfo(lvUpBackSprite)
end

-- 刷新升级面板信息
function PetTrainLayer:refreshLvUpTabInfo()
    local uuid = self.mPetId
	if (not uuid) or (uuid == EMPTY_ENTITY_ID) then return end

	local petInfo    = NetworkResData:getPet(uuid, false) or self.mPetInfo -- 实例信息（只读不深拷贝）
	if not petInfo or not petInfo.ModelId then return end
	local petModelId = petInfo.ModelId                          -- 战宠模型id
    local petConfig  = PetModel.items[petModelId]               -- 战宠配置
    local petAttr    = PetHelper.getPetAttrs({petInfo=petInfo}) -- 属性信息
    local petNextAttr= PetHelper.getPetAttrs({petInfo=petInfo, isNextLvAttr=true}) -- 下一级属性

    -- 设置选中战宠当前天赋层数
    self.mCurrLayer  = petInfo.Layer

    local lableInforList = {}
    if next(petNextAttr) == nil then
        lableInforList = {
            string.format("%d", petInfo.Lv),
            string.format("%d", petAttr[Fightattr.eAP]),
            string.format("%d", petAttr[Fightattr.eHP]),
            string.format("%d", petAttr[Fightattr.eDEF]),
            string.format("%d", petInfo.Lv + 1),
            "?",
            "?",
            "?",
        }
    else
        lableInforList = {
            string.format("%d", petInfo.Lv),
            string.format("%d", petAttr[Fightattr.eAP]),
            string.format("%d", petAttr[Fightattr.eHP]),
            string.format("%d", petAttr[Fightattr.eDEF]),
            string.format("%d", petInfo.Lv + 1),
            string.format("%d", petNextAttr[Fightattr.eAP]),
            string.format("%d", petNextAttr[Fightattr.eHP]),
            string.format("%d", petNextAttr[Fightattr.eDEF]),
        }
    end

    for i, v in ipairs(self.mTempInforList) do
        if self.mEffectInfor and (lableInforList[i]~="?") and (self.mEffectInfor[i]~=lableInforList[i]) then
            if not tolua.isnull(v) then
                v:numberChangeEffect(self.mEffectInfor[i], lableInforList[i])
            end
        elseif not tolua.isnull(v) then
            v:setString(lableInforList[i])
        end
    end

    self.mEffectInfor = lableInforList

	-- "还需升x级可以获得1点天赋点" 字符串
	local needLvStr = ""
	if petConfig.valueLv < 3 then
		needLvStr = TR("#FFFFFF该战宠没有天赋点")
	else
		if petInfo.Lv < petConfig.lvMax then
			local needLv = petConfig.perTalNumNeedLv - (petInfo.Lv % petConfig.perTalNumNeedLv)
			needLvStr = string.format(TR("#FFFFFF还需升#FFF000%s#FFFFFF级可获得#FFF0001#FFFFFF点天赋点"), needLv)
		else
			needLvStr = TR("#FFFFFF已获取全部天赋点")
		end
	end

	-- 还需升x级可以获得1点天赋点
	if not tolua.isnull(self.mNeedLvLabel) then
		self.mNeedLvLabel:setString(needLvStr)
	end

    local canUpgradeNext = (next(petNextAttr) ~= nil)
    if not tolua.isnull(self.mLvUpTenTimeBtn) then
        self.mLvUpTenTimeBtn:setEnabled(canUpgradeNext)
    end
    if not tolua.isnull(self.mLvUpMaxBtn) then
        self.mLvUpMaxBtn:setEnabled(canUpgradeNext)
    end
    if not tolua.isnull(self.mLvUpBtn) then
        self.mLvUpBtn:setEnabled(canUpgradeNext)
    end

    if canUpgradeNext and (not tolua.isnull(self.mCostLabel)) then
        -- 升级一次的消耗 = (下一级的基础经验 - 当前等级的基础经验) * 战宠的经验系数，注：升级只消耗金币和妖灵，且 金币:妖灵 = 1:1
        local currLv = petInfo.Lv
        local nextLv = petInfo.Lv + 1
        local nextRel = PetLvRelation.items[nextLv]
        local currRel = PetLvRelation.items[currLv]
        local costNum = (nextRel and currRel)
            and ((nextRel.baseExpTotal - currRel.baseExpTotal) * (petConfig.expR or 1))
            or 500
        local costList = {
            [1] = {
                resourcetypeSub = ResourcetypeSub.eGold,
                num = costNum
            },
            [2] = {
                resourcetypeSub = ResourcetypeSub.ePetEXP,
                num = costNum
            }
        }

        -- 数量转换
        local function formatValue(value)
            return NumberToBigUnit(value or 0)
        end

        self.mCostLabel:setString(string.format(TR("消耗：{%s}%s%s       {%s}%s%s"),
            GetPlayerAttrImage(costList[2].resourcetypeSub),
            NetworkResData:getPlayerAttr(ResourcetypeSub.ePetEXP) < costList[2].num and ColorList.red or ColorList.green,
            formatValue(costList[2].num),
            GetPlayerAttrImage(costList[1].resourcetypeSub),
            NetworkResData:getPlayerAttr(ResourcetypeSub.eGold) < costList[1].num and ColorList.red or ColorList.green,
            formatValue(costList[1].num)))
    end
end

-- 重建天赋
function PetTrainLayer:reBuildTalentView(parent)
    self.mTalentParent = parent
    -- 重建
    parent:removeAllChildren()
    self.mTalNodeList = {}

    -- 战宠升级面板
    local lvUpBackSprite = cc.Sprite:create("xcw_08.png"):setAnchorPoint(cc.p(0.5, 0)):setPosition(cc.p(760, 13)):setScale(0.95)
    local lvUpBackSize   = lvUpBackSprite:getContentSize()
    parent:addChild(lvUpBackSprite)

    local uuid      = self.mPetId
    local petInfo   = NetworkResData:getPet(uuid, false) or self.mPetInfo -- 实例信息
    local petConfig = PetModel.items[petInfo.ModelId]          -- 战宠配置
    self.mCTalList  = {}                                       -- 天赋ID为索引的天赋表，便于查找

    local falg, retList = PetHelper.ifPetCanStep(petInfo)
    self.mRedDotList    = retList -- 天赋红点分布

    for k, v in pairs(petInfo.TalentInfoList or {}) do
        self.mCTalList[v.TalentID] = v
    end

    -- 设置选中战宠当前天赋层数
    self.mCurrLayer  = petInfo.Layer

    -- 天赋点数标题
    local lineSprite = cc.Scale9Sprite:create("c_49.png")
    lineSprite:setPreferredSize(cc.size(408, 40))
    lineSprite:setAnchorPoint(0, 1)
    lineSprite:setPosition(cc.p(0, lvUpBackSize.height-15))
    lvUpBackSprite:addChild(lineSprite)

    self.mTitleLabel = ui.newLabel{
        text  = string.format(TR("可激活天赋点:#FFF000 %s/%s"), petInfo.CanUseTalNum, petInfo.TotalNum),
        align = ui.TEXT_ALIGN_CENTER,
        size  = 28,
        font  = _FONT_PANGWA,
        x = 200, 
        y = lvUpBackSize.height-35
    }
    lvUpBackSprite:addChild(self.mTitleLabel)

    -- 重置按钮
    self.mResetBtn = ui.newButton({
        normalImage = "xcw_06.png",
        position = cc.p(570, 460),
        clickAction = function()
            local curPet = self:getCurrentPetInfo()
            local curCfg = curPet and curPet.ModelId and PetModel.items[curPet.ModelId]
            if not curPet or not curCfg then return end
            -- 没有激活任何天赋，不可重置
            if curPet.CanUseTalNum == curPet.TotalNum then
                ui.showFlashView({text = TR("没有激活任何天赋，无需重置")})
                return
            end

            -- 当前已加点数
            local currNum = curPet.TotalNum - curPet.CanUseTalNum
            local petRebirthList = PetRebirthRelation.items[curCfg.quality]

            -- 消耗表主键递增规则分为2种情况 18资质以下依次+2 18资质以上依次+3
            local idx     = curCfg.quality>=18 and math.ceil(currNum / 3)*3 or math.ceil(currNum / 2)*2
            local needNum = petRebirthList[idx] and petRebirthList[idx].useDiamond or 0

            -- 弹窗提示
            local messageLayer 
            messageLayer = require("Common.MessageBoxLayer").new({
                bgImage = "c_43.png",
                title   = TR("重置天赋"),
                content = string.format(TR("重置将消耗{%s}#FF0000%s#000000并返还所有消耗资源，是否继续？"), GetPlayerAttrImage(ResourcetypeSub.eDiamond), needNum),
                closeBtnImage  = "",
                leftBtnTitle    = TR("确认重置"),
                leftBtnCallback = function(target)
                    if NetworkResData:getPlayerAttr(ResourcetypeSub.eDiamond) >= needNum then
                        self:requestResetTal(curPet.Id)
                    else
                        ui.showFlashView({text=TR("钻石不足")})
                    end

                    messageLayer:removeFromParent()
                    messageLayer = nil
                end,
                rightBtnTitle    = TR("取消"),
                rightBtnCallback = function(target)
                    messageLayer:removeFromParent()
                    messageLayer = nil
                end,
            })
            self:addChild(messageLayer)
        end
    })
    lvUpBackSprite:addChild(self.mResetBtn)
    -- 创建上下箭头
    local upArrow   = ui.newSprite("c_35.png"):setPosition(cc.p(320, 420)):setRotation(180)
    local downArrow = ui.newSprite("c_35.png"):setPosition(cc.p(320, 30))
    lvUpBackSprite:addChild(upArrow)
    lvUpBackSprite:addChild(downArrow)
    -- 天赋树
    local talentTree = self:createPetTalTree({petInfo = petInfo})
    treeSize = talentTree:getContentSize()

    -- 滑动控件
    local viewSize = cc.size(640, 350)
    local scrollView = ccui.ScrollView:create()
    scrollView:setContentSize(viewSize.width, viewSize.height)
    scrollView:setInnerContainerSize(cc.size(viewSize.width, math.max(treeSize.height, viewSize.height)))
    scrollView:setDirection(ccui.ScrollViewDir.vertical)
    scrollView:setScrollBarEnabled(false)
    scrollView:setAnchorPoint(0.5, 0.5)
    scrollView:setPosition(320, 225)
    lvUpBackSprite:addChild(scrollView)

    -- 滑动到当前激活的最大层
    if treeSize.height > viewSize.height and (self.mCurrLayer or 0) > 0 and self.mTalNodeList and #self.mTalNodeList >= 4 then
        -- 滑动到最上方的偏移量
        local maxOffsetY = viewSize.height - treeSize.height

        -- 当前层与偏移量的关系
        local offSetY = nil
        if self.mCurrLayer <= #self.mTalNodeList - 4 then
            offSetY = maxOffsetY + (self.mCurrLayer - 1) * 147
        else
            offSetY = maxOffsetY + (#self.mTalNodeList - 4) * 147
        end
        scrollView:getInnerContainer():setPositionY(offSetY)
    end

    -- 添加滑动监听器，处理上下箭头显示问题
    scrollView:addEventListener(function(pSender, eventType)
        if eventType == 9 then                                          -- 9：SCROLLING
            local viewSize = pSender:getContentSize()
            local treeSize = pSender:getInnerContainer():getContentSize()
            local currPosY = pSender:getInnerContainer():getPositionY()
            local upVisible, downVisible = nil, nil
            if currPosY < viewSize.height - treeSize.height + 8 then
                upVisible = false
                downVisible = true
            elseif currPosY < -10 then
                upVisible = true
                downVisible = true
            else
                upVisible = true
                downVisible = false
            end

            if upArrow then
                upArrow:setVisible(upVisible)
            end
            if downArrow then
                downArrow:setVisible(downVisible)
            end
        end
    end)

    -- 天赋树位置
    talentTree:setPosition(viewSize.width * 0.5 + 50, math.max(treeSize.height, viewSize.height) * 0.5)
    scrollView:addChild(talentTree)
end

-- 原地增量刷新天赋面板（不销毁 ScrollView 和天赋树节点）
function PetTrainLayer:refreshTalentViewInPlace(petInfo)
    if tolua.isnull(self.mTalentParent) or not self.mTalNodeList then
        return
    end
    local curPet = petInfo or NetworkResData:getPet(self.mPetId, false) or self.mPetInfo
    if not curPet or not curPet.ModelId then
        return
    end

    self.mCTalList = {}
    for _, v in ipairs(curPet.TalentInfoList or {}) do
        self.mCTalList[v.TalentID] = v
    end
    self.mCurrLayer = curPet.Layer or 0

    local _, retList = PetHelper.ifPetCanStep(curPet)
    self.mRedDotList = retList or {}

    if not tolua.isnull(self.mTitleLabel) then
        self.mTitleLabel:setString(string.format(TR("可激活天赋点:#FFF000 %s/%s"), curPet.CanUseTalNum or 0, curPet.TotalNum or 0))
    end

    for _, layerNodes in pairs(self.mTalNodeList) do
        for _, cardNode in ipairs(layerNodes) do
            if not tolua.isnull(cardNode) and cardNode.updateNode then
                cardNode.updateNode()
            end
        end
    end
end

-- 创建天赋树
--[[
-- 参数
    params {
        petInfo: 战宠信息, 必须
        ----------- 自定义参数 -----------
        treeWidth: 天赋树的宽度，最左侧卡牌的左边 到 最右侧卡牌右边 之间的最大水平距离
        spaceX: 同一层相邻两节点的距离（两卡牌中心点之间的水平距离）
        spaceY: 每层之间的间距（两卡牌中心点之间的竖直距离）
        cardSize: 节点卡牌大小
        layerNodeOffsetX: 第n层 节点相对天赋树最左侧的X偏移量
    }
-- 返回值
    完整的天赋树
]]
function PetTrainLayer:createPetTalTree(params)
    local petInfo   = params.petInfo
    local petConfig = PetModel.items[petInfo.ModelId]  -- 战宠配置

    local treeWidth = params.treeWidth or 540
    local spaceX    = params.spaceX or 150
    local spaceY    = params.spaceX or 150
    local cardSize  = params.cardSize or cc.size(120, 120)
    local layerNodeOffsetX = params.layerNodeOffsetX or -10

    -- 整理过后的节点配置信息表
    local nodeList = PetHelper.getPetTalTreeNode(petConfig.valueLv)
    local layerIdList = table.keys(nodeList)
    -- 层数由低到高
    table.sort(layerIdList, function(id1, id2)
        return id1 < id2
    end)

    -- 计算天赋树大小
    local nodeSize = cc.size(treeWidth, cardSize.height + (#layerIdList - 1) * spaceY)
    -- 天赋树节点
    local retNode = cc.Node:create()

    retNode:ignoreAnchorPointForPosition(false)
    retNode:setAnchorPoint(cc.p(0.5, 0.5))
    retNode:setContentSize(nodeSize)

    -- 创建 "第x层" 节点
    local function createLeftLayerNode(layerIndex)
        local layerNode = ui.newSprite("xcw_07.png")
        local label = ui.newLabel(({
            text = string.format(TR("第%d层"), layerIndex),
            font = _FONT_PANGWA,
        }))
        label:setPosition(cc.p(layerNode:getContentSize().width/2, layerNode:getContentSize().height/2-8))
        layerNode:addChild(label)

        return layerNode
    end

    -- 批量复用单个 DrawNode 绘制整棵天赋树连接线，避免创建 30+ 独立 DrawNode
    local lineDrawNode = cc.DrawNode:create()
    lineDrawNode:setLineWidth(4)
    retNode:addChild(lineDrawNode)
    local lineColor = cc.c4f(0.3, 0.6, 1, 1)

    -- 第1层~倒数第二层，分别创建卡牌和相应的线条
    for layerIndex = 1, #layerIdList - 1 do
        local currItems = nodeList[layerIdList[layerIndex]]
        local nextItems = nodeList[layerIdList[layerIndex + 1]]

        -- 当前层节点的Y坐标
        local currPosY = nodeSize.height - cardSize.height / 2 - (layerIndex - 1) * spaceY
        -- 下一层节点的Y坐标
        local nextPosY = nodeSize.height - cardSize.height / 2 - layerIndex * spaceY
        -- 中间横线的Y坐标
        local middlePosY = currPosY - spaceY / 2

        -- 创建两层中间的横线，如果相邻两层每层的个数都为1，则没有横线
        local maxCount = math.max(#currItems, #nextItems)
        if maxCount > 1 then
            local tempSize = cc.size((maxCount - 1) * spaceX, 4)

            -- 横直线
            local startX, startY = treeWidth/2-tempSize.width/2, middlePosY
            local endX,   endY   = treeWidth/2+tempSize.width/2, middlePosY
            lineDrawNode:drawLine(cc.p(startX, startY), cc.p(endX, endY), lineColor)
        end

        -- 创建当前层节点到中间横线的连线、当前层的卡牌
        local startPosX = treeWidth / 2 - (#currItems - 1) * spaceX / 2
        for index, v in pairs(currItems) do
            -- 竖直线
            local startX, startY = startPosX+(index-1)*spaceX, (currPosY-spaceY/4)-(spaceY/2)/2
            local endX,   endY   = startPosX+(index-1)*spaceX, (currPosY-spaceY/4)+(spaceY/2)/2
            lineDrawNode:drawLine(cc.p(startX, startY), cc.p(endX, endY), lineColor)

            -- 卡牌
            local cardNode = self:createTalentNode(v, #currItems == 1, petInfo)
            cardNode:setPosition(startPosX + (index - 1) * spaceX, currPosY)
            retNode:addChild(cardNode)

            self.mTalNodeList[layerIndex] = self.mTalNodeList[layerIndex] or {}
            table.insert(self.mTalNodeList[layerIndex], cardNode)
        end

        -- 当前第x层
        local layerNode = createLeftLayerNode(layerIndex)
        layerNode:setPosition(cc.p(layerNodeOffsetX, currPosY))
        retNode:addChild(layerNode)

        -- 创建中间横线到下一层节点的连线
        local startPosX = treeWidth / 2 - (#nextItems - 1) * spaceX / 2
        for index, v in pairs(nextItems) do
            -- 竖直线
            local startX, startY = startPosX+(index-1)*spaceX, (nextPosY+spaceY/4)-(spaceY/2)/2
            local endX,   endY   = startPosX+(index-1)*spaceX, (nextPosY+spaceY/4)+(spaceY/2)/2
            lineDrawNode:drawLine(cc.p(startX, startY), cc.p(endX, endY), lineColor)

            -- 添加最后一层的卡牌
            if layerIndex == #layerIdList - 1 then
                -- 卡牌
                local cardNode = self:createTalentNode(v, #nextItems == 1, petInfo)
                cardNode:setPosition(startPosX + (index - 1) * spaceX, nextPosY)
                retNode:addChild(cardNode)

                self.mTalNodeList[#layerIdList] = self.mTalNodeList[#layerIdList] or {}
                table.insert(self.mTalNodeList[#layerIdList], cardNode)
            end
        end

        -- 添加 "最后一层"
        if layerIndex == #layerIdList - 1 then
            -- 当前第x层
            local layerNode = createLeftLayerNode(layerIndex + 1)
            layerNode:setPosition(cc.p(layerNodeOffsetX, nextPosY))
            retNode:addChild(layerNode)
        end
    end

    return retNode
end

-- 创建天赋节点
--[[
    params:
    talItem                 -- 天赋节点配置信息
    isSpecial               -- 是否是特殊天赋，特殊天赋需用特殊的边框
--]]
function PetTrainLayer:createTalentNode(talItem, isSpecial, petInfo)
    -- 容器节点
    local nodeSize = cc.size(90, 90)
    local retNode = ccui.Widget:create()
    retNode:setContentSize(nodeSize)
    retNode:setAnchorPoint(cc.p(0.5, 0.5))
    retNode.talId = talItem.ID

    -- 背景框
    local imageName1 = isSpecial and "c_4.png" or "c_3.png"
    local nodeBg =  ui.newSprite(imageName1)
    nodeBg:setPosition(nodeSize.width * 0.5, nodeSize.height * 0.5)
    nodeBg:setScale(1.18)
    retNode:addChild(nodeBg)
    retNode.nodeBg = nodeBg

    -- 天赋图片
    local iamgeName2 = string.format("%s.png", talItem.pic)
    local talSprite  = ui.newSprite(iamgeName2)
    talSprite:setPosition(nodeSize.width * 0.5, nodeSize.height * 0.5)
    retNode:addChild(talSprite, 1)
    retNode.talSprite = talSprite

    -- 天赋点数标签
    local tempSprite, tempLabel = ui.createLabelWithBg({
        bgFilename = "c_49.png",
        labelStr   = "",
        fontSize   = 22,
        color      = ColorList.ccWhite,
        alignType  = ui.TEXT_VALIGN_CENTER,
        needShadow = true,                  -- 是否需要阴影
    })
    tempSprite:setAnchorPoint(cc.p(1, 0))
    tempSprite:setPosition(cc.p(nodeSize.width * 0.95, nodeSize.height * 0.02))
    retNode:addChild(tempSprite, 3)
    retNode.tempLabel = tempLabel

    -- 刷新节点UI方法（状态变化时才更新材质灰度与红点节点，避免无意义销毁/重建）
    retNode.updateNode = function()
        local talInfo = self.mCTalList[retNode.talId]
        local talItem = PetTalTreeModel.items[retNode.talId]

        -- 头像是否灰色
        local wantGray = not talInfo
        if retNode._isGray ~= wantGray then
            retNode._isGray = wantGray
            retNode.nodeBg:setGray(wantGray)
            retNode.talSprite:setGray(wantGray)
        end
        if wantGray and retNode.liubianNode then
            retNode.liubianNode:removeFromParent()
            retNode.liubianNode = nil
        end

        -- 标签显示
        local currNum = talInfo and talInfo.TalentNum or 0
        local numStr = string.format("%s/%s", currNum, talItem.totalNum)
        if retNode._lastNumStr ~= numStr then
            retNode._lastNumStr = numStr
            retNode.tempLabel:setString(numStr)
        end

        -- 仅当红点状态翻转时才创建/移除红点，避免重复重建闪烁气泡
        local wantRedDot = (self.mRedDotList[retNode.talId] == 1)
        if wantRedDot then
            if tolua.isnull(retNode.redDot) then
                retNode.redDot = ui.createBubble({needFlash=true})
                retNode.redDot:setPosition(cc.p(nodeSize.width * 0.8, nodeSize.height * 0.8))
                retNode:addChild(retNode.redDot, 5)
            end
        elseif not tolua.isnull(retNode.redDot) then
            retNode.redDot:removeFromParent()
            retNode.redDot = nil
        end
    end
    retNode.updateNode()

    --===============添加触摸事件===============--
    retNode:setTouchEnabled(true)
    retNode:setSwallowTouches(false)
    retNode:addTouchEventListener(function(sender, event)
        if event == ccui.TouchEventType.began then
            retNode.beginPos = sender:getTouchBeganPosition()
        elseif event == ccui.TouchEventType.ended then
            local beginPos = retNode.beginPos
            local endPos = sender:getTouchEndPosition()
            local distance = math.sqrt(math.pow(endPos.x - beginPos.x, 2) + math.pow(endPos.y - beginPos.y, 2))
            if distance < (40 * Adapter.MinScale) then
                -- 天赋信息（动态读取最新宠物实例，适配原地刷新）
                local curPetInfo = self:getCurrentPetInfo()
                local talInfo = self.mCTalList[retNode.talId]
                -- 当前层的下一层 以下
                if talItem.layer - self.mCurrLayer > 1 then
                    self:showCanotActiveLayer({
                        talItem   = talItem, 
                        talInfo   = talInfo, 
                        retNode   = retNode, 
                        isSpecial = isSpecial, 
                        petInfo   = curPetInfo,
                        pageType  = 1}) 
                -- 当前层的下一层
                elseif talItem.layer - self.mCurrLayer == 1 then
                    self:showActiveLayer({
                        talItem   = talItem, 
                        talInfo   = talInfo, 
                        retNode   = retNode,
                        isSpecial = isSpecial, 
                        petInfo   = curPetInfo})
                -- 当前层
                else
                    if not talInfo then
                        self:showCanotActiveLayer({
                            talItem   = talItem,
                            talInfo   = talInfo,
                            retNode   = retNode,
                            isSpecial = isSpecial,
                            petInfo   = curPetInfo,
                            pageType  = 2}) 
                    else
                        if talInfo.TalentNum < talItem.totalNum then
                            self:showLevelUpLayer({
                                talItem   = talItem, 
                                talInfo   = talInfo, 
                                retNode   = retNode,
                                isSpecial = isSpecial, 
                                petInfo   = curPetInfo})
                        else
                            self:showCanotActiveLayer({
                                talItem   = talItem,
                                talInfo   = talInfo,
                                retNode   = retNode,
                                isSpecial = isSpecial,
                                petInfo   = curPetInfo,
                                pageType  = 3}) 
                        end
                    end
                end
            end
        end
    end)

    return retNode
end

-----------------------------天赋弹窗-----------------------------------------
-- 天赋激活弹窗
--[[
    params:
        talItem             -- 天赋配置
        talInfo             -- 天赋信息
        retNode             -- 天赋节点
        isSpecial           -- 是否是特殊天赋
        petInfo             -- 
--]]
function PetTrainLayer:showActiveLayer(params)
    local talItem   = params.talItem
    local talInfo   = params.talInfo
    local retNode   = params.retNode
    local isSpecial = params.isSpecial
    local petInfo   = params.petInfo

    -- 弹窗
    local layer = require("Common.ModalColorLayer").new({
        bgImage        = "c_25.jpg",
        closeBtnImage  = "c_15.png",
        bgSize         = cc.size(480, 420),
        title          = TR("天赋激活")
        })

    self:addChild(layer)

    -- 背景图
    local bgSprite = layer.mBgSprite
    local bgSize   = bgSprite:getContentSize()

    -- 内部背景
    local innerBG = ccui.Scale9Sprite:create("c_54.png")
    innerBG:setPreferredSize(cc.size(440, 130))
    innerBG:setPosition(cc.p(bgSize.width*0.5, bgSize.height*0.21))
    bgSprite:addChild(innerBG)

    --============上半部分===========--
    -- 背景框
    local imageName1 = isSpecial and "c_4.png" or "c_3.png"
    -- 天赋图片
    local iamgeName2 = string.format("%s.png", talItem.pic)

    -- 技能图标框
    bgSprite:addChild(ui.newSprite(imageName1):setPosition(cc.p(bgSize.width*0.2, bgSize.height*0.6)):setScale(1.18))

    -- 天赋图片
    bgSprite:addChild(ui.newSprite(iamgeName2):setPosition(cc.p(bgSize.width*0.2, bgSize.height*0.6)))

    -- 技能名字
    local label_1 = ui.newLabel({
        text  = "【"..talItem.name.."】",
        size  = 28,
        color = ColorList.ccBlack,
        x     = bgSize.width*0.32,
        y     = bgSize.height*0.72,
        anchorPoint = cc.p(0, 1),
        })
    bgSprite:addChild(label_1)

    -- 天赋描述
    local talentIntro = PetHelper.getPetTalentIntroduce({petInfo=petInfo, talentId = talItem.ID})

    -- 天赋描述
    local label_2 = ui.newLabel({
        text  = talentIntro,
        size  = 24,
        color = ColorList.ccGreen,
        -- needOutLine = true,
        x     = bgSize.width*0.35,
        y     = bgSize.height*0.63,
        anchorPoint = cc.p(0, 1),
        dimensions  = cc.size(260, 0)
    })
    bgSprite:addChild(label_2)

    --============下半部分===========--
    -- 激活消耗 = 战宠自身/战宠自身碎片 + 战宠内丹 + 金币(价等为3消耗战宠本身，3以上消耗自身碎片)
    local costList = self:getCostList(talItem, talInfo, petInfo)
    local tempList1, tempList2 = {}, {}

    for i, v in ipairs(costList) do
        if not (math.floor(v.resourcetypeSub/100) == Resourcetype.ePlayerAttr) then
            table.insert(tempList1, v)
        else
            table.insert(tempList2, v)
        end
    end

    -- 除去人物资源外的消耗列表控件
    if #tempList1 ~= 0 then
        local sliderTableView = require("Common.SliderTableView").new({
            width             = 240,
            height            = 110,
            isVertical        = false,
            selItemOnMiddle   = false,
            itemCountOfSlider = function(sliderView)
                return #tempList1
            end,
            itemSizeOfSlider = function(sliderView)
                return 120, 110
            end,
            sliderItemAtIndex = function(sliderView, itemNode, index)
                local header = require("Common.CardNode").new({isBigCard = false})
                header:setCardData({
                    resourceTypeSub = tempList1[index +1].resourcetypeSub,
                    modelId         = tempList1[index +1].modelId,
                    num             = tempList1[index +1].count,
                    cardShowAttrs   = {CardShowAttr.eNum, CardShowAttr.eBorder, tempList1[index +1].resourcetypeSub==ResourcetypeSub.ePetDebris and CardShowAttr.eDebris}
                    })
                header:setAnchorPoint(cc.p(0, 0.5))
                header:setPosition(0, 55)
                itemNode:addChild(header)

                -- 消耗品为战宠自身，需要减1
                if tempList1[index+1].resourcetypeSub == ResourcetypeSub.ePet then
                    haveNum = PetHelper.countPetByModelId(tempList1[index +1].modelId, {
                        excludeIdList = {petInfo.Id},
                        Lv = 1,
                        activePointsNum = 0
                    })
                else
                    haveNum = NetworkResData:getGoodsCountByModelId(tempList1[index +1].modelId)
                end

                local needNum = tempList1[index +1].count
                local numberWithUnit = function(number)
                    return NumberToBigUnit(number or 0)
                end

                header.mShowAttrControl[CardShowAttr.eNum].label:setString(string.format("%s%s%s/%s",
                    haveNum < needNum and ColorList.red or "#00FFFC",
                    numberWithUnit(haveNum),
                    "#00FFFC",
                    numberWithUnit(needNum)
                    ))
            end,
            selectItemChanged = function(sliderView, selectIndex)
            end,
        })
        
        sliderTableView:setPosition(bgSize.width * 0.34, bgSize.height * 0.21)
        bgSprite:addChild(sliderTableView)
    end

    -- 消耗金币
    if #tempList2 ~= 0 then
        local label = ui.newLabel{
        text = string.format("{%s}%s%s",
                GetPlayerAttrImage(tempList2[1].resourcetypeSub),
                NetworkResData:getPlayerAttr(tempList2[1].resourcetypeSub) < tempList2[1].count and ColorList.red or ColorList.green,
                tempList2[1].count
            ),
            align = ui.TEXT_ALIGN_CENTER,
            x = bgSize.width  * 0.75 - 8,
            y = bgSize.height * 0.13
        }
        bgSprite:addChild(label)
    end

    -- 激活按钮
    local btn = ui.newButton({
        normalImage = "c_7.png",
        text        = TR("激活"),
        position    = cc.p(bgSize.width * 0.75, bgSize.height * 0.27),
        clickAction = function()
            print("激活")
            self:requestActiveTal({
                talItem   = talItem, 
                talInfo   = talInfo, 
                costList  = costList, 
                retNode   = retNode, 
                isSpecial = isSpecial, 
                btnType   = BtnType.eActive, 
                layerObj  = layer, 
                petInfo   = petInfo})
        end
    })
    bgSprite:addChild(btn)
end

-- 无法激活弹窗
--[[
    params:
        talItem             -- 天赋配置
        talInfo             -- 天赋信息
        retNode             -- 天赋节点
        isSpecial           -- 是否是特殊天赋
        petInfo             -- 战宠信息
--]]
function PetTrainLayer:showCanotActiveLayer(params)
    local talItem   = params.talItem
    local talInfo   = params.talInfo
    local retNode   = params.retNode
    local isSpecial = params.isSpecial
    local petInfo   = params.petInfo
    local pageType  = params.pageType

    -- 弹窗
    local layer = require("Common.ModalColorLayer").new({
        bgImage        = "c_25.jpg",
        closeBtnImage  = "c_15.png",
        bgSize         = cc.size(480, 420),
        title          = TR("天赋激活")
        })

    self:addChild(layer)

    -- 背景图
    local bgSprite = layer.mBgSprite
    local bgSize   = bgSprite:getContentSize()

    -- 内部背景
    local innerBG = ccui.Scale9Sprite:create("c_54.png")
    innerBG:setPreferredSize(cc.size(440, 130))
    innerBG:setPosition(cc.p(bgSize.width*0.5, bgSize.height*0.21))
    bgSprite:addChild(innerBG)

    --============上半部分===========--
    -- 背景框
    local imageName1 = isSpecial and "c_4.png" or "c_3.png"
    -- 天赋图片
    local iamgeName2 = string.format("%s.png", talItem.pic)

    -- 技能图标框
    bgSprite:addChild(ui.newSprite(imageName1):setPosition(cc.p(bgSize.width*0.2, bgSize.height*0.6)):setScale(1.18))

    -- 天赋图片
    bgSprite:addChild(ui.newSprite(iamgeName2):setPosition(cc.p(bgSize.width*0.2, bgSize.height*0.6)))

    -- 技能名字
    local label_1 = ui.newLabel({
        text  = "【"..talItem.name.."】",
        size  = 28,
        color = ColorList.ccBlack,
        x     = bgSize.width*0.32,
        y     = bgSize.height*0.72,
        anchorPoint = cc.p(0, 1),
        })
    bgSprite:addChild(label_1)

    -- 天赋描述
    local talentIntro = PetHelper.getPetTalentIntroduce({petInfo=petInfo, talentId = talItem.ID})

    -- 天赋描述
    local label_2 = ui.newLabel({
        text  = talentIntro,
        size  = 24,
        color = ColorList.ccGreen,
        -- needOutLine = true,
        x     = bgSize.width*0.35,
        y     = bgSize.height*0.63,
        anchorPoint = cc.p(0, 1),
        dimensions  = cc.size(260, 0)
    })
    bgSprite:addChild(label_2)


    --============下半部分===========--
    -- 1:需要激活上一层/2:每层只能激活一个天赋/3:天赋已到最高等级
    if pageType == 1 then
        local label = ui.newLabel({
            text  = TR("需要激活上一层"),
            x     = bgSize.width*0.5,
            y     = bgSize.height*0.21,
            needOutLine = true
        })
        bgSprite:addChild(label)
    elseif pageType == 2 then
        local label = ui.newLabel({
            text  = TR("每层只能激活一个天赋"),
            x     = bgSize.width*0.5,
            y     = bgSize.height*0.21,
            needOutLine = true
        })
        bgSprite:addChild(label)
    elseif pageType == 3 then
        local label = ui.newLabel({
            text  = TR("天赋已到最高等级"),
            x     = bgSize.width*0.5,
            y     = bgSize.height*0.21,
            needOutLine = true
        })
        bgSprite:addChild(label)
    end
end

-- 天赋升级弹窗
--[[
    params:
        talItem             -- 天赋配置
        talInfo             -- 天赋信息
        retNode             -- 天赋节点
        isSpecial           -- 是否是特殊天赋
        petInfo             -- 战宠信息
        pageType            -- 1:需要激活上一层/2:每层只能激活一个天赋/3:天赋已到最高等级
--]]
function PetTrainLayer:showLevelUpLayer(params)
    local talItem   = params.talItem
    local talInfo   = params.talInfo
    local retNode   = params.retNode
    local isSpecial = params.isSpecial
    local petInfo   = params.petInfo

    -- 弹窗
    local layer = require("Common.ModalColorLayer").new({
        bgImage        = "c_25.jpg",
        closeBtnImage  = "c_15.png",
        bgSize         = cc.size(480, 420),
        title          = TR("天赋激活")
        })

    self:addChild(layer)

    -- 背景图
    local bgSprite = layer.mBgSprite
    local bgSize   = bgSprite:getContentSize()

    -- 内部背景
    local innerBG = ccui.Scale9Sprite:create("c_54.png")
    innerBG:setPreferredSize(cc.size(440, 130))
    innerBG:setPosition(cc.p(bgSize.width*0.5, bgSize.height*0.21))
    bgSprite:addChild(innerBG)

    --============上半部分===========--
    -- 背景框
    local imageName1 = isSpecial and "c_4.png" or "c_3.png"
    -- 天赋图片
    local iamgeName2 = string.format("%s.png", talItem.pic)

    -- 技能图标框
    bgSprite:addChild(ui.newSprite(imageName1):setPosition(cc.p(bgSize.width*0.2, bgSize.height*0.6)):setScale(1.18))

    -- 天赋图片
    bgSprite:addChild(ui.newSprite(iamgeName2):setPosition(cc.p(bgSize.width*0.2, bgSize.height*0.6)))

    -- 技能名字
    local label_1 = ui.newLabel({
        text  = "【"..talItem.name.."】",
        size  = 28,
        color = ColorList.ccBlack,
        x     = bgSize.width*0.32,
        y     = bgSize.height*0.72,
        anchorPoint = cc.p(0, 1),
        })
    bgSprite:addChild(label_1)

    -- 天赋描述
    local talentIntro = PetHelper.getPetTalentIntroduce({petInfo=petInfo, talentId = talItem.ID})

    -- 天赋描述
    local label_2 = ui.newLabel({
        text  = talentIntro,
        size  = 24,
        color = ColorList.ccGreen,
        -- needOuntLine = true,
        x     = bgSize.width*0.35,
        y     = bgSize.height*0.63,
        anchorPoint = cc.p(0, 1),
        dimensions  = cc.size(260, 0)
    })
    bgSprite:addChild(label_2)

    --============下半部分===========--
    -- 激活消耗 = 战宠自身/战宠自身碎片 + 战宠内丹 + 金币(价等为3消耗战宠本身，3以上消耗自身碎片)
    local costList = self:getCostList(talItem, talInfo, petInfo)
    local tempList1, tempList2 = {}, {}

    for i, v in ipairs(costList) do
        if not (math.floor(v.resourcetypeSub/100) == Resourcetype.ePlayerAttr) then
            table.insert(tempList1, v)
        else
            table.insert(tempList2, v)
        end
    end

    -- 除去人物资源外的消耗列表控件
    if #tempList1 ~= 0 then
        local sliderTableView = require("Common.SliderTableView").new({
            width             = 240,
            height            = 110,
            isVertical        = false,
            selItemOnMiddle   = false,
            itemCountOfSlider = function(sliderView)
                return #tempList1
            end,
            itemSizeOfSlider = function(sliderView)
                return 120, 110
            end,
            sliderItemAtIndex = function(sliderView, itemNode, index)
                local header = require("Common.CardNode").new({isBigCard = false})
                header:setCardData({
                    resourceTypeSub = tempList1[index +1].resourcetypeSub,
                    modelId         = tempList1[index +1].modelId,
                    num             = tempList1[index +1].count,
                    cardShowAttrs   = {CardShowAttr.eNum, CardShowAttr.eBorder, tempList1[index +1].resourcetypeSub==ResourcetypeSub.ePetDebris and CardShowAttr.eDebris}
                    })
                header:setAnchorPoint(cc.p(0, 0.5))
                header:setPosition(0, 55)
                itemNode:addChild(header)

                -- 消耗品为战宠自身，需要减1
                if tempList1[index+1].resourcetypeSub == ResourcetypeSub.ePet then
                    haveNum = PetHelper.countPetByModelId(tempList1[index +1].modelId, {
                        excludeIdList = {petInfo.Id},
                        Lv = 1,
                        activePointsNum = 0
                    })
                else
                    haveNum = NetworkResData:getGoodsCountByModelId(tempList1[index +1].modelId)
                end

                local needNum = tempList1[index +1].count
                local numberWithUnit = function(number)
                    return NumberToBigUnit(number or 0)
                end
                header.mShowAttrControl[CardShowAttr.eNum].label:setString(string.format("%s%s%s/%s",
                    haveNum < needNum and ColorList.red or "#00FFFC",
                    numberWithUnit(haveNum),
                    "#00FFFC",
                    numberWithUnit(needNum)
                    ))
            end,
            selectItemChanged = function(sliderView, selectIndex)
            end,
        })
        
        sliderTableView:setPosition(bgSize.width * 0.34, bgSize.height * 0.21)
        bgSprite:addChild(sliderTableView)
    end

    -- 消耗金币
    if #tempList2 ~= 0 then
        local label = ui.newLabel{
        text = string.format("{%s}%s%s",
                GetPlayerAttrImage(tempList2[1].resourcetypeSub),
                NetworkResData:getPlayerAttr(tempList2[1].resourcetypeSub) < tempList2[1].count and ColorList.red or ColorList.green,
                tempList2[1].count
            ),
            align = ui.TEXT_ALIGN_CENTER,
            x = bgSize.width  * 0.75 - 8,
            y = bgSize.height * 0.13
        }
        bgSprite:addChild(label)
    end

    -- 激活按钮
    local btn = ui.newButton({
        normalImage = "c_7.png",
        text        = TR("升级"),
        position    = cc.p(bgSize.width * 0.75, bgSize.height * 0.27),
        clickAction = function()
            print("升级")
            self:requestActiveTal({
                talItem   = talItem, 
                talInfo   = talInfo, 
                costList  = costList, 
                retNode   = retNode, 
                isSpecial = isSpecial, 
                btnType   = BtnType.eActive, 
                layerObj  = layer, 
                petInfo   = petInfo})
        end
    })
    bgSprite:addChild(btn)
end

-- 获取天赋激活/升级消耗列表
--[[
    params:
    talItem             -- 天赋配置信息
    talInfo             -- 天赋信息

    return:
    costList            -- 消耗列表
--]]
function PetTrainLayer:getCostList(talItem, talInfo, petInfo)
    local costList = {}
    local petModel = PetModel.items[petInfo.ModelId]

    -- 消耗列表
    local resList = string.split(talItem.perExp, "|")
    local index = 1
    if talInfo and talInfo.TalentNum < talItem.totalNum then
        index = talInfo.TalentNum + 1
    end

    -- 蓝色战宠消耗自身，蓝色以上消耗自身碎片
    if talItem.valueLv <= 3 then
        local tempList = {
            resourcetypeSub = ResourcetypeSub.ePet,
            modelId = petModel.ID,
            count = tonumber(resList[index]),
        }
        if tempList.count > 0 then
            table.insert(costList, tempList)
        end
    else
        -- 获取战宠碎片Id 
        local debrismodelId = AnalysisStrResList(petModel.rebornOutput)[1].modelId
        local tempList = {
            resourcetypeSub = ResourcetypeSub.ePetDebris,
            modelId = debrismodelId,
            count = tonumber(resList[index]),
        }
        if tempList.count > 0 then
            table.insert(costList, tempList)
        end
    end

    -- 战宠内丹等其他道具 + 金币等其他人物资源
    local tempList = AnalysisStrResList(talItem.perUseStr)

    for i, v in ipairs(tempList) do
        if v.count > 0 then
            table.insert(costList, v)
        end
    end

    return costList
end

-- 判断某个天赋节点激活/升级所需的资源是否足够
--[[
    params:
    talItem             -- 天赋配置
    talInfo             -- 天赋信息

    returns:
    isEnough            -- 所有资源是否足够
    nameList            -- 不够的资源名字列表
--]]
function PetTrainLayer:isResourceEnough(talItem, talInfo, petInfo)
    -- 消耗列表
    local costList = self:getCostList(talItem, talInfo, petInfo)
    -- 数量不足的资源列表
    local resList = {}
    local isEnough = false

    for i, v in ipairs(costList) do
        local haveNum = nil
        -- 注意：消耗品为战宠自身，需要减1
        if (math.floor(v.resourcetypeSub/100) == Resourcetype.ePet) then
            local curPet = self:getCurrentPetInfo()
            haveNum = PetHelper.countPetByModelId(v.modelId, {
                excludeIdList = {curPet and curPet.Id or self.mPetId},
                Lv = 1,
                activePointsNum = 0
            })
        else
            if v.resourcetypeSub == 1112 then
                haveNum = v.count
            else
                haveNum = NetworkResData:getGoodsCountByModelId(v.modelId)
            end
        end
        if haveNum < v.count then
            table.insert(resList, {resourcetypeSub = v.resourcetypeSub, modelId = v.modelId})
        end
    end
    if #resList == 0 then
        isEnough = true
    end

    return isEnough, resList
end

-------------------------------网络相关----------------------------------------
function PetTrainLayer:playUpgradeEffect()
    if tolua.isnull(self.mBgSprite) then
        return
    end
    if not tolua.isnull(self.mUpgradeEffect) then
        self.mUpgradeEffect:removeFromParent()
        self.mUpgradeEffect = nil
    end
    local okEff, effect = pcall(ui.newEffect, {
        parent = self.mBgSprite,
        effectName = "effect_ui_renwuqianghua",
        position = cc.p(self.mBgSize.width * 0.23, 30),
        loop = false,
        startListener = function()
            playEffect("sound_bw_hecheng.mp3")
        end,
        endRelease = true,
    })
    if okEff and effect then
        self.mUpgradeEffect = effect
    end
end

function PetTrainLayer:LvUpBtnClicked(num)
    if self.mIsUpgrading then return end
    local uuid = self.mPetId
    local num  = num or 1

    self.mIsUpgrading = true
    LoadingWait:begin()
    HttpRequest("Pet", "PetLvUp", {uuid, num}, function(response)
        LoadingWait:ends()
        self.mIsUpgrading = false
        if tolua and tolua.isnull and tolua.isnull(self) then return end
        if response and response.Status == 0 and type(response.Value) == "table" then
            local oldPet = NetworkResData:getPet(uuid, false) or self.mPetInfo or {}
            local oldTotalNum = tonumber(oldPet.TotalNum) or 0
            local petModelId = oldPet.ModelId
            local newData = response.Value

            NetworkResData:modifyPetItem(newData)
            self.mPetInfo = NetworkResData:getPet(uuid, false) or newData
            if not tolua.isnull(self.mTalentView) then
                self.mTalentDirty = true
            end

            -- 立即刷新数值与卡牌等级，不阻塞等待强化特效结束
            self:refreshLvUpTabInfo()
            self:updatePetBigCardLabels(self.mPetInfo)
            self:refreshPlayerAttrs({ResourcetypeSub.eDiamond, ResourcetypeSub.eGold, ResourcetypeSub.ePetEXP})

            local petModel = (self.mPetInfo.ModelId or petModelId) and PetModel.items[self.mPetInfo.ModelId or petModelId]
            if petModel and (petModel.valueLv or 0) >= 3 then
                local addPoints = (tonumber(newData.TotalNum) or 0) - oldTotalNum
                if addPoints > 0 then
                    ui.showFlashView({text=string.format(TR("获得%s%s%s点天赋点，快去激活天赋吧"), ColorList.red, addPoints, ColorList.white)})
                end
            end

            self:playUpgradeEffect()
        end
    end)
end

function PetTrainLayer:LvUpMaxBtnClicked()
    if self.mIsUpgrading then return end
    local uuid = self.mPetId
    if not uuid or uuid == EMPTY_ENTITY_ID then return end

    self.mIsUpgrading = true
    LoadingWait:begin()
    HttpRequest("Pet", "PetLvUpMax", {uuid}, function(response)
        LoadingWait:ends()
        self.mIsUpgrading = false
        if tolua and tolua.isnull and tolua.isnull(self) then return end
        if not response or response.Status ~= 0 or type(response.Value) ~= "table" then
            return
        end
        local oldPet = NetworkResData:getPet(uuid, false) or self.mPetInfo or {}
        local oldTotalNum = tonumber(oldPet.TotalNum) or 0
        local petModelId = oldPet.ModelId
        local newData = response.Value
        local levelsGained = tonumber(newData.LevelsGained) or 0
        if levelsGained <= 0 then
            if newData.Reason == "player_lv" then
                ui.showFlashView({text = TR("战宠等级不能超过玩家等级")})
            elseif newData.Reason == "no_exp" then
                ui.showFlashView({text = "Không đủ Kinh Nghiệm Sủng Vật!"})
            else
                ui.showFlashView({text = "Sủng Vật đã đạt cấp tối đa!"})
            end
            return
        end

        NetworkResData:modifyPetItem(newData)
        self.mPetInfo = NetworkResData:getPet(uuid, false) or newData
        if not tolua.isnull(self.mTalentView) then
            self.mTalentDirty = true
        end

        -- 立即刷新数值与卡牌等级，不阻塞等待强化特效结束
        self:refreshLvUpTabInfo()
        self:updatePetBigCardLabels(self.mPetInfo)
        self:refreshPlayerAttrs({ResourcetypeSub.eDiamond, ResourcetypeSub.eGold, ResourcetypeSub.ePetEXP})

        ui.showFlashView({text = string.format("Tăng tối đa +%d cấp!", levelsGained)})
        local petModel = (self.mPetInfo.ModelId or petModelId) and PetModel.items[self.mPetInfo.ModelId or petModelId]
        if petModel and (petModel.valueLv or 0) >= 3 then
            local addPoints = (tonumber(newData.TotalNum) or 0) - oldTotalNum
            if addPoints > 0 then
                ui.showFlashView({text = string.format(TR("获得%s%s%s点天赋点，快去激活天赋吧"), ColorList.red, addPoints, ColorList.white)})
            end
        end

        self:playUpgradeEffect()
    end)
end

-- 重置天赋
function PetTrainLayer:requestResetTal(uuid)
    if self.mIsUpgrading then return end
    self.mIsUpgrading = true
    LoadingWait:begin()
    HttpRequest("Pet", "ResetTal", {uuid}, function(response)
        LoadingWait:ends()
        self.mIsUpgrading = false
        if tolua and tolua.isnull and tolua.isnull(self) then return end
        if response and response.Status == 0 then
            local data = response.Value
            ui.showFlashView({text=TR("重置成功！")})

            -- 修改升级的战宠
            NetworkResData:modifyPetItem(data.PetInfo)
            self.mPetInfo = NetworkResData:getPet(uuid, false) or data.PetInfo
            if not tolua.isnull(self.mLvUpView) then
                self.mLvUpDirty = true
            end

            -- 原地更新天赋节点，不销毁/重建整棵天赋树
            self:refreshTalentViewInPlace(self.mPetInfo)
            self:updatePetBigCardLabels(self.mPetInfo)
            self:refreshPlayerAttrs({ResourcetypeSub.eDiamond, ResourcetypeSub.eGold, ResourcetypeSub.ePetEXP})
        end
    end)
end

-- 请求服务器，激活/升级天赋
--[[
    params:
        talItem             -- 天赋配置
        talInfo             -- 天赋信息
        costList            -- 消耗列表
        retNode             -- 天赋节点
        isSpecial           -- 是否是特殊天赋
        btnType             -- 按钮类型：激活/升级
        layerObj            -- 弹窗对象
        petInfo             -- 
--]]
function PetTrainLayer:requestActiveTal(params)
    local talItem   = params.talItem
    local talInfo   = params.talInfo
    local costList  = params.costList
    local retNode   = params.retNode
    local isSpecial = params.isSpecial
    local btnType   = params.btnType
    local layerObj  = params.layerObj
    local petInfo   = params.petInfo

    -- 资源不足提示
    local isEnough, resList = self:isResourceEnough(talItem, talInfo, petInfo)
    if not isEnough then
        for i, v in ipairs(resList) do
            -- 物品名称及颜色
            local item        = {type=v.resourcetypeSub, id=v.modelId}
            local resName     = Ctrl.getItemName(item)
            local itemQuality = Ctrl.getItemQuality(item)
            local resColor    = GetColorByQuality(itemQuality, 2, false)

            if v.resourcetypeSub == ResourcetypeSub.eGold then
                ui.showFlashView({text=TR("金币不足")})
            else
                local messageLayer 
                messageLayer = require("Common.MessageBoxLayer").new({
                    bgImage = "c_43.png",
                    title   = TR("提示"),
                    content = string.format(TR("#343434您的%s%s#343434不足，是否前往获取?"), resColor, resName),
                    closeBtnImage  = "",
                    middleBtnTitle = TR("确定"),
                    middleBtnCallback = function(target)
                        if NetworkResData:modulePlayerIsOpen(ModuleSub.eTeamhunt) then
                            print("前往获取")
                            game.replaceScene(require("Pet.PetTeamHuntScene").new())
                        end

                        messageLayer:removeFromParent()
                        messageLayer = nil

                        layerObj:removeFromParent()
                    end,
                })
                self:addChild(messageLayer)
            end

            break
        end
    else
        -- 可用天赋点数不足
        if petInfo.CanUseTalNum <= 0 then
            ui.showFlashView({text = TR("可用天赋点数不足")})
            return
        end

        -- 传递给服务端的消耗模型列表，需将人物属性、战宠内丹除去
        local petModel = PetModel.items[petInfo.ModelId]
        local petDebrisModelId = nil
        if petModel.valueLv > 3 then
            petDebrisModelId = AnalysisStrResList(petModel.rebornOutput)[1].modelId
        end

        -- 服务端要求：数据列表的最后一个参数 传战宠模型ID 或 对应的碎片模型ID
        if self.mIsUpgrading then return end
        self.mIsUpgrading = true
        LoadingWait:begin()
        HttpRequest("Pet", "ActiveTal", {petInfo.Id, talItem.ID, petDebrisModelId or petModel.ID}, function(response)
            LoadingWait:ends()
            self.mIsUpgrading = false
            if tolua and tolua.isnull and tolua.isnull(self) then return end
            if response and response.Status == 0 then
                local data = response.Value

                -- Universal Stack: HttpClient already applied Avatar.ModPet/DelPet; never delete by ConsumePetList here

                -- 修改升级的战宠
                NetworkResData:modifyPetItem(data.PetInfo)
                self.mPetInfo = NetworkResData:getPet(petInfo.Id, false) or data.PetInfo
                if not tolua.isnull(self.mLvUpView) then
                    self.mLvUpDirty = true
                end

                -- 移除弹窗
                if not tolua.isnull(layerObj) then
                    layerObj:removeFromParent()
                end

                -- 立即原地增量更新天赋树与大卡，不等待特效结束或重建整棵树
                self:refreshTalentViewInPlace(self.mPetInfo)
                self:updatePetBigCardLabels(self.mPetInfo)
                self:refreshPlayerAttrs({ResourcetypeSub.eDiamond, ResourcetypeSub.eGold, ResourcetypeSub.ePetEXP})
                ui.showFlashView({text=TR("激活成功")})

                self:playUpgradeEffect()
            end
        end)
    end
end

return PetTrainLayer