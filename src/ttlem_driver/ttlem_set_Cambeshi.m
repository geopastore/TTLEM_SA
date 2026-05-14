function p = ttlem_set_Cambeshi(resultsdir)
% ttlem_set_Cambeshi  Build the TTLEM parameter struct for the Cambeshi hypothesis runs.
%
% Purpose:
%   Wrapper around TTLEM's ttlemset that populates all fields required for
%   the 4 Myr Chambeshi drainage-reorganisation simulation. Parameter values
%   follow the Hybrid Late uplift scenario of Stanley et al. 2021 (Table 2)
%   and hillslope defaults consistent with Campforts & Schwanghart 2016.
%
% Inputs:
%   resultsdir - char or string; path to the output directory for this run.
%                Created automatically if it does not exist.
%
% Outputs:
%   p - TTLEM parameter struct (as returned by ttlemset, then modified here).
%
% Dependencies:
%   ttlemset (TTLEM toolbox, Campforts/TopoToolbox branch)
%
% Citation:
%   Stanley et al. 2021 JGR Table 2, Hybrid Late scenario.
%   Campforts & Schwanghart 2016 Earth Surf. Dynam. 4, 129-145.
%
% Author: Guido Pastore
% Date:   2026-05-14

arguments
    resultsdir (1,:) char
end

% Validate / create output directory
if ~exist(resultsdir, 'dir')
    mkdir(resultsdir);
end

% Start from TTLEM defaults
p = ttlemset();

% --- Time control ---
p.TimeSpan   = 4e6;   % 4 Myr, yr
p.TimeStep   = 5000;  % 5 kyr, yr

% --- Stream-power law (Stanley et al. 2021 Table 2, Hybrid Late) ---
p.n          = 1.0;
p.m          = 0.4;
p.Kw         = 1.0;   % baseline; multiply by K_weight GRIDobj per cell

% --- Numerical schemes ---
p.riverInc   = 'TVD_FVM';
p.diffScheme = 'imp_lin_sc';

% --- Hillslope transport ---
p.D          = 1e-2;  % hillslope diffusivity, m^2/yr
p.Sc         = 0.7;   % critical slope, tan(35 deg)

% --- Drainage direction ---
p.DrainDir   = 'variable';
p.DiffToRiv  = false;

% --- Output / display frequency ---
p.saveeach   = 20;    % save every 20 steps = every 100 kyr
p.ploteach   = 5;     % plot every 5 steps  = every 25 kyr

% --- Boundary conditions ---
p.BC_Type    = 'Dirichlet_Matrix_Ini';
p.BC_nbGhost = 2;

% --- Structural settings ---
p.shortening  = false;  % extensional tectonic setting
p.steadyState = false;

% --- Sediment ---
p.rho_rs     = 1.0;   % rock-to-sediment density ratio, dimensionless

% --- Results ---
p.resultsdir  = resultsdir;
p.fileprefix  = 'H1_';

end
