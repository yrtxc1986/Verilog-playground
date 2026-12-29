# 專案交接與開發環境啟動指南（M1 定案 → VS Code 正式開發）

打包日期：2026-12-28

---

## 1. 當前進度快照

- **第一階段（純軟件模擬）**：`19 / 31`（`61%`）
  - **已完成**：
    - 模組一：數位邏輯基礎（5 / 5）
    - 模組二：SystemVerilog 核心與 C TB（7 / 7）
    - 模組三：8-bit CPU 架構與核心模組（6 / 6）
    - 里程碑 **M1 規格定案**：Ricoh 2A03 / MOS 6502（無 BCD、不含 APU）+ NES PPU（2C02 風格，256×240）經 2× Line Doubler 輸出標準 VGA 640×480@60Hz（RGB444），雙軌輸入（`$4016` 手把 + `$4020–$4021` 通用鍵盤）；第三階段採方案 3，聚焦 CPU 核心模組純三極管半實物聯調。
  - **下一步建議**：
    1. **建立 Verilator 專案骨架並推進 M2**：實作並以 C TB 驗證 6502 基礎元件（ALU 含 `N/V/Z/C`、暫存器組 `A/X/Y/SP/P`、16-bit PC）。
    2. **推進模組四 & 五**：學習 VGA 時序、2× Line Doubler、NES PPU 架構，以及 Verilator + SDL2 虛擬顯示器／鍵盤整合（銜接 M4–M5）。
- **第二階段（FPGA + 半實物聯調）**：`0 / 28`（規格與路線已對齊）
- **第三階段（純三極管核心模組化）**：`0 / 35`（已對齊 M1 方案 3 範圍）

---

## 2. 打包檔案清單

- `README.md`：三階段路線圖、核心設計原則、M1 系統規格與協作規則
- `stage1_checklist.md`：第一階段知識 Check List、個人化順序與完整學習日誌
- `stage2_checklist.md`：第二階段 FPGA 平台與半實物聯調 Check List
- `stage3_checklist.md`：第三階段純三極管分立電路 Check List
- `HANDOFF.md`：本交接文件

> 註：轉移至本地 VS Code 開發主機後，可移除 `README.md` 頂部「本平台僅用於討論…實際開發在外部環境進行」的限制說明，並保留其餘協作與小練習驗收規則。

---

## 3. VS Code 正式開發環境建議

### 建議安裝工具鏈（Linux / WSL2 / macOS）
- **模擬器**：`verilator`
- **C/C++ 建置**：`g++`（或 `clang++`）、`make`、`git`
- **虛擬顯示／輸入**：`libsdl2-dev`（macOS：`brew install sdl2`）
- **波形檢視**：`gtkwave`（檢視 `--trace` 產生的 `.vcd`）

### 建議 VS Code 擴充套件
- SystemVerilog 語法與 Linter（如 `Verilog-HDL/SystemVerilog/Bluespec SystemVerilog`）
- `C/C++`（`ms-vscode.cpptools`）
- 波形檢視擴充（選用，或直接使用 GTKWave）

### 建議專案目錄結構
```text
verilog-8bit-cpu-vga/
├── README.md
├── HANDOFF.md
├── stage1_checklist.md
├── stage2_checklist.md
├── stage3_checklist.md
├── rtl/          # SystemVerilog 模組（cpu/, ppu/, vga/, io/, top.sv）
├── tb/           # C 風格 Testbench 與 SDL2 虛擬 VGA / 鍵盤
├── rom/          # 測試組語與 .hex 機器碼（$readmemh 載入）
└── Makefile      # verilator --cc --exe --build [--trace] 建置腳本
```

---

## 4. 新環境 AI 協作接續提示詞（可直接複製）

```text
請先閱讀專案根目錄的 README.md、HANDOFF.md 與 stage1_checklist.md（以及 stage2/3_checklist.md）。
本專案目前已從純討論環境轉移至具備 VS Code 與 Verilator 工具鏈的開發主機，可進行實際撰寫、編譯與模擬驗證。
請延續 README.md 中的協作規則（繁體中文簡潔回覆；批改小練習時不直接給標準答案，僅提示問題並等我修改正確後再更新 Check List）。
目前已完成模組一至三與 M1 規格定案（進度 19/31），接下來我們準備開始正式開發（M2：6502 基礎元件實作與 Verilator 驗證，或模組四 VGA/PPU）。
```
