--[[
	文件名: GDM_ChipInfoLayer.lua
	描述: 神域争霸飞行器技能查看界面
	创建人: yuechunlin
	创建时间: 2017.4.12
--]]

local GDM_ChipInfoLayer = class("GDM_ChipInfoLayer", function ( ... )
	return require("Common.ModalColorLayer").new({
        bgImage 	  = "c_43.png",
        closeBtnImage = "c_15.png",
        title 		  = TR("镶嵌技能"),
        titleColor    = cc.c3b(246,217,8),
    })
end)

function GDM_ChipInfoLayer:ctor( selectedSlotIdx, refreshCallBack )
	self.mSelectedSlotIdx = selectedSlotIdx or 1
    self.mRefreshCallBack = refreshCallBack

	self.mPlaneModelId = GodDomainHelper:getMountModelId()
    self.mPlaneModel  = GoddomainMountModel.items[self.mPlaneModelId]
	
	self:createSkillSlot()
end

function GDM_ChipInfoLayer:createSkillSlot( ... )
    local function setSelectedMark( ... )
        if not self.mSlotNodeList then 
            return 
        end

        for i, v in ipairs(self.mSlotNodeList) do
            if i == self.mSelectedSlotIdx then
                v:setSelectedImg()
            else
                v:removeSelectedImg()
            end
        end
    end

    local tempSlotMax = self.mPlaneModel.slotMax

    -- 重新加载
    if self.mSlotNodeList then
        for i, v in ipairs(self.mSlotNodeList) do
            if not tolua.isnull(v) then
                v:removeFromParent()
            end
        end
    end
    self.mSlotNodeList = {}

    local centerPoint = cc.p(self.mBgSize.width / 2, self.mBgSize.height * 0.68)
    local center = (tempSlotMax + 1) / 2
    for slotId = 1, tempSlotMax do 
    	local tempInfo = GodDomainHelper:getChipInfoBySlot(slotId)
        local tempCard = require("Common.CardNode").new({
                isTouchEnabled = true,
            })

        local slotStatus = GodDomainHelper:checkSlotStatus(tempInfo)
        if slotStatus <= 0 then
            tempCard:setEmpty({CardShowAttr.eBorder}, "c_1.png", "c_99.png")
        elseif slotStatus == 1 then
            tempCard:setEmpty({CardShowAttr.eBorder}, "c_1.png")
            local tempSize = tempCard:getContentSize()

            ui.createGlitterSprite({
                filename = "c_58.png",
                parent   = tempCard,
                position = cc.p(tempSize.width / 2, tempSize.height / 2),
            })
        else
            tempCard:setCardData({
                resourceTypeSub = ResourcetypeSub.eChip,
                modelId         = tempInfo.ChipModelId,
                cardShowAttrs   = {CardShowAttr.eBorder, CardShowAttr.eChipType},
            })

            local tempModel = GoddomainChipModel.items[tempInfo.ChipModelId]
            local tempNameLabel = ui.newLabel({
                text        = tempModel.name,
                color       = GetColorByQuality(tempModel.quality, 1),
                font        = _FONT_PANGWA,
                size        = 18,
            })
            tempNameLabel:setPosition(cc.p(tempCard:getContentSize().width / 2, - 15))
            tempCard:addChild(tempNameLabel)
        end

        tempCard:setClickCallback(function ( ... )
            if self.mSelectedSlotIdx == slotId then
                return
            end

            if slotStatus <= 0 then
                local canUnLock, unLockSlotId = GodDomainHelper:checkSlotCanUnLock(slotId)
                if not canUnLock then
                    ui.showFlashView({text = TR("你只能依次解锁哦!")})
                    return
                end
            end

            self.mSelectedSlotIdx = slotId
            setSelectedMark()
            self:setChipInfo(tempInfo, slotStatus)
        end)

        local tempSize = tempCard:getContentSize()
        local tempPoint = cc.p(centerPoint.x + (slotId - center) * tempSize.width * 1.5, centerPoint.y)
        tempCard:setPosition(tempPoint)
        self.mBgSprite:addChild(tempCard)

        table.insert(self.mSlotNodeList, tempCard)
    end

    setSelectedMark()
    self:setChipInfo(GodDomainHelper:getChipInfoBySlot(self.mSelectedSlotIdx))
end

