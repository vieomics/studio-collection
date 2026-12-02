VERSION := 2026-12-02-cu12.4
TAG ?= $(VERSION)
ifeq ($(strip $(TAG)),)
TAG := $(VERSION)
endif
IMAGE_NAME ?= nttg8100/omicslab-jupyterlab-gpu
IMAGE := $(IMAGE_NAME):$(TAG)

CONTEXT := .
DOCKERFILE := Dockerfile
CONTAINER ?= $(notdir $(CURDIR))-dev
PORT ?= 8889
SHM_SIZE ?= 2g

STUDIO_VERSION ?= 2026-12-02
PIXI_VERSION ?= 0.83.0
PYTHON_VERSION ?= 3.12
R_VERSION ?= 4.5.3
TORCH_VERSION ?= 2.6.0
TORCHVISION_VERSION ?= 0.21.0
TORCHAUDIO_VERSION ?= 2.6.0

# GPU=1 passes --gpus all. The default is off so the CPU-only CI runner can
# build, start, and smoke-test the image; GPU hosts should use GPU=1.
GPU ?= 0
GPU_FLAGS := $(if $(filter 1 yes true,$(GPU)),--gpus all,)

.ONESHELL:
.PHONY: dev start test stop publish

dev:
	docker build $(CONTEXT) -f $(DOCKERFILE) -t $(IMAGE) \
		--build-arg STUDIO_VERSION=$(STUDIO_VERSION) \
		--build-arg PIXI_VERSION=$(PIXI_VERSION) \
		--build-arg PYTHON_VERSION=$(PYTHON_VERSION) \
		--build-arg R_VERSION=$(R_VERSION) \
		--build-arg TORCH_VERSION=$(TORCH_VERSION) \
		--build-arg TORCHVISION_VERSION=$(TORCHVISION_VERSION) \
		--build-arg TORCHAUDIO_VERSION=$(TORCHAUDIO_VERSION)

start: dev
	set -e
	docker rm -f $(CONTAINER) 2>/dev/null || true
	docker run $(GPU_FLAGS) --rm --name $(CONTAINER) \
		--shm-size=$(SHM_SIZE) -p $(PORT):8888 -d $(IMAGE)

test:
	set -e
	for _ in $$(seq 1 120); do
		if curl -fsS -o /dev/null http://127.0.0.1:$(PORT)/lab 2>/dev/null; then
			break
		fi
		sleep 2
	done
	curl -fsS -o /dev/null http://127.0.0.1:$(PORT)/lab
	curl -fsS http://127.0.0.1:$(PORT)/api/kernelspecs | grep -q python-pixi
	curl -fsS http://127.0.0.1:$(PORT)/api/kernelspecs | grep -q ir-pixi
	docker exec $(CONTAINER) sh -c 'test "$$SHELL" = /usr/bin/zsh'
	docker exec $(CONTAINER) zsh -ic 'echo $$ZSH' | grep -q /opt/oh-my-zsh
	docker exec $(CONTAINER) zsh -ic 'echo "plugins=($$plugins)"' | grep -q zsh-syntax-highlighting
	docker exec $(CONTAINER) grep -q '/opt/jupyter' /usr/local/share/jupyter/kernels/python-pixi/kernel.json
	docker exec $(CONTAINER) grep -q '/opt/r-kernel' /usr/local/share/jupyter/kernels/ir-pixi/kernel.json
	docker exec $(CONTAINER) /opt/jupyter/.pixi/envs/default/bin/python -c 'import ipykernel'
	docker exec $(CONTAINER) /opt/r-kernel/.pixi/envs/default/bin/Rscript -e 'stopifnot(requireNamespace("IRkernel", quietly = TRUE))'
	docker exec $(CONTAINER) pixi --version
	docker exec $(CONTAINER) sh -c 'ldconfig -p | grep -q libcudart.so.12'
	docker exec $(CONTAINER) sh -c 'ldconfig -p | grep -q libcudnn.so.9'
	docker exec $(CONTAINER) sh -c 'ldconfig -p | grep -q libnccl.so.2'
	docker exec $(CONTAINER) test -f /usr/local/cuda-12.4/targets/x86_64-linux/lib/libcudart.so.12.4.127
	docker exec $(CONTAINER) /opt/jupyter/.pixi/envs/default/bin/python -c 'import torch; assert torch.version.cuda == "12.4", torch.version.cuda; print(torch.__version__, torch.version.cuda)'
	docker exec $(CONTAINER) sh -c 'ps -ef | grep -q "[j]upyter"'
	if [ "$(GPU)" = "1" ]; then
		docker exec $(CONTAINER) nvidia-smi
		driver="$$(docker exec $(CONTAINER) nvidia-smi --query-gpu=driver_version --format=csv,noheader | head -1)"
		echo "NVIDIA driver: $$driver"
		test "$${driver%%.*}" -ge 580
		docker exec $(CONTAINER) /opt/jupyter/.pixi/envs/default/bin/python -c 'import torch; assert torch.cuda.is_available(); print(torch.cuda.get_device_name(0))'
	fi

stop:
	docker rm -f $(CONTAINER) 2>/dev/null || true

publish: dev
	docker push $(IMAGE)
