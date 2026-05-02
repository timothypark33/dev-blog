---
title: 'Headscale on Fly.io 설정 요약'
description: '실제 설정 파일 기준으로 배포 구조를 빠르게 재현할 수 있게 정리했다.'
pubDate: '2026-05-01'
---

`~/my-headscale/SETUP.md`를 바탕으로, Headscale를 Fly.io에 올릴 때 필요한 최소 구성을 정리해봤습니다.

## 프로젝트 구성

- `Dockerfile`
- `config.yaml`
- `fly.toml`

핵심은 `config.yaml`의 database/noise/derp 구성을 최신 스키마에 맞추는 것입니다.

## 배포 체크포인트

1. 볼륨 생성
2. `fly deploy`
3. user 생성 + pre-auth key 발급
4. 클라이언트 등록 후 노드 확인

특히 `headscale/headscale:stable` 이미지는 distroless 특성이 있어 Dockerfile에서 `RUN` 명령을 쓰지 않는 점이 중요했습니다.

## 운영 팁

문서에서는 서버를 항상 켜두는 방식보다, 필요한 순간에만 켜는 운영 방식을 강조합니다.
이 방식은 노출 시간을 줄여 보안 측면에서 유리합니다.
