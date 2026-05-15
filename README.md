# PLIODIS TTLEM Chambeshi

Landscape evolution model of the Chambeshi River drainage system, northern Zambia,
simulating drainage reorganisation over the last 4 Ma. Part of the PLIODIS ERC
project on Pliocene hominin dispersal corridors in southern Africa.

## Data sources

| Dataset | Source |
|---------|--------|
| DEM | Manually placed in `data/raw/` |
| Uplift scenarios | Stanley et al. 2021 (JGR), Hybrid Late scenario |
| Flexural footwall uplift | Daly et al. 2020 (G-Cubed), Te = 35 km |
| Denudation calibration | Dirks et al. 2016 (J Hum Evol), 3-10 m/Myr |

## Dependencies

- MATLAB R2023b or later
- [TopoToolbox 2](https://github.com/wschwanghart/topotoolbox) on the MATLAB path
- [TTLEM](https://github.com/BCampforts/topotoolbox/tree/TTLEM) on the MATLAB path

## Quickstart

1. Add TopoToolbox and TTLEM to the MATLAB path.
2. Run `setup_project.m` to create the directory tree (safe to re-run).
3. Place your DEM and fault-trace shapefiles in `data/raw/`.
4. Run `src/preprocessing/` scripts to produce the processed grids.
5. Inspect `tests/test_flexural_profile.m` to verify the uplift kernel.
6. Configure a hypothesis directory under `results/runs/` and call
   `ttlem_set_Cambeshi(resultsdir)` to build the parameter struct, then
   pass it to the TTLEM driver once it is ready.

## Key references

- Campforts, B. & Schwanghart, W. (2016). Keeping the edge: a numerical method
  that avoids knickpoint smearing when solving the stream power law. *Earth Surf.
  Dynam.*, 4, 129-145.
- Stanley, J.R. et al. (2021). Tectonic and climatic controls on river capture,
  *J. Geophys. Res. Earth Surf.*, 126, e2020JF005892.
- Daly, M.C. et al. (2020). Cratonic mantle roots and lower crustal delamination
  in southern Africa, *Geochem. Geophys. Geosyst.*, 21, e2019GC008916.
- Dirks, P.H.G.M. et al. (2016). Geological setting and age of Homo naledi,
  *J. Hum. Evol.*, 96, 1-40.
