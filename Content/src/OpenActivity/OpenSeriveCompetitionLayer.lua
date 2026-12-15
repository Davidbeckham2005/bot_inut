--[[
	文件名:OpenSeriveCompetitionLayer.lua
	描述:开服战力比拼
	创建人:ydl
	创建时间:2016.7.27
]]

local OpenSeriveCompetitionLayer = class("OpenSeriveCompetitionLayer",function()
	return require("Common.ModalColorLayer").new{
        bgImage = "c_36.png",
        title   = TR("开服战力比拼"),
        onCloseCallback = function(self)
            self:removeFromParent()
        end,
    }
end)

--创建七个按钮显示的图标
local ButtonList = {
	[1] = {type = 1,posx = 0.15},
	[2] = {type = 2,posx = 0.24},
	[3] = {type = 3,posx = 0.33},
	[4] = {type = 4,posx = 0.42},
	[5] = {type = 5,posx = 0.51},
	[6] = {type = 6,posx = 0.60},
	[7] = {type = 7,posx = 0.69},
}

function OpenSeriveCompetitionLayer:ctor()

	--获取背景大小
	self.mBgSize = self.mBgSprite:getContentSize()
	--创建七天按钮
  self.mSevenBtnList = {}
  --创建当前的天数
  self.mCurrentDay = 0
  --创建排行列表
  self.mRankList = {}
  --创建左部文本标签
  self.mLable1 = nil
  --创建右边文本标签
  self.mLable2 = nil
  --创建底部文本图标
  self.mLable3 = nil
  --创建一个时间来计时
  self.time = 0
  --创建一个结束时间
  self.mEndTime = 0
  --创建显示时间的标签
  self.mleftTimeLabel = nil
  --创建个人奖励
  self.mReward = nil
  --创建个人奖励已经领取的
  self.mRewardReceive = nil
  --创建三个牌子的奖励列表
  self.mRandRewardList = {}
  --创建一个listView
  self.mListView = nil
  --创建显示暂无排行的文本
  self.mEmptyLabel = nil
  --创建小红点列表
  self.mRedList = {}
  --创建小红点状态
  self.mRedStateList = {}
  --创建选中列表
  self.mSelectList = {}
	--初始化界面UI
	self:createUI()

	--请求排行状态信息
	self:requestRankInfo()
	
end

function OpenSeriveCompetitionLayer:createUI()
	local mountainSprite = cc.Sprite:create(getRandomSeasonImage())
    mountainSprite:setPosition(self.mBgSize.width / 2, self.mBgSize.height - 65)
    self.mBgSprite:addChild(mountainSprite)

    --添加一个图片背景
    local MainBg = cc.Sprite:create("kfzl_8.png")
    MainBg:setPosition(cc.p(self.mBgSize.width / 2 + 2, self.mBgSize.height / 2 - 40))
    self.mBgSprite:addChild(MainBg)

    --创建左侧的文字显示背景
   	local leftFontBg = ccui.Scale9Sprite:create("kfzl_1.png")
   	leftFontBg:setPreferredSize(cc.size(342,57))
   	leftFontBg:setPosition(cc.p(self.mBgSize.width * 0.30,self.mBgSize.height * 0.68))
   	self.mBgSprite:addChild(leftFontBg)

    local rewardBg = {
	   	[1] = {
	   		imageName = "kfzl_5.png",
	   		pos = cc.p(self.mBgSize.width * 0.18, self.mBgSize.height * 0.45)
	   	},
	   	[2]={
	   		imageName = "kfzl_4.png",
	   		pos = cc.p(self.mBgSize.width * 0.42, self.mBgSize.height * 0.45)
	   	},
	   	[3] = {
	   		imageName = "kfzl_3.png",
	   		pos = cc.p(self.mBgSize.width * 0.30, self.mBgSize.height * 0.30)
	   	},
   	}
    self.mRewardBg = rewardBg
   	--创建下方的三个奖励牌
   	for i=1,3 do
   		if rewardBg then
   			local pic = cc.Sprite:create(rewardBg[i].imageName)
   			pic:setPosition(rewardBg[i].pos)
   			self.mBgSprite:addChild(pic)
   		end
   	end

   	--创建listview背景
   	local listViewBg = ccui.Scale9Sprite:create("kfzl_1.png")
   	listViewBg:setPreferredSize(cc.size(447,363))
   	listViewBg:setPosition(cc.p(self.mBgSize.width * 0.71, self.mBgSize.height * 0.38))
   	self.mBgSprite:addChild(listViewBg)

    --创建右部标签
    self.mLable1 = self:createGoldFont("{FFFFFF}",cc.p(self.mBgSize.width * 0.49,self.mBgSize.height * 0.70),cc.p(0,0.5),19,self.mBgSprite)
    --创建底部标签
    self.mLable3 = self:createGoldFont("{FFFFFF}",cc.p(self.mBgSize.width * 0.3, self.mBgSize.height * 0.11),cc.p(0.5,0.5),24,self.mBgSprite)
    --创建左部标签
    self.mLable2 = self:createGoldFont("{FFFFFF}",cc.p(self.mBgSize.width * 0.14,self.mBgSize.height * 0.702),cc.p(0,0.5),19,self.mBgSprite)
