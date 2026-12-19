# Kkamagwi (까마귀 번역기 for macOS)

가볍고 빠른 macOS 네이티브 메뉴 막대 팝업 번역기입니다. (macOS 13.0+ · Apple Silicon & Intel Universal)

A lightweight, native macOS menu bar popup translator inspired by Crow Translate.

## 주요 기능 / Features

- **마우스 커서 근처 미니 팝업 (`400 × 310`)**: 번역 실행 시 현재 마우스 커서 바로 옆에 뜹니다.
- **`⌘C` 두 번 빠르게 누르기 (`⌘C × 2`)**: 별도 권한이나 단축키 충돌 없이 어떤 앱에서나 즉시 번역합니다.
- **PopClip 연동 (`Kkamagwi.popclipext` 포함)**: 텍스트 드래그 → PopClip 아이콘 클릭 한 번으로 즉시 번역 (`kkamagwi://translate?text=...`).
- **화면 영역 캡처 OCR 번역 (`⌃⇧O`)**: macOS 내장 Apple Vision OCR로 이미지·PDF·영상 속 글자를 추출해 바로 번역합니다.
- **전역 단축키**:
  - `⌘C` × 2 : 복사한 문장 즉시 번역
  - `⌃⇧E` : 선택한 텍스트 / 클립보드 번역
  - `⌃⇧O` : 화면 영역 캡처 OCR 번역
  - `⌃⇧C` : 번역 창 열기 / 닫기
  - `⌘↩` : 번역 실행
- **다중 번역 엔진 + 사용자 API 키 지원 (`⚙️` 설정)**:
  - **무료 기본**: API 키 없이 바로 사용 (Google 3중 자동 폴백 + 캐시)
  - **DeepL API**: Free(`:fx`) 및 Pro 키 자동 구분 지원
  - **Google Gemini API**: 모델명 커스텀 가능 (`gemini-2.5-flash` 등)
  - **OpenAI API**: 모델명 및 호환 엔드포인트 URL 설정 가능 (`gpt-4o-mini` 등)
  - API 오류 시 무료 기본 엔진으로 자동 대체 옵션 지원
- **자동 한 ⇄ 영 판별 + TTS 음성 읽기(🔊)**

## 설치 방법 / Installation

1. Releases에서 **`Kkamagwi-1.1.0-universal.dmg`** 를 다운로드해 열고 **`Kkamagwi.app`** 을 `Applications` 폴더로 드래그합니다.
2. *(선택)* PopClip 사용자는 함께 배포된 **`Kkamagwi.popclipext.zip`** 압축을 풀고 `Kkamagwi.popclipext`를 더블 클릭해 설치하세요.

### 최초 실행 시 "확인되지 않은 개발자" / "손상됨" 경고가 뜰 때
Apple 유료 공증(Notarization)이 없는 오픈소스 빌드이므로, 터미널에서 아래 명령을 한 번 실행하면 바로 열립니다:

```bash
xattr -cr /Applications/Kkamagwi.app
```

*(또는 앱을 우클릭 → **열기**)*

## 직접 빌드하기 / Build from Source

Xcode Command Line Tools만 있으면 별도 의존성 없이 바로 Universal Binary(`.app` + `.dmg`)를 빌드할 수 있습니다:

```bash
./scripts/build.sh
```

결과물은 `dist/Kkamagwi-1.1.0-universal.dmg`에 생성됩니다.

## License

MIT License — see [LICENSE](LICENSE).
