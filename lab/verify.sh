#!/bin/sh
set -eu

ansible --version
ansible-inventory -i inventory.ini --graph
ansible webservers -i inventory.ini -m ping
ansible staging -i inventory.ini -m ping
ansible webservers -i inventory.ini --limit web2 -m ping
ansible localhost -i inventory.ini -m ping

ansible-playbook -i inventory.ini playbook.yml
ansible webservers -i inventory.ini -m command -a 'nginx -v'
ansible webservers -i inventory.ini --become -m command -a 'service nginx status'
ansible-playbook -i inventory.ini playbook.yml

ansible-playbook -i inventory.ini install-git.yml
ansible webservers -i inventory.ini -m command -a 'git --version'
ansible-playbook -i inventory.ini remove-git.yml
ansible webservers -i inventory.ini -m shell -a '! command -v git'
ansible-playbook -i inventory.ini remove-git.yml
ansible webservers -i inventory.ini --become -m command -a 'service nginx status'

ansible-playbook -i inventory.ini site.yml --syntax-check
ansible-playbook -i inventory.ini site.yml --check --diff --tags site_directories
ansible-playbook -i inventory.ini site.yml
ssh -fNT -o ExitOnForwardFailure=yes -L 127.0.0.1:18080:127.0.0.1:8080 student@ansible-lab-web1
curl -fsS http://127.0.0.1:18080/ | grep 'Учебный сайт Ansible'

ansible-playbook -i inventory.ini site.yml --check --diff -e '{"app_name":"Ansible Lab v2","nginx_port":8081}'
ansible-playbook -i inventory.ini site.yml -e '{"app_name":"Ansible Lab v2","nginx_port":8081}'
ssh -fNT -o ExitOnForwardFailure=yes -L 127.0.0.1:18081:127.0.0.1:8081 student@ansible-lab-web1
curl -fsS http://127.0.0.1:18081/ | grep 'Ansible Lab v2'
curl -fsS http://127.0.0.1:18081/ | grep '8081'
ansible-playbook -i inventory.ini site.yml -e '{"app_name":"Ansible Lab v2","nginx_port":8081}'
