# FitBirek production operations

Production: **https://fit.birek.online**, base deployed 2026-09-10;
Web Push deployed **2026-09-11 10:00:59 UTC** (12:00:59 Europe/Warsaw).
Source: `/opt/fit`; runtime: `/docker/fit`; versioned templates: `deploy/`.
Current web **1.27.0+48 deployed 2026-12-16**, web start **17:43:16 UTC**,
image source `9b6fe4a`, merged `main` `1514846`. Web only. API/sender
1.25.0+42, Alembic 0010, Drift 16, backup 4.
[Verification and rollback to 1.26.0](docs/releases/2026-12-16-performance-1.27.0-48.md).

Previous web **1.26.0+46 deployed 2026-12-16**, web start **12:08:16 UTC**,
source `25858f6` on `main`. Web only. API/sender 1.25.0+42, Alembic 0010,
Drift 16, backup 4. Do not roll back upgraded clients to Drift 15.
[Verification and compatible sync fallback](docs/releases/2026-12-16-sync-recovery-1.26.0-46.md).

Previous web **1.25.3+45 deployed 2026-12-16**, web start **07:14:55 UTC**,
source `f57dd6a` on `main`. Backup import validates sections, previews counts
and protects active workout drafts. Only Web recreated. Fresh PostgreSQL backup,
isolated restore, public 508/508 hashes and lengths, HTTPS smoke and sender
heartbeat passed. API/sender 1.25.0+42, Alembic 0010, Drift 15, backup 4.
[Release and rollback](docs/releases/2026-12-16-backup-guards-1.25.3-45.md).

Previous web **1.25.2+44 deployed 2026-10-29**, web start **15:46:56 UTC**,
public audit **15:47:47 UTC**, completed **15:47:59 UTC**; separate controller
read-only full audit **15:48:26 UTC**. Clean pushed source **e1f64ee**. PWA
reloadRequired instructions without automatic reload/data changes, and exact
guided time targets up to5400s with durable recovery. Standard Docker verification:
**1841 Flutter PASS / one UTC DST skip**, separate Warsaw DST **1 PASS**, clean
analysis/codegen,21 generated/locked artifacts identical, final Nginx runtime PASS.
Public **508/508 hashes and lengths**,48,611,881 bytes, CORE31,431 unchanged images
outside CORE. Fresh protected backup and isolated restore with the unchanged
current migrator PASS. Only web recreated; API/sender remain1.25.0+42, no production
migration/DDL or API/sender/PG/Caddy restart. Domain/schema/config/trust/ingress,
50 other containers and29 shared hosts unchanged. Alembic0010, Drift15, backup4
and Web SQLite unchanged. Physical phone/VoiceOver acceptance pending; do not clear
IndexedDB/outbox/pending to update. Release was completed inline after subagent
usage limits; controller audit is not represented as independent review.
Exact artifacts, backup, rollback and limits:
[web reliability1.25.2+44](docs/releases/2026-10-29-pwa-reliability-1.25.2-44.md).

Previous web **1.25.1+43 deployed 2026-10-29**, web start **10:00:33 UTC**,
public audit **10:01:22 UTC**, completed **10:01:34 UTC**; independent full
public audit **10:03:34 UTC**. Clean pushed source **073e11d**. All431 exercises
now have WebP512 illustrations, including seven new cw425–cw431; previous424
images unchanged. New standard Docker verification: **1812 Flutter PASS / one
UTC DST skip**, separate Warsaw DST **1 PASS**, clean analysis/codegen and final
Nginx runtime PASS. Public **508/508 hashes and lengths**,48,608,913 bytes,
CORE31; all431 images remain outside CORE and full-package preparation needs
explicit consent. Fresh backup and isolated restore using the unchanged current
migrator PASS. Only web recreated; API/sender remain1.25.0+42, no production
migration/DDL or API/sender/PG/Caddy restart. Data/schema/config/trust/ingress,
50 other containers and29 shared hosts unchanged. Alembic0010, Drift15,
backup4 and Web SQLite unchanged. Physical phone/VoiceOver/existing-PWA acceptance
pending; do not clear IndexedDB/outbox/pending to update. Exact artifacts/rollback:
[web illustrations1.25.1+43](docs/releases/2026-10-29-illustrations-1.25.1-43.md).

Previous API/sender + web **1.25.0+42 deployed 2026-10-29**; API-first gate
**07:22:41 UTC**, web start **07:22:43 UTC**, public audit **07:23:30 UTC**,
independent full public audit **07:27:10 UTC**. Clean pushed source **e30707d**.
Catalog431, warmup/working roles, individual set targets and A/B programs with
explicit completion. **1812 Flutter PASS / one UTC DST skip**, separate Warsaw
**36 PASS**, **694 backend PASS**, analysis/codegen and final Nginx runtime PASS.
Fresh protected backups, isolated restore with the new migrator and serialized
production no-op0010 PASS; no PostgreSQL DDL. Public **501/501 hashes and lengths**
match (48,501,382 bytes, CORE31). API/sender and web recreated only; PG/Caddy,
config/trust/ingress/schema/domain unchanged. **29 current shared hosts** unchanged
(original28 plus independently added sober); legacy baseline28 not overwritten.
Local Drift **15**, backup **4**, Alembic **0010**. Initial sender permissions
failure halted web promotion; rebuilt same-source API/migrator with correct
archive modes, verified both UID100/65532, then completed API-first rollout.
Update **all** old Fit tabs/PWA/device profiles before using new functions: close
all windows, fully exit/reopen the same browser profile online, check1.25.0+42.
Do not clear IndexedDB/site data/outbox/pending. Old clients do not understand
roles/schema2/programs/backup4; API rollback after new writes is not automatically
safe, and web rollback does not undo Drift15. Physical phone/VoiceOver and
existing-PWA lifecycle remain pending. Exact images, backup and rollback limits:
[API/web1.25.0+42](docs/releases/2026-10-29-catalog-programs-1.25.0-42.md).

