function uplift_profile = u01_flexural_profile(distance_grid, Te, amplitude, fault_side)
% u01_flexural_profile  Compute elastic flexural footwall uplift rate on a 2D grid.
%
% Purpose:
%   Returns a 2D field of steady-state footwall uplift rate (m/yr) based on
%   the thin-elastic-plate flexural model, parameterised following Daly et al.
%   2020 for the Luangwa, Mporokoso, and Mweru rift shoulders.
%
% Inputs:
%   distance_grid - 2D array, signed perpendicular distance from the fault
%                   trace (m). Positive on the footwall side, negative on the
%                   hanging-wall side.
%   Te            - effective elastic thickness (m). Default: 35e3 m.
%   amplitude     - peak footwall uplift rate at the fault (m/yr).
%                   Default: 1e-3 m/yr (1 mm/yr, per Daly 2020).
%   fault_side    - 'footwall_only' (default): negative values clipped to zero.
%                   'symmetric': full damped sinusoid retained (includes
%                   hanging-wall subsidence trough).
%
% Outputs:
%   uplift_profile - 2D array, same size as distance_grid, uplift rate (m/yr).
%
% Implementation notes:
%   Flexural rigidity D = E * Te^3 / (12 * (1 - nu^2))
%     with E = 1e11 Pa, nu = 0.25
%   Flexural parameter alpha = (4*D / (delta_rho * g))^(1/4)
%     with delta_rho = 550 kg/m^3, g = 9.81 m/s^2
%   For Te = 35 km this yields alpha ~130 km. Note alpha is NOT the
%   half-wavelength: the first zero-crossing is at pi/2*alpha (~204 km) and
%   the half-wavelength is pi*alpha (~407 km). See docs/assumptions_log.md.
%   Profile: u(x) = amplitude * exp(-x/alpha) .* cos(x/alpha),  x > 0
%
% Dependencies: none (pure MATLAB)
%
% Citation:
%   Daly et al. 2020 Geochem. Geophys. Geosyst. 21 e2019GC008916.
%
% Author: Guido Pastore
% Date:   2026-05-14

arguments
    distance_grid (:,:) double
    Te            (1,1) double = 35e3
    amplitude     (1,1) double = 1e-3
    fault_side    (1,1) string {mustBeMember(fault_side, ...
                      {'footwall_only','symmetric'})} = 'footwall_only'
end

% --- Physical constants ---
E         = 1e11;    % Young's modulus, Pa
nu        = 0.25;    % Poisson's ratio
delta_rho = 550;     % asthenosphere minus crust density contrast, kg/m^3
g         = 9.81;    % gravitational acceleration, m/s^2

% --- Flexural rigidity ---
D = E .* Te.^3 ./ (12 .* (1 - nu.^2));

% --- Flexural parameter ---
alpha = (4 .* D ./ (delta_rho .* g)).^(1/4);

% --- Damped sinusoid profile (valid for x >= 0) ---
x = distance_grid;
uplift_profile = amplitude .* exp(-x ./ alpha) .* cos(x ./ alpha);

% --- Apply footwall-only mask if requested ---
if strcmp(fault_side, 'footwall_only')
    uplift_profile(x < 0)               = 0;   % hanging-wall: no uplift
    uplift_profile(uplift_profile < 0)  = 0;   % beyond first zero-crossing
end

end
