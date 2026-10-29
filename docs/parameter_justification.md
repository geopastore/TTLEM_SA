# Parameter Justification

## Stream-power parameters

<!-- TODO: document n, m, Kw choices from Stanley et al. 2021 Table 2 Hybrid Late scenario -->

## Erodibility

Reference erodibility: Kf = 9.22e-5 m^0.2/yr (Stanley et al. 2021 Table 2, Hybrid Late scenario).
Spatial K-weight values are the product of the relative factor below and Kf.

| lith_class   | Layer       | Relative K | K_weight (m^0.2/yr) | Justification |
|--------------|-------------|------------|----------------------|---------------|
| basement     | basement    | 1.0        | 9.22e-5              | Stanley 2021 Hybrid Late basement reference |
| pc_basement  | basement    | 1.0        | 9.22e-5              | Treated as equivalent to basement (Pastore, pers. judgement) |
| pc_metased   | basement    | 3.0        | 2.77e-4              | Proterozoic metasediments more erodible; starting estimate for sensitivity analysis |
| karoo        | cover       | 30.0       | 2.77e-3              | Stanley 2021 soft-layer ratio |
| kalahari     | cover only  | 100.0      | 9.22e-3              | Unconsolidated cover; K-weight on surface cells only, no stratigraphic surface |
| quaternary   | cover only  | 200.0      | 1.84e-2              | Loose alluvium; K-weight on surface cells only, no stratigraphic surface |

The main TTLEM driver multiplies p.Kw = 1.0 by K_weight per cell, so the table values are the
effective erodibility seen by the stream-power law.

### Karoo thickness

- In classified Karoo cells: 5000 m depth to basement (base-of-Karoo).
  Conservative average for the Luangwa/Luano rift fill; Daly et al. 2020 reports up to 7 km
  in rift axes, but 5 km accommodates lateral variability.
- Top-of-Karoo set at 40 m below DEM in Karoo cells (thin Quaternary alluvium veneer).
- In Kalahari/Quaternary cells: 200 m depth to basement (thin sediment over basement).
- In hard-rock cells (basement, pc_basement, pc_metased): 20 m (basement essentially at surface).

## Uplift field

### Flexural footwall uplift

Elastic flexural model following Daly et al. 2020.
- Te = 35 km (effective elastic thickness). Source: Daly et al. 2020 Table 1.
- Flexural parameter alpha ~ 130 km (computed). The uplift profile exp(-x/alpha)cos(x/alpha)
  reaches zero at pi/2*alpha ~ 204 km from the fault; its half-wavelength is pi*alpha ~ 407 km.
  **To verify:** the ~125 km figure attributed to Daly et al. 2020 must be checked against the
  paper. If it is a zero-crossing distance or half-wavelength, Te = 35 km is too large for it
  (a 125 km zero-crossing implies alpha ~ 80 km, i.e. Te ~ 18 km with the constants in u01).
- Cumulative footwall uplift amplitude = 800 m. Source: Daly 2020 footwall relief on the
  Muchinga escarpment and equivalent rift shoulders.
- Faults included: Luangwa_W, Luangwa_E, Mporokoso, Mweru, Upemba, Luapula (all with defined
  fw_azimuth). Kafue_Flexure treated as symmetric broad warp.
- Kafue_Flexure: 200 m amplitude, 300 km half-wavelength half-cosine bell (broad regional warp).

### Background uplift

- Rate = 0.05 mm/yr residual. Source: Stanley et al. 2021 Hybrid Late scenario residual
  uplift rate after main block uplift completed before 4 Ma.
- Cumulative over 4 Myr = 200 m, subtracted uniformly in s04.

## Boundary conditions

<!-- TODO: justify Dirichlet_Matrix_Ini choice and ghost-cell count -->

## Time control

<!-- TODO: justify 5 kyr time-step against CFL and diffusion stability criteria -->
