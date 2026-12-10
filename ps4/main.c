#include <stdio.h>
#include <stdint.h>
#include <stdlib.h>
#include <string.h>
#include <sys/types.h>
#include <orbis/libkernel.h>
#include <orbis/VideoOut.h>
#include <orbis/Pad.h>
#include <orbis/UserService.h>
#include "lua.h"
#include "lualib.h"
#include "lauxlib.h"

#define WIDTH 1920
#define HEIGHT 1080
#define BUFFERS 2
#define ALIGN 0x200000
#define FRAME_STRIDE 0x800000
#define VIDEO_BUS_MAIN 0
#define VIDEO_PIXEL_FORMAT 0x80000000u

static int video = -1;
static int pad = -1;
static uint32_t *frames[BUFFERS];
static int current = 0;
static uint32_t buttons = 0;

static uint32_t pack(int r, int g, int b)
{
    if (r < 0) r = 0; if (r > 255) r = 255;
    if (g < 0) g = 0; if (g > 255) g = 255;
    if (b < 0) b = 0; if (b > 255) b = 255;
    return 0xFF000000u | ((uint32_t)r << 16) | ((uint32_t)g << 8) | (uint32_t)b;
}

static int initVideo(void)
{
    video = sceVideoOutOpen(ORBIS_USER_SERVICE_USER_ID_SYSTEM, VIDEO_BUS_MAIN, 0, NULL);
    if (video < 0) return -1;
    size_t total = (size_t)FRAME_STRIDE * BUFFERS;
    off_t phys = 0;
    if (sceKernelAllocateDirectMemory(0, sceKernelGetDirectMemorySize(), total, ALIGN, 3, &phys) < 0) return -2;
    void *base = NULL;
    if (sceKernelMapDirectMemory(&base, total, 0x03, 0, phys, ALIGN) < 0) return -3;
    void *addrs[BUFFERS];
    for (int i = 0; i < BUFFERS; i++) {
        frames[i] = (uint32_t *)((uint8_t *)base + (size_t)FRAME_STRIDE * i);
        addrs[i] = frames[i];
        memset(frames[i], 0, (size_t)WIDTH * HEIGHT * 4);
    }
    OrbisVideoOutBufferAttribute attr;
    sceVideoOutSetBufferAttribute(&attr, VIDEO_PIXEL_FORMAT, ORBIS_VIDEO_OUT_TILING_MODE_LINEAR, ORBIS_VIDEO_OUT_ASPECT_RATIO_16_9, WIDTH, HEIGHT, WIDTH);
    if (sceVideoOutRegisterBuffers(video, 0, addrs, BUFFERS, &attr) < 0) return -4;
    sceVideoOutSetFlipRate(video, 0);
    return 0;
}

static void present(void)
{
    sceVideoOutSubmitFlip(video, current, ORBIS_VIDEO_OUT_FLIP_VSYNC, 0);
    current = (current + 1) % BUFFERS;
    while (sceVideoOutIsFlipPending(video) > 0) sceKernelUsleep(200);
}

static int l_clear(lua_State *L)
{
    uint32_t c = pack((int)luaL_checknumber(L, 1), (int)luaL_checknumber(L, 2), (int)luaL_checknumber(L, 3));
    uint32_t *f = frames[current];
    for (int i = 0; i < WIDTH * HEIGHT; i++) f[i] = c;
    return 0;
}

static int l_rect(lua_State *L)
{
    int x = (int)luaL_checknumber(L, 1);
    int y = (int)luaL_checknumber(L, 2);
    int w = (int)luaL_checknumber(L, 3);
    int h = (int)luaL_checknumber(L, 4);
    uint32_t c = pack((int)luaL_checknumber(L, 5), (int)luaL_checknumber(L, 6), (int)luaL_checknumber(L, 7));
    int x0 = x < 0 ? 0 : x;
    int y0 = y < 0 ? 0 : y;
    int x1 = x + w > WIDTH ? WIDTH : x + w;
    int y1 = y + h > HEIGHT ? HEIGHT : y + h;
    uint32_t *f = frames[current];
    for (int j = y0; j < y1; j++) {
        uint32_t *row = f + (size_t)j * WIDTH;
        for (int i = x0; i < x1; i++) row[i] = c;
    }
    return 0;
}

static int l_pad(lua_State *L)
{
    lua_pushinteger(L, (lua_Integer)buttons);
    return 1;
}

static int l_time(lua_State *L)
{
    lua_pushinteger(L, (lua_Integer)(sceKernelGetProcessTime() / 1000));
    return 1;
}

static int l_size(lua_State *L)
{
    lua_pushinteger(L, WIDTH);
    lua_pushinteger(L, HEIGHT);
    return 2;
}

static int callGlobal(lua_State *L, const char *name, int withDelta, double dt)
{
    lua_getglobal(L, name);
    if (!lua_isfunction(L, -1)) {
        lua_pop(L, 1);
        return 0;
    }
    int n = 0;
    if (withDelta) {
        lua_pushnumber(L, dt);
        n = 1;
    }
    if (lua_pcall(L, n, 0, 0) != 0) {
        printf("lua error: %s\n", lua_tostring(L, -1));
        lua_pop(L, 1);
        return -1;
    }
    return 0;
}

static int shouldQuit(lua_State *L)
{
    lua_getglobal(L, "quit");
    int q = lua_toboolean(L, -1);
    lua_pop(L, 1);
    return q;
}

int main(void)
{
    setvbuf(stdout, NULL, _IONBF, 0);
    printf("sonic3-fnf-port\n");
    printf("ps4\n");

    sceUserServiceInitialize(NULL);
    scePadInit();
    int32_t user = 0;
    sceUserServiceGetInitialUser(&user);
    pad = scePadOpen(user, 0, 0, NULL);

    int v = initVideo();
    if (v < 0) {
        printf("video init failed: %d\n", v);
        return 1;
    }

    lua_State *L = luaL_newstate();
    if (!L) {
        printf("lua init failed\n");
        return 1;
    }
    static const luaL_Reg libs[] = {
        {"_G", luaopen_base},
        {LUA_TABLIBNAME, luaopen_table},
        {LUA_STRLIBNAME, luaopen_string},
        {LUA_MATHLIBNAME, luaopen_math},
        {NULL, NULL}
    };
    for (const luaL_Reg *lib = libs; lib->func; lib++) {
        luaL_requiref(L, lib->name, lib->func, 1);
        lua_pop(L, 1);
    }
    lua_register(L, "clear", l_clear);
    lua_register(L, "rect", l_rect);
    lua_register(L, "pad", l_pad);
    lua_register(L, "time_ms", l_time);
    lua_register(L, "size", l_size);

    if (luaL_dofile(L, "/app0/main.lua") != 0) {
        printf("lua load error: %s\n", lua_tostring(L, -1));
        return 1;
    }

    uint64_t last = sceKernelGetProcessTime();
    for (;;) {
        OrbisPadData data;
        memset(&data, 0, sizeof(data));
        if (pad >= 0 && scePadReadState(pad, &data) == 0) buttons = data.buttons;
        uint64_t now = sceKernelGetProcessTime();
        double dt = (double)(now - last) / 1000000.0;
        last = now;
        callGlobal(L, "update", 1, dt);
        if (shouldQuit(L)) break;
        callGlobal(L, "draw", 0, 0.0);
        present();
    }

    lua_close(L);
    return 0;
}
