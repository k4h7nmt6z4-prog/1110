# 設計部待辦（獨立資料庫版本）

網址：https://k4h7nmt6z4-prog.github.io/1110/

- 保留待規劃、待計算數量、已完成的既有流程。
- 新增案件編號、內外銷、客戶名稱、年度及「找客戶」跨分類查詢。
- 歷史案件唯讀、獨立統計，保留 Excel 原始狀態。不將歷史紀錄推定為待辦或已完成。

## 安全部署（僅限新建的 Supabase 專案）

1. 建立獨立專案，**不要連接舊資料庫**。
2. SQL Editor 執行 `supabase/secure_design_items.sql`。僅可於空白新專案執行。
3. 關閉公開使用者註冊；從 Authentication 建立使用者，並依 SQL 檔末尾註解將使用者加入允許名單。
4. 在新專案 SQL Editor 執行另外保存的私人歷史資料匯入 SQL；不得將資料檔置於公開儲存庫。
5. 在 `config.js` 填寫新專案 URL 與 publishable key；嚴禁使用 service_role 或資料庫密碼。
6. 驗證未登入無法讀取資料、已授權帳號可登入及查詢，確認歷史案件件數。確認後才合併至 main 並發布 GitHub Pages。

舊版 `supabase/design_items_all.sql` 與其他早期 SQL 為舊版遷移檔，不可在新專案執行。
