# Disaster recovery

What is needed to bring a cluster of this repository back, and what nothing
here protects.

## What lives where

| Asset | Where it lives | Lost with |
|---|---|---|
| Cluster state | this repository, applied by Flux | nothing |
| Secret values | this repository, SOPS-encrypted | nothing |
| Age identity of a cluster | Secret `flux-system/sops-age` and an offline copy held by the operator | both copies |
| Volume data | directories on the disks of the node | the node |
| etcd snapshots | the node | the node |
| Kubeconfig, SSH keys, age identities | the workstation, outside the repository | the workstation |

An empty cluster with Flux pointed at this repository returns to the same
state. The exceptions are the age identities and everything described under
[Volumes](#volumes).

## Workstation

`bootstrap/workstation/install-tools.sh` installs the pinned tools. The rest
is obtained again by hand, because none of it is in Git:

- a clone of this repository;
- the kubeconfig of the cluster: copy `/etc/rancher/k3s/k3s.yaml` from the
  node, point its server at the node and keep it readable by its owner only;
- the age identity of the cluster (see below);
- an SSH key that the node accepts;
- the secrets of Authelia in plain, under `~/.secrets/authelia/`: the
  configuration under SOPS is made of them, and `users.yml` is the copy a
  new volume of Authelia is given by hand (see [Volumes](#volumes)).

## Age key

Each cluster has one identity, and it exists in exactly two places: the Secret
`sops-age` in the namespace `flux-system` of that cluster, and
`~/.config/sops/age/keys.txt` on the workstation, of which an offline copy is
kept. Lose both and the secrets of the cluster are gone: a post-quantum
ciphertext cannot be decrypted without the identity, so every value has to be
created again at its origin.

Check an offline copy before relying on it:

```sh
SOPS_AGE_KEY_FILE=/path/to/keys.txt sops -d path/to/file.sops.yaml >/dev/null && echo readable
```

Restore the Secret into a rebuilt cluster. The identity is piped, never
printed, and no Kustomization lists the Secret, so Flux never prunes it:

```sh
grep -v '^#' keys.txt \
  | kubectl -n flux-system create secret generic sops-age --from-file=age.agekey=/dev/stdin
```

## Rebuild a cluster

The node is installed and Flux is bootstrapped as [Bootstrap](bootstrap.md)
says, with the age identity restored into the cluster before the last
command of the bootstrap. What identifies the machine is put on the node by
hand, and the kubeconfig goes to the workstation.

## Volumes

A volume is a directory on a disk of the node:
`/data/<tier>/pv/<volume-name>_<namespace>_<claim-name>`, with `<tier>` `nvme`,
`hdd` or `video`. The three classes reclaim with `Retain`: deleting a claim
releases the volume object and leaves the directory as it is. Nothing in this
repository copies that directory anywhere.

Volume objects are created at runtime, so they are not in Git. Export them
while they exist and keep the export outside the repository, because it names
the node:

```sh
kubectl get persistentvolumes -o yaml > persistentvolumes.yaml
```

To attach released data to a new claim, make the volume available again and
name it in the claim, with the same class and at least the same size:

```sh
kubectl patch persistentvolume <volume-name> --type json \
  -p '[{"op":"remove","path":"/spec/claimRef"}]'
```

Check `spec.local.path` of the volume first: the data has to be in that
directory.

Back the directories up from the node as root, for example with `rsync -a`,
which keeps the owner, the group and the mode: the provisioner creates a
directory of a volume as `0777 root:root`, and `/data/nvme/pv` and
`/data/hdd/pv` are `0700`. After a disk is replaced, restore the directories
under their previous names and recreate the volume objects from the export.

The file of the users of Authelia is on its volume and in no repository: it
is lost with the volume. Authelia does not start without a user, so a new
volume gets a file with at least one first, written onto it by a pod that
mounts the claim. The copy on the workstation may be old: a password changed
at the portal since is not in it.

```sh
kubectl apply -f - <<EOF
apiVersion: v1
kind: Pod
metadata:
  name: users
  namespace: authelia
spec:
  restartPolicy: Never
  containers:
    - name: users
      image: $(kubectl -n authelia get deploy authelia -o jsonpath='{.spec.template.spec.containers[0].image}')
      command: ["sleep", "3600"]
      volumeMounts:
        - name: data
          mountPath: /config
  volumes:
    - name: data
      persistentVolumeClaim:
        claimName: authelia
EOF
kubectl -n authelia wait pod/users --for=condition=Ready
kubectl -n authelia exec -i users -- sh -c 'umask 077; cat > /config/users.yml' < ~/.secrets/authelia/users.yml
kubectl -n authelia delete pod users
```

Authelia reads the file again within its refresh interval.

A database is not recovered by copying its directory, and not onto hardware
of another architecture. It needs a logical dump, taken while it runs, and a
restore from that dump. Nothing in this repository takes one.

The library of Immich is the volume `immich/library`: the originals, the
videos, the previews and the profiles, the only copy of all of it. Its
database on `pg-01` holds the users, the albums, the metadata and the
vectors; the files and the database go together, and the role of Immich is
no superuser, so its own backups of the database are off. The cache of the
server and the models of the machine learning are made again when lost.
The administrator `admin` of Immich is local, and its password is in
`~/.secrets/immich/admin_password` on the workstation and nowhere else.

The library of Ferrofin is the volume `ferrofin/media` on the tier `video`,
one disk: the volume the media server before it had, which the claim takes
by its name. On a cluster that is new no such volume is there, and the
claim is made without the name (`ferrofin/ferrofin.yaml`). Everything of
Ferrofin that is learned by hand, the accounts, the libraries and the
settings among it, is the volume `ferrofin/config`. The password of its
administrator, `delirium`, is in the repository, encrypted, and seeds the
first start of a new volume alone; it is in `~/.secrets/ferrofin/` on the
workstation as well.

## etcd snapshots

k3s writes snapshots of etcd to `/var/lib/rancher/k3s/server/db/snapshots` on
the node, with the schedule and the retention set in `bootstrap/k3s/config.yaml`.
They are lost with the node and are a backup only if copied away by hand.

A snapshot is the short way back when etcd is damaged and the node survives:

```sh
k3s-killall.sh
k3s server --cluster-reset --cluster-reset-restore-path=/var/lib/rancher/k3s/server/db/snapshots/<snapshot>
systemctl start k3s
```

When the server reports that the cluster membership has been reset, stop it
and start the service, which runs again without `--cluster-reset`. Secret
encryption is enabled, so the snapshot alone is not enough: the key material of
k3s is needed as well. It is not in Git and not in the snapshot; on the node it
is `/var/lib/rancher/k3s/server/cred/encryption-config.json` and
`encryption-state.json`. The server token is needed too (see below). A cluster
rebuilt from Git needs none of this, which makes that the preferred way
whenever the node is new.

## Node token

`/var/lib/rancher/k3s/server/token` on the node has to be kept with the other
offline material. This is mandatory: the token encrypts confidential data
inside the datastore, so a snapshot cannot be restored without the token it was
taken with, and no node rejoins the cluster without it. On a replacement host
the value goes into `--token`, or into the configuration of k3s on that node.
The token is not in Git.

## Multi-architecture

Nothing in the manifests names an architecture, and the installer on the
workstation selects `amd64` or `arm64` builds. Replacement hardware of
another architecture is installed from the same `bootstrap/k3s/`. Before a
machine of another architecture joins a cluster, check that every image it
will run is published for it:

```sh
kubectl get pods --all-namespaces \
  -o jsonpath='{range .items[*]}{.spec.containers[*].image}{"\n"}{end}' | sort -u
```

A volume is bound to the node that holds its directory through the
`nodeAffinity` of the volume object, so a pod that uses it runs there whatever
other nodes exist.

## What is not protected

- Volume data. `Retain` protects it from deletion inside Kubernetes, not from
  a failing node or disk. Backing it up is not part of this repository.
- The age identity, while only one of its two copies exists.
- The token of k3s on the node, and the files in `config.yaml.d/` that
  identify the node.
- etcd snapshots that stay on the node.
- Anything on a compromised workstation: it holds the kubeconfig and the age
  identities.
