
--[[
    文件名: ShenHongScene.lua
    描述: 主角升红
    创建人: wangzhi
    创建时间: 2017.7.28
-- ]]
local Ctrl = require("Common.Ctrl")
require("Config.UpRedModel")
require("Config.TalModel")

-- 圆环上 东西的位置
local posOnRing = {cc.p(350, 60), cc.p(81, 105), cc.p(0, 310), cc.p(100, 595)
        , cc.p(610, 595), cc.p(755, 400), cc.p(575, 110)}

local imageVec = {
    {pos = cc.p(209, 55), pic = "blwd_7.png"},
    {pos = cc.p(81, 181), pic = "blwd_9.png"},
    {pos = cc.p(57, 391), pic = "blwd_6.png"},
    {pos = cc.p(222, 564), pic = "blwd_8.png"},
    {pos = cc.p(475, 562), pic = "blwd_5.png"},
    {pos = cc.p(611, 394), pic = "blwd_10.png"},
    {pos = cc.p(591, 187), pic = "blwd_16.png"},
}

local ShenHongScene = class("ShenHongScene",function()
    return ui.newScene("ShenHongScene")
end)

function ShenHongScene:ctor(isPushScene)
    self.mNeedNode = cc.Node:create() -- 升级需要的材料存放节点
    self.mIntroLbs = {}               -- 天赋描述lable列表

    self:setUI(isPushScene)
end

function ShenHongScene:setUI(isPushScene)
	-- 背景图
	local bgLayer = require("Common.CommonBgLayer").new({
        bgSprite       = "blwd_12.jpg",
        closeBtnImage  = "c_15.png",
        useBgAsParent  = true,
        needDealMargin = false,
        returnAction = function()
            --关闭按钮执行不同的操作
            if isPushScene then
                game.replaceScene(require("Practice.LightenStarScene").new(), "CCtransitionCrossFade", 0.15)
                return
            end
            game.replaceRootScene(require("Home.HomeScene").new(), "CCtransitionCrossFade", 0.3)
        end
    })
    self:addChild(bgLayer)

    -- 背景图
    local bgSprite = bgLayer.mBgSprite
    self.mBgSprite = bgSprite

    --创建一个win大小的Layer
    local winLayer = cc.Layer:create()
    winLayer:setContentSize(cc.Director:getInstance():getWinSize())
    self:addChild(winLayer)

    self.mWinLayer = {}
    self.mWinLayer.addChild = function(instance,target)
        -- body
        winLayer:addChild(target)
        local scaleX = cc.Director:getInstance():getWinSizeInPixels().width /  CONFIG_SCREEN_WIDTH
        local scaleY = cc.Director:getInstance():getWinSizeInPixels().height /  CONFIG_SCREEN_HEIGHT
        target:setScale(scaleX < scaleY and scaleX or scaleY)
    end

    --找到背景的宽高
    local layerW, layerH  = cc.Director:getInstance():getWinSize().width, cc.Director:getInstance():getWinSize().height
    --找到背景图的宽和高
    local spriteW,spriteH = bgLayer.mBgSprite:getContentSize().width, bgLayer.mBgSprite:getContentSize().height

    -- 属性板子
    local attributePanel = cc.Sprite:create("blwd_4.png")
    attributePanel:setPosition(layerW, 0)
    attributePanel:setAnchorPoint(cc.p(1, 0))
    self.mWinLayer:addChild(attributePanel)

    -- 规则按钮
    local ruleBtn = ui.newButton({
        normalImage = "zh_4.png",
        anchorPoint = cc.p(0, 1),
        position    = cc.p(20, layerH - 20),
        clickAction = function ()
            require("Data.Rule")
            ui.showRole(RuleDescription.eUpRed)
        end
    })
    self.mWinLayer:addChild(ruleBtn)

    -- 大佛sprite
    local foSprite = cc.Sprite:create("SH1.png")
    if foSprite then
        foSprite:setPosition(spriteW*0.39, spriteH*0.5)
        bgSprite:addChild(foSprite)
    end

    -- 环形sprite
    self.mRingSprite = cc.Sprite:create("SH2.png")
    if not self.mRingSprite then
        self.mRingSprite = cc.Node:create()
        self.mRingSprite:setContentSize(cc.size(666, 619))
        self.mRingSprite:setAnchorPoint(cc.p(0.5, 0.5))
    end
    self.mRingSprite:setPosition(spriteW*0.37, spriteH*0.5)
    bgSprite:addChild(self.mRingSprite)

    -- 材料节点
    self.mNeedNode:setLocalZOrder(10)
    self.mRingSprite:addChild(self.mNeedNode, 10)

    -- 天赋描述 激活按钮（字）
    local introLbPosY = attributePanel:getContentSize().height - 38
    for stepNum, item in ipairs(UpRedModel.items) do
        local des      = item.des
        local buffID   = string.split(item.talID, ",") and string.split(item.talID, ",")[1]
        -- 写死8月10日
        if stepNum == 7 then buffID = "" end
        --
        local talModel = buffID and TalModel.items[tonumber(buffID)]
        local intro    = talModel and talModel.intro

        -- 简介
        if des and string.len(des)~=0 then
            -- 天赋描述背景
        	local introBg = cc.Sprite:create("c_12.png")
        	introBg:setPosition(posOnRing[stepNum])
        	self.mRingSprite:addChild(introBg)

            -- 天赋描述
            local desLb = ui.newLabel{
                text        = des,
                x           = introBg:getContentSize().width  * 0.5,
                y           = introBg:getContentSize().height * 0.5,
                font        = _FONT_PANGWA,
                size        = 24,
            }
            introBg:addChild(desLb)
        end

        if intro and string.len(intro)~=0 then
            -- 天赋描述
            local introLb = ui.newLabel{
                text        = string.format(TR("天赋%d："), stepNum) .. intro,
                x           = attributePanel:getContentSize().width * 0.1,
                y           = introLbPosY,
                anchorPoint = cc.p(0, 1),
                dimensions  = cc.size(260, 0),
                font        = _FONT_PANGWA,
                color       = cc.c3b(0x58, 0x50, 0x45),
                size        = 19,
            }
            attributePanel:addChild(introLb)
            introLbPosY = introLbPosY - (string.len(intro)>=30 and 44 or 22)

            table.insert(self.mIntroLbs, introLb)
        end
    end

    self:reloadNodes()
