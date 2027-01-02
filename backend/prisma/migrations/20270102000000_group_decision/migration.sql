ALTER TYPE "ConsentType" ADD VALUE IF NOT EXISTS 'GROUP_HEALTH_DATA';

DO $$ BEGIN
  CREATE TYPE "DecisionGroupStatus" AS ENUM ('OPEN', 'VOTING', 'COMPLETED', 'CANCELLED');
EXCEPTION
  WHEN duplicate_object THEN NULL;
END $$;

CREATE TABLE IF NOT EXISTS "DecisionGroup" (
    "id" TEXT NOT NULL,
    "name" TEXT NOT NULL,
    "inviteCode" TEXT NOT NULL,
    "ownerUserId" TEXT NOT NULL,
    "status" "DecisionGroupStatus" NOT NULL DEFAULT 'OPEN',
    "expiresAt" TIMESTAMP(3) NOT NULL,
    "winnerCandidateId" TEXT,
    "createdAt" TIMESTAMP(3) NOT NULL DEFAULT CURRENT_TIMESTAMP,
    "updatedAt" TIMESTAMP(3) NOT NULL,
    CONSTRAINT "DecisionGroup_pkey" PRIMARY KEY ("id")
);

CREATE TABLE IF NOT EXISTS "DecisionGroupMember" (
    "id" TEXT NOT NULL,
    "groupId" TEXT NOT NULL,
    "userId" TEXT NOT NULL,
    "role" TEXT NOT NULL DEFAULT 'MEMBER',
    "joinedAt" TIMESTAMP(3) NOT NULL DEFAULT CURRENT_TIMESTAMP,
    CONSTRAINT "DecisionGroupMember_pkey" PRIMARY KEY ("id")
);

CREATE TABLE IF NOT EXISTS "DecisionPreference" (
    "id" TEXT NOT NULL,
    "memberId" TEXT NOT NULL,
    "minBudget" DECIMAL(10,2),
    "maxBudget" DECIMAL(10,2),
    "favoriteCuisines" TEXT[] NOT NULL DEFAULT ARRAY[]::TEXT[],
    "preferredMealTypes" TEXT[] NOT NULL DEFAULT ARRAY[]::TEXT[],
    "dislikedIngredients" TEXT[] NOT NULL DEFAULT ARRAY[]::TEXT[],
    "allergens" TEXT[] NOT NULL DEFAULT ARRAY[]::TEXT[],
    "vegetarian" BOOLEAN NOT NULL DEFAULT false,
    "vegan" BOOLEAN NOT NULL DEFAULT false,
    "halalOnly" BOOLEAN NOT NULL DEFAULT false,
    "glutenFree" BOOLEAN NOT NULL DEFAULT false,
    "lactoseFree" BOOLEAN NOT NULL DEFAULT false,
    "updatedAt" TIMESTAMP(3) NOT NULL,
    CONSTRAINT "DecisionPreference_pkey" PRIMARY KEY ("id")
);

CREATE TABLE IF NOT EXISTS "DecisionCandidate" (
    "id" TEXT NOT NULL,
    "groupId" TEXT NOT NULL,
    "restaurantId" TEXT NOT NULL,
    "mealId" TEXT,
    "compatibilityScore" DECIMAL(10,6) NOT NULL,
    "explanation" TEXT NOT NULL,
    "createdAt" TIMESTAMP(3) NOT NULL DEFAULT CURRENT_TIMESTAMP,
    CONSTRAINT "DecisionCandidate_pkey" PRIMARY KEY ("id")
);

CREATE TABLE IF NOT EXISTS "DecisionVote" (
    "id" TEXT NOT NULL,
    "groupId" TEXT NOT NULL,
    "memberId" TEXT NOT NULL,
    "candidateId" TEXT NOT NULL,
    "createdAt" TIMESTAMP(3) NOT NULL DEFAULT CURRENT_TIMESTAMP,
    "updatedAt" TIMESTAMP(3) NOT NULL,
    CONSTRAINT "DecisionVote_pkey" PRIMARY KEY ("id")
);

CREATE UNIQUE INDEX IF NOT EXISTS "DecisionGroup_inviteCode_key" ON "DecisionGroup"("inviteCode");
CREATE INDEX IF NOT EXISTS "DecisionGroup_ownerUserId_createdAt_idx" ON "DecisionGroup"("ownerUserId", "createdAt");
CREATE INDEX IF NOT EXISTS "DecisionGroup_status_expiresAt_idx" ON "DecisionGroup"("status", "expiresAt");
CREATE UNIQUE INDEX IF NOT EXISTS "DecisionGroupMember_groupId_userId_key" ON "DecisionGroupMember"("groupId", "userId");
CREATE INDEX IF NOT EXISTS "DecisionGroupMember_userId_joinedAt_idx" ON "DecisionGroupMember"("userId", "joinedAt");
CREATE UNIQUE INDEX IF NOT EXISTS "DecisionPreference_memberId_key" ON "DecisionPreference"("memberId");
CREATE INDEX IF NOT EXISTS "DecisionCandidate_groupId_compatibilityScore_idx" ON "DecisionCandidate"("groupId", "compatibilityScore");
CREATE UNIQUE INDEX IF NOT EXISTS "DecisionVote_memberId_key" ON "DecisionVote"("memberId");
CREATE INDEX IF NOT EXISTS "DecisionVote_groupId_candidateId_idx" ON "DecisionVote"("groupId", "candidateId");

