# Livestock drinking water

Cows, goats and chicken coops need fresh drinking water. Ponds remain fish and crop-water sources; they do not supply animal drinking water. Wells do not produce fish or irrigate crops.

Build a Drinking Well in Build farm → Livestock. The initial cost is 100 coins and 3 wood. New villages receive a free well beside their starter cow shed. Existing saved villages retain their progress and animals; add a well to resume any livestock waiting for water.

A confirmed well directly beside any tile of an animal farm's footprint supplies water automatically. Diagonal placement does not count. Distant wells require a dairy keeper who follows real walkable routes to fill a bucket and carry it to the animals. Filling and pouring each take 1.5 seconds; walking adds time based on distance. No reachable well or dairy keeper means production waits without losing progress.

One delivered bucket supplies one milk or egg batch. Direct adjacent supply does not need a courier. A water-drop marker and selection details show thirsty animals. Saved buckets and unfinished delivery stages persist; failed delivery saves retain the bucket for retry without crediting twice.

Implementation: BuildingData.drinking_water_source / needs_drinking_water configure sources and consumers; LivestockWater contains supply rules; WorkerWaterDelivery owns worker routing and persisted delivery stages. Water is a non-tradable farm supply, separate from crop/dairy/wood inventory.

Verified by livestock_water_integration.gd: unsupplied livestock, pond exclusion, adjacent supply, real distant delivery, consumption, completed and mid-trip reload, and save-failure rollback. Existing gameplay fixtures explicitly supply their farms with wells.
