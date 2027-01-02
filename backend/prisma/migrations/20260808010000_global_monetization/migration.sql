-- Core monetization tables and enums are created by the generated baseline migration.
-- Preserve the additional idempotency constraint introduced by this migration.
CREATE UNIQUE INDEX IF NOT EXISTS "BillableAction_recommendationLogId_action_key"
ON "BillableAction"("recommendationLogId", "action");
