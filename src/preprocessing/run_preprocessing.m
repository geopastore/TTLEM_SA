% run_preprocessing.m
% Purpose:  Master runner that calls s01 through s05 in order, tracks
%           success/failure and wall-clock runtime, and prints a summary
%           table. Downstream tasks run even if upstream outputs are missing,
%           with a clear notification printed for each dependency gap.
% Inputs:   none (reads from data/raw/, writes to data/processed/ and results/figures/)
% Outputs:  none (side-effects: .mat files and .png figures)
% Dependencies:
%   s01_clip_resample_DEM, s02_build_stratigraphy, s03_digitise_faults,
%   s04_build_initial_DEM, s05_build_precip_field,
%   u01_flexural_profile (src/uplift/)
% Author: Guido Pastore
% Date:   2026-05-15

fprintf('=== TTLEM Cambeshi: Preprocessing Pipeline ===\n');
fprintf('Started: %s\n\n', datestr(now, 'yyyy-mm-dd HH:MM:SS'));

% --- add source directories to path ---
script_dir   = fileparts(mfilename('fullpath'));   % src/preprocessing/
src_dir      = fileparts(script_dir);              % src/
project_root = fileparts(src_dir);                 % project root

addpath(script_dir);
addpath(fullfile(src_dir, 'uplift'));
addpath(fullfile(src_dir, 'ttlem_driver'));
addpath(fullfile(src_dir, 'utils'));

proc_dir = fullfile(project_root, 'data', 'processed');
if ~exist(proc_dir, 'dir'); mkdir(proc_dir); end

% --- summary table initialisation ---
task_names  = {'s01 DEM clip/resample', 's02 Stratigraphy', ...
               's03 Fault distances',   's04 Initial DEM', ...
               's05 Precip field'};
n_tasks     = numel(task_names);
task_status = repmat("PENDING", n_tasks, 1);
task_times  = zeros(n_tasks, 1);
task_files  = repmat("", n_tasks, 1);

DEM_500m    = [];
fault_data  = [];

% =========================================================================
% Task 1: DEM clip, resample, reproject
% =========================================================================
fprintf('--- Task 1: DEM clip, resample, reproject ---\n');
t1 = tic;
try
    [DEM_500m, DEM_modern_full] = s01_clip_resample_DEM();  %#ok<ASGLU>
    task_status(1) = "OK";
    task_files(1)  = "DEM_modern.mat, DEM_modern_full.mat, fig_DEM_check.png";
catch ME
    task_status(1) = "FAIL";
    fprintf('s01 ERROR: %s\n', ME.message);
end
task_times(1) = toc(t1);

% =========================================================================
% Task 2: Stratigraphy
% =========================================================================
fprintf('\n--- Task 2: Stratigraphic surfaces ---\n');
t2 = tic;
if isempty(DEM_500m)
    fprintf('WARNING: DEM_500m missing (s01 failed); attempting to load from disk.\n');
    dem_path = fullfile(proc_dir, 'DEM_modern.mat');
    if exist(dem_path, 'file')
        tmp = load(dem_path, 'DEM'); DEM_500m = tmp.DEM;
    else
        fprintf('SKIP s02: DEM_modern.mat not found.\n');
        task_status(2) = "SKIP"; task_times(2) = toc(t2);
    end
end
if task_status(2) ~= "SKIP"
    try
        [strat_KarooTop, strat_KarooBase, lith_grid] = ...
            s02_build_stratigraphy(DEM_500m);  %#ok<ASGLU>
        task_status(2) = "OK";
        task_files(2)  = "strat_KarooTop.mat, strat_KarooBase.mat, lith_grid.mat, lith_lookup.mat, fig_stratigraphy.png";
    catch ME
        task_status(2) = "FAIL";
        fprintf('s02 ERROR: %s\n', ME.message);
    end
end
task_times(2) = toc(t2);

% =========================================================================
% Task 3: Fault rasterisation and distance grids
% =========================================================================
fprintf('\n--- Task 3: Fault distances ---\n');
t3 = tic;
if isempty(DEM_500m)
    dem_path = fullfile(proc_dir, 'DEM_modern.mat');
    if exist(dem_path, 'file')
        tmp = load(dem_path, 'DEM'); DEM_500m = tmp.DEM;
    else
        fprintf('SKIP s03: DEM_modern.mat not found.\n');
        task_status(3) = "SKIP";
    end
end
if task_status(3) ~= "SKIP"
    try
        fault_data = s03_digitise_faults(DEM_500m);
        task_status(3) = "OK";
        task_files(3)  = "fault_data.mat, fig_faults.png";
    catch ME
        task_status(3) = "FAIL";
        fprintf('s03 ERROR: %s\n', ME.message);
    end
end
task_times(3) = toc(t3);

