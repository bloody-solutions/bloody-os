# Bloody OS

## C1 · System context

```mermaid
flowchart TD
  U["User"] -->|runs shell commands| O["Bloody OS"]
  T["Host test harness"] -->|tests boot and recovery| O
  O -->|uses emulated PC hardware| Q["QEMU"]
  Q -->|persists state file on| H["Host filesystem"]
```

## C2 · Containers

```mermaid
flowchart TD
  L["Blood launcher"] -->|starts| V["QEMU PC · 64 MiB"]
  V -->|boots from| D[("BIOS boot disk")]
  D -->|loads| K["Blood kernel with shell and interpreter"]
  V -->|provides serial or VGA console| K
  K -->|keeps files in memory| R[("RAM volume")]
  K -->|alternates two snapshots in saved mode| S[("bloody-os.state")]
```
