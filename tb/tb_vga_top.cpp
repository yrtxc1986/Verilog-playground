#include "Vvga_top.h"
#include "verilated.h"
#ifdef VM_TRACE_ENABLED
#include "verilated_vcd_c.h"
#endif

#include <cstdint>
#include <cstdio>
#include <cstdlib>
#include <cstring>

static constexpr int H_ACTIVE = 640;
static constexpr int H_FP     = 16;
static constexpr int H_SYNC   = 96;
static constexpr int H_TOTAL  = 800;

static constexpr int V_ACTIVE = 480;
static constexpr int V_FP     = 10;
static constexpr int V_SYNC   = 2;
static constexpr int V_TOTAL  = 525;

static constexpr int BORDER_L = 64;
static constexpr int NES_W    = 256;
static constexpr int NES_H    = 240;

// 256x240 測試圖案（RGB444）：
// - 外框 1 像素白線（方便確認 0 與 255 / 0 與 239 邊界有無切齊）
// - 中間 8 條彩色直條 + 棋盤格紋理（方便驗證水平/垂直 2x 放大與 Ping-Pong 切換）
static uint16_t nes_pattern(int nx, int ny) {
    if (nx == 0 || nx == NES_W - 1 || ny == 0 || ny == NES_H - 1) {
        return 0xFFF; // 白色外框
    }
    static constexpr uint16_t bars[8] = {
        0xF00, 0x0F0, 0x00F, 0xFF0, 0x0FF, 0xF0F, 0xF80, 0x8AF
    };
    uint16_t base = bars[(nx / 32) & 7];
    // 每 16x16 像素交錯調暗一點，形成棋盤格
    if (((nx >> 4) ^ (ny >> 4)) & 1) {
        uint16_t r = ((base >> 8) & 0xF) >> 1;
        uint16_t g = ((base >> 4) & 0xF) >> 1;
        uint16_t b = (base & 0xF) >> 1;
        return static_cast<uint16_t>((r << 8) | (g << 4) | b);
    }
    return base;
}

static void save_ppm(const char* path, const uint16_t* fb) {
    FILE* f = std::fopen(path, "wb");
    if (!f) {
        std::fprintf(stderr, "Warning: failed to open %s\n", path);
        return;
    }
    std::fprintf(f, "P6\n%d %d\n255\n", H_ACTIVE, V_ACTIVE);
    for (int i = 0; i < H_ACTIVE * V_ACTIVE; ++i) {
        uint16_t c = fb[i];
        uint8_t rgb[3] = {
            static_cast<uint8_t>(((c >> 8) & 0xF) * 17),
            static_cast<uint8_t>(((c >> 4) & 0xF) * 17),
            static_cast<uint8_t>((c & 0xF) * 17),
        };
        std::fwrite(rgb, 1, 3, f);
    }
    std::fclose(f);
}

