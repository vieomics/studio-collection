#!/usr/bin/env bash
# SPDX-License-Identifier: MIT
#
# Check that an Ubuntu host is ready to run the GPU studios:
#   - NVIDIA driver 580 (CUDA 12.4 needs >= 550.54.14)
#   - Docker Engine and the NVIDIA Container Toolkit
#   - the nvidia Docker runtime
#   - a CUDA 12.4 container can see the GPU
#
# Usage:
#   ./scripts/check-gpu-host.sh
#   RUN_SMOKE_TEST=0 ./scripts/check-gpu-host.sh   # skip the container pull

set -u

run_smoke="${RUN_SMOKE_TEST:-1}"
fails=0
warns=0

ok()   { printf '  \033[32mOK\033[0m   %s\n' "$*"; }
warn() { printf '  \033[33mWARN\033[0m %s\n' "$*"; warns=$((warns + 1)); }
bad()  { printf '  \033[31mFAIL\033[0m %s\n' "$*"; fails=$((fails + 1)); }
section() { printf '\n%s\n' "$*"; }

section "Host"
if [[ -r /etc/os-release ]]; then
    # shellcheck disable=SC1091
    . /etc/os-release
    echo "  ${PRETTY_NAME:-unknown} ($(uname -m))"
    if [[ "${ID:-}" != "ubuntu" ]]; then
        warn "the GPU studios target Ubuntu hosts"
    fi
else
    warn "/etc/os-release not found; cannot identify the host OS"
fi

section "NVIDIA driver"
if ! command -v nvidia-smi >/dev/null 2>&1; then
    bad "nvidia-smi not found. Install NVIDIA driver 580 and reboot."
else
    if ! nvidia-smi >/dev/null 2>&1; then
        bad "nvidia-smi cannot communicate with the driver. Reboot or reinstall driver 580."
    else
        nvidia-smi --query-gpu=index,name,driver_version,memory.total \
            --format=csv,noheader | sed 's/^/  /'
        driver="$(nvidia-smi --query-gpu=driver_version --format=csv,noheader \
            | head -n 1 | tr -d '[:space:]')"
        major="${driver%%.*}"
        if [[ "$major" =~ ^[0-9]+$ ]]; then
            if (( major < 550 )); then
                bad "driver ${driver} is too old for CUDA 12.4 (need >= 550.54.14)"
            elif (( major < 580 )); then
                warn "driver ${driver} supports CUDA 12.4, but the platform target is 580"
            else
                ok "driver ${driver} supports CUDA 12.4 (platform target: 580)"
            fi
        else
            warn "could not parse the driver version: ${driver}"
        fi
    fi
fi

section "Docker"
if command -v docker >/dev/null 2>&1; then
    if docker info >/dev/null 2>&1; then
        ok "docker daemon is reachable"
    else
        bad "docker daemon is not reachable (check the service and permissions)"
    fi
else
    bad "docker not found"
fi

if command -v nvidia-ctk >/dev/null 2>&1; then
    ok "nvidia-container-toolkit found"
else
    bad "nvidia-container-toolkit (nvidia-ctk) not found"
fi

if docker info --format '{{json .Runtimes}}' 2>/dev/null | grep -q '"nvidia"'; then
    ok "Docker knows the nvidia runtime"
else
    warn "Docker does not list an nvidia runtime; run: sudo nvidia-ctk runtime configure --runtime=docker && sudo systemctl restart docker"
fi

section "GPU container smoke test"
if [[ "$run_smoke" == "1" ]]; then
    if docker run --rm --gpus all nvidia/cuda:12.4.1-base-ubuntu22.04 \
        nvidia-smi --query-gpu=name,driver_version --format=csv,noheader; then
        ok "a CUDA 12.4 container can see the GPU"
    else
        bad "a CUDA 12.4 container could not see the GPU; check nvidia-container-toolkit and the Docker runtime"
    fi
else
    warn "smoke test skipped (RUN_SMOKE_TEST=${run_smoke})"
fi

section "Summary"
if (( fails == 0 )); then
    printf '  GPU host is ready'
    (( warns > 0 )) && printf ' with %d warning(s)' "$warns"
    printf '.\n'
    exit 0
fi

printf '  %d check(s) failed, %d warning(s).\n' "$fails" "$warns"
exit 1
