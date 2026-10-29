# Modelling Assumptions and Simplifications

<!-- Each entry: description, justification, literature pointer, date added -->

## Naive back-stripping for initial DEM

The initial DEM (DEM_initial.mat, built by s04) is produced by subtracting reconstructed
uplift components from the modern topography. This assumes all Plio-Pleistocene uplift is
still topographically expressed today. The actual 4 Ma drainage geometry is unknown.
Treat as a sensitivity-test input, not a literal paleotopographic reconstruction.
Added: 2026-05-15.

## Karoo thickness treated as uniform within classified cells

Karoo rift fill is set to 5 km in all cells classified as Karoo in the geology shapefile.
Daly et al. 2020 reports up to 7 km in rift axes; 5 km is a conservative domain-wide
average. Lateral variability is not captured. Sensitivity analysis should vary this value.
Added: 2026-05-15.

## pc_metased treated as 3x more erodible than basement

The relative K-weight of 3.0 for Proterozoic metasediments is a starting estimate.
No direct calibration target exists for this lithology in the Cambeshi AOI. This value
should be perturbed in sensitivity analysis once denudation rate constraints are applied.
Added: 2026-05-15.

## Kalahari not represented as a stratigraphic surface

Kalahari and Quaternary cover are handled as K-weight values on surface cells only.
No separate stratigraphic interface is constructed because coverage in the AOI is minor
and the thickness (treated as 200 m) is small relative to the 500 m cell size and the
dominant Karoo/basement contrast.
Added: 2026-05-15.

## Fault traces simplified, no along-strike segmentation

Each fault entry in faults_daly2020.shp is treated as a single trace with a uniform
fw_azimuth. Real fault systems are segmented with variable strike and displacement.
This simplification is acceptable for the continental-scale flexural signal but will
miss local transfer-zone effects.
Added: 2026-05-15.

## Footwall side determined by fw_azimuth attribute

The footwall sign for each cell is determined by comparing the bearing from the nearest
fault cell to fw_azimuth, not by topographic inference. This is robust to smooth DEMs
where topographic asymmetry is ambiguous, but requires accurate azimuth values in the
shapefile attribute table.
Added: 2026-05-15.

## Flexural width vs. Daly 2020 (open question)

u01_flexural_profile uses Te = 35 km, giving alpha ~130 km and a footwall uplift that decays
to zero ~204 km from each fault. Earlier documentation equated alpha with Daly et al. 2020's
"~125 km half-wavelength", which is incorrect (half-wavelength = pi*alpha ~ 407 km). Te is kept
at 35 km pending a check of the paper; the footwall uplift removed in s04 is therefore broad.
Added: 2026-10-29.
