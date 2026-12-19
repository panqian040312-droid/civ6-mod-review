include "Agronomist"

-- [修复 CR-06/AG-05] 事件桥为可选外部框架：每次动态获取，缺失仅告警一次（不刷屏）
GameEvents = ExposedMembers.GameEvents or {};
local _bridgeWarned = false;
local function callGameEvent(name, ...)
    local ge = ExposedMembers.GameEvents or GameEvents;
    local ev = ge ~= nil and ge[name] or nil;
    if ev ~= nil and ev.Call ~= nil then
        ev.Call(...);
        return;
    end
    if not _bridgeWarned then
        _bridgeWarned = true;
        print("[Agronomist] WARNING: ExposedMembers.GameEvents is missing; event-bridge abilities are disabled.");
    end
end
-- [修复 AG-08] GameInfo 条目安全取 Index
local function gpIndex(id)
    local row = GameInfo.GreatPersonIndividuals[id];
    if row == nil then return nil; end
    return row.Index;
end
-- [修复 AG-03/AG-04] 坐标/地块/资源统一判空
local function gpActivationPlot(pPlayer, individualId, unitId)
    if pPlayer == nil then return nil, nil, nil end
    -- [修复 M-02/R2-02] 优先从激活事件的 unitId 实时取伟人当前位置；单位已不在时才考虑历史坐标
    if unitId ~= nil then
        local units = pPlayer:GetUnits();
        local pUnit = units ~= nil and units:FindID(unitId) or nil;
        if pUnit ~= nil then
            local ux, uy = pUnit:GetX(), pUnit:GetY();
            if ux ~= nil and uy ~= nil then
                local pUnitPlot = Map.GetPlot(ux, uy);
                if pUnitPlot ~= nil then return pUnitPlot, ux, uy end
            end
        end
    end
    -- [修复 R4-04] 历史坐标回退前做身份/归属校验：数值有效、地块存在、不属于其他玩家、
    --             且地块上若仍有伟人单位则必须是同一位伟人；任何一项不满足都安全放弃并给出诊断
    local X = pPlayer:GetProperty(individualId .. 'x');
    local Y = pPlayer:GetProperty(individualId .. 'y');
    if type(X) ~= 'number' or type(Y) ~= 'number' then return nil, nil, nil end
    local pPlot = Map.GetPlot(X, Y);
    if pPlot == nil then return nil, nil, nil end
    if pPlot.GetOwner ~= nil then
        local owner = pPlot:GetOwner();
        local myId = nil;
        if pPlayer.GetID ~= nil then myId = pPlayer:GetID(); end
        if owner ~= nil and owner >= 0 and myId ~= nil and owner ~= myId then
            print("[Agronomist] WARNING: recorded activation plot (" .. tostring(X) .. "," .. tostring(Y) .. ") is owned by another player; abort fallback");
            return nil, nil, nil;
        end
    end
    local pUnitOnPlot = nil;
    if pPlot.GetUnit ~= nil then
        local okU, u = pcall(pPlot.GetUnit, pPlot);
        if okU then pUnitOnPlot = u end
    end
    if pUnitOnPlot ~= nil and pUnitOnPlot.GetGreatPerson ~= nil then
        local gp = pUnitOnPlot:GetGreatPerson();
        if gp ~= nil and gp.IsGreatPerson ~= nil and gp:IsGreatPerson() and gp.GetIndividual ~= nil then
            if gp:GetIndividual() ~= individualId then
                print("[Agronomist] WARNING: recorded activation plot (" .. tostring(X) .. "," .. tostring(Y) .. ") is occupied by a different great person; abort fallback");
                return nil, nil, nil;
            end
        end
    end
    print("[Agronomist] WARNING: unit " .. tostring(unitId) .. " not found; using recorded coordinates (" .. tostring(X) .. "," .. tostring(Y) .. ")");
    return pPlot, X, Y
end
local function plotResource(pPlot)
    if pPlot == nil then return nil end
    local rt = pPlot:GetResourceType();
    if rt == nil or rt < 0 then return nil end
    return GameInfo.Resources[rt];
end