end

function OpenSeriveCompetitionLayer:requestRewardAndButton()

    -- --检测所有的小红点
    self:CheckRedPot()

    if self.mCurrentDay > 0 then
        self:requestRankListByDay(self.mCurrentDay)
        --创建奖励
        self:createRewardByDay(self.mCurrentDay)
    else
        self:requestRankListByDay(1)
        --创建奖励
        self:createRewardByDay(1)
    end
    --创建7天显示的按钮
    self:createSevenButtonUI()
end

function OpenSeriveCompetitionLayer:createSevenButtonUI()
    dump(self.mCurrentDay)
    if self.mSevenBtnList and #self.mSevenBtnList == 0 then
        local fontNum = {"1,2","3","4","5","6","7","8"}
        --创建七天按钮
        for i=1,table.maxn(ButtonList) do

            local item = ButtonList[i]
            --添加选中的效果
            local selectSp = ui.newSprite("kfzl_9.png")
            selectSp:setScaleY(1.07)
            selectSp:setPosition(self.mBgSize.width * item.posx, self.mBgSize.height * 0.77)
            self.mBgSprite:addChild(selectSp,2)
            table.insert(self.mSelectList,selectSp)
            --初始时默认当前这一天
            selectSp:setVisible(i == self.mCurrentDay)
            --添加按钮
            local btn = ui.newButton({
            normalImage = (i == self.mCurrentDay and "c_7.png" or "c_84.png"),
            text = string.format(TR("第%s天"),fontNum[i]),
            fontSize = 28,
            position = cc.p(self.mBgSize.width * item.posx, self.mBgSize.height * 0.77),
            clickAction = function()
                self:createRewardByDay(i)
                self:requestRankListByDay(i)
                self:doSelectByCurrentDay(i)
             end    
            })
            btn:setScaleX(0.55)
            btn:setScaleY(0.8)
            btn.type = item.type
            self.mBgSprite:addChild(btn)
            table.insert(self.mSevenBtnList,btn)
        end
    end
end

function OpenSeriveCompetitionLayer:doSelectByCurrentDay(day)
    if self.mSelectList then
        --首先全部清空
        for i,v in ipairs(self.mSelectList) do
            v:setVisible(false)
        end
        for i,v in ipairs(self.mSelectList) do
            if i == day then
                v:setVisible(true)
                break
            end
        end
    end
end

--根据每天的情况来刷新小红点
function OpenSeriveCompetitionLayer:CheckRedPot()
    --与配置当中的表做比较
    local function createRedPoint(index)
        --在创建的时候就要注意其不能够重复
        if not self.mRedList[index] then
            local tempSprite = ui.createBubble({position = cc.p(self.mBgSize.width * (0.18 + 0.09 * (index - 1)), self.mBgSize.height * 0.79)})
            self.mBgSprite:addChild(tempSprite,10)
            tempSprite:setVisible(false)
            table.insert(self.mRedList,tempSprite)
        end
    end
    --创建7天的小红点
    for i=1,7 do
        createRedPoint(i)
    end

    --创建已经领取的图片
    local function createReceivePng(index)
        --在按钮上创建
        local pic = cc.Sprite:create("kfzlbp_23.png")
        pic:setPosition(cc.p(self.mBgSize.width * (0.17 + 0.09 * (index - 1)), self.mBgSize.height * 0.771))
        pic:setScale(0.75)
        self.mBgSprite:addChild(pic,10)
       
    end
    for i=1,#self.mRedStateList do
        if self.mRedStateList[i].State == 1 and i <= self.mCurrentDay then
          if self.mRedList[i] then
            self.mRedList[i]:setVisible(true)
          end 
        elseif self.mRedStateList[i].State == 2 and i <= self.mCurrentDay then
            if self.mRedList[i] then
                self.mRedList[i]:setVisible(false)
            end
            
        end
    end 
