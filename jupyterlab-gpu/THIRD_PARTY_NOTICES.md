# Third-party notices

This image is an aggregate of independently licensed software. The MIT license
in the repository root covers the original Omicslab code in this repository. It
does **not** relicense the third-party components listed below, and the image as
a whole is not "MIT-only".

License texts shipped in the image are under
`/usr/share/doc/studio-collection/LICENSES/`.

## Base image

| Component | License | Source |
| --- | --- | --- |
| Ubuntu 26.04 | mixed GPL/LGPL/permissive | <https://launchpad.net/ubuntu> |
| NVIDIA CUDA 12.4.1 runtime | NVIDIA Deep Learning Container License | <https://developer.nvidia.com/ngc/nvidia-deep-learning-container-license> |
| cuDNN 9.1 | NVIDIA Deep Learning Container License | <https://developer.nvidia.com/cudnn> |
| NCCL 2.21 | NVIDIA Deep Learning Container License | <https://developer.nvidia.com/nccl> |

The CUDA runtime, cuDNN, and NCCL user-space libraries are copied from
`nvidia/cuda:12.4.1-cudnn-runtime-ubuntu22.04`. The NVIDIA license is at
`/NGC-DL-CONTAINER-LICENSE` inside the image and in
`LICENSES/NVIDIA-Deep-Learning-Container-License.txt`. The host NVIDIA driver is
not part of this image; it is provided by the host at runtime.

Ubuntu package copyrights are under `/usr/share/doc/<package>/copyright` and
`/usr/share/common-licenses/`.

## Installed by this repository

| Component | Version | License | Source |
| --- | --- | --- | --- |
| Pixi | 0.83.0 | BSD-3-Clause | <https://github.com/prefix-dev/pixi> |
| JupyterLab | 4.6.4 | BSD-3-Clause | <https://github.com/jupyterlab/jupyterlab> |
| Python (Pixi) | 3.12 | PSF-2.0 | <https://github.com/conda-forge/python-feedstock> |
| ipykernel | conda-forge | BSD-3-Clause | <https://github.com/ipython/ipykernel> |
| R (Pixi) | 4.5.3 | GPL-2.0 / GPL-3.0 | <https://github.com/conda-forge/r-base-feedstock> |
| IRkernel | conda-forge | MIT | <https://github.com/IRkernel/IRkernel> |
| PyTorch | 2.6.0+cu124 | BSD-3-Clause | <https://github.com/pytorch/pytorch> |
| torchvision | 0.21.0+cu124 | BSD-3-Clause | <https://github.com/pytorch/vision> |
| torchaudio | 2.6.0+cu124 | BSD-2-Clause | <https://github.com/pytorch/audio> |
| Oh My Zsh | master at build time | MIT | <https://github.com/ohmyzsh/ohmyzsh> |
| zsh-autosuggestions | master at build time | MIT | <https://github.com/zsh-users/zsh-autosuggestions> |
| zsh-syntax-highlighting | master at build time | BSD-3-Clause | <https://github.com/zsh-users/zsh-syntax-highlighting> |

License texts:

- `LICENSES/NVIDIA-Deep-Learning-Container-License.txt` — CUDA/cuDNN/NCCL
- `LICENSES/BSD-3-Clause-jupyterlab.txt` — JupyterLab
- `LICENSES/PSF-Python.txt` — Python
- `LICENSES/GPL-2.0-R.txt` — R
- `LICENSES/BSD-3-Clause-pytorch.txt` — PyTorch
- `LICENSES/BSD-3-Clause-torchvision.txt` — torchvision
- `LICENSES/BSD-2-Clause-torchaudio.txt` — torchaudio
- `LICENSES/BSD-3-Clause-pixi.txt` — Pixi
- `LICENSES/MIT-oh-my-zsh.txt` — Oh My Zsh
- `LICENSES/MIT-zsh-autosuggestions.txt` — zsh-autosuggestions
- `LICENSES/BSD-3-Clause-zsh-syntax-highlighting.txt` — zsh-syntax-highlighting

PyTorch and its CUDA dependencies include third-party components under their own
licenses; see the package metadata in
`/opt/jupyter/.pixi/envs/default/lib/python3.12/site-packages/`. Other
conda-forge packages in the Pixi environments keep their own licenses; see
`/opt/jupyter/.pixi/envs/default/conda-meta/` and
`/opt/r-kernel/.pixi/envs/default/conda-meta/`.

Packages installed later from PyPI, CRAN, or conda keep their own licenses.
Some bioinformatics packages are academic-only or non-commercial; check before
installing or distributing them.
