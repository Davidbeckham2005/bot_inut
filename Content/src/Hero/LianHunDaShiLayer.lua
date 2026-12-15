--[[
	文件:LianHunDaShiLayer
	描述:炼魂大师弹出界面
	作者:ydl
	时间:2016.4.18

]]

--获取配置文件
require("Config.HeroModel")
require("Config.LiantiDashiRelation")

local LianHunDaShiLayer = class("LianHunDaShiLayer",function ()

	return require("Common.ModalColorLayer").new{
		bgImage = "c_36.png",
        title   = TR("炼体大师"),
        onCloseCallback = function(self)
        	if self.onCloseCallback then
                self.onCloseCallback(self)
            else
                self:removeFromParent()
            end
        end,
	}	
end)

local mLianhudashi = {}

for _,v in pairs(LiantiDashiRelation.items) do
    table.insert(mLianhudashi, v)
end

--下面就是对其排序
table.sort(mLianhudashi, function (a, b)
    return a.liantiDashiStep < b.liantiDashiStep
end)



function LianHunDaShiLayer:ctor(params)
	self.onCloseCallback = params and params.onCloseCallback
	self:createUI()
end

--初始化界面
function LianHunDaShiLayer:createUI()
	local tmpSprite = cc.Sprite:create("c_20.png")
    tmpSprite:setPosition(self.mBgSize.width / 2, self.mBgSize.height - 100)
    self.mBgSprite:addChild(tmpSprite)

    local mountainSprite = cc.Sprite:create(getRandomSeasonImage())
    mountainSprite:setPosition(self.mBgSize.width / 2, self.mBgSize.height - 65)
    self.mBgSprite:addChild(mountainSprite)

    --添加左侧背景
    local leftBg = cc.Sprite:create("bb_3.png")
    leftBg:setScaleX(0.5)
    leftBg:setScaleY(0.9)
    leftBg:setPosition(self.mBgSize.width / 3 - 120, self.mBgSize.height - leftBg:getContentSize().height / 2 - 100)
    self.mBgSprite:addChild(leftBg)

    --设置一个当前的等级
    self.mRecentLevel = self:getRecentliantiLevel()
    local title2 = ui.newLabel{
    	text = string.format(TR("{FBFE00}炼体大师{06FF00}%d{FBFE00}级"),self.mRecentLevel),
    	size = 28,
    	needShadow = true,
    	font = _FONT_TITLE,
    	needOutLine = true,
	}
	title2:setPosition(250, 460)
	self.mBgSprite:addChild(title2)

    
    -- 
    --讨论 0 级的情况 
    if self.mRecentLevel == 0 then
            self:setRecentlevelUI(self.mRecentLevel,nil,nil)
            for k,v in pairs(mLianhudashi) do
                if self.mRecentLevel + 1 == v.liantiDashiStep then
                    self:setnextLevelUI(mLianhudashi[self.mRecentLevel + 1].needLiantiLv,mLianhudashi[self.mRecentLevel + 1].DAMADDR,mLianhudashi[self.mRecentLevel + 1].DAMCUTR)
                end
                break
            end
    else
        for k,v in pairs(mLianhudashi) do
            if self.mRecentLevel == v.liantiDashiStep and self.mRecentLevel < #mLianhudashi + 1 then
                    self:setRecentlevelUI(self.mRecentLevel,v.DAMADDR,v.DAMCUTR)
                if self.mRecentLevel  < #mLianhudashi then
                    self:setnextLevelUI(mLianhudashi[self.mRecentLevel + 1].needLiantiLv,mLianhudashi[self.mRecentLevel + 1].DAMADDR,mLianhudashi[self.mRecentLevel + 1].DAMCUTR)
                elseif  self.mRecentLevel == #mLianhudashi then
                     local title6= ui.newLabel{
                        text = TR("已达到最高等级"),
                        size = 28,
                        color = ColorList.ccBlack,
                        needShadow = true,
                        shadowColor = ColorList.ccWhite,
                    }
                    title6:setPosition(250, 180)
                    self.mBgSprite:addChild(title6)
                end
                break
            end
        end

    end


	local nextSp1 = cc.Sprite:create("c_35.png")
	nextSp1:setScaleY(0.7)
    nextSp1:setScaleX(1.5)
	nextSp1:setPosition(300, 235)
	leftBg:addChild(nextSp1)

	local nextSp2 = cc.Sprite:create("c_35.png")
    nextSp2:setScaleX(1.5)
	nextSp2:setScaleY(0.7)
	nextSp2:setPosition(300, 215)
	leftBg:addChild(nextSp2)

	

	local bgPosList = {
		cc.p(583,429),
		cc.p(583,287),
		cc.p(583,145),
		cc.p(894,429),
		cc.p(894,287),
		cc.p(894,145),
	}

	local iconBgPosList = {
		cc.p(495,429),
		cc.p(495,287),
		cc.p(495,145),
		cc.p(810,429),
		cc.p(810,287),
		cc.p(810,145)

	}	

	local namelabelPosList = {
		cc.p(570,455),
		cc.p(570,310),
		cc.p(570,170),
		cc.p(885,455),
		cc.p(885,310),
		cc.p(885,170)
	}

	local progressBarPosList = {
		cc.p(630,405),
		cc.p(630,260),
		cc.p(630,120),
		cc.p(950,405),
		cc.p(950,260),
		cc.p(950,120),
	}


    --下面就是通过其获取其人物信息(获取其中的六个人物的信息)
    local heroList = NetworkResData:getFormationInfo().SlotInfos
    dump(#heroList)
    for i,v in pairs(heroList) do
        --下面对于字符字符数大于5的字符串修改字体大小
        local fontsize = nil
        local strCnt = string.asciilen(HeroModel.items[v.HeroModelId].name)
        dump(HeroModel.items[v.HeroModelId].name)
        dump(strCnt)
        if strCnt > 10 then
            fontsize = 18
        else
            fontsize = 25
        end
        --创建名字文本
        local namelabel = ui.newLabel{
            text = string.format(TR("%s"),HeroModel.items[v.HeroModelId].name),
            color = ColorList.ccBlue,
            needShadow = true,
            font = _FONT_DEFAULT,
            needOutLine = true,
            size = fontsize,
        }
        namelabel:setAnchorPoint(cc.p(0, 0.5))
        namelabel:setPosition(namelabelPosList[i])
        self.mBgSprite:addChild(namelabel)

        --创建头像
       local playerHead = require("Common.CardNode").new({
            isBigCard = false, 
            isTouchEnabled = true, 
            onClickCallback = function()
            end,
        })
        playerHead:setHero({HeroModelId = v.HeroModelId or 0}, {}, false, nil, nil)
        playerHead:setPosition(iconBgPosList[i])
        self.mBgSprite:addChild(playerHead,1)

        --创建背景图
        if  bgPosList[i] ~= nil then
            if i == 1 then 
                local bg = cc.Sprite:create("dz_3.png")
                bg:setScaleX(0.88)
                bg:setScaleY(0.9)
                bg:setPosition(bgPosList[1])
                self.mBgSprite:addChild(bg)
            else
                local bg = cc.Sprite:create("lhds_4.png")
                bg:setScaleX(0.48)
                bg:setScaleY(0.58)
                bg:setPosition(bgPosList[i])
                self.mBgSprite:addChild(bg)
            end
        end
        

        local iconBg = cc.Sprite:create("c_3.png")
        iconBg:setPosition(iconBgPosList[i])
        self.mBgSprite:addChild(iconBg)
        local hero = NetworkResData:getHero(v.HeroId)
        for k,v in pairs(mLianhudashi) do
            if self.mRecentLevel == 0 then
                 --创建进度条
                local progressBar = require("Common.ProgressBar").new({
                    barImage    = "sy_50.png",
                    bgImage     = "zdjs_11.png",
                    currValue   = hero.LiantiLv,
                    maxValue    = mLianhudashi[self.mRecentLevel + 1].needLiantiLv,
                    barType     = ProgressBarType.eHorizontal,
                    needLabel   = true,
                    font = _FONT_TITLE,
                    color = ColorList.ccWhite,
                    needOutline = true,
                    needShadow = true,
                    size = 24,
                })
                progressBar:setScaleX(0.7)
                progressBar:setPosition(progressBarPosList[i])
                self.mBgSprite:addChild(progressBar)
                break
            elseif self.mRecentLevel == v.liantiDashiStep then
                --创建进度条
                local progressBar = require("Common.ProgressBar").new({
                    barImage    = "sy_50.png",
                    bgImage     = "zdjs_11.png",
                    currValue   = hero.LiantiLv,
                    maxValue    = mLianhudashi[self.mRecentLevel + 1].needLiantiLv,
                    barType     = ProgressBarType.eHorizontal,
                    needLabel   = true,
                    font = _FONT_TITLE,
                    color = ColorList.ccWhite,
                    needOutline = true,
                    needShadow = true,
                    size = 24,
                })
                progressBar:setScaleX(0.7)
                progressBar:setPosition(progressBarPosList[i])
                self.mBgSprite:addChild(progressBar)
                break
            --讨论满级的情况
            elseif self.mRecentLevel == #mLianhudashi then
                local maxLevelLabel= ui.newLabel{
                    text =TR("已达到最高等级"),
                    size = 24,
                    --needShadow = true,
                    color = ColorList.ccWhite,
                }
                maxLevelLabel:setPosition(progressBarPosList[i])
                self.mBgSprite:addChild(maxLevelLabel)
                break
            end   
            
        end
    end
end

function LianHunDaShiLayer:setRecentlevelUI(level,_recentGongji,_recentjiacheng)
    local title3 = ui.newLabel{
        text = TR("目 前 等 级"),
        size = 28,
        color = ColorList.ccBlack,
    }
    title3:setPosition(250, 410)
    self.mBgSprite:addChild(title3)
    local title4 = ui.newLabel{
        text = TR("攻击加成:"),
        size = 26,
        color = ColorList.ccBlack,
    }
    title4:setPosition(200, 360)
    self.mBgSprite:addChild(title4)
    local showText = nil
    if _recentjiacheng == nil then
        showText = TR("无")
    else
        showText = string.format(TR("+%.1f%%"),_recentGongji / 100)
    end
    local recentJiacheng = ui.newLabel{
        text = showText,
        size = 26,
        color = ColorList.ccGreen,
        font = _FONT_TITLE,
        needOutLine = true,
        needShadow = true,

    }
    recentJiacheng:setAnchorPoint(0, 0.5)
    recentJiacheng:setPosition(300, 360)
    self.mBgSprite:addChild(recentJiacheng)

    local title5 = ui.newLabel{
        text = TR("伤害减免:"),
        size = 26,
        color = ColorList.ccBlack,
    }
    title5:setPosition(200, 320)
    self.mBgSprite:addChild(title5)

    local showText1 = nil
    if _recentjiacheng == nil then
        showText1 = TR("无")
    else
        showText1 = string.format(TR("+%.1f%%"),_recentjiacheng / 100)
    end

    local recentShangHai = ui.newLabel{
        text = showText1,
        size = 26,
        color = ColorList.ccGreen,
        needShadow = true,
        font = _FONT_TITLE,
        needOutLine = true,
    }
    recentShangHai:setAnchorPoint(0, 0.5)
    recentShangHai:setPosition(300, 320)
    self.mBgSprite:addChild(recentShangHai)

end

function LianHunDaShiLayer:setnextLevelUI(_needLianLv,_nextjiacheng,_nextGongji)
    local title6= ui.newLabel{
        text = TR("下 一 等 级"),
        size = 28,
        color = ColorList.ccBlack,
    }
    title6:setPosition(250, 210)
    self.mBgSprite:addChild(title6)

    local num6 = ui.newLabel{
        text = TR("6"),
        size = 26,
        needShadow = true,
        font = _FONT_TITLE,
        needOutLine = true,
    }
    num6:setPosition(130, 172)
    self.mBgSprite:addChild(num6)

    local title7 = ui.newLabel{
        text = TR("人都激活 "),
        size = 26,
        color = ColorList.ccBlack,
    }
    title7:setPosition(200, 170)
    self.mBgSprite:addChild(title7)

    local needlianti = ui.newLabel{
        text = string.format(TR("%s"),_needLianLv),
        size = 26,
        needShadow = true,
        font = _FONT_TITLE,
        needOutLine = true,
    }
    needlianti:setAnchorPoint(1, 0.5)
    needlianti:setPosition(285, 172)
    self.mBgSprite:addChild(needlianti)

    local title8 = ui.newLabel{
        text = TR("级炼体"),
        size = 26,
        color = ColorList.ccBlack,
    }
    title8:setPosition(350, 170)
    self.mBgSprite:addChild(title8)

    local title9 = ui.newLabel{
        text = TR("攻击加成:"),
        size = 26,
        color = ColorList.ccBlack,
    }
    title9:setPosition(200, 130)
    self.mBgSprite:addChild(title9)

    local nextJiacheng = ui.newLabel{
        text = string.format(TR("+%.1f%%"),_nextjiacheng / 100),
        size = 26,
        color = ColorList.ccGreen,
        needShadow = true,
        font = _FONT_TITLE,
        needOutLine = true,
    }
    nextJiacheng:setAnchorPoint(0, 0.5)
    nextJiacheng:setPosition(300, 130)
    self.mBgSprite:addChild(nextJiacheng)

    local title10 = ui.newLabel{
        text = TR("伤害减免:"),
        size = 26,
        color = ColorList.ccBlack,
    }
    title10:setPosition(200, 90)
    self.mBgSprite:addChild(title10)

    local nextShangHai = ui.newLabel{
        text =string.format(TR("+%.1f%%"),_nextGongji / 100),
        size = 26,
        color = ColorList.ccGreen,
        needShadow = true,
        font = _FONT_TITLE,
        needOutLine = true,
    }
    nextShangHai:setPosition(300, 90)
    nextShangHai:setAnchorPoint(0, 0.5)
    self.mBgSprite:addChild(nextShangHai)
end

function LianHunDaShiLayer:getRecentliantiLevel()
    local heroList = NetworkResData:getFormationInfo().SlotInfos
    for k,v in pairs(mLianhudashi) do
        local cnt = 0
        local maxLevelCnt = 0
        for m,n in pairs(heroList) do
            local hero = NetworkResData:getHero(n.HeroId)
            if hero and self:getMinLianLv() < v.needLiantiLv then
                    return k - 1
            --讨论满级的情况
            elseif hero and hero.LiantiLv == mLianhudashi[#mLianhudashi].needLiantiLv then
                    maxLevelCnt = maxLevelCnt + 1
            end
        end
        --讨论0级的情况
        --不满足6人上阵返回0级
        if #heroList < 6 then
            return 0
        --讨论满级
        elseif maxLevelCnt == #heroList then
            return #mLianhudashi
        end
        

    end
end

function LianHunDaShiLayer:getMinLianLv()
    local heroList = NetworkResData:getFormationInfo().SlotInfos
    local minLianTi =  NetworkResData:getHero(heroList[1].HeroId)
    local minLianLv = minLianTi.LiantiLv
    for m,n in pairs(heroList) do
        local hero = NetworkResData:getHero(n.HeroId)
        if not hero then
            minLianLv = 0
        end
        if hero.LiantiLv < minLianLv then
            minLianLv = hero.LiantiLv
        end
    end
    return minLianLv
end

return LianHunDaShiLayer