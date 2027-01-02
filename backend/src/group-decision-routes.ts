import { randomBytes } from 'node:crypto';
import type { FastifyInstance, FastifyRequest } from 'fastify';
import { ConsentType, DecisionGroupStatus, RestaurantStatus } from '@prisma/client';
import { z } from 'zod';
import { verifyAccessToken } from './auth.js';
import { prisma } from './db.js';

const createSchema = z.object({ name: z.string().trim().min(2).max(80) });
const joinSchema = z.object({ inviteCode: z.string().trim().min(8).max(32).toUpperCase() });
const preferenceSchema = z.object({
  minBudget: z.coerce.number().min(0).max(100000).optional(),
  maxBudget: z.coerce.number().min(0).max(100000).optional(),
  favoriteCuisines: z.array(z.string().trim().min(1).max(60)).max(20).default([]),
  preferredMealTypes: z.array(z.string().trim().min(1).max(60)).max(20).default([]),
  dislikedIngredients: z.array(z.string().trim().min(1).max(80)).max(50).default([]),
  allergens: z.array(z.string().trim().min(1).max(80)).max(30).default([]),
  vegetarian: z.boolean().default(false),
  vegan: z.boolean().default(false),
  halalOnly: z.boolean().default(false),
  glutenFree: z.boolean().default(false),
  lactoseFree: z.boolean().default(false),
  healthDataConsent: z.boolean().optional(),
}).superRefine((value, context) => {
  if (value.minBudget !== undefined && value.maxBudget !== undefined && value.minBudget > value.maxBudget) {
    context.addIssue({ code: z.ZodIssueCode.custom, path: ['maxBudget'], message: 'Maximum budget must be at least the minimum budget.' });
  }
});
const voteSchema = z.object({ candidateId: z.string().cuid() });

const userIdFromRequest = (request: FastifyRequest): string => {
  const header = request.headers.authorization;
  if (!header?.startsWith('Bearer ')) throw new Error('UNAUTHORIZED');
  return verifyAccessToken(header.slice(7).trim()).sub;
};

const memberFor = async (groupId: string, userId: string) =>
  prisma.decisionGroupMember.findUnique({ where: { groupId_userId: { groupId, userId } }, include: { preference: true, user: { select: { id: true, displayName: true } } } });

const groupForMember = async (groupId: string, userId: string) => {
  const member = await memberFor(groupId, userId);
  if (!member) return null;
  const group = await prisma.decisionGroup.findUnique({
    where: { id: groupId },
    include: {
      members: { include: { user: { select: { id: true, displayName: true } }, preference: true, vote: true }, orderBy: { joinedAt: 'asc' } },
      candidates: { include: { restaurant: { select: { id: true, name: true, city: true, district: true } }, meal: { select: { id: true, name: true, price: true, currency: true, allergens: true, ingredients: true } }, votes: { select: { id: true } } }, orderBy: { compatibilityScore: 'desc' } },
    },
  });
  return group;
};

