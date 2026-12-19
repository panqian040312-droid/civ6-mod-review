include "Agronomist_Interface"

--Utils = ExposedMembers.DLHD.Utils;
-- [修复] ExposedMembers.GameEvents 由外部框架提供（注释里的 DLHD/HD 系列）；未安装时它是 nil，
--        原写法会在下面的 .Add 处报 'attempt to index a nil value' 并中断整个脚本，导致后续伟人能力全部没注册。
GameEvents = ExposedMembers.GameEvents or {};
local function addGameEvent(name, fn)
    if GameEvents[name] ~= nil and GameEvents[name].Add ~= nil then
        GameEvents[name].Add(fn);
    end
end

--王祯推进印刷术进程
local WANG_ZHEN_INDEX = GameInfo.GreatPersonIndividuals['GREAT_PERSON_INDIVIDUAL_WANG_ZHEN'].Index;
local PRINTING_INDEX = GameInfo.Technologies['TECH_PRINTING'].Index;
function WangZhenOnGreatPersonActivated (unitOwner, unitId, greatPersonClassId, greatPersonIndividualId)
	if greatPersonIndividualId == WANG_ZHEN_INDEX then
		local player = Players[unitOwner];
		local cost = player:GetTechs():GetResearchCost(PRINTING_INDEX);
		local progress = player:GetTechs():GetResearchProgress(PRINTING_INDEX);
		player:GetTechs():SetResearchProgress(PRINTING_INDEX, progress + 0.2 * cost);
	end
end

Events.UnitGreatPersonActivated.Add(WangZhenOnGreatPersonActivated);

--记录伟人坐标
function GreatPersonUnitMoveCompletedLocation( playerId, greatPersonIndividualId, x, y )
    local pPlayer = Players[playerId];
    if (pPlayer ~= nil) then
        pPlayer:SetProperty(greatPersonIndividualId .. 'x', x);
        pPlayer:SetProperty(greatPersonIndividualId .. 'y', y);
    end
end

addGameEvent("GreatPersonUnitMoveCompleteSwitch", GreatPersonUnitMoveCompletedLocation)

--马库斯·加维乌斯·阿皮基乌斯
local MARCUS_GAVIUS_APICIUS_INDEX = GameInfo.GreatPersonIndividuals['GREAT_PERSON_INDIVIDUAL_MARCUS_GAVIUS_APICIUS'].Index;
function MarcusGaviusApiciusActivated(unitOwner, unitId, greatPersonClassId, greatPersonIndividualId)
    if greatPersonIndividualId == MARCUS_GAVIUS_APICIUS_INDEX then
        local pPlayer = Players[unitOwner];
        local X = pPlayer:GetProperty(greatPersonIndividualId .. 'x');
        local Y = pPlayer:GetProperty(greatPersonIndividualId .. 'y');
        local pPlot = Map.GetPlot(X, Y);
        local Resource = GameInfo.Resources[pPlot:GetResourceType()]
        if (Resource.ResourceClassType == 'RESOURCECLASS_LUXURY') then
            for tRow in GameInfo.Improvement_ValidResources() do
                if (tRow.ResourceType == Resource.ResourceType )
                    and ((tRow.ImprovementType == 'IMPROVEMENT_FARM') 
                        or (tRow.ImprovementType == 'IMPROVEMENT_PLANTATION' )
                        or (tRow.ImprovementType == 'IMPROVEMENT_PASTURE') 
                        or (tRow.ImprovementType == 'IMPROVEMENT_CAMP')) then
                    pPlayer:AttachModifierByID('MARCUS_GAVIUS_APICIUS_' .. Resource.ResourceType .. '_YIELD');
                end
            end    
        end
    end
end

Events.UnitGreatPersonActivated.Add(MarcusGaviusApiciusActivated);

