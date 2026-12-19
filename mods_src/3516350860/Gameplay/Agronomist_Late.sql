--马库斯·加维乌斯·阿皮基乌斯
insert or replace into Modifiers(ModifierId,	ModifierType,	RunOnce,	Permanent,	SubjectRequirementSetId)
select 'MARCUS_GAVIUS_APICIUS_' || Improvement_ValidResources.ResourceType || '_YIELD',	'MODIFIER_PLAYER_ADJUST_PLOT_YIELD',	0,	1,	'C_PLOT_HAS_IMPROVED' || Improvement_ValidResources.ResourceType || 'REQUIREMENTS'
FROM Improvement_ValidResources INNER JOIN Resources ON Improvement_ValidResources.ResourceType = Resources.ResourceType
WHERE Resources.ResourceClassType = 'RESOURCECLASS_LUXURY' 
AND Improvement_ValidResources.ImprovementType IN ('IMPROVEMENT_FARM', 'IMPROVEMENT_PLANTATION', 'IMPROVEMENT_PASTURE', 'IMPROVEMENT_CAMP');

insert or replace into ModifierArguments(ModifierId,	Name,	Value)
select 'MARCUS_GAVIUS_APICIUS_' || Improvement_ValidResources.ResourceType || '_YIELD',	'YieldType', 'YIELD_CULTURE,YIELD_GOLD'
FROM Improvement_ValidResources INNER JOIN Resources ON Improvement_ValidResources.ResourceType = Resources.ResourceType
WHERE Resources.ResourceClassType = 'RESOURCECLASS_LUXURY' 
AND Improvement_ValidResources.ImprovementType IN ('IMPROVEMENT_FARM', 'IMPROVEMENT_PLANTATION', 'IMPROVEMENT_PASTURE', 'IMPROVEMENT_CAMP');

insert or replace into ModifierArguments(ModifierId,	Name,	Value)
select 'MARCUS_GAVIUS_APICIUS_' || Improvement_ValidResources.ResourceType || '_YIELD',	'Amount', '3,4'
FROM Improvement_ValidResources INNER JOIN Resources ON Improvement_ValidResources.ResourceType = Resources.ResourceType
WHERE Resources.ResourceClassType = 'RESOURCECLASS_LUXURY' 
AND Improvement_ValidResources.ImprovementType IN ('IMPROVEMENT_FARM', 'IMPROVEMENT_PLANTATION', 'IMPROVEMENT_PASTURE', 'IMPROVEMENT_CAMP');

insert or ignore into RequirementSets(RequirementSetId,	RequirementSetType)
select 'C_PLOT_HAS_IMPROVED' || ResourceType || 'REQUIREMENTS',	'REQUIREMENTSET_TEST_ALL'
FROM Improvement_ValidResources WHERE ImprovementType IN ('IMPROVEMENT_FARM', 'IMPROVEMENT_PLANTATION', 'IMPROVEMENT_PASTURE', 'IMPROVEMENT_CAMP');

insert or ignore into RequirementSetRequirements(RequirementSetId,	RequirementId)
select 'C_PLOT_HAS_IMPROVED' || ResourceType || 'REQUIREMENTS',	'C_REQUIRES_PLOT_IS_IMPROVED'
FROM Improvement_ValidResources WHERE ImprovementType IN ('IMPROVEMENT_FARM', 'IMPROVEMENT_PLANTATION', 'IMPROVEMENT_PASTURE', 'IMPROVEMENT_CAMP');

insert or ignore into RequirementSetRequirements(RequirementSetId,	RequirementId)
select 'C_PLOT_HAS_IMPROVED' || ResourceType || 'REQUIREMENTS',	'C_REQUIRES_PLOT_HAS_' || ResourceType
FROM Improvement_ValidResources WHERE ImprovementType IN ('IMPROVEMENT_FARM', 'IMPROVEMENT_PLANTATION', 'IMPROVEMENT_PASTURE', 'IMPROVEMENT_CAMP');

insert or ignore into Requirements (RequirementId,	RequirementType)
select 'C_REQUIRES_PLOT_HAS_' || ResourceType,	'REQUIREMENT_PLOT_RESOURCE_TYPE_MATCHES'
FROM Improvement_ValidResources WHERE ImprovementType IN ('IMPROVEMENT_FARM', 'IMPROVEMENT_PLANTATION', 'IMPROVEMENT_PASTURE', 'IMPROVEMENT_CAMP');

insert or ignore into RequirementArguments (RequirementId, Name, Value)
select 'C_REQUIRES_PLOT_HAS_' || ResourceType, 'ResourceType', ResourceType
FROM Improvement_ValidResources WHERE ImprovementType IN ('IMPROVEMENT_FARM', 'IMPROVEMENT_PLANTATION', 'IMPROVEMENT_PASTURE', 'IMPROVEMENT_CAMP');

