# Boilerplate Frontend

A secure Next.js frontend application for communicating with a Python backend.

## Features

- **Next.js 16** with App Router
- **TypeScript** for type safety
- **Tailwind CSS** for styling
- **Secure API Client** with error handling and timeouts
- **Security Headers** configured
- **CORS Support** for backend communication

## Getting Started

### Prerequisites

- Node.js 18+
- npm or yarn

### Installation

```bash
npm install
```

### Environment Variables

Copy `.env.example` to `.env.local` and update the values:

```bash
cp .env.example .env.local
```

Key environment variables:
- `NEXT_PUBLIC_API_URL`: Your Python backend URL (default: http://localhost:8000)
- `NEXT_PUBLIC_API_TIMEOUT`: API request timeout in milliseconds (default: 30000)
- `NEXT_PUBLIC_ENABLE_HTTPS`: Enable HTTPS for production (default: false)

### Development

```bash
npm run dev
```

Open [http://localhost:3000](http://localhost:3000) in your browser.

### Build for Production

```bash
npm run build
npm start
```

## Project Structure

```
src/
├── app/              # Next.js App Router pages
├── components/       # React components
├── hooks/           # Custom React hooks
│   └── useApi.ts    # API hook for making requests
├── lib/             # Utility libraries
│   └── api/         # API client and types
│       ├── client.ts   # Secure API client
│       ├── types.ts    # API type definitions
│       └── index.ts    # Exports
└── middleware.ts    # Next.js middleware for security
```

## Security Features

### API Client

The API client (`src/lib/api/client.ts`) provides:

- **Timeout Protection**: Configurable request timeouts
- **Error Handling**: Structured error responses
- **Credentials**: Automatic cookie inclusion for session management
- **Content Type Handling**: JSON and text responses
- **CSRF Protection Ready**: Includes credentials for cookie-based auth

### Security Headers

The application sets the following security headers:

- `X-DNS-Prefetch-Control`: Controls DNS prefetching
- `Strict-Transport-Security`: Enforces HTTPS
- `X-Frame-Options`: Prevents clickjacking
- `X-Content-Type-Options`: Prevents MIME sniffing
- `X-XSS-Protection`: Enables XSS filtering
- `Referrer-Policy`: Controls referrer information
- `Permissions-Policy`: Restricts browser features

### CORS Configuration

CORS is configured in `src/middleware.ts` to allow requests from the Python backend. Update the `allowedOrigins` array to match your backend URL.

## Usage Examples

### Making API Calls

```typescript
import { apiClient } from '@/lib/api';

// GET request
const data = await apiClient.get('/endpoint');

// POST request
const result = await apiClient.post('/endpoint', { key: 'value' });

// PUT request
await apiClient.put('/endpoint/123', { key: 'updated' });

// DELETE request
await apiClient.delete('/endpoint/123');
```

### Using the API Hook

```typescript
import { useApi } from '@/hooks/useApi';
import { apiClient } from '@/lib/api';

function MyComponent() {
  const { data, loading, error, execute } = useApi(
    () => apiClient.get('/data')
  );

  useEffect(() => {
    execute();
  }, []);

  if (loading) return <div>Loading...</div>;
  if (error) return <div>Error: {error}</div>;

  return <div>{JSON.stringify(data)}</div>;
}
```

## Python Backend Integration

Ensure your Python backend is configured to:

1. **Accept CORS requests** from your Next.js frontend
2. **Set appropriate CORS headers**:
   - `Access-Control-Allow-Origin`: Your frontend URL
   - `Access-Control-Allow-Credentials`: true
   - `Access-Control-Allow-Methods`: GET, POST, PUT, DELETE, OPTIONS
   - `Access-Control-Allow-Headers`: Content-Type, Authorization

Example using FastAPI:

```python
from fastapi import FastAPI
from fastapi.middleware.cors import CORSMiddleware

app = FastAPI()

app.add_middleware(
    CORSMiddleware,
    allow_origins=["http://localhost:3000"],
    allow_credentials=True,
    allow_methods=["*"],
    allow_headers=["*"],
)
```

## Learn More

- [Next.js Documentation](https://nextjs.org/docs) - learn about Next.js features and API
- [Learn Next.js](https://nextjs.org/learn) - an interactive Next.js tutorial