Previous web **1.24.0+41 deployed 2026-10-28 16:54:46 UTC**, final public audit
**16:55:32 UTC**, independently rechecked **16:58:08 UTC**. Clean pushed artifact
source **6a0e259**. Safer shared replacements, editable rest and explicit time
budget consent; atomic guided transition/recovery without changing original
targets or logged sets. New Docker verification: **1667 Flutter PASS / one UTC
DST skip**, separate Warsaw DST **1 PASS**, analysis and final Nginx runtime PASS.
Fresh backup and isolated restore using the existing migrator PASS;
**501/501 public hashes and lengths** match (48,381,348 bytes, CORE31).
Only web recreated. API/sender remain1.23.0+39; no production migration/DDL,
API/sender/PG/Caddy restart or configuration/dependency/catalog changes.
Domain/schema/ingress/trust and28 shared hosts unchanged. Alembic0010,
Drift14 and backupformat3 remain unchanged. Physical phone/VoiceOver and
existing-PWA lifecycle acceptance pending. Exact images, backup and rollback:
[web release1.24.0+41](docs/releases/2026-10-28-planner-1.24.0-41.md).

Previous web **1.23.1+40 deployed 2026-10-22 13:03:57 UTC**, final public audit
**13:04:48 UTC**. Clean pushed artifact source **d409438**. Complete424
illustrations,12 added and412 previous images unchanged. Docker verification:
**1561 Flutter PASS / one UTC DST skip**, isolated Warsaw DST **1 PASS**,
analysis and final Nginx runtime PASS. Fresh backup/isolated restore with the
existing migrator PASS; **501/501 public hashes and lengths**,424 images match.
Only web recreated. API/sender remain1.23.0+39; no production migration/DDL or
API/sender/PG/Caddy restart. Domain/schema/config/ingress/trust and28 shared
hosts unchanged. Images remain outside CORE, full package requires consent;
PWA/IndexedDB/pending preserved. Alembic0010, Drift14, backupformat3 unchanged.
Physical phone/VoiceOver/existing-PWA acceptance pending. Exact images,
backup, audit and rollback:
[web release1.23.1+40](docs/releases/2026-10-22-illustrations-1.23.1-40.md).

Previous API/sender + web **1.23.0+39 deployed 2026-10-22**; API-first health
and heartbeat gate **10:10:18 UTC**, web start **10:10:20 UTC**, final public
audit **10:11:08 UTC**. Clean pushed artifact source **cddc961**. Catalog424
with12 additions and6 explicit corrections, equipment alternatives/profile
editing, fixed-load sandbag preparation and weighted timed-carry persistence.
Apple Health ORM metadata now matches historical constraint/index definitions;
no migration changes or DDL. **1561 Flutter PASS / one UTC DST skip**, separate
Warsaw DST **1 PASS**, **631 backend PASS**, isolated Alembic check PASS,
**65 catalog pipeline PASS**; analysis and final Nginx runtime build PASS.
Fresh backup, restore with new migrator and serialized production no-op0010
PASS; **489/489 public hashes and lengths** match. API/sender/web updated only;
PG/Caddy/configuration/ingress/trust, domain/schema fingerprints and28 shared
hosts unchanged. Alembic **0010**, Drift **14**, backup format **3**.
New12 illustrations use explicit fallback. No production login/domain-writing
smoke/push delivery/paid AI/profile changes; physical phone/VoiceOver/PWA
acceptance pending. Exact images, backup, audit and rollback:
[release1.23.0+39](docs/releases/2026-10-22-equipment-1.23.0-39.md).

Previous web **1.22.0+38 deployed 2026-10-22 06:38:49 UTC**, public verification
**06:39:33 UTC**. Workout preparation before starting from Today: equipment/load
preview, history, explicit suggestions and scoped substitutions. Clean pushed
artifact source **dd4f4b2**, **1494 Flutter PASS / one UTC DST skip**, separate
Warsaw DST **1 PASS**, analysis and final Nginx runtime build PASS. Fresh backup
and isolated restore with the existing migrator PASS; **488/488 public hashes
and lengths** match. API/sender remain **1.21.0+37**, Alembic **0010**, local
Drift **14**, backup format **3**. Only web recreated; no production migration,
API/sender/PostgreSQL/Caddy restart, dependency/configuration/data changes or
new catalog exercises. Domain/schema fingerprints, ingress/proxy and28 shared
hosts unchanged. No production login, domain-writing smoke, push delivery or
paid AI; physical phone/iPhone/VoiceOver and existing-PWA acceptance pending.
Exact images, backup, audit and rollback:
[web release1.22.0+38](docs/releases/2026-10-22-web-1.22.0-38.md).

