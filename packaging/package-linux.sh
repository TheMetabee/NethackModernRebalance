#!/bin/sh
# Build a self-contained Linux playtest package of this fork.
# Run from a clean checkout:  sh packaging/package-linux.sh
# It changes generated makefiles only.  Output goes to packaging/out/.
set -eu

top=$(cd "$(dirname "$0")/.." && pwd)
name=nethack-rebalance-linux-$(uname -m)
out=$top/packaging/out
game=$out/$name

rm -rf "$out"
mkdir -p "$out"
cd "$top"
sh sys/unix/setup.sh sys/unix/hints/linux.501

# Use paths relative to the game directory, so the package can be unpacked
# anywhere.  The launcher below makes that directory current.
sed -i -e 's|-DHACKDIR=\\"$(HACKDIR)\\"|-DHACKDIR=\\".\\"|' \
       -e 's|-DSYSCF_FILE=\\"$(HACKDIR)/sysconf\\"|-DSYSCF_FILE=\\"sysconf\\"|' \
       src/Makefile util/Makefile
grep -q 'DSYSCF_FILE=\\"sysconf\\"' src/Makefile

make WANT_WIN_TTY=1 WANT_WIN_CURSES=1 HACKDIR="$game" SHELLDIR= install

cp dat/license README "$game/"
cat > "$game/play.sh" <<'EOF'
#!/bin/sh
here=$(cd "$(dirname "$0")" && pwd)
NETHACKDIR=$here
export NETHACKDIR
cd "$here" && exec ./nethack "$@"
EOF
chmod 755 "$game/play.sh"

tar -C "$out" -czf "$out/$name.tar.gz" "$name"
echo "Created $out/$name.tar.gz"
