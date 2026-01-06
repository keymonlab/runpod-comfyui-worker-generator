# RunPod ComfyUI Worker Generator Skill

이 스킬은 ComfyUI 워크플로우를 분석하여 RunPod Serverless Worker 프로젝트를 자동 생성합니다.

## 핵심 기능

1. **워크플로우 분석**: ComfyUI API JSON에서 노드, 모델, 커스텀 노드 자동 감지
2. **프로젝트 생성**: 완전한 Docker 기반 RunPod Worker 프로젝트 생성
3. **n8n 통합**: n8n 워크플로우 템플릿 제공

---

## 워크플로우 분석 방법

### 1. 모델 로더 노드 감지

| Node Class Type | 모델 경로 | 설명 |
|-----------------|-----------|------|
| `CheckpointLoaderSimple` | `/comfyui/models/checkpoints/` | 체크포인트 모델 |
| `UNETLoader` | `/comfyui/models/diffusion_models/` | Diffusion 모델 |
| `VAELoader` | `/comfyui/models/vae/` | VAE 모델 |
| `CLIPLoader` | `/comfyui/models/text_encoders/` | 텍스트 인코더 |
| `LoraLoader` | `/comfyui/models/loras/` | LoRA 모델 |
| `LoraLoaderModelOnly` | `/comfyui/models/loras/` | LoRA 모델 (모델만) |
| `ControlNetLoader` | `/comfyui/models/controlnet/` | ControlNet 모델 |

### 2. 모델 파일명 추출 패턴

```python
# 예시: UNETLoader 노드에서 모델명 추출
{
  "59:28": {
    "inputs": {
      "unet_name": "z_image_turbo_bf16.safetensors",  # ← 이 값 추출
      "weight_dtype": "default"
    },
    "class_type": "UNETLoader"
  }
}
```

추출 키:
- `ckpt_name` → CheckpointLoaderSimple
- `unet_name` → UNETLoader
- `vae_name` → VAELoader
- `clip_name` → CLIPLoader
- `lora_name` → LoraLoader, LoraLoaderModelOnly
- `control_net_name` → ControlNetLoader

### 3. Custom Nodes 감지

표준 ComfyUI 노드가 아닌 경우 커스텀 노드로 판단:

**알려진 커스텀 노드 매핑:**
```
PrimitiveStringMultiline → ComfyUI-Custom-Scripts
StringConcatenate → ComfyUI-Custom-Scripts
IPAdapterApply → ComfyUI_IPAdapter_plus
InstantID → ComfyUI-InstantID
AnimateDiff → ComfyUI-AnimateDiff-Evolved
```

---

## 프로젝트 생성 템플릿

### Dockerfile 템플릿

```dockerfile
# RunPod 공식 ComfyUI Worker 이미지 사용
FROM runpod/worker-comfyui:5.3.0-base

# ComfyUI 최신 버전으로 업데이트
WORKDIR /comfyui
RUN git checkout master && git pull

# Custom Nodes 설치
WORKDIR /comfyui/custom_nodes
{{CUSTOM_NODES}}

# 모델 다운로드
{{MODEL_DOWNLOADS}}

# Handler 파일 추가
WORKDIR /
ADD rp_handler.py .

# Handler 실행
CMD ["python", "-u", "/rp_handler.py"]
```

### 모델 다운로드 템플릿

```dockerfile
# Text Encoders
RUN mkdir -p /comfyui/models/text_encoders && \
    wget -O /comfyui/models/text_encoders/{{FILENAME}} \
    "{{DOWNLOAD_URL}}"

# Diffusion Models
RUN mkdir -p /comfyui/models/diffusion_models && \
    wget -O /comfyui/models/diffusion_models/{{FILENAME}} \
    "{{DOWNLOAD_URL}}"

# VAE
RUN mkdir -p /comfyui/models/vae && \
    wget -O /comfyui/models/vae/{{FILENAME}} \
    "{{DOWNLOAD_URL}}"

# LoRAs
RUN mkdir -p /comfyui/models/loras && \
    wget -O /comfyui/models/loras/{{FILENAME}} \
    "{{DOWNLOAD_URL}}"
```

### rp_handler.py 핵심 구조

