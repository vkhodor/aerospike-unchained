ARG EDITION=unchained
ARG VERSION=8.1.2.1
ARG ASBENCH=false

FROM ubuntu:22.04 AS build_aerospike
ARG EDITION
ARG VERSION
ARG ASBENCH

WORKDIR /build

RUN set -ex; \
    echo "ASBENCH = ${ASBENCH}, VERSION = ${VERSION}, EDITION = ${EDITION}"; \
    apt-get update && apt-get install -y \
    build-essential \
    git \
    wget \
    autoconf \
    python3 \
    python3-pip \
    libssl-dev \
    zlib1g-dev \
    libz-dev \
    liblz4-dev \
    libzstd-dev \
    libyaml-dev \
    ruby \
    ruby-dev \
    curl \
    libcurl4-openssl-dev \
    devscripts \
    debhelper \
    fakeroot \
    cmake \
    pkg-config \
    ca-certificates \
    sudo && \
    rm -rf /var/lib/apt/lists/*; \
    git clone https://github.com/aerospike/aerospike-server.git && \
    cd /build/aerospike-server && \
    git fetch --all --tags && \
    git checkout ${VERSION} && \
    git submodule update --init --recursive && \
    make clean; \
    rm -rf ./pkg/distrev || true; \
    sed -i 's/#define[[:space:]]\+AS_NAMESPACE_SZ[[:space:]]\+.*/#define AS_NAMESPACE_SZ 32/' ./as/include/base/cfg.h; \
    sed -i 's/#define[[:space:]]\+AS_CLUSTER_SZ[[:space:]]\+.*/#define AS_CLUSTER_SZ 64/' ./as/include/fabric/hb.h; \
    sed -i 's/#define[[:space:]]\+AS_NODE_STORAGE_SZ[[:space:]]\+.*/#define AS_NODE_STORAGE_SZ 0/' ./as/include/storage/storage.h; \
    sed -i "s/^[[:space:]]*ifeq[[:space:]]*(\$(EDITION),community)/ifeq ($\(filter $\(EDITION\),community $EDITION),$\(EDITION\))/" ./pkg/deb/Makefile; \
    sed -i "s/EDITION[[:space:]]*=[[:space:]]*community/EDITION = $EDITION/" ./make_in/Makefile.vars; \
    cat ./as/include/base/cfg.h | grep "AS_NAMESPACE_SZ"; \
    cat ./as/include/fabric/hb.h | grep "AS_CLUSTER_SZ"; \
    cat ./as/include/storage/storage.h | grep "AS_NODE_STORAGE_SZ"; \
    cat ./pkg/deb/Makefile | grep "EDITION"; \
    cat ./make_in/Makefile.vars | grep "EDITION"; \
    sed -i -E 's|^[[:space:]]*#define[[:space:]]+ASC[[:space:]]*\([[:space:]]*2[[:space:]]*<<[[:space:]]*2[[:space:]]*\)[[:space:]]*$|#define ASC AS_CLUSTER_SZ|' ./as/src/fabric/hb.c; \
    cat ./as/src/fabric/hb.c | grep AS_CLUSTER_SZ; \
    DEB_BUILD_OPTIONS="parallel=$(nproc)"; \
    make deb && \
    mkdir -p /output && \
    find . -name "*.deb" -exec cp {} /output/ \; && \
    if [ "$ASBENCH" = "true" ]; then \
        gem install --no-document fpm && \
        cd /build; \
        git clone --recursive https://github.com/aerospike/aerospike-benchmark.git && \
        cd /build/aerospike-benchmark && \
        make deb && \
        find . -name "*.deb" -exec cp {} /output/ \; ; \
    fi; \
    ls -lh /output


FROM aerospike:ce-${VERSION} AS aerospike

COPY --from=build_aerospike /output/*.deb /
RUN set -e; \
    ls -l /; \
    dpkg -P $(dpkg -l | grep "aerospike-server" | awk '{print $2}') && \
    for pkg in /aerospike*; do \
      if echo "$pkg" | grep -q "bench"; then \
        apt-get update && apt-get install -y libuv1; \
      fi; \
      dpkg -i "$pkg"; \
    done

CMD ["bash", "-c", "ls -lh / && sleep infinity"]
