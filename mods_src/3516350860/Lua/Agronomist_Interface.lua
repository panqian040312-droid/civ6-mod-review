include "Agronomist"

-- [修复] 外部事件桥缺失时退化为空表，不让每次单位移动都抛 Runtime Error
GameEvents = ExposedMembers.GameEvents or {};
local function callGameEvent(name, ...)
    if GameEvents[name] ~= nil and GameEvents[name].Call ~= nil then
        GameEvents[name].Call(...);
    end
end


--记录伟人移动后位置
function GreatPersonUnitMoved(playerId, unitId, x, y, locallyVisible, stateChange)
    local pPlayer = Players[playerId];
    local pUnit = pPlayer:GetUnits():FindID(unitId);
    if pUnit:GetGreatPerson():IsGreatPerson() then 
        local greatPersonIndividualId = pUnit:GetGreatPerson():GetIndividual();
        callGameEvent("GreatPersonUnitMoveCompleteSwitch", playerId, greatPersonIndividualId, x, y )
    end
end

Events.UnitMoved.Add(GreatPersonUnitMoved);

--种植园资源单元格刷新
function ResetPlantationResourcePlot(iX, iY, PlayerID)
    local pPlot = Map.GetPlot(iX, iY)
	local pCity = Cities.GetPlotPurchaseCity(pPlot)
	local ResetCost = pCity:GetGold():GetPlotPurchaseCost(pPlot)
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
    local pPlot = Map.GetPlot(iX, iY)
	local pCity = Cities.GetPlotPurchaseCity(pPlot)
	local ResetCost = pCity:GetGold():GetPlotPurchaseCost(pPlot)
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
local GREGOR_MENDEL_INDEX = GameInfo.GreatPersonIndividuals['GREAT_PERSON_INDIVIDUAL_GREGOR_MENDEL'].Index;
function GregorMendelUnitGreatPersonActivated (unitOwner, unitId, greatPersonClassId, greatPersonIndividualId)
    if greatPersonIndividualId == GREGOR_MENDEL_INDEX then
        local pPlayer = Players[unitOwner];
        local X = pPlayer:GetProperty(greatPersonIndividualId .. 'x');
        local Y = pPlayer:GetProperty(greatPersonIndividualId .. 'y');
        local pPlot = Map.GetPlot(X, Y);
        local pCity = Cities.GetPlotPurchaseCity(pPlot)
        local pCityGrowth = pCity:GetGrowth()
        local foodSurplus = pCityGrowth:GetFoodSurplus();
        local Food = foodSurplus * pCityGrowth:GetOverallGrowthModifier();
        local amount = Food * GlobalParameters.C_GREGOR_MENDEL_MULTIPLIER;
        callGameEvent("GreatPersonProvideScience", unitOwner, amount, X, Y )
    end
end

Events.UnitGreatPersonActivated.Add(GregorMendelUnitGreatPersonActivated);

--玛利亚·奥罗莎
local MARIA_OROSA_INDEX = GameInfo.GreatPersonIndividuals['GREAT_PERSON_INDIVIDUAL_MARIA_OROSA'].Index;

function MariaOrosaUnitGreatPersonActivated (unitOwner, unitId, greatPersonClassId, greatPersonIndividualId)
    if greatPersonIndividualId == MARIA_OROSA_INDEX then
        local pPlayer = Players[unitOwner];
        local X = pPlayer:GetProperty(greatPersonIndividualId .. 'x');
        local Y = pPlayer:GetProperty(greatPersonIndividualId .. 'y');
        local pPlot = Map.GetPlot(X, Y);
        local pCity = Cities.GetPlotPurchaseCity(pPlot);
        local Resource = GameInfo.Resources[pPlot:GetResourceType()];
        local amount = 0;
        for tRow in GameInfo.Improvement_ValidResources() do
            if (tRow.ResourceType == Resource.ResourceType) and (tRow.ImprovementType == 'IMPROVEMENT_PLANTATION') then
                local pCityPlots = Map.GetCityPlots():GetPurchasedPlots(pCity);
                for _, iPlotIndex in pairs(pCityPlots) do
	                local iPlot = Map.GetPlotByIndex(iPlotIndex);
                    if (iPlot:GetImprovementType() ~= -1) then 
                        local Improvement = GameInfo.Improvements[iPlot:GetImprovementType()].ImprovementType
                        if (Improvement == 'IMPROVEMENT_PLANTATION') then
                            amount = amount + 1;
                        end
                    end
                end
            end
        end 

        amount = amount * GlobalParameters.C_MARIA_OROSA_MULTIPLIER;
        callGameEvent("GreatPersonProvideScience", unitOwner, amount, X, Y )
    end
