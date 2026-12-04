# Bioconda has no linux-aarch64 builds of these old tool versions, so force
# an amd64 image (runs under emulation on Apple Silicon).
FROM --platform=linux/amd64 continuumio/miniconda3

ARG ESPRESSO_VERSION=v1.6.0
ARG PARASAIL_VERSION=v2.6.2

# compilers for the Parasail Perl module (see below)
RUN apt-get update -q \
    && apt-get install -q -y --no-install-recommends \
        build-essential autoconf automake libtool git ca-certificates \
    && rm -rf /var/lib/apt/lists/*

WORKDIR /app
COPY requirements.yml /app/

RUN conda config --set channel_priority flexible && \
    conda env create -f /app/requirements.yml && \
    conda clean -afy

# Put the conda env on PATH instead of needing "conda activate"
ENV PATH="/opt/conda/envs/env/bin:$PATH"

WORKDIR /docker_data
RUN git clone --depth 1 --branch ${ESPRESSO_VERSION} https://github.com/Xinglab/espresso.git

# ESPRESSO_C (>= 1.5) realigns reads with Parasail's Smith-Waterman and dies without
# it unless run with --blast. Build it as src/Parasail/build does: libparasail, then
# the XS module, then copy Parasail.pm, Parasail.so and libparasail.so into src/.
# - libparasail is built with autotools, not cmake: the cmake configure hangs when
#   building under amd64 emulation on an arm Mac.
# - The conda perl's Config names conda's gcc and a --sysroot (in ccflags, cccdlflags
#   and lddlflags) that aren't installed, so build with the system gcc and the same
#   flags minus --sysroot.
# - glibc no longer ships xlocale.h; upstream's build script links locale.h in its place.
RUN set -eux; \
    cd /docker_data/espresso/src/Parasail; \
    git clone --depth 1 --branch ${PARASAIL_VERSION} https://github.com/jeffdaily/parasail.git; \
    cd parasail; \
    autoreconf -fi; ./configure --disable-static; make -j"$(nproc)" libparasail.la; \
    cd ..; \
    cp -L parasail/.libs/libparasail.so parasail/parasail.h ./; \
    [ -f /usr/include/xlocale.h ] || ln -s /usr/include/locale.h xlocale.h; \
    perl Makefile.PL CC=gcc LD=gcc CCCDLFLAGS=-fPIC LDDLFLAGS='-shared -O2' \
        CCFLAGS='-D_REENTRANT -D_GNU_SOURCE -fwrapv -fno-strict-aliasing -pipe -D_LARGEFILE_SOURCE -D_FILE_OFFSET_BITS=64'; \
    make; \
    cp libparasail.so ./blib/lib/; \
    make test; \
    cp ./blib/lib/Parasail.pm ./blib/arch/auto/Parasail/Parasail.so ./libparasail.so ../; \
    rm -rf parasail blib; \
    cd /docker_data/espresso/src && perl -e 'use lib "."; require Parasail; print "Parasail OK\n"'

ENV PATH="$PATH:/docker_data/espresso/src"