Previous API/sender + web **1.21.0+37 deployed 2026-10-21**, API/sender ready
**16:25:46 UTC**, web ready **16:26:22 UTC**. Versioned custom fitness tests,
exercise cards/illustrations, actual performed date/time, raw history and
Body/Tests/Training sections. Clean pushed source **af9b608**, **1432 Flutter
PASS** (one UTC DST skip, separate Warsaw PASS), **618 backend PASS**, clean
analysis and release build. Fresh backup, isolated restore and serialized
migrate PASS; Alembic stays **0010**, local Drift **14**, backup format **3**.
API omission/snapshot support preceded web. Domain fingerprints/counts, PG,
Caddy, ingress, Compose and28 shared hosts unchanged. No production login,
domain-writing smoke, push delivery or paid AI. Physical iPhone/VoiceOver
acceptance pending. Full public asset audit is recorded in the deployment report:
[API/web1.21.0+37](docs/releases/2026-10-21-api-web-1.21.0-37.md).
If an old PWA blocks the local schema upgrade, close **all** FitBirek tabs/windows
and fully exit/reopen the browser/PWA using the same profile; do not clear
IndexedDB, site data or pending operations. Rolling web back does not undo
Drift14 or make old clients safe for new protocol snapshots.

Previous web **1.20.0+36 deployed 2026-10-21 08:10:49 UTC**, public verification
**08:11:24 UTC**. Catalog **412**, three EZ-bar exercises and stationary bike,
four new illustrations; previous 408 records/metadata/images unchanged. Clean
pushed source **8f4ff6a**. **1348 Flutter PASS**, analysis/version/build PASS;
public **486/486 hashes and lengths** match. Fresh backup and isolated restore
0010 PASS; only web recreated, API/sender remain1.18.0 and PG/Caddy unchanged.
Separate authorized personal import at **08:21:56 UTC**: seven plans, four
18:00 rules replacing one generic evening rule, eight ACK; morning/karate,
history, non-schedule profile fields and notification consents preserved.
Evening reminders remain disabled. No production migration or auth test.
Exact artifacts, backup, import boundaries and rollback caveat:
[web release 1.20.0+36](docs/releases/2026-10-21-web-1.20.0-36.md).

Previous web **1.19.1+35 deployed 2026-10-20 21:06:56 UTC**, public verification
**21:07:32 UTC**. All **408 exercises have illustrations**, including 39 newly
generated images; previous 369 image files unchanged. Clean pushed source
**f1457ca** on `main`. **1346 Flutter tests**, analysis/version checks and
**482/482 public package hashes** PASS. Fresh backup and isolated restore PASS.
API/sender remain **1.18.0**, with PostgreSQL/Caddy also unchanged; no production
migration or configuration changes. Physical-phone and existing-PWA update
acceptance remain pending. Evidence, exact images, backup and rollback:
[web release 1.19.1+35](docs/releases/2026-10-20-web-1.19.1-35.md).

Previous web **1.19.0+34 deployed 2026-10-20 19:32:52 UTC**, public verification
**19:33:35 UTC**. Catalog 408 exercises, including 16 general partner tasks;
partner opt-in required by generators. Clean build source **cc7582c**, pushed to
`main` by fast-forward, including previously deployed schedule/frontend history.
**1345 Flutter**, **49 data**, **22 offline-worker** and **22 Chromium checks**
PASS; public **443/443 package hashes** match. Fresh backup and isolated restore
PASS. API/sender remain **1.18.0**; PostgreSQL/Caddy/configuration/data unchanged,
no production migration. New catalog entries have text, not approved artwork.
Evidence, exact images, rollback and limits:
[web release 1.19.0+34](docs/releases/2026-10-20-web-1.19.0-34.md).

Previous web **1.18.1+33 deployed 2026-10-20 16:03:17 UTC**, healthy at
**16:03:48 UTC**, public verification **16:04:03 UTC**. API/sender remain
**1.18.0**, without restart; PostgreSQL/Caddy also unchanged. Settings/frontend
usability fixes, clean build source `d9d7216` on `feat/frontend-usability`.
**1343 Flutter tests**, analysis/version check, **15 isolated Chromium checks**
and **22 offline-worker tests** passed. Fresh backup **15:43:29 UTC**, isolated
restore with existing migrator PASS; no production migration/configuration
change. Alembic **0010**, Drift **13**, **443/443 public package hashes** matched.
The earlier blocked attempt and its FAIL remain archived, not relabelled PASS.
No production login/domain writes, actual push/paid AI or physical-phone tests;
no push/merge. Evidence, rollback and limits:
[web release 1.18.1+33](docs/releases/2026-10-20-web-1.18.1-33.md).

