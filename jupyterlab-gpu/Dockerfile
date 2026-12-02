# syntax=docker/dockerfile:1
# SPDX-License-Identifier: MIT

# Omicslab Studio: JupyterLab (GPU)
#
# Base: ubuntu:26.04
#   JupyterLab, Python, and R are installed through Pixi.
#
# CUDA: nvidia/cuda:12.4.1-cudnn-runtime-ubuntu22.04
#   CUDA 12.4.1 runtime, cuDNN 9.1, and NCCL 2.21 user-space libraries are
#   copied into the Ubuntu 26.04 image. The host NVIDIA driver (580 on the
#   Omicslab GPU hosts) is provided by the NVIDIA Container Toolkit at runtime;
#   no driver is installed in the image.
#
# Additions:
#   - Zsh + Oh My Zsh with the same plugin set as the other studios
#   - Pixi 0.83.0
#   - Pixi JupyterLab + Python 3.12 + ipykernel (python-pixi kernel)
#   - PyTorch 2.6.0 + torchvision 0.21.0 + torchaudio 2.6.0, CUDA 12.4 build
#   - Pixi R 4.5.3 + IRkernel (ir-pixi kernel)
#   - Jupyter authentication disabled; platform/proxy handles access control

ARG CUDA_IMAGE=nvidia/cuda:12.4.1-cudnn-runtime-ubuntu22.04@sha256:2fcc4280646484290cc50dce5e65f388dd04352b07cbe89a635703bd1f9aedb6
FROM ${CUDA_IMAGE} AS cuda

FROM ubuntu:26.04

ARG PIXI_VERSION=0.83.0
ARG PYTHON_VERSION=3.12
ARG R_VERSION=4.5.3
ARG TORCH_VERSION=2.6.0
ARG TORCHVISION_VERSION=0.21.0
ARG TORCHAUDIO_VERSION=2.6.0
ARG CUDA_VERSION=12.4.1
ARG STUDIO_VERSION=2026-12-02

LABEL org.opencontainers.image.title="Omicslab Studio: JupyterLab (GPU)" \
      org.opencontainers.image.version="${STUDIO_VERSION}-cu12.4" \
      org.opencontainers.image.source="https://github.com/vieomics/studio-collection" \
      org.opencontainers.image.base.name="ubuntu:26.04" \
      io.omicslab.studio="jupyterlab-gpu" \
      io.omicslab.gpu="nvidia" \
      io.omicslab.cuda.version="${CUDA_VERSION}" \
      io.omicslab.pixi.version="${PIXI_VERSION}" \
      io.omicslab.python.version="${PYTHON_VERSION}" \
      io.omicslab.r.version="${R_VERSION}" \
      io.omicslab.pytorch.version="${TORCH_VERSION}+cu124" \
      io.omicslab.licenses="See /usr/share/doc/studio-collection/THIRD_PARTY_NOTICES.md"

ENV DEBIAN_FRONTEND=noninteractive
ENV SHELL=/usr/bin/zsh
ENV PIXI_NO_TELEMETRY=1
ENV PATH="/opt/pixi/bin:/usr/local/nvidia/bin:/usr/local/cuda/bin:${PATH}"
ENV LD_LIBRARY_PATH="/usr/local/nvidia/lib:/usr/local/nvidia/lib64:/usr/local/cuda/lib64"
ENV CUDA_VERSION="${CUDA_VERSION}"
ENV CUDA_HOME=/usr/local/cuda
ENV NVIDIA_VISIBLE_DEVICES=all
ENV NVIDIA_DRIVER_CAPABILITIES=compute,utility
ENV JUPYTER_PATH=/usr/local/share/jupyter
ENV LANG=C.UTF-8

