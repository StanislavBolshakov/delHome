# Scryer

The manager of the media, in the namespace `scryer`: it searches for
releases, sends them to Transmission, imports what came into the libraries
with hard links and tells Ferrofin to refresh. Its own interface, with
accounts of its own, published by HOMIE as `arr.del.home`; outside, nothing.

## Where the data is

| What | Where |
|---|---|
| the catalog, the queue of downloads, the settings, the plugins and their settings, the accounts | the database `scryer` on `pg-01` |
| `encryption.key`, the code of the plugins, the cache of images | the volume `config`, 2 Gi on the NVMe |
| the libraries and the downloads it reads | the tree of the media as `/data`, on the disk of video |

`encryption.key` encrypts the secrets Scryer keeps in its database: the key
of Ferrofin and the cookie of the account of NNM-Club. The file and the database belong together: one without the other loses
the secrets, which are then entered again. The key is made at the first
start.

## The database

`database.yaml` declares the database `scryer` and the role `scryer`, which
owns it and reaches it over TLS with the certificate checked against the
name of the instance: the copy of the CA is the ConfigMap `scryer-pg-ca`.
Scryer holds at most four connections (`SCRYER_POSTGRES_MAX_CONNECTIONS`)
and makes its schema itself, at the start of the pod, with its migrations.

A database made for Scryer is not empty: the operator of PostgreSQL puts
`pg_stat_statements` into every database, and Scryer refuses to make its
schema in a database that holds anything but its own ledger. Before the
first start, as the administrator of the instance:

```
kubectl -n postgres exec -it pg-01-1 -c postgres -- psql -U postgres -d scryer \
  -c 'drop extension pg_stat_statements'
kubectl -n scryer rollout restart deploy/scryer
```

## The accounts

`delirium` is the administrator and the one account. It is made at the
first start from `SCRYER_ADMIN_USERNAME` and `SCRYER_ADMIN_PASSWORD`, with
the password of the Secret `scryer`, which the first sign-in makes the user
replace. The password in use is in `~/.secrets/scryer/delirium_password`
on the workstation; the one of the Secret is the point of departure for a
database made anew, and an ordinary restart does not touch the password. A
password lost is replaced by a start with `SCRYER_ADMIN_PASSWORD_RESET`
set, the variable removed after it: the password of the Secret is
temporary again, and the sign-in makes the user replace it once more. The built-in account `admin` is turned off
by `SCRYER_DISABLE_DEFAULT_ADMIN`, which the service accepts because
another administrator with a password exists, and it signs in no more. The
password of the role is in the Secret `scryer-db`, of both namespaces, and
in `~/.secrets/scryer/db_password`.

## The plugins

The plugins come from the catalog of `scryer-media/scryer-plugins`, under
Settings → Plugins: Transmission (the line 3.0, the newest that Scryer
0.24.0 takes), Archive Extraction, Jellyfin / Silo (the refreshes of
Ferrofin), Advanced Indexers (the trackers of Cardigann by their
definitions), and the two built in, Newznab and Torznab. Their code is
compiled into the cache under `/config`.

## The client of downloads

Integrations → Download Clients: Transmission at
`transmission.transmission.svc.cluster.local:9091`, without an account,
no category and the directory `/data/downloads/complete`. The
plugin puts one label on every torrent Scryer adds, the facet of the
download (`movie` or `series`), and forces the directory; a category of the
client next to the directory it refuses, as the two describe different sets
of torrents. A torrent added by hand carries no such label and is not seen.

The form of the interface sends no empty category: with the field left empty
it sends nothing, the plugin takes its default `scryer-tv`, and *Test
connection* in the form refuses the client. The saved client works all the
same; it is written and changed through the API of Scryer, with the value
`{key: "category", stringValue: ""}` among the settings.

Routing (in the settings of Movies and of Series) sends both facets to
Transmission with no category of their own, and removes a completed download
once its seeding profile is met: the torrent and its files under
`/data/downloads/complete` go, the library keeps its hard link.

## Ferrofin

Integrations → Media Servers: the connection `Ferrofin`, of the provider
Jellyfin, at `http://ferrofin.ferrofin.svc.cluster.local:8096`, with the
address for the browser `https://video.del.home` and two maps of paths,
`/media/movies` and `/media/series` for `/data/movies` and `/data/series`:
Ferrofin sees the tree under `/media`. Sign-in through Ferrofin, the linking
of accounts and the adding of users are off.

The key is the one named `Scryer` among the keys of the API in the dashboard
of Ferrofin; its value is in `~/.secrets/scryer/ferrofin_api_key` on the
workstation. Under Integrations → Notifications the connection has a
subscription to Import Completed, File Renamed, File Deleted and Title Moved:
after each of them Scryer tells Ferrofin the path to refresh.

## Indexers

One, NNM-Club, under Integrations → Indexers as a definition of Cardigann.
The tracker is not reached from the network of the site directly: the
indexer carries the transport proxy `site`, an HTTP proxy of the network,
and through it goes the search and the file of a torrent alone, kilobytes
both; the traffic of the torrents is direct, their announce is reached
without the proxy. The definition is `Custom`: the definition of the
catalog of Cardigann with three changes. `followredirect: true`, since
the tracker gives the file of a torrent through a redirect onto another
host, which the engine follows only when the definition says so. `sds:
-1`, every torrent, where the catalog asks for the platinum ones alone.
The fifteen forums of the films for children and of the animated films,
of the foreign and the own cinema, are under `Movies` as well as under
`TV`, where the catalog has them alone: a film is asked for under
`Movies`, and the tracker answers nothing from a forum that is not asked
for. The Chronicles of Narnia and How to Train Your Dragon 2 are there.
The account is the setting `cookie`: the tracker asks a captcha at the
sign-in by the form, so the session of a browser is carried over instead,
and it ends when the tracker ends it. The search is asked by seeders
(`sort` = 10). The engine reads `definition_yaml` only under `Custom`: a
definition of the list wins over the paste.

A release whose grab fails goes onto the blocklist of its title and is not
considered again, whatever changed since. Once the cause is gone the
entries are cleared by hand, `titleReleaseBlocklist` to list them and
`clearTitleReleaseBlocklistEntry` to clear one.

Without an indexer a release found elsewhere is submitted to the API of
Scryer (Settings → Security & Access makes a key), as `submitExternalRelease`:
the name of the release, the magnet or the address of the torrent file, the
protocol and the title, judged by the rules of the automatic acquisition.

## What the instance is set to

The facet Anime is off, and discovery is not personalized (Settings →
General). The metadata is in Russian: the language of the instance is
`rus`, and choosing a language fetches the metadata of every title anew.
No audio language is required for a facet, Movies or Series: the topics of
NNM-Club carry no marker of a language, and a required one blocked every
release. No language is preferred or optional for a facet; the library
Movies asks for `rus` as preferred and optional as well. The
libraries are Movies, `/data/movies`, and Series,
`/data/series`, both importing by hard link, copying when the link cannot be
made. A new series monitors its future episodes alone, the default of the
library Series: a series whose episodes are all out downloads nothing until
its monitor type says otherwise. Traefik is trusted for the address it forwards
(`SCRYER_RATE_LIMIT_TRUSTED_PROXY_IPS`): the range of the pods.