end


function OpenSeriveCompetitionLayer:refreshRedPot(day)
    if #self.mRedList > 0 and self.mRedList[day] then
        self.mRedList[day]:setVisible(false)
    end
end

function OpenSeriveCompetitionLayer:createTimeLable(day)

  local function createTime()
      if day == self.mCurrentDay then
        --创建结束时间
        self.mleftTimeLabel = self:createGoldFont("",cc.p(self.mBgSize.width * 0.3,self.mBgSize.height * 0.66),cc.p(0.5,0.5),19,self.mBgSprite)
        local strLeftTime = string.format("%s%s", TR("排行结算时间:"),formatTime(self.mEndTime - NetworkResData:getCurrentTime()))
        self.mleftTimeLabel:setString(strLeftTime)
        if self.mEndTime - NetworkResData:getCurrentTime() > 0 then 
            if self.mleftTimeLabel then 
                schedule(self.mleftTimeLabel, function()
                    local strLeftTime = string.format("%s%s", TR("排行结算时间:"), formatTime(math.round(self.mEndTime - NetworkResData:getCurrentTime())))
                    self.mleftTimeLabel:setString(strLeftTime)
                end, 1,false)
            end
        else
            self.mleftTimeLabel:removeFromParent()
            self.mleftTimeLabel = nil
            self.mleftTimeLabel = self:createGoldFont("",cc.p(self.mBgSize.width * 0.3,self.mBgSize.height * 0.66),cc.p(0.5,0.5),19,self.mBgSprite) 
            self.mleftTimeLabel:setString(string.format(TR("已结束")))              
        end
      elseif day > self.mCurrentDay then
          self.mleftTimeLabel = self:createGoldFont("",cc.p(self.mBgSize.width * 0.3,self.mBgSize.height * 0.66),cc.p(0.5,0.5),19,self.mBgSprite)
          self.mleftTimeLabel:setString(string.format(TR("未开始")))   
      else
          self.mleftTimeLabel = self:createGoldFont("",cc.p(self.mBgSize.width * 0.3,self.mBgSize.height * 0.66),cc.p(0.5,0.5),19,self.mBgSprite)
          self.mleftTimeLabel:setString(string.format(TR("已结束")))   
      end
  end  
  if not self.mleftTimeLabel then
      createTime()
  else
      self.mleftTimeLabel:removeFromParent()
      self.mleftTimeLabel = nil
      createTime()
  end 
end

function OpenSeriveCompetitionLayer:createListView(day)
    self.mListView = ccui.ListView:create()
    self.mListView:setContentSize(cc.size(447,350))
    self.mListView:setPosition(cc.p(self.mBgSize.width * 0.515, 63))
    self.mListView:setDirection(ccui.ScrollViewDir.vertical)
    self.mListView:setTouchEnabled(true)
    self.mListView:setBounceEnabled(true)
    self.mBgSprite:addChild(self.mListView)

    if #self.mRankList > 0 then
        if self.mEmptyLabel then
            self.mEmptyLabel:removeFromParent()
            self.mEmptyLabel = nil
        end
        for index, item in pairs(self.mRankList) do
            local cellSize = cc.size(442,114)
            local cell = ccui.Layout:create()
            cell:setContentSize(cellSize)
            self:createTaskItem(cellSize,cell,index,day)
            self.mListView:pushBackCustomItem(cell)
        end
    else
        if not self.mEmptyLabel then
            self.mEmptyLabel = cc.Sprite:create("c_136.png")
            self.mEmptyLabel:setPosition(cc.p(self.mBgSprite:getContentSize().width * 0.71, self.mBgSprite:getContentSize().height * 0.45))
            self.mEmptyLabel:setScale(0.7)
            self.mBgSprite:addChild(self.mEmptyLabel)
            local lableNoBossHint = ui.newLabel({
                text = TR("暂无排行!"),
                x = 435,
                y = 130,
                font = _FONT_TITLE,
                size = 32,
                color = ColorList.ccWhite,
                needOutLine = true,
                outlineColor = ColorList.ccOutline,
                align = ui.TEXT_ALIGN_CENTER,
                valign = ui.TEXT_ALIGN_CENTER
            })
            self.mEmptyLabel:addChild(lableNoBossHint)
        end 
    end