Previous API + web **1.18.0+32 deployed 2026-10-20**: sender/API at
**04:45:33/34 UTC**, web at **04:45:47 UTC**, public verification **04:46:27 UTC**.
Recurring external/FitBirek activities, shared Today/week schedule and guarded
legacy reminder migration. **1200 Flutter**, **510 backend**, **10 worker tests**
and **31 actual isolated Chromium checks** passed. Fresh backup with old image IDs,
isolated restore and serialized migrate passed. Alembic **0010**, Drift **13**,
no dependency/configuration changes. Public health and **443/443 package hashes**
passed; PostgreSQL/Caddy and domain counts unchanged. No production login/domain
writes, actual push delivery or paid AI tests. Dirty source based on `ea18195`,
no commit/push. Evidence, limitations and exact rollback images:
[release 1.18.0+32](docs/releases/2026-10-20-api-web-1.18.0-32.md).

Previous API + web **1.17.0+31 deployed 2026-10-19**: API/sender at
**18:08:35/36 UTC**, web at **18:08:49 UTC**. Workout templates, guarded session
deletion/empty finish, plan progress, extra exercises during repeat and Mentor
template proposals. **1130 Flutter tests**, analysis, isolated Chromium acceptance
and **467 backend tests** passed; fresh backup and isolated restore passed.
Alembic remains **0010**, Drift **13**, no dependency or production configuration
change. Public health and **443/443 package hashes** passed; PostgreSQL/Caddy and
domain counts unchanged. Source is an intentional dirty tree based on `62ae4c8`;
not committed or pushed. Details, exact images and rollback:
[release 1.17.0+31](docs/releases/2026-10-19-api-web-1.17.0-31.md).

Previous web **1.16.1+30 deployed 2026-10-19 08:54:45 UTC**, web-only hotfix
for catalog start and unfinished sessions without a local draft. API/sender
remain at 1.16.0. Fresh backup and isolated restore passed; no production
migration, API/sender/PostgreSQL/Caddy restart. **1065 Flutter tests** and
**21 focused browser checks** passed before deployment; public443 hashes passed.
Evidence and exact dirty-tree source manifest:
[web hotfix 1.16.1+30](docs/releases/2026-10-19-web-1.16.1-30.md).

Previous API + web **1.16.0+29 deployed 2026-10-19**: API/sender at
**06:52:11 UTC**, web at **06:52:36 UTC**, after a fresh verified backup,
isolated restore and serialized migrate (Alembic **0010**, Drift **13**).
Built from clean source `b2bffc558380781ffdcc1acc0453225333e4ad60`;
published deployment source `d67dd127ea90ddb78797a41ed2d9ed1c1410134d`
adds only documentation. Public version/health and **443/443 package hashes**
passed; API preceded web for the measurement date-omission contract.
Six TTF files retain pre-existing `application/octet-stream` MIME; comparison
with 1.15 confirmed unchanged bytes/configuration, a non-blocking metadata issue.
Exact images, backup, evidence, limitations and rollback constraints:
[deployed release 1.16.0+29](docs/releases/2026-10-19-api-web-1.16.0-29-deployed.md).

Previous API + web **1.15.0+28 deployed 2026-10-18**, API/sender at
**13:47:06 UTC**, web at **13:47:46 UTC**. Repeat plan/actual workout,
weekly rhythm with manual completion, read-only trends, verified offline
preparation and active-session recovery. Local Drift **13**; PostgreSQL
Alembic remains **0010**. API omission protection for `weeklySchedule` was
published before web. Backup, isolated restore, serialized migrate, health,
443 package hashes and shared-sites passed; PostgreSQL/Caddy unchanged.
Full package: **443 files / 46,814,736 bytes**, content packageId
`a88407eba4e8fe464d4400a3310892085fdc84f60211807184e2fbaab2abd1b1`.

**Existing PWA update:** if blocked on actual local schema12 / required13,
close **all** FitBirek windows/tabs, including the blocked new one, and fully
exit the browser/PWA process; then reopen the **same profile**. Do not clear
site data, IndexedDB or pending changes. The isolated two-build test passed
after normal full Chromium exit/reopen with the pending outbox unchanged
before ACK. Closing only an old tab and pressing Retry is not a verified
recovery path; Retry is only an optional compatibility check. Physical
iPhone/Android acceptance remains pending. No production authenticated or
domain-writing smoke was run; known stale bootstrap credentials were not used.
Evidence, backup, exact images, caveats and rollback:
[release 1.15.0+28](docs/releases/2026-10-18-api-web-1.15.0-28.md).

Previous API + web **1.14.0+27 deployed 2026-10-17**, API/sender at
**09:54:41/42 UTC**, web at **09:54:55 UTC**. Guided training/resume,
plan-versus-actual summaries, own variants and cloud filter presets, 369 exercises
and illustrations (19 spine), local Inter and fallback fonts. API omission
protection deployed before web; sender uses the same new API image. Fresh backup,
isolated restore and serialized migrate succeeded; Alembic remained **0010**.
No PostgreSQL/Caddy restart, Compose/network/secret change or domain-writing smoke.
Public static/health/DB/shared-sites checks passed. Authenticated public smoke
remains pending: the historical initial-password file no longer matches the
account, including in the predeploy backup. Do not reset credentials or call this
a full auth acceptance. Known Flutter VS16 warning remains documented.
Evidence, image IDs, backup and rollback:
[release 1.14.0+27](docs/releases/2026-10-17-api-web-1.14.0-27.md).

