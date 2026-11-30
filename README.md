# openldap-image

OpenLDAP 2.6 on Alpine for the media-stack directory (`ldap` in `core/`). Keycloak federates users
and groups into it, and Jellyfin authenticates against it.

## What it runs

- One `mdb` database for `LDAP_BASE_DN`, with `cn=admin,<base>` as its root DN.
- Schemas: core, cosine, inetorgperson.
- Overlays: `memberof` (groupOfNames/member → memberOf), `refint`, and `ppolicy` with
  `olcPPolicyHashCleartext`, so a cleartext `userPassword` write is stored as `{ARGON2}`.
- Anonymous users can bind and read the root DSE; users read their own entry; only the admin reads
  the directory.

## Environment

| Variable                   | Use                                                  |
| -------------------------- | ---------------------------------------------------- |
| `LDAP_BASE_DN`             | Suffix, e.g. `dc=dephekt,dc=net`                     |
| `LDAP_ADMIN_PASSWORD_FILE` | Admin password; applied on every start, so rotating it only needs a restart |
| `LDAP_LOG_LEVEL`           | slapd debug level (default `256`, stats)            |

Volumes: `/etc/openldap/slapd.d` (cn=config, created from `slapd.ldif.template` on first start)
and `/var/lib/openldap/openldap-data`. The config database is only writable by root over
`ldapi://%2Frun%2Fopenldap%2Fldapi` (`-Y EXTERNAL`).

## Importing an existing directory

`import` reads an LDIF export on stdin, hashes any cleartext `userPassword`, loads it into an empty
data volume and exits:

```bash
docker exec old-ldap slapcat -n1 -o ldif-wrap=no \
  | docker run --rm -i -e LDAP_BASE_DN=... -e LDAP_ADMIN_PASSWORD_FILE=/run/secrets/pw \
      -v <secret>:/run/secrets/pw:ro -v <config-vol>:/etc/openldap/slapd.d \
      -v <data-vol>:/var/lib/openldap/openldap-data ghcr.io/dephekt/openldap-image:<tag> import
```

It refuses to run against a data volume that already holds a database, or on empty input.