```python
#!/usr/bin/env python3
import runpod
import json
import urllib.request
import time
import base64
import subprocess

COMFY_HOST = "127.0.0.1:8188"
COMFY_URL = f"http://{COMFY_HOST}"

def start_comfyui():
    """ComfyUI 서버 시작"""
    process = subprocess.Popen(
        ["python", "/comfyui/main.py", "--listen", "127.0.0.1", "--port", "8188"],
        stdout=subprocess.PIPE,
        stderr=subprocess.PIPE,
        cwd="/comfyui"
    )
    # 서버 준비 대기 로직...
    return process

def queue_workflow(workflow):
    """워크플로우 큐에 추가"""
    data = json.dumps({"prompt": workflow}).encode('utf-8')
    req = urllib.request.Request(f"{COMFY_URL}/prompt", data=data)
    req.add_header('Content-Type', 'application/json')
    with urllib.request.urlopen(req) as response:
        return json.loads(response.read())['prompt_id']

def get_images(prompt_id):
    """생성된 이미지를 base64로 반환"""
    # history API에서 이미지 추출
    # base64 인코딩 후 반환
    pass

def handler(job):
    """RunPod Serverless Handler"""
    workflow = job["input"].get('workflow') or job["input"].get('prompt')
    timeout = job["input"].get('timeout', 300)

    prompt_id = queue_workflow(workflow)
    wait_for_completion(prompt_id, timeout)
    images = get_images(prompt_id)

    return {
        "status": "success",
        "prompt_id": prompt_id,
        "images": images,
        "image_count": len(images)
    }

comfyui_process = start_comfyui()
runpod.serverless.start({"handler": handler})
```

---

## n8n 통합 가이드

### RunPod API 응답 구조

```json
{
  "id": "job-id",
  "status": "COMPLETED",
  "output": {
    "status": "success",
    "prompt_id": "...",
    "images": [
      {
        "filename": "output_00001_.png",
        "image": "base64_encoded_data...",
        "type": "output"
      }
    ],
    "image_count": 1
  }
}
```

### n8n에서 이미지 접근

```
이미지 배열: {{ $json.output.images }}
첫 번째 이미지 base64: {{ $json.output.images[0].image }}
파일명: {{ $json.output.images[0].filename }}
```

### JSON Body 주의사항

프롬프트에 줄바꿈이 포함된 경우 `\n`으로 이스케이프 필요:
```json
"value": "line1\nline2\nline3"
```

---

## 사용 예시

### 예시 1: 기본 워크플로우에서 Worker 생성

```
사용자: "my_workflow_api.json 파일로 RunPod worker 만들어줘"

AI 동작:
1. my_workflow_api.json 읽기
2. 노드 분석 → UNETLoader, VAELoader, CLIPLoader 감지
3. 모델 파일명 추출 → z_image_turbo_bf16.safetensors, ae.safetensors 등
4. 사용자에게 다운로드 URL 요청
5. 프로젝트 파일 생성
6. 빌드 안내 제공
```

### 예시 2: 커스텀 노드 포함

```
사용자: "ControlNet이 포함된 워크플로우로 worker 만들어줘"

AI 동작:
1. 워크플로우 분석 → ControlNetLoader 감지
2. ComfyUI-Advanced-ControlNet 커스텀 노드 추가 안내
3. ControlNet 모델 URL 요청
4. Dockerfile에 커스텀 노드 clone 추가
5. 프로젝트 생성
```

---

## 체크리스트

Worker 생성 시 확인 사항:

- [ ] 모든 모델 파일에 대한 다운로드 URL 확보
- [ ] 커스텀 노드 GitHub URL 확보
- [ ] Docker Hub 계정 준비
- [ ] RunPod API Key 준비
- [ ] 테스트용 프롬프트 준비

---

## 트러블슈팅

### 모델 다운로드 실패
- HuggingFace: `https://huggingface.co/{repo}/resolve/main/{path}`
- CivitAI: `https://civitai.com/api/download/models/{id}?token={token}`

### Cold Start 최적화
- Active Workers를 0으로 설정 (비용 절감)
- 첫 요청 시 1-2분 대기 예상

### 이미지 출력 없음
- SaveImage 노드가 워크플로우에 포함되어 있는지 확인
- `filename_prefix` 설정 확인