insert or ignore into Requirements
	(RequirementId,						RequirementType)
values 
	('C_REQUIRES_PLOT_IS_IMPROVED',		'REQUIREMENT_PLOT_HAS_ANY_IMPROVEMENT');

--虚拟改良种资源
INSERT INTO Types 
	(Type, 								Kind) 
VALUES 
	('IMPROVEMENT_PLANTATION_RESOURCE', 'KIND_IMPROVEMENT'),
	('IMPROVEMENT_FARM_RESOURCE', 		'KIND_IMPROVEMENT');
insert or replace into Improvements
	(ImprovementType,					Name,										PlunderType,	TraitType,						Icon)
values 
	('IMPROVEMENT_PLANTATION_RESOURCE',	'LOC_IMPROVEMENT_PLANTATION_RESOURCE_NAME',	'NO_PLUNDER',	'TRAIT_CIVILIZATION_NO_PLAYER',	'ICON_IMPROVEMENT_PLANTATION_RESOURCE'),
	('IMPROVEMENT_FARM_RESOURCE',		'LOC_IMPROVEMENT_FARM_RESOURCE_NAME',		'NO_PLUNDER',	'TRAIT_CIVILIZATION_NO_PLAYER',	'ICON_IMPROVEMENT_FARM_RESOURCE');
INSERT INTO Improvement_ValidBuildUnits
	(ImprovementType,					UnitType)
VALUES 
	('IMPROVEMENT_PLANTATION_RESOURCE',	'UNIT_BUILDER'),
	('IMPROVEMENT_FARM_RESOURCE',		'UNIT_BUILDER');

INSERT INTO Improvement_ValidTerrains
	(ImprovementType,					TerrainType)
VALUES 
	('IMPROVEMENT_PLANTATION_RESOURCE',	'TERRAIN_GRASS'),
	('IMPROVEMENT_PLANTATION_RESOURCE',	'TERRAIN_GRASS_HILLS'),
	('IMPROVEMENT_PLANTATION_RESOURCE',	'TERRAIN_PLAINS'),
	('IMPROVEMENT_PLANTATION_RESOURCE',	'TERRAIN_PLAINS_HILLS'),
	('IMPROVEMENT_FARM_RESOURCE',		'TERRAIN_GRASS'),
	('IMPROVEMENT_FARM_RESOURCE',		'TERRAIN_GRASS_HILLS'),
	('IMPROVEMENT_FARM_RESOURCE',		'TERRAIN_PLAINS'),
	('IMPROVEMENT_FARM_RESOURCE',		'TERRAIN_PLAINS_HILLS');

INSERT INTO Improvement_ValidFeatures
	(ImprovementType,					FeatureType)
VALUES 
	('IMPROVEMENT_PLANTATION_RESOURCE',	'FEATURE_FLOODPLAINS'),
	('IMPROVEMENT_PLANTATION_RESOURCE',	'FEATURE_FLOODPLAINS_GRASSLAND'),
	('IMPROVEMENT_PLANTATION_RESOURCE',	'FEATURE_FLOODPLAINS_PLAINS'),
	('IMPROVEMENT_FARM_RESOURCE',		'FEATURE_FLOODPLAINS'),
	('IMPROVEMENT_FARM_RESOURCE',		'FEATURE_FLOODPLAINS_GRASSLAND'),
	('IMPROVEMENT_FARM_RESOURCE',		'FEATURE_FLOODPLAINS_PLAINS');

insert or replace into Modifiers
	(ModifierId,								ModifierType)
VALUES 
	('PLAYER_CAN_BUILD_PLANTATION_RESOURCE',	'MODIFIER_PLAYER_ADJUST_VALID_IMPROVEMENT'),
	('PLAYER_CAN_BUILD_FARM_RESOURCE',			'MODIFIER_PLAYER_ADJUST_VALID_IMPROVEMENT');

insert or replace into ModifierArguments
	(ModifierId,								Name,				Value)
VALUES 
	('PLAYER_CAN_BUILD_PLANTATION_RESOURCE',	'ImprovementType',	'IMPROVEMENT_PLANTATION_RESOURCE'),
	('PLAYER_CAN_BUILD_FARM_RESOURCE',			'ImprovementType',	'IMPROVEMENT_FARM_RESOURCE');

INSERT INTO CivilopediaPageExcludes
	(SectionId,							PageId)
VALUES 
	('IMPROVEMENTS',					'IMPROVEMENT_PLANTATION_RESOURCE'),
	('IMPROVEMENTS',					'PLAYER_CAN_BUILD_FARM_RESOURCE');

