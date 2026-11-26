# 給 Claude 的專案規則（字母寵物）

這份是這個專案的「記憶」。每個在這個專案裡工作的 Claude 都要照著做。它是「畫畫小鎮」（https://github.com/yaufan/APP_Kids_Paint）的兄弟 APP，技術和流程照那邊（畫風不同）（那邊的 `CLAUDE.md` 有完整的流程），這裡寫這個專案自己的事。

## 和使用者合作
- **一律用繁體中文回覆**，用白話說明，少用技術名詞；要用的話順便解釋。
- 使用者用手機上的 Claude App 看對話，**打不開 artifact 連結**。圖片、影片、聲音、QR code 都用傳檔案的方式（SendUserFile）給。
- 設計階段：每個想法都畫成草圖（`docs/mockups/`）傳給使用者看，再問。
- 之後每做完一版：給示範影片片段、手機截圖、下載 QR code（和畫畫小鎮一樣）。
- 有要使用者決定的事，列出選項和我的建議，再問。
- 不要開 pull request，除非使用者要求。用了網路搜尋，回覆最後附「Sources:」和連結。

## 這個 APP
- 給 3 歲以上到上小學前的小朋友，在台灣，國語為主：學寫 0～9、大寫 A～Z、小寫 a～z。
- 寫對了，寵物得到特殊糧食，長得比較快。寵物越大，越會陪小朋友。
- 家長可以看進度、自己設定獎勵，達成時有特殊畫面。
- 設計在 [docs/design.md](docs/design.md)，改設計時一起改它。
- 不連網、不定位、沒有廣告、沒有帳號。以後上架要收費：免費下載、一次買斷完整版，購買只在家長模式（要過家長關卡）。
- 畫風：**繪本故事風格**，和畫畫小鎮的可愛粗框畫風**要不一樣**（見 `docs/design.md` 的「畫風和故事」）。
- 寵物不會死、不會生病，沒有連續天數的處罰，也不催促小朋友。
- 授權：非商業使用（`LICENSE`），中英文版本。專案目前公開，使用者說設計完整後會改成私有。
- 名稱：字母寵物。

## GitHub Actions
- 工作流程（照畫畫小鎮）：
  - `app.yml`（App）：推到 `main` 而且改到 `app/**` 時跑分析、全部測試（含完整流程）、打包 APK，約 15～20 分鐘。
  - `release.yml`（Release）：推到 `main` 而且改到 `app/pubspec.yaml`、`CHANGELOG.md` 或它自己時，版本還沒發布過就打包三個 APK 放上 Releases，約 20 分鐘；版本沒變約 1 分鐘。
  - `cleanup.yml`：手動，刪舊的建置檔案，約 1 分鐘。
- 推工作分支（`claude/...`）不會啟動任何工作流程。
- 簽章：和畫畫小鎮用**同一把測試金鑰**（別名 `kidspaint`），Secrets 名稱一樣：`ANDROID_KEYSTORE_BASE64`、`ANDROID_KEYSTORE_PASSWORD`，要放在這個專案的 Actions → Secrets → Repository secrets。指紋 `TEST_KEY_SHA256` 寫在工作流程裡。以後上架要換成正式的上傳金鑰。
- 發新版本：`app/pubspec.yaml` 的 `version`、`app/lib/app/version.dart` 的預設值、`CHANGELOG.md` 最上面一段（`## 版本 …`）三個要一致（`test/version_test.dart` 檢查）。
- **任何會啟動 Actions 的動作，都要先問使用者，等使用者同意才做**，問的時候說清楚四件事：
  1. 會跑哪些工作流程。
  2. 這次大約用掉幾分鐘。
  3. 這個月目前用了多少。
  4. 跑完大約還剩多少。

  規則和畫畫小鎮的 `CLAUDE.md` 一樣；那個帳號每月 2,000 分鐘是所有私有專案共用的，Mac 主機的 1 分鐘算 10 分鐘。

## Git
- **發布新版本、做成可以安裝的 APK、給下載 QR code**：照 skill `release-kids-app`（`.claude/skills/release-kids-app/SKILL.md`），七個兄弟 APP 共用同一份；新 APP 開始時把這個資料夾複製過去。
- 在系統指定的 `claude/...` 工作分支上開發，commit 完就推這個分支。
- commit 訊息用英文寫清楚改了什麼和為什麼，結尾加系統要求的署名行。不要寫模型名稱。
- 不能 commit：金鑰、密碼、不公開的文件。

