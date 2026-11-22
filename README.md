# Homelab
Personal server IaC and automation scripts


# Run
```bash
# From root folder
ansible-playbook ansible/k3s.yaml -i ansible/hosts.yaml -K

# From ansible folder (much more convenient)
ansible-playbook k3s.yaml -K
```
