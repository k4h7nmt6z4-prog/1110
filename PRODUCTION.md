# 設計部待辦｜正式版上線準備

本分支將預覽功能移到首頁，並改用 Supabase Auth 身分驗證。預覽頁保持原樣，只使用示範資料。正式首頁在未配置資料庫時會停在登入頁，不會讀取原模板資料庫。

## 上線順序
1. 使用自己的獨立 Supabase 專案。不得使用範本的 `config.js` 資料庫。
2. 如果已有案件表，先備份；在 SQL Editor 執行 `supabase/secure_design_items.sql`。不要執行舊版 `design_items_all.sql`（它包含匿名政策）。
3. Authentication > Users 建立一組本人帳號，關閉公開註冊；複製該帳號 User UID，依 SQL 檔尾註解將本人加入會員資料表。不要公開密碼或 UID。
4. 將自己專案的 Project URL 與 publishable key 設在 `production-config.js`；不可使用 secret/service_role key。
5. 在 Supabase Table Editor 私下匯入 Excel 整理後的 CSV；匯入歷史案件時設 `historical=true`。不要將實際公司資料提交到公開 GitHub。匯入前先核對欄位、空值與案件編號；匯入後核對 322 筆。年度不顯示於前端，保留來源欄位供資料核對。
6. 檢查陌生訪客無法透過資料 API 讀寫；登入本人帳號後驗證新增、修改、客戶查詢、歷史案件不可修改、統計和登出。使用測試案件，不修改正式資料。
7. 通過測試後才將此分支合併 main，正式入口為 https://k4h7nmt6z4-prog.github.io/1110/ 。預覽維持 /preview/。

**狀態：待獨立資料庫與本人帳號設定、實際權限及匯入驗證；尚未發布正式版。**
