[b]移動キーがIMEに奪われなくなり、文字を打つときは自動でIMEに戻ります。[/b]
サブスクライブだけでは効果がありません。Windows用の小さなツールも必要ですが、1行貼り付けるだけで入ります。

[img]https://images.steamusercontent.com/ugc/12121474262556929749/9982A2A654B45E05D6C8B62CA99F95C25F4E0436/[/img]
[i]マルチのチャットに「こんにちは」と打ったら、すぐに歩き出せます。[/i] ▶ [url=https://youtu.be/p3kqWRNGraE]紹介動画を見る[/url]

必須：自分のWindows PCにツール pz-ime-guard（下の手順2）｜シングル・マルチ両対応。サーバー側はこのMODを有効にするだけ｜途中追加・削除どちらも可能

[h2]✨ 3つのポイント[/h2]
[h3]WASDがちゃんと効く[/h3]
文字を打っていない間はIMEを使わないキーボード（英語を優先）に切り替えるので、WASD、Shift、スペース、EがIMEに取られません。

[h3]文字を打つときは自動で戻る[/h3]
[img]https://images.steamusercontent.com/ugc/12431931213946307471/D8A65F2CC1130FDD390CB2A12DADC523A08B7980/[/img]
検索欄、名前の入力欄、マルチのチャットをクリックすると、ゲーム内で最後に使ったIMEに戻ります。欄を離れると通常のキーボードに切り替わります。

[h3]入力中の文字が見える[/h3]
[img]https://images.steamusercontent.com/ugc/17979505421963206869/F0601644F8B5318D7C72723505A880E6C922E456/[/img]
日本語や中国語のIMEなら、確定前の文字と変換候補がカーソルの横に出ます（試験的な機能。Microsoft 日本語 IME、Microsoft 注音、Microsoft ピンインで確認済み）。

[h2]🚀 はじめ方[/h2]
[olist]
[*] [b]MODを有効にする：[/b]サブスクライブしたら、ゲームのMOD一覧でチェックを入れます
[*] [b]ツールを入れる：[/b]「スタート」からPowerShellを開き（管理者としては開かないでください）、次の1行を貼り付けてEnterを押し、メニューで1を選びます
[code]irm https://raw.githubusercontent.com/Minidoracat/MinidoracatIMEGuardFor42/main/install.ps1 | iex[/code]
[*] [b]ゲームを起動する：[/b]画面右下の通知領域にキーキャップのアイコンが出てから起動します
[/olist]

[h2]❓ よくある質問[/h2]
[b]このツールは安全ですか？[/b]ゲームへの注入もキー入力の読み取りもしません。[url=https://github.com/Minidoracat/MinidoracatIMEGuardFor42]ソースコードは公開[/url]していて、毎回 VirusTotal でスキャンしています。
[b]コマンドを使わずに入れられますか？[/b]はい。[url=https://github.com/Minidoracat/MinidoracatIMEGuardFor42/releases/latest]GitHub Releases[/url] から pz-ime-guard をダウンロードして実行します。SmartScreen で発行元が不明と出たら、ここからダウンロードしたものか確認し、「詳細情報 → 実行」を選んでください。ウイルス対策ソフトが脅威を検出したときは実行しないでください。
[b]ツールの更新や削除はどうしますか？[/b]コマンドで入れた場合は、もう一度貼り付けて1で更新、3のあと y で削除します。自分でダウンロードした場合は、新しい版を実行すれば更新されます。削除は、自動起動をオフにしてツールを終了し、exeを消します。
[b]「連携ツール pz-ime-guard が見つかりません」と出ますか？[/b]ツールが起動していないか、古いままです。起動するか、もう一度1行を貼り付けて1を選んでください。ワークショップではツールは更新されません。
[b]アイコンのランプが赤いときは？[/b]切り替え先の通常のキーボードがありません。Windowsの設定で「英語（米国）」を追加してください。

[h2]➕ ほかにもあります[/h2]
ゲームを離れるとデスクトップのIMEに戻すよう試みる；ランプの色で動作状態がわかる；Windowsサインイン時の自動起動（任意）；ツールの更新を自動で確認；中国語や韓国語のIMEも自動で切り替え。
📖 [url=https://steamcommunity.com/sharedfiles/filedetails/?id=3817844283]詳しい説明：ランプの色、設定、既知の制限[/url]（英語）

[h2]📦 任意MODと対応言語[/h2]
対応言語：繁體中文、简体中文、English、日本語、한국어、Русский、Español、Português、Türkçe、Français、Polski、Deutsch（翻訳の問題はお知らせください）

🔗 [url=https://steamcommunity.com/sharedfiles/filedetails/?id=3809297109]Minidoracat 全シリーズ[/url]｜[url=https://steamcommunity.com/sharedfiles/filedetails/?id=3855020552]作者のサーバーのMODコレクション[/url]（台湾ホスト・PVE 専用）
💬 [url=https://github.com/Minidoracat/MinidoracatIMEGuardFor42/issues]不具合の報告（GitHub）[/url]｜[url=https://discord.gg/Gur2V67]Discord[/url]
☕ 役に立ったら、このページで 👍 をお願いします。MODはずっと無料です。[url=https://ko-fi.com/minidoracat]コーヒーをおごる[/url]こともできます。

Workshop ID: 3802890539
Mod ID: MinidoracatIMEGuardFor42