export const registerGroupDecisionRoutes = async (app: FastifyInstance): Promise<void> => {
  app.post('/v1/groups', async (request, reply) => {
    let userId: string;
    try { userId = userIdFromRequest(request); } catch { return reply.code(401).send({ error: 'AUTH_REQUIRED' }); }
    const parsed = createSchema.safeParse(request.body);
    if (!parsed.success) return reply.code(400).send({ error: 'INVALID_INPUT', details: parsed.error.flatten() });
    const inviteCode = randomBytes(9).toString('base64url').toUpperCase();
    const group = await prisma.decisionGroup.create({
      data: {
        name: parsed.data.name,
        inviteCode,
        ownerUserId: userId,
        expiresAt: new Date(Date.now() + 24 * 60 * 60 * 1000),
        members: { create: { userId, role: 'OWNER' } },
      },
      select: { id: true, name: true, inviteCode: true, status: true, expiresAt: true, createdAt: true },
    });
    return reply.code(201).send({ group });
  });

  app.post('/v1/groups/join', async (request, reply) => {
    let userId: string;
    try { userId = userIdFromRequest(request); } catch { return reply.code(401).send({ error: 'AUTH_REQUIRED' }); }
    const parsed = joinSchema.safeParse(request.body);
    if (!parsed.success) return reply.code(400).send({ error: 'INVALID_INPUT' });
    const group = await prisma.decisionGroup.findUnique({ where: { inviteCode: parsed.data.inviteCode } });
    if (!group || group.expiresAt <= new Date() || group.status === DecisionGroupStatus.COMPLETED || group.status === DecisionGroupStatus.CANCELLED) return reply.code(404).send({ error: 'GROUP_NOT_AVAILABLE' });
    const existing = await prisma.decisionGroupMember.findUnique({ where: { groupId_userId: { groupId: group.id, userId } } });
    if (existing) return { groupId: group.id, joined: true };
    const count = await prisma.decisionGroupMember.count({ where: { groupId: group.id } });
    if (count >= 20) return reply.code(409).send({ error: 'GROUP_FULL' });
    if (group.status !== DecisionGroupStatus.OPEN) return reply.code(409).send({ error: 'GROUP_LOCKED' });
    await prisma.decisionGroupMember.create({ data: { groupId: group.id, userId } });
    return reply.code(201).send({ groupId: group.id, joined: true });
  });

  app.get('/v1/groups', async (request, reply) => {
    let userId: string;
    try { userId = userIdFromRequest(request); } catch { return reply.code(401).send({ error: 'AUTH_REQUIRED' }); }
    const memberships = await prisma.decisionGroupMember.findMany({
      where: { userId },
      include: { group: { select: { id: true, name: true, status: true, expiresAt: true, createdAt: true, _count: { select: { members: true } } } } },
      orderBy: { joinedAt: 'desc' },
    });
    return { groups: memberships.map((item) => ({ ...item.group, memberCount: item.group._count.members })) };
  });

  app.delete<{ Params: { id: string } }>('/v1/groups/:id/leave', async (request, reply) => {
    let userId: string;
    try { userId = userIdFromRequest(request); } catch { return reply.code(401).send({ error: 'AUTH_REQUIRED' }); }
    const group = await prisma.decisionGroup.findUnique({ where: { id: request.params.id }, select: { ownerUserId: true } });
    if (!group) return reply.code(404).send({ error: 'GROUP_NOT_FOUND' });
    if (group.ownerUserId === userId) return reply.code(409).send({ error: 'OWNER_CANNOT_LEAVE' });
    const result = await prisma.decisionGroupMember.deleteMany({ where: { groupId: request.params.id, userId } });
    if (result.count === 0) return reply.code(404).send({ error: 'GROUP_NOT_FOUND' });
    return reply.code(204).send();
  });

  app.get<{ Params: { id: string } }>('/v1/groups/:id', async (request, reply) => {
    let userId: string;
    try { userId = userIdFromRequest(request); } catch { return reply.code(401).send({ error: 'AUTH_REQUIRED' }); }
    const group = await groupForMember(request.params.id, userId);
    if (!group) return reply.code(404).send({ error: 'GROUP_NOT_FOUND' });
    return { group: { ...group, candidates: group.candidates.map((candidate) => ({ ...candidate, compatibilityScore: Number(candidate.compatibilityScore), meal: candidate.meal ? { ...candidate.meal, price: Number(candidate.meal.price) } : null, voteCount: candidate.votes.length })), members: group.members.map((member) => ({ id: member.id, userId: member.userId, displayName: member.user.displayName, role: member.role, preference: member.preference, hasVoted: Boolean(member.vote) })) } };
  });

  app.put<{ Params: { id: string } }>('/v1/groups/:id/preferences', async (request, reply) => {
    let userId: string;
    try { userId = userIdFromRequest(request); } catch { return reply.code(401).send({ error: 'AUTH_REQUIRED' }); }
    const parsed = preferenceSchema.safeParse(request.body);
    if (!parsed.success) return reply.code(400).send({ error: 'INVALID_INPUT', details: parsed.error.flatten() });
    const member = await memberFor(request.params.id, userId);
    if (!member) return reply.code(404).send({ error: 'GROUP_NOT_FOUND' });
    const group = await prisma.decisionGroup.findUnique({ where: { id: request.params.id } });
    if (!group || group.status !== DecisionGroupStatus.OPEN || group.expiresAt <= new Date()) return reply.code(409).send({ error: 'PREFERENCES_LOCKED' });
    if (parsed.data.minBudget !== undefined && parsed.data.maxBudget !== undefined && parsed.data.minBudget > parsed.data.maxBudget) return reply.code(400).send({ error: 'INVALID_BUDGET_RANGE' });
    if (parsed.data.allergens.length > 0 && parsed.data.healthDataConsent !== true) {
      return reply.code(400).send({ error: 'GROUP_HEALTH_DATA_CONSENT_REQUIRED' });
    }
    const { healthDataConsent: _healthDataConsent, ...preferenceData } = parsed.data;
    const preference = await prisma.$transaction(async (tx) => {
      const saved = await tx.decisionPreference.upsert({
        where: { memberId: member.id },
        create: { memberId: member.id, ...preferenceData },
        update: { ...preferenceData },
      });
      if (parsed.data.allergens.length > 0) {
        await tx.consentLog.create({
          data: { userId, type: ConsentType.GROUP_HEALTH_DATA, granted: true, version: 'group-health-data-v1', ipAddress: request.ip },
        });
      } else if ((member.preference?.allergens.length ?? 0) > 0) {
        await tx.consentLog.create({
          data: { userId, type: ConsentType.GROUP_HEALTH_DATA, granted: false, version: 'group-health-data-v1', ipAddress: request.ip },
        });
      }
      return saved;
    });
    return { preference };
  });

  app.post<{ Params: { id: string } }>('/v1/groups/:id/recommendations', async (request, reply) => {
    let userId: string;
    try { userId = userIdFromRequest(request); } catch { return reply.code(401).send({ error: 'AUTH_REQUIRED' }); }
    const group = await groupForMember(request.params.id, userId);
    if (!group) return reply.code(404).send({ error: 'GROUP_NOT_FOUND' });
    if (group.status !== DecisionGroupStatus.OPEN) return reply.code(409).send({ error: 'GROUP_NOT_OPEN' });
    if (group.members.length < 2) return reply.code(409).send({ error: 'NEED_MORE_MEMBERS' });
    if (group.members.some((member) => !member.preference)) return reply.code(409).send({ error: 'ALL_PREFERENCES_REQUIRED' });
    const prefs = group.members.map((member) => member.preference!);
    const minBudget = Math.max(0, ...prefs.map((p) => p.minBudget === null ? 0 : Number(p.minBudget)));
    const maxBudgets = prefs.map((p) => p.maxBudget === null ? Infinity : Number(p.maxBudget));
    const maxBudget = Math.min(...maxBudgets);
    if (minBudget > maxBudget) return reply.code(409).send({ error: 'NO_COMMON_BUDGET' });
    const meals = await prisma.meal.findMany({
      where: { isAvailable: true, restaurant: { status: RestaurantStatus.ACTIVE }, price: { gte: minBudget, ...(Number.isFinite(maxBudget) ? { lte: maxBudget } : {}) } },
      include: { restaurant: { select: { id: true, name: true, city: true, district: true } } },
      take: 250,
      orderBy: { createdAt: 'desc' },
    });
    const ranked = meals.flatMap((meal) => {
      const ingredients = meal.ingredients.map((v) => v.toLocaleLowerCase('tr-TR'));
      const allergens = meal.allergens.map((v) => v.toLocaleLowerCase('tr-TR'));
      // Allergies and explicit exclusions are hard constraints for every participant.
      if (prefs.some((p) => {
        const declaredAllergens = p.allergens.map((v) => v.toLocaleLowerCase('tr-TR'));
        const excludedIngredients = p.dislikedIngredients.map((v) => v.toLocaleLowerCase('tr-TR'));
        const unknownAllergens = declaredAllergens.length > 0 && allergens.length === 0;
        const unknownIngredients = excludedIngredients.length > 0 && ingredients.length === 0;
        const allergenMatch = declaredAllergens.some((declared) => allergens.some((actual) => actual.includes(declared) || declared.includes(actual)));
        const ingredientMatch = excludedIngredients.some((excluded) => ingredients.some((actual) => actual.includes(excluded) || excluded.includes(actual)));
        const lactoseMatch = p.lactoseFree && (allergens.length === 0 || allergens.some((v) => v.includes('süt') || v.includes('lactose') || v.includes('milk')));
        return unknownAllergens || unknownIngredients || allergenMatch || ingredientMatch || lactoseMatch;
      })) return [];
      if (prefs.some((p) => (p.vegan && !meal.isVegan) || (p.vegetarian && !(meal.isVegetarian || meal.isVegan)) || (p.glutenFree && !meal.isGlutenFree) || (p.halalOnly && !meal.isHalal))) return [];
      let score = 0;
      for (const pref of prefs) {
        if (pref.favoriteCuisines.some((v) => v.toLocaleLowerCase('tr-TR') === (meal.cuisine ?? '').toLocaleLowerCase('tr-TR'))) score += 3;
        if (pref.preferredMealTypes.some((v) => v.toLocaleLowerCase('tr-TR') === (meal.mealType ?? '').toLocaleLowerCase('tr-TR'))) score += 2;
      }
      return [{ meal, score }];
    }).sort((a, b) => b.score - a.score).slice(0, 10);
    if (!ranked.length) return reply.code(409).send({ error: 'NO_SAFE_COMMON_OPTIONS' });
    await prisma.$transaction(async (tx) => {
      await tx.decisionCandidate.deleteMany({ where: { groupId: group.id } });
      await tx.decisionCandidate.createMany({ data: ranked.map(({ meal, score }) => ({ groupId: group.id, restaurantId: meal.restaurantId, mealId: meal.id, compatibilityScore: score, explanation: 'Grup tercihleri, bütçe ve kısıtlar dikkate alınarak eşleştirildi.' })) });
      await tx.decisionGroup.update({ where: { id: group.id }, data: { status: DecisionGroupStatus.VOTING } });
    });
    return { candidates: ranked.map(({ meal, score }) => ({ restaurantId: meal.restaurantId, restaurantName: meal.restaurant.name, mealId: meal.id, mealName: meal.name, price: Number(meal.price), currency: meal.currency, compatibilityScore: score })) };
  });

  app.post<{ Params: { id: string } }>('/v1/groups/:id/votes', async (request, reply) => {
    let userId: string;
    try { userId = userIdFromRequest(request); } catch { return reply.code(401).send({ error: 'AUTH_REQUIRED' }); }
    const parsed = voteSchema.safeParse(request.body);
    if (!parsed.success) return reply.code(400).send({ error: 'INVALID_INPUT' });
    const member = await memberFor(request.params.id, userId);
    if (!member) return reply.code(404).send({ error: 'GROUP_NOT_FOUND' });
    const group = await prisma.decisionGroup.findUnique({ where: { id: request.params.id } });
    if (!group || group.status !== DecisionGroupStatus.VOTING || group.expiresAt <= new Date()) return reply.code(409).send({ error: 'VOTING_NOT_OPEN' });
    const candidate = await prisma.decisionCandidate.findFirst({ where: { id: parsed.data.candidateId, groupId: group.id }, select: { id: true } });
    if (!candidate) return reply.code(404).send({ error: 'CANDIDATE_NOT_FOUND' });
    const vote = await prisma.decisionVote.upsert({ where: { memberId: member.id }, create: { groupId: group.id, memberId: member.id, candidateId: candidate.id }, update: { candidateId: candidate.id } });
    return { vote };
  });

  app.post<{ Params: { id: string } }>('/v1/groups/:id/close', async (request, reply) => {
    let userId: string;
    try { userId = userIdFromRequest(request); } catch { return reply.code(401).send({ error: 'AUTH_REQUIRED' }); }
    const group = await prisma.decisionGroup.findUnique({ where: { id: request.params.id }, include: { candidates: { include: { votes: true } } } });
    if (!group) return reply.code(404).send({ error: 'GROUP_NOT_FOUND' });
    if (group.ownerUserId !== userId) return reply.code(403).send({ error: 'FORBIDDEN' });
    if (group.status !== DecisionGroupStatus.VOTING) return reply.code(409).send({ error: 'VOTING_NOT_OPEN' });
    const winner = [...group.candidates].sort((a, b) => b.votes.length - a.votes.length || Number(b.compatibilityScore) - Number(a.compatibilityScore))[0];
    const updated = await prisma.decisionGroup.update({ where: { id: group.id }, data: { status: DecisionGroupStatus.COMPLETED, winnerCandidateId: winner?.id ?? null } });
    return { group: updated, winnerCandidateId: winner?.id ?? null, voteCounts: group.candidates.map((candidate) => ({ candidateId: candidate.id, votes: candidate.votes.length })) };
  });
};