int main(int argc, char** argv) {
    Verilated::commandArgs(argc, argv);

    auto* top = new Vvga_top();
#ifdef VM_TRACE_ENABLED
    Verilated::traceEverOn(true);
    auto* tfp = new VerilatedVcdC();
    top->trace(tfp, 99);
    tfp->open("sim/vga_top.vcd");
    vluint64_t vcd_time = 0;
#endif

    auto tick = [&](bool record_vcd) {
        top->clk = 0;
        top->eval();
#ifdef VM_TRACE_ENABLED
        if (record_vcd) tfp->dump(vcd_time++);
#endif
        top->clk = 1;
        top->eval();
#ifdef VM_TRACE_ENABLED
        if (record_vcd) tfp->dump(vcd_time++);
#endif
    };

    // 同步 Reset 4 拍
    top->rst = 1;
    top->ppu_we = 0;
    top->ppu_x = 0;
    top->ppu_buf_sel = 0;
    top->ppu_rgb = 0;
    for (int i = 0; i < 4; ++i) {
        tick(false);
    }
    top->rst = 0;
    top->eval();

    static uint16_t fb[H_ACTIVE * V_ACTIVE];
    std::memset(fb, 0, sizeof(fb));

    long hsync_low_cnt = 0;
    long vsync_low_cnt = 0;
    long video_on_cnt  = 0;
    long checked_px    = 0;
    long errors        = 0;

    // 跑 2 幀：Frame 0 暖機並在 VBlank 預填 NES 第 0 行；Frame 1 做全幀 420,000 拍逐拍斷言驗證
    constexpr int TOTAL_FRAMES = 2;
    for (int frame = 0; frame < TOTAL_FRAMES; ++frame) {
        for (int y = 0; y < V_TOTAL; ++y) {
            for (int x = 0; x < H_TOTAL; ++x) {
                // 1) 在上升緣前檢查目前這一拍的組合輸出（對應座標 x, y）
                if (frame == 1) {
                    int exp_hsync = (x >= H_ACTIVE + H_FP && x < H_ACTIVE + H_FP + H_SYNC) ? 0 : 1;
                    int exp_vsync = (y >= V_ACTIVE + V_FP && y < V_ACTIVE + V_FP + V_SYNC) ? 0 : 1;
                    int exp_von   = (x < H_ACTIVE && y < V_ACTIVE) ? 1 : 0;

                    uint16_t exp_rgb = 0x000;
                    if (exp_von && x >= BORDER_L && x < BORDER_L + NES_W * 2) {
                        int nx = (x - BORDER_L) >> 1;
                        int ny = y >> 1;
                        exp_rgb = nes_pattern(nx, ny);
                    }

                    if (top->pixel_x != x || top->pixel_y != y ||
                        top->hsync != exp_hsync || top->vsync != exp_vsync ||
                        top->video_on != exp_von || top->vga_rgb != exp_rgb) {
                        if (errors < 10) {
                            std::fprintf(
                                stderr,
                                "[FAIL] (x=%d, y=%d): got px=(%d,%d) hsync=%d vsync=%d von=%d rgb=%03X | "
                                "exp hsync=%d vsync=%d von=%d rgb=%03X\n",
                                x, y,
                                (int)top->pixel_x, (int)top->pixel_y,
                                (int)top->hsync, (int)top->vsync,
                                (int)top->video_on, (int)top->vga_rgb,
                                exp_hsync, exp_vsync, exp_von, exp_rgb
                            );
                        }
                        ++errors;
                    }

                    if (top->hsync == 0) ++hsync_low_cnt;
                    if (top->vsync == 0) ++vsync_low_cnt;
                    if (top->video_on == 1) ++video_on_cnt;
                    if (x < H_ACTIVE && y < V_ACTIVE) {
                        fb[y * H_ACTIVE + x] = static_cast<uint16_t>(top->vga_rgb);
                    }
                    ++checked_px;
                }

                // 2) 模擬 PPU 寫入「下一條」NES 掃描線至閒置的那條 Ping-Pong Buffer：
                //    - y == 524（VBlank 最後一行）：預填 NES 第 0 行 -> buf 0
                //    - y 為偶數 (0, 2, ..., 476)：VGA 正讀 buf (y/2)%2，PPU 同時寫 NES (y/2 + 1) -> 另一條 buf
                top->ppu_we = 0;
                if (y == V_TOTAL - 1 && x < NES_W) {
                    top->ppu_we      = 1;
                    top->ppu_buf_sel = 0;
                    top->ppu_x       = static_cast<uint8_t>(x);
                    top->ppu_rgb     = nes_pattern(x, 0);
                } else if (y < V_ACTIVE - 2 && (y % 2 == 0) && x < NES_W) {
                    int next_nes_y   = (y >> 1) + 1;
                    top->ppu_we      = 1;
                    top->ppu_buf_sel = static_cast<uint8_t>(next_nes_y & 1);
                    top->ppu_x       = static_cast<uint8_t>(x);
                    top->ppu_rgb     = nes_pattern(x, next_nes_y);
                }

                // 只錄製 Frame 1 的前 4 條掃描線進 VCD，保持波形檔輕巧好開啟
                bool record_vcd = (frame == 1 && y < 4);
                tick(record_vcd);
            }
        }
    }

#ifdef VM_TRACE_ENABLED
    tfp->close();
    delete tfp;
#endif
    top->final();
    delete top;

    save_ppm("sim/vga_top.ppm", fb);

    std::printf("=== VGA Sync + 2x Line Doubler Verification ===\n");
    std::printf("Checked clocks (Frame 1): %ld / %d\n", checked_px, H_TOTAL * V_TOTAL);
    std::printf("HSYNC low clocks        : %ld (expected %d)\n", hsync_low_cnt, H_SYNC * V_TOTAL);
    std::printf("VSYNC low clocks        : %ld (expected %d)\n", vsync_low_cnt, V_SYNC * H_TOTAL);
    std::printf("VIDEO_ON clocks         : %ld (expected %d)\n", video_on_cnt, H_ACTIVE * V_ACTIVE);
    std::printf("Preview image           : sim/vga_top.ppm\n");

    if (errors == 0 &&
        hsync_low_cnt == H_SYNC * V_TOTAL &&
        vsync_low_cnt == V_SYNC * H_TOTAL &&
        video_on_cnt  == H_ACTIVE * V_ACTIVE) {
        std::printf("RESULT: ALL PASSED (0 errors across full 640x480@60Hz frame)!\n");
        return 0;
    } else {
        std::fprintf(stderr, "RESULT: FAILED (%ld errors)\n", errors);
        return 1;
    }
}