--记录伟人移动后位置
function GreatPersonUnitMoved(playerId, unitId, x, y, locallyVisible, stateChange)
    -- [修复 CR-03] 高频回调：玩家/单位/伟人对象逐级判空
    local pPlayer = Players[playerId];
    if pPlayer == nil then return end
    local pUnit = pPlayer:GetUnits():FindID(unitId);
    if pUnit == nil then return end
    local gp = pUnit:GetGreatPerson();
    if gp == nil or not gp:IsGreatPerson() then return end
    local greatPersonIndividualId = gp:GetIndividual();
    if greatPersonIndividualId == nil then return end
    callGameEvent("GreatPersonUnitMoveCompleteSwitch", playerId, greatPersonIndividualId, x, y );
end

Events.UnitMoved.Add(GreatPersonUnitMoved);

--种植园资源单元格刷新
function ResetPlantationResourcePlot(iX, iY, PlayerID)
    -- [修复 R4-03] 显式校验前置条件与归属，返回 true/false 让 Gameplay 侧知道是否已受理（false 触发回滚）
    local pPlot = Map.GetPlot(iX, iY);
    if pPlot == nil then return false end
    local pCity = Cities.GetPlotPurchaseCity(pPlot);
    if pCity == nil then return false end
    if pCity.GetOwner ~= nil and pCity:GetOwner() ~= PlayerID then
        print("[Agronomist] WARNING: ResetPlantationResourcePlot city owner mismatch; abort");
        return false
    end
    local ResetCost = pCity:GetGold():GetPlotPurchaseCost(pPlot);
    if ResetCost == nil or type(ResetCost) ~= 'number' or ResetCost < 0 then
        print("[Agronomist] WARNING: ResetPlantationResourcePlot invalid purchase cost; abort");
        return false
    end
    local tParameters = {}
    tParameters[CityCommandTypes.PARAM_PLOT_PURCHASE] = UI.GetInterfaceModeParameter(CityCommandTypes.PARAM_PLOT_PURCHASE)
    tParameters[CityCommandTypes.PARAM_X] = iX
    tParameters[CityCommandTypes.PARAM_Y] = iY
    -- [修复 R4-03] 先决定路径再变更金币：保证金币最多只变动一次
    if (CityManager.CanStartCommand(pCity, CityCommandTypes.PURCHASE, tParameters)) then
        -- 路径A：退还购买费 → 发起 PURCHASE 扣回（净 0，地块回到原城市）
        UI.RequestPlayerOperation(PlayerID, PlayerOperations.EXECUTE_SCRIPT, {
            PlayerID = PlayerID,
            Gold = ResetCost,
            OnStart = "PlantationResourceGetGoldtoReset"
        })
        CityManager.RequestCommand(pCity, CityCommandTypes.PURCHASE, tParameters )
        return true
    end
    -- 路径B：无法购买 → 直接恢复归属；不再退款（避免退款后不扣款白得金币）
    UI.RequestPlayerOperation(PlayerID, PlayerOperations.EXECUTE_SCRIPT, {
        OnStart = "PlantationResourceResetOwner",
        X = iX,
        Y = iY,
        CityID = pCity:GetID()
    })
    return true
end

--农场资源单元格刷新
function ResetFarmResourcePlot(iX, iY, PlayerID)
    -- [修复 R4-03] 同 ResetPlantationResourcePlot
    local pPlot = Map.GetPlot(iX, iY);
    if pPlot == nil then return false end
    local pCity = Cities.GetPlotPurchaseCity(pPlot);
    if pCity == nil then return false end
    if pCity.GetOwner ~= nil and pCity:GetOwner() ~= PlayerID then
        print("[Agronomist] WARNING: ResetFarmResourcePlot city owner mismatch; abort");
        return false
    end
    local ResetCost = pCity:GetGold():GetPlotPurchaseCost(pPlot);
    if ResetCost == nil or type(ResetCost) ~= 'number' or ResetCost < 0 then
        print("[Agronomist] WARNING: ResetFarmResourcePlot invalid purchase cost; abort");
        return false
    end
    local tParameters = {}
    tParameters[CityCommandTypes.PARAM_PLOT_PURCHASE] = UI.GetInterfaceModeParameter(CityCommandTypes.PARAM_PLOT_PURCHASE)
    tParameters[CityCommandTypes.PARAM_X] = iX
    tParameters[CityCommandTypes.PARAM_Y] = iY
    if (CityManager.CanStartCommand(pCity, CityCommandTypes.PURCHASE, tParameters)) then
        -- 路径A：退还购买费 → 发起 PURCHASE 扣回（净 0）
        UI.RequestPlayerOperation(PlayerID, PlayerOperations.EXECUTE_SCRIPT, {
            PlayerID = PlayerID,
            Gold = ResetCost,
            OnStart = "FarmResourceGetGoldtoReset"
        })
        CityManager.RequestCommand(pCity, CityCommandTypes.PURCHASE, tParameters )
        return true
    end
    -- 路径B：直接恢复归属，不退款
    UI.RequestPlayerOperation(PlayerID, PlayerOperations.EXECUTE_SCRIPT, {
        OnStart = "FarmResourceResetOwner",
        X = iX,
        Y = iY,
        CityID = pCity:GetID()
    })
    return true
