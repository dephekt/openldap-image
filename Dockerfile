FROM docker.io/alpine:3.24

RUN apk upgrade --no-cache && apk add --no-cache \
      openldap \
      openldap-back-mdb \
      openldap-clients \
      openldap-overlay-memberof \
      openldap-overlay-ppolicy \
      openldap-overlay-refint \
      openldap-passwd-argon2 \
    && rm -f /etc/openldap/slapd.conf /etc/openldap/slapd.ldif \
    && install -d -o ldap -g ldap -m 700 /etc/openldap/slapd.d /var/lib/openldap/openldap-data /run/openldap

COPY slapd.ldif.template /etc/openldap/slapd.ldif.template
COPY entrypoint.sh hash-passwords.sh /usr/local/bin/

EXPOSE 389
VOLUME ["/etc/openldap/slapd.d", "/var/lib/openldap/openldap-data"]
ENTRYPOINT ["/usr/local/bin/entrypoint.sh"]
