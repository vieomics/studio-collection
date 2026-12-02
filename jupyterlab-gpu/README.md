# Studio: JupyterLab (GPU)

JupyterLab studio for the Omicslab platform with NVIDIA GPU support. It is the
GPU sibling of the [JupyterLab studio](../jupyterlab/): the same Pixi-managed
Python and R kernels, plus the CUDA 12.4.1 runtime, cuDNN 9.1, NCCL 2.21, and a
preinstalled CUDA 12.4 build of PyTorch.

## At a glance

| Item | Value |
| --- | --- |
| Base image | `ubuntu:26.04` |
| GPU runtime | CUDA `12.4.1`, cuDNN `9.1`, NCCL `2.21` (user space) |
| Host driver | NVIDIA `580` (minimum `550.54.14` for CUDA 12.4) |
| JupyterLab | `4.6.4` (Pixi) |
| Python | `3.12` (Pixi) |
| PyTorch | `2.6.0+cu124` (`torchvision 0.21.0`, `torchaudio 2.6.0`) |
| R | `4.5.3` (Pixi) |
| User | `jovyan` (UID/GID `1000:100`) |
| Web UI | `http://<host>:8889/lab` (no login page) |
| Authentication | Disabled by design; platform/proxy handles access control |
| Persistent path | `/home/jovyan` |
| Kernel specs | `/usr/local/share/jupyter` |

## What is in the image

- Ubuntu 26.04
- CUDA 12.4.1 runtime libraries at `/usr/local/cuda-12.4` (also linked as
  `/usr/local/cuda`), cuDNN 9.1, and NCCL 2.21
- JupyterLab 4.6.4 and the Python 3.12 kernel, installed with Pixi at
  `/opt/jupyter`
- PyTorch 2.6.0+cu124, torchvision 0.21.0+cu124, and torchaudio 2.6.0+cu124 in
  the Python kernel environment
- Pixi R 4.5.3 with IRkernel at `/opt/r-kernel`
- Zsh + Oh My Zsh with the same plugin set as the other studios
- `git`, `curl`, build tools, and common compilation libraries from Ubuntu
- License notices at `/usr/share/doc/studio-collection/`

The CUDA libraries are copied from
`nvidia/cuda:12.4.1-cudnn-runtime-ubuntu22.04` into the Ubuntu 26.04 image. Only
user-space libraries are included. The NVIDIA kernel driver is not installed in
the image; the host driver is injected by the NVIDIA Container Toolkit when the
container starts.

PyTorch's CUDA 12.4 wheels also ship their own CUDA libraries. The system CUDA
12.4.1 libraries in the image are used by other CUDA programs, R packages, and
custom extensions.

## Kernels

| Kernel | Environment |
| --- | --- |
| `python-pixi` | `/opt/jupyter` (Python 3.12, PyTorch 2.6.0+cu124) |
| `ir-pixi` | `/opt/r-kernel` (R 4.5.3) |

New notebooks default to `python-pixi`. Select `ir-pixi` from the JupyterLab
launcher when you want the R environment. JupyterLab/ipykernel also exposes a
`python3` alias that points to the same Pixi Python environment.

## GPU host requirements