function GDM_ChipInfoLayer:setChipInfo( chipInfo, slotStatus )
    if tolua.isnull(self.mSkillInfoView) then
        self.mSkillInfoView = ccui.Widget:create()
        self.mBgSprite:addChild(self.mSkillInfoView)
    else
        self.mSkillInfoView:removeAllChildren()
    end

    local function setUnLock( ... )
        -- 解锁只能依次解锁,计算当前应该解锁哪一个
        local _, unLockSlotId = GodDomainHelper:checkSlotCanUnLock(1)
        local tempCostDiamond = GoddomainSlotPriceRelation.items[unLockSlotId].diamondPrice

        local tempLabel = ui.newLabel({
            text        = TR("你需要解锁才能够镶嵌技能哦!"),
            font        = _FONT_PANGWA,
            needOutLine = true,
        })
        tempLabel:setPosition(cc.p(self.mBgSize.width / 2, self.mBgSize.height * 0.4))
        self.mSkillInfoView:addChild(tempLabel)

        tempLabel = ui.newLabel({
            text        = string.format(TR("消耗{%s}#00FF00%d"), getDaibiImage(ResourcetypeSub.eDiamond, 0), tempCostDiamond),
            font        = _FONT_PANGWA,
            needOutLine = true,
        })
        tempLabel:setPosition(cc.p(self.mBgSize.width / 2, self.mBgSize.height * 0.3))
        self.mSkillInfoView:addChild(tempLabel)

        local tempBtn = ui.newButton({
            normalImage = "c_8.png",
            text        = TR("解 锁"),
            clickAction = function ( ... )
                self:requestBuySlot(unLockSlotId)
            end
        })
        tempBtn:setPosition(cc.p(self.mBgSize.width / 2, self.mBgSize.height * 0.2))
        self.mSkillInfoView:addChild(tempBtn)
    end

    local function setInsert( ... )
        local tempLabel = ui.newLabel({
            text        = TR("你当前还没有镶嵌技能哦!"),
            font        = _FONT_PANGWA,
            needOutLine = true,
        })
        tempLabel:setPosition(cc.p(self.mBgSize.width / 2, self.mBgSize.height * 0.4))
        self.mSkillInfoView:addChild(tempLabel)

        local tempBtn = ui.newButton({
            normalImage = "c_8.png",
            text        = TR("去镶嵌"),
            clickAction = function ( ... )
                local tempLayer = require("GodDomain.GDM_SelectedChipLayer").new(chipInfo, function ( Id )
                    self:requestCombatSkill(chipInfo.SlotId, Id)
                end)
                self:addChild(tempLayer)
            end
        })
        tempBtn:setPosition(cc.p(self.mBgSize.width / 2, self.mBgSize.height * 0.2))
        self.mSkillInfoView:addChild(tempBtn)
    end

    local function setUpLv( ... )
        local tempTable = {
            [1] = {
                title = TR("当前属性"),
                startPoint = cc.p(self.mBgSize.width * 0.3, self.mBgSize.height * 0.5),
                color      = ColorList.gold,
            },
            [2] = {
                title = TR("升级后属性"),
                startPoint = cc.p(self.mBgSize.width * 0.7, self.mBgSize.height * 0.5),
                color      = ColorList.green,
            },
        } 

        local buffAttrs = GodDomainHelper:getAttrAddition(chipInfo)
        for i, v in ipairs(tempTable) do
            -- 升级前后
            local tempSprite, tempLabel = ui.createLabelWithBg({
                bgFilename  = "ghfb_3.png",
                labelStr    = v.title,
                fontSize    = 22,
                alignType   = ui.TEXT_ALIGN_CENTER,
                offset      = -10,
                fontName    = _FONT_PANGWA,
                needOutLine = true,
            })
            tempSprite:setPosition(cc.p(v.startPoint.x + 10, v.startPoint.y))
            self.mSkillInfoView:addChild(tempSprite)

            local buffInfo = buffAttrs[i]
            local tempStr = TR("已达最大等级")
            if buffInfo then
                tempStr = string.format(TR("等级:%s%d"), v.color , chipInfo.ChipLv + (i - 1))
            end
            -- 等级变化
            tempLabel = ui.newLabel({
                text        = tempStr,
                font        = _FONT_PANGWA,
                needOutLine = true,
                size        = 20,
            })
            tempLabel:setPosition(cc.p(v.startPoint.x, v.startPoint.y - 40))
            self.mSkillInfoView:addChild(tempLabel)

            tempStr = TR("加成已满")
            if buffInfo then
                tempStr = string.format("%s:%s%+0.2f", buffInfo.buffName, v.color, buffInfo.buffVal)
            end
            tempLabel = ui.newLabel({
                text        = tempStr,
                font        = _FONT_PANGWA,
                needOutLine = true,
                size        = 20,
            })
            tempLabel:setPosition(cc.p(v.startPoint.x, v.startPoint.y - 80))
            self.mSkillInfoView:addChild(tempLabel)
        end

        local tempBtns = {
            {
                normalImage = "c_8.png",
                scale       = 0.85,
                position    = cc.p(self.mBgSize.width * 0.35, self.mBgSize.height * 0.2),
                text        = TR("升 级"),
                clickAction = function ( ... )
                    if GodDomainHelper.Cache:get("GodDomainState") >= 2 then
                        ui.showFlashView({text = TR("请先取消匹配再来升级哦")})
                        return
                    end

                    if not buffAttrs[2] then
                        ui.showFlashView({text = TR("你已升到最大等级了")})
                        return
                    end

                    local layer = require("GodDomain.GDM_SelectedChipUpLvLayer").new(chipInfo, function ( costStr )
                        if costStr ~= "" then
                            self:requestUpChipLv(chipInfo.ChipId, costStr)
                        end
                    end)
                    self:addChild(layer)
                end
            },
            {
                normalImage = "c_8.png",
                scale       = 0.85,
                position    = cc.p(self.mBgSize.width * 0.65, self.mBgSize.height * 0.2),
                text        = TR("更 换"),
                clickAction = function ( ... )
                    if GodDomainHelper.Cache:get("GodDomainState") >= 2 then
                        ui.showFlashView({text = TR("请先取消匹配再来更换哦")})
                        return
                    end
                    
                    local tempLayer = require("GodDomain.GDM_SelectedChipLayer").new(chipInfo, function ( Id )
                        self:requestCombatSkill(chipInfo.SlotId, Id)
                    end)
                    self:addChild(tempLayer)
                end
            }
        }
        for i, v in ipairs(tempBtns) do
            local tempBtn = ui.newButton(v)
            self.mSkillInfoView:addChild(tempBtn)
        end
    end

    local tempStatus = slotStatus
    if tempStatus == nil then
        tempStatus = GodDomainHelper:checkSlotStatus(chipInfo)
    end

    if tempStatus <= 0 then
        setUnLock()
    elseif tempStatus == 1 then
        setInsert()
    elseif tempStatus == 2 then
        setUpLv()
    end
