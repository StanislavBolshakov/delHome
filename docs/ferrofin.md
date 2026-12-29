# Ferrofin

The media server, in the namespace `ferrofin`: the API of Jellyfin written
anew in Rust, which the clients of Jellyfin take as it is. The libraries of
films, series and music, with the database in SQLite and the accounts of
its own: no portal, the sign-in is the one of Ferrofin. Published by HOMIE
as `video.del.home` and `video.twistedminds.ru`; outside, nothing.

## The clients

The client of Jellyfin for webOS is a thin wrapper around the web
interface the server itself serves: it asks `/System/Info/Public` and
`/web/manifest.json`, then loads `/web` from the server. The interface is
the client of Jellyfin 12.4, and it identifies itself with the header
`Authorization`; a client that still sends `X-Emby-Authorization` is
refused at the sign-in.

## Where the data is

| What | Where |
|---|---|
| the configuration, the database, the accounts, the metadata of the library, the images of the trickplay | the volume `config`, 10 Gi on the NVMe |
| the segments of a transcoding | under the cache, on the same volume: a disk, not the memory of the node; gone when the session stops |
| the library | the volume `media`, 1 Ti on the disk of video: the volume the media server before it had, which the claim takes by its name |

The library is mounted read-only in Ferrofin. The files are brought in
by hand over SSH, under the directory of the claim on the node:

```sh
kubectl -n ferrofin get pv pvc-c6af31ec-61d3-4ff6-9d3b-356bd3097fae -o jsonpath='{.spec.local.path}{"\n"}'
```

and under it `movies/`, `shows/` and `music/`. Ferrofin finds a new file
at its next scan, or right away from its dashboard.

## The accounts

`admin` and `delirium`, local. Their passwords are in
`~/.secrets/ferrofin/` on the workstation; the one of the administrator
is in the Secret `ferrofin` as well, encrypted in the repository, and
seeds the first start of a new volume alone: an account that exists keeps
its password. They can be changed in the interface.

## The settings

Kept by Ferrofin on its volume and set through its interface: the name
of the server as the clients show it, `delHome` (with none set, they
show the name of the pod), Quick Sync Video for the decoding and the
encoding, the codecs of the hardware decoding the GPU of the node has
(H.264, HEVC, VC-1, MPEG-2, VP9 and AV1; AV1 it cannot encode), the
throttling of a transcoding, the encoding in HEVC off, the three
libraries. If the volume is ever new, they are set again there.

## The first start

The Exposure is applied together with the HelmRelease, and the Service is
made by the chart a minute later: HOMIE marks the Exposure degraded and
takes it up again at its pass against drift, ten minutes at most. The
route and the records of DNS appear then.

## The version 1.6.3

The stream of a file asked with `static=true` is served without a key:
anyone who can reach the route and knows the identifier of an item can
read the file. Everything else asks a key, and the route is inside the
LAN alone. A user who is not an administrator reads the configuration of
the server and the list of the users; neither holds a secret.
