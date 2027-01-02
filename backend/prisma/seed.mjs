import 'dotenv/config';
import bcrypt from 'bcryptjs';
import { PrismaClient, RestaurantStatus, UserRole } from '@prisma/client';

const prisma = new PrismaClient();

// Restaurant and menu data must come from verified, attributable sources.
// Do not seed synthetic businesses, ratings, addresses, or prices into production.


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

async function seedRestaurants() {
  for (const item of restaurants) {
    const { meals, ...restaurantData } = item;
    const restaurant = await prisma.restaurant.upsert({
      where: { slug: item.slug },
      update: { ...restaurantData, status: RestaurantStatus.ACTIVE, isVerified: true, isOpen: true },
      create: { ...restaurantData, status: RestaurantStatus.ACTIVE, isVerified: true, isOpen: true },
    });

    const category = await prisma.menuCategory.upsert({
      where: { id: `seed-${item.slug}` },
      update: { name: 'Öne Çıkanlar', restaurantId: restaurant.id, isActive: true },
      create: { id: `seed-${item.slug}`, name: 'Öne Çıkanlar', restaurantId: restaurant.id, isActive: true },
    });

    for (const meal of meals) {
      const existing = await prisma.meal.findFirst({ where: { restaurantId: restaurant.id, name: meal.name } });
      const data = {
        ...meal,
        restaurantId: restaurant.id,
        categoryId: category.id,
        currency: 'TRY',
        ingredients: [],
        allergens: [],
        isAvailable: true,
      };
      if (existing) await prisma.meal.update({ where: { id: existing.id }, data });
      else await prisma.meal.create({ data });
    }
  }
}

try {
  await seedAdmin();
  await seedRestaurants();
  console.log('Decidoo seed completed.');
} finally {
  await prisma.$disconnect();
}
