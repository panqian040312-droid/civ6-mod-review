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
    -- [修复 M-02/R2-02] 优先从激活事件的 unitId 实时取伟人当前位置；单位已不在时回退到移动事件写入的玩家属性
    if unitId ~= nil then
        local pUnit = pPlayer:GetUnits():FindID(unitId);
        if pUnit ~= nil then
            local ux, uy = pUnit:GetX(), pUnit:GetY();
            if ux ~= nil and uy ~= nil then
                local pUnitPlot = Map.GetPlot(ux, uy);
                if pUnitPlot ~= nil then return pUnitPlot, ux, uy end
            end
        end
    end
    local X = pPlayer:GetProperty(individualId .. 'x');
    local Y = pPlayer:GetProperty(individualId .. 'y');
    if X == nil or Y == nil then return nil, nil, nil end
    local pPlot = Map.GetPlot(X, Y);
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
    local pPlot = Map.GetPlot(iX, iY);
    if pPlot == nil then return end
    local pCity = Cities.GetPlotPurchaseCity(pPlot);
    if pCity == nil then return end
    local ResetCost = pCity:GetGold():GetPlotPurchaseCost(pPlot);
    local kParameters = {}
        kParameters.PlayerID = PlayerID
        kParameters.Gold = ResetCost
        kParameters.OnStart = "PlantationResourceGetGoldtoReset"
    UI.RequestPlayerOperation(PlayerID, PlayerOperations.EXECUTE_SCRIPT, kParameters)
    local tParameters = {}
    tParameters[CityCommandTypes.PARAM_PLOT_PURCHASE] = UI.GetInterfaceModeParameter(CityCommandTypes.PARAM_PLOT_PURCHASE)
    tParameters[CityCommandTypes.PARAM_X] = iX
    tParameters[CityCommandTypes.PARAM_Y] = iY
    if (CityManager.CanStartCommand(pCity, CityCommandTypes.PURCHASE, tParameters)) then
        CityManager.RequestCommand(pCity, CityCommandTypes.PURCHASE, tParameters )
    else
        UI.RequestPlayerOperation(PlayerID, PlayerOperations.EXECUTE_SCRIPT, {
            OnStart = "PlantationResourceResetOwner",
            X = iX,
            Y = iY,
            CityID = pCity:GetID()
        })
    end
end

--农场资源单元格刷新
function ResetFarmResourcePlot(iX, iY, PlayerID)
    local pPlot = Map.GetPlot(iX, iY);
    if pPlot == nil then return end
    local pCity = Cities.GetPlotPurchaseCity(pPlot);
    if pCity == nil then return end
    local ResetCost = pCity:GetGold():GetPlotPurchaseCost(pPlot);
    local kParameters = {}
        kParameters.PlayerID = PlayerID
        kParameters.Gold = ResetCost
        kParameters.OnStart = "FarmResourceGetGoldtoReset"
    UI.RequestPlayerOperation(PlayerID, PlayerOperations.EXECUTE_SCRIPT, kParameters)
    local tParameters = {}
    tParameters[CityCommandTypes.PARAM_PLOT_PURCHASE] = UI.GetInterfaceModeParameter(CityCommandTypes.PARAM_PLOT_PURCHASE)
    tParameters[CityCommandTypes.PARAM_X] = iX
    tParameters[CityCommandTypes.PARAM_Y] = iY
    if (CityManager.CanStartCommand(pCity, CityCommandTypes.PURCHASE, tParameters)) then
        CityManager.RequestCommand(pCity, CityCommandTypes.PURCHASE, tParameters )
    else
        UI.RequestPlayerOperation(PlayerID, PlayerOperations.EXECUTE_SCRIPT, {
            OnStart = "FarmResourceResetOwner",
            X = iX,
            Y = iY,
            CityID = pCity:GetID()
        })
    end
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