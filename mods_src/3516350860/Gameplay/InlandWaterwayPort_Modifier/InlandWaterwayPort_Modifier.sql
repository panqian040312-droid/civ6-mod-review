-- InlandWaterwayPort_Modifier
-- Author: Ophidy
-- DateCreated: 11/27/2024 4:28:46 PM
--------------------------------------------------------------
--========================================================================================================================
-- Prep
--========================================================================================================================
	CREATE TABLE InlandWaterwayPort_Counter(
		CounterID INT PRIMARY KEY
	);

	INSERT INTO InlandWaterwayPort_Counter
			(CounterID)
	VALUES	(1), (2), (3), (4), (5), (6), (7), (8), (9), (10);


	INSERT INTO Types
			(
				Type,
				Kind
			)
	VALUES
			(
				'MODTYPE_IWP_CITY_DISTRICTS_ATTACH_MODIFIER',
				'KIND_MODIFIER'
			);

	INSERT INTO DynamicModifiers
			(
				ModifierType,
				CollectionType,
				EffectType
			)
	VALUES
			(
				'MODTYPE_IWP_CITY_DISTRICTS_ATTACH_MODIFIER',
				'COLLECTION_CITY_DISTRICTS',
				'EFFECT_ATTACH_MODIFIER'
			);


--========================================================================================================================
-- Building Modifiers
--========================================================================================================================
	INSERT INTO BuildingModifiers
			(
				BuildingType,
				ModifierId
			)
	SELECT DISTINCT
			'BUILDING_C_INLAND_WATERWAY_PORT',
			'MODFEAT_INLAND_WATERWAY_PORT_YIELD_'||CounterID
	FROM InlandWaterwayPort_Counter;
	
	INSERT INTO Modifiers
			(
				ModifierId,
				ModifierType,
				SubjectRequirementSetId
			)
	SELECT DISTINCT
			'MODFEAT_INLAND_WATERWAY_PORT_YIELD_'||CounterID,
			'MODTYPE_IWP_CITY_DISTRICTS_ATTACH_MODIFIER',
			'REQSET_IWP_DISTRICT_IS_CITY_CENTER'
	FROM InlandWaterwayPort_Counter;

	INSERT INTO ModifierArguments
			(
				ModifierId,
				Name,
				Value
			)
	SELECT DISTINCT
			'MODFEAT_INLAND_WATERWAY_PORT_YIELD_'||CounterID,
			'ModifierId',
			'MODFEAT_INLAND_WATERWAY_PORT_RIVER_YIELD_FOOD_'||CounterID
	FROM InlandWaterwayPort_Counter;

	INSERT INTO Modifiers
			(
				ModifierId,
				ModifierType,
				SubjectRequirementSetId
			)
	SELECT DISTINCT
			'MODFEAT_INLAND_WATERWAY_PORT_RIVER_YIELD_FOOD_'||CounterID,
			'MODIFIER_BUILDING_YIELD_CHANGE',
			'REQSET_IWP_PLAYER_PLOT_PROPERTY_'||CounterID
	FROM InlandWaterwayPort_Counter;

	INSERT INTO ModifierArguments
			(
				ModifierId,
				Name,
				Value
			)
	SELECT DISTINCT
			'MODFEAT_INLAND_WATERWAY_PORT_RIVER_YIELD_FOOD_'||CounterID,
			'BuildingType',
			'BUILDING_C_INLAND_WATERWAY_PORT'
	FROM InlandWaterwayPort_Counter
	UNION SELECT
			'MODFEAT_INLAND_WATERWAY_PORT_RIVER_YIELD_FOOD_'||CounterID,
			'YieldType',
			'YIELD_FOOD'
	FROM InlandWaterwayPort_Counter
	UNION SELECT
			'MODFEAT_INLAND_WATERWAY_PORT_RIVER_YIELD_FOOD_'||CounterID,
			'Amount',
			1
	FROM InlandWaterwayPort_Counter;


--========================================================================================================================
-- Requirements
--========================================================================================================================

	INSERT INTO RequirementSets
			(
				RequirementSetId,
				RequirementSetType
			)
	VALUES
			(
				'REQSET_IWP_DISTRICT_IS_CITY_CENTER',
				'REQUIREMENTSET_TEST_ALL'
			);

	INSERT INTO RequirementSetRequirements
			(
				RequirementSetId,
				RequirementId
			)
	VALUES
			(
				'REQSET_IWP_DISTRICT_IS_CITY_CENTER',
				'REQUIRES_DISTRICT_IS_CITY_CENTER'
			);
	
	INSERT INTO RequirementSets
			(
				RequirementSetId,
				RequirementSetType
			)
	SELECT DISTINCT
			'REQSET_IWP_PLAYER_PLOT_PROPERTY_'||CounterID,
			'REQUIREMENTSET_TEST_ALL'
	FROM InlandWaterwayPort_Counter;

	INSERT INTO RequirementSetRequirements
			(
				RequirementSetId,
				RequirementId
			)
	SELECT DISTINCT
			'REQSET_IWP_PLAYER_PLOT_PROPERTY_'||CounterID,
			'REQ_IWP_PLAYER_PLOT_PROPERTY_'||CounterID
	FROM InlandWaterwayPort_Counter;

	INSERT INTO Requirements
			(
				RequirementId,
				RequirementType
			)
	SELECT DISTINCT
			'REQ_IWP_PLAYER_PLOT_PROPERTY_'||CounterID,
			'REQUIREMENT_PLOT_PROPERTY_MATCHES'
	FROM InlandWaterwayPort_Counter;

	INSERT INTO RequirementArguments
			(
				RequirementId,
				Name,
				Value
			)
	SELECT DISTINCT
			'REQ_IWP_PLAYER_PLOT_PROPERTY_'||CounterID,
			'PropertyName',
			'KeyInlandWaterwayPort'
	FROM InlandWaterwayPort_Counter
	UNION SELECT
			'REQ_IWP_PLAYER_PLOT_PROPERTY_'||CounterID,
			'PropertyMinimum',
			CounterID
	FROM InlandWaterwayPort_Counter;

	DROP TABLE InlandWaterwayPort_Counter;