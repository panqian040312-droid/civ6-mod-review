include("RUIVO_STAT_MODULE_GP.lua");

-- [修复 P2-01] 数值有限性校验：仅接受有限 number，其余（nil/字符串/表/NaN/±inf）返回 nil
local function Ruivo_FiniteNumber(v)
    if type(v) ~= 'number' then return nil end
    if v ~= v then return nil end -- NaN
    if v == math.huge or v == -math.huge then return nil end
    return v
end

--============================================================================================================================
-- SetProperty事件函数
    function RuivoADJBonusSetProperty(playerID, kPara)
        local iX, iY = kPara.iX, kPara.iY
        local iBonus = kPara.iBonus
        local YieldChange = kPara.YieldChange
        local ID = kPara.ID

        Ruivo_Zip_SetProperty(ID, iBonus, YieldChange, iX, iY)
    end
    GameEvents.RuivoADJBonusSetProperty.Add(RuivoADJBonusSetProperty)

-- SetProperty部分--二进制折叠--全局参数在"RUIVO_STAT_MODULE_GP.lua"文件里
    function Ruivo_Zip_SetProperty(ID, iBonus, YieldChange, iX, iY)
        local pPlot = Map.GetPlot(iX, iY)
        if pPlot == nil then return end -- [修复] 地块无效直接返回

        -- [修复 R4-02] 明确合法定义域：计数与倍率缺失/为负时归零；实际值统一饱和到 [0, maxNum]，
        --             使 _ACTUAL_AMOUNT 与二进制位之和永远一致（不再出现位饱和但原始值仍保留超限/负值）
        -- [修复 P2-01] 类型与有限性校验：非 number、NaN、±inf 一律按 0 处理；maxNum 异常时改用二进制权重之和
        if ID == nil then return end
        iBonus = Ruivo_FiniteNumber(iBonus) or 0
        YieldChange = Ruivo_FiniteNumber(YieldChange) or 0
        if iBonus < 0 then iBonus = 0 end
        if YieldChange < 0 then YieldChange = 0 end
        local maxEncode = Ruivo_FiniteNumber(maxNum)
        if maxEncode == nil or maxEncode < 0 then
            -- 从实际二进制权重重新求和，避免非法 maxNum 导致比较/截断异常
            maxEncode = 0
            if type(Ruivo_BinaryList) == 'table' then
                for i = 1, #Ruivo_BinaryList do
                    local w = Ruivo_FiniteNumber(Ruivo_BinaryList[i])
                    if w ~= nil and w > 0 then maxEncode = maxEncode + w end
                end
            end
        end

        -- 记录总数
        local TotalKey = ID .. '_TOTAL'

        -- 计算实际总数（先取整，再饱和到可编码范围）
        local ActualAmountKey = ID .. '_ACTUAL_AMOUNT'
        local ActualAmount = iBonus * YieldChange
        if ActualAmount ~= ActualAmount or ActualAmount == math.huge or ActualAmount == -math.huge then
            ActualAmount = maxEncode -- 极端乘积溢出按上限处理
        else
            ActualAmount = math.floor(ActualAmount) -- 确保是整数
        end
        if ActualAmount < 0 then ActualAmount = 0 end
        if ActualAmount > maxEncode then ActualAmount = maxEncode end

        -- [修复 MAB-02 / R4-02] 缓存判定同时比较 iBonus 与饱和后的实际值：YieldChange 改变但 iBonus 相同时也要刷新
        local current = pPlot:GetProperty(TotalKey) or 0
        local currentActual = pPlot:GetProperty(ActualAmountKey)
        if current == iBonus and currentActual == ActualAmount then return end

        pPlot:SetProperty(TotalKey, iBonus)
        pPlot:SetProperty(ActualAmountKey, ActualAmount)
        --print(ActualAmountKey, tostring(pPlot:GetProperty(ActualAmountKey))) -- 输出检查

        --测试信息
        --Game.AddWorldViewText(0, ID .. '对应数量：' .. iBonus .. '总量：' .. ActualAmount, iX, iY)

        -- 初始化结果列表，默认全为 0
        local resultList = {};
        for _ = 1, #Ruivo_BinaryList do table.insert(resultList, 0) end

        -- 按照 Ruivo_BinaryList 进行二进制折叠
        for i = #Ruivo_BinaryList, 1, -1 do
            if ActualAmount >= Ruivo_BinaryList[i] then
                resultList[i] = 1;
                ActualAmount = ActualAmount - Ruivo_BinaryList[i];
            end
        end

        for i = 1, #Ruivo_BinaryList do
            -- Property的键值由modifier的ID和二进制数组合而成
            local PropertyKey = ID .. '_' .. Ruivo_BinaryList[i];
            pPlot:SetProperty(PropertyKey, resultList[i]);
            -- 通过游戏内 get 方法输出，看看有没有正确地存入 property 里
            --local retrievedValue = pPlot:GetProperty(PropertyKey);
            --print(PropertyKey, tostring(retrievedValue));
        end
    end

    -- [修复 P2-02] 记录每地块上一轮刷新生效的模块集合；缓存中消失的模块在下一轮刷新时通过差集清理旧属性
    Ruivo_AppliedModules = Ruivo_AppliedModules or {}
    function Ruivo_BeginPlotRefresh(iX, iY)
        return {}
    end
    function Ruivo_MarkModuleApplied(tSeen, ID)
        if tSeen ~= nil and ID ~= nil then tSeen[tostring(ID)] = ID end
    end
    function Ruivo_EndPlotRefresh(iX, iY, tSeen)
        local key = tostring(iX) .. ',' .. tostring(iY)
        local prev = Ruivo_AppliedModules[key]
        if prev ~= nil then
            for k, ID in pairs(prev) do
                if tSeen == nil or tSeen[k] == nil then
                    -- 上一轮生效但本轮未再出现（CanDisplay=false 或已从缓存/可显示列表消失）：清除旧属性
                    if Ruivo_Clear_Plot_Properties ~= nil then
                        Ruivo_Clear_Plot_Properties(ID, iX, iY)
                    end
                end
            end
        end
        if tSeen ~= nil and next(tSeen) ~= nil then
            Ruivo_AppliedModules[key] = tSeen
        else
            Ruivo_AppliedModules[key] = nil
        end
    end

    -- [修复 R4-02] 清除某模块在该地块上的全部属性（_TOTAL / _ACTUAL_AMOUNT / 所有二进制位归零）
    --             用于模块不再满足生效条件（CanDisplay=false）时，避免旧加成残留
    function Ruivo_Clear_Plot_Properties(ID, iX, iY)
        local pPlot = Map.GetPlot(iX, iY)
        if pPlot == nil or ID == nil then return end
        local TotalKey = ID .. '_TOTAL'
        local ActualAmountKey = ID .. '_ACTUAL_AMOUNT'
        local bAny = false
        if (pPlot:GetProperty(TotalKey) or 0) ~= 0 or (pPlot:GetProperty(ActualAmountKey) or 0) ~= 0 then
            bAny = true
        else
            -- TOTAL/ACTUAL 已是 0 时仍检查各位，防止残留位
            for i = 1, #Ruivo_BinaryList do
                local v = pPlot:GetProperty(ID .. '_' .. Ruivo_BinaryList[i]) or 0
                if v ~= 0 then bAny = true; break end
            end
        end
        if not bAny then return end
        pPlot:SetProperty(TotalKey, 0)
        pPlot:SetProperty(ActualAmountKey, 0)
        for i = 1, #Ruivo_BinaryList do
            pPlot:SetProperty(ID .. '_' .. Ruivo_BinaryList[i], 0)
        end
    end
