# Decidoo PostgreSQL Backup and Migration Runbook

## Current source database

- Provider: Render Postgres
- Instance: `decidoo-postgres`
- PostgreSQL: 18
- Plan: Free
- Region: Frankfurt
- Current state: available
- Expiration: 2027-02-01
- Important: Free Render Postgres has no managed backups or point-in-time recovery. Export the database before expiration.

Never commit a database URL, password, dump file, customer data, or secret to this repository.

## Phase 1 — Secure logical backup

1. Open the Render Dashboard and select `decidoo-postgres`.
2. Open **Connect** and copy the **External Database URL** locally. Do not paste it into chat, tickets, GitHub, or shell history.
3. Open **Networking** and add only the current workstation's public IP as a single `/32` CIDR. Do not use `0.0.0.0/0`.
4. Install PostgreSQL 18 client utilities locally.
5. Run the following in a private terminal. Enter the URL through a protected environment variable or prompt; do not put the password directly in the command.

```bash
read -s EXTERNAL_DATABASE_URL
export EXTERNAL_DATABASE_URL
pg_dump --format=custom --no-owner --no-acl \
  --file="decidoo_$(date -u +%Y%m%dT%H%M%SZ).dump" \
  "$EXTERNAL_DATABASE_URL"
unset EXTERNAL_DATABASE_URL
```

6. Verify the dump can be read:

```bash
pg_restore --list decidoo_*.dump > backup-contents.txt
test -s backup-contents.txt
sha256sum decidoo_*.dump > SHA256SUMS.txt
```

7. Store the dump and checksum in an encrypted, access-controlled location outside the repository. Keep at least two copies.
8. Remove the temporary workstation IP from the Render database allowlist.

A backup is **not accepted** until `pg_dump` exits successfully, `pg_restore --list` succeeds, and the file has been copied to the protected backup location.

## Phase 2 — Restore rehearsal

1. Provision an empty PostgreSQL 18 target in the chosen destination.
2. Restore into the empty target (do not use `--clean` against a database containing data):

```bash
pg_restore --no-owner --no-acl \
  --dbname="$NEW_DATABASE_URL" \
  decidoo_YYYYMMDDTHHMMSSZ.dump
```

3. Verify table inventory, row counts for core tables (`User`, `Restaurant`, `Meal`, `RefreshToken`, `ConsentLog`, `DataRequest`), migration history, and foreign-key integrity.
4. Run backend tests and the API smoke checks against the restored target.
5. Do not switch production traffic until the restore rehearsal is clean.

## Phase 3 — Controlled cutover

1. Freeze schema changes and record the cutover time.
2. Take a final source dump using the same procedure.
3. Restore the final dump to the target and verify row counts.
4. Update Render's `DATABASE_URL` secret to the target's private connection URL when the API and target database share a Render region/workspace and private networking is supported.
5. Deploy the API and verify `/health`, `/ready`, authentication, restaurant listing, owner onboarding, menu reads, and recommendation requests.
6. Keep the original source database unchanged until production verification and a rollback window have passed.

## Rollback

If the new target fails verification, restore the previous `DATABASE_URL` value and redeploy. Do not delete the original database until the new target is proven healthy and a separate verified backup exists.

## Operational rules

- Keep PostgreSQL major versions compatible (source is PostgreSQL 18).
- Use private connection URLs for services on the same provider/network.
- Do not open the database to all IP addresses.
- Rotate credentials if a database URL has ever been exposed in chat, logs, or source control.
- Render Free Postgres has no managed backup/PITR; do not assume an automatic backup exists.
