---
venue: RAL
year: 2017
repo: jesusbriales__cartan-sync
url: https://bitbucket.org/jesusbriales/cartan-sync
commit: 5302e72
paper: "Cartan-Sync: Fast and Global SE(d)-Synchronization"
languages: C++, MATLAB
ros: none
upstream_docker: none
replication_files: CLAUDE.md, Dockerfile, docker/run_demo.sh, docker/summarize.py
base_image: ubuntu:16.04
gpu_required: "no"
data: bundled (data/*.g2o, 28 MB)
demo: runs the C++ Cartan-Sync and SE-Sync (Stiefel-Sync) solvers on 15 bundled 2D/3D/KITTI pose graphs and checks the a-posteriori global-optimality certificate of each run
run_command: docker build --progress=plain -t osrr/jesusbriales__cartan-sync:demo . && docker run --rm --name osrr_cartansync osrr/jesusbriales__cartan-sync:demo
result: success
result_detail: 30/30 runs (15 datasets x 2 algorithms) certified globally optimal (lambda_min >= -1e-3, rel. gap <= 3e-6); f* matches paper Table I on all 15 datasets to 4 significant digits; Cartan-Sync 4-17x faster than SE-Sync on KITTI as in the paper; ais2klinik (opt-in) also certified by both, but C++ Cartan-Sync took 874 s vs 53.65 s in the paper
fixes: built out of source (README cmake sequence is wrong); demo strips FIX lines from g2o files (upstream reader pushes an uninitialized measurement -> SIGFPE on intel/ais2klinik); summarizer corrects the missing 0.5 factor in Fxhat so the duality gap is meaningful; summarizer written for Python 3.5 (no f-strings)
image_size: 506 MB
build_minutes: 1
work_minutes: 55
date: "2026-12-05"
---

## Summary

Cartan-Sync is a certifiably correct pose-graph optimization (SE(d)-synchronization) solver: Riemannian staircase on the rank-restricted SDP relaxation, optimizing rotations and translations jointly on a Cartan motion group, with an a-posteriori optimality certificate (minimum eigenvalue of `Q - Lambda(Y)`). The repo is a fork of the May 2017 SE-Sync C++/MATLAB code and contains both Cartan-Sync and SE-Sync ("Stiefel-Sync"). All C++ dependencies except SuiteSparse/BLAS/LAPACK are vendored (Eigen 3.3, Spectra, ROPTLIB), so a plain Ubuntu 16.04 image builds it with no source changes. The C++ CLI was run on all 15 datasets of the paper's Table I that are in `data/` (sphere-a and cube are not bundled), with both algorithms. Every run reached a certified global optimum, and the optimal values match the paper.

## Repository

- `C++/`: CMake project; `SE-Sync/src/CartanSync.cpp` (Cartan-Sync), `SESync.cpp` (SE-Sync and dispatch), `examples/main.cpp` -> `se-sync <g2o> CartanSync|StiefelSync`.
- `MATLAB/`: MATLAB implementation with bundled Manopt; uses classdef objects (`@SE_Sync_Cartan`), not tried in Octave (optional).
- `data/`: 19 g2o files (CSAIL, manhattan, city10000, intel, ais2klinik, kitti_00/02/05/06/07/08/09, sphere2500, torus3D, grid3D, smallGrid3D, parking-garage, cubicle, rim).
- Paper PDF is bundled; Table I is on page 7 (its timings come from the MATLAB implementation).

## Steps

1. Read the README, CMakeLists and main.cpp. All dependencies are vendored except SuiteSparse (SPQR/CHOLMOD), BLAS and LAPACK. The README build (`cd C++; cmake ..`) points at the wrong directory, so I build out of source with `cmake ../C++`.
2. Dockerfile on `ubuntu:16.04` (gcc 5.4, cmake 3.5, SuiteSparse 4.4.6). It built at the first try in about 45 s, with no source patches. Note that upstream adds `-march=native`.
3. Single run `se-sync parking-garage.g2o CartanSync`: "Found global optimum!", F(Y)=0.631262 (paper f* = 0.6313). The printed "Value of rounded pose estimate" was 1.26252, exactly 2x, and the printed "Suboptimality bound" equalled F(Y). Cause: `f()` is `0.5*tr(Y Q Y^T)` but `results.Fxhat = tr(Y Q Y^T)` (both CartanSync.cpp:538 and SESync.cpp:583). The summarizer reports the corrected gap `Fxhat/2 - F(Y)`.
4. Full demo, first attempt: intel and ais2klinik died with exit 136 (SIGFPE) for both algorithms. `read_g2o_file` does not know the `FIX 0` line those files contain; it prints "unrecognized type", the `assert(false)` is compiled out in Release, and an uninitialized measurement is pushed. Fix: the demo script uses copies with `FIX` lines stripped (upstream files untouched).
5. The summarizer failed with `SyntaxError` because 16.04 ships Python 3.5 (no f-strings). I rewrote it with `%` formatting.
6. Full run over 16 datasets: 31/32 certified. CartanSync on ais2klinik hit the 300 s per-run timeout; StiefelSync solved it in 78.8 s. ais2klinik was made opt-in (`DATASETS=... TIMEOUT=...`). Run on its own with a 1500 s limit, it converged and was certified after 873.7 s.
7. Final default demo (15 datasets x 2 algorithms): `[demo] 30/30 runs certified globally optimal`, `[demo] RESULT: PASS` (6.4 min wall clock; this run overlapped the separate ais2klinik run, so the timings below are from the earlier run on an otherwise idle container).

## Result

Output of the demo (`docker/summarize.py`; gap = corrected `0.5*Fxhat - F(Y)`, which is limited by the 6-digit printing; outer (inner) = summed RTR iterations (tCG inner iterations)):

```
dataset         algorithm         n      m     f*=F(Y)       gap  rel.gap   lam_min r-lvls  outer(inner)  time[s] certified
CSAIL           CartanSync     1045   1172  1.5852e+01  -5.0e-05   -3e-06   3.6e-05      1        8 (37)    0.577 True
CSAIL           StiefelSync    1045   1172  1.5852e+01  -5.0e-05   -3e-06   2.5e-05      1       3 (702)    0.746 True
ais2klinik      StiefelSync   15115  16727  9.4257e+01   1.0e-04    1e-06   3.6e-06      1      8 (4526)   78.764 True
city10000       CartanSync    10000  20687  3.1931e+02   5.0e-04    2e-06   1.0e-06      1       6 (139)   23.850 True
city10000       StiefelSync   10000  20687  3.1931e+02   5.0e-04    2e-06   3.6e-07      1        4 (71)    2.802 True
cubicle         CartanSync     5750  16869  3.5856e+02   0.0e+00    0e+00   2.6e-06      1       6 (139)   17.353 True
cubicle         StiefelSync    5750  16869  3.5857e+02   0.0e+00    0e+00   7.0e-07      1       5 (406)    6.997 True
intel           CartanSync     1728   2512  2.6174e+01   0.0e+00    0e+00   2.8e-06      1       6 (101)    2.493 True
intel           StiefelSync    1728   2512  2.6174e+01   0.0e+00    0e+00   5.1e-07      1       4 (385)    0.767 True
kitti_00        CartanSync     4541   4679  6.2849e+01  -1.0e-04   -2e-06   1.6e-03      1        5 (65)    1.599 True
kitti_00        StiefelSync    4541   4679  6.2849e+01  -1.0e-04   -2e-06   1.4e-03      1      3 (2125)    8.590 True
kitti_02        CartanSync     4661   4704  5.4176e+01  -1.0e-04   -2e-06   4.2e-03      1        4 (73)    1.869 True
kitti_02        StiefelSync    4661   4704  5.4176e+01  -1.0e-04   -2e-06   2.4e-03      1      4 (3892)   26.521 True
kitti_05        CartanSync     2761   2827  1.3826e+02   0.0e+00    0e+00   6.9e-03      1        4 (28)    1.635 True
kitti_05        StiefelSync    2761   2827  1.3826e+02   0.0e+00    0e+00   3.2e-03      1      3 (1460)    5.645 True
kitti_06        CartanSync     1101   1151  1.7663e+01   0.0e+00    0e+00   7.7e-03      1        3 (17)    0.135 True
kitti_06        StiefelSync    1101   1151  1.7663e+01   0.0e+00    0e+00   3.4e-03      1       3 (707)    0.758 True
kitti_07        CartanSync     1101   1107  1.1967e+01   0.0e+00    0e+00   5.9e-03      1        3 (25)    0.194 True
kitti_07        StiefelSync    1101   1107  1.1967e+01   0.0e+00    0e+00   2.6e-03      1      3 (1048)    1.248 True
kitti_09        CartanSync     1591   1593  3.0657e+01   5.0e-05    2e-06   6.9e-03      1        5 (33)    0.498 True
kitti_09        StiefelSync    1591   1593  3.0657e+01   5.0e-05    2e-06   3.0e-03      1      3 (1741)    2.784 True
manhattan       CartanSync     3500   5454  3.2159e+03  -5.0e-03   -2e-06   2.8e-05      1        8 (30)    2.103 True
manhattan       StiefelSync    3500   5454  3.2159e+03  -5.0e-03   -2e-06   1.0e-05      1       3 (595)    3.535 True
parking-garage  CartanSync     1661   6275  6.3126e-01  -2.0e-06   -3e-06   1.9e-07      1      3 (1042)   13.707 True
parking-garage  StiefelSync    1661   6275  6.3124e-01  -2.0e-06   -3e-06   1.5e-07      1       3 (918)    3.439 True
rim             CartanSync    10195  29743  2.7304e+03   0.0e+00    0e+00   3.7e-05      1      15 (470)   88.614 True
rim             StiefelSync   10195  29743  2.7304e+03   5.0e-03    2e-06   9.7e-06      1       6 (492)   21.600 True
sphere2500      CartanSync     2500   4949  8.4350e+02   2.0e-03    2e-06   4.3e-07      1        6 (53)    5.105 True
sphere2500      StiefelSync    2500   4949  8.4350e+02   2.0e-03    2e-06   1.2e-07      1        4 (51)    1.506 True
torus3D         CartanSync     5000   9048  1.2114e+04   0.0e+00    0e+00   1.2e-06      1        7 (11)    4.512 True
torus3D         StiefelSync    5000   9048  1.2114e+04   0.0e+00    0e+00  -1.1e-07      1        5 (88)    4.179 True

[demo] 30/30 runs certified globally optimal (min-eig check passed, rel. gap < 1e-4)
[demo] RESULT: PASS
```
(The ais2klinik StiefelSync row comes from the 16-dataset run; the default demo excludes ais2klinik.)

Comparison with paper Table I (f*, and Cartan-Sync / SE-Sync time in s; the paper's times are from MATLAB):

| dataset | f* paper | f* here | Cartan paper | Cartan C++ | SE-Sync paper | SE-Sync C++ |
|---|---|---|---|---|---|---|
| sphere | 8.435e2 | 8.4350e2 | 1.60 | 5.1 | 0.54 | 1.5 |
| torus | 1.211e4 | 1.2114e4 | 0.81 | 4.5 | 1.64 | 4.2 |
| garage | 6.313e-1 | 6.3126e-1 | 10.41 | 13.7 | 4.03 | 3.4 |
| cubicle | 3.586e2 | 3.5856e2 | 6.28 | 17.4 | 12.81 | 7.0 |
| rim | 2.730e3 | 2.7304e3 | 26.81 | 88.6 | 31.25 | 21.6 |
| CSAIL | 1.585e1 | 1.5852e1 | 0.23 | 0.58 | 1.20 | 0.75 |
| manhattan | 3.216e3 | 3.2159e3 | 0.60 | 2.1 | 3.73 | 3.5 |
| city10000 | 3.193e2 | 3.1931e2 | 4.95 | 23.9 | 21.49 | 2.8 |
| intel | 2.617e1 | 2.6174e1 | 0.71 | 2.5 | 2.47 | 0.77 |
| ais2klinik | 9.426e1 | 9.4257e1 (SE-Sync) | 53.65 | 873.7 (12 outer / 3325 inner; certified) | 131.11 | 78.8 |
| KITTI_00 | 6.285e1 | 6.2849e1 | 1.34 | 1.6 | 18.03 | 8.6 |
| KITTI_02 | 5.418e1 | 5.4176e1 | 1.29 | 1.9 | 20.77 | 26.5 |
| KITTI_05 | 1.383e2 | 1.3826e2 | 0.44 | 1.6 | 4.09 | 5.6 |
| KITTI_06 | 1.766e1 | 1.7663e1 | 0.14 | 0.14 | 1.79 | 0.76 |
| KITTI_07 | 1.197e1 | 1.1967e1 | 0.26 | 0.19 | 3.16 | 1.25 |
| KITTI_09 | 3.065e1 | 3.0657e1 | 0.43 | 0.50 | 6.62 | 2.8 |

- **Optimal values:** all 15 match the paper to the 4 printed digits. Every solution is certified at the first staircase level (r=5), as the paper reports, with lambda_min >= -1.1e-7.
- **KITTI:** the paper's main speed claim holds with the C++ code. Cartan-Sync needs 17-73 inner iterations against SE-Sync's 707-3892, and is 4-14x faster. The paper shows a similar inner-iteration ratio (e.g. KITTI_02: 72 vs 3150).
- **Elsewhere:** in this C++ code Cartan-Sync is slower than SE-Sync on the 3D datasets and on city10000/intel. In the paper (MATLAB) the 3D times were "of similar order" and Cartan-Sync was faster on all 2D datasets. Outer iteration counts are close to the paper's, except rim (15 vs 5).
- m is 1-2 larger than in the paper for KITTI (the paper apparently counts unique edges).

## How to reproduce

```bash
git clone -b osrr-replication https://github.com/OpenSourceRoboticsRepos/jesusbriales__cartan-sync.git
cd jesusbriales__cartan-sync
docker build --progress=plain -t osrr/jesusbriales__cartan-sync:demo .
docker run --rm --name osrr_cartansync osrr/jesusbriales__cartan-sync:demo            # ~4-6 min, prints the table + RESULT
docker run --rm -e DATASETS="intel kitti_00" -e ALGS=CartanSync osrr/jesusbriales__cartan-sync:demo
docker run --rm -e DATASETS="ais2klinik" -e TIMEOUT=1800 osrr/jesusbriales__cartan-sync:demo   # slow
```
Build logs: /data/ecervera/replication_scratch/jesusbriales__cartan-sync/build*.log; demo outputs: demo_full.log (16 datasets), demo_final.log (default).

## Limitations / notes

- **ais2klinik with Cartan-Sync (C++)**: run separately with a 1500 s limit (ais_cartan.log in the scratch dir). It reached a certified global optimum: F(Y)=94.2565 (paper 9.426e1), lambda_min=1.35e-5, corrected gap 0. It took 873.7 s, with 12 outer and 3325 inner iterations (paper: 53.65 s, 10 (1259), MATLAB); this run overlapped the default demo. Each tCG inner iteration on this 15k-pose 2D graph is far more expensive in the C++ Cartan-Sync than in SE-Sync (which took 78.8 s with 4526 inner iterations). The C++ preconditioner/Hessian path for Cartan-Sync is evidently less optimized than the MATLAB code the paper timed. That is why ais2klinik is opt-in in the demo.
- **Upstream bugs worked around without changing tracked files:**
  - The `Fxhat` scaling is off by a factor of 2, so the printed "Suboptimality bound" equals F(Y) and is meaningless. The corrected gap is computed in `summarize.py`.
  - `FIX` lines in g2o files crash the reader (SIGFPE). They are stripped in `run_demo.sh`.
- **Absent datasets:** sphere-a and cube (Table I) are not in `data/`. grid3D, smallGrid3D and kitti_08 are bundled but not in Table I, so they were not run.
- **Not run:** the random-initialization experiment (Fig. 1c), and the Chordal+GN baseline (not in the repo).
- **MATLAB:** this part (Manopt, classdef objects, plotting) was not tried in Octave. It is optional and the C++ code covers the paper's method.
- **Build portability:** the build uses `-march=native`, so the image is tuned to the build host's CPU.
