# Ferrofin

The media server, in the namespace `ferrofin`: the API of Jellyfin written
anew in Rust, which the clients of Jellyfin take as it is. The libraries of
films and series, with the database in SQLite and the accounts of
its own: no portal, the sign-in is the one of Ferrofin. Published by HOMIE
as `video.del.home` and `video.twistedminds.ru`; outside, nothing.

## The clients

The client of Jellyfin for webOS is a thin wrapper around the web
interface the server itself serves: it asks `/System/Info/Public` and
`/web/manifest.json`, then loads `/web` from the server. The interface is
the client of Jellyfin 12.4, and it identifies itself with the header
`Authorization`; a client that still sends `X-Emby-Authorization` is
refused at the sign-in.

## The theme

The web client wears ElegantFin
(https://github.com/lscambo13/ElegantFin, GPL-2.0), a theme of CSS alone.
Its files are in `ferrofin/elegantfin/` of the repository: the theme as
it came from its release, the Inter it wants (under `fonts/`, SIL OFL
1.1), and `theme.css`, the entry of the site. That file imports the
theme and adds two things: the icons of Jellyfin itself, in place of the
ones the theme takes from Google, which on webOS are broken; and the
Inter from the files beside, in place of the one of Google. Flux makes a
ConfigMap of them and the pod takes it under the directory of the web
client: Ferrofin serves them at `/web/elegantfin`. Nothing is asked from
the outside, but for the sheet of styles of Google Fonts that the theme
imports in its first line: its faces lose to the ones of the site, and
it fails unnoticed when there is no way out.

The server keeps one line in its dashboard, Dashboard → Branding →
Custom CSS code, and gives it to every client:

```css
@import url("/web/elegantfin/theme.css");
```

It is set once, like the other settings kept on the volume. A client may
turn the CSS of the server off in its own settings, Display → Disable
server-provided custom CSS code.

An update of the theme is a new file of its release beside the old one
and the line of the import in `theme.css`: the volume follows, and the
pod is not made anew. To change the look further, add to `theme.css`
what the theme documents, its variables in `:root`. The icons of the
theme itself are `--iconPack: "Material Symbols Rounded"`, five
megabytes of them from Google.

## Where the data is

| What | Where |
|---|---|
| the configuration, the database, the accounts, the metadata of the library, the images of the trickplay | the volume `config`, 10 Gi on the NVMe |
| the segments of a transcoding | under the cache, on the same volume: a disk, not the memory of the node; gone when the session stops |
| the library | the volume `media`, 1 Ti on the disk of video: the volume the media server before it had, which the claim takes by its name |

The library is mounted read-only in Ferrofin, which brings nothing in
itself: Scryer hard-links into it what it imports and names the library as
`/media/movies` and `/media/series`; a file by hand goes over SSH, under the
directory of the claim on the node:

```sh
kubectl -n ferrofin get pv pvc-c6af31ec-61d3-4ff6-9d3b-356bd3097fae -o jsonpath='{.spec.local.path}{"\n"}'
```

and under it the tree that Transmission describes. Ferrofin finds a new
file when Scryer tells it the path, at its next scan, or right away from
its dashboard.

## The accounts

`delirium`, the administrator and the one account, local. Its password is
in `~/.secrets/ferrofin/delirium_password` on the workstation and in the
Secret `ferrofin`, encrypted in the repository, which seeds the first
start of a new volume alone: an account that exists keeps its password.
`FERROFIN_ADMIN_USER` names the account that start makes. The password
can be changed in the interface; the Secret and the workstation follow,
or a volume that is new gets the one before.

## The settings

Kept by Ferrofin on its volume and set through its interface: the name
of the server as the clients show it, `delHome` (with none set, they
show the name of the pod), Quick Sync Video for the decoding and the
encoding, the codecs of the hardware decoding the GPU of the node has
(H.264, HEVC, VC-1, MPEG-2, VP9 and AV1; AV1 it cannot encode), the
throttling of a transcoding, the encoding in HEVC off, the two libraries.
If the volume is ever new, they are set again there.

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
