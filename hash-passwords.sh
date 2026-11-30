#!/bin/sh
# Reads an unwrapped LDIF export (slapcat -o ldif_wrap=no) on stdin and writes it back with every
# cleartext userPassword replaced by an Argon2 hash. Values already carrying a {SCHEME} are kept.
set -eu

tmp=$(mktemp)
trap 'rm -f "$tmp"' EXIT

hash_value() {
  if [ "$(head -c1 "$tmp")" = "{" ]; then
    return 1
  fi
  printf 'userPassword: %s\n' "$(slappasswd -o module-load=argon2 -h '{ARGON2}' -T "$tmp")"
}

while IFS= read -r line; do
  case $line in
    "userPassword:: "*)
      printf '%s' "${line#userPassword:: }" | base64 -d >"$tmp"
      hash_value || printf '%s\n' "$line"
      ;;
    "userPassword: "*)
      printf '%s' "${line#userPassword: }" >"$tmp"
      hash_value || printf '%s\n' "$line"
      ;;
    *)
      printf '%s\n' "$line"
      ;;
  esac
done
