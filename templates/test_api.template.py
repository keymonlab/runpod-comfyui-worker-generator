"""
RunPod API Test Script
{{WORKFLOW_NAME}}
"""

import requests
import json
import time

# API 설정 - 여기에 실제 값을 입력하세요
RUNPOD_API_KEY = "YOUR_RUNPOD_API_KEY"
RUNPOD_ENDPOINT_ID = "YOUR_ENDPOINT_ID"

# API URL
API_URL = f"https://api.runpod.ai/v2/{RUNPOD_ENDPOINT_ID}"

# 헤더
headers = {
    "Authorization": f"Bearer {RUNPOD_API_KEY}",
    "Content-Type": "application/json"
}


def test_workflow():
    """워크플로우 테스트"""

    print("=" * 60)
    print("RunPod API Test - {{WORKFLOW_NAME}}")
    print("=" * 60)

    # 설정 확인
    if RUNPOD_API_KEY == "YOUR_RUNPOD_API_KEY":
        print("Error: RUNPOD_API_KEY를 설정해주세요!")
        return

    if RUNPOD_ENDPOINT_ID == "YOUR_ENDPOINT_ID":
        print("Error: RUNPOD_ENDPOINT_ID를 설정해주세요!")
        return

    # test_input.json 로드
    try:
        with open('test_input.json', 'r', encoding='utf-8') as f:
            payload = json.load(f)
        print("test_input.json 로드 완료")
    except FileNotFoundError:
        print("Error: test_input.json 파일을 찾을 수 없습니다!")
        return
    except json.JSONDecodeError as e:
        print(f"Error: JSON 파싱 에러: {e}")
        return

    print(f"\n요청 전송 중...")
    print(f"Endpoint: {RUNPOD_ENDPOINT_ID}")

    try:
        # 1. 작업 제출
        response = requests.post(
            f"{API_URL}/run",
            headers=headers,
            json=payload
        )

        response.raise_for_status()
        result = response.json()

        job_id = result.get("id")
        print(f"Job 생성 완료!")
        print(f"Job ID: {job_id}")

        # 2. 상태 확인
        print(f"\n작업 상태 확인 중...")

        max_wait = 300  # 최대 5분 대기
        start_time = time.time()

        while True:
            if time.time() - start_time > max_wait:
                print(f"Timeout: {max_wait}초 초과")
                break

            status_response = requests.get(
                f"{API_URL}/status/{job_id}",
                headers=headers
            )

            status_response.raise_for_status()
            status_data = status_response.json()

            job_status = status_data.get("status")
            print(f"상태: {job_status}")

            if job_status == "COMPLETED":
                print(f"\n작업 완료!")

                output = status_data.get("output", {})

                if output.get("status") == "success":
                    images = output.get("images", [])
                    print(f"생성된 이미지 수: {len(images)}")

                    # 이미지 저장
                    if images:
                        import base64

                        for i, img_data in enumerate(images):
                            if isinstance(img_data, dict) and 'image' in img_data:
                                filename = f"output_{i}_{img_data.get('filename', 'image.png')}"
                                image_base64 = img_data['image']
                                image_bytes = base64.b64decode(image_base64)

                                with open(filename, 'wb') as f:
                                    f.write(image_bytes)

                                print(f"저장됨: {filename} ({len(image_bytes)} bytes)")
                            else:
                                print(f"이미지 {i}: 잘못된 형식")
                    else:
                        print("생성된 이미지가 없습니다")
                else:
                    print(f"Error: {output.get('error')}")

                break

            elif job_status == "FAILED":
                print(f"\n작업 실패!")
                print(f"Error: {status_data.get('error')}")
                break

            elif job_status == "IN_QUEUE":
                print("대기 중... (Cold start일 수 있습니다)")

            elif job_status == "IN_PROGRESS":
                print("실행 중...")

            time.sleep(3)

        print("\n" + "=" * 60)
        print("테스트 완료!")
        print("=" * 60)

    except requests.exceptions.HTTPError as e:
        print(f"\nHTTP Error: {e}")
        print(f"Response: {e.response.text}")
    except Exception as e:
        print(f"\nError: {str(e)}")


if __name__ == "__main__":
    test_workflow()
