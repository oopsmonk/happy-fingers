#!/usr/bin/env bash

# List all EC2 instances
ec2_list() {
  aws ec2 describe-instances \
    --query 'Reservations[].Instances[].[
      InstanceId,
      Tags[?Key==`Name`].Value | [0],
      State.Name,
      InstanceType,
      PrivateIpAddress,
      PublicIpAddress
    ]' \
    --output table
}

# Start an EC2 instance by a given ID
ec2_start() {
  local id="$1"
  if [[ -z "$id" ]]; then
    echo "Usage: ec2_start <instance-id>" >&2
    return 1
  fi

  aws ec2 start-instances \
    --instance-ids "$id" \
    >/dev/null

  aws ec2 wait instance-running \
    --instance-ids "$id"

  echo "Started: $id"
}

# Stop an EC2 instance by a given ID
ec2_stop() {
  local id="$1"
  if [[ -z "$id" ]]; then
    echo "Usage: ec2_stop <instance-id>" >&2
    return 1
  fi

  aws ec2 stop-instances \
    --instance-ids "$id" \
    >/dev/null

  aws ec2 wait instance-stopped \
    --instance-ids "$id"

  echo "Stopped: $id"
}

# Show full describe-instances output for a given ID.
ec2_dec() {
  local id="$1"
  if [[ -z "$id" ]]; then
    echo "Usage: ec2_ip <instance-id>" >&2
    return 1
  fi

  aws ec2 describe-instances \
    --instance-ids "$id" \
    --output table
}

# Print the private and public IPs for a given ID.
ec2_ip() {
  local id="$1"
  if [[ -z "$id" ]]; then
    echo "Usage: ec2_ip <instance-id>" >&2
    return 1
  fi

  aws ec2 describe-instances \
    --instance-ids "$id" \
    --query 'Reservations[].Instances[].[InstanceId,PrivateIpAddress,PublicIpAddress]' \
    --output table
}

# SSH into an instance
ec2_login() {
  local id="$1"
  local key_path="$2"
  local user="$3"
  local ip

  if [[ -z "$id" || -z "$key_path" || -z "$user" ]]; then
    echo "Usage: ec2_login <instance-id> <ssh-key-path> <user>" >&2
    return 1
  fi

  if [[ ! -f "$key_path" ]]; then
    echo "SSH key not found: $key_path" >&2
    return 1
  fi

  ip="$(aws ec2 describe-instances \
    --instance-ids "$id" \
    --query 'Reservations[0].Instances[0].PublicIpAddress' \
    --output text)"

  if [[ -z "$ip" || "$ip" == "None" ]]; then
    echo "No public IP found for instance: $id" >&2
    return 1
  fi

  ssh -i "$key_path" "$user@$ip"
}

# Rsync a local directory to an instance over SSH.
ec2_rsync() {
  local id="$1"
  local key_path="$2"
  local user="$3"
  local src_dir="$4"
  local dest_dir="$5"
  local ip

  if [[ -z "$id" || -z "$key_path" || -z "$user" || -z "$src_dir" || -z "$dest_dir" ]]; then
    echo "Usage: ec2_rsync <instance-id> <ssh-key-path> <user> <src-dir> <dest-dir>" >&2
    return 1
  fi

  if [[ ! -f "$key_path" ]]; then
    echo "SSH key not found: $key_path" >&2
    return 1
  fi

  if [[ ! -e "$src_dir" ]]; then
    echo "Source path not found: $src_dir" >&2
    return 1
  fi

  ip="$(aws ec2 describe-instances \
    --instance-ids "$id" \
    --query 'Reservations[0].Instances[0].PublicIpAddress' \
    --output text)"

  if [[ -z "$ip" || "$ip" == "None" ]]; then
    echo "No public IP found for instance: $id" >&2
    return 1
  fi

  rsync -avh --progress \
    -e "ssh -i \"$key_path\"" \
    "$src_dir" \
    "$user@$ip:$dest_dir"
}
