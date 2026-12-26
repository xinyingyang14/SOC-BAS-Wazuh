# Wazuh BAS 偵測缺口分析與規則優化

個人期末專案｜題目 9｜楊心穎 413580342

## 功能

在授權的課堂 Docker 實驗環境中，使用 WS01 的 Snoopy 指令紀錄格式，驗證 MITRE ATT&CK T1082（System Information Discovery）之 Wazuh 規則 100102。先以合成 BAS 事件重現缺口，再修正規則、以相同資料複測，並執行 WS01 的正常 hostname 指令驗證實際告警。此專案未執行 Caldera 攻擊劇本。

## 環境

- Windows PowerShell 5.1、WSL2、Docker 29.10.2、Docker Compose 5.8.1。
- 課堂教材 ai-bas-xdr-course 的 06-Lab套件/aibasxdr-lab，Wazuh 4.14.10。
- WS01（agent 002）、SRV01（agent 001），規則測試與實際事件以 WS01 為主。
- 實驗服務保留教材的 localhost 綁定；不需對外公開、不需 API Key。
- 資料流：WS01 → Snoopy / auth.log → Wazuh Agent → Wazuh Manager → 告警 JSON；合成事件透過 wazuh-logtest 測試解碼與規則匹配，不會實際執行測試資料中的命令。

## 重現

先依老師教材啟動 Lab，確認 docker compose ps 與 agent_control 顯示 WS01 已連線。PowerShell 進入本專案資料夾執行：

```powershell
powershell -ExecutionPolicy Bypass -File .\scripts\replay.ps1 -LabPath "$HOME\Downloads\ai-bas-xdr-course(1)\06-Lab套件\aibasxdr-lab"
powershell -ExecutionPolicy Bypass -File .\scripts\check-evidence.ps1
```

LabPath 依實際解壓縮位置修改。replay.ps1 只在既有課堂 Wazuh Manager 內暫時交換規則檔以重跑 logtest，先備份容器原規則，結束時恢復；不執行攻擊、不中斷 Manager。新輸出存到 results/rerun-*，不覆蓋繳交用實測證據。預期原始規則 ID 依序 100102、100100、100100、100100；新版依序 100102、100102、100100、100100；對照案例依序 100102、100100。

實際告警可在 Lab 目錄以 `docker compose exec -T ws01 sh -c 'hostname; true'` 產生正常查詢，再於 Manager 的 alerts.json 核對 agent.name、rule.id、data.command、事件 ID 與時間。此步驟需確認新版規則已實際載入 Manager。教材原匯出器只匯出等級 5 以上並排除特定 SCA 告警，故本次 level 3 告警以原始 JSON 的指定事件核對。

## 檔案

- rules/：修改前後的規則 XML 及 Snoopy decoder。
- data/：BAS 四筆合成輸入、個人兩筆對照輸入（課堂測試代稱）。
- results/：基準、指標、實測重現輸出。
- docs/evidence/：實際事件 JSON、原始日誌片段、本人截圖。
- [技術測試報告](docs/technical-test-report.md)

僅封裝課堂所需規則與測試證據，不納入完整 Lab、Docker 憑證、設定密碼或其他無關日誌。