DO $$ BEGIN
  IF NOT EXISTS (SELECT 1 FROM pg_constraint WHERE conname = 'DecisionGroup_ownerUserId_fkey') THEN
    ALTER TABLE "DecisionGroup" ADD CONSTRAINT "DecisionGroup_ownerUserId_fkey" FOREIGN KEY ("ownerUserId") REFERENCES "User"("id") ON DELETE CASCADE ON UPDATE CASCADE;
  END IF;
END $$;
DO $$ BEGIN
  IF NOT EXISTS (SELECT 1 FROM pg_constraint WHERE conname = 'DecisionGroupMember_groupId_fkey') THEN
    ALTER TABLE "DecisionGroupMember" ADD CONSTRAINT "DecisionGroupMember_groupId_fkey" FOREIGN KEY ("groupId") REFERENCES "DecisionGroup"("id") ON DELETE CASCADE ON UPDATE CASCADE;
  END IF;
END $$;
DO $$ BEGIN
  IF NOT EXISTS (SELECT 1 FROM pg_constraint WHERE conname = 'DecisionGroupMember_userId_fkey') THEN
    ALTER TABLE "DecisionGroupMember" ADD CONSTRAINT "DecisionGroupMember_userId_fkey" FOREIGN KEY ("userId") REFERENCES "User"("id") ON DELETE CASCADE ON UPDATE CASCADE;
  END IF;
END $$;
DO $$ BEGIN
  IF NOT EXISTS (SELECT 1 FROM pg_constraint WHERE conname = 'DecisionPreference_memberId_fkey') THEN
    ALTER TABLE "DecisionPreference" ADD CONSTRAINT "DecisionPreference_memberId_fkey" FOREIGN KEY ("memberId") REFERENCES "DecisionGroupMember"("id") ON DELETE CASCADE ON UPDATE CASCADE;
  END IF;
END $$;
DO $$ BEGIN
  IF NOT EXISTS (SELECT 1 FROM pg_constraint WHERE conname = 'DecisionCandidate_groupId_fkey') THEN
    ALTER TABLE "DecisionCandidate" ADD CONSTRAINT "DecisionCandidate_groupId_fkey" FOREIGN KEY ("groupId") REFERENCES "DecisionGroup"("id") ON DELETE CASCADE ON UPDATE CASCADE;
  END IF;
END $$;
DO $$ BEGIN
  IF NOT EXISTS (SELECT 1 FROM pg_constraint WHERE conname = 'DecisionCandidate_restaurantId_fkey') THEN
    ALTER TABLE "DecisionCandidate" ADD CONSTRAINT "DecisionCandidate_restaurantId_fkey" FOREIGN KEY ("restaurantId") REFERENCES "Restaurant"("id") ON DELETE CASCADE ON UPDATE CASCADE;
  END IF;
END $$;
DO $$ BEGIN
  IF NOT EXISTS (SELECT 1 FROM pg_constraint WHERE conname = 'DecisionCandidate_mealId_fkey') THEN
    ALTER TABLE "DecisionCandidate" ADD CONSTRAINT "DecisionCandidate_mealId_fkey" FOREIGN KEY ("mealId") REFERENCES "Meal"("id") ON DELETE SET NULL ON UPDATE CASCADE;
  END IF;
END $$;
DO $$ BEGIN
  IF NOT EXISTS (SELECT 1 FROM pg_constraint WHERE conname = 'DecisionVote_groupId_fkey') THEN
    ALTER TABLE "DecisionVote" ADD CONSTRAINT "DecisionVote_groupId_fkey" FOREIGN KEY ("groupId") REFERENCES "DecisionGroup"("id") ON DELETE CASCADE ON UPDATE CASCADE;
  END IF;
END $$;
DO $$ BEGIN
  IF NOT EXISTS (SELECT 1 FROM pg_constraint WHERE conname = 'DecisionVote_memberId_fkey') THEN
    ALTER TABLE "DecisionVote" ADD CONSTRAINT "DecisionVote_memberId_fkey" FOREIGN KEY ("memberId") REFERENCES "DecisionGroupMember"("id") ON DELETE CASCADE ON UPDATE CASCADE;
  END IF;
END $$;
DO $$ BEGIN
  IF NOT EXISTS (SELECT 1 FROM pg_constraint WHERE conname = 'DecisionVote_candidateId_fkey') THEN
    ALTER TABLE "DecisionVote" ADD CONSTRAINT "DecisionVote_candidateId_fkey" FOREIGN KEY ("candidateId") REFERENCES "DecisionCandidate"("id") ON DELETE CASCADE ON UPDATE CASCADE;
  END IF;
END $$;
