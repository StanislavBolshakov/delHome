# Databases

Every service gets a database of its own on `pg-01` and a role that owns that
database and nothing else. A service declares both where it declares the rest
of itself, in the directory of its component; the operator creates them
and applies every change. `forgejo/database.yaml` of the cluster shows
how.

## A database and a role for a new service

1. In the directory of the component: a `Database` with `name`, `owner` and `cluster.name`, and a
   `DatabaseRole` of the same name with `login: true` and
   `password: {mode: secret, secret: <a Secret>}`.
2. That Secret in the namespace `postgres`: `kubernetes.io/basic-auth` with
   `username` and `password`, and the label `cnpg.io/reload`, which makes the
   operator apply a changed password.
3. Push. The operator does the rest:
   `kubectl -n postgres get database,databaserole`.

A file removed from Git leaves the database and the role in place: both
reclaim policies are `retain`. Dropping them is a step by hand.

## Connecting

`pg-01-rw.postgres.svc.cluster.local:5432`. TLS is mandatory; a client that
verifies the server (`sslmode=verify-full`) needs the CA that signed its
certificate: `ca.crt` of the Secret `pg-01-server-ca`. A Secret is not visible
from another namespace, so a service gets a copy in a ConfigMap of its own,
as `forgejo-pg-ca` does.

## Extensions

An extension the image carries (`vector`, `cube`, `earthdistance`, `pg_trgm`
and the rest) is listed in `extensions` of the `Database`, a dependency
before what needs it: the operator runs `CREATE EXTENSION` for each, in the
order of the list, with no cascade.

The operator also creates `pg_stat_statements` in every database, for its
own account of the statements. A service that refuses to make its schema in
a database holding anything else, as Scryer does, needs the extension
dropped from its database once, before its first start.

An extension the image does not carry can come as an image volume.
`postgres/cluster.yaml` does it for VectorChord: `spec.postgresql.extensions`
of the Cluster names the image and the directories inside it with the control
files and the library, and `spec.postgresql.shared_preload_libraries` has the
library preloaded next to the ones the operator manages. The image must be
built for the major of the cluster, for a glibc no newer than the one of its
image: the PostgreSQL image is the flavor `standard` on Debian 12 for that
reason, where the default is on Debian 11.