The host must be Ubuntu with NVIDIA driver 580 and the NVIDIA Container Toolkit
configured for Docker. See [GPU studios](../README.md#gpu-studios) in the root
README for setup and a host check script.

Confirm that the host exposes the GPU and driver to a container:

```bash
docker run --rm --gpus all nvidia/cuda:12.4.1-base-ubuntu22.04 \
  nvidia-smi --query-gpu=name,driver_version --format=csv
```

`nvidia-smi` inside this image reports the host driver. The "CUDA Version" line
is the maximum CUDA API supported by the driver (13.0 for driver 580), not the
version in the container. The container runs CUDA 12.4.1.

## Verify the GPU in JupyterLab

Open a notebook with the `python-pixi` kernel and run:

```python
import torch

print(torch.__version__)          # 2.6.0+cu124
print(torch.version.cuda)         # 12.4
print(torch.cuda.is_available())  # True on a host with a visible GPU
print(torch.cuda.get_device_name(0))
```

From a terminal inside the container:

```bash
docker exec studio-jupyterlab-gpu nvidia-smi
docker exec studio-jupyterlab-gpu /opt/jupyter/.pixi/envs/default/bin/python \
  -c 'import torch; print(torch.cuda.is_available(), torch.cuda.get_device_name(0))'
```

## Run

```bash
cd jupyterlab-gpu
cp .env.example .env
docker compose up --build -d
```

Open <http://localhost:8889/lab>. There is no token/password prompt. Compose
requests all NVIDIA GPUs; set `NVIDIA_VISIBLE_DEVICES=0` (or `0,1`) in `.env` to
expose only some of them.

Or with the Makefile:

```bash
make -C jupyterlab-gpu start GPU=1
make -C jupyterlab-gpu test GPU=1
make -C jupyterlab-gpu stop
```

`GPU=1` adds `--gpus all` and makes `make test` require a driver 580 (or newer),
a working `nvidia-smi`, and `torch.cuda.is_available() == True`. Without `GPU=1`
the image starts and the test suite checks only the CPU-side image, the CUDA
user-space libraries, and the CUDA 12.4 PyTorch build, which is what CI does.

Makefile defaults:

- `VERSION := 2026-12-02-cu12.4`
- `IMAGE_NAME ?= nttg8100/omicslab-jupyterlab-gpu`
- `PORT ?= 8889`
- `SHM_SIZE ?= 2g`

## Run beside the CPU studio

The GPU studio uses port `8889` and the container name `studio-jupyterlab-gpu`,
so it can run at the same time as the CPU studio:

| Studio | Port | Container |
| --- | --- | --- |
| `jupyterlab` (CPU) | `8888` | `studio-jupyterlab` |
| `jupyterlab-gpu` | `8889` | `studio-jupyterlab-gpu` |

## Install packages

### Python

The Python kernel and JupyterLab share the `/opt/jupyter` Pixi environment. To
add CUDA-enabled packages, prefer the PyTorch CUDA 12.4 index or conda-forge:

```bash
cd /opt/jupyter
pixi run pip install --extra-index-url https://download.pytorch.org/whl/cu124 \
  <package>
```

or, for packages available on conda-forge:

```bash
pixi add <package>
```

Restart the kernel after adding packages. Changes to `/opt/jupyter` are lost when
the container is recreated unless you rebuild the image. For durable packages,
add them to the Dockerfile.

### R

```bash
cd /opt/r-kernel
pixi add r-<package>
```

If a package is not available from conda-forge for R 4.5.3, install it with R
from the `ir-pixi` kernel:

```r
install.packages("<package>")
```

## Security notes

- **No built-in authentication.** Anyone who can reach port 8889 gets
  JupyterLab as `jovyan`. Use the Omicslab platform/proxy, TLS, OIDC, or a
  private network. Do not expose 8889 to the internet.
- The application runs as the unprivileged `jovyan` user. The entrypoint starts
  as root only long enough to fix the home directory and drop privileges.
- The image is single-user. Run one container per user/session.
- GPU containers can read the memory of other processes on the same GPU. Use
  separate GPUs or MIG partitions when users must be isolated.
- Runtime Pixi/pip/R installs are lost when the container is recreated. Put
  durable tools in the Dockerfile.
- PyTorch and other Python packages execute native code. Install only from
  sources you trust.

## Licensing

The image is a multi-license aggregate. It is **not MIT-only**.

| Component | License | Notes |
| --- | --- | --- |
| Ubuntu 26.04 | GPL/LGPL/mixed | Keep the distro notices. |
| CUDA 12.4.1, cuDNN 9.1, NCCL 2.21 | NVIDIA Deep Learning Container License | Keep `/NGC-DL-CONTAINER-LICENSE`; review the NVIDIA terms before redistribution. |
| JupyterLab / Jupyter Server | BSD-3-Clause | Keep the notices. |
| Python | PSF-2.0 | Keep the PSF license. |
| R | GPL-2.0 / GPL-3.0 | Keep the R license. |
| PyTorch | BSD-3-Clause | Keep the license text. |
| torchvision | BSD-3-Clause | Keep the license text. |
| torchaudio | BSD-2-Clause | Keep the license text. |
| Pixi | BSD-3-Clause | Keep the copyright notice and disclaimer. |
| Oh My Zsh | MIT | Keep the license text. |
| zsh-autosuggestions | MIT | Keep the license text. |
| zsh-syntax-highlighting | BSD-3-Clause | Keep the copyright notice and disclaimer. |
| Our Dockerfile, entrypoint, Makefile, zsh config, and docs | MIT | Keep `LICENSE`. |

License texts are in [`LICENSES/`](LICENSES/) and are copied into the image under
`/usr/share/doc/studio-collection/`. See
[`THIRD_PARTY_NOTICES.md`](THIRD_PARTY_NOTICES.md) for details.

PyTorch's CUDA wheels include NVIDIA CUDA libraries under the NVIDIA license.
Packages installed later keep their own licenses; some bioinformatics packages
are academic-only or non-commercial.

## Notes

- PyTorch is pinned to `2.6.0+cu124` because it is the newest PyTorch release
  published for CUDA 12.4. Newer PyTorch releases target newer CUDA versions.
- The image is CUDA 12.4 user space on Ubuntu 26.04. This combination was
  validated by loading `libcudart.so.12` (reports `12040`), cuDNN 9.1, and NCCL
  from the NVIDIA 12.4.1 image; the official CUDA 12.4.1 container base is
  Ubuntu 22.04. PyTorch's CUDA 12.4 wheels are built for portable Linux and work
  on this base.
- Driver 580 is newer than the minimum for CUDA 12.4 and supports it. Do not
  install a driver inside the container.
- The PyTorch and Pixi caches are removed at build time; check
  `docker image ls` for the final size.
