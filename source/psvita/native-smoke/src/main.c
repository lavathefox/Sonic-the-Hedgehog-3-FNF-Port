#include <psp2/ctrl.h>
#include <psp2/kernel/processmgr.h>
#include <psp2/kernel/threadmgr.h>
#include <vita2d.h>

int main(int argc, char *argv[])
{
    SceCtrlData pad;
    vita2d_pgf *font;

    sceCtrlSetSamplingMode(SCE_CTRL_MODE_ANALOG);
    vita2d_init();
    vita2d_set_clear_color(RGBA8(8, 18, 40, 255));
    font = vita2d_load_default_pgf();

    while (1)
    {
        sceCtrlPeekBufferPositive(0, &pad, 1);

        if (pad.buttons & SCE_CTRL_START)
            break;

        vita2d_start_drawing();
        vita2d_clear_screen();
        vita2d_draw_rectangle(64, 64, 832, 416, RGBA8(0, 38, 255, 255));
        vita2d_draw_rectangle(80, 80, 800, 384, RGBA8(8, 18, 40, 255));

        if (font != 0)
        {
            vita2d_pgf_draw_text(font, 270, 220, RGBA8(255, 255, 255, 255), 1.4f, "SONIC 3 FNF PORT");
            vita2d_pgf_draw_text(font, 260, 270, RGBA8(120, 200, 255, 255), 1.0f, "PLAYSTATION VITA GRAPHICS TEST");
            vita2d_pgf_draw_text(font, 300, 340, RGBA8(255, 220, 80, 255), 1.0f, "PRESS START TO EXIT");
        }

        vita2d_end_drawing();
        vita2d_swap_buffers();
        sceKernelDelayThread(16666);
    }

    if (font != 0)
        vita2d_free_pgf(font);

    vita2d_fini();
    sceKernelExitProcess(0);
    return 0;
}
