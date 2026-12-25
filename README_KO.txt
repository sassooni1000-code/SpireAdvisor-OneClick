SpireAdvisor 원클릭 설치기 (Windows 10/11)
==========================================
1. ZIP을 전체 압축 해제합니다. 게임을 종료합니다.
2. INSTALL.cmd 더블클릭. Steam 경로가 탐지되지 않으면 게임 폴더를 입력합니다.
3. 완료 후 Steam에서 게임 실행 → 설정 > Mods > SpireAdvisor 활성화 → 필요 시 재시작.
4. 첫 실행에서 원본 모드가 Python/Torch 서버를 자동 설치합니다. 네트워크에 따라 수 분 이상 소요됩니다.
5. F11 설정, F6 추천 강조, F8 HUD, F9 한 행동 실행(설정에서 활성화), F10 자동 플레이.

설치 내용: 공식 SpireAdvisor v1.9.0 (게임 v0.115.0) 및 SpireNet v2.2 일반 A10 6캐릭터 모델.
모델의 학습 버전은 v0.114.0이며 제작자가 v0.115.0 호환을 명시했습니다.
드레드 전용 모델은 포함하지 않습니다. 새 AIow는 아래 창작마당 링크에서 별도로 구독할 수 있습니다.
AIow와 SpireAdvisor는 한 번에 하나만 활성화하는 것이 좋습니다.

안전: 다운로드는 원본 GitHub 두 릴리스만 사용하며 공개 SHA-256과 파일별 해시를 검증합니다.
설치기 자체는 관리자 권한을 요구하지 않고 세이브를 수정하지 않습니다.
원본 모드는 첫 실행 시 별도의 Python/Torch 설치를 수행합니다.
기존 SpireAdvisor 모드 폴더는 게임 폴더 안 SpireAdvisor-backup-* 으로 이동해 보관합니다.
기존 공유 모델의 교체본은 %LOCALAPPDATA%\SpireAdvisor-OneClick\backup-* 에 보관합니다.
공유 모델 외에 수동 설치 경로에도 동일한 모델을 복사하므로 약 1GB 추가 공간이 사용됩니다.
캐시, 압축 해제, 모델 복사, 추론 서버 설치를 고려해 여유 공간 5GB 이상을 권장합니다.
기존 창작마당 SpireAdvisor가 발견되면 중복 설치를 방지하기 위해 중단합니다.
다른 모드와의 충돌 여부는 실제 플레이에서 확인해야 합니다.
이 설치기는 Windows 및 게임 환경에서 실제 실행 검증하지 못했습니다.
실패 로그: %LOCALAPPDATA%\SpireAdvisor-OneClick\install-*.log

공식 배포:
https://github.com/YuuLuo/spire-advisor/releases/tag/v1.9.0
https://github.com/YuuLuo/spirenet/releases/tag/v2.2
AIow (별도 선택): https://steamcommunity.com/sharedfiles/filedetails/?id=3856723951
BaseLib (AIow 의존성): https://steamcommunity.com/sharedfiles/filedetails/?id=3737335127
AIow는 기본적으로 익명 실행 요약을 보내므로 원하지 않으면 설정 > AIow > Share anonymous data를 끄세요.
