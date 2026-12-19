[h1]⌨️ Minidoracat IME Guard[/h1]
[h3]By Minidoracat[/h3]

[hr][/hr]

[b]⚠️ 2 つで 1 セットの MOD です。サブスクライブだけでは何も起きず、Windows 用の小さな連携ツールも必要です。[/b]
プレイ中は英語キーボードに固定し、文字を打つときは元の IME に自動で戻します。

[h2]📦 必要なもの[/h2]
[list]
[*] [b]この MOD[/b]：シングル・マルチ両対応です。マルチではサーバー側で有効にする必要があります。
[*] [b]連携ツール pz-ime-guard[/b]：下の「使い方」にある 1 行のコマンドでインストールします。Windows 専用です。42.23 ではツールも更新してください。ワークショップで更新されるのは MOD だけです。
[*] [b]対応バージョン：[/b]Build 42.23.0+
[*] [b]途中追加・削除：[/b]どちらも可能
[*] [b]対応言語：[/b]繁體中文、简体中文、English、日本語、한국어、Русский、Español、Português、Türkçe、Français、Polski、Deutsch（翻訳の問題はお知らせください）
[/list]

[h2]🚀 使い方[/h2]
[olist]
[*] この MOD をサブスクライブして有効にします。
[*] PowerShell を開き（通常のウィンドウで OK、管理者は不要）、次の 1 行を貼り付けて Enter を押し、メニューで [1] を選ぶとインストールして起動します。
[code]irm https://raw.githubusercontent.com/Minidoracat/MinidoracatIMEGuardFor42/main/install.ps1 | iex[/code]
[*] タスクトレイにキーキャップのアイコンが出たら、ゲームを起動します。
[/olist]
🔁 [b]更新・サインイン時の自動実行の切り替え・アンインストール：[/b]同じ 1 行をもう一度貼り付けます。
📥 [b]コマンドを使いたくない場合：[/b][url=https://github.com/Minidoracat/MinidoracatIMEGuardFor42/releases/latest]GitHub Releases[/url] から pz-ime-guard をダウンロードして実行します。初回は SmartScreen が出るので「詳細情報 → 実行」を選びます。
🎬 [b]紹介動画：[/b][url=https://youtu.be/p3kqWRNGraE]https://youtu.be/p3kqWRNGraE[/url]

[h2]✨ 主な機能[/h2]
[list]
[*] [b]プレイ中は英語配列[/b]：移動や操作のキーが IME に奪われません。
[*] [b]入力時は IME に復帰[/b]：チャット・検索・名前入力欄で、最後に使った IME に戻ります。
[*] [b]日中韓の IME に対応[/b]：日本語・中国語・韓国語の IME を保護し、通常の配列には関与しません。
[*] [b]離れたら元に戻す[/b]：ゲームを離れるとデスクトップの IME を復元します。
[*] [b]入力中の文字が見える[/b]（試験的）：日本語、繁体字中国語、簡体字中国語の IME で入力すると、カーソルの横に入力中の文字と候補が表示されます。Microsoft 日本語 IME、Microsoft 注音、Microsoft ピンインで確認済みです。同じ言語のほかの IME（Google 日本語入力など）でも有効になりますが、まだ検証できていません。
[*] [b]トレイのランプ[/b]：色で現在の保護状態がひと目でわかります。
[*] [b]自動起動と更新確認[/b]：Windows サインイン時の自動起動と、更新の自動確認ができます。
[/list]

📖 [b]仕組み・ランプの色・よくある質問・既知の制限：[/b][url=https://steamcommunity.com/sharedfiles/filedetails/?id=3817844283]IME Guard Mod Guide: How It Works, FAQ & Known Limitations[/url]（英語）

[h2]🔒 安全性とオープンソース[/h2]
[list]
[*] ソースコードは [url=https://github.com/Minidoracat/MinidoracatIMEGuardFor42]GitHub[/url] で公開しています。
[*] exe は毎回 GitHub Actions でビルドし、自動で VirusTotal に送信しています。
[*] ゲームへのコード注入やキー入力の読み取りは一切しません。入力中は、IME に入力中の文字を描画するよう依頼するだけです。
[/list]

[h2]🔗 Minidoracat の MOD 一覧[/h2]
すべての MOD を[url=https://steamcommunity.com/sharedfiles/filedetails/?id=3809297109]Minidoracat 全シリーズ コレクション[/url]にまとめています。必要なものを選んでサブスクライブしてください。
作者のサーバー：[url=https://steamcommunity.com/sharedfiles/filedetails/?id=3855020552]Minidoracat B42 PVE サーバー MOD コレクション[/url]（台湾ホスト・PVE 専用）。

[h2]💬 不具合報告・交流[/h2]
[list]
[*] [url=https://github.com/Minidoracat/MinidoracatIMEGuardFor42/issues]GitHub Issues[/url]
[*] [url=https://discord.gg/Gur2V67]Discord[/url]
[/list]

[h2]☕ 作者を支援[/h2]
役に立ったら、このページに 👍 と GitHub に ⭐ をお願いします。同じ IME 問題で困っている人に届きやすくなります。
この MOD は今後もずっと無料、ソースは GitHub で公開しています。気に入ったらコーヒーを一杯おごってください。支援はサーバーと MOD 開発に使います。
[url=https://ko-fi.com/minidoracat][img]https://raw.githubusercontent.com/Minidoracat/workshop-resources/refs/heads/main/badges/badge_kofi.png[/img][/url] [url=https://github.com/Minidoracat/MinidoracatIMEGuardFor42][img]https://raw.githubusercontent.com/Minidoracat/workshop-resources/refs/heads/main/badges/badge_github.png[/img][/url]

[b]#Minidoracat[/b]

Workshop ID: 3802890539
Mod ID: MinidoracatIMEGuardFor42
