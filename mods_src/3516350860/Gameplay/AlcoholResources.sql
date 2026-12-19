-- AlcoholResources
-- Author: Ophidy
-- DateCreated: 12/3/2024 2:22:47 PM
--------------------------------------------------------------
--========================================================================================================================
-- Prep
--========================================================================================================================
	CREATE TABLE IF NOT EXISTS UniqueAlcoholCivilizations (
		CivilizationType TEXT,
		PRIMARY KEY (CivilizationType)
	);


	INSERT OR REPLACE INTO UniqueAlcoholCivilizations 
		(CivilizationType)
	VALUES
		('CIVILIZATION_AMERICA'		),
		('CIVILIZATION_ARABIA'		),
		('CIVILIZATION_AUSTRALIA'	),
		('CIVILIZATION_AZTEC'		),
		('CIVILIZATION_BABYLON_STK'	),
		('CIVILIZATION_BRAZIL'		),
		('CIVILIZATION_BYZANTIUM'	),
		('CIVILIZATION_CANADA'		),
		('CIVILIZATION_CHINA'		),
		('CIVILIZATION_CREE'		),
		('CIVILIZATION_EGYPT'		),
		('CIVILIZATION_ENGLAND'		),
		('CIVILIZATION_ETHIOPIA'	),
		('CIVILIZATION_FRANCE'		),
		('CIVILIZATION_GAUL'		),
		('CIVILIZATION_GEORGIA'		),
		('CIVILIZATION_GERMANY'		),
		('CIVILIZATION_GRAN_COLOMBIA'),
		('CIVILIZATION_GREECE'		),
		('CIVILIZATION_HUNGARY'		),
		('CIVILIZATION_INCA'		),
		('CIVILIZATION_INDIA'		),
		('CIVILIZATION_INDONESIA'	),
		('CIVILIZATION_JAPAN'		),
		('CIVILIZATION_KHMER'		),
		('CIVILIZATION_KONGO'		),
		('CIVILIZATION_KOREA'		),
		('CIVILIZATION_MACEDON'		),
		('CIVILIZATION_MALI'		),
		('CIVILIZATION_MAORI'		),
		('CIVILIZATION_MAPUCHE'		),
		('CIVILIZATION_MAYA'		),
		('CIVILIZATION_MONGOLIA'	),
		('CIVILIZATION_NETHERLANDS'	),
		('CIVILIZATION_NORWAY'		),
		('CIVILIZATION_NUBIA'		),
		('CIVILIZATION_OTTOMAN'		),
		('CIVILIZATION_PERSIA'		),
		('CIVILIZATION_PHOENICIA'	),
		('CIVILIZATION_POLAND'		),
		('CIVILIZATION_PORTUGAL'	),
		('CIVILIZATION_ROME'		),
		('CIVILIZATION_RUSSIA'		),
		('CIVILIZATION_SCOTLAND'	),
		('CIVILIZATION_SCYTHIA'		),
		('CIVILIZATION_SPAIN'		),
		('CIVILIZATION_SUMERIA'		),
		('CIVILIZATION_SWEDEN'		),
		('CIVILIZATION_VIETNAM'		),
		('CIVILIZATION_ZULU'		);


