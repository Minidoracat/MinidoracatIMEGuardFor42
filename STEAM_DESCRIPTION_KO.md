[b]이동 키가 IME에 먹히지 않고, 글자를 칠 때는 IME로 자동으로 돌아옵니다.[/b]
구독만으로는 효과가 없습니다. 작은 Windows 도구도 필요하며, 한 줄만 붙여 넣으면 설치됩니다.

[img]https://images.steamusercontent.com/ugc/12121474262556929749/9982A2A654B45E05D6C8B62CA99F95C25F4E0436/[/img]
[i]멀티플레이 채팅에 인사말을 입력하고 바로 걸어갑니다(일본어 IME로 촬영).[/i] ▶ [url=https://youtu.be/bgYNjQxmhco]소개 영상 보기[/url] (영어)

필수: 본인의 Windows PC에 도구 pz-ime-guard 설치(아래 2단계) | 싱글·멀티 모두 지원, 서버는 이 MOD만 활성화하면 됨 | 진행 중인 세이브에 추가·제거 모두 가능

[h2]✨ 세 가지 핵심[/h2]
[h3]WASD가 다시 먹힙니다[/h3]
글자를 입력하지 않을 때는 일반 키보드(영어 우선)로 전환하므로 WASD, Shift, 스페이스, E를 IME가 가로채지 않습니다.

[h3]글자를 칠 때는 자동으로 돌아옵니다[/h3]
[img]https://images.steamusercontent.com/ugc/12431931213946307471/D8A65F2CC1130FDD390CB2A12DADC523A08B7980/[/img]
검색창, 이름 입력란, 멀티플레이 채팅창을 클릭하면 게임에서 마지막으로 쓴 IME로 돌아오고, 벗어나면 다시 일반 키보드가 됩니다.

[h3]램프 색으로 상태 확인[/h3]
[img]https://images.steamusercontent.com/ugc/14923120406096408060/02B29EA1988D86A42CCFE71E2427E881B48D1C56/[/img]
화면 오른쪽 아래 시스템 트레이에 이 키캡 아이콘이 나타나고, 아이콘 오른쪽 아래에 작은 원형 램프가 표시됩니다. 초록색이면 이동 키를 지키는 중, 주황색이면 글자를 입력하는 중입니다.

[h2]🚀 시작하기[/h2]
[olist]
[*] [b]MOD 켜기:[/b] 구독한 뒤 게임의 MOD 목록에서 체크합니다
[*] [b]도구 설치:[/b] 시작 메뉴에서 PowerShell을 열고(관리자 권한으로 열지 마세요) 아래 한 줄을 붙여 넣은 뒤 Enter를 누르고 메뉴에서 1을 고릅니다
[code]irm https://raw.githubusercontent.com/Minidoracat/MinidoracatIMEGuardFor42/main/install.ps1 | iex[/code]
[*] [b]게임 시작:[/b] 화면 오른쪽 아래 시스템 트레이에 키캡 아이콘이 나타난 뒤 게임을 켭니다
[/olist]

[h2]❓ 자주 묻는 질문[/h2]
[b]이 도구는 안전한가요?[/b] 게임에 코드를 주입하지 않고 키 입력도 읽지 않습니다. [url=https://github.com/Minidoracat/MinidoracatIMEGuardFor42]소스 코드를 공개[/url]하며 모든 버전을 VirusTotal로 검사합니다.
[b]명령 없이 직접 내려받을 수 있나요?[/b] 네. [url=https://github.com/Minidoracat/MinidoracatIMEGuardFor42/releases/latest]GitHub Releases[/url]에서 pz-ime-guard를 내려받아 실행하세요. SmartScreen에 알 수 없는 게시자라고 나오면 여기서 받은 파일인지 확인한 뒤 「추가 정보 → 실행」을 누르세요. 백신이 위협을 감지하면 실행하지 마세요.
[b]도구는 어떻게 업데이트하거나 제거하나요?[/b] 명령으로 설치했다면 다시 붙여 넣고 1을 고르면 업데이트, 3을 고른 뒤 y를 입력하면 제거됩니다. 직접 내려받았다면 새 버전을 실행하면 업데이트됩니다. 제거할 때는 자동 실행을 끄고 도구를 종료한 뒤 exe를 삭제하세요.
[b]「보조 도구 pz-ime-guard를 찾을 수 없습니다」라고 나오나요?[/b] 도구가 꺼져 있거나 오래된 버전입니다. 도구를 켜거나 한 줄을 다시 붙여 넣고 1을 고르세요. 창작마당은 도구를 업데이트하지 않습니다.
[b]아이콘에 빨간 불이 들어오나요?[/b] 전환할 일반 키보드가 없습니다. Windows 설정에서 「영어(미국)」를 추가하세요.

[h2]➕ 이런 기능도 있습니다[/h2]
게임을 벗어날 때 바탕 화면에서 쓰던 IME로 복원 시도; Windows 로그인 시 자동 실행(선택); 도구의 새 버전 자동 확인; 중국어·일본어 IME도 자동 전환; 중국어·일본어 IME는 입력 중인 글자도 표시(실험적 기능, 한국어 IME는 미지원).
📖 [url=https://steamcommunity.com/sharedfiles/filedetails/?id=3817844283]자세한 설명: 램프 색, 설정, 알려진 제한[/url] (영어)

[h2]📦 선택 MOD와 지원 언어[/h2]
지원 언어: 繁體中文, 简体中文, English, 日本語, 한국어, Русский, Español, Português, Türkçe, Français, Polski, Deutsch (번역 문제는 제보해 주세요)

🔗 [url=https://steamcommunity.com/sharedfiles/filedetails/?id=3809297109]Minidoracat 전체 시리즈[/url] | [url=https://steamcommunity.com/sharedfiles/filedetails/?id=3855020552]제작자 서버의 MOD 모음[/url] (대만 호스팅, 순수 PVE)
💬 [url=https://github.com/Minidoracat/MinidoracatIMEGuardFor42/issues]문제 제보(GitHub)[/url] | [url=https://discord.gg/Gur2V67]Discord[/url]
☕ 도움이 되었다면 이 페이지에 👍 부탁드립니다. MOD는 항상 무료이며, [url=https://ko-fi.com/minidoracat]커피 한 잔 사주기[/url]도 가능합니다.

Workshop ID: 3802890539
Mod ID: MinidoracatIMEGuardFor42
