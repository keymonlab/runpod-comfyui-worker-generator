# {{WORKFLOW_NAME}} - Docker Build Script
# PowerShell Script

Write-Host "=" -NoNewline -ForegroundColor Cyan
Write-Host ("=" * 58) -ForegroundColor Cyan
Write-Host "Docker Image Build Script" -ForegroundColor Cyan
Write-Host "{{WORKFLOW_NAME}} - RunPod Serverless" -ForegroundColor Cyan
Write-Host "=" -NoNewline -ForegroundColor Cyan
Write-Host ("=" * 58) -ForegroundColor Cyan
Write-Host ""

# 설정
$IMAGE_NAME = "{{IMAGE_NAME}}"
$IMAGE_TAG = "latest"
$DOCKERHUB_USERNAME = Read-Host "Docker Hub Username을 입력하세요"

if ([string]::IsNullOrWhiteSpace($DOCKERHUB_USERNAME)) {
    Write-Host "Docker Hub Username이 필요합니다!" -ForegroundColor Red
    exit 1
}

$FULL_IMAGE_NAME = "${DOCKERHUB_USERNAME}/${IMAGE_NAME}:${IMAGE_TAG}"

Write-Host ""
Write-Host "빌드 정보:" -ForegroundColor Yellow
Write-Host "Image Name: $FULL_IMAGE_NAME" -ForegroundColor White
Write-Host ""

# 1. Docker 실행 확인
Write-Host "Step 1: Docker 실행 확인..." -ForegroundColor Cyan
docker info | Out-Null
if ($LASTEXITCODE -ne 0) {
    Write-Host "Docker가 실행되고 있지 않습니다!" -ForegroundColor Red
    exit 1
}

Write-Host "Docker 실행 중" -ForegroundColor Green
Write-Host ""

# 2. Docker Hub 로그인
Write-Host "Step 2: Docker Hub 로그인..." -ForegroundColor Cyan
Write-Host "(이미 로그인되어 있다면 Enter를 누르세요)" -ForegroundColor Yellow
docker login
if ($LASTEXITCODE -ne 0) {
    Write-Host "Docker Hub 로그인 실패!" -ForegroundColor Red
    exit 1
}
Write-Host "로그인 성공" -ForegroundColor Green
Write-Host ""

# 3. Docker 이미지 빌드
Write-Host "Step 3: Docker 이미지 빌드 중..." -ForegroundColor Cyan
Write-Host "경고: 이 과정은 시간이 오래 걸릴 수 있습니다 (모델 다운로드 포함)" -ForegroundColor Yellow
Write-Host ""

docker build -t $FULL_IMAGE_NAME .

if ($LASTEXITCODE -ne 0) {
    Write-Host ""
    Write-Host "Docker 이미지 빌드 실패!" -ForegroundColor Red
    exit 1
}

Write-Host ""
Write-Host "빌드 성공!" -ForegroundColor Green
Write-Host ""

# 4. 이미지 크기 확인
Write-Host "Step 4: 이미지 정보..." -ForegroundColor Cyan
docker images $FULL_IMAGE_NAME
Write-Host ""

# 5. Docker Hub에 푸시
Write-Host "Step 5: Docker Hub에 푸시..." -ForegroundColor Cyan
Write-Host "경고: 이미지 크기가 크므로 업로드에 시간이 걸릴 수 있습니다" -ForegroundColor Yellow
Write-Host ""

$push = Read-Host "Docker Hub에 푸시하시겠습니까? (y/N)"
if ($push -eq "y" -or $push -eq "Y") {
    docker push $FULL_IMAGE_NAME

    if ($LASTEXITCODE -ne 0) {
        Write-Host ""
        Write-Host "Docker Hub 푸시 실패!" -ForegroundColor Red
        exit 1
    }

    Write-Host ""
    Write-Host "푸시 성공!" -ForegroundColor Green
    Write-Host ""

    # 6. 완료 및 다음 단계 안내
    Write-Host "=" -NoNewline -ForegroundColor Green
    Write-Host ("=" * 58) -ForegroundColor Green
    Write-Host "빌드 및 푸시 완료!" -ForegroundColor Green
    Write-Host "=" -NoNewline -ForegroundColor Green
    Write-Host ("=" * 58) -ForegroundColor Green
    Write-Host ""
    Write-Host "다음 단계:" -ForegroundColor Yellow
    Write-Host ""
    Write-Host "1. RunPod 웹사이트 접속:" -ForegroundColor White
    Write-Host "   https://www.runpod.io/console/serverless" -ForegroundColor Cyan
    Write-Host ""
    Write-Host "2. Template 생성:" -ForegroundColor White
    Write-Host "   - Templates > New Template" -ForegroundColor White
    Write-Host "   - Container Image: $FULL_IMAGE_NAME" -ForegroundColor Cyan
    Write-Host "   - Container Disk: 20 GB" -ForegroundColor White
    Write-Host ""
    Write-Host "3. Endpoint 생성:" -ForegroundColor White
    Write-Host "   - Endpoints > New Endpoint" -ForegroundColor White
    Write-Host "   - Select Template: {{WORKFLOW_NAME}}" -ForegroundColor White
    Write-Host "   - GPU Type: RTX 4090 (권장)" -ForegroundColor White
    Write-Host "   - Active Workers: 0" -ForegroundColor White
    Write-Host "   - Max Workers: 3" -ForegroundColor White
    Write-Host ""
    Write-Host "4. 테스트:" -ForegroundColor White
    Write-Host "   python test_api.py" -ForegroundColor Cyan
    Write-Host ""
} else {
    Write-Host ""
    Write-Host "푸시를 건너뛰었습니다." -ForegroundColor Yellow
    Write-Host ""
    Write-Host "나중에 푸시하려면:" -ForegroundColor White
    Write-Host "   docker push $FULL_IMAGE_NAME" -ForegroundColor Cyan
    Write-Host ""
}

Write-Host "=" -NoNewline -ForegroundColor Cyan
Write-Host ("=" * 58) -ForegroundColor Cyan
