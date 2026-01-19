import { describe, it, expect, vi, beforeEach } from "vitest";
import { renderHook, waitFor, act } from "@testing-library/react";
import { useApi } from "@/hooks/useApi";
import { apiClient } from "@/lib/api/client";

// Mock the API client
vi.mock("@/lib/api/client", () => ({
  apiClient: {
    get: vi.fn(),
    post: vi.fn(),
    put: vi.fn(),
    delete: vi.fn(),
  },
  ApiClientError: class ApiClientError extends Error {
    status: number;
    constructor(message: string, status: number) {
      super(message);
      this.status = status;
    }
  },
}));

describe("useApi hook", () => {
  beforeEach(() => {
    vi.clearAllMocks();
  });

  describe("fetching data", () => {
    it("should fetch data successfully", async () => {
      const mockData = [{ id: 1, title: "Test" }];
      vi.mocked(apiClient.get).mockResolvedValueOnce(mockData);

      const { result } = renderHook(() => useApi("/api/v1/knowledge"));

      // Initially loading
      expect(result.current.loading).toBe(true);
      expect(result.current.data).toBe(null);
      expect(result.current.error).toBe(null);

      await waitFor(() => {
        expect(result.current.loading).toBe(false);
      });

      expect(result.current.data).toEqual(mockData);
      expect(result.current.error).toBe(null);
    });

    it("should handle fetch errors", async () => {
      const mockError = new Error("Network error");
      vi.mocked(apiClient.get).mockRejectedValueOnce(mockError);

      const { result } = renderHook(() => useApi("/api/v1/knowledge"));

      await waitFor(() => {
        expect(result.current.loading).toBe(false);
      });

      expect(result.current.data).toBe(null);
      expect(result.current.error).toBe("Network error");
    });
  });

  describe("refetch functionality", () => {
    it("should refetch data when refetch is called", async () => {
      const mockData1 = [{ id: 1, title: "First" }];
      const mockData2 = [{ id: 1, title: "Updated" }];

      vi.mocked(apiClient.get)
        .mockResolvedValueOnce(mockData1)
        .mockResolvedValueOnce(mockData2);

      const { result } = renderHook(() => useApi("/api/v1/knowledge"));

      await waitFor(() => {
        expect(result.current.loading).toBe(false);
      });

      expect(result.current.data).toEqual(mockData1);

      // Trigger refetch
      await act(async () => {
        await result.current.refetch();
      });

      expect(result.current.data).toEqual(mockData2);
      expect(apiClient.get).toHaveBeenCalledTimes(2);
    });
  });

  describe("skip functionality", () => {
    it("should not fetch when skip is true", async () => {
      const { result } = renderHook(() =>
        useApi("/api/v1/knowledge", { skip: true })
      );

      // Should not be loading when skipped
      expect(result.current.loading).toBe(false);
      expect(result.current.data).toBe(null);
      expect(apiClient.get).not.toHaveBeenCalled();
    });
  });
});