--============================================================================================================================


--其实我把刷新函数内置了，因为沟槽的参数传递问题
--============================================================================================================================
--SetProperty刷新核心函数--整合的刷新全部玩家
    function Ruivo_Refresh_Core()
        local kPlayers = PlayerManager.GetAliveMajors()

        --遍历所有玩家，并且只会遍历 活着的 主流文明 的玩家，不包括城邦和蛮子
        for _, pPlayer in ipairs(kPlayers) do
            local playerID = pPlayer:GetID()
            local pConfig = PlayerConfigurations[playerID]; -- [修复 round3] 配置缺失跳过
            if pConfig ~= nil then
                local CivilizationType = pConfig:GetCivilizationTypeName();
                local LeaderType = pConfig:GetLeaderTypeName();
                local cities = pPlayer:GetCities(); -- 获取玩家所有城市
                if cities ~= nil then
                    --=================================================================================
                    --遍历所有城市
                    for indexKey, pCity in cities:Members() do
                        --遍历所有区域
                        local CityDistricts = pCity:GetDistricts();
                        if CityDistricts ~= nil then
                            local DistrictsNum = CityDistricts:GetNumDistricts();
                            for DistrictIndex = 0, DistrictsNum - 1 do
                                local district = CityDistricts:GetDistrictByIndex(DistrictIndex);
                                --区域建成
                                if district ~= nil and district:IsComplete() then
                                    local iDistrictType = district:GetType();
                                    local districtPlot = Map.GetPlot(district:GetX(), district:GetY());
                                    local districtRow = GameInfo.Districts[iDistrictType];
                                    -- [修复 round3] 地块/区域行缺失时跳过，避免 nil 解引用
                                    if districtPlot ~= nil and districtRow ~= nil then
                                        local iX = districtPlot:GetX();
                                        local iY = districtPlot:GetY();
                                        local targetDistrictType = districtRow.DistrictType --获取目标区域
                                        local cachedEntries = Ruivo_Adjacency_Cache.byDistrict[targetDistrictType] or {} --获取目标区域的模块化相邻加成
                                        -- [修复 P2-02] 本轮生效模块集合，用于清理已从缓存消失的模块旧属性
                                        local tSeen = Ruivo_BeginPlotRefresh(iX, iY)
                                        --遍历此区域对应的相邻加成
                                        for _, row in ipairs(cachedEntries) do
                                            local CanDisplay = CanDisplayModule(row, CivilizationType, LeaderType, playerID, pCity)
                                            if CanDisplay then
                                                local iBonus = StatsModule_For_GP(row.AdjacencyType, row.CustomAdjacentObject, iX, iY, playerID, pCity, row.Rings)
                                                if iBonus >= 0 then
                                                    Ruivo_MarkModuleApplied(tSeen, row.ID)
                                                    Ruivo_Zip_SetProperty(row.ID, iBonus, row.YieldChange, iX, iY)
                                                end
                                            else
                                                -- [修复 R4-02] 条件不再满足：清除该模块旧属性，防止残留加成
                                                Ruivo_Clear_Plot_Properties(row.ID, iX, iY)
                                            end
                                        end
                                        Ruivo_EndPlotRefresh(iX, iY, tSeen)
                                    end
                                end
                            end
                        end
                    end
                    --=================================================================================
                end
            end
        end
    end

