export const isWithinDistanceLimit = (
  distanceKm: number | null,
  maxDistanceKm: number | undefined,
): boolean => {
  if (maxDistanceKm === undefined) return true;
  return distanceKm !== null && Number.isFinite(distanceKm) && distanceKm <= maxDistanceKm;
};
