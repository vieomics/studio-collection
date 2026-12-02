# Studio: code-server (GPU)

Browser-based VS Code for Omicslab with NVIDIA GPU support. It is the GPU
sibling of the [code-server studio](../code-server/): the same image content,
plus the CUDA 12.4.1 runtime, cuDNN 9.1, and NCCL 2.21. The container runs as the
unprivileged `coder` user; `sudo apt install` still works from the integrated
terminal.

## At a glance

| Item | Value |
| --- | --- |
| Upstream image | `codercom/code-server:4.143.1-noble` |
| Application | code-server `4.143.1` (VS Code `1.143.1`) |
| Base OS | Ubuntu `24.04.5` LTS |
| GPU runtime | CUDA `12.4.1`, cuDNN `9.1`, NCCL `2.21` (user space) |
| Host driver | NVIDIA `580` (minimum `550.54.14` for CUDA 12.4) |
| User | `coder` (UID/GID `1000`) inside the container |
| Shell | `zsh` + Oh My Zsh |
| Web UI | `http://<host>:8081` (no login page) |
| Authentication | Disabled by design; platform/proxy handles access control |
| Persistent path | `/home/coder` |

## What is in the image

- Ubuntu 24.04 with code-server 4.143.1 and its bundled VS Code extensions
- CUDA 12.4.1 runtime libraries at `/usr/local/cuda-12.4` (also linked as
  `/usr/local/cuda`), cuDNN 9.1, and NCCL 2.21
- Pixi 0.83.0 at `/opt/pixi/bin/pixi`, on `PATH`
- OpenCode CLI 2.2.0 at `/usr/local/bin/opencode`
- nf-core extension pack 0.8.0 and its bundled extensions from Open VSX
- Zsh + Oh My Zsh with `git`, `docker`, `docker-compose`, `history`, `rsync`,
  `safe-paste`, `zsh-autosuggestions`, and `zsh-syntax-highlighting`
- Dark Modern first-boot theme and zsh terminal profile
- License notices at `/usr/share/doc/studio-collection/`

The CUDA libraries are copied from
`nvidia/cuda:12.4.1-cudnn-runtime-ubuntu22.04` into the Ubuntu 24.04 image. Only
user-space libraries are included. The NVIDIA kernel driver is not installed in
the image; the host driver is injected by the NVIDIA Container Toolkit when the
container starts.

This image does **not** include `nvcc`, CUDA headers for compilation, Python, or
PyTorch. Use Pixi to add a compiler or a GPU framework when you need one:

```bash
# CUDA compiler (optional; the runtime is already in the image)
pixi add cuda-nvcc=12.4

# PyTorch with the CUDA 12.4 build
pixi init ~/gpu --channel conda-forge
cd ~/gpu
pixi add python=3.12 pip
pixi run pip install --extra-index-url https://download.pytorch.org/whl/cu124 \
  torch==2.6.0+cu124 torchvision==0.21.0+cu124 torchaudio==2.6.0+cu124
pixi run python -c 'import torch; print(torch.cuda.is_available())'
```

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

## Run

```bash
cd code-server-gpu
cp .env.example .env
docker compose up --build -d
```

Open <http://localhost:8081>. There is no login page. Compose requests all NVIDIA
GPUs; set `NVIDIA_VISIBLE_DEVICES=0` (or `0,1`) in `.env` to expose only some of
them.

Or with the Makefile:

```bash
make -C code-server-gpu start GPU=1
make -C code-server-gpu test GPU=1
make -C code-server-gpu stop
```

`GPU=1` adds `--gpus all` and makes `make test` require a driver 580 (or newer)
and a working `nvidia-smi`. Without `GPU=1` the image starts and the test suite
checks only the CPU-side image and the CUDA user-space libraries, which is what
CI does.

Makefile defaults:

- `VERSION := 4.143.1-cu12.4`
- `IMAGE_NAME ?= nttg8100/omicslab-code-server-gpu`
- `PORT ?= 8081`
- `SHM_SIZE ?= 2g`

## Run beside the CPU studio

The GPU studio uses port `8081` and the container name `studio-code-server-gpu`,
so it can run at the same time as the CPU studio:

| Studio | Port | Container |
| --- | --- | --- |
| `code-server` (CPU) | `8080` | `studio-code-server` |
| `code-server-gpu` | `8081` | `studio-code-server-gpu` |

## User and permissions

- The image runs as `coder` (UID/GID `1000`) and keeps passwordless sudo, so
  `sudo apt install <package>` works in the integrated terminal.
- Files written to `./data` are owned by UID `1000`. If your host user has a
  different UID, either give the directory to that ID:
  `sudo chown -R 1000:1000 code-server-gpu/data`
  or run the container with your own IDs.
- GPU access is granted per container by `--gpus` / the compose device
  reservation. The container user does not need to be privileged.
- Do not add `--privileged` or mount the Docker socket just to get a GPU.

## Security notes

- **No built-in authentication.** Anyone who can reach port 8081 gets the IDE
  and a shell as `coder` (with passwordless sudo) in the container. Use the
  Omicslab platform/proxy, TLS, OIDC/SSO, or a private network. Do not expose
  8081 to the internet.
- The image is single-user. Run one container per user/session.
- GPU containers can read the memory of other processes on the same GPU. Use
  separate GPUs or MIG partitions when users must be isolated.
- Packages installed with `apt` at runtime are lost when the container is
  recreated. Put durable tools in the Dockerfile or in a Pixi environment under
  `/home/coder`.
- OpenCode can send code/context to external model providers. Review its terms
  and data handling before using it on sensitive omics data.

## Licensing

The image is a multi-license aggregate. It is **not MIT-only**.

| Component | License | What it means for you |
| --- | --- | --- |
| code-server and the official image build scripts | MIT | Keep the copyright/license notice. |
| CUDA 12.4.1, cuDNN 9.1, NCCL 2.21 | NVIDIA Deep Learning Container License | Keep `/NGC-DL-CONTAINER-LICENSE`; review the NVIDIA terms before redistribution. |
| Ubuntu base packages | GPL/LGPL/mixed | Keep `/usr/share/doc/*/copyright` and provide source or a written offer where required. |
| Pixi | BSD-3-Clause | Keep the copyright notice and disclaimer. |
| OpenCode | MIT | Keep the license text; review its AI-provider terms. |
| Oh My Zsh | MIT | Keep the license text. |
| zsh-autosuggestions | MIT | Keep the license text. |
| zsh-syntax-highlighting | BSD-3-Clause | Keep the copyright notice and disclaimer. |
| Our Dockerfile, entrypoint scripts, and docs | MIT | Keep `LICENSE`. |

License texts are in [`LICENSES/`](LICENSES/) and are copied into the image under
`/usr/share/doc/studio-collection/`. See
[`THIRD_PARTY_NOTICES.md`](THIRD_PARTY_NOTICES.md) for details.

## Notes

- The CUDA libraries add roughly 2 GB to the CPU studio image size.
- The image is CUDA 12.4 user space on Ubuntu 24.04. This combination was
  validated by loading `libcudart.so.12` (reports `12040`), cuDNN 9.1, and NCCL
  from the NVIDIA 12.4.1 image; the official CUDA 12.4.1 container base is
  Ubuntu 22.04.
- Driver 580 is newer than the minimum for CUDA 12.4 and supports it. Do not
  install a driver inside the container.
