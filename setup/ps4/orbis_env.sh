if [ -z "${OO_PS4_TOOLCHAIN:-}" ] || [ ! -d "$OO_PS4_TOOLCHAIN" ]; then
	echo "::error::OO_PS4_TOOLCHAIN is not set or is not a directory" >&2
	return 1 2>/dev/null || exit 1
fi

case "$(uname -s)" in
	Linux) ORBIS_HOST=linux ;;
	Darwin) ORBIS_HOST=macos ;;
	*) ORBIS_HOST=windows ;;
esac

export ORBIS_HOST
export ORBIS_BIN_DIR="$OO_PS4_TOOLCHAIN/bin/$ORBIS_HOST"
export ORBIS_TARGET="x86_64-pc-freebsd12-elf"
export ORBIS_CC="${ORBIS_CC:-clang}"
export ORBIS_CXX="${ORBIS_CXX:-clang++}"
export ORBIS_LD="${ORBIS_LD:-ld.lld}"
export ORBIS_AR="${ORBIS_AR:-llvm-ar}"
export ORBIS_CFLAGS="--target=$ORBIS_TARGET -fPIC -funwind-tables -isysroot $OO_PS4_TOOLCHAIN -isystem $OO_PS4_TOOLCHAIN/include"
export ORBIS_CXXFLAGS="$ORBIS_CFLAGS -isystem $OO_PS4_TOOLCHAIN/include/c++/v1"
export ORBIS_LDFLAGS="-m elf_x86_64 -pie --script $OO_PS4_TOOLCHAIN/link.x --eh-frame-hdr -L$OO_PS4_TOOLCHAIN/lib"
export ORBIS_CRT="$OO_PS4_TOOLCHAIN/lib/crt1.o"
export ORBIS_LIBS="-lc -lkernel -lc++"
export ORBIS_FSELF_EXTRA="${ORBIS_FSELF_EXTRA:-}"

ORBIS_FSELF_TOOL=""
for tool in create-fself create-eboot; do
	if [ -x "$ORBIS_BIN_DIR/$tool" ]; then
		ORBIS_FSELF_TOOL="$ORBIS_BIN_DIR/$tool"
		break
	fi
done
export ORBIS_FSELF_TOOL

export ORBIS_GP4_TOOL="$ORBIS_BIN_DIR/create-gp4"

orbis_pkgtool() {
	if [ -x "$ORBIS_BIN_DIR/PkgTool.Core" ]; then
		"$ORBIS_BIN_DIR/PkgTool.Core" "$@"
	elif [ -f "$ORBIS_BIN_DIR/PkgTool.Core.dll" ]; then
		dotnet "$ORBIS_BIN_DIR/PkgTool.Core.dll" "$@"
	else
		echo "::error::PkgTool.Core not found in $ORBIS_BIN_DIR" >&2
		return 1
	fi
}

orbis_fself() {
	if [ -z "$ORBIS_FSELF_TOOL" ]; then
		echo "::error::neither create-fself nor create-eboot found in $ORBIS_BIN_DIR" >&2
		return 1
	fi
	"$ORBIS_FSELF_TOOL" "$@"
}

export -f orbis_pkgtool orbis_fself
