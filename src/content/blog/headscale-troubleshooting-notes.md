---
title: 'Headscale 트러블슈팅 노트'
description: '실패 로그 중심으로 원인과 수정 포인트를 정리한 시행착오 기록.'
pubDate: '2026-04-30'
---

`~/my-headscale/TROUBLESHOOTING.md`를 참고해, 실제로 많이 만나는 장애 상황을 정리했습니다.

## 1) unknown command "headscale"

원인은 명령 중복입니다. ENTRYPOINT가 이미 `/ko-app/headscale`인 상태에서
`headscale serve`를 또 붙이면 실패합니다.

해결은 `serve --config ...` 형태로 인자를 맞추는 것입니다.

## 2) invalid database type

주요 원인은 두 가지였습니다.

- `--config` 플래그 누락
- 구버전 `config.yaml` 형식 사용

최신 버전에서는 `database.type`, `database.sqlite.path`, `noise.private_key_path` 구조를 따라야 정상 동작합니다.

## 3) distroless 이미지에서 RUN 실패

`headscale/headscale:stable`은 쉘이 없어 `RUN`을 쓸 수 없습니다.
Dockerfile은 `COPY` 중심으로 단순화해야 합니다.

## 4) SQLite schema failed to validate

기존 볼륨에 남아 있던 구버전 DB 스키마와 최신 버전이 충돌한 사례입니다.
머신 중지 -> 볼륨 삭제 -> 새 볼륨 생성 -> 재배포 순서로 복구할 수 있습니다.

장애는 대부분 "명령 인자", "설정 스키마", "볼륨 상태"에서 시작된다는 점을 기억하면 복구 속도가 빨라집니다.