# CUDA user-space libraries from the pinned NVIDIA CUDA 12.4.1 image. Only the
# versioned cuDNN/NCCL files are copied, then the SONAME symlinks are recreated;
# copying the symlinks directly would duplicate the libraries in the layer.
# cuda-compat is intentionally not copied: the host driver is 580, so the
# native driver libraries are used.
COPY --from=cuda /usr/local/cuda-12.4 /usr/local/cuda-12.4
COPY --from=cuda /usr/lib/x86_64-linux-gnu/libcudnn*.so.9.1.0 /usr/lib/x86_64-linux-gnu/
COPY --from=cuda /usr/lib/x86_64-linux-gnu/libnccl.so.2.21.5 /usr/lib/x86_64-linux-gnu/
RUN set -eux; \
    ln -sfn /usr/local/cuda-12.4 /usr/local/cuda; \
    ln -sfn /usr/local/cuda-12.4 /usr/local/cuda-12; \
    cd /usr/lib/x86_64-linux-gnu; \
    for f in libcudnn*.so.9.1.0; do ln -sf "$f" "${f%.9.1.0}.9"; done; \
    ln -sf libnccl.so.2.21.5 libnccl.so.2; \
    printf '/usr/local/cuda-12.4/targets/x86_64-linux/lib\n' \
      > /etc/ld.so.conf.d/100-cuda-12-4.conf; \
    ldconfig

RUN set -eux; \
    apt-get update; \
    apt-get install -y --no-install-recommends \
      build-essential \
      ca-certificates \
      curl \
      git \
      libgl1 \
      libglib2.0-0 \
      locales \
      pkg-config \
      procps \
      tini \
      tzdata \
      util-linux \
      zsh \
      libzmq3-dev \
      uuid-dev \
      libssl-dev \
      libcurl4-openssl-dev \
      libxml2-dev; \
    rm -rf /var/lib/apt/lists/*; \
    groupadd -g 100 users 2>/dev/null || true; \
    if getent passwd 1000 >/dev/null; then \
      existing_user="$(getent passwd 1000 | cut -d: -f1)"; \
      userdel -r "$existing_user" 2>/dev/null || userdel "$existing_user"; \
    fi; \
    useradd -m -u 1000 -g users -s /usr/bin/zsh jovyan; \
    usermod -s /usr/bin/zsh root

# Pixi
RUN set -eux; \
    curl -fsSL https://pixi.sh/install.sh | \
      PIXI_HOME=/opt/pixi \
      PIXI_VERSION="${PIXI_VERSION}" \
      PIXI_NO_PATH_UPDATE=1 \
      PIXI_NO_TELEMETRY=1 \
      sh; \
    pixi --version; \
    rm -rf /tmp/pixi* /root/.cache/rattler /root/.cache/pixi /root/.pixi

# Pixi JupyterLab + Python kernel. Build the environment as jovyan so the
# multi-GB PyTorch tree is not copied up by a final chown.
RUN set -eux; \
    install -d -o jovyan -g users /opt/jupyter /opt/r-kernel /tmp/pixi-cache; \
    run_pixi() { \
      setpriv --reuid=1000 --regid=100 --init-groups \
        env HOME=/home/jovyan PATH="/opt/pixi/bin:${PATH}" \
          PIXI_CACHE_DIR=/tmp/pixi-cache PIXI_NO_TELEMETRY=1 "$@"; \
    }; \
    run_pixi pixi init /opt/jupyter --channel conda-forge; \
    run_pixi sh -c "cd /opt/jupyter && pixi add python=${PYTHON_VERSION} jupyterlab=4.6.4 ipykernel pip"; \
    run_pixi sh -c "cd /opt/jupyter && pixi run python -m pip install --no-cache-dir \
      --extra-index-url https://download.pytorch.org/whl/cu124 \
      torch==${TORCH_VERSION}+cu124 \
      torchvision==${TORCHVISION_VERSION}+cu124 \
      torchaudio==${TORCHAUDIO_VERSION}+cu124"; \
    run_pixi sh -c "cd /opt/jupyter && pixi run python -c 'import torch; assert torch.version.cuda == \"12.4\", torch.version.cuda; print(\"torch\", torch.__version__, \"cuda\", torch.version.cuda)'"; \
    /opt/jupyter/.pixi/envs/default/bin/python -m ipykernel install \
      --prefix=/usr/local \
      --name python-pixi \
      --display-name "Python ${PYTHON_VERSION} (Pixi, CUDA 12.4)"; \
    rm -rf /opt/jupyter/.pixi/envs/default/share/jupyter/kernels/python3; \
    rm -rf /opt/jupyter/.pixi/envs/default/lib/python*/site-packages/ipykernel/resources; \
    rm -rf /tmp/pixi-cache /home/jovyan/.cache/rattler /home/jovyan/.cache/pixi /home/jovyan/.pixi /root/.cache/rattler /root/.cache/pixi /root/.pixi /root/.cache/pip

