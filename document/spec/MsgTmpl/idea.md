# 訊息樣板 (MsgTmpl) - idea.md

<overview>
### 1. 背景與問題定義 (Problem Statement)
在傳統通知系統中，訊息內容往往與發送管道（LINE/SMS）以及目標病患名單強行綁定，導致樣板無法跨模組複用。此外，訊息樣板內的動態變數（如 `{{patient_name}}`, `{{appointment_date}}`）若缺乏**「變數字典 (Variable Dictionary)」**的標準合約與 DoR (Definition of Ready) 門檢機制，極易引發變數名稱混亂、前台輸出 `null` 或未經授權變數寫入等異常。
同時，因漸強實驗室 MAAC 平台未提供 Message Template 自動同步之公開 API，外部樣板改由營運人員於 MAAC 後台手動建立維護，並在系統中透過 `external_maac_id` 欄位進行單向識別碼對應。
</overview>

<target_outcome>
### 2. 目標結果 (Target Outcome)
建立獨立的 **`MsgTmpl` (訊息樣板)** 模組，作為純粹的 **「內容藍圖與變數容器 (Content Blueprint & Variable Container)」**，並掛載標準的 **「變數字典 (Variable Dictionary)」** 管理機制。
本模組徹底與發送管道與名單解耦，專注於：
* **標準變數字典與語彙合約**：定義系統允許使用的標準變數集，包含變數代碼 (`variable_code`)、型別、來源實體映射、預設備援值 (`default_fallback`) 與資安敏感度等級 (`sensitivity_level`)。
* **DoR 自動化門檢機制**：樣板儲存時自動解析 `{{variable_code}}`，對照字典嚴格阻斷未授權或拼寫錯誤的變數寫入。
* **動態渲染與資安防護**：提供動態樣板渲染引擎，支援 null 值自動替換為 Fallback 預設值，並根據發送管道 (LINE vs. 明文簡訊) 攔截過度敏感之臨床變數。
* **版本控制與稽核**：實作樂觀鎖版本控制 (`version`) 與 `tbl_msgtmpl_log` 版次變更稽核日誌。
* **MAAC 手動識別碼對應**：提供 `external_maac_id` 欄位供人工對應，不發起任何外部自動化 API 同步請求。
* **依賴防禦機制**：被「待發送 (SCHEDULED)」或「執行中 (PROCESSING)」發訊任務引用的樣板，強制禁止刪除或停用；已被啟用樣板引用的字典變數，禁止任意變更代碼或刪除。
</target_outcome>

<scope>
### 3. 範圍 (Scope)
* **變數字典管理 (Variable Dictionary)**：維護標準變數定義 (`variable_code`, `variable_name`, `source_entity`, `data_type`, `default_fallback`, `sensitivity_level`)。
* **樣板結構與 DoR 變數門檢**：維護樣板代碼 (`code`)、名稱與內文；儲存前由 DoR 門檢比對字典，非法即拒絕存檔 (HTTP 400)。
* **樣板動態渲染與安全過濾**：Context 缺漏時自動填補 `default_fallback`；簡訊管道發送時自動遮蔽 `SENSITIVE_CLINICAL` 變數。
* **版本控制與稽核**：每次內文更新自動遞增 `version`，並記錄至 module-owned `tbl_msgtmpl_log`。
* **依賴防禦機制**：刪除/停用樣板時，反查 `tbl_msg_task` 是否有未完成任務引用，若有則阻斷 (HTTP 409 Conflict)。
* **Gene Panel Headless 後台管理介面**：實作 `www/f3cms/tmpls/msgtmpl/[list|editor].html`，以 `rMsgTmpl` JSON API 串接，包含變數選擇小工具；不經過 Outfit。
</scope>

<non_scope>
### 4. 非範圍 (Non-Scope)
* **不指定發送管道**：樣板主檔內不儲存固定 `channel_type`，管道決定留給發訊任務與 Scheduler Worker 動態路由。
* **不包含目標名單與排程**：不處理發送對象病患清單、預計發送時間與發送狀態。
* **不發起 MAAC API 自動同步**：不透過網路自動呼叫漸強 MAAC API 建立或修改樣板。
* **不執行實際底層發送**：不包含呼叫電信商 SMS Gateway 或 LINE Messaging API 的發訊邏輯。
</non_scope>