end

--创建黄色字体
function OpenSeriveCompetitionLayer:createGoldFont(txt,pos,anchorPos,fontSize,parent)
    local goldFontLabel = ui.newLabel({
        text = txt,
        font = _FONT_TITLE,                
        size = fontSize,                         
        color = cc.c3b(0xFB, 0xFE, 0x00),  
        needOutLine = true,                
        align = ui.TEXT_ALIGN_CENTER,       
        valign = ui.TEXT_VALIGN_CENTER, 
    })
    goldFontLabel:setPosition(pos)
    goldFontLabel:setMaxLineWidth(370)
    goldFontLabel:setAnchorPoint(anchorPos)
    parent:addChild(goldFontLabel)
    return goldFontLabel
end

function OpenSeriveCompetitionLayer:createTaskItem(size,item,index,day)
    --只显示前三个排名
    if index > 3 then return end
    --添加itemBg
    local itemBg = cc.Sprite:create("kfzl_6.png")
    itemBg:setPosition(cc.p(size.width / 2, size.height / 2))
    item:addChild(itemBg)

    local rankPng = cc.Sprite:create("kfzl_7.png")
    rankPng:setPosition(cc.p(size.width * 0.15,size.height / 2))
    item:addChild(rankPng)

   

    local function createStateImgeByName(str)
        local pic = cc.Sprite:create(str)
        pic:setScale(0.5)
        pic:setRotation(45)
        pic:setPosition(cc.p(size.width * 0.95,size.height * 0.75))
        item:addChild(pic)
    end

    local function createFont(txt,pos,anchorPos,fontSize,parent)
    local goldFontLabel = ui.newLabel({
        text = txt,
        font = _FONT_TITLE,                
        size = fontSize,                         
        color = cc.c3b(0xFB, 0xFE, 0x00),  
        needOutLine = true,                
    })
    goldFontLabel:setPosition(pos)
    goldFontLabel:setMaxLineWidth(370)
    goldFontLabel:setAnchorPoint(anchorPos)
    parent:addChild(goldFontLabel)
    return goldFontLabel
