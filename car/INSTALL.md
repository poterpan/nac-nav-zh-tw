# 安裝到車機

> ⚠️ 還沒有實車結果。第一次請在停車、電源穩定時進行，並先確認自己能用 SSH 登入 root、知道怎麼移除。

**先確認**

1. 韌體是 **44.07.33.32**。其他版本安裝程式會拒絕，不會寫入任何東西。
2. 已裝好繁體中文選單（`OVIP_zh-ZH.qm`）並選用「繁體中文」。
3. 車上的圖資有台灣。

**拷到車機並檢查**（`/tmp` 在記憶體，重開機就清空）

```sh
scp nac-nav-zh-tw.tar root@車機IP:/tmp/
ssh root@車機IP
cd /tmp && tar xf nac-nav-zh-tw.tar && cd nac-nav-zh-tw
sh install.sh --check      # 只檢查，不寫任何東西
```

沒有 `scp` 時：`ssh root@車機IP 'cat > /tmp/nac-nav-zh-tw.tar' < nac-nav-zh-tw.tar`

**安裝**

```sh
sh install.sh
```

看到 `Installed.` 後，把車機關掉再開。

**確認**

```sh
cat /run/nac-nav-zh-tw/log
```

應該有 `navigation: on`、`keyboard: on`，導航開起來約半分鐘後出現 `confirmed`。出現 `off` 表示已自動退回原廠狀態，後面有原因。`loads … too` 表示導航裡也有其他專案的函式庫，兩邊都會載入。

**移除**

```sh
cd /tmp/nac-nav-zh-tw && sh uninstall.sh      # 資料夾已清空就重新拷一次
```

然後關掉再開。移除時若出現 `/ stays writable until the next start` 是正常的：導航還開著舊檔案，重開後恢復唯讀。
