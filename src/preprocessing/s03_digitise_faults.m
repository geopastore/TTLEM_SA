function fault_data = s03_digitise_faults(DEM)
% s03_digitise_faults  Rasterise fault traces and compute signed distance grids.
%
% Purpose:
%   For each fault in faults_daly2020.shp, produces a logical mask on the
%   DEM grid, an unsigned Euclidean distance grid (m), and a signed distance
%   grid (positive on footwall side, negative on hanging-wall side) based on
%   the fw_azimuth attribute from Daly et al. 2020.
%
% Inputs:
%   DEM  - GRIDobj at 500 m UTM resolution (from s01)
%
% Outputs:
%   fault_data  - struct; one field per fault present in the shapefile.
%                 Each field is a struct with:
%                   .mask             - logical matrix (nrows x ncols)
%                   .unsigned_dist    - double matrix, distance in m
%                   .signed_dist      - double matrix, signed distance in m
%                   .fw_azimuth       - scalar, degrees CW from North (NaN if symmetric)
%                   .fault_length_km  - scalar
%
% Dependencies:
%   TopoToolbox 2 (line2GRIDobj)
%   MATLAB Image Processing Toolbox (bwdist)
%   MATLAB Mapping Toolbox (shaperead)
%
% Citation:
%   Daly et al. 2020 G-Cubed 21 e2019GC008916 (fault geometry, Te, azimuth).
%
% Author: Guido Pastore
% Date:   2026-05-15

this_dir     = fileparts(mfilename('fullpath'));
project_root = fullfile(this_dir, '..', '..');
raw_dir      = fullfile(project_root, 'data', 'raw');
proc_dir     = fullfile(project_root, 'data', 'processed');
fig_dir      = fullfile(project_root, 'results', 'figures');

% --- check input ---
shp_path = fullfile(raw_dir, 'faults_daly2020.shp');
if ~exist(shp_path, 'file')
    error('s03:MissingInput', ...
        'Missing fault shapefile: %s', shp_path);
end

% --- read shapefile ---
fprintf('s03: Reading fault shapefile...\n');
S = shaperead(shp_path, 'UseGeoCoords', false);

if ~isfield(S, 'fault_name') || ~isfield(S, 'fw_azimuth')
    error('s03:MissingAttribute', ...
        'Shapefile must have attributes ''fault_name'' and ''fw_azimuth''.');
end

% --- initialise output ---
fault_data = struct();
[nrows, ncols] = deal(DEM.size(1), DEM.size(2));
[row_grid, col_grid] = ndgrid(1:nrows, 1:ncols);

% --- process each fault feature ---
n_feats = numel(S);
fprintf('s03: Processing %d fault feature(s)...\n', n_feats);

for fi = 1:n_feats
    fname      = matlab.lang.makeValidName(S(fi).fault_name);
    fw_az      = S(fi).fw_azimuth;
    is_sym     = isnan(fw_az);
    fprintf('s03:   [%d/%d] %s  fw_azimuth = %s\n', fi, n_feats, fname, ...
        string_or_nan(fw_az));

    % --- rasterise fault line ---
    fault_rast  = line2GRIDobj(DEM, S(fi));
    fault_mask  = logical(fault_rast.Z);

    % --- distance transform ---
    [dist_pix, nearest_lin] = bwdist(fault_mask);
    dist_m = double(dist_pix) .* DEM.cellsize;

    % --- signed distance ---
    if is_sym
        signed_dist_m = dist_m;   % no footwall side defined
    else
        [nearest_row, nearest_col] = ind2sub([nrows, ncols], nearest_lin);

        dy_north = -(double(row_grid) - double(nearest_row));  % +N = -row
        dx_east  =   double(col_grid) - double(nearest_col);   % +E = +col

        cell_bearing = atan2d(dx_east, dy_north);   % degrees CW from North

        ang_diff = mod(cell_bearing - fw_az + 180, 360) - 180;  % in [-180, 180]

        sign_grid           = ones(nrows, ncols);
        sign_grid(abs(ang_diff) >= 90) = -1;
        sign_grid(fault_mask) = 1;   % fault-trace cells assigned to footwall

        signed_dist_m = sign_grid .* dist_m;
    end

    % --- fault length (sum of cell-to-cell steps along mask) ---
    fault_px_count  = sum(fault_mask(:));
    fault_length_km = fault_px_count .* DEM.cellsize ./ 1e3;

    % --- store ---
    fault_data.(fname).mask             = fault_mask;
    fault_data.(fname).unsigned_dist    = dist_m;
    fault_data.(fname).signed_dist      = signed_dist_m;
    fault_data.(fname).fw_azimuth       = fw_az;
    fault_data.(fname).fault_length_km  = fault_length_km;

    % --- per-fault report ---
    fprintf('      Length: %.1f km  |  Mask cells: %d\n', fault_length_km, fault_px_count);
    fprintf('      Signed dist range: [%.0f, %.0f] m\n', ...
        min(signed_dist_m(:)), max(signed_dist_m(:)));
    if is_sym
        fprintf('      Footwall side: symmetric (no azimuth)\n');
    else
        fprintf('      Footwall side: fw_azimuth = %.1f deg CW from N\n', fw_az);
    end
