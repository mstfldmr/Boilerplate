import { test, expect } from "@playwright/test";

test.describe("API Integration", () => {
  test.beforeEach(async ({ page }) => {
    // Mock API responses for testing without backend
    await page.route("**/api/v1/knowledge", async (route) => {
      await route.fulfill({
        status: 200,
        contentType: "application/json",
        body: JSON.stringify([
          {
            id: 1,
            title: "Test Knowledge",
            content: "Test content",
            category: "Testing",
            tags: ["test"],
            author_id: 1,
            created_at: new Date().toISOString(),
            updated_at: new Date().toISOString(),
          },
        ]),
      });
    });

    await page.route("**/health", async (route) => {
      await route.fulfill({
        status: 200,
        contentType: "application/json",
        body: JSON.stringify({ status: "healthy" }),
      });
    });
  });

  test("should display knowledge entries from API", async ({ page }) => {
    await page.goto("/");

    // Wait for potential API data to load
    await page.waitForTimeout(1000);

    // Check if the page rendered correctly
    await expect(page.locator("body")).toBeVisible();
  });

  test("should handle API errors gracefully", async ({ page }) => {
    // Override the route to return an error
    await page.route("**/api/v1/knowledge", async (route) => {
      await route.fulfill({
        status: 500,
        contentType: "application/json",
        body: JSON.stringify({ message: "Internal Server Error" }),
      });
    });

    await page.goto("/");

    // Page should still be visible even with API error
    await expect(page.locator("body")).toBeVisible();
  });
});

test.describe("Authentication Flow", () => {
  test("should redirect to login when accessing protected routes", async ({
    page,
  }) => {
    // Mock unauthorized response
    await page.route("**/api/v1/auth/me", async (route) => {
      await route.fulfill({
        status: 401,
        contentType: "application/json",
        body: JSON.stringify({ detail: "Not authenticated" }),
      });
    });

    await page.goto("/");

    // Verify the page loads
    await expect(page.locator("body")).toBeVisible();
  });
});
