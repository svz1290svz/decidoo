import 'dotenv/config';
import bcrypt from 'bcryptjs';
import { PrismaClient, UserRole } from '@prisma/client';

const prisma = new PrismaClient();

// Restaurant and menu data must come from verified, attributable sources.
// This seed intentionally creates no synthetic restaurants or menu items.

async function seedAdmin() {
  const email = process.env.SEED_ADMIN_EMAIL?.trim().toLowerCase();
  const password = process.env.SEED_ADMIN_PASSWORD;
  if (!email || !password) return;
  if (password.length < 12) throw new Error('SEED_ADMIN_PASSWORD must be at least 12 characters');

  await prisma.user.upsert({
    where: { email },
    update: { role: UserRole.ADMIN, status: 'ACTIVE' },
    create: {
      email,
      passwordHash: await bcrypt.hash(password, 12),
      displayName: 'Decidoo Admin',
      role: UserRole.ADMIN,
      onboardingDone: true,
    },
  });
}

try {
  await seedAdmin();
  console.log('Decidoo admin seed completed. No synthetic restaurant data was created.');
} finally {
  await prisma.$disconnect();
}
