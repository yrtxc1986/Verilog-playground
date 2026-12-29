# 8-bit CPU + VGA（從 SystemVerilog 到純三極管電腦）

本專案用於**學習 SystemVerilog**，目標是設計並逐步實現一台具備 **VGA 顯示輸出**與**鍵盤輸入**的 **8-bit 電腦**。

> **協作與對話說明**
> - 回覆請以**繁體中文簡潔回答**，聚焦於當前討論的模組或問題。
> - **小練習驗收規則**：批改小練習時，若內容有誤，**切勿直接給出標準答案或修正後的完整程式碼**；請僅指出問題所在或提供提示，**要求自行改正並重新提交，確認完全正確後才算完成**（方可更新 Check List 進度）。
> - **實作題存放規則**：後期的學習實作題，若與實際專案使用的模組規格或架構差異較大（僅為概念練習、不會直接沿用至正式系統），**切勿放入 `rtl/` 資料夾**，請改放於 `Learning/` 目錄，以維持 `rtl/` 僅收錄正式專案模組。

---

## 三階段路線圖

| 階段 | 目標 | 說明 |
| :--- | :--- | :--- |
| **第一階段** | **純軟件模擬** | 使用 **SystemVerilog**（`.sv`）設計 8-bit CPU 與周邊核心，以 **C 風格撰寫 Testbench（TB）**實作虛擬 **VGA 顯示器**與**鍵盤輸入**，並透過 **Verilator** 編譯生成原生可執行檔進行互動模擬。 |
| **第二階段** | **FPGA 硬件平台 + 半實物聯調** | 將第一階段 SystemVerilog 核心部署至 FPGA，建立實體硬件平台；同時利用 FPGA 模擬第三階段「尚未完成」的模組，對已完成的分立電路模組進行逐塊驗證。 |
| **第三階段** | **純三極管核心模組化與半實物聯調** | 以 **DTL 或 TTL**（僅使用分立三極管與基本被動元件）實作 CPU 關鍵模組（如 ALU、暫存器、PC 等），逐步取代第二階段 FPGA 中的對應核心模組進行半實物聯調。 |

---

## 第一階段工具鏈與實作約定

- **HDL**：SystemVerilog（`.sv`），遵循可綜合子集（`logic`、`always_ff`、`always_comb`）。
- **Reset 約定**：全專案序向模組統一採用**同步高有效 `rst`**（`always_ff @(posedge clk)` 內以 `if (rst)` 同步重置）。
- **Testbench（TB）**：以 C 語言風格撰寫測試與虛擬周邊（VGA / 鍵盤）。
  - *註：Verilator 產出的模型介面為 C++（`V<top>.h`），因此 TB 主程式須以 `.cpp` 編譯（或用極薄的 C++ 入口封裝純 C 模組）。*
- **建置方式**：透過 `verilator --cc --exe --build`（需要波形時加 `--trace`）直接生成可執行模擬檔。

---

## 專案目錄結構與建置指令

```text
.
├── README.md
├── HANDOFF.md
├── stage1_checklist.md
├── stage2_checklist.md
├── stage3_checklist.md
├── Makefile          # 支援多模組單元測試、VCD 波形與 SDL2 虛擬顯示器／鍵盤
├── rtl/              # 正式專案 SystemVerilog 模組（cpu/, ppu/, vga/, io/, mem/, top.sv）
├── tb/               # C 風格 Testbench（tb_<TOP>.cpp）與 SDL2 虛擬周邊
├── rom/              # 測試組語與 .hex 機器碼（$readmemh 載入）
├── sim/              # Verilator 建置輸出（obj_dir_*）與 .vcd 波形檔
└── Learning/         # 學習用小練習與獨立實作題（與實際使用差異較大者放此處，不放入 rtl/）
```

### 常用 Make 指令

- 單元模擬（預設 `TOP=counter`，可指定 `rtl/` 及其子目錄內任一模組）：
  ```bash
  make sim TOP=alu
  ```
- 關閉 VCD 波形並啟用 SDL2（用於 M4/M5 虛擬 VGA 顯示與鍵盤互動）：
  ```bash
  make sim TOP=top SDL=1 TRACE=0
  ```
- 若 TB 有額外 C/C++ 輔助檔（如 `tb/vga_sdl.c`）：
  ```bash
  make sim TOP=top SDL=1 TRACE=0 TB_EXTRA="tb/vga_sdl.c"
  ```
- 靜態檢查（Lint）：
  ```bash
  make lint TOP=alu     # 檢查單一模組及其相依子模組
  make lint-all         # 檢查 rtl/ 下所有 .sv 檔
  ```
- 開啟波形／清理：
  ```bash
  make wave TOP=alu     # 使用 GTKWave 開啟 sim/alu.vcd
  make clean            # 清理當前 TOP 建置產物
  make clean-all        # 清理全部 sim/ 產物
  ```

