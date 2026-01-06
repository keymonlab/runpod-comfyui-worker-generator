# RunPod ComfyUI Worker Generator

ComfyUI 워크플로우 JSON 파일을 분석하여 RunPod Serverless Worker 프로젝트를 자동 생성합니다.

## 사용법

```
/generate-worker [workflow_json_path] [project_name]
```

## 파라미터

- `workflow_json_path`: ComfyUI에서 export한 API 형식 JSON 파일 경로
- `project_name`: 생성할 프로젝트 이름 (옵션)

## 실행 지시사항

사용자가 이 명령을 실행하면:

1. **워크플로우 JSON 파일 읽기 및 분석**
   - 파일이 제공되지 않으면 사용자에게 경로 요청
   - JSON 유효성 검증
   - 사용된 노드 타입 추출

2. **모델 정보 자동 감지**
   워크플로우에서 다음 노드 타입을 찾아 모델 정보 추출:
   - `CheckpointLoaderSimple`, `CheckpointLoader` → checkpoints
   - `UNETLoader` → diffusion_models
   - `VAELoader` → vae
   - `CLIPLoader` → text_encoders/clip
   - `LoraLoader`, `LoraLoaderModelOnly` → loras
   - `ControlNetLoader` → controlnet

3. **Custom Nodes 감지**
   표준 ComfyUI 노드가 아닌 class_type 감지:
   - `PrimitiveStringMultiline` → ComfyUI-Custom-Scripts
   - `StringConcatenate` → ComfyUI-Custom-Scripts
   - `ModelSamplingAuraFlow` → ComfyUI (built-in for newer versions)
   - 기타 비표준 노드 → 사용자에게 GitHub URL 요청

4. **모델 다운로드 URL 수집**
   감지된 각 모델에 대해:
   - HuggingFace URL 또는
   - CivitAI URL (토큰 포함) 또는
   - 직접 다운로드 URL
   사용자에게 확인 요청

5. **프로젝트 파일 생성**
   다음 파일들을 자동 생성:
   - `Dockerfile` - 모델 다운로드 및 환경 설정
   - `rp_handler.py` - RunPod Serverless 핸들러
   - `requirements.txt` - Python 의존성
   - `test_input.json` - 워크플로우 기반 테스트 입력
   - `test_api.py` - API 테스트 스크립트
   - `.dockerignore` - Docker 빌드 최적화
   - `.gitignore` - Git 설정
   - `build.ps1` - Windows 빌드 스크립트
   - `build.sh` - Linux/Mac 빌드 스크립트
   - `README.md` - 프로젝트 문서

6. **검증 및 안내**
   - 생성된 파일 목록 출력
   - 빌드 및 배포 단계 안내
   - n8n 연동 가이드 제공

## 생성 파일 템플릿 위치

templates/ 디렉토리의 파일들을 기반으로 생성:
- `templates/Dockerfile.template`
- `templates/rp_handler.template.py`
- `templates/test_api.template.py`
- `templates/build.template.ps1`
- `templates/build.template.sh`

## 예시

```
/generate-worker ./my_workflow_api.json my-image-generator
```

결과:
```
my-image-generator/
├── Dockerfile
├── rp_handler.py
├── requirements.txt
├── test_input.json
├── test_api.py
├── build.ps1
├── build.sh
├── .dockerignore
├── .gitignore
└── README.md
```
