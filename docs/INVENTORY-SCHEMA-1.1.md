# Inventory Schema 1.1 — local development

Schema: [inventory-schema-1.1.json](inventory-schema-1.1.json). The frozen [1.0 schema](inventory-schema-1.0.json) is unchanged. This is a local development contract, not a released package/feed.

Existing identity, CPU, DIMM, disks and volumes remain. New `hardwareHealth` contains source-aware RAM slots, OS storage health, supported reliability counters and bounded Windows hardware-event metadata. Optional `maintenance.data.execution` contains session times/identity category, every module's stable key, requested/attempted/status/reasonCode/exitCode/durationMs/rebootRequired, native process codes and bounded sanitized log tails. Both extensions use their own version 1.0.

Missing evidence means unknown, not healthy/success. Process exit code alone is not installation acceptance. No native command arguments, configuration dumps, credentials or recovery material belong in the evidence.

DMT explicitly supports inventory 1.0 and 1.1 without a database migration. Older DMT/strict schema-1.0 validators may reject 1.1: update and validate the reader before MT rollout. Old snapshots continue importing unchanged. Original schema-1.0 examples still validate against the unchanged schema.

See [contract and limits](../project/SESSION-TELEMETRY-AND-HARDWARE.md). Local original logs retain configured LogRetentionDays. Attachments follow DMT snapshot storage/archive retention; no separate automatic time-based purge of embedded attachments is implemented. Size limits are not a temporal retention policy. Account for extra history storage before broad deployment.

## Italiano

Lo schema 1.1 aggiunge hardware ed evidenze della sessione senza modificare il contratto 1.0 pubblicato. Aggiornare DMT prima di distribuire i nuovi report MT. I dati non disponibili restano sconosciuti; gli allegati sono limitati e sanificati, non un archivio forense completo. La loro conservazione segue quella degli inventari DMT.
