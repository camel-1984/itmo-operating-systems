#!/usr/bin/env bash

set -e

install_dir="$HOME/.local/bin"

mkdir -p "$install_dir"
cp fileversion "$install_dir/fileversion"
chmod +x "$install_dir/fileversion"
