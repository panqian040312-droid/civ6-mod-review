-- UniqueDistrict
-- Author: 26640
-- DateCreated: 11/21/2024 10:32:58 PM
--------------------------------------------------------------
delete from CivilizationTraits where TraitType = 'TRAIT_CIVILIZATION_BUILDING_PALGUM' ;

INSERT INTO Types
		(Type,										Kind)
VALUES	('DIS_C_IKU',						'KIND_DISTRICT'),
        ('TRAIT_CIVILIZATION_DIS_C_IKU',	'KIND_TRAIT');	

INSERT INTO Traits				
		(TraitType,									Name,							Description)		
VALUES	('TRAIT_CIVILIZATION_DIS_C_IKU',			'LOC_DIS_C_IKU_NAME',	'LOC_DIS_C_IKU_DESCRIPTION');

INSERT OR REPLACE INTO CivilizationTraits
			(TraitType,                CivilizationType)
SELECT		('TRAIT_CIVILIZATION_DIS_C_IKU'),    ('CIVILIZATION_BABYLON_STK')
WHERE EXISTS (SELECT * FROM Civilizations WHERE CivilizationType = 'CIVILIZATION_BABYLON_STK');
		

-----------------------------------------------------------------------------------
INSERT INTO Districts
	    (DistrictType, Name, PrereqTech, PrereqCivic, Coast, Description, TraitType, Cost, RequiresPlacement, RequiresPopulation, NoAdjacentCity, CityCenter, Aqueduct, InternalOnly, ZOC, FreeEmbark, HitPoints, CaptureRemovesBuildings, CaptureRemovesCityDefenses, PlunderType, PlunderAmount, TradeEmbark, MilitaryDomain, CostProgressionModel, CostProgressionParam1, TraitType, Appeal, Housing, Entertainment, OnePerCity, AllowsHolyCity, Maintenance, AirSlots, CitizenSlots, TravelTime, CityStrengthModifier, AdjacentToLand, CanAttack, AdvisorType, CaptureRemovesDistrict, MaxPerPlayer)
SELECT	'DIS_C_IKU', 'LOC_DIS_C_IKU_NAME', PrereqTech, PrereqCivic, Coast, 'LOC_DIS_C_IKU_DESCRIPTION', 'TRAIT_CIVILIZATION_DIS_C_IKU', Cost/2, RequiresPlacement, RequiresPopulation, NoAdjacentCity, CityCenter, Aqueduct, InternalOnly, ZOC, FreeEmbark, HitPoints, CaptureRemovesBuildings, CaptureRemovesCityDefenses, PlunderType, PlunderAmount, TradeEmbark, MilitaryDomain, CostProgressionModel, CostProgressionParam1, TraitType, Appeal+1, Housing+2, Entertainment, OnePerCity, AllowsHolyCity, Maintenance, AirSlots, CitizenSlots, TravelTime, CityStrengthModifier, AdjacentToLand, CanAttack, AdvisorType, CaptureRemovesDistrict, MaxPerPlayer
FROM	Districts 
WHERE	DistrictType = 'DISTRICT_C_AGRICULTURE';

INSERT INTO District_CitizenYieldChanges
		(DistrictType,				YieldType,			YieldChange)
VALUES	('DIS_C_IKU',               'YIELD_FOOD',		2);

INSERT INTO District_TradeRouteYields
		(DistrictType,			         YieldType,			YieldChangeAsOrigin,	YieldChangeAsDomesticDestination,		YieldChangeAsInternationalDestination)
VALUES	('DIS_C_IKU',					'YIELD_FOOD',		0,						1,										1);

INSERT OR IGNORE INTO DistrictReplaces
		(CivUniqueDistrictType,		ReplacesDistrictType)
VALUES	('DIS_C_IKU',				'DISTRICT_C_AGRICULTURE');

INSERT INTO District_ValidTerrains 
		(DistrictType,	TerrainType)
VALUES 	('DIS_C_IKU',	'TERRAIN_PLAINS'			),
		('DIS_C_IKU',	'TERRAIN_PLAINS_HILLS'		),
		('DIS_C_IKU',	'TERRAIN_GRASS'				),
		('DIS_C_IKU',	'TERRAIN_GRASS_HILLS'		),
		('DIS_C_IKU',	'TERRAIN_TUNDRA'			),
		('DIS_C_IKU',	'TERRAIN_TUNDRA_HILLS'		),
		('DIS_C_IKU',	'TERRAIN_DESERT'			),
		('DIS_C_IKU',	'TERRAIN_DESERT_HILLS'		);

INSERT INTO District_GreatPersonPoints
		(DistrictType,						 GreatPersonClassType,			PointsPerTurn)
VALUES	('DIS_C_IKU',	            'GREAT_PERSON_CLASS_AGRONOMIST',	1);

INSERT INTO District_Adjacencies 
       (DistrictType,				YieldChangeId)