end

    if index <= 3 then
        local rankNum = {"1","2","3"}
        --创建排名字体
        if not rankNum[index] then return end
        self:createGoldFont(string.format(TR("第%s名"),rankNum[index]),cc.p(size.width * 0.12,size.height / 2),cc.p(0.5,0.5),24,item)
        if self.mRankList and #self.mRankList >0 then
            if self.mRankList[index] then
                local goodsCard = createCardNode({
                    resourceTypeSub = ResourcetypeSub.eHero, 
                    modelId = self.mRankList[index].HeadImageId,
                    num = 1, 
                    cardShowAttrs = {CardShowAttr.eBorder}, 
                    isTouch = true,
                    callFunc = function ( ... )
                       self:otherFormationRequest(self.mRankList[index].Id,self.mRankList[index].Score and self.mRankList[index].Score.Lv)
                    end
                })
                goodsCard:setPosition(size.width * 0.35,size.height * 0.52)
                item:addChild(goodsCard)
                createFont(string.format(TR("%s"), self.mRankList[index].Name),cc.p(size.width * 0.5, size.height * 0.75),cc.p(0, 0.5),22,item)
                if day == 1 then
                    createFont(string.format(TR("玩家等级:%d"),self.mRankList[index].Score.Lv or 0),cc.p(size.width * 0.5, size.height * 0.35),cc.p(0, 0.5),22,item)
                elseif day == 2 then
                    createFont(string.format(TR("关卡星数:%s"),NumberToBigUnit(self.mRankList[index].Score.Score or 0)),cc.p(size.width * 0.5, size.height * 0.35),cc.p(0, 0.5),22,item)
                elseif day == 3 then
                    createFont(string.format(TR("决斗排名:%d阶%d名"),self.mRankList[index].Score.HistoryMaxStep or 0,self.mRankList[index].Score.HistoryMaxRank or 0),cc.p(size.width * 0.5, size.height * 0.35),cc.p(0, 0.5),22,item)
                elseif day == 4 then
                    createFont(string.format(TR("品级总和:%s"),NumberToBigUnit(self.mRankList[index].Score.Score or 0)),cc.p(size.width * 0.5, size.height * 0.35),cc.p(0, 0.5),22,item)
                elseif day == 5 then
                    createFont(string.format(TR("最高伤害:%s"),NumberToBigUnit(self.mRankList[index].Score.Score or 0)),cc.p(size.width * 0.5, size.height * 0.35),cc.p(0, 0.5),22,item)
                elseif day == 6 then
                    createFont(string.format(TR("当前星数:%d"),self.mRankList[index].Score.MaxStarCount or 0),cc.p(size.width * 0.5, size.height * 0.35),cc.p(0, 0.5),22,item)
                elseif day == 7 then
                    createFont(string.format(TR("战力总和:%s"),NumberToBigUnit(self.mRankList[index].Score.Score or 0)),cc.p(size.width * 0.5, size.height * 0.35),cc.p(0, 0.5),22,item)
                end
            end
        end
       if day == self.mCurrentDay then
            if self.mEndTime - NetworkResData:getCurrentTime() > 0 then
                createStateImgeByName("kfzlbp_21.png")
            else
                createStateImgeByName("kfzlbp_22.png")
            end
          elseif day > self.mCurrentDay then
              createStateImgeByName("kfzlbp_21.png")
          else 
              createStateImgeByName("kfzlbp_22.png")

          end
    end
end