% =========================================================================
% Task 4: Initial DEM
% =========================================================================
fprintf('\n--- Task 4: Initial DEM at 4 Ma ---\n');
t4 = tic;
% load any missing dependencies from disk
if isempty(DEM_500m)
    dem_path = fullfile(proc_dir, 'DEM_modern.mat');
    if exist(dem_path, 'file')
        tmp = load(dem_path, 'DEM'); DEM_500m = tmp.DEM;
    end
end
if isempty(fault_data)
    fd_path = fullfile(proc_dir, 'fault_data.mat');
    if exist(fd_path, 'file')
        tmp = load(fd_path, 'fault_data'); fault_data = tmp.fault_data;
        fprintf('s04: Loaded fault_data from disk.\n');
    else
        fprintf('SKIP s04: fault_data.mat not found (s03 must succeed first).\n');
        task_status(4) = "SKIP";
    end
end
if task_status(4) ~= "SKIP" && ~isempty(DEM_500m)
    try
        DEM_initial = s04_build_initial_DEM(DEM_500m, fault_data);  %#ok<NASGU>
        task_status(4) = "OK";
        task_files(4)  = "DEM_initial.mat, fig_initial_vs_modern.png";
    catch ME
        task_status(4) = "FAIL";
        fprintf('s04 ERROR: %s\n', ME.message);
    end
elseif isempty(DEM_500m)
    task_status(4) = "SKIP";
    fprintf('SKIP s04: DEM_modern.mat not found.\n');
end
task_times(4) = toc(t4);

% =========================================================================
% Task 5: Precipitation field (optional)
% =========================================================================
fprintf('\n--- Task 5: Precipitation field ---\n');
t5 = tic;
if isempty(DEM_500m)
    dem_path = fullfile(proc_dir, 'DEM_modern.mat');
    if exist(dem_path, 'file')
        tmp = load(dem_path, 'DEM'); DEM_500m = tmp.DEM;
    end
end
if ~isempty(DEM_500m)
    try
        precip_weight = s05_build_precip_field(DEM_500m);  %#ok<NASGU>
        if isempty(precip_weight)
            task_status(5) = "SKIP (no input)";
            task_files(5)  = "n/a";
        else
            task_status(5) = "OK";
            task_files(5)  = "precip_weight.mat, fig_precip.png";
        end
    catch ME
        task_status(5) = "FAIL";
        fprintf('s05 ERROR: %s\n', ME.message);
    end
else
    task_status(5) = "SKIP";
    fprintf('SKIP s05: DEM_modern.mat not found.\n');
end
task_times(5) = toc(t5);

% =========================================================================
% Summary table
% =========================================================================
fprintf('\n=== Preprocessing Summary ===\n');
fprintf('%-30s  %-20s  %8s  %s\n', 'Task', 'Status', 'Time(s)', 'Outputs');
fprintf('%s\n', repmat('-', 1, 100));
for k = 1:n_tasks
    fprintf('%-30s  %-20s  %8.1f  %s\n', ...
        task_names{k}, task_status(k), task_times(k), task_files(k));
end
fprintf('%s\n', repmat('-', 1, 100));
fprintf('Total wall time: %.1f s\n', sum(task_times));
fprintf('Completed: %s\n', datestr(now, 'yyyy-mm-dd HH:MM:SS'));

% =========================================================================
% Task 8 verification: flow routing on DEM_modern
% =========================================================================
if ~isempty(DEM_500m)
    fprintf('\n--- Task 8: Flow routing verification ---\n');
    try
        fig_dir = fullfile(project_root, 'results', 'figures');
        if ~exist(fig_dir, 'dir'); mkdir(fig_dir); end

        A_thresh = 1e8;   % m^2 drainage area threshold

        FD = FLOWobj(DEM_500m, 'preprocess', 'carve');
        A  = flowacc(FD) .* (DEM_500m.cellsize.^2);
        S  = STREAMobj(FD, A >= A_thresh);

        n_stream_cells = numel(S.ix);
        fprintf('Flow routing: %d stream cells (threshold A = %.2g m^2).\n', ...
            n_stream_cells, A_thresh);
        if n_stream_cells < 1000
            warning('run_preprocessing:FewStreamCells', ...
                'Only %d stream cells -- check DEM or threshold.', n_stream_cells);
        else
            fprintf('PASS: stream cell count >= 1000.\n');
        end

        fig = figure('Visible', 'off', 'Position', [100, 100, 900, 700]);
        imageschs(DEM_500m, [], 'colormap', landcolor, 'ticklabels', 'nice');
        hold on;
        plot(S, 'b', 'LineWidth', 0.5);
        title(sprintf('Modern drainage network (A threshold = %.2g m^2)', A_thresh));
        xlabel('Easting (m)'); ylabel('Northing (m)');
        out_fig = fullfile(fig_dir, 'fig_modern_drainage_test.png');
        exportgraphics(fig, out_fig, 'Resolution', 150);
        close(fig);
        fprintf('Drainage figure saved to %s\n', out_fig);
    catch ME
        fprintf('Flow routing ERROR: %s\n', ME.message);
    end
end
