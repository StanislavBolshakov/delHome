# Jellyfin

The media library, in the namespace `jellyfin`: films, series and music,
with the database in SQLite and the accounts of its own. Published by
HOMIE as `video.del.home` and `video.twistedminds.ru`; outside, nothing.

## Where the data is

| What | Where |
|---|---|
| the configuration, the database, the metadata, the accounts | the volume `config`, 10 Gi on the NVMe |
| the images and the segments of the streams | the volume `cache`, 5 Gi on the NVMe, made again when lost |
| the files of a transcoding | a directory in the memory of the node, 2 Gi at most, gone with the pod |
| the library | the volume `media`, 1 Ti on the disk of video: one disk, brought in again from elsewhere when it fails |

The library is mounted read-only in Jellyfin. The files are brought in
by hand over SSH, under the directory of the claim on the node:

```sh
kubectl -n jellyfin get pv -o jsonpath='{.items[?(@.spec.claimRef.name=="media")].spec.local.path}{"\n"}'
```

and under it `movies/`, `shows/` and `music/`, three directories the pod
makes when they are missing. Jellyfin finds a new file at its next scan,
or right away from its dashboard.

## The accounts

`admin` and `delirium`, local. Their passwords are in
`~/.secrets/jellyfin/` on the workstation; they can be changed in the
interface.

## The settings

Kept by Jellyfin on its volume and set through its interface: Quick Sync
Video for the encoding and the decoding, the tone mapping of the HDR, the
encoding of AV1 off (the GPU cannot encode it), the pods of Traefik as
the proxies known, the three libraries. If the volume is ever new, they
are set again there. The twelfth version has no DLNA and no plugin that
is not its own.