<core_objects>
### 5. 核心物件與模組邊界 (Core Objects & Module Boundaries)
* **`tbl_msg_variable_dictionary` (變數字典實體)**：
  * `id` (PK, bigint)
  * `variable_code` (變數代碼，小寫蛇形，如 `patient_name`, `appointment_date`)
  * `variable_name` (顯示名稱)
  * `source_entity` (來源實體，如 `Patient`, `Appointment`)
  * `data_type` (`STRING`, `DATETIME`, `NUMBER`, `CURRENCY`)
  * `default_fallback` (預設備援值，如「親愛的病患」)
  * `sensitivity_level` (`PUBLIC`, `INTERNAL`, `SENSITIVE_CLINICAL`)
  * `status` (`Enabled`, `Disabled`)
* **`tbl_msgtmpl` (樣板主檔 - MTB: `msgtmpl`)**：
  * `id` (PK, bigint)
  * `code` (樣板代碼，Unique Slug)
  * `category` (`MARKETING`, `CLINICAL`)
  * `external_maac_id` (漸強 MAAC 樣板對應編號，手動維護)
  * `version` (樂觀鎖版本號，整數)
  * `status` (`Enabled`, `Disabled`, `Draft`)
* **`tbl_msgtmpl_lang` (樣板多語系內容表)**：
  * `id` (PK, bigint)
  * `parent_id` (FK -> `tbl_msgtmpl.id`)
  * `lang` (`tw`, `en`)
  * `title` (訊息標題)
  * `content` (帶有 `{{variable_code}}` 佔位符之內文藍圖)
* **`tbl_msgtmpl_variable` (樣板變數關聯表 - Track A)**：
  * `id` (PK, bigint)
  * `template_id` (FK -> `tbl_msgtmpl.id`)
  * `variable_id` (FK -> `tbl_msg_variable_dictionary.id`)
</core_objects>

<actors_and_roles>
### 6. 角色與參與者 (Actors and Roles)
* **系統架構師 / 管理員**：維護變數字典，定義標準變數與資安敏感度。
* **營運與醫療後台同仁**：透過 Gene Panel 後台介面編輯訊息樣板，並手動填入 `external_maac_id`。
* **發訊任務模組 (`MsgTask`)**：引用樣板作為內容藍圖，並在執行期傳入 Context 呼叫渲染引擎。
</actors_and_roles>

<data_and_state>
### 7. 資料與狀態影響 (Data and State Implications)
* **實體正規化與表分解**：嚴格拆分主表 `tbl_msgtmpl` 與語系表 `tbl_msgtmpl_lang`，符合 F3CMS 的 `fMsgTmpl` 自動化處理。
* **樂觀鎖併發控制**：更新主表時比對 `version`，儲存成功時自動 `version + 1`。
* **雙向依賴完整性**：刪除樣板時反查 `tbl_msg_task`；刪除字典變數時反查 `tbl_msgtmpl_variable`。
</data_and_state>

<constraints_and_dependencies>
### 8. 限制與依賴 (Constraints and Dependencies)
* **F3CMS 命名規範**：模組名稱為 `MsgTmpl`，主表代碼 `Feed::MTB = 'msgtmpl'`，後台 HTML 樣板路徑為 `www/f3cms/tmpls/msgtmpl/[list|editor].html`。
* **佔位符語法**：統一採用雙大括號 `{{variable_code}}`，變數代碼一律使用小寫蛇形命名。
</constraints_and_dependencies>

<risks_and_open_questions>
### 9. 風險與處置 (Risks & Mitigation)
* **變數拼寫錯誤或未註冊**：一律由 `kMsgTmpl::validateDoR()` 門檢強行阻斷，回傳 HTTP 400。
* **病患資料缺失導致空字串**：渲染引擎強制套用字典之 `default_fallback`，杜絕前台出現空白或 `null`。
* **簡訊管道洩漏敏感臨床個資**：`SENSITIVE_CLINICAL` 變數在 SMS 管道強制降級為安全提示連結。
</risks_and_open_questions>

<scenarios>
### 10. 實例化規格情境 (Specification by Example, SBE)

#### SBE-MSGTMPL-01: 建立訊息樣板並通過變數字典 DoR 門檢 (Mainline)
* **Given** 變數字典已啟用變數：`patient_name` (Fallback: "親愛的病患"), `appointment_date`, `doctor_name` (Fallback: "主治醫師")。
* **And** 資料庫不存在樣板代碼 `"TMPL_APPT_REMIND"`。
* **When** 管理員發送 `POST /api/msgtmpl/save` 建立樣板，內文為 `"【同心診所】{{patient_name}} 您好，提醒您明日 {{appointment_date}} 有 {{doctor_name}} 門診。"`
* **Then** DoR 門檢通過，寫入 `tbl_msgtmpl` 與 `tbl_msgtmpl_lang`，設定 `version: 1`, `status: "Enabled"`。
* **And** 寫入 `tbl_msgtmpl_variable` 關聯紀錄，API 回傳 HTTP 201 Created。

