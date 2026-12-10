TARGET := Sonic3Funkin
OUTDIR := build
APPDIR := $(OUTDIR)/app
OBJDIR := $(OUTDIR)/obj

ifeq ($(OS),Windows_NT)
TOOLS := $(OO_PS4_TOOLCHAIN)/bin/windows
else
TOOLS := $(OO_PS4_TOOLCHAIN)/bin/linux
endif

LUAEXCLUDE := lua.c luac.c onelua.c ltests.c linit.c liolib.c loslib.c loadlib.c ldblib.c lcorolib.c lutf8lib.c
SRCS := main.c $(filter-out $(addprefix lua/,$(LUAEXCLUDE)),$(wildcard lua/*.c))
OBJS := $(patsubst %.c,$(OBJDIR)/%.o,$(SRCS))

CFLAGS := --target=x86_64-pc-freebsd12-elf -fPIC -funwind-tables -O2 -c -DLUA_USE_C89 -Ilua -isysroot $(OO_PS4_TOOLCHAIN) -isystem $(OO_PS4_TOOLCHAIN)/include
LDFLAGS := -m elf_x86_64 -pie --script $(OO_PS4_TOOLCHAIN)/link.x --eh-frame-hdr -L$(OO_PS4_TOOLCHAIN)/lib
LIBS := -lc -lkernel -lSceVideoOut -lScePad -lSceUserService

.PHONY: all clean

all: $(APPDIR)/eboot.bin

$(OBJDIR)/%.o: %.c
	@mkdir -p $(dir $@)
	clang $(CFLAGS) -o $@ $<

$(OUTDIR)/$(TARGET).elf: $(OBJS)
	ld.lld $(LDFLAGS) -o $@ $(OO_PS4_TOOLCHAIN)/lib/crt1.o $(OBJS) $(LIBS)

$(APPDIR)/eboot.bin: $(OUTDIR)/$(TARGET).elf main.lua sce_sys/icon0.png
	@mkdir -p $(APPDIR)/sce_sys
	$(TOOLS)/create-fself -in=$< -out=$(OUTDIR)/$(TARGET).oelf --eboot $@ --paid 0x3800000000000011
	cp main.lua $(APPDIR)/main.lua
	cp -r sce_sys/. $(APPDIR)/sce_sys/

clean:
	rm -rf $(OUTDIR)