end

-- 给某个卡槽上阵技能
function GDM_ChipInfoLayer:requestCombatSkill( slotIdx, id )
	LoadingWait:begin(self)
    HttpRequest("GoddomainChip", "GodDomainMountInlayChip", {id, slotIdx}, function( retVal )
        LoadingWait:ends()
        if retVal and retVal.Status == 0 then
            if IdIsValid(id) then
                local tempChipInfo = NetworkResData:getChipInfoById(id)
                tempChipInfo.MountModelId = GodDomainHelper:getMountModelId()
            else
                local tempSlotInfo = GodDomainHelper:getChipInfoBySlot(slotIdx)
                local tempChipInfo = NetworkResData:getChipInfoById(tempSlotInfo.ChipId)
                tempChipInfo.MountModelId = 0
            end

        	GodDomainHelper:setMountChipSlotInfo(retVal.Value.SlotInfo)

        	self:createSkillSlot()
            local _ = self.mRefreshCallBack and self.mRefreshCallBack()
        end
    end)
end

--  购买卡槽
function GDM_ChipInfoLayer:requestBuySlot( slotId )
    LoadingWait:begin(self)
    HttpRequest("GoddomainChip", "BuyGodDomainMountSolt", {}, function( retVal )
        LoadingWait:ends()
        if retVal and retVal.Status == 0 then
            local tempData = {
                SlotId      = slotId,
                ChipId      = EMPTY_ENTITY_ID,
                ChipModelId = 0,
                ChipLv      = 1,
                ChipExp     = 0,
            }
            local slotInfo = GodDomainHelper:getMountChipSlotInfo()
            table.insert(slotInfo, tempData)

            self.mSelectedSlotIdx = slotId
            self:createSkillSlot()

            local _ = self.mRefreshCallBack and self.mRefreshCallBack()
        end
    end)
end

-- 升级
function GDM_ChipInfoLayer:requestUpChipLv( chipId, costList )
    LoadingWait:begin(self)
    HttpRequest("GoddomainChip", "GodDomainChipLvUp", {chipId, costList}, function( retVal )
        LoadingWait:ends()
        if retVal and retVal.Status == 0 then
            GodDomainHelper:setMountChipSlotInfo(retVal.Value.SlotInfo)

            -- 先修改升级的数据
            local tempInfo = table.foreach(retVal.Value.SlotInfo, function ( k, v )
                if v.ChipId == chipId then
                    return v
                end
            end)

            local cacheChipInfo = tempInfo and NetworkResData:getChipInfoById(tempInfo.ChipId)
            if cacheChipInfo and tempInfo then
                cacheChipInfo.Lv = tempInfo.ChipLv
                cacheChipInfo.ChipExp = tempInfo.ChipExp
            end

            -- Universal Stack: HttpClient already merged Avatar.ChipInfo (partial decrement / Num<=0 delete)
            self:setChipInfo(GodDomainHelper:getChipInfoBySlot(self.mSelectedSlotIdx))
        end
    end)
end

return GDM_ChipInfoLayer