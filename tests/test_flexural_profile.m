% test_flexural_profile.m
% Purpose:  Unit tests for u01_flexural_profile.
%           Verifies peak amplitude and that the first zero-crossing falls
%           at the analytical position x0 = pi/2 * alpha.
%           For Te = 35 km: alpha ~130 km, x0 ~204 km, half-wavelength ~407 km.
% Inputs:   none
% Outputs:  results/figures/test_flexural_profile_output.png
% Dependencies: u01_flexural_profile
% Author:   Guido Pastore
% Date:     2026-05-14

% Add source to path so this script can be run from any working directory
script_dir   = fileparts(mfilename('fullpath'));
project_root = fileparts(script_dir);
addpath(fullfile(project_root, 'src', 'uplift'));

% --- Build a 1D distance array shaped as a 1-x-N row vector ---
distance_1d = (0 : 1e3 : 500e3);   % 0 to 500 km, 1 km steps

Te        = 35e3;   % m
amplitude = 1e-3;   % m/yr

uplift_1d = u01_flexural_profile(distance_1d, Te, amplitude, 'footwall_only');

% --- Assertion 1: peak uplift equals amplitude ---
tol_peak = amplitude .* 1e-10;
assert(abs(max(uplift_1d) - amplitude) < tol_peak, ...
    sprintf('FAIL peak uplift: expected %.6e, got %.6e', amplitude, max(uplift_1d)));
fprintf('PASS assertion 1: peak uplift = %.4e m/yr\n', max(uplift_1d));

% --- Assertion 2: first zero-crossing at x0 = pi/2 * alpha ---
% The analytical zero of amplitude*exp(-x/alpha)*cos(x/alpha) is at x = pi/2 * alpha.
% Recompute alpha with the same constants as u01 (E, nu, delta_rho, g).
D_ref     = 1e11 .* Te.^3 ./ (12 .* (1 - 0.25.^2));
alpha_ref = (4 .* D_ref ./ (550 .* 9.81)).^(1/4);
x0_km     = (pi/2) .* alpha_ref ./ 1e3;

uplift_raw = u01_flexural_profile(distance_1d, Te, amplitude, 'symmetric');
sign_changes = find(diff(sign(uplift_raw)) ~= 0);
first_zero_km = distance_1d(sign_changes(1)) ./ 1e3;   % convert m to km

tol_km = 1.0;   % grid spacing of distance_1d
assert(abs(first_zero_km - x0_km) <= tol_km, ...
    sprintf('FAIL first zero-crossing: %.1f km, expected %.1f km', first_zero_km, x0_km));
fprintf('PASS assertion 2: first zero-crossing at %.1f km (analytical %.1f km, alpha = %.1f km)\n', ...
    first_zero_km, x0_km, alpha_ref ./ 1e3);

% --- Plot ---
fig = figure('Visible', 'off');
plot(distance_1d ./ 1e3, uplift_1d .* 1e3, 'b-', 'LineWidth', 1.5);
hold on;
plot(distance_1d ./ 1e3, uplift_raw .* 1e3, 'r--', 'LineWidth', 1.0);
xline(first_zero_km, 'k:', 'LineWidth', 1.0);
xlabel('Distance from fault (km)');
ylabel('Uplift rate (mm/yr)');
title('Flexural footwall uplift profile (Te = 35 km)');
legend('footwall\_only', 'symmetric', 'first zero-crossing', 'Location', 'northeast');
grid on;
ylim([-0.5, 1.2]);

fig_dir = fullfile(project_root, 'results', 'figures');
if ~exist(fig_dir, 'dir'); mkdir(fig_dir); end
output_path = fullfile(fig_dir, 'test_flexural_profile_output.png');
exportgraphics(fig, output_path, 'Resolution', 150);
close(fig);
fprintf('Plot saved to: %s\n', output_path);

fprintf('All assertions passed.\n');