function OpenSeriveCompetitionLayer:createLabelByDay(day)
  --创建活动时间
  self:createTimeLable(day)

  if day <= 7 and day >=1 then
      if day == 1 then
        if self.mRedStateList[day].Score.Lv then
            if self.mRedStateList[day].Score.Lv >= OpencontestProject.items[day].personalCondition then
                self.mLable1:setString(string.format(TR("%s达到:({06FF00}%d{FBFE00}/%d)可以领取"),OpencontestProject.items[day].name,self.mRedStateList[day].Score.Lv,OpencontestProject.items[day].personalCondition))
            else
                self.mLable1:setString(string.format(TR("%s达到:({FF0000}%d{FBFE00}/%d)可以领取"),OpencontestProject.items[day].name,self.mRedStateList[day].Score.Lv,OpencontestProject.items[day].personalCondition))
            end
        else
            self.mLable1:setString(string.format(TR("%s达到:({FF0000}%d{FBFE00}/%d)可以领取"),OpencontestProject.items[day].name,0,OpencontestProject.items[day].personalCondition))
        end
         
      elseif day ==3 then
          if self.mRedStateList[day].Score.HistoryMaxStep then
              if self.mRedStateList[day].Score.HistoryMaxStep > 2 then
                  self.mLable1:setString(string.format(TR("%s达到:({06FF00}%d阶%d{FBFE00}/2阶%d)可以领取"),OpencontestProject.items[day].name,self.mRedStateList[day].Score.HistoryMaxStep,self.mRedStateList[day].Score.HistoryMaxRank or 0,OpencontestProject.items[day].personalCondition))
              elseif self.mRedStateList[day].Score.HistoryMaxStep == 2  then
                  if self.mRedStateList[day].Score.HistoryMaxRank then
                      if self.mRedStateList[day].Score.HistoryMaxRank <= OpencontestProject.items[day].personalCondition then
                          self.mLable1:setString(string.format(TR("%s达到:({06FF00}%d阶%d{FBFE00}/2阶%d)可以领取"),OpencontestProject.items[day].name,self.mRedStateList[day].Score.HistoryMaxStep,self.mRedStateList[day].Score.HistoryMaxRank,OpencontestProject.items[day].personalCondition))
                      else
                          self.mLable1:setString(string.format(TR("%s达到:({FF0000}%d阶%d{FBFE00}/2阶%d)可以领取"),OpencontestProject.items[day].name,self.mRedStateList[day].Score.HistoryMaxStep,self.mRedStateList[day].Score.HistoryMaxRank,OpencontestProject.items[day].personalCondition))
                      end
                  else
                      self.mLable1:setString(string.format(TR("%s达到:({FF0000}%d阶%d{FBFE00}/2阶%d)可以领取"),OpencontestProject.items[day].name,self.mRedStateList[day].Score.HistoryMaxStep,0,OpencontestProject.items[day].personalCondition))
                  end
              else
                  self.mLable1:setString(string.format(TR("%s达到:({FF0000}%d阶%d{FBFE00}/2阶%d)可以领取"),OpencontestProject.items[day].name,self.mRedStateList[day].Score.HistoryMaxStep,self.mRedStateList[day].Score.HistoryMaxRank or 0,OpencontestProject.items[day].personalCondition))
              end
          else
              self.mLable1:setString(string.format(TR("%s达到:({FF0000}%d阶%d{FBFE00}/2阶%d)可以领取"),OpencontestProject.items[day].name,0,self.mRedStateList[day].Score.HistoryMaxRank or 0,OpencontestProject.items[day].personalCondition))
          end
      elseif day == 6 then
          if self.mRedStateList[day].Score.MaxStarCount then
              if self.mRedStateList[day].Score.MaxStarCount >= OpencontestProject.items[day].personalCondition then
                  self.mLable1:setString(string.format(TR("%s达到:({06FF00}%d{FBFE00}/%d)可以领取"),OpencontestProject.items[day].name,self.mRedStateList[day].Score.MaxStarCount,OpencontestProject.items[day].personalCondition))
              else
                  self.mLable1:setString(string.format(TR("%s达到:({FF0000}%d{FBFE00}/%d)可以领取"),OpencontestProject.items[day].name,self.mRedStateList[day].Score.MaxStarCount,OpencontestProject.items[day].personalCondition))
              end
          else
              self.mLable1:setString(string.format(TR("%s达到:({FF0000}%d{FBFE00}/%d)可以领取"),OpencontestProject.items[day].name,0,OpencontestProject.items[day].personalCondition))
          end
          
      else
          local currentItem = nil
          if self.mRedStateList[day].Score.Score then
              currentItem =  NumberToBigUnit(self.mRedStateList[day].Score.Score)
              if self.mRedStateList[day].Score.Score >= OpencontestProject.items[day].personalCondition then
                  self.mLable1:setString(string.format(TR("%s达到:({06FF00}%s{FBFE00}/%s)可以领取"),OpencontestProject.items[day].name,currentItem,OpencontestProject.items[day].personalCondition and NumberToBigUnit(OpencontestProject.items[day].personalCondition)))
              else
                 self.mLable1:setString(string.format(TR("%s达到:({FF0000}%s{FBFE00}/%s)可以领取"),OpencontestProject.items[day].name,currentItem,OpencontestProject.items[day].personalCondition and NumberToBigUnit(OpencontestProject.items[day].personalCondition)))
              end
          else
              currentItem = "0"
              self.mLable1:setString(string.format(TR("%s达到:({FF0000}%s{FBFE00}/%s)可以领取"),OpencontestProject.items[day].name,currentItem,OpencontestProject.items[day].personalCondition and NumberToBigUnit(OpencontestProject.items[day].personalCondition)))
          end
      end
  end
  local bottomTxtList = {"Cấp cao nhất","Nhiều sao ải nhất","Hạng cao nhất","Trang bị mạnh nhất","Sát thương cao nhất","Nhiều sao Địa Huyệt nhất","Chiến lực cao nhất"}
  if bottomTxtList[day] then
      self.mLable3:setString(string.format(TR("%s"),bottomTxtList[day]))
  end
  if day <= 7 and day >=1 then
      if day == 3 then
          self.mLable2:setString(string.format(TR("{FBFE00}%s达到{06FF00}2阶%s{FBFE00}可参与争夺"),OpencontestProject.items[day].name,NumberToBigUnit(OpencontestProject.items[day].rankCondition)))
      else
          self.mLable2:setString(string.format(TR("{FBFE00}%s达到{06FF00}%s{FBFE00}可参与争夺"),OpencontestProject.items[day].name,NumberToBigUnit(OpencontestProject.items[day].rankCondition)))
      end
  end