--========================================================================================================================
-- Free Alcohol For Every Civs
--========================================================================================================================
	INSERT OR IGNORE INTO BuildingModifiers
			(BuildingType,				ModifierId)
	SELECT
			'BUILDING_C_BREWERY',		'MODFEAT_C_BREWERY_GRANT_ALCOHOL_'||CivilizationType
	FROM Civilizations WHERE StartingCivilizationLevelType = 'CIVILIZATION_LEVEL_FULL_CIV';

	INSERT OR IGNORE INTO Modifiers
			(
				ModifierId,				
				ModifierType,
				SubjectRequirementSetId
			)
	SELECT
				'MODFEAT_C_BREWERY_GRANT_ALCOHOL_'||CivilizationType,
				'MODIFIER_SINGLE_CITY_GRANT_RESOURCE_IN_CITY',
				'REQSET_C_BREWERY_PLAYER_IS_'||CivilizationType
	FROM Civilizations WHERE StartingCivilizationLevelType = 'CIVILIZATION_LEVEL_FULL_CIV';

	INSERT OR IGNORE INTO ModifierArguments
			(
				ModifierId,
				Name,
				Value
			)
	SELECT
				'MODFEAT_C_BREWERY_GRANT_ALCOHOL_'||CivilizationType,
				'ResourceType',
				CASE 
					WHEN CivilizationType IN (SELECT CivilizationType FROM UniqueAlcoholCivilizations) THEN 'RESOURCE_C_ALCOHOL_'||CivilizationType
					ELSE 'RESOURCE_C_ALCOHOL_GENERAL'
				END
	FROM Civilizations WHERE StartingCivilizationLevelType = 'CIVILIZATION_LEVEL_FULL_CIV'
	UNION SELECT
				'MODFEAT_C_BREWERY_GRANT_ALCOHOL_'||CivilizationType,
				'Amount',
				1
	FROM Civilizations WHERE StartingCivilizationLevelType = 'CIVILIZATION_LEVEL_FULL_CIV';

	INSERT OR IGNORE INTO RequirementSets
			(
				RequirementSetId,
				RequirementSetType
			)
	SELECT
				'REQSET_C_BREWERY_PLAYER_IS_'||CivilizationType,
				'REQUIREMENTSET_TEST_ALL'
	FROM Civilizations WHERE StartingCivilizationLevelType = 'CIVILIZATION_LEVEL_FULL_CIV';

	INSERT OR IGNORE INTO RequirementSetRequirements
			(
				RequirementSetId,
				RequirementId
			)
	SELECT
				'REQSET_C_BREWERY_PLAYER_IS_'||CivilizationType,
				'REQ_C_BREWERY_PLAYER_IS_'||CivilizationType
	FROM Civilizations WHERE StartingCivilizationLevelType = 'CIVILIZATION_LEVEL_FULL_CIV';

	INSERT OR IGNORE INTO Requirements
			(
				RequirementId,
				RequirementType
			)
	SELECT
				'REQ_C_BREWERY_PLAYER_IS_'||CivilizationType,
				'REQUIREMENT_PLAYER_TYPE_MATCHES'
	FROM Civilizations WHERE StartingCivilizationLevelType = 'CIVILIZATION_LEVEL_FULL_CIV';

	INSERT OR IGNORE INTO RequirementArguments
			(
				RequirementId,
				Name,
				Value
			)
	SELECT
				'REQ_C_BREWERY_PLAYER_IS_'||CivilizationType,
				'CivilizationType',
				CivilizationType
	FROM Civilizations WHERE StartingCivilizationLevelType = 'CIVILIZATION_LEVEL_FULL_CIV';

		-- ==== Register Unique Alcohol Resources ==== --
		INSERT OR REPLACE INTO Types
				(
					Type,
					Kind
				)
		SELECT
					'RESOURCE_C_ALCOHOL_'||CivilizationType,
					'KIND_RESOURCE'
		FROM Civilizations WHERE CivilizationType IN (SELECT CivilizationType FROM UniqueAlcoholCivilizations);

		INSERT OR REPLACE INTO Resources
				(
					ResourceType,
					Name,
					ResourceClassType,
					Happiness
				)
		SELECT
					'RESOURCE_C_ALCOHOL_'||CivilizationType,
					'LOC_RESOURCE_C_ALCOHOL_'||CivilizationType||'_NAME',
					'RESOURCECLASS_LUXURY',
					4
		FROM Civilizations WHERE CivilizationType IN (SELECT CivilizationType FROM UniqueAlcoholCivilizations);
			
			-- Remember the General One --
			INSERT OR REPLACE INTO Types
					(
						Type,
						Kind
					)
			VALUES
					(
						'RESOURCE_C_ALCOHOL_GENERAL',
						'KIND_RESOURCE'
					);

			INSERT OR REPLACE INTO Resources
					(
						ResourceType,
						Name,
						ResourceClassType,
						Happiness
					)
			VALUES
					(
						'RESOURCE_C_ALCOHOL_GENERAL',
						'LOC_RESOURCE_C_ALCOHOL_GENERAL_NAME',
						'RESOURCECLASS_LUXURY',
						4
					);


	-- =================================================================
	-- ==== We Need a Trigger To Give Mod Civs Alcohol Resources ==== --
	DROP TRIGGER IF EXISTS AlcoholResourcesTrigger;
	
	CREATE TRIGGER AlcoholResourcesTrigger
	AFTER INSERT ON Civilizations
	WHEN NEW.StartingCivilizationLevelType = 'CIVILIZATION_LEVEL_FULL_CIV'
	BEGIN
		INSERT OR IGNORE INTO BuildingModifiers
			(
				BuildingType,
				ModifierId
			)
		VALUES
			(
				'BUILDING_C_BREWERY',
				'MODFEAT_C_BREWERY_GRANT_ALCOHOL_'||NEW.CivilizationType
			);

		INSERT OR IGNORE INTO Modifiers
			(
				ModifierId,
				ModifierType,
				SubjectRequirementSetId
			)
		VALUES
			(
				'MODFEAT_C_BREWERY_GRANT_ALCOHOL_'||NEW.CivilizationType,
				'MODIFIER_SINGLE_CITY_GRANT_RESOURCE_IN_CITY',
				'REQSET_C_BREWERY_PLAYER_IS_'||NEW.CivilizationType
			);

		INSERT OR IGNORE INTO ModifierArguments
			(
				ModifierId,
				Name,
				Value
			)
		VALUES
			(
				'MODFEAT_C_BREWERY_GRANT_ALCOHOL_'||NEW.CivilizationType,
				'ResourceType',
				CASE 
					WHEN NEW.CivilizationType IN (SELECT CivilizationType FROM UniqueAlcoholCivilizations) THEN 'RESOURCE_C_ALCOHOL_'||NEW.CivilizationType
					ELSE 'RESOURCE_C_ALCOHOL_GENERAL'
				END
			),
			(
				'MODFEAT_C_BREWERY_GRANT_ALCOHOL_'||NEW.CivilizationType,
				'Amount',
				1
			);

		INSERT OR IGNORE INTO RequirementSets
			(
				RequirementSetId,
				RequirementSetType
			)
		VALUES
			(
				'REQSET_C_BREWERY_PLAYER_IS_'||NEW.CivilizationType,
				'REQUIREMENTSET_TEST_ALL'
			);

		INSERT OR IGNORE INTO RequirementSetRequirements
			(
				RequirementSetId,
				RequirementId
			)
		VALUES
			(
				'REQSET_C_BREWERY_PLAYER_IS_'||NEW.CivilizationType,
				'REQ_C_BREWERY_PLAYER_IS_'||NEW.CivilizationType
			);

		INSERT OR IGNORE INTO Requirements
			(
				RequirementId,
				RequirementType
			)
		VALUES
			(
				'REQ_C_BREWERY_PLAYER_IS_'||NEW.CivilizationType,
				'REQUIREMENT_PLAYER_TYPE_MATCHES'
			);

		INSERT OR IGNORE INTO RequirementArguments
			(
				RequirementId,
				Name,
				Value
			)
		VALUES
			(
				'REQ_C_BREWERY_PLAYER_IS_'||NEW.CivilizationType,
				'CivilizationType',
				NEW.CivilizationType
			);

		-- ==== Register Alcohol Resources ==== --
		INSERT OR REPLACE INTO Types
				(
					Type,
					Kind
				)
		SELECT
				
					'RESOURCE_C_ALCOHOL_'||NEW.CivilizationType,
					'KIND_RESOURCE'
		WHERE NEW.CivilizationType IN (SELECT CivilizationType FROM UniqueAlcoholCivilizations);

		INSERT OR REPLACE INTO Resources
				(
					ResourceType,
					Name,
					ResourceClassType,
					Happiness
				)
		SELECT
					'RESOURCE_C_ALCOHOL_'||NEW.CivilizationType,
					'LOC_RESOURCE_C_ALCOHOL_'||NEW.CivilizationType||'_NAME',
					'RESOURCECLASS_LUXURY',
					4
		WHERE NEW.CivilizationType IN (SELECT CivilizationType FROM UniqueAlcoholCivilizations);
	END;

--========================================================================================================================
-- Hide the Unique Alcohols in Civilopedia
--========================================================================================================================
/*	INSERT OR IGNORE INTO CivilopediaPageExcludes
			(
				SectionId,					
				PageId
			)
	SELECT
				'RESOURCES',
				'RESOURCE_C_ALCOHOL_'||CivilizationType
	FROM Civilizations WHERE CivilizationType IN (SELECT CivilizationType FROM UniqueAlcoholCivilizations);

	DROP TRIGGER IF EXISTS HideAlcoholInCivilopediaTrigger;
	
	CREATE TRIGGER HideAlcoholInCivilopediaTrigger
	AFTER INSERT ON Civilizations
	WHEN NEW.CivilizationType IN (SELECT CivilizationType FROM UniqueAlcoholCivilizations)
	BEGIN
		INSERT OR IGNORE INTO CivilopediaPageExcludes
			(
				SectionId,					
				PageId
			)
		VALUES
			(
				'RESOURCES',
				'RESOURCE_C_ALCOHOL_'||NEW.CivilizationType
			);
	END;*/
			
			


		