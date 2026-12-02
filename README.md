# studio-collection

The collection of studio images used as web applications on the Omicslab
platform. Each studio is a self-contained Docker image built from a pinned
upstream base, with its own build context, documentation, and local compose
setup.

## Studios

| Studio | Directory | Base image | Web port | Notes |
| --- | --- | --- | --- | --- |
| code-server | [`code-server/`](code-server/) | `codercom/code-server:4.143.1-noble` | `8080` | `coder` runtime with passwordless sudo, direct `apt`, Zsh/Oh My Zsh, Pixi, OpenCode, nf-core extension pack, Dark Modern; auth handled by the platform |
| rstudio | [`rstudio/`](rstudio/) | `rocker/rstudio:4.6.1` | `8787` | RStudio Server with Pixi R 4.6.1, Zsh/Oh My Zsh, CRAN/Pixi package installs; auth handled by the platform |
| jupyterlab | [`jupyterlab/`](jupyterlab/) | `ubuntu:26.04` | `8888` | JupyterLab from Pixi with Pixi Python/R kernels, Zsh/Oh My Zsh, no app auth |
| code-server (GPU) | [`code-server-gpu/`](code-server-gpu/) | `codercom/code-server:4.143.1-noble` + CUDA 12.4.1 | `8081` | GPU sibling of code-server; CUDA 12.4.1 runtime, cuDNN 9.1, NCCL 2.21; host driver 580 |
| rstudio (GPU) | [`rstudio-gpu/`](rstudio-gpu/) | `rocker/rstudio:4.6.1` + CUDA 12.4.1 | `8788` | GPU sibling of RStudio Server; CUDA 12.4.1 runtime, cuDNN 9.1, NCCL 2.21; host driver 580 |
| jupyterlab (GPU) | [`jupyterlab-gpu/`](jupyterlab-gpu/) | `ubuntu:26.04` + CUDA 12.4.1 | `8889` | GPU sibling of JupyterLab; CUDA 12.4.1, cuDNN 9.1, NCCL 2.21, PyTorch 2.6.0+cu124; host driver 580 |

## GPU studios

The three GPU studios are drop-in siblings of the CPU studios. They keep the
same application content and add the NVIDIA CUDA 12.4.1 runtime, cuDNN 9.1, and
NCCL 2.21 user-space libraries. The JupyterLab GPU studio also ships PyTorch
2.6.0+cu124, torchvision, and torchaudio.

The CUDA libraries are copied from
`nvidia/cuda:12.4.1-cudnn-runtime-ubuntu22.04` (pinned by digest in each
Dockerfile). No NVIDIA driver is installed in the images: the host driver is
injected by the NVIDIA Container Toolkit. The images were validated by loading
the CUDA 12.4 runtime (`libcudart` reports `12040`), cuDNN 9.1, and NCCL on their
Ubuntu 24.04 and 26.04 bases.

| CPU studio | CPU port | GPU studio | GPU port |
| --- | --- | --- | --- |
| `code-server` | `8080` | `code-server-gpu` | `8081` |
| `rstudio` | `8787` | `rstudio-gpu` | `8788` |
| `jupyterlab` | `8888` | `jupyterlab-gpu` | `8889` |

The ports and container names differ, so a CPU studio and its GPU sibling can
run on the same host at the same time.

### GPU host requirements

- Ubuntu host (22.04, 24.04, or 26.04) on x86_64.
- NVIDIA driver **580** (R580). CUDA 12.4 requires driver `>= 550.54.14`;
  driver 580 is newer and backward compatible with CUDA 12.x.
