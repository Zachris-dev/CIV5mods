-- Original units using existing game art and improvement portraits by reference.
-- Cost and faith cost -1 prevent ordinary training/purchase.
INSERT INTO UnitClasses (Type, Description, DefaultUnit) VALUES
 ('UNITCLASS_PR_PACKED_ACADEMY','TXT_KEY_PR_PACKED_ACADEMY','UNIT_PR_PACKED_ACADEMY'),
 ('UNITCLASS_PR_PACKED_CUSTOMS','TXT_KEY_PR_PACKED_CUSTOMS','UNIT_PR_PACKED_CUSTOMS'),
 ('UNITCLASS_PR_PACKED_MANUFACTORY','TXT_KEY_PR_PACKED_MANUFACTORY','UNIT_PR_PACKED_MANUFACTORY');

INSERT INTO Units
 (Type,Class,Description,Civilopedia,Strategy,Help,Cost,FaithCost,Moves,Combat,RangedCombat,
  CombatLimit,Domain,DefaultUnitAI,Capture,CivilianAttackPriority,HurryCostModifier,
  AdvancedStartCost,WorkRate,UnitArtInfo,MoveRate,IconAtlas,PortraitIndex,UnitFlagAtlas,UnitFlagIconOffset)
SELECT 'UNIT_PR_PACKED_ACADEMY','UNITCLASS_PR_PACKED_ACADEMY','TXT_KEY_PR_PACKED_ACADEMY',
 'TXT_KEY_PR_TRANSPORT_HELP','TXT_KEY_PR_TRANSPORT_HELP','TXT_KEY_PR_TRANSPORT_HELP',
 -1,-1,2,0,0,0,'DOMAIN_LAND','UNITAI_UNKNOWN','UNITCLASS_PR_PACKED_ACADEMY',
 'CIVILIAN_ATTACK_PRIORITY_HIGH',-1,-1,1000,booster.UnitArtInfo,booster.MoveRate,
 i.IconAtlas,i.PortraitIndex,'PR_PACKED_FLAGS',0
FROM Improvements i, Units booster
WHERE i.Type='IMPROVEMENT_ACADEMY' AND booster.Type='UNIT_SS_BOOSTER'
UNION ALL
SELECT 'UNIT_PR_PACKED_CUSTOMS','UNITCLASS_PR_PACKED_CUSTOMS','TXT_KEY_PR_PACKED_CUSTOMS',
 'TXT_KEY_PR_TRANSPORT_HELP','TXT_KEY_PR_TRANSPORT_HELP','TXT_KEY_PR_TRANSPORT_HELP',
 -1,-1,2,0,0,0,'DOMAIN_LAND','UNITAI_UNKNOWN','UNITCLASS_PR_PACKED_CUSTOMS',
 'CIVILIAN_ATTACK_PRIORITY_HIGH',-1,-1,1000,booster.UnitArtInfo,booster.MoveRate,
 i.IconAtlas,i.PortraitIndex,'PR_PACKED_FLAGS',1
FROM Improvements i, Units booster
WHERE i.Type='IMPROVEMENT_CUSTOMS_HOUSE' AND booster.Type='UNIT_SS_BOOSTER'
UNION ALL
SELECT 'UNIT_PR_PACKED_MANUFACTORY','UNITCLASS_PR_PACKED_MANUFACTORY','TXT_KEY_PR_PACKED_MANUFACTORY',
 'TXT_KEY_PR_TRANSPORT_HELP','TXT_KEY_PR_TRANSPORT_HELP','TXT_KEY_PR_TRANSPORT_HELP',
 -1,-1,2,0,0,0,'DOMAIN_LAND','UNITAI_UNKNOWN','UNITCLASS_PR_PACKED_MANUFACTORY',
 'CIVILIAN_ATTACK_PRIORITY_HIGH',-1,-1,1000,booster.UnitArtInfo,booster.MoveRate,
 i.IconAtlas,i.PortraitIndex,'PR_PACKED_FLAGS',2
FROM Improvements i, Units booster
WHERE i.Type='IMPROVEMENT_MANUFACTORY' AND booster.Type='UNIT_SS_BOOSTER';

-- Use the very same one-shot improvement build as the originating Great Person.
-- This preserves the engine's placement, feature, reward and unit-consumption logic.
INSERT INTO Unit_Builds (UnitType,BuildType)
SELECT 'UNIT_PR_PACKED_ACADEMY',Type FROM Builds
WHERE Type='BUILD_ACADEMY' AND ImprovementType='IMPROVEMENT_ACADEMY' AND Kill=1
UNION ALL
SELECT 'UNIT_PR_PACKED_CUSTOMS',Type FROM Builds
WHERE Type='BUILD_CUSTOMS_HOUSE' AND ImprovementType='IMPROVEMENT_CUSTOMS_HOUSE' AND Kill=1
UNION ALL
SELECT 'UNIT_PR_PACKED_MANUFACTORY',Type FROM Builds
WHERE Type='BUILD_MANUFACTORY' AND ImprovementType='IMPROVEMENT_MANUFACTORY' AND Kill=1;

INSERT INTO Unit_AITypes (UnitType, UnitAIType)
SELECT Type,'UNITAI_UNKNOWN' FROM Units
WHERE Type IN ('UNIT_PR_PACKED_ACADEMY','UNIT_PR_PACKED_CUSTOMS','UNIT_PR_PACKED_MANUFACTORY');

INSERT INTO IconTextureAtlases (Atlas,IconSize,Filename,IconsPerRow,IconsPerColumn)
VALUES ('PR_PACKED_FLAGS',32,'PRPackedFlags32.dds',4,1);

INSERT INTO Language_en_US (Tag,Text) VALUES
 ('TXT_KEY_PR_PACKED_ACADEMY','Packed Academy'),
 ('TXT_KEY_PR_PACKED_CUSTOMS','Packed Customs House'),
 ('TXT_KEY_PR_PACKED_MANUFACTORY','Packed Manufactory'),
 ('TXT_KEY_PR_TRANSPORT_HELP','A vulnerable civilian transport carrying a Great Person improvement. Use its construction action on a valid tile to unpack the improvement and recover a worker.'),
 ('TXT_KEY_PR_PACK','Pack improvement'),
 ('TXT_KEY_PR_SALVAGE','Salvage improvement'),
 ('TXT_KEY_PR_CANCEL','Cancel packing'),
 ('TXT_KEY_PR_PACK_TIP','Pack this improvement using the worker. The worker becomes the transport when work is complete.'),
 ('TXT_KEY_PR_SALVAGE_TIP','Dismantle this improvement for the listed one-time reward. The worker remains.'),
 ('TXT_KEY_PR_PROGRESS','Work completed: {1_Num} / {2_Num}'),
 ('TXT_KEY_PR_FAITH','Salvage for {1_Num} Faith'),
 ('TXT_KEY_PR_GOLD','Salvage for {1_Num} Gold');
