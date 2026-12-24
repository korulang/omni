#!/bin/zsh
set -eu
cd "${0:A:h}"
bin=$(mktemp -d)/opal
trap 'rm -f "$bin"; rmdir "${bin:h}"' EXIT
swiftc main.swift -o "$bin"
"$bin" "$@"
