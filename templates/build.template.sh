#!/bin/bash
# {{WORKFLOW_NAME}} - Docker Build Script
# Bash Script for Linux/Mac

echo "============================================================"
echo "Docker Image Build Script"
echo "{{WORKFLOW_NAME}} - RunPod Serverless"
echo "============================================================"
echo ""

# 설정
IMAGE_NAME="{{IMAGE_NAME}}"
IMAGE_TAG="latest"

read -p "Docker Hub Username을 입력하세요: " DOCKERHUB_USERNAME

if [ -z "$DOCKERHUB_USERNAME" ]; then
    echo "Error: Docker Hub Username이 필요합니다!"
    exit 1
fi

FULL_IMAGE_NAME="${DOCKERHUB_USERNAME}/${IMAGE_NAME}:${IMAGE_TAG}"

echo ""
echo "빌드 정보:"
echo "Image Name: $FULL_IMAGE_NAME"
echo ""

# 1. Docker 실행 확인
echo "Step 1: Docker 실행 확인..."
if ! docker info > /dev/null 2>&1; then
    echo "Error: Docker가 실행되고 있지 않습니다!"
    exit 1
fi
echo "Docker 실행 중"
echo ""

# 2. Docker Hub 로그인
echo "Step 2: Docker Hub 로그인..."
echo "(이미 로그인되어 있다면 Enter를 누르세요)"
docker login
if [ $? -ne 0 ]; then
    echo "Error: Docker Hub 로그인 실패!"
    exit 1
fi
echo "로그인 성공"
echo ""

# 3. Docker 이미지 빌드
echo "Step 3: Docker 이미지 빌드 중..."
echo "경고: 이 과정은 시간이 오래 걸릴 수 있습니다 (모델 다운로드 포함)"
echo ""

docker build -t "$FULL_IMAGE_NAME" .

if [ $? -ne 0 ]; then
    echo ""
    echo "Error: Docker 이미지 빌드 실패!"
    exit 1
fi

echo ""
echo "빌드 성공!"
echo ""

# 4. 이미지 크기 확인
echo "Step 4: 이미지 정보..."
docker images "$FULL_IMAGE_NAME"
echo ""

# 5. Docker Hub에 푸시
echo "Step 5: Docker Hub에 푸시..."
echo "경고: 이미지 크기가 크므로 업로드에 시간이 걸릴 수 있습니다"
echo ""

read -p "Docker Hub에 푸시하시겠습니까? (y/N): " push
if [ "$push" = "y" ] || [ "$push" = "Y" ]; then
    docker push "$FULL_IMAGE_NAME"

    if [ $? -ne 0 ]; then
        echo ""
        echo "Error: Docker Hub 푸시 실패!"
        exit 1
    fi

    echo ""
    echo "푸시 성공!"
    echo ""

    # 6. 완료 및 다음 단계 안내
    echo "============================================================"
    echo "빌드 및 푸시 완료!"
    echo "============================================================"
    echo ""
    echo "다음 단계:"
    echo ""
    echo "1. RunPod 웹사이트 접속:"
    echo "   https://www.runpod.io/console/serverless"
    echo ""
    echo "2. Template 생성:"
    echo "   - Templates > New Template"
    echo "   - Container Image: $FULL_IMAGE_NAME"
    echo "   - Container Disk: 20 GB"
    echo ""
    echo "3. Endpoint 생성:"
    echo "   - Endpoints > New Endpoint"
    echo "   - Select Template: {{WORKFLOW_NAME}}"
    echo "   - GPU Type: RTX 4090 (권장)"
    echo "   - Active Workers: 0"
    echo "   - Max Workers: 3"
    echo ""
    echo "4. 테스트:"
    echo "   python test_api.py"
    echo ""
else
    echo ""
    echo "푸시를 건너뛰었습니다."
    echo ""
    echo "나중에 푸시하려면:"
    echo "   docker push $FULL_IMAGE_NAME"
    echo ""
fi

echo "============================================================"
