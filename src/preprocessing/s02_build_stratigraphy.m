function [strat_KarooTop, strat_KarooBase, lith_grid] = s02_build_stratigraphy(DEM)
% s02_build_stratigraphy  Build two-layer stratigraphic surfaces and lith grid.
%
% Purpose:
%   Rasterises the geology shapefile onto the DEM grid, assigns integer
%   lithology codes, then constructs the top-of-Karoo and base-of-Karoo
%   (= top-of-basement) surfaces. Applies 3 km Gaussian smoothing to both
%   interfaces and saves outputs to data/processed/.
%
% Inputs:
%   DEM  - GRIDobj at 500 m UTM resolution (from s01)
%
% Outputs:
%   strat_KarooTop  - GRIDobj, top-of-Karoo surface elevation (m)
%   strat_KarooBase - GRIDobj, base-of-Karoo / top-of-basement elevation (m)
%   lith_grid       - GRIDobj (uint8), integer lithology classification
%
% Lithology codes:
%   1 = basement, 2 = pc_basement, 3 = pc_metased
%   4 = karoo,    5 = kalahari,    6 = quaternary
%   0 -> mapped to 1 (basement default for unclassified cells)
%
% Dependencies:
%   TopoToolbox 2 (GRIDobj, polygon2GRIDobj, imageschs)
%   MATLAB Image Processing Toolbox (imgaussfilt)
%
% Citation:
%   Daly et al. 2020 G-Cubed 21 e2019GC008916 (Karoo thickness in rifts).
%
% Author: Guido Pastore
% Date:   2026-05-15

this_dir     = fileparts(mfilename('fullpath'));
project_root = fullfile(this_dir, '..', '..');
raw_dir      = fullfile(project_root, 'data', 'raw');
proc_dir     = fullfile(project_root, 'data', 'processed');
fig_dir      = fullfile(project_root, 'results', 'figures');

% --- check inputs ---
shp_path = fullfile(raw_dir, 'geology_zambia_drc.shp');
if ~exist(shp_path, 'file')
    error('s02:MissingInput', ...
        'Missing geology shapefile: %s', shp_path);
end

% --- lithology encoding tables ---
lith_names  = {'basement','pc_basement','pc_metased','karoo','kalahari','quaternary'};
lith_codes  = uint8([1, 2, 3, 4, 5, 6]);

% Karoo thickness by lithology class (metres)
thick_karoo_base_by_class = containers.Map( ...
    lith_names, [20, 20, 20, 5000, 200, 200]);       % depth to basement
thick_karoo_top_by_class  = containers.Map( ...
    lith_names, [20, 20, 20, 40, 200, 200]);          % depth to top of Karoo

% --- read shapefile ---
fprintf('s02: Reading geology shapefile...\n');
S = shaperead(shp_path, 'UseGeoCoords', false);

% --- initialise lith_grid ---
lith_grid   = GRIDobj(DEM, 'uint8');
lith_grid.Z = zeros(DEM.size, 'uint8');

% Rasterise class by class (later classes overwrite earlier if polygons overlap)
for k = 1:numel(lith_names)
    cls = lith_names{k};
    if ~isfield(S, 'lith_class')
        error('s02:MissingAttribute', ...
            'Shapefile missing attribute ''lith_class''.');
    end
    idx = strcmp({S.lith_class}, cls);
    if ~any(idx)
        fprintf('s02: No polygons for class "%s"\n', cls);
        continue;
    end
    mask = polygon2GRIDobj(DEM, S(idx));
    lith_grid.Z(mask.Z > 0) = lith_codes(k);
end

% Unclassified cells -> basement (code 1)
lith_grid.Z(lith_grid.Z == 0) = 1;

% --- lith_lookup struct ---
lith_lookup = struct();
for k = 1:numel(lith_names)
    lith_lookup.(lith_names{k}) = lith_codes(k);
end
lith_lookup.code_to_name = lith_names;

% --- build base-of-Karoo (top-of-basement) ---
fprintf('s02: Building stratigraphic surfaces...\n');
strat_KarooBase   = GRIDobj(DEM);
strat_KarooBase.Z = DEM.Z;

for k = 1:numel(lith_names)
    depth = thick_karoo_base_by_class(lith_names{k});
    cell_mask = (lith_grid.Z == lith_codes(k));
    strat_KarooBase.Z(cell_mask) = DEM.Z(cell_mask) - depth;
end

% --- build top-of-Karoo ---
strat_KarooTop   = GRIDobj(DEM);
strat_KarooTop.Z = DEM.Z;

for k = 1:numel(lith_names)
    depth = thick_karoo_top_by_class(lith_names{k});
    cell_mask = (lith_grid.Z == lith_codes(k));
    strat_KarooTop.Z(cell_mask) = DEM.Z(cell_mask) - depth;
end

% For non-Karoo cells, set KarooTop == KarooBase (no Karoo present)
non_karoo = ~(lith_grid.Z == 4);   % code 4 = karoo
strat_KarooTop.Z(non_karoo) = strat_KarooBase.Z(non_karoo);

