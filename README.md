# nac-nav-zh-tw：NAC 導航的繁體中文

*Traditional Chinese for the factory TomTom navigation of PSA NAC Wave4 units (firmware 44.07.33.32, tried with the Peugeot interface): road names on the map, a zhuyin (bopomofo) keyboard, and search with Chinese text. Factory files are never written; everything is applied at start and can be removed. **Tested in an emulator only, not yet in a car.***

> ⚠️ **目前只在電腦模擬環境驗證過，還沒有人裝上實車。** 在有實車結果之前，請不要把它當成可以直接安裝的成品。需要車機的 root 權限，自行承擔風險。

| 原本 | 套用後 |
|---|---|
| ![原廠導航顯示英文路名](docs/images/map-before.png) | ![導航顯示繁體中文路名](docs/images/map-after.png) |

| 注音鍵盤 | 中文搜尋 |
|---|---|
| ![注音鍵盤輸入「台北」與候選字](docs/images/zhuyin-keyboard.png) | ![搜尋「台北」的結果](docs/images/chinese-search.png) |

*模擬器畫面，位置是模擬的。選單的繁體中文來自下面的 nac-zh-tw。*

| 功能 | 說明 |
|---|---|
| 地圖中文路名 | 圖資本來就有繁體中文名稱，但導航程式沒有這個語言選項，只能顯示英文。這裡把它接上 |
| 注音鍵盤 | 在原廠鍵盤的語言清單（地球鍵）多一項「注音」，選了由系統記住；選單是繁體中文時預設就是注音。注音裡有「中/英」鍵；可省略聲調、可只打聲母，候選字依詞頻排序 |
| 中文搜尋 | 兩個字就開始找；名稱中間的字也找得到（原廠只能從第一個字開始比對） |

需要另外準備：

- **繁體中文選單**：[afu1986/nac-zh-tw](https://github.com/afu1986/nac-zh-tw)。本專案只處理導航與鍵盤，兩者互補，請先裝它。
- **含台灣的原廠圖資**。本專案不提供、也不含任何圖資。
- **root 權限**：見 [ludwig-v/open-my-nac](https://github.com/ludwig-v/open-my-nac)。

導航語音維持英文（韌體裡沒有中文語音）。

## 它怎麼運作，重開機後還在嗎

還在。它不改任何原廠檔，而是新增自己的檔案，每次開機由車機的 systemd 重新套用：

| 新增的東西 | 位置 | 作用 |
|---|---|---|
| 兩個小型函式庫 | `/opt/nac-nav-zh-tw/` | 導航程式啟動時一起載入，只在記憶體裡補上中文 |
| 兩個服務、三個服務設定 | `/etc/systemd/system/` | 開機時檢查版本、套用；確認有正常起來 |
| 鍵盤副本 | `/opt/nac-nav-zh-tw/Keyboard/` | 開機時用 bind mount 蓋在原廠鍵盤上，原檔還在底下 |

保護機制：

- 安裝時與每次開機都比對原廠檔的 SHA-256，**只認得 44.07.33.32**；其他版本拒絕安裝，韌體更新後自動停用。
- 導航程式啟動後 5 分鐘內又重新啟動，就立刻改用原廠狀態，直到下次開機；鍵盤所在的畫面程式也一樣，會換回原廠鍵盤。（原廠的復原機制會在第 4 次當機時清掉導航資料，不能讓它走到那裡。）
- 連續 3 次開機都發生這類當機，就完全停用，直到重新安裝。只是剛發動就熄火（例如挪車）不算當機；連續 10 次都沒撐到確認正常才會停用，用來防止車機不斷重開。
- `uninstall.sh` 會移除所有新增的東西。

和其他專案一起用：別人若也用 `LD_PRELOAD` 在導航裡載入函式庫（例如 [nac_unchained](https://github.com/Omelnyk55/nac_unchained) 的儀表地圖），會保留它並排在我們前面，先裝後裝都可以。這用替身函式庫測過，還沒和那些專案本身一起測。已經有別人蓋住或改過同一個鍵盤、或改過導航程式時，安裝程式會拒絕。

## 安裝與建置

安裝包在 [Releases](https://github.com/poterpan/nac-nav-zh-tw/releases)（`nac-nav-zh-tw.tar`），步驟見 [car/INSTALL.md](car/INSTALL.md)。可以先只跑 `sh install.sh --check`，它只檢查、不寫入任何東西。

自己建置：

```sh
./build.sh      # 需要 python3、curl、zig；產生 build/nac-nav-zh-tw/ 與 .tar
```

## 驗證到哪裡

| 項目 | 狀態 |
|---|---|
| 路名、注音、搜尋的功能 | 在 [psa-nac-emulator](https://github.com/DrumSlayers/psa-nac-emulator) 加上原廠導航程式與台灣圖資測過 |
| 安裝、移除、拒絕不認得的版本 | 用車機自己的 shell 與工具測過（`tests/test_install.sh`） |
| 斷電再開機後仍有效、當機後自動退回、與別人的函式庫並存、`/opt` 較晚掛上、移除後恢復原廠 | 用車機自己的 systemd 204 開機測過，導航程式以替身代替（`tests/test_boot.sh`） |
| 函式庫能載入真正的 GenKit 與 NavigationApp | 用車機自己的 glibc 2.18 測過 |
| **實車** | **尚未** |
| 標緻（Peugeot）以外的介面：Citroën、DS、Opel | 尚未 |
| 其他韌體版本、選單不是繁體中文時 | 尚未 |

```sh
tests/test_install.sh ROOTFS P2      # 約 15 秒
tests/test_boot.sh ROOTFS P2         # 約 3 分鐘，會下載 Debian 的 ARM 核心
```

`ROOTFS` 與 `P2` 是自己的 44.07.33.32 韌體解開後的系統與介面分割區（psa-nac-emulator 會產生），本專案不提供。

## 內容

- `src/zhnames.c` 中文路名；`src/zhsearch.c` 中文搜尋
- `keyboard/` 注音鍵盤。兩個 `.sed` 只有我們加的內容，安裝時套用在車機自己的原廠檔上
- `tools/` 從小麥注音的詞庫產生字詞與拼音表
- `car/` 在車機上執行的安裝程式與服務；`tests/` 測試

本專案不含任何韌體、圖資、語音或原廠檔案，也不繞過圖資授權或簽章檢查。與 Stellantis、TomTom 無關。截圖只用來說明功能，畫面中的原廠介面與地圖屬於各自的權利人。

## 授權

程式：MIT（見 `LICENSE`）。字詞資料來自 [小麥注音 McBopomofo](https://github.com/openvanilla/McBopomofo)（MIT，見 `tools/McBopomofo-LICENSE.txt`）。
