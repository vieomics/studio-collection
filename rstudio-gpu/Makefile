VERSION := 4.6.1-cu12.4
TAG ?= $(VERSION)
ifeq ($(strip $(TAG)),)
TAG := $(VERSION)
endif
IMAGE_NAME ?= nttg8100/omicslab-rstudio-gpu
IMAGE := $(IMAGE_NAME):$(TAG)

CONTEXT := .
DOCKERFILE := Dockerfile
CONTAINER ?= $(notdir $(CURDIR))-dev
PORT ?= 8788
SHM_SIZE ?= 2g

RSTUDIO_VERSION ?= 4.6.1
PIXI_VERSION ?= 0.83.0
R_PIXI_VERSION ?= 4.6.1

# GPU=1 passes --gpus all. The default is off so the CPU-only CI runner can
# build, start, and smoke-test the image; GPU hosts should use GPU=1.
GPU ?= 0
GPU_FLAGS := $(if $(filter 1 yes true,$(GPU)),--gpus all,)

.ONESHELL:
.PHONY: dev start test stop publish

dev:
	docker build $(CONTEXT) -f $(DOCKERFILE) -t $(IMAGE) \
		--build-arg RSTUDIO_VERSION=$(RSTUDIO_VERSION) \
		--build-arg PIXI_VERSION=$(PIXI_VERSION) \
		--build-arg R_PIXI_VERSION=$(R_PIXI_VERSION)

start: dev
	set -e
	docker rm -f $(CONTAINER) 2>/dev/null || true
	docker run $(GPU_FLAGS) --rm --name $(CONTAINER) \
		--shm-size=$(SHM_SIZE) -p $(PORT):8787 -d $(IMAGE)

test:
	set -e
	rm -f /tmp/rstudio-gpu-ci-cookies
	for _ in $$(seq 1 120); do
		if curl -fsS -o /dev/null http://127.0.0.1:$(PORT)/ 2>/dev/null; then
			break
		fi
		sleep 2
	done
	curl -fsS -o /dev/null http://127.0.0.1:$(PORT)/
	curl -sS -c /tmp/rstudio-gpu-ci-cookies -b /tmp/rstudio-gpu-ci-cookies \
		-L --max-redirs 10 http://127.0.0.1:$(PORT)/ | grep -qi RStudio
	docker exec $(CONTAINER) sh -c 'test "$$SHELL" = /usr/bin/zsh'
	docker exec $(CONTAINER) zsh -ic 'echo $$ZSH' | grep -q /opt/oh-my-zsh
	docker exec $(CONTAINER) zsh -ic 'echo "plugins=($$plugins)"' | grep -q zsh-syntax-highlighting
	docker exec $(CONTAINER) R --version | grep -q '4.6.1'
	docker exec $(CONTAINER) sh -c 'command -v R | grep -q /opt/r-pixi'
	docker exec $(CONTAINER) Rscript -e 'stopifnot(requireNamespace("rstudioapi", quietly = TRUE)); stopifnot(requireNamespace("BiocManager", quietly = TRUE))'
	docker exec $(CONTAINER) grep -q 'bioconda' /opt/r-pixi/pixi.toml
	docker exec $(CONTAINER) grep -q 'rsession-which-r=/opt/r-pixi/.pixi/envs/default/bin/R' /etc/rstudio/rserver.conf
	docker exec $(CONTAINER) sh -c 'ps -ef | grep -q "[r]server"'
	docker exec $(CONTAINER) sh -c 'ldconfig -p | grep -q libcudart.so.12'
	docker exec $(CONTAINER) sh -c 'ldconfig -p | grep -q libcudnn.so.9'
	docker exec $(CONTAINER) sh -c 'ldconfig -p | grep -q libnccl.so.2'
	docker exec $(CONTAINER) test -f /usr/local/cuda-12.4/targets/x86_64-linux/lib/libcudart.so.12.4.127
	if [ "$(GPU)" = "1" ]; then
		docker exec $(CONTAINER) nvidia-smi
		driver="$$(docker exec $(CONTAINER) nvidia-smi --query-gpu=driver_version --format=csv,noheader | head -1)"
		echo "NVIDIA driver: $$driver"
		test "$${driver%%.*}" -ge 580
	fi

stop:
	docker rm -f $(CONTAINER) 2>/dev/null || true

publish: dev
	docker push $(IMAGE)
