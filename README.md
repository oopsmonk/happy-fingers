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

