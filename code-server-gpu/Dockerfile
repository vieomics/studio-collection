# syntax=docker/dockerfile:1
# SPDX-License-Identifier: MIT

# Omicslab Studio: code-server (GPU)
#
# Base: codercom/code-server:4.143.1-noble
#   code-server 4.143.1 (VS Code 1.143.1), Ubuntu 24.04
#
# CUDA: nvidia/cuda:12.4.1-cudnn-runtime-ubuntu22.04
#   CUDA 12.4.1 runtime, cuDNN 9.1, and NCCL 2.21 user-space libraries are
#   copied into the Ubuntu 24.04 image. The host NVIDIA driver (580 on the
#   Omicslab GPU hosts) is provided by the NVIDIA Container Toolkit at runtime;
#   no driver is installed in the image.
#
# Additions:
#   - Pixi 0.83.0
#   - OpenCode CLI 2.2.0
#   - nf-core extension pack 0.8.0
#   - Zsh + Oh My Zsh with the same plugin set as the CPU studio
#   - Dark Modern first-boot theme
#   - CUDA 12.4.1 runtime, cuDNN 9.1, NCCL 2.21
#   - code-server authentication disabled by design (platform/proxy handles auth)
#
# The container runs as the unprivileged coder user (UID 1000), matching the
# upstream image. The coder user keeps passwordless sudo, so `sudo apt install`
# still works from the integrated terminal.

ARG CUDA_IMAGE=nvidia/cuda:12.4.1-cudnn-runtime-ubuntu22.04@sha256:2fcc4280646484290cc50dce5e65f388dd04352b07cbe89a635703bd1f9aedb6
FROM ${CUDA_IMAGE} AS cuda

FROM codercom/code-server:4.143.1-noble

ARG STUDIO_VERSION=4.143.1
ARG PIXI_VERSION=0.83.0
ARG OPENCODE_VERSION=2.2.0
ARG NFCORE_EXTENSIONPACK_VERSION=0.8.0
ARG CUDA_VERSION=12.4.1

LABEL org.opencontainers.image.title="Omicslab Studio: code-server (GPU)" \
      org.opencontainers.image.version="${STUDIO_VERSION}-cu12.4" \
      org.opencontainers.image.source="https://github.com/vieomics/studio-collection" \
      org.opencontainers.image.base.name="codercom/code-server:4.143.1-noble" \
      io.omicslab.studio="code-server-gpu" \
      io.omicslab.gpu="nvidia" \
      io.omicslab.cuda.version="${CUDA_VERSION}" \
      io.omicslab.nfcore-extensionpack.version="${NFCORE_EXTENSIONPACK_VERSION}" \
      io.omicslab.licenses="See /usr/share/doc/studio-collection/THIRD_PARTY_NOTICES.md"

USER root

ENV CUDA_VERSION="${CUDA_VERSION}"
ENV CUDA_HOME=/usr/local/cuda
ENV PATH="/opt/pixi/bin:/usr/local/nvidia/bin:/usr/local/cuda/bin:${PATH}"
ENV LD_LIBRARY_PATH="/usr/local/nvidia/lib:/usr/local/nvidia/lib64:/usr/local/cuda/lib64"
ENV NVIDIA_VISIBLE_DEVICES=all
ENV NVIDIA_DRIVER_CAPABILITIES=compute,utility
ENV HOME=/home/coder
ENV NFCORE_EXTENSIONPACK_VERSION="${NFCORE_EXTENSIONPACK_VERSION}"
ENV SHELL=/usr/bin/zsh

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
    mkdir -p /home/coder; \
    curl -fsSL https://pixi.sh/install.sh | \
      PIXI_HOME=/opt/pixi \
      PIXI_VERSION="${PIXI_VERSION}" \
      PIXI_NO_PATH_UPDATE=1 \
      PIXI_NO_TELEMETRY=1 \
      sh; \
    pixi --version; \
    rm -rf /tmp/pixi* /root/.cache/rattler /root/.cache/pixi /root/.pixi

RUN set -eux; \
    mkdir -p /opt/opencode; \
    export HOME=/opt/opencode SHELL=/bin/bash; \
    curl -fsSL https://opencode.ai/v2/install | \
      bash -s -- --version "${OPENCODE_VERSION}" --no-modify-path; \
    install -m 0755 /opt/opencode/.opencode/bin/opencode /usr/local/bin/opencode; \
    rm -rf /opt/opencode; \
    opencode --version

# Zsh + Oh My Zsh. Installed under /opt so a mounted /home/coder does not hide
# it. The config is appended to the system-wide /etc/zsh/zshrc.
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
    usermod -s /usr/bin/zsh root; \
    usermod -s /usr/bin/zsh coder

# nf-core extension pack and its bundled extensions (all from Open VSX).
# Baked into /home/coder for runs without a home volume; the entrypoint script
# installs it on first boot when a bind-mounted home hides these files.
RUN set -eux; \
    mkdir -p /home/coder/.local/share/code-server/extensions /tmp/code-server-home; \
    HOME=/tmp/code-server-home code-server \
      --extensions-dir /home/coder/.local/share/code-server/extensions \
      --install-extension "nf-core.nf-core-extensionpack@${NFCORE_EXTENSIONPACK_VERSION}" \
      --force; \
    HOME=/tmp/code-server-home code-server \
      --extensions-dir /home/coder/.local/share/code-server/extensions \
      --list-extensions --show-versions \
      | grep -q "nf-core.nf-core-extensionpack@"; \
    rm -rf /tmp/code-server-home

# Default theme and first-boot extension fallback. The upstream entrypoint runs
# executable files in /entrypoint.d.
COPY --chmod=755 entrypoint.d/ /entrypoint.d/

# Keep the image's license texts alongside the image.
COPY LICENSE /usr/share/doc/studio-collection/LICENSE
COPY THIRD_PARTY_NOTICES.md /usr/share/doc/studio-collection/THIRD_PARTY_NOTICES.md
COPY LICENSES/ /usr/share/doc/studio-collection/LICENSES/
COPY --from=cuda /NGC-DL-CONTAINER-LICENSE /usr/share/doc/studio-collection/LICENSES/NVIDIA-Deep-Learning-Container-License.txt

# Run as the unprivileged coder user (UID 1000), as the upstream image does.
# Passwordless sudo from the upstream image is kept for runtime installs.
RUN chown -R coder:coder /home/coder

USER coder
WORKDIR /home/coder

HEALTHCHECK --interval=30s --timeout=5s --start-period=60s --retries=3 \
  CMD curl -fsS http://127.0.0.1:8080/healthz >/dev/null || exit 1

# Authentication is handled by the platform/proxy. code-server serves the IDE
# directly, with no login page.
ENTRYPOINT ["/usr/bin/entrypoint.sh", "--bind-addr", "0.0.0.0:8080", "--auth", "none", "."]

EXPOSE 8080
