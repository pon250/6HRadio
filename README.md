# 6HRadio

[English](#english) | [日本語](#japanese)

![6HRadio screenshot](screenshot.png)

### Version 0.6.1

- Replaced the `♪` artwork placeholder with a text-based `STAY TUNED` design to avoid character-display issues.
- Scaled placeholder text using the Windows DPI scale and the `$fontsize` setting.

<a id="english"></a>
## English

**A HARD LITTLE RADIO.**  
*AI-assisted. Amateur-built. Personally tuned.*

6HRadio is a small Windows internet-radio player made for personal use with the help of AI coding. It grew from a simple wish: listen to internet radio, see the current track and album artwork, and keep a short recent-track list without leaving a browser tab running.

This is not a grand invention, nor is it meant to be the ultimate radio player. It is simply the way I like it: familiar building blocks arranged into something useful for my own listening.

The source is included. Since it is written in PowerShell, you can open it, see how it works, and use it as a starting point for your own version. Ask your favourite AI coding assistant to change the layout, add features, remove things you do not need, or adapt it to your favourite stations.

**It's not just a radio player. It's a starting point for your own. AI coding is fun. Give it a try!**

### Features

- Plays internet radio streams.
- Displays track information supplied in ICY stream metadata.
- Looks up album artwork through the Apple iTunes Search API.
- Keeps a short, in-session recent-track list.
- Supports multiple stream URLs and automatically tries the next URL if playback becomes silent for a few seconds.
- Stops playback if it remains silent through two complete rounds of the stream URL list.
- Provides autoplay, play/pause, next-stream and volume controls.
- Uses a lightweight Windows desktop UI rather than a browser-based player.
- Includes an optional JScript launcher for starting the matching PowerShell script without showing a console window.

### Controls

- **Autoplay**: Toggles automatic playback.
- **Play / Pause**: Starts or pauses playback.
- **Next stream (→|)**: Moves to the next stream URL in the list.
- **Silence handling**: If playback is silent for a few seconds, the player automatically tries the next stream URL. If it encounters silence through two complete rounds of URLs, playback stops.

### Files

- `6HRadio.ps1`: the player.
- `6HRadio.js`: optional Windows Script Host JScript launcher. It looks for a PS1 file with the same base name in the same folder and starts it.
- `streams.txt`: stream title and URL list.
- `screenshot.png`: application screenshot.

### Requirements

- Windows.
- Windows PowerShell 5.1.
- .NET Framework components available on a standard Windows installation, including Windows Forms, WPF MediaPlayer, and WindowsBase.
- Internet access to the radio stream and to the iTunes Search API for artwork lookup.

PowerShell 7 has not been tested and may not work.

### Getting started

1. Download `6HRadio.ps1`, `6HRadio.js`, and `streams.txt` into the same folder.
2. If Windows shows an **Unblock** checkbox or **Allow** option in the Properties of `6HRadio.ps1` or `6HRadio.js`, enable it and apply the change.
3. Edit `streams.txt` and add one or more HTTP/HTTPS radio stream URLs.
4. Double-click `6HRadio.js` to launch without a visible PowerShell console, or run `6HRadio.ps1` directly.

If Microsoft Defender quarantines a file, check the detection name and the affected file. Do not add an exclusion or restore a file without first checking it, even if you suspect a false positive.

The launcher is optional. It uses Windows Script Host (JScript), finds the PS1 file with the same base name as itself, and starts it. Keep the two files together and keep their base names identical.

### Stream list format

Blank lines and lines beginning with `#` are ignored. Other lines are treated as stream URLs. The first line can optionally set the window title using `# title:`. The title can be a station name, playlist name, genre, or any label you like:

```text
# title: Your name (station, playlist, genre, etc.)
https://stream.example.com/radio
https://backup.example.com/radio
```

Multiple URLs are treated as connection candidates, not as a guarantee that they all carry the same station or programme. Stations can change their stream providers and endpoints. If a URL stops working or plays a different feed, check the station's official website for its current player links.

The included `streams.txt` contains public player stream URLs for Flashback Alternatives as an example. These endpoints are controlled by the station and may change.

### Notes

- Track display depends on the station providing usable ICY metadata.
- Album artwork lookup is a best-effort search. Results may be missing or imperfect.
- The recent-track list is temporary and is not saved as a history database.
- The player has been developed and tested primarily for the author's own listening setup. Compatibility with every station, stream format, Windows version, or network environment is not guaranteed.
- Streaming audio and artwork lookup use network connections. Artwork lookup is separate from the radio stream.
- Use stream URLs in accordance with the radio station's terms and conditions.

### Make it your own

You do not need to treat this as a finished product. Give the source to your favourite AI coding assistant and ask it to adapt the layout, add features, remove things you do not need, or support your favourite station.

For example:

- "Make the player narrower and move the artwork."
- "Add a station selector."
- "Save the recent-track history to a file."
- "Change the artwork lookup behaviour."
- "Adapt the player for the streams I listen to."

Try it, see what works, and keep iterating. The point is not to admire this particular arrangement of code. The point is to have fun turning an idea into something useful.

### License

This project is dedicated to the public domain under **CC0 1.0 Universal**, to the extent permitted by law. You may copy, modify, distribute, and use it, including commercially, without asking permission or providing attribution.

See [LICENSE](LICENSE) and the [CC0 1.0 legal code](https://creativecommons.org/publicdomain/zero/1.0/legalcode).

Third-party services, stream URLs, trademarks, and any third-party material remain subject to their respective rights and terms.

---

<a id="japanese"></a>
## 日本語

### Version 0.6.1

- ジャケット未取得時の `♪` 表示を、文字化けしにくいテキスト表示の `STAY TUNED` に変更。
- プレースホルダーの文字サイズをWindowsのDPI倍率と `$fontsize` 設定に連動。

**お湯を入れて3分でラーメン。AIとにらめっこして約6時間でネットラジオプレイヤー。**

6HRadioは、AIコーディングを手伝ってもらいながら作った、小さなWindows用ネットラジオプレイヤーです。

ブラウザを開きっぱなしにせずにネットラジオを聴きたい。今流れている曲名やアーティスト、ジャケット画像を見たい。最近流れた曲もちょっと振り返りたい。そんな自分の希望から作りました。

これは大発明でも、究極のネットラジオプレイヤーでもありません。既存の技術を組み合わせて、自分が使いやすい形にしてみただけです。

ソースコードも一緒に公開しています。PowerShell製なので、中身を開いて動きを見ることができます。そのまま使うだけでなく、自分好みに改造するための出発点として使ってもらえたらうれしいです。

お気に入りのAIコーディングアシスタントにソースを渡して、画面を変えたり、機能を追加したり、いらない機能を外したり、よく聴く放送局に合わせたり。気軽に相談してみてください。

**これは完成品というより、自分だけのプレイヤーを作るためのたたき台。AIコーディングって、楽しいですよ。ぜひ試してみてください（笑）。**

### 主な機能

- インターネットラジオのストリーム再生
- ICYストリームメタデータから曲名などを表示
- Apple iTunes Search APIを使ったアルバムジャケット検索
- セッション中の最近再生された曲のリスト表示
- 複数のストリームURL登録と、数秒間無音が続いた場合の自動切り替え
- URLリストを2周しても無音の場合は再生を停止
- 自動再生、再生・一時停止、次のストリーム、音量調整
- ブラウザベースではない軽量なWindowsデスクトップUI
- PowerShellのコンソールを表示せずに起動できる、任意のJScriptランチャー

### 操作方法

- **Autoplay（自動再生）**：自動再生のオン・オフを切り替えます。
- **再生 / 一時停止**：再生と一時停止を切り替えます。
- **→|（次のストリーム）**：リスト内の次のストリームURLに移動します。
- **無音時の自動切り替え**：数秒間無音が続くと、自動的に次のストリームURLを試します。URLリストを2周しても無音の場合は、再生を停止します。

### ファイル

- `6HRadio.ps1`: プレイヤー本体
- `6HRadio.js`: 任意のWindows Script Host用JScriptランチャー。同じフォルダにある同名のPS1ファイルを探して起動します。
- `streams.txt`: 放送局タイトルとストリームURLのリスト
- `screenshot.png`: アプリケーションのスクリーンショット

### 動作環境

- Windows
- Windows PowerShell 5.1
- Windows標準の.NET Framework関連コンポーネント（Windows Forms、WPF MediaPlayer、WindowsBaseなど）
- ラジオストリームおよびジャケット検索用iTunes Search APIへのインターネット接続

PowerShell 7ではテストしていません。動作しない可能性があります。

### 初回起動前の確認

1. `6HRadio.ps1`、`6HRadio.js`、`streams.txt`を同じフォルダにダウンロードします。
2. `6HRadio.ps1` と `6HRadio.js` をそれぞれ右クリックして「プロパティ」を開きます。
3. 「全般」タブの一番下に「許可する」または「ブロックの解除」が表示されている場合は、チェックを入れて「適用」をクリックします。
4. `streams.txt`を編集して、HTTP/HTTPS形式のラジオストリームURLを1つ以上登録します。

Microsoft Defenderがファイルを隔離した場合は、検出名と対象ファイルを確認してください。誤検知が疑われる場合も、内容を確認せずに除外設定を追加したり、ファイルを復元したりしないでください。

### 起動方法

- コンソールを表示せずに起動する場合は、`6HRadio.js`をダブルクリックします。
- 直接起動する場合は、`6HRadio.ps1`を実行してください。

JScriptランチャーは任意です。ランチャーとPS1ファイルは同じフォルダに置き、ベース名を同じにしてください。

### streams.txtの書式

空行と`#`で始まる行は無視されます。それ以外の行はストリームURLとして扱われます。最初の行には、`# title:`に続けてウィンドウタイトルを指定できます。ラジオ局名、プレイリスト名、ジャンル名など、お好みの名前を設定してください。

```text
# title: お好みの名前（ラジオ局名、プレイリスト名、ジャンル名など）
https://stream.example.com/radio
https://backup.example.com/radio
```

同梱のサンプルでは、Flashback AlternativesのWebサイトURLをタイトルとして設定し、同局のストリームURLを登録しています。タイトルにWebサイトURLを指定しても、そのWebサイト自体を再生するわけではありません。

複数のURLは接続先の候補として扱います。同じ放送局・同じ番組が配信されている保証はありません。放送局側で配信サーバーやURLが変更されることがあります。URLが使えなくなった場合や別の番組が流れる場合は、放送局の公式サイトで最新の配信先を確認してください。

同梱の`streams.txt`には、サンプルとしてFlashback Alternativesの公開ストリームURLを記載しています。配信先は放送局側の管理で変更される場合があります。

### 注意事項

- 曲情報の表示には、放送局が利用可能なICYメタデータを提供している必要があります。
- ジャケット画像の検索結果はベストエフォートです。画像が見つからない場合や、正しくない画像が表示される場合があります。
- 最近再生された曲のリストは一時的なもので、履歴データベースとして保存されるものではありません。
- 主に作者自身の視聴環境で開発・テストしています。すべての放送局、ストリーム形式、Windows環境、ネットワーク環境での動作を保証するものではありません。
- 音声ストリームの再生とジャケット画像の検索にはネットワーク接続を使用します。ジャケット画像の検索はラジオストリームとは別の通信です。
- ストリームURLは、各放送局の利用条件に従って使用してください。

### 自分好みに改造してみよう

完成品としてそのまま使うだけでなく、ぜひ改造ベースとして遊んでみてください。ソースコードをお気に入りのAIコーディングアシスタントに渡して、やりたいことを相談すればOKです。

たとえば、

- 「プレイヤーの横幅を狭くして、ジャケット画像の位置を変えて」
- 「放送局を選択する機能を追加して」
- 「最近再生された曲の履歴をファイルに保存して」
- 「ジャケット画像の検索方法を変えて」
- 「自分が聴いているストリームに合わせて調整して」

といった具合です。

試して、動かして、気になるところを直して、また試す。コードの組み合わせを眺めることよりも、アイデアを自分に役立つ道具に変えていくことを楽しんでもらえたらと思います。

### ライセンス

このプロジェクトは、法律で認められる範囲で **CC0 1.0 Universal** によりパブリックドメインに提供しています。許可やクレジット表記なしで、商用利用を含め、複製・改変・配布・利用できます。

詳しくは[LICENSE](LICENSE)および[CC0 1.0の法的条文](https://creativecommons.org/publicdomain/zero/1.0/legalcode)を参照してください。

第三者のサービス、ストリームURL、商標、その他の第三者素材には、それぞれの権利や利用条件が適用されます。
