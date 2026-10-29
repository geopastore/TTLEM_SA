# Raw inputs (not tracked in git)

Place these files here before running `src/preprocessing/run_preprocessing.m`.

| File | Used by | Required | Notes |
|------|---------|----------|-------|
| `dem_cambeshi_raw.tif` | s01 | yes | Geographic (EPSG:4326) DEM covering 8-14 S, 27-33 E plus ~25 km |
| `geology_zambia_drc.shp` (+ .shx/.dbf/.prj) | s02 | yes | Polygons with attribute `lith_class` in {basement, pc_basement, pc_metased, karoo, kalahari, quaternary} |
| `faults_daly2020.shp` (+ .shx/.dbf/.prj) | s03 | yes | Polylines in the UTM CRS of the DEM, attributes `fault_name`, `fw_azimuth` (deg CW from N; NaN = symmetric) |
| `precip_worldclim.tif` | s05 | no | WorldClim v2 annual precipitation; step is skipped if absent |
