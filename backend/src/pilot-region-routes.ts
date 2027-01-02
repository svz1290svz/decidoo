import type { FastifyInstance } from 'fastify';
import { PILOT_CITIES, PILOT_REGION_SOURCE } from './pilot-regions.js';

export const registerPilotRegionRoutes = async (app: FastifyInstance): Promise<void> => {
  app.get('/v1/regions/pilot', async () => ({
    scope: 'TR_METROPOLITAN_MUNICIPALITIES',
    countryCode: 'TR',
    cityCount: PILOT_CITIES.length,
    source: PILOT_REGION_SOURCE,
    dataPolicy: 'Geographic coverage does not imply restaurant or menu availability. Only active, reviewed restaurants are returned by discovery.',
    cities: PILOT_CITIES,
  }));
};