end

function OpenSeriveCompetitionLayer:createRewardReceive()
  local function createPng()
      self.mRewardReceive = cc.Sprite:create("kfzlbp_23.png")
      self.mRewardReceive:setPosition(cc.p(self.mBgSize.width * 0.871, self.mBgSize.height * 0.765))
      self.mBgSprite:addChild(self.mRewardReceive,10)
  end
    if not self.mRewardReceive then
        createPng()
    else
        self.mRewardReceive:removeFromParent()
        self.mRewardReceive = nil
        createPng()
    end
end

function OpenSeriveCompetitionLayer:createRewardByDay(day)
    local function createReward()
        local ret = AnalysisStrResList(OpencontestProject.items[day].personalRewards)
        if ret and ret[1] then
            self.mReward = createCardNode({
                resourceTypeSub = ret[1].resourcetypeSub, 
                modelId = ret[1].modelId,
                num =  ret[1].count,
                cardShowAttrs = {CardShowAttr.eBorder, CardShowAttr.eNum}, 
                isTouch = true,
            })
            self.mReward:setPosition(cc.p(self.mBgSize.width * 0.86,self.mBgSize.height * 0.74))
            self.mBgSprite:addChild(self.mReward)
        end
    end

    --创建个人奖励
    local function createPersonReward()
      if self.mRedStateList and #self.mRedStateList > 0 then
            if self.mRedStateList[day] and self.mRedStateList[day].State == 0 then
              createReward()
              if self.mRewardReceive then
                  self.mRewardReceive:removeFromParent()
                  self.mRewardReceive = nil
              end
            elseif self.mRedStateList[day] and self.mRedStateList[day].State == 2 then
              createReward()
              --创建领取成功的奖励 
              self:createRewardReceive()
            elseif self.mRedStateList[day] and self.mRedStateList[day].State == 1 then
                if self.mRewardReceive then
                  self.mRewardReceive:removeFromParent()
                  self.mRewardReceive = nil
                end
                if day <= self.mCurrentDay then
                    local ret = AnalysisStrResList(OpencontestProject.items[day].personalRewards)
                    if ret and ret[1] then
                        local ligthTag = 100
                        self.mReward = createCardNode({
                            resourceTypeSub = ret[1].resourcetypeSub, 
                            modelId = ret[1].modelId,
                            num =  ret[1].count,
                            cardShowAttrs = {CardShowAttr.eBorder, CardShowAttr.eNum}, 
                            isTouch = true,
                            callFunc = function( ... )
                               self:requestReceivePersonReward(day)
                               local pic = self.mReward:getChildByTag(ligthTag) 
                               if pic then
                                  pic:removeFromParent()
                               end
                            end
                        })
                        self.mReward:setPosition(cc.p(self.mBgSize.width * 0.86,self.mBgSize.height * 0.74))
                        self.mBgSprite:addChild(self.mReward)
                        --添加发光的效果
                        local lightPng = cc.Sprite:create("zy_30.png")
                        local spawn1 = cc.Spawn:create(cc.RotateBy:create(3.0, 360), cc.ScaleTo:create(1, 0.5), cc.FadeTo:create(1, 255 * 0.6))
                        local spawn2 = cc.Spawn:create(cc.RotateBy:create(3.0, 360),cc.ScaleTo:create(1, 0.7),cc.FadeTo:create(1, 255 * 0.85))
                        local sequence = cc.Sequence:create(spawn1, spawn2)
                        lightPng:setPosition(cc.p(45, 40))
                        self.mReward:addChild(lightPng, -1,ligthTag)
                        self.mReward.flash = lightPng
                        lightPng:runAction(cc.RepeatForever:create(sequence))
                    end
                else
                    createReward()
                end
            end
      end
    end

    if not self.mReward then
        createPersonReward()
    else
        self.mReward:removeFromParent()
        self.mReward = nil
        createPersonReward()
    end

    --创建三个牌子的奖励
    local function createThreeReward()
        local rewardlist = {}
        local reward = OpencontestRankingrewards.items[day]
        if reward then
            for i,v in ipairs(reward) do
                if v[i] then
                    table.insert(rewardlist,v[i])
                end   
            end
        end
        table.sort(rewardlist,function(a,b)
            return a.rankMin > b.rankMin
        end)

        for i = 1,#rewardlist do
            local ret = AnalysisStrResList(rewardlist[i].rewards)
            if ret and ret[1] then
                local card = createCardNode({
                    resourceTypeSub = ret[1].resourcetypeSub, 
                    modelId = ret[1].modelId,
                    num =  ret[1].count,
                    cardShowAttrs = {CardShowAttr.eNum}, 
                    isTouch = true,
                })
                card:setPosition(self.mRewardBg[i].pos)
                self.mBgSprite:addChild(card)
                self.mRandRewardList[i] = card
            end
        end
    end

    if not self.mRandRewardList then 
      return 
    end

    if #self.mRandRewardList <= 0 then 
       createThreeReward()
    else
        for i,v in pairs(self.mRandRewardList) do
            v:removeFromParent()
            self.mRandRewardList[i] = nil
        end
        createThreeReward()
    end
