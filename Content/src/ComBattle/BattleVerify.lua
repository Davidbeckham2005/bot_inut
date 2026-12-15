--[[
文件名：BattleVerify
描述：测试用战斗校验部分，包括本地数据校验，服务器数据错误测试等
创建人：luoyibo
创建时间：2015.06.09
-- ]]

require("Config.HeroModel")
require("Config.AttackModel")
require("Config.FashionModel")
require("ComBattle.BattleDefine")
require("Config.QualityModel")
require("ComBattle.SkeletonAnimation")
require("Config.PetSkillModel")
local BattleVerify = {}

--[[ 测试普通战斗，前后端的计算结果 ]]
function BattleVerify:checkupNormal( filename )
    require("CSCommon.ServerInterface")
    require("CSCommon.jsonlua")

    filename = cc.FileUtils:getInstance():fullPathForFilename(filename)
    local file = io.open(filename, "r")
    if not file then return end
    local tmpString = file:read("*a")
    file:close()

    local jsonData = _json._decode(tmpString)
    local res1 , res2 , res3 , _ , _ = CheckBattleResult(_json._encode(jsonData) , jsonData.OperationDatas)
    if res1 == 1 then
        dump("校验初始化失败！")
    elseif res1 == 2 then
    dump("战斗逻辑版本号不对")
elseif res1 == 3 then
dump("校验失败！")
elseif res1 == 4 then
dump("生命校验不正确")
elseif res1 == 5 then
dump("资源版本号不正确")
else
dump("战斗结果："..(res1 and "True" or "False"))
end
dump("客户端：")
dump(res2)
dump("服务器端:")
dump(res3)
end

--[[ 测试pvp前后端计算结果 ]]
function BattleVerify:checkupPVP( filename )
    require("CSCommon.ServerInterface")
    require("CSCommon.jsonlua")

    filename = cc.FileUtils:getInstance():fullPathForFilename(filename)
    local file = io.open(filename, "r")
    if not file then return end
    local tmpString = file:read("*a")
    file:close()

    local jsonData = _json._decode(tmpString)
    local res1 , res2 , res3 , asdf , asdfa = CheckBattleResult(_json._encode(jsonData.FightInfo) , "[[{\"afk\":true,\"step\":1}]]")
    --asdfa = _json._decode(asdfa)
    --dump(asdfa)

    if res1 == 1 then
        dump("校验初始化失败！")
    elseif res1 == 2 then
    dump("战斗逻辑版本号不对")
elseif res1 == 3 then
dump("校验失败！")
elseif res1 == 4 then
dump("生命校验不正确")
elseif res1 == 5 then
dump("资源版本号不正确")
else
dump("战斗结果："..(res1 and "True" or "False"))
end

if jsonData.FightInfo.IsWinFight then
    dump("服务器计算结果："..(jsonData.FightInfo.IsWinFight == 1 and "True" or "False"))
end

if jsonData.FightInfo.IsWinFight == 1 and res1 then
    dump("校验成功")
elseif jsonData.FightInfo.IsWinFight == 0 and not res1 then
dump("校验成功")
else
dump("校验失败")
end

return jsonData
end

