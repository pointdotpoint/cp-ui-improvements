# Shared helpers for the check/package scripts. Source, don't run.
#
# redscript-cli 0.5.31 exits 0 even when compilation or linting fails,
# so success is judged by its output instead of the exit code.

# redscript-cli must match the game's scc.exe: 0.5.32 for patch 2.5, 0.5.31 for patch 2.31. The
# wrong one can't read the game's script bundle ("failed to fill whole buffer").
#   RS_VER=0.5.31 CP2077_DIR=<a 2.31 install or a copy of its r6/cache + Codeware> scripts/check.sh
RS_VER="${RS_VER:-0.5.32}"

# rs_dir <version>: folder name under .tools/ (0.5.31 keeps the name it always had).
rs_dir() {
    if [[ "$1" == "0.5.31" ]]; then echo "redscript-src"; else echo "redscript-src-$1"; fi
}

# rs_build <tools dir> <version>: clones and builds that redscript-cli unless it's there already.
rs_build() {
    local dir="$1/$(rs_dir "$2")"
    [[ -x "$dir/target/release/redscript-cli" ]] && return 0
    echo "building redscript-cli v$2..."
    mkdir -p "$1"
    [[ -d "$dir" ]] || git clone -q --depth 1 --branch "v$2" https://github.com/jac3km4/redscript.git "$dir" || return 1
    (cd "$dir" && cargo build --release -q -p redscript-cli) || return 1
}

# rs_hint <log>: explains the error a mismatched compiler gives.
rs_hint() {
    grep -q "Failed to load the script cache" "$1" 2>/dev/null || return 1
    echo "redscript $RS_VER can't read this game's script bundle: set RS_VER to match its scc.exe" \
         "(0.5.32 for patch 2.5, 0.5.31 for patch 2.31), e.g. RS_VER=0.5.32 $0" >&2
}

# rs_compile <cli> <log> <compile args...>
# Runs a compile, writes the full output to <log>, fails unless the bundle was written.
rs_compile() {
    local cli="$1" log="$2"
    shift 2
    "$cli" compile "$@" > "$log" 2>&1
    local status=$?
    sed -i 's/\x1b\[[0-9;]*m//g' "$log"
    [[ $status -eq 0 ]] && grep -q "Output successfully saved" "$log"
}

# rs_lint <cli> <log> <lint args...>
rs_lint() {
    local cli="$1" log="$2"
    shift 2
    "$cli" lint "$@" > "$log" 2>&1
    local status=$?
    [[ $status -eq 0 ]] && grep -q "Lint successful" "$log"
}