end

-- 重载需要的材料
function ShenHongScene:reloadNodes()
    local heroList  = NetworkResData:getHeroList(true) or {}
    local mainSlot  = NetworkResData:getMainSlotInfo(true)
    local mainHeroId = mainSlot and mainSlot.HeroId or nil
    local pInfo     = NetworkResData:getPlayerInfo()
    local upRedStep = tonumber(pInfo and pInfo.UpRedStep) or 0 -- 升红等级

    for k, v in ipairs(heroList) do
        if mainHeroId and v.Id == mainHeroId then
            if v.UpRedStep ~= nil then
                upRedStep = tonumber(v.UpRedStep) or upRedStep
            end
            break
        end
    end

    if not tolua.isnull(self.mNeedNode) then
        self.mNeedNode:removeAllChildren()
    end

    -- 需要材料
    for stepNum, item in ipairs(UpRedModel.items) do
        local needTabel = item and item.use and AnalysisStrResList(item.use)
        local nodeList  = {}
        local enough    = true

        -- 奖励
        for index, item in ipairs(needTabel) do
            local tempCard, card = createCardNode({
                resourceTypeSub = item.resourcetypeSub,
                modelId         = item.modelId,
                num             = item.count,
                cardShowAttrs   = {CardShowAttr.eNum, CardShowAttr.eBorder},
                isTouch         = true,
            })
            tempCard:setScale(0.6)
            tempCard:setPosition(cc.p(index*110 - 30, 85))

            local haveNum = 0
            -- 金币
            if item.resourcetypeSub == ResourcetypeSub.eGold then
               haveNum = NetworkResData:getPlayerAttr(item.resourcetypeSub)
            end

            -- 道具
            if item.resourcetypeSub == ResourcetypeSub.eFunctionProps then
                haveNum = NetworkResData:getGoodsCountByModelId(item.modelId)
            end

            if card and card[CardShowAttr.eNum] and card[CardShowAttr.eNum].label then
                card[CardShowAttr.eNum].label:setString(string.format("%s/%s", NumberToBigUnit(haveNum), NumberToBigUnit(item.count)))
            end

            if haveNum < item.count then
                if card and card[CardShowAttr.eNum] and card[CardShowAttr.eNum].label then
                    card[CardShowAttr.eNum].label:setColor(cc.c3b(255, 0, 0))
                end

                -- 看看下一档够不够材料
                if upRedStep+1 == stepNum then
                    enough = false
                end
            end

            if stepNum <= upRedStep then
                tempCard:setVisible(false)
            end
            table.insert(nodeList, tempCard)
        end

        local node = Ctrl.linearLayout({
            nodes     = nodeList, 
            direction = "horizontal", 
            margin    = 5
        })
        node:setPosition(posOnRing[stepNum])
        node:setPositionY(posOnRing[stepNum].y - 45)
        self.mNeedNode:addChild(node)

        -- 下一集材料够不够: bỏ effect_shanguang (atlas baidi 909x512 gây khung trắng lớn đè nửa màn hình)
        -- Thay bằng hiệu ứng nhịp sáng/phóng to nhẹ ngay trên nút bậc kế tiếp (ziBtn) bên dưới.

        -- 激活按钮（字）
        if stepNum > upRedStep then
            local stepEnough = enough
            local curStepNum = stepNum
            local nextRequiredStep = upRedStep + 1
            local missingParts = {}
            for _, needItem in ipairs(needTabel or {}) do
                local curHave = 0
                local itemLabel = "Nguyên liệu"
                if needItem.resourcetypeSub == ResourcetypeSub.eGold then
                    curHave = NetworkResData:getPlayerAttr(needItem.resourcetypeSub) or 0
                    itemLabel = "Vàng"
                elseif needItem.resourcetypeSub == ResourcetypeSub.eFunctionProps then
                    curHave = NetworkResData:getGoodsCountByModelId(needItem.modelId) or 0
                    local gm = GoodsModel and GoodsModel.items and GoodsModel.items[needItem.modelId]
                    itemLabel = (gm and gm.name) or "Đan Tài Chất"
                end
                if curHave < needItem.count then
                    table.insert(missingParts, string.format("%s (%s/%s)", itemLabel, NumberToBigUnit(curHave), NumberToBigUnit(needItem.count)))
                end
            end
            local ziBtn = ui.newButton({
                normalImage = imageVec[curStepNum].pic,
                clickAction = function ()
                    local ok, err = xpcall(function()
                        if curStepNum ~= nextRequiredStep then
                            ui.showFlashView({
                                parent = self,
                                text = string.format("Hãy kích hoạt Thăng Hoa bậc %d trước!", nextRequiredStep),
                            })
                            return
                        end
                        if not stepEnough then
                            local reason = #missingParts > 0
                                and ("Chưa đủ nguyên liệu: " .. table.concat(missingParts, ", "))
                                or "Chưa đủ Đan Tài Chất hoặc Vàng để Thăng Hoa!"
                            ui.showFlashView({ parent = self, text = reason })
                            return
                        end
                        self:requestStepUp()
                    end, function(e)
                        return tostring(e)
                    end)
                    if not ok and ui and ui.showFlashView then
                        ui.showFlashView({ parent = self, text = "Lỗi Thăng Hoa: " .. tostring(err):sub(1, 140) })
                    end
                end
            })
            if ziBtn then
                if ziBtn.setTouchEnabled then ziBtn:setTouchEnabled(true) end
                if ziBtn.setSwallowTouches then ziBtn:setSwallowTouches(true) end
                ziBtn:setLocalZOrder(15)
                ziBtn:setPosition(imageVec[curStepNum].pos)
                if stepEnough and curStepNum == nextRequiredStep then
                    ziBtn:runAction(cc.RepeatForever:create(cc.Sequence:create(
                        cc.ScaleTo:create(0.55, 1.12),
                        cc.ScaleTo:create(0.55, 1.0)
                    )))
                end
                self.mNeedNode:addChild(ziBtn, 15)
            end
        end
    end

    -- 刷新天赋介绍的颜色
    for stepNum, label in ipairs(self.mIntroLbs) do
        if upRedStep >= stepNum then
            label:setColor(cc.c3b(0x1F, 0x92, 0x00))
        else
            label:setColor(cc.c3b(0x00, 0x00, 0x00))
        end
    end

    -- Nút Thăng Hoa nhanh ngay phía trên bảng thuộc tính (dễ bấm trên cả Windows & Mobile)
    if self.mQuickStepBtn and not tolua.isnull(self.mQuickStepBtn) then
        self.mQuickStepBtn:removeFromParent()
        self.mQuickStepBtn = nil
    end
    if upRedStep < #UpRedModel.items then
        local nextStep = upRedStep + 1
        local nextItem = UpRedModel.items[nextStep]
        local nextNeed = nextItem and nextItem.use and AnalysisStrResList(nextItem.use) or {}
        local nextMissing = {}
        for _, needItem in ipairs(nextNeed) do
            local curHave = 0
            local itemLabel = "Nguyên liệu"
            if needItem.resourcetypeSub == ResourcetypeSub.eGold then
                curHave = NetworkResData:getPlayerAttr(needItem.resourcetypeSub) or 0
                itemLabel = "Vàng"
            elseif needItem.resourcetypeSub == ResourcetypeSub.eFunctionProps then
                curHave = NetworkResData:getGoodsCountByModelId(needItem.modelId) or 0
                local gm = GoodsModel and GoodsModel.items and GoodsModel.items[needItem.modelId]
                itemLabel = (gm and gm.name) or "Đan Tài Chất"
            end
            if curHave < needItem.count then
                table.insert(nextMissing, string.format("%s (%s/%s)", itemLabel, NumberToBigUnit(curHave), NumberToBigUnit(needItem.count)))
            end
        end
        local layerW = cc.Director:getInstance():getWinSize().width
        local quickBtn = ui.newButton({
            normalImage  = "c_7.png",
            text         = string.format("Thăng Hoa (%d/7)", nextStep),
            outlineColor = ColorList.ccOutline,
            fontSize     = 22,
            outlineSize  = 2,
            position     = cc.p(layerW - 165, 375),
            clickAction  = function()
                if #nextMissing > 0 then
                    ui.showFlashView({
                        parent = self,
                        text = "Chưa đủ nguyên liệu: " .. table.concat(nextMissing, ", "),
                    })
                    return
                end
                self:requestStepUp()
            end,
        })
        if quickBtn then
            if quickBtn.setTouchEnabled then quickBtn:setTouchEnabled(true) end
            if quickBtn.setSwallowTouches then quickBtn:setSwallowTouches(true) end
            self.mWinLayer:addChild(quickBtn)
            self.mQuickStepBtn = quickBtn
        end
    end