% --- Gaussian smoothing (3 km kernel) ---
sigma_m   = 3000;
sigma_pix = sigma_m ./ DEM.cellsize;
fprintf('s02: Applying 3 km Gaussian smooth (sigma = %.1f px)...\n', sigma_pix);
strat_KarooBase.Z = imgaussfilt(strat_KarooBase.Z, sigma_pix);
strat_KarooTop.Z  = imgaussfilt(strat_KarooTop.Z,  sigma_pix);

% --- sanity check: KarooTop >= KarooBase and both <= DEM.Z ---
n_top_lt_base = sum(strat_KarooTop.Z(:) < strat_KarooBase.Z(:));
n_top_gt_dem  = sum(strat_KarooTop.Z(:) > DEM.Z(:));
n_base_gt_dem = sum(strat_KarooBase.Z(:) > DEM.Z(:));

if n_top_lt_base > 0
    fprintf('s02: WARNING: %d cells where KarooTop < KarooBase -- clipping.\n', n_top_lt_base);
    strat_KarooTop.Z = max(strat_KarooTop.Z, strat_KarooBase.Z);
end
if n_top_gt_dem > 0
    fprintf('s02: WARNING: %d cells where KarooTop > DEM -- clipping.\n', n_top_gt_dem);
    strat_KarooTop.Z = min(strat_KarooTop.Z, DEM.Z);
end
if n_base_gt_dem > 0
    fprintf('s02: WARNING: %d cells where KarooBase > DEM -- clipping.\n', n_base_gt_dem);
    strat_KarooBase.Z = min(strat_KarooBase.Z, DEM.Z);
end
n_violations = n_top_lt_base + n_top_gt_dem + n_base_gt_dem;

% --- save ---
if ~exist(proc_dir, 'dir'); mkdir(proc_dir); end
save(fullfile(proc_dir, 'strat_KarooTop.mat'),  'strat_KarooTop',  '-v7.3');
save(fullfile(proc_dir, 'strat_KarooBase.mat'), 'strat_KarooBase', '-v7.3');
save(fullfile(proc_dir, 'lith_grid.mat'),        'lith_grid',       '-v7.3');
save(fullfile(proc_dir, 'lith_lookup.mat'),      'lith_lookup',     '-v7.3');
fprintf('s02: Saved strat_KarooTop, strat_KarooBase, lith_grid, lith_lookup.\n');

% --- figure ---
if ~exist(fig_dir, 'dir'); mkdir(fig_dir); end
karoo_mask  = double(lith_grid.Z == 4);
karoo_thick = (strat_KarooTop.Z - strat_KarooBase.Z) .* karoo_mask;
karoo_thick(karoo_mask == 0) = NaN;
depth_to_base = DEM.Z - strat_KarooBase.Z;

[x_ax, y_ax] = getcoordinates(DEM);

fig = figure('Visible', 'off', 'Position', [100 100 1400 500]);

subplot(1,3,1);
imagesc(x_ax, y_ax, double(lith_grid.Z));
axis xy; colormap(gca, lines(6)); colorbar;
clim([0.5, 6.5]);
title('Lithology'); xlabel('Easting (m)'); ylabel('Northing (m)');

subplot(1,3,2);
imagesc(x_ax, y_ax, karoo_thick);
axis xy; colormap(gca, parula); cb2 = colorbar;
ylabel(cb2, 'Thickness (m)');
title('Karoo thickness (Karoo cells only)');
xlabel('Easting (m)'); ylabel('Northing (m)');

subplot(1,3,3);
imagesc(x_ax, y_ax, depth_to_base);
axis xy; colormap(gca, hot); cb3 = colorbar;
ylabel(cb3, 'Depth to basement (m)');
title('Depth to basement (all cells)');
xlabel('Easting (m)'); ylabel('Northing (m)');

out_fig = fullfile(fig_dir, 'fig_stratigraphy.png');
exportgraphics(fig, out_fig, 'Resolution', 150);
close(fig);
fprintf('s02: Figure saved to %s\n', out_fig);

% --- report ---
fprintf('\n--- s02 Report ---\n');
fprintf('%-15s  %10s  %7s\n', 'Class', 'N cells', '% domain');
n_total = numel(lith_grid.Z);
for k = 1:numel(lith_names)
    n_cls = sum(lith_grid.Z(:) == lith_codes(k));
    fprintf('%-15s  %10d  %7.2f\n', lith_names{k}, n_cls, 100.*n_cls./n_total);
end
karoo_cells   = lith_grid.Z == 4;
karoo_thick_v = strat_KarooTop.Z(karoo_cells) - strat_KarooBase.Z(karoo_cells);
if any(karoo_cells(:))
    fprintf('Karoo thickness:  mean = %.0f m, max = %.0f m\n', ...
        mean(karoo_thick_v(:)), max(karoo_thick_v(:)));
end
fprintf('Constraint violations clipped: %d\n', n_violations);

end
