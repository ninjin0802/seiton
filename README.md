<div align="center">

<img src="docs/images/icon.png" width="128" alt="Seiton のアイコン">

# Seiton

**散らかったデスクトップを、ボタンひとつで整頓。**

AI が作ったファイルも、置きっぱなしのスクショも、名前と中身から行き先を決めて自動でフォルダ分けする macOS アプリ。

![macOS 14+](https://img.shields.io/badge/macOS-14%2B-000000?logo=apple&logoColor=white)
![Apple Silicon](https://img.shields.io/badge/Apple%20Silicon-%E5%B0%82%E7%94%A8-555555?logo=apple&logoColor=white)
![Swift 6](https://img.shields.io/badge/Swift-6-F05138?logo=swift&logoColor=white)
![SwiftUI](https://img.shields.io/badge/UI-SwiftUI-0A84FF)
![No AI](https://img.shields.io/badge/AI-%E4%BD%BF%E3%82%8F%E3%81%AA%E3%81%84-34C759)
![License: MIT](https://img.shields.io/badge/License-MIT-yellow)
![Offline](https://img.shields.io/badge/%E9%80%9A%E4%BF%A1-%E3%81%97%E3%81%AA%E3%81%84-8E8E93)

<br>

<img src="docs/images/review.png" width="760" alt="整頓前の確認画面。ファイルごとに移動先のフォルダが色付きのラベルで表示されている">

</div>

<br>

## ✨ 特長

- **ワンボタン**：「整頓する」を押すだけ。デスクトップ直下のファイルを読み取って、行き先を提案します。
- **意味で分ける**：`報告書` `議事録` `見積書` などの単語が名前のどこかにあれば、そのフォルダへ。PDF・画像・テキスト・HTML の**中身の文字**も読みます。
- **同じ名前はまとめる**：`Seiton企画_v2.md` と `Seiton企画_final.txt` は `Seiton企画/` に。日付・`v2`・`最終版`・`(2)` などは無視して比べます。
- **動かす前に確認**：一覧でチェックを外したり、行き先を選び直したりできます。押すまでファイルは 1 つも動きません。
- **いつでも元に戻せる**：直前の整頓はアプリを閉じたあとでも「元に戻す」で全部戻せます。
- **上書きしない**：同じ名前があれば `名前 2.pdf` のように番号を付けます。フォルダの中・シンボリックリンク・デスクトップの外には触れません。
- **AI なし・通信なし**：判定は辞書とルールだけ。文字の読み取りも Mac の中（Vision / PDFKit）で完結し、ファイルの中身が外に出ることはありません。
- **ダークモード対応**の、macOS らしいネイティブ UI。

## 🗂 どう分けるか

上から順に見て、最初に当てはまったフォルダへ入れます。

| 順番 | ルール | 例 |
|:---:|---|---|
| 1 | **名前に辞書の単語がある**（ほかに何が書いてあっても最優先） | `2026年12月_A社向け_報告書_最終版 (2).docx` → `報告書/` |
| 2 | **macOS のスクリーンショット** | `スクリーンショット 2026-12-15 19.48.24.png` → `スクショ/` |
| 3 | **中身に辞書の単語がある**（PDF・画像の文字・テキスト・HTML のタイトルと本文） | 中に「請求書」と書かれた `output_final_v2.txt` → `請求書/` |
| 4 | **同じ名前のファイルが 2 つ以上** | `Seiton企画_v2.md` + `Seiton企画_final.txt` → `Seiton企画/` |
| 5 | **ファイルの種類** | `コード` `書類` `画像` `動画` `音声` `圧縮ファイル` `インストーラ` `その他` |

> [!NOTE]
> コードのファイルには英単語だけ当てません。`invoice_model.py` が `請求書/` に入らず `コード/` に入るのはこのためです（日本語の単語は当てます）。

### 最初から入っている辞書

| テーマ | 単語 |
|---|---|
| 報告書 | 報告書・レポート・report |
| 議事録 | 議事録・ミーティングメモ・minutes |
| 企画書 | 企画書・提案書・proposal |
| 仕様書 | 仕様書・要件定義・spec・specification |
| 契約書 | 契約書・覚書・contract・agreement |
| 見積書 | 見積書・見積・quotation・estimate |
| 請求書 | 請求書・御請求・invoice |
| 領収書 | 領収書・レシート・receipt |
| マニュアル | マニュアル・手順書・取扱説明書・manual |

辞書は **⌘ ,**（メニューの「Seiton」→「設定…」）で自由に編集できます。テーマ名がそのままフォルダ名になり、上のテーマほど優先されます。全角・半角や濁点の書き方の違いは気にしなくて大丈夫です。

## 📸 画面

<table>
<tr>
<td width="50%"><img src="docs/images/start.png" alt="スタート画面。デスクトップのファイル数と「整頓する」ボタン"></td>
<td width="50%"><img src="docs/images/done.png" alt="完了画面。12 件を 10 のフォルダに整頓しましたと表示"></td>
</tr>
<tr>
<td align="center">ボタンひとつで開始</td>
<td align="center">終わったら「元に戻す」も</td>
</tr>
</table>

## 🚀 インストール

> [!WARNING]
> **Apple シリコン（M1 以降）の Mac 専用です。** Intel Mac では起動しません。動作環境は macOS 14 以降です。

1. [**Releases**](https://github.com/ninjin0802/seiton/releases/latest) から `Seiton-x.y.z.dmg` をダウンロード
2. 開いた画面で **Seiton を Applications フォルダへドラッグ**
3. アプリケーションフォルダから Seiton を開く
4. 「デスクトップへのアクセス」を聞かれたら **許可**

> [!IMPORTANT]
> Seiton は Apple の公証を受けていない個人用アプリなので、初回は「開けません」と止められます。そのときは
> **システム設定 → プライバシーとセキュリティ** を開き、下の方にある「Seiton」の **「このまま開く」** を押してください（初回だけです）。
>
> ターミナルを使う場合は、これ 1 行でも大丈夫です：
> ```sh
> xattr -dr com.apple.quarantine /Applications/Seiton.app
> ```

### ソースからビルドする

Xcode は不要です（Command Line Tools だけでビルドできます）。

```sh
git clone https://github.com/ninjin0802/seiton.git
cd seiton
bash scripts/bundle.sh                 # build/Seiton.app を作る
cp -R build/Seiton.app /Applications/  # アプリケーションフォルダへ
```

### アンインストール

普通のアプリと同じです。**アプリケーションフォルダの Seiton をゴミ箱に入れる**だけ。

- 整頓を戻したいときは、消す**前に**アプリの「元に戻す」を押してください。整頓したフォルダとファイルは、アプリを消してもデスクトップにそのまま残ります。
- 辞書の設定もすっきり消したいときは、Finder で **⌘⇧G** → `~/Library/Application Support/Seiton` をゴミ箱へ（任意）。

## 🛠 開発

```sh
swift test                 # テスト
swift run Seiton           # そのまま起動
SEITON_DESKTOP=/path/to/folder swift run Seiton   # 本物のデスクトップの代わりに別フォルダを対象にする
```

| 場所 | 中身 |
|---|---|
| `Sources/SeitonCore/` | 判定・移動・元に戻すのロジック（UI なし、テストあり） |
| `Sources/Seiton/` | SwiftUI の画面 |
| `Tests/SeitonCoreTests/` | Swift Testing のテスト |
| `scripts/` | `.app` の組み立て・アイコン生成・配布用 DMG の作成 |
| `docs/superpowers/` | 仕様書と実装計画 |

設定と「元に戻す」の記録は `~/Library/Application Support/Seiton/` に保存されます。

### リリースの出し方

```sh
# Resources/Info.plist の CFBundleShortVersionString / CFBundleVersion を上げてから
bash scripts/make-dmg.sh                                   # build/Seiton-<version>.dmg
gh release create v<version> build/Seiton-<version>.dmg --title "Seiton <version>" --generate-notes
```

## 📄 ライセンス

[MIT](LICENSE) — 自由に使って、改造して、配ってください。

## 🙏 クレジット

- アイコン：[Phosphor Icons](https://phosphoricons.com)（MIT）
- スピナー：[SVG Spinners](https://github.com/n3r4zzurr0/svg-spinners)（MIT）

ライセンスの全文は [THIRD_PARTY_LICENSES.md](THIRD_PARTY_LICENSES.md) にあります。
