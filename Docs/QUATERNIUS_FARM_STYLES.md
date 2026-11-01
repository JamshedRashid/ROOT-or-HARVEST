# Quaternius farm styles

2026.11.02.2. Both Solo Village and Friends Valley, Store > Building styles.

Red Farm Coop $750; Country Well $500; Tower Windmill $1000. Buy once and switch free; village-wide appearance. Previous original, rustic and Harvest styles and ownership keys are retained. Host validates variants and purchases; existing durable save, rollback, deduplication and state replication remain.

The pictured lattice tower is Windmill.fbx, not TowerWindmill.fbx (the latter is a stone mill). Its separate Windmill_Blades mesh rotates around its authored axis while the framework and tail remain static. This is a cosmetic style for the existing windmill, with unchanged recipes and balance. Model fit uses the original footprint and height. Coop birds and production, well water and automation remain intact.

Pack also contains Barn, BigBarn, OpenBarn, SmallBarn, Silo_House, Silo, WaterTower, a stone tower mill, and two fence designs; these additional buildings have not been added to the store.

Tests: quaternius_farm_styles_integration, Windows OpenGL, zero failures. Exact cost, free switches, selected models, independent rotor, saved ownership, old styles, remote selection, duplicate request and rollback checks. Existing Farmer watering and decoration checks retained. Preview thumbnails are actual native model renders. No Mac/phone hardware testing.

Changed files: building_styles.gd, building_style_shop.gd, building_style_visual.gd, valley_job_requests.gd, valley_network.gd, selected QuaterniusFarm assets, three thumbnail previews, new test and render tool. Archive contained no license document; provenance retained in model README.
