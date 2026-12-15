--[[
    文件名：GodIndiaBigTalResetLayer.lua
    描述： 铭刻天赋重置界面
    创建人：yejiyun
    创建时间：2017.09.22
-- ]]

local GodIndiaBigTalResetLayer = class("GodIndiaBigLvUpLayer", function(params)
    local layer 
    layer = require("Common.ModalColorLayer").new({
        color4B = cc.c4b(0, 0, 0, 120),
        title = TR("铭刻天赋重置"),
        bgImage = "c_43.png",     
        closeBtnImage = "c_15.png",       
        onCloseCallback = function()
            if params and params.closeCallback then 
                params.closeCallback(layer)
            else
                layer:removeFromParent()
            end
        end
    })
    return layer
end)

function GodIndiaBigTalResetLayer:ctor(params)
    self:loadParams(params)
    self:initData()
    self:createUI()
end


function GodIndiaBigTalResetLayer:loadParams(params)
    self.mCloseCallback = params and params.closeCallback
    self.mGodIndiaBigInfo = params and params.godIndiaBigInfo
    self.mSlotId = params and params.slotId
end

--初始数据
function GodIndiaBigTalResetLayer:initData()
    --已解锁天赋ID
    self.mUnlockedTalIds = {}
    if self.mGodIndiaBigInfo and self.mGodIndiaBigInfo.TalIDStr and self.mGodIndiaBigInfo.TalIDStr ~= "" then
        self.mUnlockedTalIds = string.split(self.mGodIndiaBigInfo.TalIDStr, ",")
    end
    self.mSeletedGodIndiaBigInfo = nil
end

function GodIndiaBigTalResetLayer:createUI()
    local relativePosX = self.mBgSize.width / 2

    --提示标签
    local tipLabel = ui.newLabel({
        text = TR("铭刻重置消耗同名铭刻"),
        needOutLine = true,
        align = ui.TEXT_ALIGN_CENTER,
    })
    tipLabel:setPosition(relativePosX, 380)
    self.mBgSprite:addChild(tipLabel)

    --添加铭刻卡牌
    local addCardNode 
    addCardNode = require("Common.CardNode").new({
        isBigCard = false,
        isTouchEnabled = true,
        onClickCallback = function(cardNode)
            local unEquippedData = GodIndiaHelper.getGodIndiaBigListOfUseToTalReset(self.mGodIndiaBigInfo.ModelId)
            local selectLayer = require("Equipment.GodIndiaSelectLayer").new({
                godIndiaType = GodIndiaHelper.GodIndiaType.eBig,
                unEquippedData = unEquippedData,
                unEquippedCallback = function (godIndiaBigInfo, layer)
                    addCardNode:setCardData({
                        resourceTypeSub = ResourcetypeSub.eGodIndiaBig,
                        instanceData = godIndiaBigInfo, 
                        cardShowAttrs = {CardShowAttr.eBorder, CardShowAttr.eLevel},
                    })
                    self.mSeletedGodIndiaBigInfo = godIndiaBigInfo
                    layer:removeFromParent()
                end
            })
            self:addChild(selectLayer)
        end
    })
    addCardNode:setEmpty({CardShowAttr.eBorder, CardShowAttr.eAddMark}, "c_1.png")
    addCardNode:setPosition(relativePosX, 280)
    self.mBgSprite:addChild(addCardNode)

    --确定按钮
    local talRestBtn = ui.newButton({
        normalImage = "c_7.png",
        text = TR("确定"),
        position = cc.p(self.mBgSize.width / 2, 150),
        clickAction = function()
            if not self.mSeletedGodIndiaBigInfo then
                ui.showFlashView{text = TR("请选择铭刻")}
                return
            end
            if #self.mUnlockedTalIds < 1 then
                ui.showFlashView{text = TR("还未解锁一个天赋")}
                return
            end
            self:requestRestTal()
        end
    })
    self.mBgSprite:addChild(talRestBtn)
end

--请求重置天赋
function GodIndiaBigTalResetLayer:requestRestTal()
    LoadingWait:begin(self)
    HttpRequest("GodindiaBig", "Reset", {self.mGodIndiaBigInfo.Id, {self.mSeletedGodIndiaBigInfo.Id}}, function(result)
        LoadingWait:ends()
        if result and result.Status == 0 then
            --更新数据
            self.mGodIndiaBigInfo.TalIDStr = result.Value.GodindiaBig.TalIDStr

            --删除已选择铭刻
            local deleteGodindiaBigList = {}
            table.insert(deleteGodindiaBigList, {Id = self.mSeletedGodIndiaBigInfo.Id})
            NetworkResData:deleteGodindiaBig(deleteGodindiaBigList)

            --修改缓存铭刻信息
            NetworkResData:modifyGodindiaBigOfSlotItem(self.mSlotId, self.mGodIndiaBigInfo)
            NetworkResData:modifyGodindiaBig(self.mGodIndiaBigInfo)
        end
        if self.mCloseCallback then 
            self.mCloseCallback(self)
        else
            self:removeFromParent()
        end
    end) 
end

return GodIndiaBigTalResetLayer