--本地校验 通过生命判断
local function checkHP(string_server , string_loacl)
require("CSCommon.jsonlua")
local serverData = _json._decode(string_server)
local localData = _json._decode(string_loacl)
if #serverData ~= #localData then
    dump("战斗场次不同 ， 服务器"..#serverData.." 本地"..#localData)
    return false
end
for i , v in ipairs(serverData) do
    for p , q in ipairs(v) do
        local locItem = localData[i] and localData[i][p]
        if locItem and q.PosId == locItem.PosId then
            if q.HP == locItem.HP and q.RP == locItem.RP then
            else
            dump("第"..i.."场第"..p.."位数据不同！！！！")
            return false
        end
    end
end
dump("第"..i.."场校验结束")
end
return true
end

--[[ 在测试模式下得自检 ]]
function BattleVerify:self_test(params)
    --校验数据
    require("CSCommon.ServerInterface")
    local result , hp1 , hp2 = CheckBattleResult(BattleData.battle.data, params.data)
    if params.result ~= result then
        dump("校验失败！！！")
        return
    end
    dump(hp1)
    dump(hp2)
    if checkHP(hp1 , hp2) then
        dump("校验成功！！！")
    else
    dump("校验失败！！！")
end
end

--人物与技攻的对应关系（测试用）
Test_SkillRelation = {
--阿蓖姬 : hero_abiji
[1001051] = "common_zhiliao",
[1002051] = "common_zhiliao",
--阿哞 : hero_ahong
[1001044] = "common_pugong02",
[1002044] = "hero_ahong_nuji",
--白骨怪 : hero_baiguguai
[1001148] = "common_pugong03",
[1002148] = "skill_jinzhan_qianpai_a_nuji",
--百鬼蝙蝠 : hero_baiguibianfu
[1001112] = "common_pugong02",
[1002112] = "skill_jinzhan_danti_b_nuji",
--白虎 : hero_baihu
[1001082] = "common_pugong03",
[1002082] = "skill_jinzhan_qianpai_a_nuji",
--白角 : hero_baijue
[1001100] = "common_zhiliao",
[1002100] = "skill_yuandi_qianpai_a_nuji",
--妖化白童子 : hero_baitongzhi
[1001187] = "common_daoguang_03",
[1002187] = "hero_baitongzi_nuji",
--白夜 : hero_baiye
[1001029] = "common_daoguang_02",
[1002029] = "",
--百足妖妇 : hero_baizuyaofu
[1001072] = "common_yuancheng_nengliang1",
[1002072] = "skill_yuandi_danti_a_nuji",
--八角妖 : hero_bajiaoyao
[1001114] = "common_pugong02",
[1002114] = "skill_jinzhan_zhixian_a_nuji",
--豹猫斥候 : hero_baomaochihou
[1001151] = "common_changbing_01",
[1002151] = "skill_jinzhan_suiji_a_nuji",
--豹猫士兵 : hero_baomaoshidingnan
[1001150] = "common_daoguang_02",
[1002150] = "skill_yuandi_zhixian_a_nuji",
--宝仙鬼 : hero_baoxiangui
[1001040] = "common_pugong03",
[1002040] = "hero_baoxiangui_nuji",
--八卫门 : hero_baweimen
[1001045] = "common_pugong03",
[1002045] = "hero_baweimen_nuji",
--被控制的男村民 : hero_beikongzhidecunminnan
[1001129] = "common_pugong03",
[1002129] = "skill_jinzhan_danti_a_nuji",
--被控制的女村民 : hero_beikongzhidecunminnv
[1001130] = "common_yuancheng_nengliang1",
[1002130] = "skill_yuandi_danti_a_nuji",
-- : hero_boss_baizuyaofu
[0] = "",
[0] = "",
--布吒 : hero_buzha
[1001074] = "common_yuancheng_nengliang1",
[1002074] = "skill_yuandi_quanti_b_nuji",
--菖蒲 : hero_cangpu
[1001034] = "common_daoguang_02",
[1002034] = "hero_cangpu_nuji",
--苍天 : hero_changtian
[1001076] = "common_yuancheng_nengliang1",
[1002076] = "common_zhiliao",
--椿 : hero_chun
[1001063] = "common_zhiliao",
[1002063] = "common_zhiliao",
--春岚 : hero_chunlan
[1001065] = "common_yuancheng_nengliang1",
[1002065] = "hero_chunlan_nuji",
--出云 : hero_chuyun
[1001101] = "common_pugong03",
[1002101] = "skill_jinzhan_qianpai_a_nuji",
--翠子 : hero_cuizi
[1001015] = "common_daoguang_03",
[1002015] = "hero_cuizi_nuji",
--刀刀斋 : hero_daodaozhai
[1001039] = "common_changbing_02",
[1002039] = "hero_daodaozhai_nuji",
--大狱丸 : hero_dayuwan
[1001071] = "common_pugong03",
[1002071] = "skill_yuandi_danti_b_nuji",
--地念儿 : hero_dinianer
[1001033] = "common_daoguang_03",
[1002033] = "hero_dinianer_nuji",
--冬岚 : hero_donglan
[1001066] = "common_yuancheng_nengliang1",
[1002066] = "hero_donglan_nuji",
--堕落之妖 : hero_duoluozhiyao
[1001118] = "common_pugong03",
[1002118] = "skill_jinzhan_qianpai_a_nuji",
--二枯仙 : hero_erguxian
[1001086] = "common_yuancheng_nengliang1",
[1002086] = "skill_yuandi_danti_a_nuji",
--蛾天丸 : hero_etianwan
[1001096] = "common_yuancheng_nengliang1",
[1002096] = "skill_yuandi_danti_b_nuji",
--饿妖 : hero_eyao
[1001121] = "common_daoguang_01",
[1002121] = "skill_yuandi_danti_a_nuji",
--妖化飞天 : hero_feitian
[1001192] = "common_changbing_02",
[1002192] = "hero_feitian_nuji",
--飞行之妖 : hero_feixingzhiyao
[1001125] = "common_yuancheng_nengliang1",
[1002125] = "skill_yuandi_suiji_a_nuji",
--枫姥姥 : hero_fengnaonao
[1001032] = "common_zhiliao",
[1002032] = "common_zhiliao",
--复活的妖怪灵魂 : hero_fuhuodeyaoguailinghun
[1001126] = "common_yuancheng_nengliang1",
[1002126] = "skill_yuandi_danti_a_nuji",
--刚罗 : hero_gangluo
[1001055] = "common_yuancheng_nengliang1",
[1002055] = "hero_gangluo_nuji",
--妖化钢牙 : hero_gangya
[1001183] = "common_pugong03",
[1002183] = "hero_gangya_nuji",
--妖化日暮篱 : hero_gewei
[1001182] = "common_yuancheng_gongjian",
[1002182] = "hero_gewei_nuji",
--蛊毒之妖 : hero_guduzhiyao
[1001115] = "common_pugong03",
[1002115] = "skill_jinzhan_qianpai_b_nuji",
--鬼魂 : hero_guihun
[1001134] = "common_daoguang_01",
[1002134] = "skill_yuandi_danti_b_nuji",
--鬼火 : hero_guihuo
[1001140] = "common_pugong02",
[1002140] = "skill_jinzhan_suiji_a_nuji",
--鬼头妖 : hero_guitouyao
[1001102] = "common_pugong02",
[1002102] = "skill_yuandi_zhixian_a_nuji",
--黑暗妖兽 : hero_heianyaoshou
[1001120] = "common_pugong02",
[1002120] = "skill_jinzhan_danti_b_nuji",
--红龙 : hero_honglong
[1001116] = "common_yuancheng_nengliang1",
[1002116] = "skill_yuandi_qianpai_a_nuji",
--红叶 : hero_hongye
[1001108] = "common_pugong03",
[1002108] = "skill_yuandi_suiji_b_nuji",
-- : hero_hotdog
[0] = "",
[0] = "",
--花皇 : hero_huahuang
[1001087] = "common_yuancheng_nengliang1",
[1002087] = "common_zhiliao",
--幻妖 : hero_huanyao
[1001131] = "common_zhiliao",
[1002131] = "skill_yuandi_danti_a_nuji",
--灰刃坊 : hero_huidaofang
[1001083] = "common_daoguang_03",
[1002083] = "skill_yuandi_danti_a_nuji",
--黑狼 : hero_huilang
[1001135] = "common_pugong02",
[1002135] = "skill_jinzhan_danti_a_nuji",
--狐狸 : hero_huli
[1001137] = "common_pugong02",
[1002137] = "skill_jinzhan_danti_a_nuji",
--妖化琥珀 : hero_hupo
[1001194] = "common_changbing_03",
[1002194] = "hero_hupo_nuji",
--狐妖气球 : hero_huyaoqiqiu
[1001161] = "common_pugong02",
[1002161] = "skill_yuandi_qianpai_a_nuji",
--桔梗 : hero_jiegeng
[1001007] = "common_yuancheng_gongjian",
[1002007] = "",
--桔梗·红鹤新年 : hero_jiegeng_km
[1001233] = "hero_jiegeng_km_pugong",
[1002233] = "hero_jiegeng_km_nuji",
--奈落·四魂黑暗 : hero_nailuo_th
[1001234] = "hero_nailuo_th_pugong",
[1002234] = "hero_nailuo_th_nuji",
--凌月仙姬·月神皇后 : hero_lingyuexianji_nt
[1001235] = "hero_lingyuexianji_nt_pugong",
[1002235] = "hero_lingyuexianji_nt_nuji",
--神久夜·月宫天女 : hero_shenjiuye_nc
[1001236] = "hero_shenjiuye_nc_pugong",
[1002236] = "hero_shenjiuye_nc_nuji",
--奏姬·雷神舞姬 : hero_zouji_lt
[1001237] = "hero_zouji_lt_pugong",
[1002237] = "hero_zouji_lt_nuji",
--四斗神·天魔战甲 : hero_sidoushen_tm
[1001238] = "hero_sidoushen_tm_pugong",
[1002238] = "hero_sidoushen_tm_nuji",
--戈薇·破魔神箭 : hero_gewei_pm
[1001239] = "hero_gewei_pm_pugong",
[1002239] = "hero_gewei_pm_nuji",
--极乐鸟 : hero_jileniao
[1001142] = "common_yuancheng_nengliang1",
[1002142] = "skill_yuandi_danti_a_nuji",
--极乐鸟王 : hero_jileniaowang
[1001104] = "common_pugong02",
[1002104] = "skill_yuandi_suiji_a_nuji",
--魂晶将 : hero_jingu
[1001160] = "common_daoguang_01",
[1002160] = "skill_yuandi_zhixian_b_nuji",
--傀儡人偶 : hero_kuileirenou
[1001128] = "common_daoguang_03",
[1002128] = "skill_jinzhan_qianpai_a_nuji",
--困妖 : hero_kunyao
[1001122] = "common_daoguang_01",
[1002122] = "common_zhiliao",
--狼妖斥候 : hero_langyaochihou
[1001144] = "common_yuancheng_nengliang1",
[1002144] = "skill_yuandi_danti_b_nuji",
--狼妖武士 : hero_langyaowushi
[1001143] = "common_yuancheng_nengliang1",
[1002143] = "skill_yuandi_qianpai_b_nuji",
--雷妖 : hero_leiyao
[1001141] = "common_pugong03",
[1002141] = "skill_jinzhan_zhixian_a_nuji",
--炼骨 : hero_liangu
[1001060] = "common_yuancheng_qiangpao02",
[1002060] = "hero_liangu_nuji",
--狸猫 : hero_limao
[1001152] = "common_zhiliao",
[1002152] = "skill_yuandi_suiji_a_nuji",
--狸猫石球 : hero_limaoshiqiu
[1001162] = "common_pugong02",
[1002162] = "skill_yuandi_danti_a_nuji",
--小玲 : hero_ling
[1001021] = "common_yuancheng_nengliang1",
[1002021] = "hero_ling_nuji",
--里陶 : hero_litao
[1001105] = "common_zhiliao",
[1002105] = "skill_yuandi_qianpai_b_nuji",
--万妖之王*A : hero_longgujing
[1001203] = "common_yuancheng_nengliang1",
[1002203] = "hero_longgujing_nuji",
--龙罗 : hero_longluo
[1001052] = "common_daoguang_02",
[1002052] = "hero_longluo_nuji",
--龙人 : hero_longren
[1001097] = "common_daoguang_02",
[1002097] = "skill_jinzhan_zhixian_a_nuji",
--玛瑙丸 : hero_manaowan
[1001067] = "common_daoguang_02",
[1002067] = "skill_jinzhan_qianpai_a_nuji",
--蛮骨 : hero_mangu
[1001061] = "common_daoguang_02",
[1002061] = "hero_mangu_nuji",
--满天 : hero_mantian
[1001046] = "common_yuancheng_nengliang2",
[1002046] = "hero_mantian_nuji",
--梦心大师 : hero_mengxindashi
[1001036] = "common_daoguang_01",
[1002036] = "hero_mengxindashi_nuji",
--妖化弥勒 : hero_mile
[1001189] = "common_changbing_02",
[1002189] = "hero_mile_nuji",
--妖化冥加爷爷 : hero_mingjiayeye
[1001188] = "common_yuancheng_nengliang2",
[1002188] = "hero_mingjiayeye_nuji",
--冥王兽 : hero_mingwangshou
[1001098] = "common_pugong02",
[1002098] = "skill_jinzhan_danti_b_nuji",
--牡丹 : hero_mudan
[1001111] = "common_zhiliao",
[1002111] = "skill_yuandi_quanti_a_nuji",
--母山犬妖 : hero_mushanquanyao
[1001110] = "common_pugong03",
[1002110] = "skill_jinzhan_qianpai_a_nuji",
--奈落 : hero_nailuo
[1001024] = "common_daoguang_03",
[1002024] = "hero_nailuo_nuji",
--斗篷狒狒 : hero_nailuo_b
[1001156] = "common_pugong03",
[1002156] = "hero_nailuo_b_nuji",
--妖化奈落 : hero_nailuo_c
[1001158] = "common_pugong03",
[1002158] = "hero_nailuo_b_nuji",
--妖·奈落 : hero_nailuo_e
[1001202] = "common_daoguang_03",
[1002202] = "hero_nailuo_e_nuji",
-- : hero_nainuo_a
[0] = "",
[0] = "",
--奈落傀儡 : hero_nainuo_d
[1001157] = "common_pugong03",
[1002157] = "hero_nailuo_nuji",
--1主角男初始 : hero_nanzhujiao
[1001165] = "common_daoguang_02",
[1002165] = "hero_nanzhujue_a_nuji",
--5主角男橙15 : hero_nanzhujiao_3jie
[1001167] = "common_daoguang_02",
[1002167] = "hero_nanzhujue_c_nuji",
--2主角男突破+1 : hero_nanzhujiao_gj
[1001173] = "common_daoguang_02",
[1002173] = "hero_nanzhujue_b_nuji",
-- : hero_nanzhujiao_yz
[0] = "",
[0] = "",
-- : hero_nanzhujue_m
[0] = "",
[0] = "",
-- : hero_nanzhujue_n1
[0] = "",
[0] = "",
-- : hero_nanzhujue_n2
[0] = "",
[0] = "",
--逆发结罗 : hero_nifajieluo
[1001042] = "hero_nifajieluo_pugong",
[1002042] = "hero_nifajieluo_nuji",
-- : hero_nvzhujiao_m
[0] = "",
[0] = "",
-- : hero_nvzhujiao_n1
[0] = "",
[0] = "",
-- : hero_nvzhujiao_n2
[0] = "",
[0] = "",
--1主角女初始 : hero_nvzhujue
[1001168] = "common_daoguang_02",
[1002168] = "hero_nvzhujue_a_nuji",
--5主角女橙15 : hero_nvzhujue_3jie
[1001170] = "common_daoguang_03",
[1002170] = "hero_nvzhujue_c_nuji",
--2主角女突破+1 : hero_nvzhujue_gj
[1001174] = "common_daoguang_03",
[1002174] = "",
-- : hero_nvzhujue_yz
[0] = "",
[0] = "",
--娑罗 : hero_poluo
[1001018] = "common_yuancheng_nengliang1",
[1002018] = "hero_suoluo_nuji",
--普通蝙蝠 : hero_putongbianfu
[1001145] = "common_pugong02",
[1002145] = "skill_yuandi_danti_b_nuji",
--七宝 : hero_qibao
[1001013] = "hero_qibao_pugong",
[1002013] = "hero_qibao_nuji",
--亲方 : hero_qinfang
[1001064] = "common_pugong03",
[1002064] = "",
--青龙 : hero_qinglong
[1001081] = "common_yuancheng_nengliang2",
[1002081] = "skill_yuandi_quanti_b_nuji",
--秋岚 : hero_qiulan
[1001094] = "common_yuancheng_nengliang1",
[1002094] = "common_zhiliao",
--妖化斗牙王 : hero_quandajiang
[1001186] = "common_daoguang_02",
[1002186] = "",
--犬夜叉 : hero_quanyecha
[1001008] = "common_daoguang_04",
[1002008] = "hero_quanyecha_nuji",
--犬夜叉·金刚枪破 : hero_quanyecha_kc
[1001230] = "hero_quanyecha_kc_pugong",
[1002230] = "hero_quanyecha_kc_nuji",
--犬夜叉·冥道残月破 : hero_quanyecha_md
[1001232] = "hero_quanyecha_md_pugong",
[1002232] = "hero_quanyecha_md_nuji",
--妖·犬夜叉 : hero_quanyechayaohua
[1001200] = "common_daoguang_04",
[1002200] = "hero_quanyechayaohua_nuji",
--曲灵 : hero_quling
[1001159] = "common_pugong03",
[1002159] = "skill_jinzhan_suiji_a_nuji",
--妖化珊瑚 : hero_sanhu
[1001195] = "hero_sanhu_pugong",
[1002195] = "hero_shanhu_nuji",
--刹那猛丸 : hero_shanamengwan
[1001022] = "common_daoguang_03",
[1002022] = "hero_shanamengwan_nuji",
--岳山人 : hero_shanyueren
[1001078] = "common_pugong03",
[1002078] = "skill_jinzhan_danti_b_nuji",
--杀生丸 : hero_shashengwan
[1001016] = "common_daoguang_03",
[1002016] = "hero_shashengwan_nuji",
--杀生丸·爆碎牙 : hero_shashengwan_btn
[1001231] = "hero_shashengwan_btn_pugong",
[1002231] = "hero_shashengwan_btn_nuji",
--妖·杀生丸 : hero_shashengwanyaohua
[1001201] = "",
[1002201] = "hero_shashengwanyaohua_nuji",
--蛇骨 : hero_shegu
[1001062] = "common_daoguang_03",
[1002062] = "hero_shegu_nuji",
--生姜婆婆 : hero_shengjiangpopo
[1001035] = "common_yuancheng_nengliang1",
[1002035] = "hero_shengjiangpopo_nuji",
--神久夜 : hero_shenjiuye
[1001023] = "hero_shenjiuye_pugong",
[1002023] = "hero_shenjiuye_nuji",
--神乐 : hero_shenle
[1001027] = "common_yuancheng_nengliang1",
[1002027] = "hero_shenle_nuji",
--神无 : hero_shenwu
[1001025] = "common_zhiliao",
[1002025] = "common_zhiliao",
--失魂的僧侣 : hero_shihunsenglv
[1001133] = "common_changbing_02",
[1002133] = "common_zhiliao",
--失魂的武士 : hero_shihunwushi
[1001132] = "common_pugong03",
[1002132] = "skill_jinzhan_qianpai_b_nuji",
--十六夜 : hero_shiliuye
[1001041] = "common_zhiliao",
[1002041] = "common_zhiliao",
--尸舞鸟 : hero_shiwuniao
[1001077] = "common_yuancheng_nengliang1",
[1002077] = "skill_yuandi_suiji_b_nuji",
--寺院长老 : hero_shiyuanzhanglao
[1001163] = "common_changbing_02",
[1002163] = "skill_yuandi_qianpai_b_nuji",
--兽郎丸 : hero_shoulangwan
[1001058] = "common_pugong03",
[1002058] = "hero_shoulangwan_nuji",
--兽罗 : hero_shouluo
[1001054] = "common_yuancheng_qiangpao01",
[1002054] = "hero_shouluo_nuji",
--邪气妖兽 : hero_shouxingyaoguai
[1001119] = "common_yuancheng_nengliang1",
[1002119] = "skill_yuandi_danti_b_nuji",
--双翼之妖 : hero_shuangyizhiyao
[1001123] = "common_yuancheng_nengliang1",
[1002123] = "skill_yuandi_suiji_b_nuji",
--睡骨 : hero_shuigu
[1001089] = "common_pugong03",
[1002089] = "skill_jinzhan_qianpai_a_nuji",
--鼠妖 : hero_shuyao
[1001099] = "common_pugong03",
[1002099] = "skill_yuandi_danti_b_nuji",
--死魂虫 : hero_sihunchong
[1001109] = "common_pugong02",
[1002109] = "skill_yuandi_qianpai_b_nuji",
--死神鬼 : hero_sishengui
[1001068] = "common_yuancheng_nengliang1",
[1002068] = "hero_sishengui_nuji",
--贪婪之妖 : hero_tanlanzhiyao
[1001117] = "common_pugong03",
[1002117] = "skill_yuandi_suiji_a_nuji",
--桃果人 : hero_taoguoren
[1001088] = "common_changbing_02",
[1002088] = "skill_jinzhan_danti_b_nuji",
--瞳子 : hero_tongzi
[1001020] = "common_zhiliao",
[1002020] = "common_zhiliao",
--妖化魍魉丸 : hero_wangliangwan
[1001185] = "common_pugong01",
[1002185] = "hero_wangliangwan_nuji",
--顽皮小鬼 : hero_wanpixiaogui
[1001153] = "common_yuancheng_nengliang1",
[1002153] = "skill_yuandi_zhixian_b_nuji",
--万妖之王 : hero_wanyaozhiwang
[1001164] = "",
[1002164] = "",
--瓦丸 : hero_wawan
[1001106] = "common_daoguang_02",
[1002106] = "skill_jinzhan_zhixian_b_nuji",
--雾骨 : hero_wugu
[1001091] = "common_zhiliao",
[1002091] = "skill_yuandi_qianpai_a_nuji",
--无女 : hero_wunv
[1001103] = "common_yuancheng_nengliang1",
[1002103] = "common_zhiliao",
--无双 : hero_wushuang
[1001059] = "common_daoguang_03",
[1002059] = "hero_wushuang_nuji",
--悟心鬼 : hero_wuxingui
[1001056] = "common_pugong03",
[1002056] = "hero_wuxingui_nuji",
--夏岚 : hero_xiaolan
[1001093] = "common_yuancheng_nengliang1",
[1002093] = "skill_yuandi_qianpai_b_nuji",
--黑暗武士 : hero_xieewushi
[1001147] = "common_daoguang_02",
[1002147] = "skill_yuandi_suiji_a_nuji",
--邪见 : hero_xiejian
[1001017] = "common_yuancheng_nengliang2",
[1002017] = "hero_xiejian_nuji",
-- : hero_xiha
[0] = "",
[0] = "",
--妖化星黄泉 : hero_xinghuangquan
[1001197] = "common_changbing_02",
[1002197] = "hero_xinghuangquan_nuji",
--凶骨 : hero_xionggu
[1001092] = "common_pugong03",
[1002092] = "skill_jinzhan_danti_b_nuji",
--凶罗 : hero_xiongluo
[1001053] = "common_yuancheng_nengliang2",
[1002053] = "hero_xiongluo_nuji",
--蜥蜴妖 : hero_xiyiyao
[1001113] = "common_yuancheng_nengliang1",
[1002113] = "common_zhiliao",
--旋风 : hero_xuanfeng
[1001138] = "common_pugong02",
[1002138] = "common_zhiliao",
--玄武 : hero_xuanwu
[1001080] = "common_pugong03",
[1002080] = "skill_jinzhan_danti_b_nuji",
--雪女 : hero_xuenv
[1001073] = "hero_xuenv_pugong",
[1002073] = "skill_yuandi_quanti_a_nuji",
--岩石怪 : hero_yanshiguai
[1001149] = "common_pugong03",
[1002149] = "skill_jinzhan_suiji_a_nuji",
--炎珠 : hero_yanzhu
[1001107] = "common_yuancheng_nengliang2",
[1002107] = "common_zhiliao",
--药老毒仙 : hero_yaolaoduxian
[1001037] = "common_changbing_02",
[1002037] = "hero_yaolaoduxian_nuji",
--妖灵大圣 : hero_yaolingdasheng
[1001038] = "common_yuancheng_nengliang2",
[1002038] = "hero_yaolingdasheng_nuji",
--万妖之王*C : hero_yaoquan
[1001205] = "",
[1002205] = "",
--野狼干 : hero_yelanggan
[1001043] = "common_pugong03",
[1002043] = "hero_yelanggan_nuji",
--银骨 : hero_yinggu
[1001090] = "common_daoguang_02",
[1002090] = "skill_jinzhan_danti_a_nuji",
--影郎丸 : hero_yinglangwan
[1001057] = "common_daoguang_03",
[1002057] = "hero_yinglangwan_nuji",
--银祸 : hero_yinhuo
[1001085] = "common_daoguang_02",
[1002085] = "skill_jinzhan_danti_a_nuji",
--幽灵鬼 : hero_youlinggui
[1001146] = "common_yuancheng_nengliang2",
[1002146] = "common_zhiliao",
--猿神大爷 : hero_yuanshendaye
[1001070] = "common_daoguang_02",
[1002070] = "skill_yuandi_zhixian_a_nuji",
--月黄泉 : hero_yuehuangquan
[1001049] = "hero_yuehuangquan_pugong",
[1002049] = "hero_yuehuangquan_nuji",
--御灵桔梗 : hero_yulingjiegeng
[1001155] = "common_yuancheng_nengliang2",
[1002155] = "",
--云母 : hero_yunmu
[1001031] = "common_pugong02",
[1002031] = "hero_yunmu_nuji",
--蜘蛛头 : hero_zhizhutou
[1001127] = "common_pugong03",
[1002127] = "skill_yuandi_danti_a_nuji",
--蜘蛛头首领 : hero_zhizhutoushouling
[1001075] = "common_pugong02",
[1002075] = "skill_jinzhan_qianpai_b_nuji",
--猪九戒 : hero_zhujiujie
[1001069] = "common_changbing_02",
[1002069] = "skill_jinzhan_zhixian_b_nuji",
--朱雀 : hero_zhuque
[1001079] = "common_zhiliao",
[1002079] = "skill_yuandi_qianpai_a_nuji",
--妖气 : hero_ziheiyaoqi
[1001139] = "common_pugong02",
[1002139] = "skill_yuandi_zhixian_a_nuji",
--棕狼 : hero_zonglang
[1001136] = "common_pugong02",
[1002136] = "skill_yuandi_suiji_b_nuji",
--妖化奏姬 : hero_zouji
[1001193] = "common_yuancheng_nengliang1",
[1002193] = "hero_zouji_nuji",
--最猛胜 : hero_zuimengsheng
[1001095] = "common_pugong02",
[1002095] = "skill_yuandi_quanti_a_nuji",




}

local tmpSucessArray = {
"hero_chuyun"

}

Test_tmpSucessArray = nil
--
function Test_getFixedHeroLargePic(oriPic)
    local fixedHeroPic = oriPic

    if Test_tmpSucessArray == nil then
        Test_tmpSucessArray = {}
        for k,v in pairs(tmpSucessArray) do
            Test_tmpSucessArray[v] = k
        end
    end

    if Test_tmpSucessArray[oriPic] == nil then
        fixedHeroPic = "hero_mengchen"
    end

    return fixedHeroPic
end


function BattleVerify:simulationData( ... )
    cc.Director:getInstance():setDisplayStats(true)
    local result = {
    FightObjs = {}
    }
    for num = 1 , 1 do
        local data = {
        Heros = {},
        teamData = {},
        RandNum = math.random(1,10000),
        IsPVP = false,
        }
        math.randomseed(os.time())
        local randi = math.random(1, math.max(1, #tmpSucessArray - 6))
        for i = 1 , 12 do
            local figurePic = tmpSucessArray[1]
            -- local figurePic = tmpSucessArray[i]
            --local figurePic = tmpSucessArray[i % 6 + 1]
            -- local figurePic = tmpSucessArray[randi + i % 6]
            --local figurePic = tmpSucessArray[math.random(1 , #tmpSucessArray)]


            local heroId = bd.getHeroIdByFigure(figurePic)
            if global_curent_hero_config then
                figurePic = global_curent_hero_config.heroModelName

                if global_curent_hero_config.heroID then
                    heroId = global_curent_hero_config.heroID
                else
                heroId = bd.getHeroIdByFigure(figurePic)
            end
        end

        local heroNaid = bd.getNAIDByHeroId(heroId)
        local heroRaid = bd.getRAIDByHeroId(heroId)

        if not heroNaid then
            print("heroNaid 技能id未配置: ", heroNaid)
            heroNaid = 1001050
        end
        if not heroRaid then
            print("heroNaid 技能id未配置: ", heroNaid)
            heroRaid = 1002075
        end

        print("heroNaid, heroRaid: ",heroNaid, heroRaid)

        data.Heros[i] = {
        HP = 30000000000,
        TotalHp = 30000000000,
        AP = math.random(50,100),
        DEF = math.random(1,50),
        RP = i > 6 and 100 or 90,
        HIT = 52000000,
        DOD = 0,
        CRI = math.random(1,1),
        TEN = math.random(1,1),
        BLO = math.random(1,1),
        BOG = math.random(1,1),
        CRId = math.random(1,1),
        TEND = math.random(1,1),
        NAId = heroNaid,
        RAId = heroRaid,
        HeroModelId = heroId,

        DAM = 1,--伤害值
        APR = 1, --攻击加成%
        HPR = 1, --生命加成%
        DEFR = 1, --防御加成%
        CP = 1, --治疗值
        BCP = 1, --被治疗值
        CPR = 1, --治疗率%
        BCPR = 1, --被治疗率%
        DAMADD = 1, --伤害加成
        DAMCUT = 1, --伤害减免
        DAMADDR = 1, --伤害加成%
        DAMCUTR = 1, --伤害减免%
        BuffList = {},
        IsBoss = false,

        BodyTypeR = 10000,--人物放大比例
        Step = 0,--人物突破次数
        LargePic = figurePic,
        }
        -- if i == 8 then
        --     data.Heros[i].IsBoss = true
        --     data.Heros[i].BodyTypeR = 25000
        --     data.Heros[i].HP = 1
        --     data.Heros[i].TotalHp = 1
        -- elseif i > 6 then
        --     data.Heros[i] = {}
        -- end
    end
    -- data.Pets = {
    --        [1] = clone(data.Heros[1]),
    --        [2] = clone(data.Heros[1]),
    --    }
    --    --require("Config.PetSkillModel")
    --    data.Pets[1].BuffList = "[{\"SkillIndex\":1,\"BuffList\":[20060000],\"SkillId\":10021101}]"
    --    data.Pets[2].BuffList = "[{\"SkillIndex\":1,\"BuffList\":[20060000],\"SkillId\":10021101}]"

    data.TeamData = {
    { --友方数据
    Fsp = 3, --先攻值
    Fap = 1, --战力值
    },
    { --敌方数据
    Fsp = 2, --先攻值
    Fap = 1, --战力值
    },
    }
    table.insert(result.FightObjs, data)
end

require("ComBattle.BattleDefine")
-- result.Condition = {
--     Type = bd.BattleChallengeType.eType2,
--     Value = 1,
-- }

--result.TreasureId = 1
return result
end

return BattleVerify