Previous web **1.13.0+26 deployed 2026-10-16 19:56:57 UTC**: six training-workflow
improvements, local Drift10,363 illustrations unchanged and publicly reverified.
Web-only; no API/PostgreSQL/push-sender restart, no Alembic or Compose/Caddy change.
Standard backup retention35 unchanged. Evidence and rollback:
[release1.13.0+26](docs/releases/2026-10-16-web-1.13.0-26.md).
Web **1.12.0+25 deployed 2026-10-16 13:51:33 UTC**:363 exercises and363
publicly verified illustrations, offline filters and set tracking (local Drift8).
Web-only update; API/PostgreSQL/push-sender unchanged, no Alembic migration.
Standard backup retention35 remained unchanged. Evidence and rollback:
[release report](docs/releases/2026-10-16-web-1.12.0-25.md).
Mentor **1.2.0+4 deployed 2026-09-15 07:37:51 Europe/Warsaw (05:37:51 UTC)**,
Alembic **0009**. This deploy enables configuration and local encryption only:
no provider credentials, both consent defaults false, no provider calls.
Hardware/provider acceptance and independent off-host master-key escrow remain
pending. See [deployment evidence](docs/mentor-deployment-2026-09-15.md).
Release **1.4.0+7** introduced Alembic migration **0010** for Mentor customization
and context consents. Production is already at **0010**, independently verified
before and after release 1.14.0+27. Historical reports below describe older states;
continue using serialized migrations and post-update checks for future releases.
All current runtime Compose commands must include **base + push + mentor**;
two-file commands in historical sections describe earlier deployments only.
Apple Zdrowie **1.1.0+3 deployed**, verified on the host at
**2026-09-13 10:36:20 Europe/Warsaw (08:36:20 UTC)**; Alembic **0008**,
final Nginx runtime includes the offline guide and human-readable build label.
Real iPhone/Shortcut acceptance remains **pending**; no production health token
or import was created during deployment. Evidence and rollback:
[deployment report](docs/apple-health-deployment-2026-09-13.md).
The authenticated Flutter PWA synchronizes through FastAPI/PostgreSQL and uses
Drift SQLite as its per-device offline store.

## Images, services and routing

- `deploy/docker/web.Dockerfile`: digest-pinned Flutter **3.35.4 / Dart 3.9.2**
  multistage build and Nginx runtime. CanvasKit is bundled locally. The
  `verification` target runs analysis and all Flutter tests; the release target
  depends on it, so failing checks prevent building a production image.
  **Serving images must use the final `runtime` target (Nginx), not `release`
  (Flutter builder).**
- The web release stage runs `dart tools/generate_offline_package.dart` after
  the final Flutter build. It generates a content-addressed static manifest and
  replaces the output `flutter_service_worker.js` with the verified-package
  worker; do not serve raw Flutter output without this step. Preserve generator
  access in `.dockerignore`. Full-package preparation is user-approved, separate
  from core precache and from authentication/sync readiness. See
  [offline package](docs/modules/offline-package.md).
- `backend/Dockerfile`: serving `runtime` target and dedicated `migration`
  target with locked Alembic tooling, migrations and `backend/migrate.py`.
  Migration credentials are read internally, never passed in command arguments.
- `deploy/compose.yaml` is installed as `/docker/fit/compose.yaml`, mode `0600`.
  The installed `/docker/fit/compose.push.yaml` adds `push-sender` to `api`,
  `postgres`, `web`. The installed `/docker/fit/compose.mentor.yaml` adds the
  API-only master-key mount. Use all three files in subsequent runtime commands.
  Migration completion gates API startup; explicit `run --rm --no-deps -T migrate`
  is serialized with backup/restore before targeted updates.
- PostgreSQL data: `/docker/fit/data/postgres`. PostgreSQL joins private
  `fit_internal` only. API joins both networks, web joins external `fit_ingress`.
  Caddy reaches aliases `fit-api` and `fit-web`. No Fit host ports are published.
- Existing `/docker/caddy` owns TCP/UDP 80 and 443 and renews TLS automatically.
  `deploy/caddy-fit.caddy` documents its installed Fit host block. `/api` prefix
  is preserved. Nginx's container config `deploy/docker/web-nginx.conf` provides
  SPA fallback, `application/wasm`, and `no-cache` for workers/bootstrap/assets.

The old `deploy/fitbirek-deploy-vps.sh` is retired: it exits 2 before any old
implementation. The old host Nginx config is reference-only. Do not install
host Nginx or Certbot for this stack.

## First installation (historical, already executed without push)

Run as root. Initialization refuses to replace existing secrets.

```bash
python3 /opt/fit/deploy/ops/initialize-runtime.py
docker network create --subnet 172.26.0.0/16 --gateway 172.26.0.1 fit_ingress
docker compose -f /docker/fit/compose.yaml config --quiet
docker compose -f /docker/fit/compose.yaml build
docker compose -f /docker/fit/compose.yaml up -d --wait
python3 /opt/fit/deploy/ops/create-account.py
```

Initial account: configured owner account.
Password file:
`/docker/fit/secrets/initial-account.txt`, root `0600`, directory `0700`.
The file contains only the generated password. It is a historical bootstrap
credential, not a guarantee of the current account password: at release 1.14.0+27
it no longer matched the account. Do not reset it automatically to make smoke
tests pass; authenticated verification requires current operator credentials.
The wrapper feeds the existing
account CLI via stdin and suppresses terminal fallback output. There is no
public signup. Never print the password into logs or pass it in argv.

