#!/bin/bash
set -euo pipefail
umask 077
name='MeGPT Local Development'
keychain="$HOME/Library/Keychains/login.keychain-db"
if security find-identity -p codesigning "$keychain" | grep -Fq "\"$name\""; then
  echo "已存在签名身份 $name"
  exit 0
fi
if security find-certificate -c "$name" "$keychain" >/dev/null 2>&1; then
  echo "同名证书已存在，但缺少可用的签名身份。请在钥匙串访问中检查其私钥。" >&2
  exit 1
fi
tmp="$(mktemp -d -t megpt-sign)"
trap 'rm -f "$tmp/local.key" "$tmp/local.pem" "$tmp/local.p12" "$tmp/req.cnf"; rmdir "$tmp"' EXIT
cat > "$tmp/req.cnf" <<'CONF'
[req]
distinguished_name = dn
prompt = no
x509_extensions = extensions
[dn]
CN = MeGPT Local Development
[extensions]
basicConstraints = critical,CA:FALSE
keyUsage = critical,digitalSignature
extendedKeyUsage = critical,codeSigning
subjectKeyIdentifier = hash
CONF
openssl req -x509 -newkey rsa:3072 -nodes -sha256 -days 3650 -config "$tmp/req.cnf" -keyout "$tmp/local.key" -out "$tmp/local.pem"
password="$(openssl rand -hex 32)"
printf '%s\n' "$password" | openssl pkcs12 -export -name "$name" -inkey "$tmp/local.key" -in "$tmp/local.pem" -passout stdin -out "$tmp/local.p12"
security import "$tmp/local.p12" -k "$keychain" -f pkcs12 -P "$password" -T /usr/bin/codesign
security find-identity -p codesigning "$keychain" | grep -F "\"$name\""