end

Events.UnitGreatPersonActivated.Add(MariaOrosaUnitGreatPersonActivated);

--阿尔图里·维尔塔宁
local ARTTURI_LLMARI_VIRTANEN_INDEX = GameInfo.GreatPersonIndividuals['GREAT_PERSON_INDIVIDUAL_ARTTURI_LLMARI_VIRTANEN'].Index;

function ArtturiIlmariVirtanenUnitGreatPersonActivated (unitOwner, unitId, greatPersonClassId, greatPersonIndividualId)
    if greatPersonIndividualId == ARTTURI_LLMARI_VIRTANEN_INDEX then
        local pPlayer = Players[unitOwner];
        local X = pPlayer:GetProperty(greatPersonIndividualId .. 'x');
        local Y = pPlayer:GetProperty(greatPersonIndividualId .. 'y');
        local pPlot = Map.GetPlot(X, Y);
        local pCity = Cities.GetPlotPurchaseCity(pPlot);
        local Resource = GameInfo.Resources[pPlot:GetResourceType()];
        local amount = 0;
        for tRow in GameInfo.Improvement_ValidResources() do
            if (tRow.ResourceType == Resource.ResourceType) and (tRow.ImprovementType == 'IMPROVEMENT_PASTURE') then
                local pCityPlots = Map.GetCityPlots():GetPurchasedPlots(pCity);
                for _, iPlotIndex in pairs(pCityPlots) do
	                local iPlot = Map.GetPlotByIndex(iPlotIndex);
                    if (iPlot:GetImprovementType() ~= -1) then 
                        local Improvement = GameInfo.Improvements[iPlot:GetImprovementType()].ImprovementType
                        if (Improvement == 'IMPROVEMENT_PASTURE') then
                            amount = amount + 1;
                        end
                    end
                end
            end
        end 

        amount = amount * GlobalParameters.C_ARTTURI_LLMARI_VIRTANEN;
        callGameEvent("GreatPersonProvideScience", unitOwner, amount, X, Y )
    end
end

Events.UnitGreatPersonActivated.Add(ArtturiIlmariVirtanenUnitGreatPersonActivated);

--钟麟
local ZHONG_LIN_INDEX = GameInfo.GreatPersonIndividuals['GREAT_PERSON_INDIVIDUAL_ZHONG_LIN'].Index;

function ZhongLinUnitGreatPersonActivated (unitOwner, unitId, greatPersonClassId, greatPersonIndividualId)
    if greatPersonIndividualId == ZHONG_LIN_INDEX then
        local pPlayer = Players[unitOwner];
        local X = pPlayer:GetProperty(greatPersonIndividualId .. 'x');
        local Y = pPlayer:GetProperty(greatPersonIndividualId .. 'y');
        local pPlot = Map.GetPlot(X, Y);
        local pCity = Cities.GetPlotPurchaseCity(pPlot);
        local Resource = GameInfo.Resources[pPlot:GetResourceType()];
        local amount = 0;
        for tRow in GameInfo.Improvement_ValidResources() do
            if (tRow.ResourceType == Resource.ResourceType) and (tRow.ImprovementType == 'IMPROVEMENT_FISHING_BOATS') then
                local pCityPlots = Map.GetCityPlots():GetPurchasedPlots(pCity);
                for _, iPlotIndex in pairs(pCityPlots) do
	                local iPlot = Map.GetPlotByIndex(iPlotIndex);
                    if (iPlot:GetImprovementType() ~= -1) then 
                        local Improvement = GameInfo.Improvements[iPlot:GetImprovementType()].ImprovementType
                        if (Improvement == 'IMPROVEMENT_FISHING_BOATS') then
                            amount = amount + 1;
                        end
                    end
                end
            end
        end 

        amount = amount * GlobalParameters.C_ZHONG_LIN;
        callGameEvent("GreatPersonProvideScience", unitOwner, amount, X, Y )
    end
end

Events.UnitGreatPersonActivated.Add(ZhongLinUnitGreatPersonActivated);