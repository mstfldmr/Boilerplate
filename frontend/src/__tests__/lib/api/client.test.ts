import { describe, it, expect, vi, beforeEach, afterEach } from "vitest";
import { apiClient, ApiClientError } from "@/lib/api/client";

describe("apiClient", () => {
  const mockFetch = vi.fn();
  const originalFetch = global.fetch;

  beforeEach(() => {
    global.fetch = mockFetch;
    mockFetch.mockReset();
  });

  afterEach(() => {
    global.fetch = originalFetch;
  });

  describe("get", () => {
    it("should make a GET request and return JSON response", async () => {
      const mockData = { id: 1, name: "Test" };
      mockFetch.mockResolvedValueOnce({
        ok: true,
        headers: new Headers({ "content-type": "application/json" }),
        json: () => Promise.resolve(mockData),
      });

      const result = await apiClient.get("/test");

      expect(mockFetch).toHaveBeenCalledWith(
        expect.stringContaining("/test"),
        expect.objectContaining({
          method: "GET",
          headers: expect.objectContaining({
            "Content-Type": "application/json",
          }),
        })
      );
      expect(result).toEqual(mockData);
    });

    it("should throw ApiClientError on HTTP error", async () => {
      mockFetch.mockResolvedValueOnce({
        ok: false,
        status: 404,
        json: () => Promise.resolve({ message: "Not found" }),
      });

      await expect(apiClient.get("/notfound")).rejects.toThrow(ApiClientError);
      await expect(apiClient.get("/notfound")).rejects.toMatchObject({
        status: 404,
      });
    });
  });

  describe("post", () => {
    it("should make a POST request with JSON body", async () => {
      const mockData = { id: 1, title: "New Item" };
      const postData = { title: "New Item" };

      mockFetch.mockResolvedValueOnce({
        ok: true,
        headers: new Headers({ "content-type": "application/json" }),
        json: () => Promise.resolve(mockData),
      });

      const result = await apiClient.post("/items", postData);

      expect(mockFetch).toHaveBeenCalledWith(
        expect.stringContaining("/items"),
        expect.objectContaining({
          method: "POST",
          body: JSON.stringify(postData),
        })
      );
      expect(result).toEqual(mockData);
    });
  });

  describe("put", () => {
    it("should make a PUT request with JSON body", async () => {
      const mockData = { id: 1, title: "Updated" };
      const updateData = { title: "Updated" };

      mockFetch.mockResolvedValueOnce({
        ok: true,
        headers: new Headers({ "content-type": "application/json" }),
        json: () => Promise.resolve(mockData),
      });

      const result = await apiClient.put("/items/1", updateData);

      expect(mockFetch).toHaveBeenCalledWith(
        expect.stringContaining("/items/1"),
        expect.objectContaining({
          method: "PUT",
          body: JSON.stringify(updateData),
        })
      );
      expect(result).toEqual(mockData);
    });
  });

  describe("delete", () => {
    it("should make a DELETE request", async () => {
      mockFetch.mockResolvedValueOnce({
        ok: true,
        headers: new Headers({ "content-type": "text/plain" }),
        text: () => Promise.resolve(""),
      });

      await apiClient.delete("/items/1");

      expect(mockFetch).toHaveBeenCalledWith(
        expect.stringContaining("/items/1"),
        expect.objectContaining({
          method: "DELETE",
        })
      );
    });
  });

  describe("timeout handling", () => {
    it("should throw ApiClientError with status 408 on timeout", async () => {
      mockFetch.mockImplementationOnce(
        () =>
          new Promise((_, reject) => {
            const error = new Error("Aborted");
            error.name = "AbortError";
            reject(error);
          })
      );

      await expect(
        apiClient.get("/slow", { timeout: 100 })
      ).rejects.toMatchObject({
        status: 408,
        message: "Request timeout",
      });
    });
  });
});

describe("ApiClientError", () => {
  it("should create error with status and data", () => {
    const error = new ApiClientError("Test error", 400, { detail: "Bad request" });

    expect(error.message).toBe("Test error");
    expect(error.status).toBe(400);
    expect(error.data).toEqual({ detail: "Bad request" });
    expect(error.name).toBe("ApiClientError");
  });
});
