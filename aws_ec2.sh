#!/usr/bin/env bash

# Resolve the public IP for a given instance ID, or fail with a message.
_ec2_public_ip() {
  local id="$1"
  local ip

  ip="$(aws ec2 describe-instances \
    --instance-ids "$id" \
    --query 'Reservations[0].Instances[0].PublicIpAddress' \
    --output text 2>/dev/null)"

  if [[ -z "$ip" || "$ip" == "None" ]]; then
    echo "No public IP found for instance: $id" >&2
    return 1
  fi

  printf '%s\n' "$ip"
}

# List all EC2 instances (LaunchTime shown in local time)
ec2_list() {
  local re='[0-9]{4}-[0-9]{2}-[0-9]{2}T[0-9]{2}:[0-9]{2}:[0-9]{2}[+-][0-9]{2}:[0-9]{2}'
  local line ts

  aws ec2 describe-instances \
    --query 'Reservations[].Instances[].[
      InstanceId,
      Tags[?Key==`Name`].Value | [0],
      State.Name,
      InstanceType,
      PrivateIpAddress,
      PublicIpAddress,
      State.Name==`running` && LaunchTime || `-`
    ]' \
    --output table \
  | while IFS= read -r line; do
      # Same width as the ISO input, so the table stays aligned.
      if [[ "$line" =~ $re ]]; then
        ts="${BASH_REMATCH[0]}"
        line="${line/"$ts"/"$(date -d "$ts" '+%Y-%m-%d %H:%M:%S %z')"}"
      fi
      printf '%s\n' "$line"
    done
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
    >/dev/null \
    || return 1

  aws ec2 wait instance-running \
    --instance-ids "$id" \
    || return 1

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
    >/dev/null \
    || return 1

  aws ec2 wait instance-stopped \
    --instance-ids "$id" \
    || return 1

  echo "Stopped: $id"
}

# Show full describe-instances output for a given ID.
ec2_dec() {
  local id="$1"
  if [[ -z "$id" ]]; then
    echo "Usage: ec2_dec <instance-id>" >&2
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

  ip="$(_ec2_public_ip "$id")" || return 1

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

  ip="$(_ec2_public_ip "$id")" || return 1

  rsync -avh --progress \
    -e "ssh -i \"$key_path\"" \
    "$src_dir" \
    "$user@$ip:$dest_dir"
}

# Copy files to or from an instance over SSH.
ec2_scp() {
# Prefix the remote path with ':' to pick the direction:
#   ec2_scp i-123 ~/key.pem ubuntu ./notes.txt :/home/ubuntu/   # upload
#   ec2_scp i-123 ~/key.pem ubuntu :/var/log/syslog ./          # download
  local id="$1"
  local key_path="$2"
  local user="$3"
  local src="$4"
  local dest="$5"
  local ip

  if [[ -z "$id" || -z "$key_path" || -z "$user" || -z "$src" || -z "$dest" ]]; then
    echo "Usage: ec2_scp <instance-id> <ssh-key-path> <user> <src> <dest>" >&2
    echo "       prefix the remote path with ':' (e.g. :/home/ubuntu/)" >&2
    return 1
  fi

  if [[ ! -f "$key_path" ]]; then
    echo "SSH key not found: $key_path" >&2
    return 1
  fi

  if [[ "$src" != :* && ! -e "$src" ]]; then
    echo "Source path not found: $src" >&2
    return 1
  fi

  ip="$(_ec2_public_ip "$id")" || return 1

  if [[ "$src" == :* ]]; then
    src="$user@$ip:${src#:}"
  else
    dest="$user@$ip:${dest#:}"
  fi

  scp -r -i "$key_path" "$src" "$dest"
}