end

% --- save ---
if ~exist(proc_dir, 'dir'); mkdir(proc_dir); end
save(fullfile(proc_dir, 'fault_data.mat'), 'fault_data', '-v7.3');
fprintf('s03: Saved fault_data.mat\n');

% --- figure ---
if ~exist(fig_dir, 'dir'); mkdir(fig_dir); end
fault_names = fieldnames(fault_data);
n_faults    = numel(fault_names);

fig = figure('Visible', 'off', 'Position', [100, 100, 400.*n_faults, 400]);
for k = 1:n_faults
    fname = fault_names{k};
    fd    = fault_data.(fname);

    [x_ax, y_ax] = getcoordinates(DEM);

    subplot(1, n_faults, k);
    imagesc(x_ax, y_ax, fd.signed_dist ./ 1e3);   % km for readability
    axis xy; colormap(gca, diverging_cmap(256)); colorbar;
    hold on;
    % overlay fault trace
    [tr_r, tr_c] = find(fd.mask);
    tr_x = x_ax(tr_c);
    tr_y = y_ax(tr_r);
    plot(tr_x, tr_y, 'k.', 'MarkerSize', 2);

    % footwall arrow (if not symmetric)
    if ~isnan(fd.fw_azimuth)
        cx = mean(x_ax(:)); cy = mean(y_ax(:));
        arrow_len = 80e3;   % 80 km display arrow
        az_rad = deg2rad(fd.fw_azimuth);
        quiver(cx, cy, arrow_len.*sin(az_rad), arrow_len.*cos(az_rad), ...
            0, 'k', 'LineWidth', 2, 'MaxHeadSize', 0.5);
    end

    title(strrep(fname, '_', '\_'));
    xlabel('Easting (m)'); ylabel('Northing (m)');
    title(colorbar, 'Dist (km)');
end
sgtitle('Signed distance from fault traces (positive = footwall)');
out_fig = fullfile(fig_dir, 'fig_faults.png');
exportgraphics(fig, out_fig, 'Resolution', 150);
close(fig);
fprintf('s03: Figure saved to %s\n', out_fig);

end

% ---------------------------------------------------------------------------
function s = string_or_nan(v)
    if isnan(v)
        s = 'NaN (symmetric)';
    else
        s = sprintf('%.1f deg', v);
    end
end

% ---------------------------------------------------------------------------
function cmap = diverging_cmap(n)
    % Blue (negative, hanging wall) -> white -> red (positive, footwall).
    half = floor(n/2);
    t    = linspace(0, 1, half)';
    blue = [t, t, ones(half,1)];
    red  = [ones(n-half,1), flipud(linspace(0,1,n-half)'), flipud(linspace(0,1,n-half)')];
    cmap = [blue; red];
end