end

-- 请求接口
function ShenHongScene:requestStepUp()
    LoadingWait:begin(self)
    HttpRequest("UpRed", "StepUp", {}, function(ret)
        LoadingWait:ends()
        if ret and ret.Status == 0 then
            --修改缓存
            NetworkResData:modifyHeroItem(ret.Value)

            -- 屏蔽层
            local layer = cc.Layer:create()
            
            --播放音效
            playEffect("sound_rw_tupo.mp3")

            local callFuc = function ()
                --刷新界面
                self:reloadNodes()

                local currentHeroLvinfor = NetworkResData:getMainSlotInfo(true)
                local heroList = NetworkResData:getHeroList(true)
                local hero

                for k, v in ipairs(heroList) do
                    if v.Id == NetworkResData:getMainSlotInfo(true).HeroId then
                        hero = v
                    end
                end

                --弹出武将进阶详细信息展示界面
                local breakLayer
                breakLayer = require("Hero.HeroBreakInforLayer").new({
                    type            = HeroEnhance.eShenHong,
                    modelID         = currentHeroLvinfor.HeroModelId,
                    hero            = hero,
                    Id              = currentHeroLvinfor.HeroId,
                    onCloseCallback = function(infoLayer)
                        breakLayer:removeFromParent()
                        layer:removeFromParent()
                    end
                })
                cc.Director:getInstance():getRunningScene():addChild(breakLayer, 255)
            end

            local finishDone = false
            local function finishStepUp()
                if finishDone then return end
                finishDone = true
                callFuc()
            end

            ui.newEffect({
                parent          = self.mBgSprite,
                effectName      = "effect_ui_renwutupo",
                animation       = "bao",
                position        = cc.p(self.mBgSprite:getContentSize().width * 0.36, 250),
                loop            = false,
                endRelease      = true,
                startListener   = function()
                    if not tolua.isnull(layer) and not layer:getParent() then
                        self:addChild(layer)
                        ui.registerSwallowTouch({node = layer})
                    end
                end,
                completeListener = function()
                    finishStepUp()
                end,
            })
            performWithDelay(self, function()
                finishStepUp()
            end, 1.5)
        elseif ret and ret.Status ~= 0 then
            ui.showFlashView({
                parent = self,
                text = (ret.Message and tostring(ret.Message) ~= "") and tostring(ret.Message) or ("Thăng Hoa thất bại (mã " .. tostring(ret.Status) .. ")"),
            })
        end
    end)
end

return ShenHongScene
