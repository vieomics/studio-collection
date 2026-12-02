VERSION := 4.143.1-cu12.4
TAG ?= $(VERSION)
ifeq ($(strip $(TAG)),)
TAG := $(VERSION)
endif
IMAGE_NAME ?= nttg8100/omicslab-code-server-gpu
IMAGE := $(IMAGE_NAME):$(TAG)

CONTEXT := .
DOCKERFILE := Dockerfile
CONTAINER ?= $(notdir $(CURDIR))-dev
PORT ?= 8081
SHM_SIZE ?= 2g

STUDIO_VERSION ?= 4.143.1
PIXI_VERSION ?= 0.83.0
OPENCODE_VERSION ?= 2.2.0
NFCORE_EXTENSIONPACK_VERSION ?= 0.8.0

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
		--build-arg OPENCODE_VERSION=$(OPENCODE_VERSION) \
		--build-arg NFCORE_EXTENSIONPACK_VERSION=$(NFCORE_EXTENSIONPACK_VERSION)

start: dev
	set -e
	docker rm -f $(CONTAINER) 2>/dev/null || true
	docker run $(GPU_FLAGS) --rm --name $(CONTAINER) \
		--shm-size=$(SHM_SIZE) -p $(PORT):8080 -d $(IMAGE)

test:
	set -e
	for _ in $$(seq 1 90); do
		if curl -fsS http://127.0.0.1:$(PORT)/healthz >/dev/null 2>&1; then
			break
		fi
		sleep 2
	done
	curl -fsS http://127.0.0.1:$(PORT)/healthz >/dev/null
	test "$$(curl -sSL -o /dev/null -w '%{http_code}' http://127.0.0.1:$(PORT)/)" = "200"
	docker logs $(CONTAINER) 2>&1 | grep -q "Authentication is disabled"
	docker exec $(CONTAINER) sh -c 'test "$$(id -un)" = coder'
	docker exec $(CONTAINER) sh -c 'test "$$SHELL" = /usr/bin/zsh'
	docker exec $(CONTAINER) zsh -ic 'echo $$ZSH' | grep -q /opt/oh-my-zsh
	docker exec $(CONTAINER) zsh -ic 'echo $$plugins' | grep -q zsh-syntax-highlighting
	docker exec $(CONTAINER) code-server --list-extensions | grep -qx nf-core.nf-core-extensionpack
	docker exec $(CONTAINER) pixi --version
	docker exec $(CONTAINER) opencode --version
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
