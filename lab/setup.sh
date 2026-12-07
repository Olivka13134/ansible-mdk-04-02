#!/bin/sh
set -eu

project=$(CDPATH= cd -- "$(dirname -- "$0")/.." && pwd)
network=ansible-lab-2047
controller=ansible2047-control

docker network create "$network"
docker run -d --name "$controller" --network "$network" --mount "type=bind,source=$project,target=/work,readonly" ansible2047-control
docker exec "$controller" mkdir -m 700 /root/.ssh
docker exec "$controller" ssh-keygen -q -t ed25519 -N '' -f /root/.ssh/id_ed25519

for node in ansible-lab-web1 ansible-lab-web2; do
    docker run -d --name "$node" --network "$network" ansible2047-node
    docker exec "$controller" cat /root/.ssh/id_ed25519.pub |
        docker exec -i "$node" sh -c 'install -o student -g student -m 600 /dev/stdin /home/student/.ssh/authorized_keys'
    docker exec "$node" sh -c 'for i in 1 2 3 4 5; do test ! -s /etc/ssh/ssh_host_ed25519_key.pub || exit 0; sleep 1; done; exit 1'
    { printf '%s ' "$node"; docker exec "$node" cat /etc/ssh/ssh_host_ed25519_key.pub; } |
        docker exec -i "$controller" sh -c 'cat >> /root/.ssh/known_hosts'
done
