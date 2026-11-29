#!/bin/bash
# Exercise the streamed installer in an unrelated directory, without networking or installing anything.
set -euo pipefail
repo=$(cd "$(dirname "$0")/.." && pwd)
scratch=$(mktemp -d)
trap 'rm -rf "$scratch"' EXIT
mkdir -p "$scratch/bin" "$scratch/downloads" "$scratch/cwd"
cd "$scratch/cwd"
export DOWNLOADS="$scratch/downloads" APT_LOG="$scratch/apt.log"
deb=stayawake_1.2.0_all.deb
printf 'test package\n' > "$DOWNLOADS/$deb"
(cd "$DOWNLOADS" && sha256sum "$deb" > SHA256SUMS)
cat > "$scratch/bin/curl" <<'STUB'
#!/bin/bash
set -eu
url=${!#}
case "$url" in
  https://github.com/gabe-maxxing/stayawake/releases/latest)
    printf 'https://github.com/gabe-maxxing/stayawake/releases/tag/v1.2.0' ;;
  https://github.com/gabe-maxxing/stayawake/releases/download/v1.2.0/*)
    while [[ $1 != -o ]]; do shift; done
    cp "$DOWNLOADS/${url##*/}" "$2" ;;
  *) exit 1 ;;
esac
STUB
cat > "$scratch/bin/apt-get" <<'STUB'
#!/bin/bash
[[ $1 == install && $2 == -y && -s $3 ]] || exit 1
printf '%s\n' "$3" >> "$APT_LOG"
STUB
printf '#!/bin/bash\nexec "$@"\n' > "$scratch/bin/sudo"
chmod +x "$scratch/bin/"*
export PATH="$scratch/bin:$PATH"
bash < "$repo/install.sh"
grep -Fx "./$deb" "$APT_LOG"
rm "$APT_LOG"
printf 'damaged' >> "$DOWNLOADS/$deb"
if bash < "$repo/install.sh"; then echo 'Accepted corrupt package' >&2; exit 1; fi
test ! -e "$APT_LOG"
