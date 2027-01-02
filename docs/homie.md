# HOMIE

The operator of publishing: an `Exposure` in the namespace of a service
makes a route on Traefik and records of DNS, inside under the zone of the
site and, when asked, outside under the public zone; an active check asks
every route as a client does. The state of every `Exposure` is in its status:

```sh
kubectl get exposure -A
```

## The deployment

The directory of the component holds the namespace, the roles, the
Deployment, the Service and the Exposure of the web interface (`homie.yaml`),
the CRD (`crd.json`), the configuration (`config.yaml`) and the Secrets it
reads. The namespace, the roles and the Deployment are those of
`deploy/manifests` of HOMIE at the release of the image: when the version
moves, that directory is compared between the two tags, and the image is
pinned by its digest.

The configuration is a ConfigMap with a hash in its name, and so is every
Secret of the directory: HOMIE reads them at its start alone, and a change
makes another pod.

## The endpoints of the pod

`/livez`, `/readyz` and `/metrics` on 8080, behind no Service: the kubelet
probes the first two, and the metrics are read through a port-forward.

```sh
kubectl -n homie-system port-forward deploy/homie 8080:8080
```

## The web interface

With the section `ui` of the configuration, the pod serves the interface of
HOMIE on 8081, and it writes nothing. Its page is Publications: the health
of the whole, and the registry of what is published in four views — every
`Exposure`, the names of the routes over HTTPS, the ports of the routes over
TCP, the records of DNS — with the inspector of the line chosen beside it:
the path of the publication link by link, every route as it is delivered
and whether it is ready, the records, the conditions, the events and the
spec. Two pages more: the events of the controller, and the configuration
of the site as rows of a key and a value, where a secret is its file and
the word set, never its value.
The place is kept in the hash of the address, so a line of the registry and
a page are links.

The interface keeps no user and no session: whoever reaches it reads the
state of every `Exposure`. The Service `homie` and the Exposure of the same
name publish it inside alone, as `homie.del.home`: everyone of the LAN reads
it, and nobody outside. The route carries no sign-in of its own.