- Docker Engine with Compose v2 (GPU device reservations).
- [NVIDIA Container Toolkit](https://docs.nvidia.com/datacenter/cloud-native/container-toolkit/latest/install-guide.html)
  configured for Docker.

Driver 580 reports `CUDA Version: 13.0` in `nvidia-smi` because that is the
maximum CUDA API in the driver branch. This does **not** change the container
toolkit: the GPU studios run CUDA 12.4.1 user space, and CUDA 12.4 applications
work normally.

### Prepare an Ubuntu GPU host

```bash
# 1. NVIDIA driver 580
sudo ubuntu-drivers install nvidia-driver-580
# or: sudo apt install nvidia-driver-580
sudo reboot
nvidia-smi

# 2. Docker Engine
#    https://docs.docker.com/engine/install/ubuntu/

# 3. NVIDIA Container Toolkit
curl -fsSL https://nvidia.github.io/libnvidia-container/gpgkey | \
  sudo gpg --dearmor -o /usr/share/keyrings/nvidia-container-toolkit-keyring.gpg
curl -s -L https://nvidia.github.io/libnvidia-container/stable/deb/nvidia-container-toolkit.list | \
  sed 's#deb https://#deb [signed-by=/usr/share/keyrings/nvidia-container-toolkit-keyring.gpg] https://#g' | \
  sudo tee /etc/apt/sources.list.d/nvidia-container-toolkit.list
sudo apt-get update
sudo apt-get install -y nvidia-container-toolkit
sudo nvidia-ctk runtime configure --runtime=docker
sudo systemctl restart docker
```

Verify the host before building the images:

```bash
./scripts/check-gpu-host.sh
```

The script checks the Ubuntu version, driver 580, Docker, the NVIDIA toolkit,
and runs a CUDA 12.4 container with `nvidia-smi`. Set `RUN_SMOKE_TEST=0` to skip
the container pull.

### Run the GPU studios

With Docker Compose (requests all GPUs):

```bash
cd code-server-gpu && cp .env.example .env && docker compose up --build -d
# repeat for rstudio-gpu and jupyterlab-gpu
```

Limit the visible GPUs with `NVIDIA_VISIBLE_DEVICES=0` or `0,1` in the studio
`.env` file. With the Makefiles on a GPU host:

```bash
make -C code-server-gpu start GPU=1
make -C rstudio-gpu start GPU=1
make -C jupyterlab-gpu start GPU=1
```

`GPU=1` adds `--gpus all`. Without it, `make start` runs the container on CPU
only; that is how CI smoke-tests the images, and `make test` then checks the
CUDA user-space libraries without requiring a GPU.

### GPU tests

On a GPU host, run the GPU assertions:

```bash
make -C code-server-gpu test GPU=1
make -C rstudio-gpu test GPU=1
make -C jupyterlab-gpu test GPU=1
```

These require `nvidia-smi` inside the container, driver 580 or newer, and (for
JupyterLab) `torch.cuda.is_available() == True`. CI runs on CPU-only runners, so
it uses the default `GPU=0` checks.

## Repository conventions

- **Pin the base image.** Use an exact upstream tag (and record the digest).
  Never build from `latest`.
- **One directory per studio.** Each directory contains a `Dockerfile`,
  `README.md`, `compose.yaml`, and `.env.example`.
- **Use the upstream user model.** The code-server studio runs as the
  unprivileged `coder` user with passwordless sudo, so `apt install` works
  directly. Document that container root is not host root.
- **GPU studios mirror a CPU studio.** Keep the application version and features
  in sync with the CPU sibling, and add CUDA as a pinned layer. GPU images use
  different ports and container names so they can run beside the CPU studio.
- **Keep runtime state in the home volume.** For code-server, that is
  `/home/coder`. Anything baked into that path at build time is hidden when the
  volume is mounted.
- **Document the inventory.** Each studio README lists what the base image
  contains, what this repository adds, and what is intentionally absent.
- **Add features in small layers.** One `RUN` per feature group, with
  `apt-get clean` and package-list cleanup.
- **Verify before publishing.** Build locally and check the health endpoint,
  tool versions, first-boot settings, and the process user.

## Build and run

Build a studio directly:

```bash
docker build -t studio-collection/code-server:4.143.1 code-server
```

Or use its compose file:

```bash
cd code-server
cp .env.example .env
docker compose up --build -d
docker compose logs -f
```

Then open <http://localhost:8080> directly. The image has **no built-in
authentication**; protect it with the platform/proxy or a private network.

Or use the studio Makefile:

```bash
make -C code-server start
make -C code-server test
make -C code-server stop
```

For a GPU studio on a prepared host, add `GPU=1`:

```bash
make -C code-server-gpu start GPU=1
make -C code-server-gpu test GPU=1
```

Without `GPU=1`, the GPU images still start on a CPU-only host and their tests
check the CUDA user-space libraries without touching a device.

## Additional features

The code-server studio adds:

| Feature | What it does |
| --- | --- |
| Pixi 0.83.0 | Reproducible Python/conda environments from the IDE terminal. |
| OpenCode CLI 2.2.0 | AI coding agent available as `opencode`. |
| nf-core extension pack 0.8.0 | Nextflow/nf-core VS Code extensions, installed from Open VSX. |
| Zsh + Oh My Zsh | Default shell with git, docker, docker-compose, history, rsync, safe-paste, autosuggestions, and syntax highlighting. |
| Dark Modern theme | First-boot VS Code theme default. |
| Root runtime | `apt install` works directly in the integrated terminal. |
| License notices | `LICENSE`, `THIRD_PARTY_NOTICES.md`, and third-party license texts shipped in the image. |

## Make targets

Each studio has its own Makefile. Run these from the studio directory, or with
`make -C <studio>` from the repository root:

| Target | Description |
| --- | --- |
| `make dev` | Build `$(IMAGE_NAME):$(TAG)` |
| `make start` | Build and run the container as `<studio>-dev`; GPU studios accept `GPU=1` to add `--gpus all` |
| `make test` | Check health, no-login mode, app-specific tools, and CUDA user-space libraries; GPU studios accept `GPU=1` for device assertions |
| `make stop` | Remove the studio container |
| `make publish` | Build and push `$(IMAGE_NAME):$(TAG)` to Docker Hub |

Defaults are in [`code-server/Makefile`](code-server/Makefile):

- `VERSION := 4.143.1`
- `TAG ?= $(VERSION)` (override with `TAG=test-1` for an isolated test tag)
- `IMAGE_NAME ?= nttg8100/omicslab-code-server`
- `PORT ?= 8080`

Use `make -C code-server start PORT=18080` if port 8080 is already in use.
Override the image name with `make -C code-server publish IMAGE_NAME=<dockerhub-user>/<repo>`.

## Docker Hub CI

The workflow [`.github/workflows/test_and_publish.yml`](.github/workflows/test_and_publish.yml)
detects changed studio folders and builds them in parallel with a matrix:

- A studio is any top-level folder containing a `Makefile`.
- **Pull requests to `main`**: build, start, and test every changed studio.
- **Push to `main`**: build, test, and publish every changed studio.
- A workflow-file change selects all studios.
- Manual dispatch selects all studios.
- GPU studios build and start without `GPU=1` on the CPU-only GitHub runner. The
  device assertions are opt-in with `GPU=1` and run on a real GPU host.

### Publish a PR image for testing

Add the `publish-docker` label to a pull request to trigger publishing of the
changed studio images. The tag comes from `VERSION` in the studio Makefile:

```text
nttg8100/omicslab-code-server:4.143.1
```

A PR label publish uses the same version tag as a `main` publish, so it
overwrites that tag. Use it only for testing. For an isolated test tag, run
`make -C code-server publish TAG=test-1` manually.

The Docker Hub token must have **Read & Write** permission and must be able to
push to the target repository. A read-only token can log in but will fail on
push with `access token has insufficient scopes`.

The publish job uses the `PROD` GitHub environment. Add these secrets there (or
as repository secrets):

| Secret | Purpose |
| --- | --- |
| `DOCKERHUB_USERNAME` | Docker Hub account name |
| `DOCKERHUB_TOKEN` | Docker Hub access token with Read & Write permission |

The image name and version come from each studio's Makefile:
`nttg8100/omicslab-code-server:4.143.1` for `code-server` by default. Create
the Docker Hub repository first, or change `IMAGE_NAME` in the Makefile before
publishing. PR labels only publish for branches in this repository; fork PRs
cannot access the `PROD` secrets.

## Licensing

Original code in this repository is MIT-licensed (see [`LICENSE`](LICENSE)).
The images include third-party components under their own licenses:

| Component | License |
| --- | --- |
| code-server and the official image build scripts | MIT |
| RStudio Server | AGPL-3.0 |
| JupyterLab / Jupyter Server | BSD-3-Clause |
| Python | PSF-2.0 |
| R | GPL-2.0 / GPL-3.0 |
| rocker/rstudio image scripts | GPL-2.0-or-later |
| Ubuntu packages | GPL/LGPL/mixed |
| NVIDIA CUDA / cuDNN / NCCL | NVIDIA Deep Learning Container License |
| PyTorch / torchvision / torchaudio | BSD-3-Clause / BSD-2-Clause |
| Pixi | BSD-3-Clause |
| OpenCode | MIT |
| Oh My Zsh | MIT |
| zsh-autosuggestions | MIT |
| zsh-syntax-highlighting | BSD-3-Clause |

The image is **not MIT-only**. Keep the notices inside each image. If you
distribute images publicly, provide corresponding source or a written offer for
GPL/LGPL components where required. Check the license of any new package or VS
Code extension before adding it. See each studio's `THIRD_PARTY_NOTICES.md` for
the detailed notices.

## Adding the next studio

1. Create `<studio>/`.
2. Pin the upstream image in `FROM`.
3. Copy the `code-server` scaffold (`Dockerfile`, `Makefile`, `compose.yaml`,
   `.env.example`, `.dockerignore`).
4. Set `VERSION` and `IMAGE_NAME` in the new `Makefile`.
5. Replace the inventory in `README.md` with the new image's actual contents.
6. Add the studio to the table above.

The CI discovers studios by finding top-level folders with a `Makefile`, so no
workflow edit is needed when a new studio is added.
