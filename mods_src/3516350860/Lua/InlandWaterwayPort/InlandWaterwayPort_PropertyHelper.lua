-- InlandWaterwayPort_PropertyHelper
-- Author: Ophidy
-- DateCreated: 11/27/2024 3:31:22 PM
--------------------------------------------------------------
--======================================================================================================================
-- CONSTANTS
--======================================================================================================================
	local INDEXED_BUILDING = GameInfo.Buildings.BUILDING_C_INLAND_WATERWAY_PORT.Index;

--======================================================================================================================
-- CACHE
--======================================================================================================================
	tRiverPlots = Game:GetProperty("InlandWaterwayPort_Rivers") or {};
	tCities = Game:GetProperty('InlandWaterwayPort_Cities') or {};
	
	function RealizeCitiesRivers(tRivers)
		for _,iRiver in ipairs(tRivers) do
			tRiverPlots[iRiver] = tRiverPlots[iRiver] or {}
			tCities[iRiver] = tCities[iRiver] or {}
		end
	end
	
	
	function ResetCities(tRivers)
		for _,iRiver in ipairs(tRivers) do
			local NumBuilding:number = #tRiverPlots[iRiver] - 1 or 0;
			if NumBuilding >= 1 then 
				if tCities[iRiver] and #tCities[iRiver] > 1 then 
					for _,pCity in ipairs(tCities[iRiver]) do
						local Properties = pCity:GetPlot():GetProperty('KeyInlandWaterwayPort') or 0;
						pCity:GetPlot():SetProperty('KeyInlandWaterwayPort', Properties - NumBuilding)
					end
				end
			end
		end
	end

--======================================================================================================================
-- CORE
--======================================================================================================================
	function OnBuildingConstructed(iPlayer, iCity, iBuilding, iPlot, bOriginalConstruction)
		if iBuilding == INDEXED_BUILDING then

			local pPlot = Map.GetPlotByIndex(iPlot);
			local tRivers = RiverManager.GetRiverTypes(pPlot)
			
			if tRivers and #tRivers > 0 then
				RealizeCitiesRivers(tRivers)
				ResetCities(tRivers)
			
				for _,iRiver in ipairs(tRivers) do
					RealizeCitiesRiverProperty(iRiver,iPlot)
				end
			end
		end
	end

	function OnBuildingRemovedFromMap(iX, iY)
		local pPlot = Map.GetPlot(iX, iY)
		local iPlot = pPlot:GetIndex();
		local tRivers = RiverManager.GetRiverTypes(pPlot)
		
		if tRivers and #tRivers > 0 then
			RealizeCitiesRivers(tRivers)
			ResetCities(tRivers)
			
			for _,iRiver in ipairs(tRivers) do
				RealizeCitiesRiverProperty(iRiver,iPlot)
			end
		end
	end


	function RealizeCitiesRiverProperty(iRiver,iPlot)

		local pCity = Cities.GetPlotPurchaseCity(iPlot);
		local pBuildings = pCity:GetBuildings();

		-- Is there a Inland Waterway Port at this plot?
		if pBuildings:HasBuilding(INDEXED_BUILDING) and pBuildings:GetBuildingLocation(INDEXED_BUILDING) == iPlot then
			table.insert(tRiverPlots[iRiver],iPlot)
		else
			for i, iAssignedPlot in ipairs(tRiverPlots[iRiver]) do
				if iAssignedPlot == iPlot then
					table.remove(tRiverPlots[iRiver],i)
					break;
				end
			end
		end

		Game:SetProperty("InlandWaterwayPort_Rivers", tRiverPlots)


		local NumBuilding:number = #tRiverPlots[iRiver] - 1 or 0;
		if NumBuilding < 1 then return; end

		for i, iPlot in ipairs(tRiverPlots[iRiver]) do
			local pCity = Cities.GetPlotPurchaseCity(iPlot);
			
			local Properties = pCity:GetPlot():GetProperty('KeyInlandWaterwayPort') or 0;
			pCity:GetPlot():SetProperty('KeyInlandWaterwayPort', Properties + NumBuilding)
			--print('IWP Plot',iPlot,'Set Property',Properties,NumBuilding)
			table.insert(tCities[iRiver],pCity)
			
			-- Refresh
			local sName = pCity:GetName()
			pCity:SetName(sName)
		end
		
		Game:SetProperty("InlandWaterwayPort_Cities", tCities)
	end

	
--======================================================================================================================
	function Init()
		GameEvents.BuildingConstructed.Add( OnBuildingConstructed );
		Events.BuildingRemovedFromMap.Add( OnBuildingRemovedFromMap );
	end


	Events.LoadScreenClose.Add(Init);
--======================================================================================================================