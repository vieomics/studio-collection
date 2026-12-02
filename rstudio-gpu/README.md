# Studio: RStudio Server (GPU)

RStudio Server for the Omicslab platform with NVIDIA GPU support. It is the GPU
sibling of the [RStudio Server studio](../rstudio/): the same Pixi R 4.6.1
environment and zsh setup, plus the CUDA 12.4.1 runtime, cuDNN 9.1, and NCCL
2.21.

## At a glance

| Item | Value |
| --- | --- |
| Upstream image | `rocker/rstudio:4.6.1` |
| R | `4.6.1` |
| RStudio Server | `2026.10.0+233` |
| Base OS | Ubuntu `24.04.5` LTS |
| GPU runtime | CUDA `12.4.1`, cuDNN `9.1`, NCCL `2.21` (user space) |
| Host driver | NVIDIA `580` (minimum `550.54.14` for CUDA 12.4) |
| User | `rstudio` (UID/GID `1000`) |
| R runtime used by RStudio | Pixi R `4.6.1` at `/opt/r-pixi` |
| Shell | `zsh` + Oh My Zsh |
| Web UI | `http://<host>:8788` (no login page) |
| Authentication | Disabled by design; platform/proxy handles access control |
| Persistent path | `/home/rstudio` |

## What is in the image

- RStudio Server 2026.10.0+233 at `/usr/local/bin/rserver`
- R 4.6.1 at `/usr/local/bin/R`
- Pandoc and Quarto, as provided by the Rocker base
- CUDA 12.4.1 runtime libraries at `/usr/local/cuda-12.4` (also linked as
  `/usr/local/cuda`), cuDNN 9.1, and NCCL 2.21
- Pixi 0.83.0 at `/opt/pixi/bin/pixi`
- Pixi R 4.6.1 environment at `/opt/r-pixi` with `rstudioapi` and `BiocManager`
- RStudio Server configured to use
  `/opt/r-pixi/.pixi/envs/default/bin/R`
- Zsh + Oh My Zsh with the same plugin set as the other studios
- License notices at `/usr/share/doc/studio-collection/`

The CUDA libraries are copied from
`nvidia/cuda:12.4.1-cudnn-runtime-ubuntu22.04` into the Ubuntu 24.04 image. Only
user-space libraries are included. The NVIDIA kernel driver is not installed in
the image; the host driver is injected by the NVIDIA Container Toolkit when the
container starts.