VALUES
--		('DIS_C_IKU',	'DIS_C_IKU_FloodPlains_Food'	),
-- 		('DIS_C_IKU',	'DIS_C_IKU_FloodPlainsGrassland_Food'	),
-- 		('DIS_C_IKU',	'DIS_C_IKU_FloodPlainsPlains_Food'	),
		('DIS_C_IKU',	'DIS_C_IKU_District_Food'	),
		('DIS_C_IKU',	'DIS_C_IKU_River_Food'	),
		('DIS_C_IKU',	'DIS_C_IKU_Goverment_Food'	);

-- INSERT OR REPLACE INTO Adjacency_YieldChanges
-- 	(ID,										Description,							YieldType,			YieldChange,	TilesRequired,	AdjacentFeature)
-- VALUES
-- 	('DIS_C_IKU_FloodPlains_Food',				'LOC_C_IKU_FLOODPLAINS_FOOD',			'YIELD_FOOD',		1,				1,				'FEATURE_FLOODPLAINS'),
-- 	('DIS_C_IKU_FloodPlainsGrassland_Food',		'LOC_C_IKU_FLOODPLAINSGRASSLAND_FOOD',	'YIELD_FOOD',		1,				1,				'FEATURE_FLOODPLAINS_GRASSLAND'),
-- 	('DIS_C_IKU_FloodPlainsPlains_Food',		'LOC_C_IKU_FLOODPLAINSPLAINS_FOOD',		'YIELD_FOOD',		1,				1,				'FEATURE_FLOODPLAINS_PLAINS');

INSERT OR REPLACE INTO Adjacency_YieldChanges
	(ID,							Description,				YieldType,			YieldChange,	TilesRequired,	OtherDistrictAdjacent)
VALUES
	('DIS_C_IKU_District_Food',		'LOC_C_IKU_DISTRICT_FOOD',	'YIELD_FOOD',		1,				2,				1);

INSERT OR REPLACE INTO Adjacency_YieldChanges
	(ID,						Description,			YieldType,			YieldChange,	AdjacentRiver)
VALUES
	('DIS_C_IKU_River_Food',	'LOC_C_IKU_RIVER_FOOD',	'YIELD_FOOD',		2,				1);

INSERT OR REPLACE INTO Adjacency_YieldChanges
	(ID,											Description,						YieldType,			YieldChange,	AdjacentDistrict)
VALUES
	('DIS_C_IKU_Goverment_Food',					'LOC_C_IKU_DISTRICT_GOVERMENT_FOOD','YIELD_FOOD',		1,				'DISTRICT_GOVERNMENT');

-- INSERT INTO Requirements 
-- 	(RequirementId, 								RequirementType) 
-- SELECT 
-- 	'REQ_C_CITY_HAS_'||CivUniqueDistrictType,				'REQUIREMENT_CITY_HAS_DISTRICT'
-- 	FROM DistrictReplaces
-- WHERE ReplacesDistrictType IN ('DISTRICT_C_AGRICULTURE');

-- INSERT INTO RequirementSetRequirements 
-- 	(RequirementSetId, 										RequirementId) 
-- SELECT
-- 	'REQSET_C_CITY_HAS_AGRICULTURAL_DISTRICT',				'REQ_C_CITY_HAS_'||CivUniqueDistrictType
-- 	FROM DistrictReplaces
-- WHERE ReplacesDistrictType IN ('DISTRICT_C_AGRICULTURE');

-- INSERT INTO RequirementArguments 
-- 	(RequirementId, 							Name,				value) 
-- SELECT
-- 	'REQ_C_CITY_HAS_'||CivUniqueDistrictType,			'DistrictType',		CivUniqueDistrictType
-- 	FROM DistrictReplaces
-- WHERE ReplacesDistrictType IN ('DISTRICT_C_AGRICULTURE');

INSERT INTO DistrictModifiers 
	(DistrictType, 				ModifierId) 		
SELECT
	CivUniqueDistrictType, 		'PLAYER_GRANT_BUILDING_C_INLAND_WATERWAY_PORT_REQ'
	FROM DistrictReplaces
WHERE ReplacesDistrictType IN ('DISTRICT_C_AGRICULTURE');
--????ud????
-- INSERT INTO District_Adjacencies 
--     (DistrictType, YieldChangeId)
-- select
-- 	'DIS_C_IKU', 'DIS_C_IKU_'||CivUniqueDistrictType||'_Food'
-- 		from DistrictReplaces
-- WHERE ReplacesDistrictType 
-- IN
-- 	('DISTRICT_AQUEDUCT',					'DISTRICT_DAM',									'DISTRICT_CANAL');

-- insert or replace into Adjacency_YieldChanges
-- 	(ID,									Description,									YieldType,			YieldChange,	AdjacentDistrict)
-- select
-- 	'DIS_C_IKU_'||CivUniqueDistrictType||'_Food',	'LOC_DISTRICT_CANAL_AQUE_DAM_UD_FOOD',			'YIELD_FOOD',		2,				CivUniqueDistrictType
-- 	from DistrictReplaces
-- WHERE ReplacesDistrictType 
-- IN
-- 	('DISTRICT_AQUEDUCT',					'DISTRICT_DAM',									'DISTRICT_CANAL');


