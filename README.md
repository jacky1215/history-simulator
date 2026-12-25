# 歷史模擬器

一款以繁體中文呈現的架空歷史帝王決策遊戲。玩家選擇政權、帝王與開局時期，作出選擇並改變民心、國庫、軍備與朝局，最後走向不同結局。

## 遊玩

開啟 [`index.html`](index.html) 即可遊玩。存檔放在目前瀏覽器的 `localStorage`。

## 網頁發布

GitHub Pages 由 `.github/workflows/deploy.yml` 部署。每次推送到 `main` 後，GitHub Actions 會重新發布靜態網頁。

## 本機自動推送

`install-sync.ps1` 會建立目前 Windows 使用者登入時啟動的工作排程，背景執行 `sync-watch.ps1`。監看器會等待檔案變更穩定後建立 Git commit 並推送到 `origin/main`。Git 認證使用本機 Git Credential Manager；此專案不保存存取權杖。

安裝或手動啟動：

```powershell
powershell -NoProfile -ExecutionPolicy Bypass -File .\install-sync.ps1
```

## 年表

帝王與政權年表以教育部《重編國語辭典修訂本》的中國歷代帝王年表、朝代紀年表為基礎。分裂政權與個別年分依史料及紀年法可能有差異。
