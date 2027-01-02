import type { FastifyInstance } from 'fastify';
import { z } from 'zod';
import { env } from './config.js';

const querySchema = z.object({
  latitude: z.coerce.number().min(-90).max(90),
  longitude: z.coerce.number().min(-180).max(180),
  radiusKm: z.coerce.number().min(0.5).max(10).default(3),
  limit: z.coerce.number().int().min(1).max(100).default(50),
});

type OverpassElement = {
  type: string;
  id: number;
  lat?: number;
  lon?: number;
  center?: { lat: number; lon: number };
  tags?: Record<string, string>;
};

type CachedResult = {
  expiresAt: number;
  restaurants: Array<Record<string, unknown>>;
};

const CACHE_TTL_MS = 15 * 60 * 1000;
const MIN_REQUEST_INTERVAL_MS = 5_000;
const cache = new Map<string, CachedResult>();
const lastRequestByClient = new Map<string, number>();
const MAX_CACHE_ENTRIES = 500;
const MAX_CLIENT_ENTRIES = 10_000;

const clean = (value: string | undefined): string | null => {
  const trimmed = value?.trim();
  return trimmed ? trimmed : null;
};

export const registerDiscoveryRoutes = async (app: FastifyInstance): Promise<void> => {
  app.get('/v1/discovery/restaurants', async (request, reply) => {
    const parsed = querySchema.safeParse(request.query);
    if (!parsed.success) {
      return reply.code(400).send({
        error: 'INVALID_QUERY',
        details: parsed.error.flatten(),
      });
    }

    const { latitude, longitude, radiusKm, limit } = parsed.data;
    const cacheKey = [
      latitude.toFixed(3),
      longitude.toFixed(3),
      radiusKm,
      limit,
    ].join(':');
    const cached = cache.get(cacheKey);
    if (cached && cached.expiresAt > Date.now()) {
      return {
        source: 'OpenStreetMap',
        cached: true,
        attribution: '© OpenStreetMap contributors',
        restaurants: cached.restaurants,
      };
    }

    const clientKey = request.ip;
    const now = Date.now();
    const lastRequest = lastRequestByClient.get(clientKey) ?? 0;
    if (now - lastRequest < MIN_REQUEST_INTERVAL_MS) {
      return reply
        .code(429)
        .header('Retry-After', '5')
        .send({ error: 'RATE_LIMITED', retryAfterSeconds: 5 });
    }
    lastRequestByClient.set(clientKey, now);
    if (lastRequestByClient.size > MAX_CLIENT_ENTRIES) {
      const oldestClient = lastRequestByClient.keys().next().value;
      if (oldestClient) lastRequestByClient.delete(oldestClient);
    }

    const radiusMeters = Math.round(radiusKm * 1000);
    const query = `[out:json][timeout:15];
(
  nwr["amenity"~"^(restaurant|cafe|fast_food|food_court)$"](around:${radiusMeters},${latitude},${longitude});
);
out center tags ${limit};`;

    try {
      const response = await fetch(env.OVERPASS_API_URL, {
        method: 'POST',
        headers: {
          'content-type': 'application/x-www-form-urlencoded;charset=UTF-8',
          'user-agent': 'Decidoo/1.0 (restaurant discovery; https://github.com/svz1290svz/decidoo)',
          accept: 'application/json',
        },
        body: new URLSearchParams({ data: query }),
        signal: AbortSignal.timeout(env.OVERPASS_API_TIMEOUT_MS),
      });

      if (!response.ok) {
        request.log.warn({ statusCode: response.status }, 'OpenStreetMap discovery provider unavailable');
        return reply.code(503).send({ error: 'DISCOVERY_PROVIDER_UNAVAILABLE' });
      }

      const payload = (await response.json()) as { elements?: OverpassElement[] };
      const restaurants = (payload.elements ?? [])
        .map((element) => {
          const tags = element.tags ?? {};
          const point = element.center ?? (
            element.lat !== undefined && element.lon !== undefined
              ? { lat: element.lat, lon: element.lon }
              : null
          );
          if (!point || !clean(tags.name)) return null;

          return {
            sourceId: `${element.type}:${element.id}`,
            name: clean(tags.name),
            category: tags.amenity ?? null,
            cuisine: clean(tags.cuisine),
            address: [
              clean(tags['addr:street']),
              clean(tags['addr:housenumber']),
            ].filter(Boolean).join(' ') || null,
            district: clean(tags['addr:suburb']) ?? clean(tags['addr:district']),
            city: clean(tags['addr:city']),
            latitude: point.lat,
            longitude: point.lon,
            phone: clean(tags.phone) ?? clean(tags['contact:phone']),
            website: clean(tags.website) ?? clean(tags['contact:website']),
            openingHours: clean(tags.opening_hours),
            source: 'OpenStreetMap',
            verified: false,
            menuAvailable: false,
          };
        })
        .filter((item): item is NonNullable<typeof item> => item !== null);

      if (cache.size >= MAX_CACHE_ENTRIES) {
        const oldestCacheKey = cache.keys().next().value;
        if (oldestCacheKey) cache.delete(oldestCacheKey);
      }
      cache.set(cacheKey, {
        expiresAt: Date.now() + CACHE_TTL_MS,
        restaurants,
      });

      return {
        source: 'OpenStreetMap',
        cached: false,
        attribution: '© OpenStreetMap contributors',
        restaurants,
        notice: 'Discovery candidates only. Business details and menus require restaurant verification.',
      };
    } catch (error) {
      request.log.warn({ err: error }, 'OpenStreetMap discovery request failed');
      return reply.code(503).send({ error: 'DISCOVERY_PROVIDER_UNAVAILABLE' });
    }
  });
};
