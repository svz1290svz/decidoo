export type GroupFoodPreference = {
  favoriteCuisines: string[];
  preferredMealTypes: string[];
  dislikedIngredients: string[];
  allergens: string[];
  vegetarian: boolean;
  vegan: boolean;
  halalOnly: boolean;
  glutenFree: boolean;
  lactoseFree: boolean;
};

export type GroupMealCandidate = {
  price: number;
  cuisine: string | null;
  mealType: string | null;
  ingredients: string[];
  allergens: string[];
  isVegetarian: boolean;
  isVegan: boolean;
  isHalal: boolean;
  isGlutenFree: boolean;
};

const normalize = (value: string): string => value.trim().toLocaleLowerCase('tr-TR');
const containsDeclaredValue = (declared: string[], actual: string[]): boolean =>
  declared.some((item) => actual.some((value) => value.includes(normalize(item)) || normalize(item).includes(value)));

export const isGroupMealEligible = (
  meal: GroupMealCandidate,
  preferences: GroupFoodPreference[],
  minBudget: number,
  maxBudget: number,
): boolean => {
  if (meal.price < minBudget || meal.price > maxBudget) return false;
  const ingredients = meal.ingredients.map(normalize);
  const allergens = meal.allergens.map(normalize);
  return preferences.every((preference) => {
    const declaredAllergens = preference.allergens.map(normalize);
    const excludedIngredients = preference.dislikedIngredients.map(normalize);
    // Missing ingredient/allergen declarations are not treated as proof of safety.
    if (declaredAllergens.length > 0 && allergens.length === 0) return false;
    if (excludedIngredients.length > 0 && ingredients.length === 0) return false;
    if (containsDeclaredValue(declaredAllergens, allergens)) return false;
    if (containsDeclaredValue(excludedIngredients, ingredients)) return false;
    if (preference.lactoseFree) {
      // Ingredient declarations are required; unknown ingredient data cannot be treated as lactose-free.
      if (ingredients.length === 0) return false;
      const dairyTerms = ['süt', 'sut', 'milk', 'lactose', 'laktoz', 'krema', 'cream',
        'tereyağı', 'tereyagi', 'butter', 'peynir', 'cheese', 'yoğurt', 'yogurt',
        'whey', 'peyniraltı suyu', 'peyniralti suyu'];
      if ([...ingredients, ...allergens].some((value) =>
        dairyTerms.some((term) => value.includes(term)))) return false;
    }
    if (preference.vegan && !meal.isVegan) return false;
    if (preference.vegetarian && !(meal.isVegetarian || meal.isVegan)) return false;
    if (preference.glutenFree && !meal.isGlutenFree) return false;
    if (preference.halalOnly && !meal.isHalal) return false;
    return true;
  });
};

export const scoreGroupMeal = (
  meal: GroupMealCandidate,
  preferences: GroupFoodPreference[],
): number => preferences.reduce((score, preference) => {
  const cuisine = normalize(meal.cuisine ?? '');
  const mealType = normalize(meal.mealType ?? '');
  let memberScore = 0;
  if (preference.favoriteCuisines.some((value) => normalize(value) === cuisine)) memberScore += 3;
  if (preference.preferredMealTypes.some((value) => normalize(value) === mealType)) memberScore += 2;
  return score + memberScore;
}, 0);
