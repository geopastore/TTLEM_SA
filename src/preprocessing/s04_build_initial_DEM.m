function DEM_initial = s04_build_initial_DEM(DEM_modern, fault_data)
% s04_build_initial_DEM  Reconstruct a naive 4 Ma initial DEM by back-stripping.
%
% Purpose:
%   Removes the estimated cumulative topographic expression of Plio-Pleistocene
%   uplift from the modern DEM to produce a starting surface for the TTLEM
%   simulation. This is NOT a paleotopographic reconstruction (see warning below).
%
% Inputs:
%   DEM_modern  - GRIDobj, 500 m modern UTM DEM (from s01)
%   fault_data  - struct of fault distance grids (from s03)
%
% Outputs:
%   DEM_initial - GRIDobj, reconstructed 4 Ma initial surface,
%                 saved as data/processed/DEM_initial.mat
%
% WARNING:
%   The initial DEM is a naive back-strip from the modern topography assuming
%   all reconstructed uplift is still topographically expressed today. It is
%   not a paleotopographic reconstruction. The actual 4 Ma drainage geometry
%   is unknown. This initial condition should be treated as a
%   sensitivity-test input, not a literal reconstruction.
%
% Dependencies:
%   u01_flexural_profile (src/uplift/)
%   TopoToolbox 2 (GRIDobj)
%   MATLAB Image Processing Toolbox (imgaussfilt)
%
% Citation:
%   Stanley et al. 2021 JGR (Hybrid Late residual background rate 0.05 mm/yr)
%   Daly et al. 2020 G-Cubed (footwall uplift amplitude 800 m, Te = 35 km)
%
% Author: Guido Pastore
% Date:   2026-05-15

this_dir     = fileparts(mfilename('fullpath'));
project_root = fullfile(this_dir, '..', '..');
proc_dir     = fullfile(project_root, 'data', 'processed');
fig_dir      = fullfile(project_root, 'results', 'figures');
uplift_dir   = fullfile(this_dir, '..', 'uplift');

% Ensure u01_flexural_profile is on path
if ~exist('u01_flexural_profile', 'file')
    addpath(uplift_dir);
end

% --- parameters ---
background_uplift_m = 200;      % residual CAP uplift: 0.05 mm/yr x 4 Myr, m
fw_amplitude_m      = 800;      % cumulative footwall uplift per Daly 2020, m
Te_m                = 35e3;     % elastic thickness, m
kafue_amplitude_m   = 200;      % Kafue Flexure warp amplitude, m
kafue_wavelength_m  = 300e3;    % Kafue Flexure half-wavelength, m
smooth_sigma_m      = 5000;     % Gaussian smoothing kernel, m
min_elev_m          = 200;      % minimum elevation floor, m

% --- initialise ---
fprintf('s04: Initialising from modern DEM...\n');
DEM_initial   = DEM_modern;
elev_Z        = double(DEM_modern.Z);

% --- step 1: subtract uniform background uplift ---
fprintf('s04: Subtracting %.0f m background uplift (Stanley 2021 Hybrid Late)...\n', ...
    background_uplift_m);
elev_Z = elev_Z - background_uplift_m;

% --- step 2: subtract flexural footwall uplift per fault ---
fault_names = fieldnames(fault_data);
for k = 1:numel(fault_names)
    fname = fault_names{k};
    fd    = fault_data.(fname);

    if strcmp(fname, matlab.lang.makeValidName('Kafue_Flexure'))
        continue;   % handled separately in step 3
    end
    if isnan(fd.fw_azimuth)
        fprintf('s04:   Skipping %s (symmetric, no footwall defined).\n', fname);
        continue;
    end

    fprintf('s04:   Subtracting flexural uplift for %s...\n', fname);
    % amplitude in metres (cumulative displacement, not rate)
    fw_profile = u01_flexural_profile(fd.signed_dist, Te_m, fw_amplitude_m, ...
        'footwall_only');
    elev_Z = elev_Z - fw_profile;
end

% --- step 3: Kafue_Flexure broad warp ---
kafue_fname = matlab.lang.makeValidName('Kafue_Flexure');
if isfield(fault_data, kafue_fname)
    fprintf('s04: Applying Kafue Flexure warp (%.0f m amplitude, %.0f km half-wave)...\n', ...
        kafue_amplitude_m, kafue_wavelength_m ./ 1e3);
    x_dist = fault_data.(kafue_fname).unsigned_dist;
    % half-cosine bell: amplitude at x=0, decays to 0 at kafue_wavelength_m
    kafue_profile = kafue_amplitude_m .* ...
        cos(pi .* x_dist ./ (2 .* kafue_wavelength_m));
    kafue_profile(x_dist > kafue_wavelength_m) = 0;
    kafue_profile(kafue_profile < 0) = 0;
    elev_Z = elev_Z - kafue_profile;
else
    fprintf('s04: No Kafue_Flexure in fault_data; skipping warp.\n');
end

% --- step 4: Gaussian smoothing (5 km) ---
sigma_pix = smooth_sigma_m ./ DEM_modern.cellsize;
fprintf('s04: Applying 5 km Gaussian smooth (sigma = %.1f px)...\n', sigma_pix);
elev_Z = imgaussfilt(elev_Z, sigma_pix);