Database credentials are in root-readable `/docker/fit/.env` and
`/docker/fit/secrets/postgres-password.txt`, both `0600`. The account password
is never mounted in containers; PostgreSQL stores its Argon2 hash.

### Owner password recovery

The owner with SSH access runs this command interactively:

```bash
docker compose \
  -f /docker/fit/compose.yaml \
  -f /docker/fit/compose.push.yaml \
  -f /docker/fit/compose.mentor.yaml \
  exec api python -m app.cli.reset_password
```

The CLI asks for the account email, the new password, and its confirmation.
Do not add `-T`: the CLI requires a TTY and rejects non-interactive input. The
password never appears in argv or logs. A successful reset invalidates active
sessions and removes their push subscriptions, so every signed-in device must
log in again.

Install the Fit Caddy host block and persist external `fit_ingress` in Caddy's
Compose file. Attach the running container and reload without recreation:

```bash
python3 /opt/fit/deploy/ops/check-shared-sites.py before
docker network connect --ip 172.26.0.4 fit_ingress caddy  # first time only; already attached
docker compose -f /docker/caddy/compose.yaml config --quiet
docker exec caddy caddy validate --config /etc/caddy/Caddyfile
docker exec caddy caddy reload --config /etc/caddy/Caddyfile
python3 /opt/fit/deploy/ops/check-shared-sites.py after
```

Existing maintenance/denied hosts have baseline 503/403 responses; compare
against `/docker/fit/shared-sites-before.json` rather than assuming all return 200.

### Forwarded client IP trust

The inspected external `fit_ingress` network uses subnet **172.26.0.0/16**,
gateway **172.26.0.1**. Caddy's existing address **172.26.0.4** is pinned in
`/docker/caddy/compose.yaml` (keep its other network memberships):

```yaml
services:
  caddy:
    networks:
      proxy:
      finanse_ingress:
      fit_ingress:
        ipv4_address: 172.26.0.4
networks:
  fit_ingress:
    external: true
```

The API-only `environment` in both Fit Compose files sets
`FORWARDED_ALLOW_IPS: "172.26.0.4"`. Uvicorn already enables proxy headers;
its loopback-only default otherwise collapses login buckets onto Caddy's IP.
Trust only this exact peer, never `*` or the whole bridge subnet. Caddy's
default handling discards client-supplied forwarding headers at public ingress.

Do not recreate an existing network to apply this fix. On disaster recovery,
check for subnet conflicts and attach Caddy at `.4` before starting Fit services.
If addressing changes, update the Caddy pin and both API templates together.
The Compose pin records the already-running address and needs no Caddy restart
or reload. Apply only the API environment change:

```bash
docker compose -f /docker/caddy/compose.yaml config --quiet
docker compose -f /docker/fit/compose.yaml -f /docker/fit/compose.push.yaml -f /docker/fit/compose.mentor.yaml config --quiet
docker compose -f /docker/fit/compose.yaml -f /docker/fit/compose.push.yaml -f /docker/fit/compose.mentor.yaml up -d --no-deps --no-build --force-recreate --wait --wait-timeout 180 api
# From /opt/fit: use the deployed Uvicorn version and actual container env.
docker exec -i fit-api-1 python - < deploy/ops/check-proxy-trust.py
python3 deploy/ops/check-proxy-public.py
python3 deploy/ops/check-shared-sites.py after
```

The public check logs in, reads protected session/sync endpoints, checks cookie,
Origin and CSRF protections, and logs out. It also exhausts a unique nonexistent
email bucket while varying spoofed XFF, then verifies one non-proxy, non-spoofed
database bucket. That bucket expires through normal limiter cleanup; it does
not exhaust the owner account or write domain records. Secrets remain in memory.

## Updates

### Application version and native builds

Edit only `version: x.y.z+N` in `pubspec.yaml` for each release, increasing N.
Use patch for fixes, minor for features, major for breaking changes; update the
changelog narrowly. Generate and commit `lib/app/app_version.g.dart`:

```bash
dart tools/generate_app_version.dart
dart tools/generate_app_version.dart --check
flutter analyze
flutter test
# Native (Flutter 3.35.4 / Dart 3.9.2, Android SDK and signing configured):
dart tools/generate_app_version.dart --check && flutter build apk --release
dart tools/generate_app_version.dart --check && flutter build appbundle --release
# iOS, on macOS with Xcode and signing configured:
dart tools/generate_app_version.dart --check && flutter build ipa --release
```

Do not override the version with `--build-name`, `--build-number` or version
`--dart-define` flags: generated UI values must match package metadata. Docker
checks the committed generated file before regeneration, analysis and web build.
The web artifact `version.json` must match `AppVersion.name` and `buildNumber`.

Historical production builds used an approved working tree with uncommitted
account/sync implementation. Release 1.16.0+29 identifies clean build source
`b2bffc558380781ffdcc1acc0453225333e4ad60`, published deployment source
`d67dd127ea90ddb78797a41ed2d9ed1c1410134d` and exact API/web images in its report.
Do not reset or overwrite subsequent local work; review
the tree and retain previous images before every release.

