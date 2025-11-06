# ROJO - BUILD MODULES

A modular Roblox project build system using Lune and Rojo. Configure modules with simple flags (`h`=shared, `c`=client, `s`=server, `*`=special) in [build-modules.luau](build-modules.luau), and the [build.luau](build.luau) script automatically generates the Rojo project structure. Supports watch mode for live updates when module configuration changes.

## Getting Started

Install [rokit](https://github.com/rojo-rbx/rokit) and [lune](https://lune-org.github.io/docs/getting-started/1-installation/)

```bash
lune run build.luau --watch
rojo serve
```
