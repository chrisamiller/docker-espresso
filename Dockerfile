# Bioconda has no linux-aarch64 builds of these old tool versions, so force
# an amd64 image (runs under emulation on Apple Silicon).
FROM --platform=linux/amd64 continuumio/miniconda3

WORKDIR /app
COPY requirements.yml /app/

RUN conda config --set channel_priority flexible && \
    conda env create -f /app/requirements.yml && \
    conda clean -afy

# Put the conda env on PATH instead of needing "conda activate"
ENV PATH="/opt/conda/envs/env/bin:$PATH"

WORKDIR /docker_data
RUN git clone https://github.com/Xinglab/espresso.git
ENV PATH="$PATH:/docker_data/espresso/src"
