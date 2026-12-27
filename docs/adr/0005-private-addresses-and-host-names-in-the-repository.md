# ADR 0005: Private addresses and host names written as they are

- **Status:** accepted
- **Date:** 2026-12-27

## Context

[ADR 0004](0004-public-gitops-repository-with-sops-and-age.md) keeps every
real address and every host name out of the repository: documentation values
in manifests, anything else encrypted. The components that lead a name of the
site to its Service need these values throughout: the addresses of the load
balancer, the servers of DNS, the name of every publication.

Encrypting them hides the configuration of the cluster from the GitOps that is
there to show it, and buys little: an address of a private range and a name of
a private zone lead nowhere from outside the network.

## Decision

- Addresses of the private ranges (RFC 1918) and host names, of the zone of
  the site and of its public zone, are written as they are, in manifests and
  in documentation.
- An address of a public range is still never written: ADR 0004 holds for it.
- A secret is unaffected: a password, a key, a token is stored encrypted with
  SOPS and never written in plain text.
- Gitleaks enforces the part a scanner can: it reports an address of a public
  range, and no longer an address of a private range or a host name.

## Consequences

**Positive**

- The configuration of the cluster can be read in the repository: which
  address belongs to which endpoint, which name leads where.
- Nothing of a site needs SOPS but a secret itself.

**Negative**

- The layout of the site is public: its addresses, its names, and by them
  what runs where. None of it opens a way in by itself, and the firewall and
  NAT of the site stay outside the repository.
- A public address is still told from a private one by a scanner, on every
  push: it is found in the history, it is not kept out of it.