--陆羽改良种植园资源加产
insert or replace into Modifiers(ModifierId,	ModifierType,	SubjectRequirementSetId)
select 'LU_YU_IMPROVED_' || ResourceType || '_YIELD', 'MODIFIER_PLAYER_ADJUST_PLOT_YIELD',	'C_PLOT_HAS_' || ResourceType || 'REQUIREMENTS'
FROM Improvement_ValidResources WHERE ImprovementType = 'IMPROVEMENT_PLANTATION';

insert or replace into ModifierArguments(ModifierId,	Name,	Value)
select 'LU_YU_IMPROVED_' || ResourceType || '_YIELD',	'YieldType', 'YIELD_CULTURE,YIELD_GOLD'
FROM Improvement_ValidResources WHERE ImprovementType = 'IMPROVEMENT_PLANTATION';

insert or replace into ModifierArguments(ModifierId,	Name,	Value)
select 'LU_YU_IMPROVED_' || ResourceType || '_YIELD',	'Amount', '2,2'
FROM Improvement_ValidResources WHERE ImprovementType = 'IMPROVEMENT_PLANTATION';

--陈振龙改良农田资源加产
insert or replace into Modifiers(ModifierId,	ModifierType,	SubjectRequirementSetId)
select 'CHEN_ZHENLONG_IMPROVED_' || ResourceType || '_YIELD', 'MODIFIER_PLAYER_ADJUST_PLOT_YIELD',	'C_PLOT_HAS_' || ResourceType || 'REQUIREMENTS'
FROM Improvement_ValidResources WHERE ImprovementType = 'IMPROVEMENT_FARM';

insert or replace into ModifierArguments(ModifierId,	Name,	Value)
select 'CHEN_ZHENLONG_IMPROVED_' || ResourceType || '_YIELD',	'YieldType', 'YIELD_CULTURE,YIELD_GOLD'
FROM Improvement_ValidResources WHERE ImprovementType = 'IMPROVEMENT_FARM';

insert or replace into ModifierArguments(ModifierId,	Name,	Value)
select 'CHEN_ZHENLONG_IMPROVED_' || ResourceType || '_YIELD',	'Amount', '2,2'
FROM Improvement_ValidResources WHERE ImprovementType = 'IMPROVEMENT_FARM';

insert or ignore into RequirementSets(RequirementSetId,	RequirementSetType)
select 'C_PLOT_HAS_' || ResourceType || 'REQUIREMENTS',	'REQUIREMENTSET_TEST_ALL'
FROM Improvement_ValidResources WHERE ImprovementType IN ('IMPROVEMENT_FARM', 'IMPROVEMENT_PLANTATION', 'IMPROVEMENT_PASTURE', 'IMPROVEMENT_CAMP');

insert or ignore into RequirementSetRequirements(RequirementSetId,	RequirementId)
select 'C_PLOT_HAS_' || ResourceType || 'REQUIREMENTS',	'C_REQUIRES_PLOT_HAS_' || ResourceType
FROM Improvement_ValidResources WHERE ImprovementType IN ('IMPROVEMENT_FARM', 'IMPROVEMENT_PLANTATION', 'IMPROVEMENT_PASTURE', 'IMPROVEMENT_CAMP');

--宋应星
insert or replace into GreatPersonIndividualActionModifiers(GreatPersonIndividualType,	ModifierId,	AttachmentTargetType)
select 'GREAT_PERSON_INDIVIDUAL_SONG_YINGXING',	'SONG_YINGXING_' || BuildingType || '_FOOD', 'GREAT_PERSON_ACTION_ATTACHMENT_TARGET_PLAYER'
from Buildings where PrereqDistrict = 'DISTRICT_CAMPUS' or PrereqDistrict = 'DISTRICT_THEATER';

insert or replace into Modifiers(ModifierId,	ModifierType)
select 'SONG_YINGXING_' || BuildingType || '_FOOD', 'MODIFIER_PLAYER_CITIES_ADJUST_BUILDING_YIELD_CHANGE'
from Buildings where PrereqDistrict = 'DISTRICT_CAMPUS' or PrereqDistrict = 'DISTRICT_THEATER';

insert or replace into ModifierArguments(ModifierId,	Name,	Value)
select 'SONG_YINGXING_' || BuildingType || '_FOOD', 'BuildingType',		BuildingType
from Buildings where PrereqDistrict = 'DISTRICT_CAMPUS' or PrereqDistrict = 'DISTRICT_THEATER';

insert or replace into ModifierArguments(ModifierId,	Name,	Value)
select 'SONG_YINGXING_' || BuildingType || '_FOOD', 'YieldType',	'YIELD_FOOD'
from Buildings where PrereqDistrict = 'DISTRICT_CAMPUS' or PrereqDistrict = 'DISTRICT_THEATER';