# Pixi R kernel. The environment is owned by jovyan; the kernel spec is written
# to /usr/local/share/jupyter by the system Python from the Jupyter environment.
RUN set -eux; \
    run_pixi() { \
      setpriv --reuid=1000 --regid=100 --init-groups \
        env HOME=/home/jovyan PATH="/opt/pixi/bin:${PATH}" \
          PIXI_CACHE_DIR=/tmp/pixi-cache PIXI_NO_TELEMETRY=1 "$@"; \
    }; \
    run_pixi pixi init /opt/r-kernel --channel conda-forge; \
    run_pixi sh -c "cd /opt/r-kernel && pixi add r-base=${R_VERSION} r-irkernel"; \
    PATH="/opt/jupyter/.pixi/envs/default/bin:${PATH}" \
      /opt/r-kernel/.pixi/envs/default/bin/Rscript -e 'IRkernel::installspec(name = "ir-pixi", displayname = "R (Pixi)", user = FALSE)'; \
    rm -rf /tmp/pixi-cache /home/jovyan/.cache/rattler /home/jovyan/.cache/pixi /home/jovyan/.pixi /root/.cache/rattler /root/.cache/pixi /root/.pixi

# Zsh + Oh My Zsh, installed system-wide so a home volume does not hide it.
COPY --chmod=644 zsh/zshrc /etc/zsh/zshrc.omz
RUN set -eux; \
    git clone --depth=1 https://github.com/ohmyzsh/ohmyzsh.git /opt/oh-my-zsh; \
    git clone --depth=1 https://github.com/zsh-users/zsh-autosuggestions.git \
      /opt/oh-my-zsh/custom/plugins/zsh-autosuggestions; \
    git clone --depth=1 https://github.com/zsh-users/zsh-syntax-highlighting.git \
      /opt/oh-my-zsh/custom/plugins/zsh-syntax-highlighting; \
    rm -rf \
      /opt/oh-my-zsh/.git \
      /opt/oh-my-zsh/custom/plugins/zsh-autosuggestions/.git \
      /opt/oh-my-zsh/custom/plugins/zsh-syntax-highlighting/.git; \
    cat /etc/zsh/zshrc.omz >> /etc/zsh/zshrc; \
    rm -f /etc/zsh/zshrc.omz; \
    chown -R jovyan:users /home/jovyan

COPY --chmod=755 start-jupyter.sh /usr/local/bin/start-jupyter.sh

# License notices shipped with the image.
COPY LICENSE /usr/share/doc/studio-collection/LICENSE
COPY THIRD_PARTY_NOTICES.md /usr/share/doc/studio-collection/THIRD_PARTY_NOTICES.md
COPY LICENSES/ /usr/share/doc/studio-collection/LICENSES/
COPY --from=cuda /NGC-DL-CONTAINER-LICENSE /usr/share/doc/studio-collection/LICENSES/NVIDIA-Deep-Learning-Container-License.txt

WORKDIR /home/jovyan

HEALTHCHECK --interval=30s --timeout=5s --start-period=60s --retries=3 \
  CMD curl -fsS -o /dev/null http://127.0.0.1:8888/lab || exit 1

EXPOSE 8888

ENTRYPOINT ["/usr/bin/tini", "-g", "--", "/usr/local/bin/start-jupyter.sh"]
