#!/bin/bash
# Run Cartan-Sync and SE-Sync (Stiefel-Sync) on the bundled g2o datasets and summarize.
# ais2klinik is left out by default: StiefelSync needs ~80 s and CartanSync > 5 min here
# (add it with DATASETS="... ais2klinik" TIMEOUT=1800). grid3D/smallGrid3D are not in the paper table.
DATASETS=${DATASETS:-"sphere2500 torus3D parking-garage cubicle rim CSAIL manhattan city10000 intel kitti_00 kitti_02 kitti_05 kitti_06 kitti_07 kitti_09"}
ALGS=${ALGS:-"CartanSync StiefelSync"}
TIMEOUT=${TIMEOUT:-300}
OUT=/tmp/cartan_runs; mkdir -p $OUT /tmp/g2o
# Upstream read_g2o_file() does not recognize the "FIX <id>" lines in intel.g2o / ais2klinik.g2o:
# it falls into the "unrecognized type" branch (assert() compiled out in Release) and pushes an
# uninitialized measurement -> SIGFPE (exit 136). Use copies with FIX lines removed (gauge is fixed anyway).
for f in /opt/cartan-sync/data/*.g2o; do grep -v '^FIX' "$f" > /tmp/g2o/$(basename "$f"); done
for ds in $DATASETS; do
  for alg in $ALGS; do
    echo "[demo] running $alg on $ds ..."
    timeout $TIMEOUT se-sync /tmp/g2o/$ds.g2o $alg > $OUT/${ds}__${alg}.log 2>&1
    echo "[demo]   exit=$?  $(grep -E 'Total elapsed computation time' $OUT/${ds}__${alg}.log)"
  done
done
python3 /opt/cartan-sync/docker/summarize.py $OUT
