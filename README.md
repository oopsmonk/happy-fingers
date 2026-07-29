# bashrc.d  

For lazy, short, angry fingers, or whatever it looks like.

Usage clone and add the snippet in `~/.bashrc`

```bash
# load functions or configures from ~/.bashrc.d
if [ -d ~/.bashrc.d ]; then
  for f in ~/.bashrc.d/*.sh; do
    [ -e "$f" ] || continue
    source "$f"
  done
fi
```

List commands via `bashrc-list`:

```bash
$ bashrc-list
  ec2_list
    List all EC2 instances
  ec2_start
    Start an EC2 instance by a given ID
  ec2_stop
    Stop an EC2 instance by a given ID
  ec2_dec
    Show full describe-instances output for a given ID.
  ec2_ip
    Print the private and public IPs for a given ID.
  ec2_login
    SSH into an instance
  ec2_rsync
    Rsync a local directory to an instance over SSH.
  ec2_scp
    Copy files to or from an instance over SSH.
  git-clean-gone-force
    Delete local branches whose upstream has been removed, with confirmation.
  vpnfixdns
    fix NoMachine cannot get DNS caused by routing error
  typw
    compile, open and watch the PDF
  y
    Launch yazi and cd into the directory it exits in.
```
