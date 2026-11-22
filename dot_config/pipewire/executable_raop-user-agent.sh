#!/usr/bin/env bash
#
# Build PipeWire's module directory with an AirPlay User-Agent in raop-sink.
#
# HomePod firmware 27.x answers every RTSP request whose User-Agent is
# "PipeWire/<version>" with 403 Forbidden, OPTIONS included, regardless of the
# Home access setting. The identical session labelled "AirPlay/..." gets 200 at
# OPTIONS, ANNOUNCE, SETUP and RECORD, and plays. module-raop-sink hard-codes
# the header (no raop.* property sets it), so the string is patched in a copy.
#
# pipewire.service runs this as ExecStartPre and points PIPEWIRE_MODULE_DIR at
# the result (see ~/.config/systemd/user/pipewire.service.d/). It lives in
# $XDG_RUNTIME_DIR and is rebuilt on every start from whatever is installed, so
# a PipeWire upgrade is picked up at the next restart instead of loading a
# module patched from an older build. Every other module is a symlink.
#
# Fails open: if the string is not found exactly once, the stock raop-sink is
# linked instead, so local audio always starts and only AirPlay is affected.

set -uo pipefail

src=/usr/lib/pipewire-0.3
dst=${XDG_RUNTIME_DIR:?}/pipewire-raop-ua
mod=libpipewire-module-raop-sink.so

rm -rf "$dst"
mkdir -p "$dst"
for f in "$src"/*; do
  ln -s "$f" "$dst/"
done

[[ -f $src/$mod ]] || exit 0
rm -f "$dst/$mod"

if ! python3 -I - "$src/$mod" "$dst/$mod" <<'EOF'
import re, sys
data = open(sys.argv[1], "rb").read()
found = re.findall(rb"PipeWire/[0-9][0-9.]*\x00", data)
if len(found) != 1:
    sys.exit(f"expected one PipeWire/<version> string, found {len(found)}")
old = found[0]
# Same byte length as the original, NUL-terminated: nothing after it moves.
new = b"AirPlay/1005.13.2"[: len(old) - 1].rstrip(b".")
new = new.ljust(len(old), b"\x00")
open(sys.argv[2], "wb").write(data.replace(old, new))
print("raop-sink User-Agent:", old[:-1].decode(), "->", new.rstrip(b"\0").decode())
EOF
then
  echo "raop-user-agent: patch failed, using the stock raop-sink" >&2
  rm -f "$dst/$mod"
  ln -s "$src/$mod" "$dst/$mod"
fi
exit 0
