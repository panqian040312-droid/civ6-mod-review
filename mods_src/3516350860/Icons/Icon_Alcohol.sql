-- Icon_Alcohol
-- Author: Ophidy
-- DateCreated: 12/24/2024 4:36:59 PM
--------------------------------------------------------------
--==========================================================================================================================
-- Prep
--==========================================================================================================================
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
--==========================================================================================================================
-- ICONS
--==========================================================================================================================
-- IconTextureAtlases
-------------------------------------
INSERT INTO IconTextureAtlases
		(Name,										IconSize,		Baseline,	Filename)
VALUES	('ATLAS_ICON_RESOURCE_C_ALCOHOL_GENERAL',	38,				0,			'ICON_RESOURCE_C_ALCOHOL_GENERAL_NEW_38'),
		('ATLAS_ICON_RESOURCE_C_ALCOHOL_GENERAL',	50,				0,			'ICON_RESOURCE_C_ALCOHOL_GENERAL_NEW_50'),
		('ATLAS_ICON_RESOURCE_C_ALCOHOL_GENERAL',	64,				0,			'ICON_RESOURCE_C_ALCOHOL_GENERAL_NEW_64'),
		('ATLAS_ICON_RESOURCE_C_ALCOHOL_GENERAL',	256,			0,			'ICON_RESOURCE_C_ALCOHOL_GENERAL_NEW_256'),
		('ATLAS_ICON_RESOURCE_C_ALCOHOL_GENERAL',	22,				6,			'ICON_RESOURCE_C_ALCOHOL_GENERAL_NEW_22');
-------------------------------------
-- IconDefinitions
-------------------------------------
INSERT INTO IconDefinitions
		(Name,												Atlas, 										'Index')
VALUES  ('ICON_RESOURCE_C_ALCOHOL_GENERAL',					'ATLAS_ICON_RESOURCE_C_ALCOHOL_GENERAL',	0),
		('RESOURCE_C_ALCOHOL_GENERAL',						'ATLAS_ICON_RESOURCE_C_ALCOHOL_GENERAL',	0);


INSERT INTO IconAliases
		(Name,												OtherName)
SELECT	'ICON_RESOURCE_C_ALCOHOL_'||CivilizationType,		'ICON_RESOURCE_C_ALCOHOL_GENERAL'
FROM UniqueAlcoholCivilizations
UNION 
SELECT 'RESOURCE_C_ALCOHOL_'||CivilizationType,				'RESOURCE_C_ALCOHOL_GENERAL'
FROM UniqueAlcoholCivilizations;
--=============================================================================================	============================
--==========================================================================================================================