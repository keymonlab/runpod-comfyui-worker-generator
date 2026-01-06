#!/usr/bin/env python3
"""
RunPod Serverless Handler for ComfyUI
{{WORKFLOW_NAME}}
"""

import runpod
import json
import urllib.request
import urllib.parse
import time
import base64
import subprocess
import os


# ComfyUI API 설정
COMFY_HOST = "127.0.0.1:8188"
COMFY_URL = f"http://{COMFY_HOST}"


def start_comfyui():
    """ComfyUI 서버 시작"""
    print("Starting ComfyUI server...")

    # ComfyUI 서버를 백그라운드에서 시작
    process = subprocess.Popen(
        ["python", "/comfyui/main.py", "--listen", "127.0.0.1", "--port", "8188"],
        stdout=subprocess.PIPE,
        stderr=subprocess.PIPE,
        cwd="/comfyui"
    )

    # 서버가 준비될 때까지 대기
    max_retries = 30
    for i in range(max_retries):
        try:
            urllib.request.urlopen(f"{COMFY_URL}/system_stats", timeout=1)
            print("ComfyUI server is ready!")
            return process
        except:
            if i < max_retries - 1:
                print(f"Waiting for ComfyUI server... ({i+1}/{max_retries})")
                time.sleep(2)
            else:
                raise RuntimeError("ComfyUI server failed to start")


def queue_workflow(workflow):
    """ComfyUI에 워크플로우 큐에 추가"""
    data = json.dumps({"prompt": workflow}).encode('utf-8')
    req = urllib.request.Request(f"{COMFY_URL}/prompt", data=data)
    req.add_header('Content-Type', 'application/json')

    with urllib.request.urlopen(req) as response:
        result = json.loads(response.read())
        return result['prompt_id']


def get_history(prompt_id):
    """프롬프트 ID의 실행 히스토리 조회"""
    with urllib.request.urlopen(f"{COMFY_URL}/history/{prompt_id}") as response:
        history = json.loads(response.read())
        return history.get(prompt_id)


def get_images(prompt_id, allow_preview=False):
    """생성된 이미지들을 base64로 인코딩하여 반환"""
    history = get_history(prompt_id)
    images = []

    if history and 'outputs' in history:
        for node_id, node_output in history['outputs'].items():
            if 'images' in node_output:
                for image in node_output['images']:
                    # 프리뷰 이미지 필터링
                    if allow_preview or image.get('type') != 'temp':
                        # 이미지 다운로드
                        url = f"{COMFY_URL}/view"
                        params = {
                            'filename': image['filename'],
                            'subfolder': image.get('subfolder', ''),
                            'type': image.get('type', 'output')
                        }
                        url_with_params = f"{url}?{urllib.parse.urlencode(params)}"

                        with urllib.request.urlopen(url_with_params) as response:
                            image_data = response.read()
                            # base64 인코딩
                            image_base64 = base64.b64encode(image_data).decode('utf-8')
                            images.append({
                                'filename': image['filename'],
                                'image': image_base64,
                                'type': image.get('type', 'output')
                            })
                            print(f"Captured image: {image['filename']}")

    return images


def wait_for_completion(prompt_id, timeout=300):
    """워크플로우 완료 대기"""
    start_time = time.time()

    while True:
        # 타임아웃 체크
        if time.time() - start_time > timeout:
            raise TimeoutError(f"Workflow timed out after {timeout} seconds")

        history = get_history(prompt_id)

        # 완료 확인
        if history is not None:
            return history

        # 1초 대기
        time.sleep(1)


def handler(job):
    """
    RunPod Serverless Handler

    Args:
        job: RunPod job object
            - job["input"]["workflow"]: ComfyUI workflow JSON (필수)
            - job["input"]["timeout"]: 최대 실행 시간 (선택, 기본 300초)

    Returns:
        결과 딕셔너리
    """
    job_input = job["input"]

    # 입력 검증
    workflow = job_input.get('workflow') or job_input.get('prompt')

    if not workflow:
        return {
            "error": "Missing required parameter: 'workflow' or 'prompt'"
        }

    # 타임아웃 설정
    timeout = job_input.get('timeout', 300)

    try:
        # 워크플로우 실행
        prompt_id = queue_workflow(workflow)

        # 완료 대기
        wait_for_completion(prompt_id, timeout)

        # 이미지 추출
        images = get_images(prompt_id, allow_preview=False)

        # 결과 반환
        return {
            "status": "success",
            "prompt_id": prompt_id,
            "images": images,
            "image_count": len(images)
        }

    except TimeoutError as e:
        return {
            "status": "error",
            "error": str(e)
        }
    except Exception as e:
        return {
            "status": "error",
            "error": f"Workflow execution failed: {str(e)}"
        }


# ComfyUI 서버 시작 (전역으로 한 번만 실행)
print("=" * 60)
print("{{WORKFLOW_NAME}} - RunPod Serverless Worker")
print("=" * 60)

comfyui_process = start_comfyui()

# RunPod Serverless 시작
print("Starting RunPod Serverless handler...")
runpod.serverless.start({"handler": handler})
