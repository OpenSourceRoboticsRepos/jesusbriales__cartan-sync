# Cartan-Sync (RA-L 2017) -- C++ implementation (Cartan-Sync + SE-Sync/"Stiefel-Sync")
#
# Build (from the repo root):
#   docker build --progress=plain -t osrr/jesusbriales__cartan-sync:demo .
# Run the default demo (both algorithms on the bundled g2o datasets, ~1-2 min):
#   docker run --rm --name osrr_cartansync osrr/jesusbriales__cartan-sync:demo
# Choose datasets / algorithms:
#   docker run --rm -e DATASETS="sphere2500 intel kitti_00" -e ALGS="CartanSync" \
#       --name osrr_cartansync osrr/jesusbriales__cartan-sync:demo
# Single run with full solver output:
#   docker run --rm osrr/jesusbriales__cartan-sync:demo /opt/cartan-sync/C++/bin/se-sync /opt/cartan-sync/data/garage.g2o CartanSync
#
# Note: upstream CMake uses -march=native, so the binary is tuned to the build host.
FROM ubuntu:16.04

ENV DEBIAN_FRONTEND=noninteractive
RUN apt-get update && apt-get install -y --no-install-recommends \
        build-essential cmake libsuitesparse-dev libblas-dev liblapack-dev \
        python3 \
    && rm -rf /var/lib/apt/lists/*

COPY C++ /opt/cartan-sync/C++
COPY data /opt/cartan-sync/data
# Upstream README builds in-source ("cd C++; cmake ..") which is inconsistent; build out-of-source.
RUN mkdir -p /opt/cartan-sync/build && cd /opt/cartan-sync/build \
    && cmake ../C++ -DCMAKE_BUILD_TYPE=Release \
    && make -j"$(nproc)" se-sync \
    && ls -l bin lib

ENV PATH=/opt/cartan-sync/build/bin:$PATH
COPY docker/run_demo.sh docker/summarize.py /opt/cartan-sync/docker/
WORKDIR /opt/cartan-sync
CMD ["bash", "/opt/cartan-sync/docker/run_demo.sh"]
