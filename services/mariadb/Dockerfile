FROM mariadb:lts-ubi10

USER root

RUN mkdir -p /etc/mysql/certs && chown -R 999:999 /etc/mysql/certs

COPY --chmod=755 entrypoint.sh /usr/local/bin/entrypoint.sh
COPY mariadb.conf /etc/mysql/conf.d/mariadb.cnf

USER 999

ENTRYPOINT ["/usr/local/bin/entrypoint.sh", "docker-entrypoint.sh"]
CMD ["mariadbd"]