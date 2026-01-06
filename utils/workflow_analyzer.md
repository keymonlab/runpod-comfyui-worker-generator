# ComfyUI Workflow Analyzer

워크플로우 JSON을 분석하여 필요한 정보를 추출하는 가이드입니다.

## 모델 로더 노드 타입과 추출 키

```
| Node Class Type         | Model Key        | ComfyUI Model Path            |
|-------------------------|------------------|-------------------------------|
| CheckpointLoaderSimple  | ckpt_name        | /comfyui/models/checkpoints/  |
| CheckpointLoader        | ckpt_name        | /comfyui/models/checkpoints/  |
| UNETLoader              | unet_name        | /comfyui/models/diffusion_models/ |
| VAELoader               | vae_name         | /comfyui/models/vae/          |
| CLIPLoader              | clip_name        | /comfyui/models/text_encoders/|
| DualCLIPLoader          | clip_name1/2     | /comfyui/models/text_encoders/|
| LoraLoader              | lora_name        | /comfyui/models/loras/        |
| LoraLoaderModelOnly     | lora_name        | /comfyui/models/loras/        |
| ControlNetLoader        | control_net_name | /comfyui/models/controlnet/   |
| UpscaleModelLoader      | model_name       | /comfyui/models/upscale_models/|
```

## 알려진 Custom Nodes 매핑

```
| Class Type                    | Custom Node Repository                              |
|-------------------------------|-----------------------------------------------------|
| PrimitiveStringMultiline      | ComfyUI-Custom-Scripts                              |
| StringConcatenate             | ComfyUI-Custom-Scripts                              |
| ShowText                      | ComfyUI-Custom-Scripts                              |
| IPAdapterApply                | ComfyUI_IPAdapter_plus                              |
| IPAdapterModelLoader          | ComfyUI_IPAdapter_plus                              |
| InstantIDFaceAnalysis         | ComfyUI-InstantID                                   |
| ApplyInstantID               | ComfyUI-InstantID                                   |
| AnimateDiffLoaderV1          | ComfyUI-AnimateDiff-Evolved                         |
| ADE_AnimateDiffLoaderWithContext | ComfyUI-AnimateDiff-Evolved                      |
| ControlNetApplyAdvanced       | ComfyUI-Advanced-ControlNet                        |
| ACN_AdvancedControlNetApply   | ComfyUI-Advanced-ControlNet                        |
| WAS_*                         | was-node-suite-comfyui                             |
| CR_*                          | ComfyUI_Comfyroll_CustomNodes                      |
| KSamplerAdvanced             | built-in (ComfyUI core)                             |
| ModelSamplingAuraFlow        | built-in (ComfyUI core, newer versions)             |
| EmptySD3LatentImage          | built-in (ComfyUI core)                             |
```

## 모델 다운로드 URL 패턴

### HuggingFace
```
https://huggingface.co/{org}/{repo}/resolve/main/{path}
```
예시:
```
https://huggingface.co/Comfy-Org/z_image_turbo/resolve/main/split_files/diffusion_models/z_image_turbo_bf16.safetensors
```

### CivitAI
```
https://civitai.com/api/download/models/{model_version_id}?token={api_token}
```
예시:
```
https://civitai.com/api/download/models/2465423?token=YOUR_TOKEN
```

### 직접 URL
일부 모델은 직접 URL 제공:
```
https://example.com/models/model.safetensors
```

## 워크플로우 분석 단계

### Step 1: JSON 파싱
```python
import json
with open('workflow_api.json', 'r') as f:
    workflow = json.load(f)
```

### Step 2: 노드 순회 및 모델 추출
```python
MODEL_LOADERS = {
    'CheckpointLoaderSimple': ('ckpt_name', 'checkpoints'),
    'UNETLoader': ('unet_name', 'diffusion_models'),
    'VAELoader': ('vae_name', 'vae'),
    'CLIPLoader': ('clip_name', 'text_encoders'),
    'LoraLoader': ('lora_name', 'loras'),
    'LoraLoaderModelOnly': ('lora_name', 'loras'),
    'ControlNetLoader': ('control_net_name', 'controlnet'),
}

models = {}
for node_id, node_data in workflow.items():
    class_type = node_data.get('class_type', '')
    if class_type in MODEL_LOADERS:
        key, folder = MODEL_LOADERS[class_type]
        model_name = node_data.get('inputs', {}).get(key)
        if model_name:
            if folder not in models:
                models[folder] = []
            models[folder].append(model_name)
```

### Step 3: Custom Nodes 감지
```python
BUILTIN_NODES = {
    'KSampler', 'KSamplerAdvanced', 'CheckpointLoaderSimple',
    'CLIPTextEncode', 'VAEDecode', 'VAEEncode', 'EmptyLatentImage',
    'SaveImage', 'PreviewImage', 'LoadImage', 'LoraLoader',
    'VAELoader', 'CLIPLoader', 'UNETLoader', 'EmptySD3LatentImage',
    'ConditioningZeroOut', 'ModelSamplingAuraFlow', 'LoraLoaderModelOnly',
    # ... 더 많은 built-in 노드들
}

custom_nodes = set()
for node_id, node_data in workflow.items():
    class_type = node_data.get('class_type', '')
    if class_type and class_type not in BUILTIN_NODES:
        custom_nodes.add(class_type)
```

### Step 4: Dockerfile 생성

모델 다운로드 섹션 생성:
```dockerfile
# Text Encoders
RUN mkdir -p /comfyui/models/text_encoders && \
    wget -O /comfyui/models/text_encoders/{filename} \
    "{download_url}"
```

Custom Nodes 섹션 생성:
```dockerfile
# Custom Nodes
WORKDIR /comfyui/custom_nodes
RUN git clone https://github.com/pythongosssss/ComfyUI-Custom-Scripts.git
```

## 검증 체크리스트

- [ ] 모든 모델 로더 노드 감지됨
- [ ] 각 모델에 대한 다운로드 URL 확보
- [ ] 비표준 노드에 대한 Custom Node 식별
- [ ] Custom Node GitHub URL 확보
- [ ] SaveImage 노드 존재 확인 (출력용)