insert or replace into ModifierArguments(ModifierId,	Name,	Value)
select 'SONG_YINGXING_' || BuildingType || '_FOOD', 'Amount',	2
from Buildings where PrereqDistrict = 'DISTRICT_CAMPUS' or PrereqDistrict = 'DISTRICT_THEATER';

insert or replace into GreatPersonIndividualActionModifiers(GreatPersonIndividualType,	ModifierId,	AttachmentTargetType)
select 'GREAT_PERSON_INDIVIDUAL_SONG_YINGXING',	'SONG_YINGXING_' || BuildingType || '_SCIENCE', 'GREAT_PERSON_ACTION_ATTACHMENT_TARGET_PLAYER'
from Buildings where PrereqDistrict = 'DISTRICT_CAMPUS' or PrereqDistrict = 'DISTRICT_THEATER';

insert or replace into Modifiers(ModifierId,	ModifierType)
select 'SONG_YINGXING_' || BuildingType || '_SCIENCE', 'MODIFIER_PLAYER_CITIES_ADJUST_BUILDING_YIELD_CHANGE'
from Buildings where PrereqDistrict = 'DISTRICT_CAMPUS' or PrereqDistrict = 'DISTRICT_THEATER';

insert or replace into ModifierArguments(ModifierId,	Name,	Value)
select 'SONG_YINGXING_' || BuildingType || '_SCIENCE', 'BuildingType',		BuildingType
from Buildings where PrereqDistrict = 'DISTRICT_CAMPUS' or PrereqDistrict = 'DISTRICT_THEATER';

insert or replace into ModifierArguments(ModifierId,	Name,	Value)
select 'SONG_YINGXING_' || BuildingType || '_SCIENCE', 'YieldType',	'YIELD_SCIENCE'
from Buildings where PrereqDistrict = 'DISTRICT_CAMPUS' or PrereqDistrict = 'DISTRICT_THEATER';

insert or replace into ModifierArguments(ModifierId,	Name,	Value)
select 'SONG_YINGXING_' || BuildingType || '_SCIENCE', 'Amount',	2
from Buildings where PrereqDistrict = 'DISTRICT_CAMPUS' or PrereqDistrict = 'DISTRICT_THEATER';

--庄园req
insert or ignore into RequirementSets
		(RequirementSetId,											RequirementSetType)
values	('C_PLOT_HAS_C_MANOR_HOUSE_LUXURY_RESOURCE',				'REQUIREMENTSET_TEST_ANY');

INSERT OR IGNORE INTO RequirementSetRequirements
		(RequirementSetId,								RequirementId)
SELECT	'C_PLOT_HAS_C_MANOR_HOUSE_LUXURY_RESOURCE',			'C_REQUIRES_' || Improvement_ValidResources.ResourceType || '_IN_PLOT'
FROM Improvement_ValidResources INNER JOIN Resources ON Improvement_ValidResources.ResourceType = Resources.ResourceType
WHERE Resources.ResourceClassType = 'RESOURCECLASS_LUXURY' 
AND Improvement_ValidResources.ImprovementType IN ('IMPROVEMENT_FARM', 'IMPROVEMENT_PLANTATION', 'IMPROVEMENT_PASTURE', 'IMPROVEMENT_CAMP');

INSERT OR IGNORE INTO Requirements
		(RequirementId,									RequirementType)
SELECT	'C_REQUIRES_' || Improvement_ValidResources.ResourceType || '_IN_PLOT',			'REQUIREMENT_PLOT_RESOURCE_TYPE_MATCHES'
FROM Improvement_ValidResources INNER JOIN Resources ON Improvement_ValidResources.ResourceType = Resources.ResourceType
WHERE Resources.ResourceClassType = 'RESOURCECLASS_LUXURY' 
AND Improvement_ValidResources.ImprovementType IN ('IMPROVEMENT_FARM', 'IMPROVEMENT_PLANTATION', 'IMPROVEMENT_PASTURE', 'IMPROVEMENT_CAMP');

INSERT OR IGNORE INTO RequirementArguments
		(RequirementId,									Name,		Value)
SELECT	'C_REQUIRES_' || Improvement_ValidResources.ResourceType || '_IN_PLOT',	'ResourceType',	Improvement_ValidResources.ResourceType
FROM Improvement_ValidResources INNER JOIN Resources ON Improvement_ValidResources.ResourceType = Resources.ResourceType
WHERE Resources.ResourceClassType = 'RESOURCECLASS_LUXURY' 
AND Improvement_ValidResources.ImprovementType IN ('IMPROVEMENT_FARM', 'IMPROVEMENT_PLANTATION', 'IMPROVEMENT_PASTURE', 'IMPROVEMENT_CAMP');