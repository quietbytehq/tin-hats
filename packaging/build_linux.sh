#!/bin/sh
# Packages the exported Linux build (build/linux/tin-hats.x86_64) as
# tar.gz, .deb and, when appimagetool is available, an AppImage.
# Usage: packaging/build_linux.sh <version>
set -e
VERSION="${1:?version required}"
ROOT="$(cd "$(dirname "$0")/.." && pwd)"
BIN="$ROOT/build/linux/tin-hats.x86_64"
DIST="$ROOT/dist"
[ -f "$BIN" ] || { echo "missing $BIN - export the Linux preset first"; exit 1; }
mkdir -p "$DIST"

# tar.gz for any distribution
TMP="$(mktemp -d)"
mkdir -p "$TMP/tin-hats-$VERSION"
cp "$BIN" "$TMP/tin-hats-$VERSION/tin-hats"
cp "$ROOT/LICENSE" "$ROOT/NOTICE" "$TMP/tin-hats-$VERSION/"
tar -C "$TMP" -czf "$DIST/tin-hats-$VERSION-linux-x86_64.tar.gz" "tin-hats-$VERSION"

# .deb
DEB="$TMP/deb"
mkdir -p "$DEB/DEBIAN" "$DEB/usr/lib/tin-hats" "$DEB/usr/bin" "$DEB/usr/share/applications" \
  "$DEB/usr/share/icons/hicolor/512x512/apps" "$DEB/usr/share/doc/tin-hats"
cp "$BIN" "$DEB/usr/lib/tin-hats/tin-hats.x86_64"
chmod 755 "$DEB/usr/lib/tin-hats/tin-hats.x86_64"
cat > "$DEB/usr/bin/tin-hats" <<'WRAP'
#!/bin/sh
HERE="$(dirname "$(readlink -f "$0")")"
exec "$HERE/../lib/tin-hats/tin-hats.x86_64" "$@"
WRAP
chmod 755 "$DEB/usr/bin/tin-hats"
cp "$ROOT/packaging/tin-hats.desktop" "$DEB/usr/share/applications/tin-hats.desktop"
cp "$ROOT/assets/logo/tin-hats-512.png" "$DEB/usr/share/icons/hicolor/512x512/apps/tin-hats.png"
cp "$ROOT/LICENSE" "$ROOT/NOTICE" "$DEB/usr/share/doc/tin-hats/"
cat > "$DEB/DEBIAN/control" <<CTRL
Package: tin-hats
Version: $VERSION
Section: games
Priority: optional
Architecture: amd64
Maintainer: QuietByte <quietbyte.2026@gmail.com>
Description: Tin Hats - LAN tactical shooter
 A cover-based tactical shooter by QuietByte for offline and local
 network play. Green Force against Blue Force, no internet required.
CTRL
dpkg-deb --build --root-owner-group "$DEB" "$DIST/tin-hats_${VERSION}_amd64.deb" >/dev/null

# AppImage
TOOL="${APPIMAGETOOL:-$(command -v appimagetool || true)}"
if [ -n "$TOOL" ]; then
  APP="$TMP/TinHats.AppDir"
  mkdir -p "$APP/usr/bin"
  cp "$BIN" "$APP/usr/bin/tin-hats"
  cp "$ROOT/packaging/tin-hats.desktop" "$APP/tin-hats.desktop"
  cp "$ROOT/assets/logo/tin-hats-512.png" "$APP/tin-hats.png"
  printf '#!/bin/sh\nexec "$(dirname "$(readlink -f "$0")")/usr/bin/tin-hats" "$@"\n' > "$APP/AppRun"
  chmod 755 "$APP/AppRun" "$APP/usr/bin/tin-hats"
  ARCH=x86_64 "$TOOL" --appimage-extract-and-run "$APP" "$DIST/TinHats-$VERSION-x86_64.AppImage" >/dev/null
else
  echo "appimagetool not found - skipping the AppImage"
fi
rm -rf "$TMP"
ls -la "$DIST"