--陆羽种资源
local LU_YU_INDEX = GameInfo.GreatPersonIndividuals['GREAT_PERSON_INDIVIDUAL_LU_YU'].Index;
--标记资源类型
function LuYuUnitGreatPersonActivated (unitOwner, unitId, greatPersonClassId, greatPersonIndividualId)
    if greatPersonIndividualId == LU_YU_INDEX then
        local pPlayer = Players[unitOwner];
        local X = pPlayer:GetProperty(greatPersonIndividualId .. 'x');
        local Y = pPlayer:GetProperty(greatPersonIndividualId .. 'y');
        local pPlot = Map.GetPlot(X, Y);
        local Resource = GameInfo.Resources[pPlot:GetResourceType()]
        if (Resource.ResourceClassType == 'RESOURCECLASS_LUXURY') then
            for tRow in GameInfo.Improvement_ValidResources() do
                if (tRow.ResourceType == Resource.ResourceType) and (tRow.ImprovementType == 'IMPROVEMENT_PLANTATION') then
                    pPlayer:SetProperty('LUYU_RECORDED_RESOURCE',  Resource.Index);
                    Game.AddWorldViewText(0, Locale.Lookup("LOC_LUYU_RESOURCE_RECORDED"), X, Y);
                    pPlayer:AttachModifierByID('PLAYER_CAN_BUILD_PLANTATION_RESOURCE');
                    pPlayer:AttachModifierByID('LU_YU_IMPROVED_' .. Resource.ResourceType .. '_YIELD');
                end
            end    
        end
    end
end

Events.UnitGreatPersonActivated.Add(LuYuUnitGreatPersonActivated);

--种植资源
function PlantationResourceAddedToMap(iX, iY, eImprovement, playerId)
    local pPlayer = Players[playerId];
    local ImprovementType = GameInfo.Improvements[eImprovement].ImprovementType;
    
    if (ImprovementType == 'IMPROVEMENT_PLANTATION_RESOURCE') then
	    local pPlot = Map.GetPlot(iX, iY)
        ImprovementBuilder.SetImprovementType(pPlot, -1, NO_PLAYER);
	    if (pPlot:GetResourceType() ~= -1) then
		    return
	    end

        local resourceId = pPlayer:GetProperty('LUYU_RECORDED_RESOURCE');
        if resourceId == nil then 
            return 
        end

	    
	    ResourceBuilder.SetResourceType(pPlot, resourceId, 1);
	    WorldBuilder.CityManager():SetPlotOwner( pPlot, false );
	    if ExposedMembers.PlantationResource ~= nil then
	        ExposedMembers.PlantationResource.ResetPlantationResourcePlot(iX, iY, playerId);
	    end
    end
end

Events.ImprovementAddedToMap.Add(PlantationResourceAddedToMap)

function PlantationResourceGetGoldtoReset(PlayerID, kParameters)
    local GetGold = kParameters.Gold
	local pPlayer = Players[PlayerID]
    pPlayer:GetTreasury():ChangeGoldBalance(GetGold)
end

addGameEvent("PlantationResourceGetGoldtoReset", PlantationResourceGetGoldtoReset)

function PlantationResourceResetOwner(PlayerID,params)
    local pPlayer = Players[PlayerID]
	    if (pPlayer == nil) then 
		    return
		end
	local pPlot = Map.GetPlot(params.X, params.Y)
	    if (pPlot == nil) then 
	        return 
	    end
	local pCity = pPlayer:GetCities():FindID(params.CityID)
	    if (pCity == nil) then 
	        return
		end
	WorldBuilder.CityManager():SetPlotOwner(pPlot, pCity)
end

addGameEvent("PlantationResourceResetOwner", PlantationResourceResetOwner)

-- --陈振龙种资源
local CHEN_ZHENLONG_INDEX = GameInfo.GreatPersonIndividuals['GREAT_PERSON_INDIVIDUAL_CHEN_ZHENLONG'].Index;
--标记资源类型
function ChenZhenlongUnitGreatPersonActivated (unitOwner, unitId, greatPersonClassId, greatPersonIndividualId)
    if greatPersonIndividualId == CHEN_ZHENLONG_INDEX then
        local pPlayer = Players[unitOwner];
        local X = pPlayer:GetProperty(greatPersonIndividualId .. 'x');
        local Y = pPlayer:GetProperty(greatPersonIndividualId .. 'y');
        local pPlot = Map.GetPlot(X, Y);
        local Resource = GameInfo.Resources[pPlot:GetResourceType()]
        if (Resource.ResourceClassType == 'RESOURCECLASS_LUXURY' or Resource.ResourceClassType == 'RESOURCECLASS_BONUS') then
            for tRow in GameInfo.Improvement_ValidResources() do
                if (tRow.ResourceType == Resource.ResourceType) and (tRow.ImprovementType == 'IMPROVEMENT_FARM') then
                    pPlayer:SetProperty('CHEN_ZHENLONG_RECORDED_RESOURCE',  Resource.Index);
                    Game.AddWorldViewText(0, Locale.Lookup("LOC_CHEN_ZHENLONG_RESOURCE_RECORDED"), X, Y);
                    pPlayer:AttachModifierByID('PLAYER_CAN_BUILD_FARM_RESOURCE');
                    pPlayer:AttachModifierByID('CHEN_ZHENLONG_IMPROVED_' .. Resource.ResourceType .. '_YIELD');
                end
            end    
        end
    end