--遍历所有主流存活文明玩家
    function Ruivo_All_Players()
        local kPlayers = PlayerManager.GetAliveMajors()
        --遍历所有玩家，并且只会遍历 活着的 主流文明 的玩家，不包括城邦和蛮子
        for _, pPlayer in ipairs(kPlayers) do
            local playerID = pPlayer:GetID()
            Ruivo_Single_Player(playerID)
        end
    end

--遍历一个玩家的所有城市
    function Ruivo_Single_Player(playerID)
        local pPlayer = Players[playerID]
        if not pPlayer then return end

        local cities = pPlayer:GetCities()
        if not cities then return end

        --遍历城市
        for _, pCity in cities:Members() do
            if pCity then
                Ruivo_Single_City(pCity)
            end
        end
    end

--遍历一个城市的所有区域
    function Ruivo_Single_City(pCity)
        if not pCity then return end

        local CityDistricts = pCity:GetDistricts()
        if not CityDistricts then return end

        --GP的遍历区域法
        local DistrictsNum = CityDistricts:GetNumDistricts()
        for DistrictIndex = 0, DistrictsNum - 1 do
            local district = CityDistricts:GetDistrictByIndex(DistrictIndex)
            if district then
                Ruivo_Single_District(district)
            end
        end
    end

--单个区域处理相邻加成
    function Ruivo_Single_District(district)
        if district and district:IsComplete() then
            local iDistrictType = district:GetType()
            local districtPlot = Map.GetPlot(district:GetX(), district:GetY())

            --防御性编程
            if districtPlot and GameInfo.Districts[iDistrictType] then
                local iX = districtPlot:GetX()
                local iY = districtPlot:GetY()
                local targetDistrictType = GameInfo.Districts[iDistrictType].DistrictType

                --显示文本
                --Game.AddWorldViewText(0, Locale.Lookup(GameInfo.Districts[iDistrictType].Name), iX, iY)

                -- 获取附属信息
                local playerID = district:GetOwner()
                local pCity = Cities.GetPlotPurchaseCity(districtPlot)
                if not pCity then return end
                local pConfig = PlayerConfigurations[playerID]
                if pConfig == nil then return end
                local CivilizationType = pConfig:GetCivilizationTypeName()
                local LeaderType = pConfig:GetLeaderTypeName()

                --获取模块化加成缓存
                --遍历本区域对应的相邻加成
                local cachedEntries = Ruivo_Adjacency_Cache.byDistrict[targetDistrictType] or {}
                local tSeen = Ruivo_BeginPlotRefresh(iX, iY) -- [修复 P2-02]
                for _, row in ipairs(cachedEntries) do
                    local CanDisplay = CanDisplayModule(row, CivilizationType, LeaderType, playerID, pCity)
                    if CanDisplay then
                        local iBonus = StatsModule_For_GP(row.AdjacencyType, row.CustomAdjacentObject, iX, iY, playerID, pCity, row.Rings)
                        if iBonus >= 0 then
                            Ruivo_MarkModuleApplied(tSeen, row.ID)
                            Ruivo_Zip_SetProperty(row.ID, iBonus, row.YieldChange, iX, iY)
                        end
                    else
                        -- [修复 R4-02] 条件不再满足：清除该模块旧属性，防止残留加成
                        Ruivo_Clear_Plot_Properties(row.ID, iX, iY)
                    end
                end
                Ruivo_EndPlotRefresh(iX, iY, tSeen)


            end
        end
    end