#### SBE-MSGTMPL-02: 樣板內文包含未註冊變數致 DoR 門檢失敗 (Boundary)
* **Given** 變數字典 **未註冊** 代碼為 `unknown_var` 之變數。
* **When** 管理員發起建立或更新樣板請求，內文含有 `{{unknown_var}}`。
* **Then** DoR 門檢攔截寫入請求，API 回傳 HTTP 400 Bad Request。
* **And** 響應 Payload 明確提示："內文包含未註冊變數 {{unknown_var}}，請先至變數字典註冊"。

#### SBE-MSGTMPL-03: 變數動態渲染與空值預設備援替換 (Boundary)
* **Given** 變數 `patient_name` 之 `default_fallback` 為 `"親愛的病患"`。
* **And** 樣板 `"TMPL_WELCOME"` 內文為 `"{{patient_name}} 您好，歡迎加入同心星艦。"`
* **When** 呼叫渲染引擎，傳入之 Context 中 `patient_name` 為 `null` 或空字串。
* **Then** 渲染引擎自動套用預設值，產出 `"親愛的病患 您好，歡迎加入同心星艦。"`。

#### SBE-MSGTMPL-04: 資安敏感變數跨管道發送攔截與降級 (Boundary)
* **Given** 變數 `lab_result_summary` 之 `sensitivity_level` 為 `SENSITIVE_CLINICAL`。
* **When** 任務渲染引擎指定以 **明文簡訊 (SMS)** 管道渲染包含此變數之樣板。
* **Then** 系統偵測到簡訊管道資安限制，自動將該變數替換為安全提示語 `"【請登入病人平臺檢視檢驗報告】"`。

#### SBE-MSGTMPL-05: 變數字典刪除/停用之依賴防禦 (Boundary)
* **Given** 變數 `appointment_date` 正被狀態為 `Enabled` 的樣板 `"TMPL_APPT_REMIND"` 所引用。
* **When** 管理員嘗試刪除或停用該變數。
* **Then** 系統反查 `tbl_msgtmpl_variable` 發現依賴關係，阻斷操作並回傳 HTTP 409 Conflict。

#### SBE-MSGTMPL-06: 樣板編輯與手動 external_maac_id 維護及樂觀鎖版次遞增 (Mainline)
* **Given** 樣板 `"TMPL_APPT_REMIND"` 目前 `version` 為 1。
* **When** 管理員更新內文並填入 `external_maac_id = "MAAC_TMPL_8899"`，送出存檔。
* **Then** 樂觀鎖驗證通過，資料更新成功，`version` 自動遞增為 2。
* **And** 異動履歷寫入 `tbl_msgtmpl_log`。

#### SBE-MSGTMPL-07: 依賴防禦 —— 阻斷刪除被排程中任務引用之樣板 (Boundary)
* **Given** 樣板 `"TMPL_APPT_REMIND"` 正被狀態為 `SCHEDULED` 的發訊任務所引用。
* **When** 管理員發起刪除樣板請求。
* **Then** 系統反查 `tbl_msg_task` 發現依賴，阻斷刪除並回傳 HTTP 409 Conflict。

#### SBE-MSGTMPL-08: 管理者檢視後台樣板清單 HTML 頁面 (Mainline)
* **Given** 管理者已成功登入後台系統並具備存取權限。
* **When** 瀏覽器請求 `GET /msgtmpl/list`。
* **Then** Gene Panel 清單頁透過 `rMsgTmpl::do_list()` 取得標準 JSON 封包。
* **And** 頁面正確呈現樣板列表 Grid 與篩選工具列，前端不經過 Outfit。

#### SBE-MSGTMPL-09: 管理者檢視樣板編輯 HTML 頁面並載入變數選擇小工具 (Mainline)
* **Given** 資料庫已有啟用之標準變數清單。
* **When** 瀏覽器請求 `GET /msgtmpl/editor?id=1`。
* **Then** Gene Panel 編輯器透過 `rMsgTmpl::do_get()` 與 `rMsgTmpl::do_save()` 讀寫資料，不經過 Outfit。
* **And** 頁面成功渲染包含 `external_maac_id` 欄位與變數選擇小工具 (Variable Palette)。
</scenarios>
