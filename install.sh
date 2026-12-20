#!/usr/bin/env bash
set -euo pipefail
umask 077
[ "$(id -u)" = 0 ] || { echo 'Run as root' >&2; exit 1; }
command -v systemctl >/dev/null
lib=/usr/local/lib/netnode
bin=/usr/local/bin/netnode
unit=/etc/systemd/system/netnode.service
config=/etc/net-node/config.json
install -d -m 755 "$lib"
mkdir -p /usr/local/bin
exec 9>"$lib/lock"
flock -n 9
action=${1:-install}
case "$action" in
uninstall)
  systemctl disable --now netnode.service
  rm -f "$unit" "$bin" "$lib/previous" "$lib/install.sh"
  systemctl daemon-reload
  echo 'Configuration and pending batches retained.'
  exit 0 ;;
rollback)
  test -x "$lib/previous"
  "$lib/previous" check
  install -m 755 "$lib/previous" "$bin.next"
  mv -f "$bin.next" "$bin"
  systemctl restart netnode.service
  exit 0 ;;
install|update) ;;
*) exit 2 ;;
esac
repo=${NETNODE_REPO:-oceanworldclient/NetNodeScript}
version=${2:-latest}
printf '%s\n' "$repo" | grep -Eq '^[[:alnum:]_.-]+/[[:alnum:]_.-]+$'
case "$version" in
  latest) ref=main ;;
  *) [[ "$version" =~ ^v[0-9][0-9A-Za-z._-]*$ ]] || { echo "Invalid version" >&2; exit 2; }
     ref=$version ;;
esac
url="https://raw.githubusercontent.com/$repo/$ref"
[[ $(uname -m) == x86_64 ]] || { echo 'Only Linux x86_64 is published' >&2; exit 1; }
for tool in curl sha256sum awk getent useradd groupadd; do
  command -v "$tool" >/dev/null || { echo "Missing: $tool" >&2; exit 1; }
done
tmp=$(mktemp -d)
trap 'rm -rf -- "$tmp"' EXIT
cd "$tmp"
pkg=netnode-linux-amd64
for f in SHA256SUMS "$pkg" netnode.service install.sh; do
  curl --proto '=https' --proto-redir '=https' -fsSL --retry 3 --connect-timeout 15 "$url/$f" -o "$f"
done
for f in "$pkg" netnode.service install.sh; do
  awk -v f="$f" '$2==f {print $1 "  " f}' SHA256SUMS | sha256sum -c -
done
mv "$pkg" netnode
chmod 755 netnode
./netnode version
if [ ! -e "$config" ]; then
  exec 8<>/dev/tty
  read -r -u 8 -p 'Panel URL (https://panel.example.com): ' host
  read -r -s -u 8 -p 'API key (hidden): ' key
  echo >&8
  read -r -u 8 -p 'Node IDs (e.g. 12,13): ' ids
  [[ "$ids" =~ ^[1-9][0-9]*(,[1-9][0-9]*)*$ ]] || { echo 'Invalid node IDs' >&2; exit 1; }
  for value in "$host" "$key"; do
    [[ "$value" != *[[:cntrl:]]* && "$value" != *'"'* && "$value" != *'\'* ]] || { echo 'Unsupported character in input' >&2; exit 1; }
  done
  IFS=, read -ra nodes <<< "$ids"
  {
    printf '{"NodeIP":"","Nodes":['
    sep=''
    for id in "${nodes[@]}"; do
      printf '%s{"ApiHost":"%s","ApiKey":"%s","NodeID":%s,"Timeout":60}' "$sep" "$host" "$key" "$id"
      sep=,
    done
    printf ']}\n'
  } > config.json
  unset key value
  NETNODE_CONFIG="$tmp/config.json" ./netnode check
else
  NETNODE_CONFIG="$config" ./netnode check
fi
if [ -x "$bin" ]; then
  install -m 755 "$bin" "$lib/previous"
fi
getent group netnode >/dev/null || groupadd --system netnode
id netnode >/dev/null 2>&1 || useradd --system -g netnode -d /var/lib/net-node -s /usr/sbin/nologin netnode
install -d -m 700 -o netnode -g netnode /etc/net-node /var/lib/net-node
if [ ! -e "$config" ]; then
  install -m 600 -o netnode -g netnode config.json "$config"
fi
chown netnode:netnode "$config"
chmod 600 "$config"
install -m 755 netnode "$bin.next"
if [ -f "$unit" ]; then cp "$unit" old.service; fi
install -m 644 netnode.service "$unit"
mv -f "$bin.next" "$bin"
systemctl daemon-reload
systemctl enable netnode.service
if ! systemctl restart netnode.service || ! (sleep 4; systemctl is-active --quiet netnode.service); then
  if [ -x "$lib/previous" ]; then
    install -m 755 "$lib/previous" "$bin.next"
    mv -f "$bin.next" "$bin"
    if [ -f old.service ]; then install -m 644 old.service "$unit"; fi
    systemctl daemon-reload
    systemctl restart netnode.service
  fi
  exit 1
fi
install -m 755 install.sh "$lib/install.sh.next"
mv -f "$lib/install.sh.next" "$lib/install.sh"
echo 'Check /etc/net-node/config.json and run netnode status.'
