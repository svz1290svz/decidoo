import type { FastifyInstance } from 'fastify';
import { GLOBAL_PILOT_CITIES } from './global-pilot.js';
export const registerGlobalPilotRoutes=async(app:FastifyInstance):Promise<void>=>{
 app.get('/v1/regions/global-pilot',async()=>({scope:'INTERNATIONAL_RESEARCH_PILOT',cityCount:GLOBAL_PILOT_CITIES.length,dataPolicy:'Pilot selection does not imply restaurant or menu availability. Only active, reviewed restaurants may appear in discovery.',cities:GLOBAL_PILOT_CITIES}));
};
