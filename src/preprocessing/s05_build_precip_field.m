function precip_weight = s05_build_precip_field(DEM)
% s05_build_precip_field  Build a dimensionless precipitation weight GRIDobj.
%
% Purpose:
%   If data/raw/precip_worldclim.tif is present, reprojects and resamples
%   modern annual precipitation to the DEM grid and normalises by the domain
%   mean to produce a dimensionless weight field. If the file is absent,
%   the function returns an empty array and reports the skip.
%
%   Time-variation (Miller 2014 hyperarid 4 Ma phase) is handled in Session 3
%   (U-field assembly) and is NOT implemented here.
%
% Inputs:
%   DEM  - GRIDobj at 500 m UTM resolution (from s01)
%
% Outputs:
%   precip_weight  - GRIDobj (dimensionless), or [] if input absent.
%                    Saved as data/processed/precip_weight.mat if built.
%
% Dependencies:
%   TopoToolbox 2 (GRIDobj, reproject2utm, resample, interp)
%
% Author: Guido Pastore
% Date:   2026-05-15

this_dir     = fileparts(mfilename('fullpath'));
project_root = fullfile(this_dir, '..', '..');
raw_dir      = fullfile(project_root, 'data', 'raw');
proc_dir     = fullfile(project_root, 'data', 'processed');
fig_dir      = fullfile(project_root, 'results', 'figures');

raw_precip_path = fullfile(raw_dir, 'precip_worldclim.tif');
precip_weight   = [];

if ~exist(raw_precip_path, 'file')
    fprintf('s05: data/raw/precip_worldclim.tif not found -- skipping.\n');
    fprintf('s05: Place the WorldClim v2 annual precipitation raster there to enable.\n');
    return;
end

% --- read and reproject ---
fprintf('s05: Reading precipitation raster...\n');
P_raw = GRIDobj(raw_precip_path);

fprintf('s05: Reprojecting to match DEM...\n');
P_utm = reproject2utm(P_raw, DEM.cellsize);

% --- resample to DEM grid ---
fprintf('s05: Resampling to DEM grid...\n');
P_res = resample(P_utm, DEM.cellsize, 'bilinear');

% Crop to DEM extent
[x_ax, y_ax] = getcoordinates(DEM);
P_cropped = crop(P_res, [min(x_ax(:)) max(x_ax(:))], [min(y_ax(:)) max(y_ax(:))]);

% If sizes still differ, interpolate onto DEM
if any(P_cropped.size ~= DEM.size)
    P_interp = interp(P_cropped, DEM);
else
    P_interp = P_cropped;
end

% --- normalise by domain mean ---
domain_mean = mean(P_interp.Z(:), 'omitnan');
if domain_mean == 0
    error('s05:ZeroMeanPrecip', 'Domain mean precipitation is zero; cannot normalise.');
end

precip_weight   = GRIDobj(DEM);
precip_weight.Z = P_interp.Z ./ domain_mean;

fprintf('s05: Precipitation weight range: min = %.3f, max = %.3f\n', ...
    min(precip_weight.Z(:)), max(precip_weight.Z(:)));

% --- save ---
if ~exist(proc_dir, 'dir'); mkdir(proc_dir); end
save(fullfile(proc_dir, 'precip_weight.mat'), 'precip_weight', '-v7.3');
fprintf('s05: Saved precip_weight.mat\n');

% --- figure ---
if ~exist(fig_dir, 'dir'); mkdir(fig_dir); end
[x_ax2, y_ax2] = getcoordinates(DEM);
fig = figure('Visible', 'off', 'Position', [100, 100, 800, 600]);
imagesc(x_ax2, y_ax2, precip_weight.Z); axis xy;
cb = colorbar; ylabel(cb, 'Precipitation weight (dimensionless)');
colormap(parula);
title('Annual precipitation weight (normalised by domain mean)');
xlabel('Easting (m)'); ylabel('Northing (m)');
out_fig = fullfile(fig_dir, 'fig_precip.png');
exportgraphics(fig, out_fig, 'Resolution', 150);
close(fig);
fprintf('s05: Figure saved to %s\n', out_fig);

end