```bash
# In /opt/fit:
docker build --target verification -f deploy/docker/web.Dockerfile -t fit-web:verified .
# In /opt/fit/backend:
.venv/bin/pytest -q
# Before rebuilding/promoting production tags: retain the currently running
# API/web/migration images under unique rollback tags and record their IDs.
# Backup must still see the OLD production API/migration tags in its manifest.
systemctl start fit-backup.service
# Confirm Result=success, ExecMainStatus=0, dump SHA-256 and old image IDs.
# Build candidates under unique tags; web MUST use --target runtime.
# Mandatory actual-image gate for API/sender + migration, before any promotion:
python3 deploy/ops/check-backend-images.py \
  --runtime-image fit-api:candidate-<release>-<sha> \
  --migration-image fit-migration:candidate-<release>-<sha>
# Require exit0 and four PASS proofs (both images, app100 and sender65532).
# Store returned immutable IDs with the release and promote ONLY those IDs;
# a rebuild/new ID invalidates this proof. No credentials/DB/network are used.
# This does not replace source manifests, isolated restore or sender heartbeat.
# Verify candidate contents; promote migration only after the backup, then
# run the isolated restore drill with the new migrator before production.
# Promote approved API/web only after successful migration below.
flock -w 900 /run/lock/fit-backup-restore.lock \
  docker compose -f /docker/fit/compose.yaml -f /docker/fit/compose.push.yaml -f /docker/fit/compose.mentor.yaml run --rm --no-deps -T migrate
# Confirm database revision. Promote API first and verify its health and the
# sender heartbeat before promoting web (required by 1.16 date omission).
docker compose -f /docker/fit/compose.yaml -f /docker/fit/compose.push.yaml -f /docker/fit/compose.mentor.yaml config --quiet
docker compose -f /docker/fit/compose.yaml -f /docker/fit/compose.push.yaml -f /docker/fit/compose.mentor.yaml up -d --no-deps --no-build --wait --wait-timeout 180 api push-sender
# After API health, exact image and fresh sender heartbeat pass, promote web:
docker compose -f /docker/fit/compose.yaml -f /docker/fit/compose.push.yaml -f /docker/fit/compose.mentor.yaml up -d --no-deps --no-build --wait --wait-timeout 180 web
```

For template changes:

```bash
install -m 0600 /opt/fit/deploy/compose.yaml /docker/fit/compose.yaml
install -m 0600 /opt/fit/deploy/compose.push.yaml /docker/fit/compose.push.yaml
install -m 0600 /opt/fit/deploy/compose.mentor.yaml /docker/fit/compose.mentor.yaml
docker compose -f /docker/fit/compose.yaml -f /docker/fit/compose.push.yaml -f /docker/fit/compose.mentor.yaml config --quiet
```

Resolved Compose output contains database credentials.
For rollback retain compatible previous API/web images and the pre-update dump.
Do not blindly downgrade Alembic or delete the persistent data directory.

## Backups and restoration

```bash
# Install only the units involved in the change; do not use a wildcard.
install -m 0644 /opt/fit/deploy/ops/systemd/fit-backup.service /opt/fit/deploy/ops/systemd/fit-backup.timer /opt/fit/deploy/ops/systemd/fit-restore-verify.service /opt/fit/deploy/ops/systemd/fit-restore-verify.timer /etc/systemd/system/
systemctl daemon-reload
systemctl enable --now fit-backup.timer fit-restore-verify.timer
systemctl start fit-backup.service
systemctl start fit-restore-verify.service
systemctl list-timers 'fit-*'
journalctl -u fit-backup.service -u fit-restore-verify.service
```

- Daily dump: **01:30 Europe/Warsaw**, before existing Restic 02:00 plus jitter.
- Monthly drill: **first Sunday at 04:30 Europe/Warsaw**.
- Both serialize with `/run/lock/fit-backup-restore.lock` (900-second wait).
- `database-backup.py` automatically includes each installed Push and Mentor
  overlay for every Compose call (including the isolated migration); base-only
  installations remain supported. The Mentor overlay mounts its key only into
  `api`, never `migrate`. It never runs `up` or disables/recreates the sender.
- Atomic timestamped bundles in `/docker/fit/data/backups` contain a custom,
  serializable-deferrable `database.dump` and `manifest.json` with SHA-256,
  Alembic revision, Git SHA, dirty-tree flag and API/migration image IDs.
  Latest 35 local bundles are retained. This protected full DR dump includes
  encrypted `mentor_credentials` rows. Local bundles are sensitive: root-owned
  `0700` directories and `0600` files (script umask `0077`). Restoring usable
  provider credentials requires the original separately escrowed master key and
  preserved account/provider binding. Flutter app export is a different boundary:
  it contains neither mentor keys nor credential ciphertexts.
- Existing encrypted Restic via `/opt/backup/restic-backup.sh` includes `/docker` and `/etc`, hence
  dumps, runtime secrets and units are covered. No shared Restic changes were
  needed. Logical dumps are the database recovery source; copies of live
  PostgreSQL files are not consistent backups.
- Restore checks checksum and revision, creates **fit_restore only**, restores,
  applies migrations, verifies one account and non-null sync IDs/positive
  versions, then drops the isolated database on success or failure. It refuses
  to replace an already-existing `fit_restore` database.
