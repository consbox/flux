# Description

Flux is my own [brainfuck](https://en.wikipedia.org/wiki/Brainfuck) interpreter written in x86_64
assembly using NASM. Flux works only on Linux due to the use of Linux syscalls.

Flux can run many if not all examples from [here](https://github.com/rdebath/Brainfuck/tree/master/testing).

## Dependencies

- shell (for building)
- NASM
- ld

## Installation

```sh
# chmod +x build.sh
# ./build.sh
# ./flux examples/hello.bf
```
