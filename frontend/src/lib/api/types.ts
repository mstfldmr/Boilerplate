/**
 * API type definitions
 */

// User types
export interface User {
  id: number;
  email: string;
  username: string;
  full_name: string | null;
  is_active: boolean;
  created_at: string;
  updated_at: string;
}

export interface UserCreate {
  email: string;
  username: string;
  password: string;
  full_name?: string;
}

export interface UserUpdate {
  email?: string;
  username?: string;
  password?: string;
  full_name?: string;
}

// Authentication types
export interface LoginCredentials {
  username: string;
  password: string;
}

export interface Token {
  access_token: string;
  refresh_token: string;
  token_type: string;
}

// Knowledge types
export interface Knowledge {
  id: number;
  title: string;
  content: string;
  category: string | null;
  tags: string[];
  author_id: number;
  created_at: string;
  updated_at: string;
}

export interface KnowledgeCreate {
  title: string;
  content: string;
  category?: string;
  tags?: string[];
}

export interface KnowledgeUpdate {
  title?: string;
  content?: string;
  category?: string;
  tags?: string[];
}

// Common response types
export interface ApiResponse<T = unknown> {
  data: T;
  message?: string;
  status: "success" | "error";
}

export interface PaginatedResponse<T> {
  data: T[];
  total: number;
  page: number;
  pageSize: number;
  totalPages: number;
}

export interface ErrorResponse {
  detail: string;
  status?: "error";
}

// API status types
export interface HealthResponse {
  status: "healthy" | "unhealthy";
  service: string;
  version?: string;
}

export interface ApiStatusResponse {
  status: "operational" | "degraded" | "down";
  version: string;
  environment: string;
}