- Hardened systemd services report failures through systemd/journal and
  `fit-operations` error logs. No external email notification is configured.

### Optional mentor overlay

Storing valuable Mentor provider credentials requires an independently escrowed Fernet master key
and the optional API-only `deploy/compose.mentor.yaml` overlay. Its example
host file path, `/var/lib/fit-mentor-secrets/master.key`, is deliberately
outside `/docker` and `/etc`, so existing Restic coverage does not copy it.
Determine the API image's numeric UID:GID first with an isolated `docker run
--rm --network none fit-api:production id`; do not use root-only source-file
permissions because the API is non-root. The key is never generated in runtime
or stored in the repository, `.env`, or database dump. Read
[docs/mentor.md](docs/mentor.md). Installing the schema, web/API and master-key
overlay is authorized with no provider keys and both consents false. Storage
readiness proves local encryption only, not external AI readiness. Complete
provider, privacy, retention, rotation and hardware gates before actual provider
use. Independently encrypted off-host escrow and verified key recovery are
required before storing valuable provider credentials; local key creation does
not complete escrow. Record it as pending, without changing shared Restic.

Verify a selected recovered bundle:

```bash
bash /opt/fit/deploy/ops/restore-verify.sh /docker/fit/data/backups/TIMESTAMP
```

For disaster recovery, recover the runtime secrets, source/images and dump from
Restic, start PostgreSQL, and verify the recovered bundle in isolation before
cutover. Stop API and preserve the current production database before a manual
production restoration. The automated drill cannot overwrite production.

## Verification

### Web Push implementation status

Web Push is **deployed and enabled since 2026-09-11**. It includes
the authenticated installation registry, independent sender/scheduler, Flutter
opt-in settings, `/push/` worker and operations alert/recovery monitoring.
No VAPID secret is needed to start the existing API; only the optional sender
mounts the private key. Migrations through `0007` must precede this API version.
See [docs/web-push.md](docs/web-push.md) for the API contract, VAPID file permissions,
optional `compose.push.yaml` overlay, tests, hardware acceptance gate and limits.
The overlay is installed: include **all three** Compose files in future commands.
The push deployment originally had Alembic `0007`, a fresh sender heartbeat, protected status `ready`,
and enabled `fit-push-monitor.timer`. Actual iPhone delivery remains a manual gate.
Evidence, image IDs, checksums and rollback: [deployment report](docs/web-push-deployment-2026-09-11.md).

### Existing production checks

After a Web cutover, compare the public package with the files extracted from
the **verified candidate image ID** (not from the live URL). Run once per release:

```bash
python3 deploy/ops/verify_web_package.py /path/to/extracted/nginx/html
```

The check reads all assets over HTTPS, including both `?fit-shell=` URLs,
and compares them with the local files, manifest hashes and embedded worker
manifest. Record the JSON result. A mismatch exits nonzero; investigate before
proceeding. This is a release check, not a frequent uptime probe. Offline tests:
`python3 -m unittest discover -s deploy/ops -p test_verify_web_package.py`.

```bash
docker compose -f /docker/fit/compose.yaml -f /docker/fit/compose.push.yaml -f /docker/fit/compose.mentor.yaml ps -a
curl -fsS https://fit.birek.online/api/health
curl -fsSI https://fit.birek.online/
curl -fsSI https://fit.birek.online/sqlite3.wasm
curl -fsSI https://fit.birek.online/drift_worker.dart.js
curl -fsSI https://fit.birek.online/flutter_service_worker.js
curl -fsSI https://fit.birek.online/today
python3 /opt/fit/deploy/ops/check-shared-sites.py after
```

Expected for the currently deployed stack: three healthy services, running sender
with fresh DB heartbeat and explicit migration exit 0 / DB revision `0010`;
health `{"status":"ok"}`;
static/SPA paths 200; Wasm `application/wasm`; workers `Cache-Control: no-cache`;
valid public TLS chain. Browser verification includes login, offline mood
creation, reconnect, second-profile synchronization, logout and protected-route
redirection. The web Dio base is empty because paths begin with `/api/`;
using `/` produces a wrong protocol-relative `//api/...` URL.

Do not run domain-writing browser-smoke as part of the 1.1.0+3 production
acceptance. This release used anonymous HTTP/static checks and read-only DB
integrity checks, without login, token generation or health imports. The real
iPhone acceptance is a separate manual gate.

For a separately authorized domain-writing test, run
`python3 /opt/fit/deploy/ops/browser-smoke.py` as root with Python Playwright
and Chromium installed. It checks login in two independent browser contexts,
creates one offline mood, verifies sync/reload/logout, and tombstones its test
records. It requires no existing mood entry today. On a new account it temporarily
uses onboarding defaults and removes that test profile afterward. Failed smoke
runs require checking and cleaning their specific test records before retrying.

Remote snapshot writes use typed Drift companions with explicit nulls so that
replaying a deletion followed by revival clears the old deletion marker. The
regression test is in `test/core/sync_service_test.dart`.

The release uses JavaScript plus CanvasKit/SQLite Wasm. Flutter's optional
full-Dart-Wasm dry run reports flutter_secure_storage_web incompatibilities;
these do not prevent the selected JavaScript production build.
