--新增开局按钮：是否加载左侧侧滑栏
INSERT OR IGNORE INTO Parameters (ConfigurationGroup, ConfigurationId, DefaultValue, Description, Domain, GroupId, Hash, Name, ParameterId, SortIndex)
VALUES ('Game', 'RUIVO_DISABLE_MAB_POPUP', 0, 'LOC_RUIVO_DISABLE_MAB_POPUP_DESC', 'bool', 'AdvancedOptions', 0, 'LOC_RUIVO_DISABLE_MAB_POPUP_NAME', 'RUIVO_DISABLE_MAB_POPUP_ID', 999);
-- [修复] 下面这条 GlobalParameters 写入属于 Gameplay 库；本文件在 Configuration(FrontEnd) 库执行，该库没有 GlobalParameters 表，
--        原样保留会让整段 SQL 报 'no such table: GlobalParameters' / Error Loading SQL。
--        同一条写入已在 MAB_CORE_TABLE_INFO.sql（InGame, LoadOrder -1）里，删除此处即可。
--    INSERT OR IGNORE INTO GlobalParameters (Name, Value) VALUES
--    ('RUIVO_MODULAR_ADJACENCY_BONUS_ABLED', '1');
--============================================================================================================================
