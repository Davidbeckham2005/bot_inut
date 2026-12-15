function string.split(str, delimiter)
    str = tostring(str)
    delimiter = tostring(delimiter)
    if (delimiter=='') then return false end
    local pos,arr = 0, {}
    -- for each divider found
    for st,sp in function() return string.find(str, delimiter, pos, true) end do
        table.insert(arr, string.sub(str, pos, st - 1))
        pos = sp + 1
    end
    table.insert(arr, string.sub(str, pos))
    return arr
end

function string.trim(str)
    str = string.gsub(str, "^[ \t\n\r]+", "")
    return string.gsub(str, "[ \t\n\r]+$", "")
end

function print_X(tData, hint)
    local tempList = {}
    local lookupTable = {}
    local traceback = string.split(debug.traceback("", 2), "\n")
    print("trace from: " .. string.trim(traceback[3]))

    local function printData(subData, space, name)
        local tempName = (type(name) == "string") and ("\"" .. name .. "\"") or tostring(name)
        if type(subData) == "table" then
            if lookupTable[subData] then
                table.insert(tempList, string.format("%s%s = %s\n", space, tempName, "lookupTable..."))
            else
                lookupTable[subData] = true
                table.insert(tempList, string.format("%s%s = {\n", space, tempName))
                for tempName, tempItem in pairs(subData) do
                    printData(tempItem, space .. "    ", tempName)
                end
                table.insert(tempList, string.format("%s},\n", space))
            end
        else
            local tempValue = (type(subData) == "string") and ("\"" .. subData .. "\"") or tostring(subData)
            table.insert(tempList, string.format("%s%s = %s,\n", space, tempName, tempValue))
        end
    end

    printData(tData, "", hint or "data")
    print(table.concat(tempList, ""))
    --IPlatform:getInstance():dump(tconcat(tempList, ""))
end
dump = print_X

local mBattleCalc = nil

function logicCalc_init(string)
    require("Language")
    require("CSCommon.jsonlua")
    local jsonData = _json._decode(string)

    require("CSCommon.NewObject")
    local Hero = require("CSCommon.Hero")
    local mHeros = {}
    for i , v in pairs(jsonData.heros) do
        mHeros[i] = heroDataToHeroObject(v)
    end
    if jsonData.petData and jsonData.petData.friendsPets then
        local pets = jsonData.petData.friendsPets.pets
        jsonData.petData.friendsPets.pets = {}
        for k, v in pairs(pets) do
            jsonData.petData.friendsPets.pets[k] = heroDataToHeroObject(v)
        end

        local buffList = jsonData.petData.friendsPets.buffList
        jsonData.petData.friendsPets.buffList = buffList
    end
    if jsonData.petData and jsonData.petData.enemyPets then
        local pets = jsonData.petData.enemyPets.pets
        jsonData.petData.enemyPets.pets = {}
        for k, v in pairs(pets) do
            jsonData.petData.enemyPets.pets[k] = heroDataToHeroObject(v)
        end

        local buffList = jsonData.petData.enemyPets.buffList
        jsonData.petData.enemyPets.buffList = buffList
    end

    -- BattleCalc 战役数值计算(对外接口)测试
    local BattleCalc = require("CSCommon.BattleCalc")
    mBattleCalc = newObject(BattleCalc)
    local result , initData = mBattleCalc:init(mHeros, jsonData.teamData , jsonData.petData , jsonData.round, jsonData.randNums , jsonData.isPvP)

    return _json._encode({
    	result = result,
    	initData = initData,
    })
end

function logicCalc_next(string)
    require("CSCommon.jsonlua")
    local jsonData = _json._decode(string)

    local mFightRetData = mBattleCalc:fightATimes({autoPlay = jsonData.autoPlay , skill = jsonData.skill})
    return _json._encode(mFightRetData)
end

function logicCalc_skip()
    local BattleFinishValue = nil
    while(true) do
        local mFightRetData = mBattleCalc:fightATimes({autoPlay = true})
        if (mFightRetData) then
            if (mFightRetData.isWin ~= nil) or (mFightRetData.resultType ~= nil) then
                BattleFinishValue = mFightRetData
                break
            end
        else
            break
        end
    end
    require("CSCommon.jsonlua")
    return _json._encode(BattleFinishValue)
end

function logicCalc_version()
    require("CSCommon.jsonlua")
    local tmp = {
        version = mBattleCalc:getVersion(),
        resVer = mBattleCalc:getConfigVersion(),
    }
    return _json._encode(tmp)
end

function logicCalc_hpRage()
    local tmp = {}
    for i ,v in pairs(mBattleCalc.mHeros) do
        tmp[i] = {
            hp = v:getHP(),
            rage = v:getRP()
        }
    end
    require("CSCommon.jsonlua")
    return _json._encode(tmp)
end