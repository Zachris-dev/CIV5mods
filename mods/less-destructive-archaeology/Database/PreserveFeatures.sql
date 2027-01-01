-- Follow the Trading Post precedent: work through vegetation without clearing it.
-- Do not change work time, cost, prerequisites or unrelated builds.
UPDATE BuildFeatures
SET Remove = 0, Production = 0
WHERE BuildType = 'BUILD_ARCHAEOLOGY_DIG'
  AND FeatureType IN ('FEATURE_FOREST', 'FEATURE_JUNGLE', 'FEATURE_MARSH');
