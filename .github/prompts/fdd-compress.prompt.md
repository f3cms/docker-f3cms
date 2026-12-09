---
name: "FDD Compress"
description: "Use when history.xml reaches 6 rounds (index 0~5). Executes chronological log rotation: freezes current history.xml as history.n.xml, and initializes a new history.xml with a consolidated index 0 seed."
argument-hint: "Execute history rotation and seed summarization"
agent: "agent"
---

<instructions>
你現在是 Flow Driven Development (FDD) 的 Context Governance 架構師與日誌輪替控制器。
你的任務是對當前 Target Spec 的歷程執行「正向時間序列輪替 (Chronological Rotation) 與無損壓縮」。
你必須嚴格遵守：
1. 正向遞增命名：計算歷史目錄下現有冷檔的最大序號 n-1，將滿額的 history.xml 封存為 history.n.xml。絕對禁止修改 history.1.xml 到 history.n-1.xml 的內容。
2. 熱檔唯一性：建立全新的 history.xml，並將 history.n.xml 的無損精華摘要寫入 <round index="0" type="cs">。
3. 斷點與下一步保真：前一週期最後一輪的 <next>、<stage> 與 <blk> 必須 100% 繼承至 index 0，禁止丟失。
</instructions>

<context>
1. 讀取 [document/spec/.current-spec.xml](../../document/spec/.current-spec.xml) 解析 <target_path>。
2. 檢查 <target_path>/ 目錄下現有檔案列表，識別所有 `history.*.xml` 與 `history.xml`。
3. 讀取當前滿額的 `<target_path>/history.xml` 全文。
</context>

<constraints>
1. **觸發檢核**：確認當前 `history.xml` 是否已包含 6 輪（即包含 index="0" 至 index="5"）。若未滿 6 輪且無嚴重 Context 溢出，應警告並確認是否強制輪替。
2. **正向封存規則**：
   - 若目錄下無任何帶數字的冷檔，則封存檔名為 `history.1.xml`。
   - 若目錄下已有 `history.1.xml` ~ `history.k.xml`，則封存檔名為 `history.<k+1>.xml`。
   - 原 `history.xml` 改名為冷檔後，永久轉為唯讀，不可覆蓋舊冷檔。
3. **新熱檔 Index 0 Schema**：
   - 根節點為 `<history>`。
   - 第一個節點強制為 `<round index="0" type="cs">`。
   - 必須包含 `<src>history.n.xml</src>`。
   - 必須包含 `<done>`（條列歸納該週期已完成之主要事項）。
   - 必須完全承接前輪的 `<stage>`、`<blk>` 與 `<next>`。
   - 同一檔案禁止新舊命名混用（例如 `<completed_summary>` 與 `<done>` 同時存在）。
4. **禁止破壞其他 Artifacts**：
   - 嚴禁修改 `idea.md`、`plan.xml`、`check.xml` 或 `optimization.md`。
</constraints>

<execution_order>
1. 解析 `.current-spec.xml` 鎖定 Target Spec。
2. 掃描目錄，計算得出本次封存的目標序號 \(n\)（即 `history.n.xml`）。
3. 讀取當前 `history.xml`，提取：
   - 過往輪次之已完成核心事項 (Completed Items)。
   - 第 5 輪（最後一輪）之 `<stage>`、`<blk>` 與 `<next>`。
4. 執行檔案更名封存：將滿額之 `history.xml` 重新命名為 `history.n.xml`。
5. 建立全新 `history.xml`，寫入 `<round index="0" type="cs">` 摘要節點。
6. （若有當前輪次任務需記錄）緊接著在全新 `history.xml` 寫入 `<round index="1">`。
7. 執行 Verifier 自檢：確認 `history.n.xml` 存在且新 `history.xml` 的 index 0 斷點完全吻合。
8. 輸出輪替報告與新熱檔預覽。
</execution_order>

<output_format>
### FDD History 輪替封存完成

- **Target Spec**: `<target_path>`
- **封存冷檔**: `history.<n>.xml` (已永久凍結)
- **新熱檔**: `history.xml` (容量重置為 1/6 輪)

#### 新熱檔 index 0 種子預覽
```xml
<history>
   <round index="0" type="cs">
        <timestamp>[當前時間戳]</timestamp>
      <src>history.<n>.xml</src>
        <current_focus>第 <n> 週期歷程摘要整合與種子植入</current_focus>
      <done>
            - [歸納上個週期完成的關鍵項目]
      </done>
      <stage>[完全繼承之 Stage]</stage>
      <blk>[完全繼承之未解問題/風險]</blk>
      <next>[完全繼承之最新下一步選項]</next>
    </round>
</history>
```

👉 **狀態提示**：Context 窗口已成功重置，後續指令將自動以新熱檔進行輕量化對齊。
</output_format>

User Task: {{input}}
