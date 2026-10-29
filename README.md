# PLIODIS TTLEM Chambeshi

Landscape evolution model of the Chambeshi River drainage system, northern Zambia,
simulating drainage reorganisation over the last 4 Ma. Part of the PLIODIS ERC
project on Pliocene hominin dispersal corridors in southern Africa.

Note: file and function names use the spelling *Cambeshi* (e.g.
`ttlem_set_Cambeshi`); the river is the Chambeshi.

## Repository layout

```
data/raw/          inputs (untracked, see data/raw/README.md)
data/processed/    grids written by preprocessing (untracked)
data/validation/   observational constraints for model checks
src/preprocessing/ s01-s05 + run_preprocessing.m
src/uplift/        uplift kernels (u01_flexural_profile)
src/ttlem_driver/  TTLEM parameter set-up
src/postprocessing/, src/utils/, src/ttlem_internals/  (empty, reserved)
results/runs/      one sub-folder per hypothesis run (untracked)
results/figures/   exported figures (untracked)
docs/              assumptions, parameters, limitations
tests/             unit tests
```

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
3. Place the DEM, geology and fault shapefiles in `data/raw/` (file names and
   attributes listed in `data/raw/README.md`).
4. Run `src/preprocessing/run_preprocessing.m` to produce the processed grids
   in `data/processed/` and check figures in `results/figures/`.
5. Run `tests/test_flexural_profile.m` to verify the uplift kernel.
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
