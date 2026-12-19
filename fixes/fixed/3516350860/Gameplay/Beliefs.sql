--信仰买农业区建筑
INSERT OR replace INTO Types
	(Type,																		Kind)
VALUES	
	('MODIFIER_CITY_ADJUST_BUILDING_PURCHASE_COST',								'KIND_MODIFIER'),
	('BELIEF_C_MONASTERY_ECONOMY',												'KIND_BELIEF');

insert or ignore into DynamicModifiers
	(ModifierType,																CollectionType,						EffectType)
values
	('MODIFIER_CITY_ADJUST_BUILDING_PURCHASE_COST',								'COLLECTION_OWNER',					'EFFECT_ADJUST_BUILDING_PURCHASE_COST');

insert or replace into Beliefs
	(BeliefType,						Name,			Description,			BeliefClassType)
values
	('BELIEF_C_MONASTERY_ECONOMY',		'LOC_BELIEF_C_MONASTERY_ECONOMY_NAME',	'LOC_BELIEF_C_MONASTERY_ECONOMY_DESCRIPTION',	'BELIEF_CLASS_FOLLOWER');

insert or replace into BeliefModifiers
	(BeliefType,						ModifierID)
values
	('BELIEF_C_MONASTERY_ECONOMY',								'FAITH_PURCHASE_AGRICULTURAL_BUILDINGS');

insert or replace into Modifiers
	(ModifierId,												ModifierType,													SubjectRequirementSetId)
values
	('FAITH_PURCHASE_AGRICULTURAL_BUILDINGS',					'MODIFIER_ALL_CITIES_ATTACH_MODIFIER',							'CITY_FOLLOWS_RELIGION_REQUIREMENTS'),
	('FAITH_PURCHASE_AGRICULTURAL_BUILDINGS_MODIFIER',			'MODIFIER_CITY_ENABLE_BUILDING_FAITH_PURCHASE',					NULL);

insert or replace into ModifierArguments
	(ModifierId,												Name,					Value)
values
	('FAITH_PURCHASE_AGRICULTURAL_BUILDINGS',					'ModifierId',			'FAITH_PURCHASE_AGRICULTURAL_BUILDINGS_MODIFIER'),
	('FAITH_PURCHASE_AGRICULTURAL_BUILDINGS_MODIFIER',			'DistrictType',			'DISTRICT_C_AGRICULTURE');

--农业区建筑8折
insert or replace into BeliefModifiers
	(BeliefType,						ModifierID)
select
	'BELIEF_C_MONASTERY_ECONOMY',		'AGRICULTURAL' || BuildingType || '_PURCHASE_CHEAPER'
from Buildings where PrereqDistrict = 'DISTRICT_C_AGRICULTURE' and IsWonder = 0;
insert or replace into Modifiers
	(ModifierId,															ModifierType,											SubjectRequirementSetId)
select
	'AGRICULTURAL' || BuildingType || '_PURCHASE_CHEAPER',					'MODIFIER_ALL_CITIES_ATTACH_MODIFIER',					'CITY_FOLLOWS_RELIGION_REQUIREMENTS'
from Buildings where PrereqDistrict = 'DISTRICT_C_AGRICULTURE' and IsWonder = 0;
insert or replace into Modifiers
	(ModifierId,																ModifierType,											SubjectRequirementSetId)
select
	'AGRICULTURAL' || BuildingType || '_PURCHASE_CHEAPER_MODIFIER',				'MODIFIER_CITY_ADJUST_BUILDING_PURCHASE_COST',			NULL
from Buildings where PrereqDistrict = 'DISTRICT_C_AGRICULTURE' and IsWonder = 0;
insert or replace into ModifierArguments
	(ModifierId,																Name,					Value)
select
	'AGRICULTURAL' || BuildingType || '_PURCHASE_CHEAPER',						'ModifierId',			'AGRICULTURAL' || BuildingType || '_PURCHASE_CHEAPER_MODIFIER'
from Buildings where PrereqDistrict = 'DISTRICT_C_AGRICULTURE' and IsWonder = 0;
insert or replace into ModifierArguments
	(ModifierId,																Name,					Value)
select
	'AGRICULTURAL' || BuildingType || '_PURCHASE_CHEAPER_MODIFIER',				'BuildingType',			BuildingType
from Buildings where PrereqDistrict = 'DISTRICT_C_AGRICULTURE' and IsWonder = 0;
insert or replace into ModifierArguments
	(ModifierId,																Name,					Value)
select
	'AGRICULTURAL' || BuildingType || '_PURCHASE_CHEAPER_MODIFIER',				'Amount',				20
from Buildings where PrereqDistrict = 'DISTRICT_C_AGRICULTURE' and IsWonder = 0;

--农业区相邻转信仰
insert or replace into BeliefModifiers
	(BeliefType,						ModifierID)
values
	('BELIEF_C_MONASTERY_ECONOMY',		'AGRICULTURE_ADJACENCY_FAITH');

insert or replace into Modifiers
	(ModifierId,						ModifierType,													SubjectRequirementSetId)
values
	('AGRICULTURE_ADJACENCY_FAITH',		'MODIFIER_ALL_DISTRICTS_ADJUST_YIELD_BASED_ON_ADJACENCY_BONUS',	'REQSET_C_CITY_FOLLOWS_RELIGION_AND_PLOT_HAS_AGRICULTURE');

insert or replace into ModifierArguments
	(ModifierId,						Name,					Value)
values
	('AGRICULTURE_ADJACENCY_FAITH',		'YieldTypeToMirror',	'YIELD_FOOD'),
	('AGRICULTURE_ADJACENCY_FAITH',		'YieldTypeToGrant',		'YIELD_FAITH');

INSERT INTO RequirementSets 
	(RequirementSetId, 														RequirementSetType) 
VALUES 
	('REQSET_C_CITY_FOLLOWS_RELIGION_AND_PLOT_HAS_AGRICULTURE',				'REQUIREMENTSET_TEST_ALL');

INSERT INTO RequirementSetRequirements 
	(RequirementSetId, 														RequirementId) 
VALUES 
	('REQSET_C_CITY_FOLLOWS_RELIGION_AND_PLOT_HAS_AGRICULTURE',				'REQUIRES_CITY_FOLLOWS_RELIGION'),
	('REQSET_C_CITY_FOLLOWS_RELIGION_AND_PLOT_HAS_AGRICULTURE',				'REQ_C_PLOT_HAS_AGRICULTURE');

INSERT INTO Requirements 
	(RequirementId, 														RequirementType) 
VALUES 
	('REQ_C_PLOT_HAS_AGRICULTURE',											'REQUIREMENT_PLOT_DISTRICT_TYPE_MATCHES');

INSERT INTO RequirementArguments 
	(RequirementId, 														Name,				Value) 
VALUES
	('REQ_C_PLOT_HAS_AGRICULTURE',											'DistrictType',		'DISTRICT_C_AGRICULTURE');

-- [修复] 当前游戏版本(1.0.12.74)的 Gameplay Schema 没有 BeliefsSortIndex 表
--        （只有 Beliefs / BeliefClasses / BeliefModifiers），原语句会导致
--        [Gameplay] ERROR: no such table: BeliefsSortIndex。注释掉，信条排序使用默认值。
-- 信条排序
-- insert or replace into BeliefsSortIndex (BeliefType, SortIndex)
-- 	values ('BELIEF_C_MONASTERY_ECONOMY', 116);