## 和畫畫小鎮共用的做法（開始寫程式時照著做）
- Flutter 3.47.8、Riverpod、flutter_svg、audioplayers、flutter_tts。0.1 的存檔是一個 JSON 檔（`app/lib/core/store.dart`），沒有用 drift，所以本機跑測試**不用** sqlite 那段，直接 `flutter test`。
- 觸控：用原始的手指事件（`Listener`），手指一碰就畫。不要用拖曳手勢，它要移動 36 點才開始，小朋友短短的一筆會不見。
- 圖和聲音都用程式產生（SVG 用 Python 畫；聲音用 numpy 合成），不用別人的素材。
- 本機測試：在 `app/` 裡 `flutter test`（不含 `test/flow_test.dart`），`flutter analyze` 要零問題。以後加了 drift，才照畫畫小鎮的 `tools/run_tests.sh`（pubspec 的 sqlite 那段不能 commit）。
- 完整流程和截圖：`flutter test test/flow_test.dart`，截圖在 `app/build/screenshots/`。
- 示範影片（每一版都要給使用者）：在 `app/` 裡 `flutter test test/demo/demo_video_test.dart --dart-define=DEMO=true`（約 5～10 分鐘，要 ffmpeg），再在專案根目錄 `python3 tools/demo_audio.py` 把背景音樂和音效混進去。輸出 `app/build/demo/demo.mp4`；`chapters.txt` 是每一段開始的格數（每秒 10 格），用來剪新功能的片段。

## 程式在哪裡
- `app/lib/core/`：字形（`glyphs.dart`）、判斷寫對（`writing.dart`）、寵物和成長規則（`pets.dart`、`game.dart`：還有玩的時間 `Sitting`、休息 `restSince`、家長關卡的鎖 `GateLock`）、存檔、聲音（`sounds.dart`：媒體音量、不搶聲音焦點、音樂一個接一個換）、語音（`voice.dart`：只念最新的一句）、`providers.dart`（`busyProvider` 正在寫的字、`hiddenProvider` APP 在背景）。
- `app/lib/app/`：路由和玩的時間（`app.dart` 的 `RestGuard`：家長模式、家長關卡、背景不算；關掉十分鐘內接著算；家長模式放著五分鐘或 APP 到背景就關上）、共用元件（`widgets.dart`：`speak`、`HushOnLeave` 離開畫面只停自己的話、`Later` 等語音念完、`BackKey` 返回鍵）。
- `app/lib/features/`：開場故事（`story`）、寵物的家（`home`）、選字（`letters`）、寫字四關（`write`）、字母圖鑑（`book`）、找字母（`find`）、休息（`rest`）、家長關卡和家長模式（`parent`）。
- 測試：`screens_test.dart` 是檢查程式後加的（玩的時間、返回鍵、語音、過半夜、小手機、家長關卡）；`safety_test.dart` 也檢查語音的設定、不備份、打包時的權限。
- 字形：`design/glyphs/glyphs.py` 產生 `app/assets/glyphs.json`，筆順規則在 `docs/letters.md`。
- 圖：`design/art/`（Python 畫 SVG，繪本風格）；聲音：`design/sounds/make_sounds.py`。

## 目前的狀態（2026-11-26）
- 0.2.1 已發布。0.2.2 做好了、**還沒發布**（在工作分支 `claude/relaxed-albattani-6mbwpz` 上，推 `main` 要先問使用者）。本機的分析、全部測試、完整流程（手機和平板）都過了。
- 0.2.2 是檢查兄弟 APP 以後的修正：
  - 新的「每次可以玩多久」（家長設 10／15／20／30 分鐘）：寵物想睡覺的休息畫面（`features/rest/`，圖 `items/paper_pencil.svg`、聲音 `yawn.wav`）。
  - 語音：按「下一個」新的字不會被切掉、「看」等念完才換「點」、離開畫面只停自己的話、背景不說話、語音啟動時只念最新的一句。
  - 返回鍵不會關掉 APP；過了半夜任務和大餐正常；家長改任務個數當天就變；小手機左邊那排不會被擋住；「點」最後一顆星星後多點不出錯；學會幾個字的獎勵不超過全部的字。
  - 家長關卡：答錯鎖 1、5、15 分鐘，關掉 APP 也記得；家長模式放著五分鐘或 APP 到背景就關上。
  - 聲音用媒體音量（靜音、震動也有聲音）、不互相打斷；Android 11 以後的語音設定；不跟著手機備份；打包時多檢查相機、麥克風、聯絡人、照片的權限。
- 還沒在真手機上試過：語音（Android 11 以後有沒有聲音、「L, lion」念完才換步驟）、靜音或震動時的聲音、休息畫面和打哈欠的聲音、返回鍵。
