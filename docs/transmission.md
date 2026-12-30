# Transmission

The client of torrents, in the namespace `transmission`: the downloads that
Scryer sends it and the ones added by hand. Its own interface, with a
password of its own, published by HOMIE as `torrent.del.home`; outside,
nothing.

## The tree of the media

The disk of video holds one tree, and three services see it: `movies/`,
`series/`, `downloads/complete/`, `downloads/incomplete/` and `torrents/`.
The claim of a volume lives in one namespace, so the volume is declared
once for each service over the same directory, the one the provisioner
made for the volume `media` of Ferrofin. In Transmission and in Scryer the
tree is `/data`; in Ferrofin, whose `/data` is its configuration, it is
`/media`.

| Path | What |
|---|---|
| `/data/torrents` | the downloads by hand: the directory by default |
| `/data/downloads/incomplete` | a download in progress, whatever its directory: the same disk, a move and not a copy |
| `/data/downloads/complete` | the downloads of Scryer, which names this directory for each of them |
| `/data/movies`, `/data/series` | the libraries, where Scryer hard-links what it imports |

Scryer works in `/data/downloads/complete` alone and does not see a torrent
by hand. The directory of one torrent is changed in the interface, in the
options of the torrent. The disk of video carries the directory only while
it is mounted: without the disk the pod does not start, and nothing is
written on the root disk, the NVMe or the HDD.

## Where the data is

| What | Where |
|---|---|
| the settings, the files of the torrents, the state of every download | the volume `config`, 1 Gi on the NVMe |
| the downloads and what is seeded | the tree of the media, on the disk of video: it can be brought in again |

A download and its seed survive a restart of the pod: the state is the files
of `/config`.

## The account

`delirium`, of the interface and of the calls of Scryer. The password is in
`~/.secrets/transmission/password` on the workstation and in the Secret
`transmission`, encrypted in the repository.

## The settings

The file of the ConfigMap `transmission-settings` is what the first start
copies onto the volume; from then on the settings are the file on the
volume, changed in the interface. Two of them come from the environment at
every start: the password, from the Secret, and the mask of the files.

## The peers

The port of the peers is not published: the node is behind the router, and
the client reaches the trackers and the peers from inside. It does not ask
the router to send the port to it by UPnP or NAT-PMP either: that would be
a change of the network, apart. A torrent that is not reachable from
outside downloads all the same.
