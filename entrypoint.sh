#!/bin/sh
set -eu

: "${LDAP_BASE_DN:?LDAP_BASE_DN is required}"
: "${LDAP_ADMIN_PASSWORD_FILE:?LDAP_ADMIN_PASSWORD_FILE is required}"

CONF=/etc/openldap/slapd.d
DATA=/var/lib/openldap/openldap-data

root_pw_hash=$(slappasswd -o module-load=argon2 -h '{ARGON2}' -T "$LDAP_ADMIN_PASSWORD_FILE")

if [ ! -e "$CONF/cn=config.ldif" ]; then
  ROOT_PW_HASH=$root_pw_hash awk '
    function sub_all(s, key, val,   out, i) {
      out = ""
      while ((i = index(s, key)) > 0) {
        out = out substr(s, 1, i - 1) val
        s = substr(s, i + length(key))
      }
      return out s
    }
    {
      line = sub_all($0, "${LDAP_BASE_DN}", ENVIRON["LDAP_BASE_DN"])
      print sub_all(line, "${ROOT_PW_HASH}", ENVIRON["ROOT_PW_HASH"])
    }
  ' /etc/openldap/slapd.ldif.template | slapadd -n0 -F "$CONF"
else
  printf 'dn: olcDatabase={1}mdb,cn=config\nchangetype: modify\nreplace: olcRootPW\nolcRootPW: %s\n' "$root_pw_hash" \
    | slapmodify -n0 -F "$CONF" >/dev/null
fi

if [ "${1:-}" = import ]; then
  if [ -e "$DATA/data.mdb" ]; then
    echo "import: $DATA already holds a database" >&2
    exit 1
  fi
  ldif=$(mktemp)
  hash-passwords.sh >"$ldif"
  if ! grep -q '^dn:' "$ldif"; then
    echo "import: no entries on stdin" >&2
    rm -f "$ldif"
    exit 1
  fi
  slapadd -n1 -F "$CONF" -q -l "$ldif"
  rm -f "$ldif"
fi

chown -R ldap:ldap "$CONF" "$DATA" /run/openldap

[ "${1:-}" = import ] && exit 0

exec slapd -d "${LDAP_LOG_LEVEL:-256}" -h "ldap:/// ldapi://%2Frun%2Fopenldap%2Fldapi" -F "$CONF" -u ldap -g ldap