end

if (ExposedMembers.PlantationResource == nil) then
    ExposedMembers.PlantationResource = {}
end

ExposedMembers.PlantationResource.ResetPlantationResourcePlot = ResetPlantationResourcePlot
ExposedMembers.PlantationResource.ResetFarmResourcePlot = ResetFarmResourcePlot

--格雷戈尔·孟德尔
local GREGOR_MENDEL_INDEX = gpIndex('GREAT_PERSON_INDIVIDUAL_GREGOR_MENDEL');
function GregorMendelUnitGreatPersonActivated (unitOwner, unitId, greatPersonClassId, greatPersonIndividualId)
    if GREGOR_MENDEL_INDEX ~= nil and greatPersonIndividualId == GREGOR_MENDEL_INDEX then
        local pPlayer = Players[unitOwner];
        local pPlot, X, Y = gpActivationPlot(pPlayer, greatPersonIndividualId, unitId);
        if pPlayer == nil or pPlot == nil then return end
        local pCity = Cities.GetPlotPurchaseCity(pPlot);
        if pCity == nil then return end
        local pCityGrowth = pCity:GetGrowth();
        if pCityGrowth == nil then return end
        local foodSurplus = pCityGrowth:GetFoodSurplus();
        local Food = foodSurplus * pCityGrowth:GetOverallGrowthModifier();
        local amount = Food * (GlobalParameters.C_GREGOR_MENDEL_MULTIPLIER or 0);
        callGameEvent("GreatPersonProvideScience", unitOwner, amount, X, Y );
    end
end

Events.UnitGreatPersonActivated.Add(GregorMendelUnitGreatPersonActivated);

--玛利亚·奥罗莎
local MARIA_OROSA_INDEX = gpIndex('GREAT_PERSON_INDIVIDUAL_MARIA_OROSA');

function MariaOrosaUnitGreatPersonActivated (unitOwner, unitId, greatPersonClassId, greatPersonIndividualId)
    if MARIA_OROSA_INDEX ~= nil and greatPersonIndividualId == MARIA_OROSA_INDEX then
        local pPlayer = Players[unitOwner];
        local pPlot, X, Y = gpActivationPlot(pPlayer, greatPersonIndividualId, unitId);
        local Resource = plotResource(pPlot);
        if pPlayer == nil or pPlot == nil or Resource == nil then return end
        local pCity = Cities.GetPlotPurchaseCity(pPlot);
        if pCity == nil then return end
        local amount = 0;
        for tRow in GameInfo.Improvement_ValidResources() do
            if (tRow.ResourceType == Resource.ResourceType) and (tRow.ImprovementType == 'IMPROVEMENT_PLANTATION') then
                local pCityPlots = Map.GetCityPlots():GetPurchasedPlots(pCity);
                if pCityPlots ~= nil then
                    for _, iPlotIndex in pairs(pCityPlots) do
                        local iPlot = Map.GetPlotByIndex(iPlotIndex);
                        if iPlot ~= nil and iPlot:GetImprovementType() ~= -1 then
                            local Improvement = GameInfo.Improvements[iPlot:GetImprovementType()];
                            if Improvement ~= nil and Improvement.ImprovementType == 'IMPROVEMENT_PLANTATION' then
                                amount = amount + 1;
                            end
                        end
                    end
                end
            end
        end
        amount = amount * (GlobalParameters.C_MARIA_OROSA_MULTIPLIER or 0);
        callGameEvent("GreatPersonProvideScience", unitOwner, amount, X, Y );
    end
