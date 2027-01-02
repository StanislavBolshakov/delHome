# Immich

The photo and video library, in the namespace `immich`: the server (the
interface, the uploads and the jobs in the background), the machine
learning (the search by the meaning of a text and the faces) and a Valkey
of its own, which keeps the queue of the jobs. Published by HOMIE as
`photo.del.home` and `photo.twistedminds.ru`; outside, nothing.

## Where the data is

| What | Where |
|---|---|
| the originals, the videos, the previews, the profiles | the volume `library`, 200 Gi on the HDD: the only copy |
| the users, the albums, the metadata, the vectors | the database `immich` on `pg-01`, with `vector` and `vchord` (`immich/database.yaml`) |
| the queue of the jobs | the volume `valkey`, 1 Gi on the HDD, with its log of the writes |
| the cache of the server, the models of the machine learning | `server-cache` 5 Gi and `ml-cache` 10 Gi on the NVMe, made again when lost |

The volumes are under local-path-provisioner: no quota, no resize, no
snapshot (docs/disaster-recovery.md).

## Signing in

`admin` (`admin@del.home`) is a local account: the way in when the portal
is out. Its password is `~/.secrets/immich/admin_password` on the
workstation.

Everybody else signs in by the portal, with the client `immich` of
Authelia. The registration by the portal is off: an account exists because
the administrator made it, in the administration of Immich, with the
address of the user at the portal, and the first sign-in by the portal
attaches to it. The sign-in by a password stays possible for every
account: `delirium`, an administrator by the portal, keeps its password in
`~/.secrets/immich/delirium_password` on the workstation.

## Configuration

`immich-config.yaml` is the configuration of the server as a file: what
it sets is locked at the interface of the web, everything else is edited
there. The secret of the client of OAuth is the environment of the server,
over the file.

The role of Immich on PostgreSQL is no superuser: the extensions are
created by its `Database`, and the backups of the database from the
interface are off. An update of Immich that needs a new extension gets it
in `extensions` of the `Database` first.

## The GPU

The server takes one slot of the GPU (the encode and the decode with QSV),
the machine learning one (OpenVINO). OpenVINO gives the GPU to a process
that is not root only as a member of the group `render` of the node: the
Deployment of the machine learning names that group among its groups.
