# CLAUDE.md

This file provides guidance to Claude Code (claude.ai/code) when working with code in this repository.

## Overview

Cartan-Sync (Briales & Gonzalez-Jimenez, RA-L 2017): a certifiably correct solver for SE(d)-synchronization (pose-graph optimization). It solves the rank-restricted SDP relaxation of PGO with the Riemannian staircase directly on the Cartan motion group (rotations and translations jointly, with a preconditioner), then checks global optimality a posteriori via the minimum eigenvalue of the certificate matrix `Q - Lambda(Y)`. The repo also contains SE-Sync (Rosen et al.), called "Stiefel-Sync" here, which marginalizes the translations first, for comparison. It is a fork of github.com/david-m-rosen/SE-Sync (May 2017 version).

- `C++/` - C++ implementation (CMake). Everything is vendored: `eigen/` (Eigen 3.3), `spectra/` (Lanczos eigen-solver, header-only), `ROPTLIB/` (Riemannian trust-region), `SE-Sync/` (library), `examples/main.cpp` (CLI `se-sync`).
- `MATLAB/` - MATLAB implementation (`main.m`, `setup.m`, `SE-Sync/` with a bundled Manopt). Needs MATLAB (not tested in Docker).
- `data/` - g2o benchmark datasets (2D: CSAIL, manhattan, city10000, intel, ais2klinik, kitti_*; 3D: sphere2500, torus3D, grid3D, smallGrid3D, parking-garage, cubicle, rim).
- The PDF of the paper is at the repo root; Table I (page 7) has the reference f*_ML, times and iterations (MATLAB timings).

## Architecture (C++)

- `SE-Sync/src/SESync.cpp` - entry point `SESync::SESync(measurements, AlgType, opts)`; for `AlgType::StiefelSync` it runs the original SE-Sync staircase, for `AlgType::CartanSync` it dispatches to `CartanSync.cpp`.
- `CartanSyncProblem`, `CartanSyncManifold`, `CartanSyncVariable` - the Cartan-Sync objective (SE(d) connection Laplacian), manifold (St(r,d)^n x R^{r x n}) and preconditioner for ROPTLIB's `RTRNewton`.
- `StiefelSyncProblem` - SE-Sync's marginalized problem (Cholesky/QR orthogonal projection).
- `SESync_utils.cpp` - `read_g2o_file` (EDGE_SE2, EDGE_SE3:QUAT, VERTEX_* skipped; any other token such as `FIX` is mishandled, see below), matrix constructors, chordal initialization, rounding.
- Options in `SESync.h` (`SESyncOpts`): r0=5, rmax=7, grad-norm tol 1e-2, rel-func-decrease 1e-5, `min_eig_num_tol` 1e-3 in `main.cpp`.

## Build / run (native)

```bash
mkdir build && cd build
cmake ../C++ -DCMAKE_BUILD_TYPE=Release   # needs libsuitesparse-dev, BLAS, LAPACK
make -j se-sync
./bin/se-sync ../data/parking-garage.g2o CartanSync    # or StiefelSync
```
(The README's `cd C++; cmake ..` sequence is inconsistent; build out of source as above.) CMake adds `-march=native`.

## Known issues

- `results.Fxhat` is computed as `tr(Y Q Y^T)` without the 0.5 factor used in the objective `f`, so the printed "Value of rounded pose estimate" is 2x the comparable value and the printed "Suboptimality bound" equals F(Y). The true gap is `Fxhat/2 - F(Y)`; `docker/summarize.py` reports that.
- `read_g2o_file` does not handle `FIX` lines (intel.g2o, ais2klinik.g2o): the assert is compiled out in Release, an uninitialized measurement is pushed and the program dies with SIGFPE. Strip `FIX` lines first (`grep -v '^FIX'`).

## Docker

Untracked replication files: `Dockerfile` (Ubuntu 16.04, apt SuiteSparse 4.4/BLAS/LAPACK, builds `se-sync`), `docker/run_demo.sh` (runs both algorithms on the 2D/3D/KITTI datasets, from FIX-stripped copies), `docker/summarize.py` (table of f*, corrected gap, lambda_min, staircase levels, outer (inner) iterations, time; `[demo] RESULT: PASS` if every run is certified).

```bash
docker build --progress=plain -t osrr/jesusbriales__cartan-sync:demo .
docker run --rm --name osrr_cartansync osrr/jesusbriales__cartan-sync:demo
docker run --rm -e DATASETS="intel kitti_00" -e ALGS=CartanSync osrr/jesusbriales__cartan-sync:demo
```

<!-- osrr-prebuilt-image -->
- Prebuilt image (instead of building): the fork's GitHub Actions workflow (`.github/workflows/osrr-docker.yml`)
  builds this Dockerfile on every push to `osrr-replication` and publishes it as a public package (linux/amd64):
  `docker pull ghcr.io/opensourceroboticsrepos/jesusbriales__cartan-sync:demo`
  `docker tag ghcr.io/opensourceroboticsrepos/jesusbriales__cartan-sync:demo osrr/jesusbriales__cartan-sync:demo`
  then use the same `docker run` command as above. The demo itself still runs locally (data/GPU as noted above).