end

Events.UnitGreatPersonActivated.Add(MariaOrosaUnitGreatPersonActivated);

--阿尔图里·维尔塔宁
local ARTTURI_LLMARI_VIRTANEN_INDEX = gpIndex('GREAT_PERSON_INDIVIDUAL_ARTTURI_LLMARI_VIRTANEN');

function ArtturiIlmariVirtanenUnitGreatPersonActivated (unitOwner, unitId, greatPersonClassId, greatPersonIndividualId)
    if ARTTURI_LLMARI_VIRTANEN_INDEX ~= nil and greatPersonIndividualId == ARTTURI_LLMARI_VIRTANEN_INDEX then
        local pPlayer = Players[unitOwner];
        local pPlot, X, Y = gpActivationPlot(pPlayer, greatPersonIndividualId, unitId);
        local Resource = plotResource(pPlot);
        if pPlayer == nil or pPlot == nil or Resource == nil then return end
        local pCity = Cities.GetPlotPurchaseCity(pPlot);
        if pCity == nil then return end
        local amount = 0;
        for tRow in GameInfo.Improvement_ValidResources() do
            if (tRow.ResourceType == Resource.ResourceType) and (tRow.ImprovementType == 'IMPROVEMENT_PASTURE') then
                local pCityPlots = Map.GetCityPlots():GetPurchasedPlots(pCity);
                if pCityPlots ~= nil then
                    for _, iPlotIndex in pairs(pCityPlots) do
                        local iPlot = Map.GetPlotByIndex(iPlotIndex);
                        if iPlot ~= nil and iPlot:GetImprovementType() ~= -1 then
                            local Improvement = GameInfo.Improvements[iPlot:GetImprovementType()];
                            if Improvement ~= nil and Improvement.ImprovementType == 'IMPROVEMENT_PASTURE' then
                                amount = amount + 1;
                            end
                        end
                    end
                end
            end
        end
        amount = amount * (GlobalParameters.C_ARTTURI_LLMARI_VIRTANEN or 0);
        callGameEvent("GreatPersonProvideScience", unitOwner, amount, X, Y );
    end
end

Events.UnitGreatPersonActivated.Add(ArtturiIlmariVirtanenUnitGreatPersonActivated);

--钟麟
local ZHONG_LIN_INDEX = gpIndex('GREAT_PERSON_INDIVIDUAL_ZHONG_LIN');

function ZhongLinUnitGreatPersonActivated (unitOwner, unitId, greatPersonClassId, greatPersonIndividualId)
    if ZHONG_LIN_INDEX ~= nil and greatPersonIndividualId == ZHONG_LIN_INDEX then
        local pPlayer = Players[unitOwner];
        local pPlot, X, Y = gpActivationPlot(pPlayer, greatPersonIndividualId, unitId);
        local Resource = plotResource(pPlot);
        if pPlayer == nil or pPlot == nil or Resource == nil then return end
        local pCity = Cities.GetPlotPurchaseCity(pPlot);
        if pCity == nil then return end
        local amount = 0;
        for tRow in GameInfo.Improvement_ValidResources() do
            if (tRow.ResourceType == Resource.ResourceType) and (tRow.ImprovementType == 'IMPROVEMENT_FISHING_BOATS') then
                local pCityPlots = Map.GetCityPlots():GetPurchasedPlots(pCity);
                if pCityPlots ~= nil then
                    for _, iPlotIndex in pairs(pCityPlots) do
                        local iPlot = Map.GetPlotByIndex(iPlotIndex);
                        if iPlot ~= nil and iPlot:GetImprovementType() ~= -1 then
                            local Improvement = GameInfo.Improvements[iPlot:GetImprovementType()];
                            if Improvement ~= nil and Improvement.ImprovementType == 'IMPROVEMENT_FISHING_BOATS' then
                                amount = amount + 1;
                            end
                        end
                    end
                end
            end
        end
        amount = amount * (GlobalParameters.C_ZHONG_LIN or 0);
        callGameEvent("GreatPersonProvideScience", unitOwner, amount, X, Y );
    end
end

Events.UnitGreatPersonActivated.Add(ZhongLinUnitGreatPersonActivated);