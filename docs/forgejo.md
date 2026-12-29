# Forgejo

## The sign-in

The accounts come from the portal of Authelia: Forgejo is a client of its
provider of OpenID Connect, and the first sign-in at the portal makes the
account, named by the name of the user at the portal. An account that has
the address of the user at the portal is linked at the first sign-in
instead: the page of the linking asks for the password of that account,
once. The account of the administrator was given that address before.

The administrator keeps its password: the day the portal does not answer, it
signs in with it at `/user/login`. An account made by the portal has a
password nobody knows.

## The source of authentication

It lives in the database of Forgejo, not in its configuration, and is added
by hand: the site administration, the sources of authentication, a source of
the type OpenID Connect, with

| Field | Value |
|---|---|
| Name | `authelia`: the address of the call back has it, and Authelia knows the client under it |
| Address of discovery | `https://auth.twistedminds.ru/.well-known/openid-configuration` |
| ID of the client | `forgejo` |
| Secret of the client | the file `oidc_client_forgejo_secret` under `~/.secrets/authelia/` on the workstation |

After a loss of the volume of Forgejo it is added again the same way. The
rest of the sign-in is in `forgejo.env`.

## The name

Forgejo has one name, `git.twistedminds.ru`: its links and the address of
the call back of the sign-in are built from it. The name of the zone of the
site, `git.del.home`, leads to it by a redirection.

## Git over SSH

The SSH server built into Forgejo answers under the same name, on the port
22, inside the LAN alone:

```sh
git clone git@git.twistedminds.ru:<owner>/<repository>.git
```

The key goes into the settings of the account, under SSH / GPG keys. The
connection passes through Traefik as it is: the route over TCP has no TLS
of its own, and the server of Forgejo proves itself by its host key, which
the volume keeps.
