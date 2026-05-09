# Claude Codex Usage Menubar

A macOS menubar app that displays real-time usage for **Claude** (claude.ai) and **Codex** (OpenAI) rate limits — right from your menu bar.

![macOS 13+](https://img.shields.io/badge/macOS-13%2B-blue) ![Swift](https://img.shields.io/badge/Swift-5.9-orange)

---

## Features

- 📊 Live usage bars for Claude and Codex in the menu bar
- 🔔 Visual warning when usage reaches 70% (orange) or 90% (red)
- ⚙️ Per-service toggles — show only what you need
- 🎨 Customizable bar colors for each service
- 🔄 Auto-refresh every 60 seconds + instant detection when Codex logs in

---

## Supported Metrics

| Service | Metric |
|---------|--------|
| Claude | 5-hour limit |
| Claude | Weekly · All models |
| Claude | Weekly · Claude Design (Opus) |
| Codex | 5-hour limit |
| Codex | Weekly limit |

---

## Requirements

- macOS 13 Ventura or later
- A [claude.ai](https://claude.ai) account (for Claude usage)
- [Codex CLI](https://github.com/openai/codex) installed and logged in (for Codex usage)

---

## Installation

### Build from source

```bash
git clone https://github.com/public-afant/claude-codex-usage-menubar.git
cd claude-codex-usage-menubar
bash build.sh
open "Claude Codex Usage.app"
```

> Requires Swift 5.9+ (comes with Xcode or the Swift toolchain)

---

## Usage

### Connecting Claude

1. Click the menu bar icon → Settings open automatically when not connected
2. In the **Claude** section, click **Connect**
3. Sign in with your email at claude.ai (Google login is not supported)
4. The app detects login automatically and starts showing your usage

### Connecting Codex

1. Open Settings from the menu bar
2. In the **Codex** section, click **Connect**
3. A Terminal window opens and runs `codex login`
4. Complete the login — the app detects it automatically

### Settings

- **Enable/Disable** each service with the toggle (only available when connected)
- **Bar colors** can be customized per service
- **Show/hide** individual metrics using the checkboxes

### Menu bar icon states

| State | Meaning |
|-------|---------|
| Colored bars | Connected and showing usage |
| `!` with border | No service connected — click to open Settings |
| Dim dot | Loading |

---

## Privacy

- No data is sent to any third-party server
- Claude login uses an embedded WebView with your existing browser session
- Codex tokens are read locally from `~/.codex/auth.json`

---

---

# Claude Codex Usage Menubar (한국어)

Claude(claude.ai)와 Codex(OpenAI)의 사용량 제한을 macOS 메뉴바에서 실시간으로 확인할 수 있는 앱입니다.

---

## 기능

- 📊 메뉴바에 Claude, Codex 사용량 막대 실시간 표시
- 🔔 사용량 70%(주황), 90%(빨강) 도달 시 시각적 경고
- ⚙️ 서비스별 개별 항목 표시/숨김 설정
- 🎨 서비스별 막대 색상 커스터마이징
- 🔄 60초마다 자동 갱신 + Codex 로그인 즉시 감지

---

## 지원 항목

| 서비스 | 항목 |
|--------|------|
| Claude | 5시간 제한 |
| Claude | 주간 · 전체 모델 |
| Claude | 주간 · Claude Design (Opus) |
| Codex | 5시간 제한 |
| Codex | 주간 제한 |

---

## 요구 사항

- macOS 13 Ventura 이상
- [claude.ai](https://claude.ai) 계정 (Claude 사용량 확인 시)
- [Codex CLI](https://github.com/openai/codex) 설치 및 로그인 (Codex 사용량 확인 시)

---

## 설치

### 소스에서 빌드

```bash
git clone https://github.com/public-afant/claude-codex-usage-menubar.git
cd claude-codex-usage-menubar
bash build.sh
open "Claude Codex Usage.app"
```

> Swift 5.9 이상 필요 (Xcode 또는 Swift 툴체인 설치 필요)

---

## 사용법

### Claude 연결

1. 메뉴바 아이콘 클릭 → 미연결 상태면 설정창이 자동으로 열립니다
2. **Claude** 섹션에서 **연결** 버튼 클릭
3. claude.ai에서 이메일로 로그인 (Google 로그인 미지원)
4. 로그인 완료 시 앱이 자동으로 감지하여 사용량 표시

### Codex 연결

1. 메뉴바에서 설정 열기
2. **Codex** 섹션에서 **연결** 버튼 클릭
3. Terminal이 열리면서 `codex login` 실행
4. 로그인 완료 시 앱이 자동으로 감지

### 설정

- 각 서비스 **활성화/비활성화** 스위치 (연결된 경우에만 사용 가능)
- 서비스별 **막대 색상** 변경 가능
- 체크박스로 **개별 항목** 표시 여부 선택

### 메뉴바 아이콘 상태

| 상태 | 의미 |
|------|------|
| 색상 막대 | 연결됨, 사용량 표시 중 |
| `!` 아이콘 (외곽선) | 연결된 서비스 없음 — 클릭 시 설정창 열림 |
| 희미한 점 | 로딩 중 |

---

## 개인정보 보호

- 외부 서버로 데이터를 전송하지 않습니다
- Claude 로그인은 내장 WebView를 통해 브라우저 세션을 직접 사용합니다
- Codex 토큰은 로컬 `~/.codex/auth.json` 파일에서 읽어옵니다

---

## License

MIT