--============================================================================================================================



--============================================================================================================================
-- ================= 区域进度改变事件，100时视为建成 =================
--因为区域建成事件必然触发2次，所以使用开关法
    DistrictCompletedSwitch = false
    function Ruivo_Refresh_OnDistrictCompleted(playerID, districtID, cityID, iX, iY, districtType, era, civilization, iPercentComplete, iAppeal, isPillaged)
        --建成时刷新
        if iPercentComplete == 100 then


            --因为区域建成事件必然触发2次所以使用开关法
            if DistrictCompletedSwitch then
                DistrictCompletedSwitch = false
                return
            end
            DistrictCompletedSwitch = true


            --开始对区域进行那个啥
            if districtType and iX and iY then
                local plot = Map.GetPlot(iX, iY)
                if plot then
                    local district = CityManager.GetDistrictAt(plot)
                    if district then


                        
                    --============================================================================================================================
                    --我把函数体塞进来了
                            if district and district:IsComplete() then
                                local iDistrictType = district:GetType()
                                local districtPlot = Map.GetPlot(district:GetX(), district:GetY())

                                --防御性编程
                                if districtPlot and GameInfo.Districts[iDistrictType] then
                                    local iX = districtPlot:GetX()
                                    local iY = districtPlot:GetY()
                                    local targetDistrictType = GameInfo.Districts[iDistrictType].DistrictType

                                    --显示文本
                                    --Game.AddWorldViewText(0, Locale.Lookup(GameInfo.Districts[iDistrictType].Name), iX, iY)

                                    -- 获取附属信息
                                    local playerID = district:GetOwner()
                                    local pCity = Cities.GetPlotPurchaseCity(districtPlot)
                                    if not pCity then return end
                                    local pConfig = PlayerConfigurations[playerID]
                                    if pConfig == nil then return end
                                    local CivilizationType = pConfig:GetCivilizationTypeName()
                                    local LeaderType = pConfig:GetLeaderTypeName()

                                    --获取模块化加成缓存
                                    --遍历本区域对应的相邻加成
                                    local cachedEntries = Ruivo_Adjacency_Cache.byDistrict[targetDistrictType] or {}
                                    local tSeen = Ruivo_BeginPlotRefresh(iX, iY) -- [修复 P2-02]
                                    for _, row in ipairs(cachedEntries) do
                                        local CanDisplay = CanDisplayModule(row, CivilizationType, LeaderType, playerID, pCity)
                                        if CanDisplay then
                                            local iBonus = StatsModule_For_GP(row.AdjacencyType, row.CustomAdjacentObject, iX, iY, playerID, pCity, row.Rings)
                                            if iBonus >= 0 then
                                                Ruivo_MarkModuleApplied(tSeen, row.ID)
                                                Ruivo_Zip_SetProperty(row.ID, iBonus, row.YieldChange, iX, iY)
                                            end
                                        else
                                            -- [修复 R4-02] 条件不再满足：清除该模块旧属性，防止残留加成
                                            Ruivo_Clear_Plot_Properties(row.ID, iX, iY)
                                        end
                                    end
                                    Ruivo_EndPlotRefresh(iX, iY, tSeen)


                                end
                            end
                    --============================================================================================================================


                    
                    end
                end
            end



        end
    end
