import { z } from 'zod';

const envSchema = z
  .object({
    NODE_ENV: z.enum(['development', 'test', 'production']).default('development'),
    PORT: z.coerce.number().int().positive().default(8080),
    HOST: z.string().default('0.0.0.0'),
    DATABASE_URL: z.string().min(1),
    JWT_ACCESS_SECRET: z.string().min(32),
    JWT_REFRESH_SECRET: z.string().min(32),
    ACCESS_TOKEN_TTL_MINUTES: z.coerce.number().int().positive().default(15),
    REFRESH_TOKEN_TTL_DAYS: z.coerce.number().int().positive().default(30),
    PUSH_TOKEN_ENCRYPTION_KEY: z.string().regex(/^[a-fA-F0-9]{64}$/).optional(),
    PAYMENT_CONFIRMATION_SECRET: z.string().min(32).optional(),
    WEATHER_API_BASE_URL: z.string().url().default('https://api.open-meteo.com/v1/forecast'),
    WEATHER_API_TIMEOUT_MS: z.coerce.number().int().min(250).max(10000).default(2500),
    OVERPASS_API_URL: z.string().url().default('https://overpass.private.coffee/api/interpreter'),
    OVERPASS_API_TIMEOUT_MS: z.coerce.number().int().min(1000).max(20000).default(15000),
  })
  .superRefine((value, context) => {
    if (value.NODE_ENV !== 'production') return;

    if (!value.PUSH_TOKEN_ENCRYPTION_KEY) {
      context.addIssue({
        code: z.ZodIssueCode.custom,
        path: ['PUSH_TOKEN_ENCRYPTION_KEY'],
        message: 'A 32-byte hex encryption key is required in production.',
      });
    }

    if (!value.PAYMENT_CONFIRMATION_SECRET) {
      context.addIssue({
        code: z.ZodIssueCode.custom,
        path: ['PAYMENT_CONFIRMATION_SECRET'],
        message: 'A payment confirmation secret is required in production.',
      });
    }
  });

export const parseEnv = (input: NodeJS.ProcessEnv) => envSchema.parse(input);
export const env = parseEnv(process.env);
