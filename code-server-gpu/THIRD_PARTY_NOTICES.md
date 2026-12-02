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
| codercom/code-server:4.143.1-noble | MIT | <https://github.com/coder/code-server> |
| Ubuntu 24.04 | mixed GPL/LGPL/permissive | <https://launchpad.net/ubuntu> |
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
| OpenCode | 2.2.0 | MIT | <https://github.com/sst/opencode> |
| nf-core extension pack | 0.8.0 | MIT | <https://github.com/nf-core/vscode-extensionpack> |
| Oh My Zsh | master at build time | MIT | <https://github.com/ohmyzsh/ohmyzsh> |
| zsh-autosuggestions | master at build time | MIT | <https://github.com/zsh-users/zsh-autosuggestions> |
| zsh-syntax-highlighting | master at build time | BSD-3-Clause | <https://github.com/zsh-users/zsh-syntax-highlighting> |

License texts:

- `LICENSES/MIT-code-server.txt` — code-server
- `LICENSES/NVIDIA-Deep-Learning-Container-License.txt` — CUDA/cuDNN/NCCL
- `LICENSES/BSD-3-Clause-pixi.txt` — Pixi
- `LICENSES/MIT-opencode.txt` — OpenCode
- `LICENSES/MIT-nfcore-extensionpack.txt` — nf-core extension pack
- `LICENSES/MIT-oh-my-zsh.txt` — Oh My Zsh
- `LICENSES/MIT-zsh-autosuggestions.txt` — zsh-autosuggestions
- `LICENSES/BSD-3-Clause-zsh-syntax-highlighting.txt` — zsh-syntax-highlighting

Packages installed later with Pixi, pip, apt, or VS Code extensions keep their
own licenses. Some bioinformatics packages are academic-only or non-commercial;
check before installing or distributing them.