The image does **not** include `nvcc` or a preinstalled R GPU package. R packages
that use CUDA generally ship or download their own CUDA runtime and only need a
compatible host driver. See [GPU R packages](#gpu-r-packages) below.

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

## GPU R packages

The container provides the CUDA 12.4 user-space libraries. R packages that link
against CUDA can use them, and most high-level GPU packages bundle their own
runtime instead. For example, the `torch` R package downloads a LibTorch build
with its own CUDA libraries on first use and needs only the host driver 580:

```r
install.packages("torch")
torch::install_torch()
library(torch)
torch::torch_is_installed()
```

Run the same check from a terminal:

```bash
docker exec studio-rstudio-gpu Rscript -e \
  'library(torch); print(torch::cuda_is_available())'
```

For Python-based GPU work (for example `reticulate`), create a Pixi environment
in `/home/rstudio` and install the CUDA 12.4 PyTorch build:

```bash
pixi init ~/gpu --channel conda-forge
cd ~/gpu
pixi add python=3.12 pip
pixi run pip install --extra-index-url https://download.pytorch.org/whl/cu124 \
  torch==2.6.0+cu124
```

## Run

```bash
cd rstudio-gpu
cp .env.example .env
docker compose up --build -d
```

Open <http://localhost:8788>. There is no login page; RStudio loads directly.
Compose requests all NVIDIA GPUs; set `NVIDIA_VISIBLE_DEVICES=0` (or `0,1`) in
`.env` to expose only some of them.

Or with the Makefile:

```bash
make -C rstudio-gpu start GPU=1
make -C rstudio-gpu test GPU=1
make -C rstudio-gpu stop
```

`GPU=1` adds `--gpus all` and makes `make test` require a driver 580 (or newer)
and a working `nvidia-smi`. Without `GPU=1` the image starts and the test suite
checks only the CPU-side image and the CUDA user-space libraries, which is what
CI does.

Makefile defaults:

- `VERSION := 4.6.1-cu12.4`
- `IMAGE_NAME ?= nttg8100/omicslab-rstudio-gpu`
- `PORT ?= 8788`
- `SHM_SIZE ?= 2g`

## Run beside the CPU studio

The GPU studio uses port `8788` and the container name `studio-rstudio-gpu`, so
it can run at the same time as the CPU studio:

| Studio | Port | Container |
| --- | --- | --- |
| `rstudio` (CPU) | `8787` | `studio-rstudio` |
| `rstudio-gpu` | `8788` | `studio-rstudio-gpu` |

## Security notes

- **No built-in authentication.** Anyone who can reach port 8788 gets RStudio
  as the `rstudio` user. Use the Omicslab platform/proxy, TLS, OIDC, or a
  private network. Do not expose 8788 to the internet.
- The image is single-user. Run one container per user/session.
- GPU containers can read the memory of other processes on the same GPU. Use
  separate GPUs or MIG partitions when users must be isolated.
- `apt`, Pixi, and CRAN installs at runtime are lost when the container is
  recreated. Put durable tools in the Dockerfile or in an environment under
  `/home/rstudio`.
- RStudio Server is AGPL-3.0; see the licensing note below.

## Licensing

The image is a multi-license aggregate. It is **not MIT-only**.

| Component | License | Notes |
| --- | --- | --- |
| RStudio Server | AGPL-3.0 | Network use triggers AGPL source/notice obligations. Source: <https://github.com/rstudio/rstudio>. |
| R | GPL-2.0 / GPL-3.0 | Keep the R license notices. |
| rocker/rstudio image scripts | GPL-2.0-or-later | Upstream: <https://github.com/rocker-org/rocker-versioned2>. |
| CUDA 12.4.1, cuDNN 9.1, NCCL 2.21 | NVIDIA Deep Learning Container License | Keep `/NGC-DL-CONTAINER-LICENSE`; review the NVIDIA terms before redistribution. |
| Ubuntu base packages | GPL/LGPL/mixed | See `/usr/share/doc/*/copyright`. |
| Pixi | BSD-3-Clause | Keep the copyright notice and disclaimer. |
| BiocManager | Artistic-2.0 | Installed from CRAN; keep the R package license. |
| Oh My Zsh | MIT | Keep the license text. |
| zsh-autosuggestions | MIT | Keep the license text. |
| zsh-syntax-highlighting | BSD-3-Clause | Keep the copyright notice and disclaimer. |
| Our Dockerfile, Makefile, and docs | MIT | Keep `LICENSE`. |

License texts are in [`LICENSES/`](LICENSES/) and are copied into the image under
`/usr/share/doc/studio-collection/`. See
[`THIRD_PARTY_NOTICES.md`](THIRD_PARTY_NOTICES.md) for details.

## Notes

- The CUDA libraries add roughly 2 GB to the CPU studio image size.
- The image is CUDA 12.4 user space on Ubuntu 24.04. This combination was
  validated by loading `libcudart.so.12` (reports `12040`), cuDNN 9.1, and NCCL
  from the NVIDIA 12.4.1 image; the official CUDA 12.4.1 container base is
  Ubuntu 22.04.
- RStudio Server does not use Jupyter/IRkernel; its R session is the R kernel.
- Driver 580 is newer than the minimum for CUDA 12.4 and supports it. Do not
  install a driver inside the container.
- The container logs may show harmless `chpasswd` warnings because Rocker's init
  still tries to set a Unix password while authentication is disabled.