% --- step 5: enforce elevation floor ---
n_clipped = sum(elev_Z(:) < min_elev_m);
if n_clipped > 0
    fprintf('s04: Clipping %d cells below %.0f m minimum.\n', n_clipped, min_elev_m);
    elev_Z(elev_Z < min_elev_m) = min_elev_m;
end

DEM_initial.Z = elev_Z;

% --- save ---
if ~exist(proc_dir, 'dir'); mkdir(proc_dir); end
save(fullfile(proc_dir, 'DEM_initial.mat'), 'DEM_initial', '-v7.3');
fprintf('s04: Saved DEM_initial.mat\n');

% --- figure ---
if ~exist(fig_dir, 'dir'); mkdir(fig_dir); end
total_uplift = DEM_modern.Z - DEM_initial.Z;

% NW-SE swath profile: find grid row nearest to a diagonal transect
[x_ax, y_ax] = getcoordinates(DEM_modern);
x_mid  = mean([min(x_ax(:)), max(x_ax(:))]);
y_mid  = mean([min(y_ax(:)), max(y_ax(:))]);
nswath = min(DEM_modern.size(1), DEM_modern.size(2));
swath_rows = round(linspace(1, DEM_modern.size(1), nswath));
swath_cols = round(linspace(1, DEM_modern.size(2), nswath));
swath_idx  = sub2ind(DEM_modern.size, swath_rows, swath_cols);
swath_dist = linspace(0, ...
    sqrt((max(x_ax(:))-min(x_ax(:))).^2 + (max(y_ax(:))-min(y_ax(:))).^2) ./ 1e3, ...
    nswath);

fig = figure('Visible', 'off', 'Position', [100, 100, 1400, 900]);

subplot(2,2,1);
imageschs(DEM_modern, [], 'colormap', landcolor, 'ticklabels', 'nice');
title('Modern DEM (hillshade)'); xlabel('Easting (m)'); ylabel('Northing (m)');

subplot(2,2,2);
imageschs(DEM_initial, [], 'colormap', landcolor, 'ticklabels', 'nice');
title('Initial DEM at 4 Ma (hillshade)'); xlabel('Easting (m)'); ylabel('Northing (m)');

subplot(2,2,3);
[x_ax2, y_ax2] = getcoordinates(DEM_modern);
imagesc(x_ax2, y_ax2, total_uplift); axis xy;
cb3 = colorbar; ylabel(cb3, 'Uplift (m)');
colormap(gca, hot);
title('Total reconstructed uplift (modern - initial)');
xlabel('Easting (m)'); ylabel('Northing (m)');

subplot(2,2,4);
plot(swath_dist, DEM_modern.Z(swath_idx), 'b-', 'LineWidth', 1.5);
hold on;
plot(swath_dist, DEM_initial.Z(swath_idx), 'r--', 'LineWidth', 1.5);
xlabel('Distance along NW-SE transect (km)');
ylabel('Elevation (m)');
legend('Modern', 'Initial 4 Ma', 'Location', 'best');
title('NW-SE swath profile');
grid on;

out_fig = fullfile(fig_dir, 'fig_initial_vs_modern.png');
exportgraphics(fig, out_fig, 'Resolution', 150);
close(fig);
fprintf('s04: Figure saved to %s\n', out_fig);

% --- append warning to assumptions_log ---
log_path = fullfile(project_root, 'docs', 'assumptions_log.md');
fid = fopen(log_path, 'a');
if fid ~= -1
    fprintf(fid, '\n## Initial DEM naive back-strip (added by s04)\n\n');
    fprintf(fid, ['The initial DEM is a naive back-strip from the modern topography ' ...
        'assuming all reconstructed uplift is still topographically expressed ' ...
        'today. It is not a paleotopographic reconstruction. The actual 4 Ma ' ...
        'drainage geometry is unknown. This initial condition should be treated ' ...
        'as a sensitivity-test input, not a literal reconstruction.\n']);
    fclose(fid);
    fprintf('s04: Warning appended to docs/assumptions_log.md\n');
end

% --- report ---
[peak_val, peak_idx] = max(total_uplift(:));
[peak_r, peak_c]     = ind2sub(DEM_modern.size, peak_idx);
[x_ax3, y_ax3] = getcoordinates(DEM_modern);
fprintf('\n--- s04 Report ---\n');
fprintf('Modern elev range:  min = %.0f m, max = %.0f m\n', ...
    min(DEM_modern.Z(:)), max(DEM_modern.Z(:)));
fprintf('Initial elev range: min = %.0f m, max = %.0f m\n', ...
    min(DEM_initial.Z(:)), max(DEM_initial.Z(:)));
fprintf('Mean total uplift:  %.0f m\n', mean(total_uplift(:)));
fprintf('Peak uplift:        %.0f m at (x=%.0f, y=%.0f) m\n', ...
    peak_val, x_ax3(peak_c), y_ax3(peak_r));
fprintf('Cells clipped to %.0f m floor: %d\n', min_elev_m, n_clipped);

end