---

## 核心設計原則（貫穿三階段）

為了讓 SystemVerilog 學習成果能無縫過渡到 FPGA 聯調與最終的純三極管實作，所有設計應遵循：

1. **1:1 模組化切分**
   - SystemVerilog 模組直接對應未來的實體功能板，例如：`Clock`、`PC`、`Registers`、`ALU`、`Control Unit`、`RAM/ROM`、`VGA`、`Keyboard`。
2. **統一且簡潔的匯流排介面**
   - 明確定義 8-bit 資料匯流排、16-bit 位址匯流排與基本控制訊號（如 `CLK`、`RST`、`R/W`、`NMI`、`IRQ`），確保第二階段 FPGA 可透過 GPIO 與第三階段實體模組混接。
3. **分立邏輯（DTL / TTL）友善（核心模組優先）**
   - 第一、二階段完整實現 6502 CPU 與 NES PPU + VGA 轉換；針對預計於第三階段純三極管化的核心模組（如 ALU、暫存器、PC），撰寫 SystemVerilog 時貼近基礎數位電路（基本邏輯閘、多工器、加法器、暫存器、計數器），保留可實際焊接與除錯的可行性。

---

## 系統規格（M1 已定案）

- **CPU 架構與指令集（ISA）**：**Ricoh 2A03 / MOS 6502 核心**（不含 APU，預留 `$4000–$4013`、`$4015` 空間）
  - 暫存器：`A`、`X`、`Y`、`SP`（8-bit，堆疊位於 `$0100–$01FF`）、`PC`（16-bit）、`P`（`N V - B D I Z C`，比照 2A03 關閉 BCD 十進位模式）
  - 指令集：完整 56 條官方指令（151 個官方 Opcode、13 種定址模式）
  - 中斷與重置向量：`NMI`（`$FFFA–$FFFB`）、`RESET`（`$FFFC–$FFFD`）、`IRQ/BRK`（`$FFFE–$FFFF`）
- **匯流排與記憶體映射（64 KB，對齊 NES NROM-256）**：`8-bit` 資料匯流排、`16-bit` 位址匯流排
  - `$0000–$07FF`（2 KB）：CPU 內部 RAM（含 Zero Page `$0000–$00FF`、Stack `$0100–$01FF`，鏡像至 `$1FFF`）
  - `$2000–$2007`（8 B）：PPU MMIO 暫存器（`PPUCTRL`～`PPUDATA`，鏡像至 `$3FFF`）
  - `$4014`（1 B）：OAM DMA（快速搬運 256 B Sprite 資料）
  - `$4016`（1 B）：NES 手把輸入（8 鍵移位暫存器）
  - `$4020–$4021`（2 B）：通用鍵盤 MMIO（`$4020` `KEY_STATUS`、`bit 0 = READY`；`$4021` `KEY_DATA` ASCII 鍵碼）
  - `$8000–$FFFF`（32 KB）：PRG-ROM（程式與中斷向量）
- **顯示輸出（NES PPU + VGA 轉換電路）**：
  - **PPU 核心（對齊 Ricoh 2C02）**：原生 **256×240@60Hz**；8 KB CHR Pattern Table（8×8 Tile、2-bit/pixel）、32×30 Nametable＋Attribute＋捲動（`PPUSCROLL`）、64 個 8×8 Sprite（OAM，每掃描線最多 8 個）、32 B Palette RAM → 6-bit NES 系統色碼查表轉 **RGB444**、VBlank 觸發 CPU `NMI`（以功能完整為目標，不追原機冷門硬體 Bug）。
  - **VGA 轉換（2× Line Doubler）**：以 Line Buffer 水平／垂直各放大 2 倍為 **512×480**，左右各補 64 px 黑邊，輸出標準 **VGA 640×480@60Hz**（`HSYNC`、`VSYNC`、`RGB444`）。
- **輸入介面（雙軌共存）**：
  - **NES 手把模式（`$4016`）**：鍵盤按鍵映射為 8 鍵移位暫存器（`A / B / Select / Start / Up / Down / Left / Right`）。
  - **通用鍵盤 MMIO（`$4020–$4021`）**：輪詢 `KEY_STATUS[0]`（`READY`），讀取 `KEY_DATA`（ASCII 鍵碼）後自動清除 `READY`。
- **第二階段 FPGA 平台**：開發板型號與工具鏈待定（搭配 RGB444 電阻 DAC 輸出實體 VGA，並保留半實物聯調 GPIO 介面）
- **第三階段電路邏輯**：採方案 3（聚焦 CPU 核心模組如 ALU、暫存器、PC 純三極管化，與 FPGA 半實物聯調）；DTL 或 TTL 細節、工作電壓與目標時脈待定