--============================================================================================================================


--============================================================================================================================
-- ================= 玩家回合开始事件 =================
    function Ruivo_Refresh_OnPlayerTurnActivated(playerID, bIsFirstTime)
        --只触发一次
        if not bIsFirstTime then return end
        Ruivo_Single_Player(playerID)
    end
--============================================================================================================================


--============================================================================================================================
--记录本局风暴次数
    function OnRandomEventOccurred(type:number, severity:number, plotx:number, ploty:number, mitigationLevel:number, randomEventID:number, gameCorePlaybackEventID:number)		
        local info:table = GameInfo.RandomEvents[type];
        if info == nil then return end -- [修复 MAB-04] 未知事件索引时不索引 nil
        if info.EffectOperatorType == 'STORM' then
            local stormTimes = Game:GetProperty("PROPERTY_RUIVO_STORM_TIMES") or 0
            stormTimes = stormTimes + 1
            Game:SetProperty("PROPERTY_RUIVO_STORM_TIMES", stormTimes)
            --Game.AddWorldViewText(0, "本局风暴发生次数："..Game:GetProperty("PROPERTY_RUIVO_STORM_TIMES"), plotx, ploty)
        end
    end
--============================================================================================================================



--============================================================================================================================
--初始化函数
    function Initialize()
        -- ================= 事件注册集中区 =================
        Events.DistrictBuildProgressChanged.Add(Ruivo_Refresh_OnDistrictCompleted)
        --Events.TurnEnd.Add(Ruivo_Refresh_Core)
        Events.PlayerTurnActivated.Add(Ruivo_Refresh_OnPlayerTurnActivated);
        --给风暴灾难用的
        Events.RandomEventOccurred.Add(OnRandomEventOccurred);
        -- ================= 事件注册集中区 =================
    end
--初始化
    Events.LoadGameViewStateDone.Add(Initialize);
--============================================================================================================================