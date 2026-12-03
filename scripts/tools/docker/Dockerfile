# Climate toolchain for OPEN-PROM (OPEN-PROM -> MAGICC -> RIME) as one Docker image.
# Replaces the WSL installation (installClimateAssessmentToolWSL.sh, installRimeWSL.sh):
# only Docker is needed. Build once, from the OPEN-PROM root:
#
#   docker build -t openprom-climate -f scripts/tools/docker/Dockerfile scripts/tools
#
# Then set "climate_backend": "docker" in config.json -> paths (tutorial 16, section 1b).
#
# Contents:
#   /opt/climate-assessment  IIASA climate-assessment, Python 3.11 venv in .venv
#   /opt/rime                IIASA RIME at the pinned commit, Python 3.10 venv in .venv
# Not included (mounted at run time by runClimateModels.r):
#   /openprom   the OPEN-PROM checkout (scripts, run folders)
#   /rime-data  the RIME download cache (paths.rime_data_path)
#   /inputs     MAGICC7 binary, probabilistic parameter file, infiller database
#               (paths.magicc_path): MAGICC is licensed per user via magicc.org,
#               so it is never built into the image.

FROM debian:bookworm-slim

# climate-assessment has no pinned commit in the WSL script either; pass
# --build-arg CA_REF=<commit or tag> to pin it.
ARG CA_REF=main
ARG RIME_COMMIT=9f52c23b1fd837da6d657a2e49923aa8e0662776

ENV UV_PYTHON_INSTALL_DIR=/opt/python \
    UV_LINK_MODE=copy \
    UV_NO_CACHE=1 \
    PYTHONDONTWRITEBYTECODE=1 \
    MPLBACKEND=Agg \
    HOME=/tmp

# git: clones; build-essential: fallback for packages without wheels;
# libgfortran5 / libgomp1: runtime libraries of the MAGICC7 Linux binary.
RUN apt-get update \
 && apt-get install -y --no-install-recommends \
      git ca-certificates build-essential libgfortran5 libgomp1 \
 && rm -rf /var/lib/apt/lists/*

# uv installs both Python versions (3.10 for RIME, 3.11 for climate-assessment).
COPY --from=ghcr.io/astral-sh/uv:0.5.11 /uv /usr/local/bin/uv

# climate-assessment (MAGICC / CICERO-SCM workflow), as in installClimateAssessmentToolWSL.sh
RUN git clone https://github.com/iiasa/climate-assessment.git /opt/climate-assessment \
 && git -C /opt/climate-assessment checkout --quiet "$CA_REF" \
 && uv venv --python 3.11 /opt/climate-assessment/.venv \
 && uv pip install --python /opt/climate-assessment/.venv/bin/python \
      --editable /opt/climate-assessment "xarray<2023.12.0"

# RIME at the pinned commit with the pinned packages, as in installRimeWSL.sh
COPY rime-requirements.txt /tmp/rime-requirements.txt
RUN git clone https://github.com/iiasa/rime.git /opt/rime \
 && git -C /opt/rime checkout --quiet "$RIME_COMMIT" \
 && uv venv --python 3.10 /opt/rime/.venv \
 && uv pip install --python /opt/rime/.venv/bin/python -r /tmp/rime-requirements.txt \
 && uv pip install --python /opt/rime/.venv/bin/python --no-deps --editable /opt/rime \
 && uv pip check --python /opt/rime/.venv/bin/python \
 && /opt/rime/.venv/bin/python -W ignore -c \
      "import rime, pyam, regionmask, geopandas; from rime.core import RasterArray, GMTPathway; print('RIME environment OK')"

COPY docker/entrypoint.sh /usr/local/bin/openprom-climate-entrypoint
RUN sed -i 's/\r$//' /usr/local/bin/openprom-climate-entrypoint \
 && chmod +x /usr/local/bin/openprom-climate-entrypoint \
 && chmod -R a+rwX /opt/climate-assessment /opt/rime

WORKDIR /openprom
ENTRYPOINT ["/usr/local/bin/openprom-climate-entrypoint"]
CMD ["bash"]
