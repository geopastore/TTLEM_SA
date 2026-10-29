function [DEM_500m, DEM_modern_full] = s01_clip_resample_DEM()
% s01_clip_resample_DEM  Read, reproject, clip and resample the raw DEM.
%
% Purpose:
%   Converts the raw DEM (EPSG:4326) to a UTM GRIDobj at 500 m resolution
%   covering the Cambeshi AOI (8 S to 14 S, 27 E to 33 E) with a 25 km
%   buffer. Saves both the 500 m grid and the full-resolution clipped grid.
%
% Inputs:  none (reads data/raw/dem_cambeshi_raw.tif)
%
% Outputs:
%   DEM_500m          - GRIDobj, 500 m UTM grid, saved as data/processed/DEM_modern.mat
%   DEM_modern_full   - GRIDobj, native-resolution clipped UTM grid,
%                       saved as data/processed/DEM_modern_full.mat
%
% Dependencies:
%   TopoToolbox 2 (GRIDobj, reproject2utm, resample, crop, imageschs)
%   MATLAB Mapping Toolbox (projcrs, projfwd)
%
% Author: Guido Pastore
% Date:   2026-05-15

this_dir     = fileparts(mfilename('fullpath'));
project_root = fullfile(this_dir, '..', '..');
raw_dir      = fullfile(project_root, 'data', 'raw');
proc_dir     = fullfile(project_root, 'data', 'processed');
fig_dir      = fullfile(project_root, 'results', 'figures');

% --- check input file ---
raw_dem_path = fullfile(raw_dir, 'dem_cambeshi_raw.tif');
if ~exist(raw_dem_path, 'file')
    error('s01:MissingInput', ...
        'Missing raw DEM: %s\nPlace the file in data/raw/ and re-run.', raw_dem_path);
end

% --- read raw DEM (EPSG:4326) ---
fprintf('s01: Reading raw DEM...\n');
DEM_raw = GRIDobj(raw_dem_path);

% --- UTM zone selection (centroid longitude = 30 E) ---
aoi_lat_range = [-14, -8];
aoi_lon_range = [27,  33];
centroid_lon  = mean(aoi_lon_range);   % 30 deg E

% Zone string uses latitude band L (8-16 S); only the zone number and the
% southern hemisphere matter for the projection.
if centroid_lon >= 30
    epsg_code = 32736;
    utm_zone  = '36L';
    utm_label = 'UTM zone 36S (EPSG:32736)';
else
    epsg_code = 32735;
    utm_zone  = '35L';
    utm_label = 'UTM zone 35S (EPSG:32735)';
end
fprintf('s01: Selected %s based on centroid lon = %.1f deg E\n', utm_label, centroid_lon);

% --- reproject to UTM at native resolution ---
fprintf('s01: Reprojecting to UTM (bilinear)...\n');
native_res = DEM_raw.cellsize .* 111320;   % rough deg -> m conversion for initial res
native_res = max(30, round(native_res));   % clamp to at least 30 m
% Force the zone: reproject2utm otherwise picks it from the raw DEM centre,
% which can differ from the zone used for the AOI box below (AOI straddles 30 E).
DEM_utm = reproject2utm(DEM_raw, native_res, 'zone', utm_zone);

% --- define AOI bounding box in UTM with 25 km buffer ---
buf = 25e3;   % metres
try
    proj = projcrs(epsg_code);
    lat_corners = [aoi_lat_range(1), aoi_lat_range(1), ...
                   aoi_lat_range(2), aoi_lat_range(2)];
    lon_corners = [aoi_lon_range(1), aoi_lon_range(2), ...
                   aoi_lon_range(1), aoi_lon_range(2)];
    [x_corners, y_corners] = projfwd(proj, lat_corners, lon_corners);
    xmin_aoi = min(x_corners) - buf;
    xmax_aoi = max(x_corners) + buf;
    ymin_aoi = min(y_corners) - buf;
    ymax_aoi = max(y_corners) + buf;
    fprintf('s01: AOI UTM extent (with buffer): x [%.0f, %.0f], y [%.0f, %.0f]\n', ...
        xmin_aoi, xmax_aoi, ymin_aoi, ymax_aoi);
catch ME
    warning('s01:projfwdFail', ...
        'projfwd failed (%s). Using DEM full extent as fallback.', ME.message);
    [x_ax, y_ax] = getcoordinates(DEM_utm);
    xmin_aoi = min(x_ax(:)); xmax_aoi = max(x_ax(:));
    ymin_aoi = min(y_ax(:)); ymax_aoi = max(y_ax(:));
end

% --- crop to AOI ---
fprintf('s01: Cropping to AOI...\n');
DEM_modern_full = crop(DEM_utm, [xmin_aoi xmax_aoi], [ymin_aoi ymax_aoi]);

% --- resample to 500 m ---
fprintf('s01: Resampling to 500 m...\n');
DEM_500m = resample(DEM_modern_full, 500, 'bilinear');

% --- fill NaN cells by nearest-neighbour interpolation ---
n_nan_raw = sum(isnan(DEM_500m.Z(:)));
if n_nan_raw > 0
    fprintf('s01: %d NaN cells found; attempting nearest-neighbour fill...\n', n_nan_raw);
    [row_g, col_g] = ndgrid(1:DEM_500m.size(1), 1:DEM_500m.size(2));
    valid_mask = ~isnan(DEM_500m.Z);
    if any(valid_mask(:))
        F = scatteredInterpolant( ...
            double(col_g(valid_mask)), double(row_g(valid_mask)), ...
            double(DEM_500m.Z(valid_mask)), 'nearest', 'nearest');
        nan_mask = ~valid_mask;
        DEM_500m.Z(nan_mask) = F(double(col_g(nan_mask)), double(row_g(nan_mask)));
    end
end
n_nan_final = sum(isnan(DEM_500m.Z(:)));

% --- save ---
if ~exist(proc_dir, 'dir'); mkdir(proc_dir); end
DEM = DEM_500m;
save(fullfile(proc_dir, 'DEM_modern.mat'),      'DEM',            '-v7.3');
save(fullfile(proc_dir, 'DEM_modern_full.mat'), 'DEM_modern_full','-v7.3');
fprintf('s01: Saved DEM_modern.mat and DEM_modern_full.mat\n');

% --- figure ---
if ~exist(fig_dir, 'dir'); mkdir(fig_dir); end
fig = figure('Visible', 'off', 'Position', [100 100 900 700]);
imageschs(DEM_500m, [], 'colormap', landcolor, 'ticklabels', 'nice');
title('Modern DEM, 500 m -- Cambeshi AOI');
xlabel('Easting (m)'); ylabel('Northing (m)');
colorbar_h = colorbar;
ylabel(colorbar_h, 'Elevation (m)');
out_fig = fullfile(fig_dir, 'fig_DEM_check.png');
exportgraphics(fig, out_fig, 'Resolution', 150);
close(fig);
fprintf('s01: Figure saved to %s\n', out_fig);

% --- report ---
fprintf('\n--- s01 Report ---\n');
fprintf('UTM zone:   %s\n', utm_label);
fprintf('Grid size:  %d rows x %d cols\n', DEM_500m.size(1), DEM_500m.size(2));
fprintf('Cell size:  %.0f m (confirmed)\n', DEM_500m.cellsize);
fprintf('Elev range: min = %.0f m, max = %.0f m, mean = %.0f m\n', ...
    min(DEM_500m.Z(:)), max(DEM_500m.Z(:)), mean(DEM_500m.Z(:)));
fprintf('NaN cells:  %d (before fill) -> %d (after fill)\n', n_nan_raw, n_nan_final);

end
