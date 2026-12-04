import { test, expect } from '@playwright/test';

// Caso trivial del harness: la build web carga y el título de la app es "Pokédex".
// Flutter web pone document.title desde MaterialApp.title (appTitle en el ARB).
test('Pokédex', async ({ page }) => {
  await page.goto('/');
  await expect(page).toHaveTitle('Pokédex');
});
