# rattle-bootstrap

Anthropic 의 [Rattle](https://github.com/anthropics/rattle) 컴파일러를 공식 소스에서 한 번 빌드하고, 그 결과를 다른 빌드와 비교할 수 있는 패키지로 만드는 저장소다. 공식 소스는 고치지 않고 공식 `bootstrap.sh` 를 그대로 돌린다.

| 파일 | 하는 일 |
|---|---|
| `.github/workflows/probe.yml` | GitHub 의 러너가 배정되는지, 프로세서의 종류와 코어 수가 무엇인지 확인한다 |
| `.github/workflows/bootstrap.yml` | 공식 커밋을 받아 트리 id 를 확인하고 컴파일러를 빌드해 릴리스 `reference-9493ee9075` 를 만든다. 약 4시간 걸린다 |
| `pack.sh` | 빌드의 결과로 참조 패키지를 만든다 |
| `.github/workflows/answers-mir.yml` | 공식 무작위 프로그램 생성기 (`compiler/backend/codegen/baseline/tests/fuzz`) 의 프로그램을 공식 컴파일러로 컴파일해 돌리고, 시드마다의 답을 릴리스 `answers-mir-9493ee9075` 에 올린다. 공식 해석기와 다른 프로그램이 있으면 실패한다 |
| `answers.sh`, `answers.py` | 참조 패키지의 컴파일러로 그 생성기를 컴파일하고, 시드마다 출력의 SHA-256 앞 8바이트와 종료 상태 1바이트를 쓴다 |
| `.github/workflows/answers-suite.yml` | 공식 테스트를 Bazel 없이 공식 컴파일러로 돌린다. 작업 넷이 나눠 돌고, 하나라도 실패하거나 일부러 바꾼 기대 출력을 알아채지 못하면 실패한다. 다른 작업은 스크립트가 찾은 테스트의 목록을 `bazel query` 의 것과 비교한다 |
| `check_programs.py` | 공식 `BUILD.bazel` 을 읽어 테스트를 돌리는 스크립트. `openrattleorg/rattle` 의 `rattle/bootstrap/macos/check_programs.py` (커밋 `7527ef25f3069820cd50935c19c8e32686b2ed33`, Apache-2.0) 를 고친 것이다 |

- 공식 커밋: `3237c1496bb7566637d2bacf51c67d8c984d4e56`, 트리: `9493ee9075eac51400db09d3dbdb5c37357a0a0f`
- 패키지의 내용: 컴파일러 `rattle`, 2단계와 5단계의 산출물 (`stage2/`, `stage5/`), 증명 검사기의 실행 파일 `image`, 빌드 중에 만들어진 소스 (`generated/`, `call-table/`), 공식 테스트 프로그램 26개의 중간 형식 (`first_programs/`), 모든 파일의 해시 `SHA256SUMS`
- 확인하는 방법: 패키지를 풀고 그 폴더에서 `sha256sum --check SHA256SUMS`

공식 소스와 그 빌드 결과의 라이선스는 Apache-2.0 이고 (`LICENSE`), 함께 들어 있는 다른 프로젝트의 고지는 `NOTICE` 와 공식 저장소에 있다. Anthropic 이 만들거나 보증하는 저장소가 아니다.