end


--网络请求

--获取当前奖励的领取的状况
function OpenSeriveCompetitionLayer:requestRankInfo()
   LoadingWait:begin(self)
    HttpRequest("GlobalOpencontestRank", "GetActiveRank", {}, 
      function(result)
        LoadingWait:ends()
        if result and result.Status == 0 then 
        	  dump(result.Value,"pppppppppp")
            self.mEndTime = result.Value.EndTime
            self.mCurrentDay = result.Value.RankType 
            self.mRedStateList = result.Value.OpencontestState
            self:requestRewardAndButton()
        end
    end)
end

--下面是根据其天数来获取其排行榜
function OpenSeriveCompetitionLayer:requestRankListByDay(day)
   LoadingWait:begin(self)
    HttpRequest("GlobalOpencontestRank", "GetRank", {day}, function(result)
        LoadingWait:ends()
        if result and result.Status == 0 then
          self.mRankList = result.Value.OpencontestRank
          dump(self.mRankList)
          if not self.mListView then
              --首次加载的listView根据时间
              self:createListView(day)
          else
              self.mListView:removeFromParent()
              self.mListView = nil
              self:createListView(day)
          end
          self:createLabelByDay(day)
        end
    end)
end

--下面就是领取当天的奖励
function OpenSeriveCompetitionLayer:requestReceivePersonReward(day)
   LoadingWait:begin(self)
    HttpRequest("GlobalOpencontestRank", "DrawReward", {day}, function(result)
        LoadingWait:ends()
        if result and result.Status == 0 then 
          result.Value.BaseGetGameResourceList = result.Value.BaseGetGameResourceList or {{}}
          if table.nums(result.Value.BaseGetGameResourceList[1] or {}) > 0 then
              ShowRewardGoods(result.Value.BaseGetGameResourceList)
          end
          self:requestRankInfo()
          --刷新小红点
          self:refreshRedPot(day)
          self:createRewardReceive()
        end
    end)
end

--- 查看其他玩家的阵容
function OpenSeriveCompetitionLayer:otherFormationRequest(playerId, playerLv)
    LoadingWait:begin(self)    --
    HttpRequest("Slot", "SlotFormations", {playerId},    -- PlayerId = playerId
        function(retVal)
            LoadingWait:ends()
            if retVal and retVal.Status == 0 then
                local tempLayer = require("Formation.PlayerFormationLayer").new({
                    isMyself = false,        -- 是不是玩家自己
                    formationInfo = retVal.Value, -- 阵容信息
                    battleSkills = retVal.SkillInfos,     -- 上阵的主角技能
                    combatPet = retVal.Value.CombatPet,
                    playerLv = playerLv,           -- 玩家等级
                })
                self:addChild(tempLayer)
                tempLayer:setPosition(cc.p(0, 0))
            end
        end)
end

return OpenSeriveCompetitionLayer