end

Events.UnitGreatPersonActivated.Add(ChenZhenlongUnitGreatPersonActivated);

--种植资源
function FarmResourceAddedToMap(iX, iY, eImprovement, playerId)
    local pPlayer = Players[playerId];
    local ImprovementType = GameInfo.Improvements[eImprovement].ImprovementType;
    
    if (ImprovementType == 'IMPROVEMENT_FARM_RESOURCE') then
	    local pPlot = Map.GetPlot(iX, iY)
        ImprovementBuilder.SetImprovementType(pPlot, -1, NO_PLAYER);
	    if (pPlot:GetResourceType() ~= -1) then
		    return
	    end

        local resourceId = pPlayer:GetProperty('CHEN_ZHENLONG_RECORDED_RESOURCE');
        if resourceId == nil then 
            return 
        end

	    
	    ResourceBuilder.SetResourceType(pPlot, resourceId, 1);
	    WorldBuilder.CityManager():SetPlotOwner( pPlot, false );
	    if ExposedMembers.PlantationResource ~= nil then
	        ExposedMembers.PlantationResource.ResetFarmResourcePlot(iX, iY, playerId);
	    end
    end
end

Events.ImprovementAddedToMap.Add(FarmResourceAddedToMap)

function FarmResourceGetGoldtoReset(PlayerID, kParameters)
    local GetGold = kParameters.Gold
	local pPlayer = Players[PlayerID]
    pPlayer:GetTreasury():ChangeGoldBalance(GetGold)
end

addGameEvent("FarmResourceGetGoldtoReset", FarmResourceGetGoldtoReset)

function FarmResourceResetOwner(PlayerID,params)
    local pPlayer = Players[PlayerID]
	    if (pPlayer == nil) then 
		    return
		end
	local pPlot = Map.GetPlot(params.X, params.Y)
	    if (pPlot == nil) then 
	        return 
	    end
	local pCity = pPlayer:GetCities():FindID(params.CityID)
	    if (pCity == nil) then 
	        return
		end
	WorldBuilder.CityManager():SetPlotOwner(pPlot, pCity)
end

addGameEvent("FarmResourceResetOwner", FarmResourceResetOwner)

--伟人提供科技值
function GreatPersonProvideScience( unitOwner, amount, X, Y )
    local pPlayer = Players[unitOwner];
    pPlayer:GetTechs():ChangeCurrentResearchProgress(amount);
    Game.AddWorldViewText(0, "+" .. amount .. " [ICON_SCIENCE]", X, Y);
end

addGameEvent("GreatPersonProvideScience", GreatPersonProvideScience)

--路易·巴斯德
local LOUIS_PASTEUR_INDEX = GameInfo.GreatPersonIndividuals['GREAT_PERSON_INDIVIDUAL_LOUIS_PASTEUR'].Index;
function LouisPasteurUnitGreatPersonActivated (unitOwner, unitId, greatPersonClassId, greatPersonIndividualId)
    if greatPersonIndividualId == LOUIS_PASTEUR_INDEX then
        local pPlayer = Players[unitOwner];
        local X = pPlayer:GetProperty(greatPersonIndividualId .. 'x');
        local Y = pPlayer:GetProperty(greatPersonIndividualId .. 'y');
        local pPlot = Map.GetPlot(X, Y);
        local pCity = Cities.GetPlotPurchaseCity(pPlot)
        local Pop = pCity:GetPopulation();
        local amount = Pop * GlobalParameters.C_LOUIS_PASTEUR_MULTIPLIER;

        pPlayer:GetTechs():ChangeCurrentResearchProgress(amount);
        Game.AddWorldViewText(0, "+" .. amount .. " [ICON_SCIENCE]", X, Y);
    end
end

Events.UnitGreatPersonActivated.Add(LouisPasteurUnitGreatPersonActivated);