--udreqselect
-- INSERT INTO Requirements 
-- 	(RequirementId, 								RequirementType) 
-- select 
-- 	'REQ_C_CITY_HAS_'||CivUniqueDistrictType,				'REQUIREMENT_PLAYER_HAS_DISTRICT'
-- 	from DistrictReplaces
-- WHERE ReplacesDistrictType 
-- IN
-- 	('DIS_C_IKU');

-- INSERT INTO RequirementSetRequirements 
-- 	(RequirementSetId, 										RequirementId) 
-- select
-- 	'REQSET_C_CITY_HAS_AGRICULTURAL_DISTRICT',				'REQ_C_CITY_HAS_'||CivUniqueDistrictType
-- 	from DistrictReplaces
-- WHERE ReplacesDistrictType 
-- IN
-- 	('DIS_C_IKU');

-- INSERT INTO RequirementArguments 
-- 	(RequirementId, 							Name,				value) 
-- select
-- 	'REQ_C_CITY_HAS_'||CivUniqueDistrictType,			'DistrictType',		CivUniqueDistrictType
-- 	from DistrictReplaces
-- WHERE ReplacesDistrictType 
-- IN
-- 	('DIS_C_IKU');

--udadjacent
-- INSERT INTO District_Adjacencies 
--        (DistrictType, 			YieldChangeId)
-- select
--        'DISTRICT_CANAL', 		'DIS_CAN_C_'||CivUniqueDistrictType||'_Production'
-- 	from DistrictReplaces
-- WHERE ReplacesDistrictType 
-- IN
-- 	('DISTRICT_INDUSTRIAL_ZONE');
-- INSERT INTO District_Adjacencies 
--        (DistrictType, 			YieldChangeId)
-- select
--        'DISTRICT_CANAL', 		'DIS_CAN_C_'||CivUniqueDistrictType||'_Gold'
-- 	from DistrictReplaces
-- WHERE ReplacesDistrictType 
-- IN
-- 	('DISTRICT_COMMERCIAL_HUB','DISTRICT_HARBOR');

-- INSERT INTO District_Adjacencies 
--        (DistrictType, 			YieldChangeId)
-- select
--        'DISTRICT_BATH', 		'DIS_BTH_C_'||CivUniqueDistrictType||'_Science'
-- 	from DistrictReplaces
-- WHERE ReplacesDistrictType 
-- IN
-- 	('DISTRICT_CAMPUS');
-- INSERT INTO District_Adjacencies 
--        (DistrictType, 			YieldChangeId)
-- select
--        'DISTRICT_BATH', 		'DIS_BTH_C_'||CivUniqueDistrictType||'_Culture'
-- 	from DistrictReplaces
-- WHERE ReplacesDistrictType 
-- IN
-- 	('DISTRICT_THEATER');

-- insert or replace into Adjacency_YieldChanges
-- 	(ID,										Description,									YieldType,			YieldChange,	AdjacentDistrict)
-- select
-- 	'DIS_CAN_C_'||CivUniqueDistrictType||'_Production',	'LOC_C_CAN_INDUSTRY_PRODUCTION',				'YIELD_PRODUCTION',	2,				CivUniqueDistrictType
-- 	from DistrictReplaces
-- WHERE ReplacesDistrictType 
-- IN
-- 	('DISTRICT_INDUSTRIAL_ZONE');
-- insert or replace into Adjacency_YieldChanges
-- 	(ID,										Description,									YieldType,			YieldChange,	AdjacentDistrict)
-- select
-- 	'DIS_CAN_C_'||CivUniqueDistrictType||'_Gold',		'LOC_C_CAN_INDUSTRY_GOLD',						'YIELD_GOLD',		4,				CivUniqueDistrictType
-- 	from DistrictReplaces
-- WHERE ReplacesDistrictType 
-- IN
-- 	('DISTRICT_COMMERCIAL_HUB','DISTRICT_HARBOR');

-- insert or replace into Adjacency_YieldChanges
-- 	(ID,										Description,									YieldType,			YieldChange,	AdjacentDistrict)
-- select
-- 	'DIS_BTH_C_'||CivUniqueDistrictType||'_Science',		'LOC_C_DAM_BATH_SCIENCE',						'YIELD_SCIENCE',	2,				CivUniqueDistrictType
-- 	from DistrictReplaces
-- WHERE ReplacesDistrictType 
-- IN
-- 	('DISTRICT_CAMPUS');
-- insert or replace into Adjacency_YieldChanges
-- 	(ID,										Description,									YieldType,			YieldChange,	AdjacentDistrict)
-- select
-- 	'DIS_BTH_C_'||CivUniqueDistrictType||'_Culture',		'LOC_C_DAM_BATH_CULTURE',						'YIELD_CULTURE',	2,				CivUniqueDistrictType
-- 	from DistrictReplaces
-- WHERE ReplacesDistrictType 
-- IN
-- 	('DISTRICT_THEATER');
