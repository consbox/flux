#!/bin/sh

set -xe

name="flux"
flags="-f elf64"
files="flux.s"

nasm "$flags" $files -o "${name}.o"

ld -e start "${name}.o" -o "$name"
