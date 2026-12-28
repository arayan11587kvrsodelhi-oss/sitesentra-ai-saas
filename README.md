# SiteSentra — Website Security Intelligence

SiteSentra performs **bounded, unauthenticated HTTP(S) requests** to publicly accessible websites and reports the security configuration it actually observes: HTTPS availability, TLS handshake facts, HTTP security headers, and cookie attributes.

Each finding includes raw evidence, remediation guidance, and an explicit explanation of what the check cannot establish.

SiteSentra is a configuration-observation tool. **It is not a penetration-testing platform or a comprehensive vulnerability scanner.** A clean report does not prove that a website is secure.

---

## What It Does

| Capability | Implementation |
| --- | --- |
| Email/password registration, login and logout | `src/app/api/auth/*`, `src/lib/auth/*` |
| URL submission and SSRF/abuse policy enforcement | `src/lib/scanner/target-guard.ts` |
| HTTPS and TLS observation, HTTP-to-HTTPS upgrade checks | `src/lib/scanner/http-client.ts` |
| Evidence-backed findings, remediation and limitations | `src/lib/scanner/analyze.ts` |
| Scan orchestration, quota enforcement and persistence | `src/lib/scanner/run-scan.ts` |
| Per-user scan history and report details | `src/app/dashboard/*` |
| User-data isolation through authenticated query scoping | `src/app/api/scans/[id]/route.ts`, `src/app/dashboard/page.tsx` |
| Responsive dark user interface | `src/components/*`, `src/app/globals.css` |

### Security checks

Each scan records 14 checks:

1. HTTPS availability
2. HTTP-to-HTTPS redirect behavior
3. TLS certificate information
4. TLS protocol version
5. HTTP Strict Transport Security (HSTS)
6. Content Security Policy (CSP), including checks for `unsafe-inline`, `unsafe-eval` and wildcard sources
7. `X-Content-Type-Options`
8. `Referrer-Policy`
9. Framing protection
10. `Permissions-Policy`
11. Cookie security attributes
12. Server information disclosure
13. Cross-origin isolation headers
14. Scope and limitation notice

The checks describe observable configuration. They do not establish whether an application is free of exploitable vulnerabilities.

### Finding statuses

Every finding uses one of six statuses:

| Status | Meaning |
| --- | --- |
| `pass` | The observed configuration meets the check's criteria. |
| `fail` | The observed configuration does not meet the check's criteria. |
| `warn` | The configuration may need attention or further review. |
| `info` | Informational observation. |
| `not_applicable` | The check does not apply to the observed target. |
| `inconclusive` | Available evidence is insufficient to reach a reliable conclusion. |

There is no numerical security score. A single score could imply a level of assurance that these limited observations cannot provide.

---

## Technology Stack

- **Next.js 16** — App Router
- **TypeScript**
- **Tailwind CSS 4**
- **PostgreSQL** — database
- **Drizzle ORM** — database access and schema management
- **Neon PostgreSQL** — hosted database
- **Node.js built-in modules** — cryptography, networking and DNS operations
- **Node.js built-in test runner** — automated tests

### Runtime dependencies

Authentication, password hashing, session token generation and scanner networking use Node.js built-in modules, including:

- `node:crypto`
- `node:https`
- `node:dns`
- `node:net`

The project avoids adding a separate runtime dependency for these core operations.

---

## Architecture and Authentication

### Database

The application uses Neon PostgreSQL with Drizzle ORM.

The database schema and Drizzle configuration are maintained in:

- `src/db/schema.ts`
- `src/db/`

The application connects to PostgreSQL through a server-side database connection.

### Password hashing

Passwords are hashed using Node.js `scrypt` with the following configuration:

- N: `16384`
- r: `8`
- p: `1`
- Derived key length: 64 bytes
- Per-password random salt

Passwords are not stored as plaintext.

### Session management

The application uses a custom server-side session implementation.

- Session tokens are generated using cryptographically secure random bytes.
- Tokens are opaque 256-bit random values.
- Only SHA-256 digests of session tokens are stored in the database.
- Session identity is resolved on the server.
- Client-supplied user IDs are not trusted as authentication identity.

### Cookie configuration

The session cookie uses:

- `HttpOnly`
- `SameSite=Lax`
- `Secure` in production
- `Path=/`

The Secure attribute is enabled when `NODE_ENV=production`.

### User-data isolation

User-owned scan records are scoped using the authenticated session's user ID in application queries.

Relevant implementation locations include:

- `src/app/api/scans/[id]/route.ts`
- `src/app/dashboard/page.tsx`

The repository also contains `supabase/schema.sql` as a separate SQL reference. Its presence does not mean that the running Neon application automatically enforces Supabase-style Row Level Security.

The actual database security boundary depends on the deployed database configuration, database roles, permissions and query implementation. Do not assume that the SQL reference is active in the Neon deployment.

---

## Scanner Architecture

The scanner is separated into modules to keep URL validation, outbound networking, finding analysis and persistence distinct.

| Module | Responsibility |
| --- | --- |
| `target-guard.ts` | URL validation, target policy and network destination restrictions |
| `http-client.ts` | Outbound HTTP(S) requests, timeouts and response limits |
| `analyze.ts` | Converts observed response data into security findings |
| `run-scan.ts` | Coordinates scanning, quota checks, redaction and persistence |

### Scanner safeguards

The scanner is designed with safeguards against misuse and unsafe outbound requests, including:

- URL validation before a scan.
- Restrictions on private and otherwise disallowed network destinations.
- DNS resolution and destination validation.
- Connection handling intended to prevent DNS-rebinding bypasses.
- Redirect revalidation rather than blindly trusting redirect destinations.
- Request timeouts and an overall scan budget.
- Response-size limits.
- Rate limits and concurrency controls.

These controls reduce scanner abuse and SSRF risk, but they should not be interpreted as proof that every possible network attack or bypass has been eliminated.

### Scope limitations

SiteSentra observes publicly accessible HTTP(S) configuration.

It does not:

- Authenticate to the target website.
- Test authenticated application functionality.
- Exploit vulnerabilities.
- Perform comprehensive port scanning.
- Audit application source code.
- Verify business logic or authorization behavior.
- Guarantee that a website is secure.

A finding describes the evidence available to the scanner at the time of the assessment.

---

## Running Locally

### Requirements

Install the following before starting:

- Node.js
- npm
- PostgreSQL database or a Neon PostgreSQL connection
- Git

### 1. Clone the repository

```bash
git clone https://github.com/arayan11587kvrsodelhi-oss/sitesentra-ai-saas.git
cd sitesentra-ai-saas
```

### 2. Install dependencies

```bash
npm install
```

### 3. Configure environment variables

For PowerShell:

```powershell
Copy-Item .env.example .env.local
```

Open `.env.local` and configure the required values.

At minimum, provide a valid PostgreSQL connection string for `DATABASE_URL`.

Never commit real credentials or secret environment files.

### 4. Prepare the database

Apply the Drizzle schema using:

```bash
npx drizzle-kit push
```

Use a development database when experimenting with schema changes. Do not run schema changes against production without reviewing their impact and having an appropriate backup and recovery plan.

### 5. Start the development server

```bash
npm run dev
```

Open:

```text
http://localhost:3000
```

---

## Verification

The following commands can be used to check the application.

### TypeScript

```bash
npm exec tsc -- --noEmit
```

### ESLint

```bash
npm run lint
```

### Production build

```bash
npm run build
```

### Unit tests

The project uses Node.js's built-in test runner.

```powershell
node --test tests/target-guard.test.ts tests/analyze.test.ts tests/password.test.ts tests/origin-policy.test.ts tests/attempt-limit.test.ts tests/tenant-isolation.test.ts
```

### Database isolation test

The SQL isolation test requires a reachable database and the database configuration expected by the test.

```powershell
psql "$env:DATABASE_URL" -v ON_ERROR_STOP=1 -f tests/rls-isolation.sql
```

This test should not be treated as evidence of production RLS enforcement unless the deployed database role and policy configuration are also verified.

### Smoke test

Start the application first, then run:

```bash
npm run start
```

In another terminal:

```bash
node scripts/smoke.mjs
```

To test a different deployment:

```powershell
$env:BASE_URL="https://your-deployment-url"
node scripts/smoke.mjs
```

A passing smoke test verifies only the application flows covered by that test. It does not prove that the application is secure.

---

## Environment Variables

See `.env.example` for the complete annotated configuration.

The following variables are used to configure database access, authentication limits and scanner behavior.

| Variable | Purpose | Sensitive? |
| --- | --- | --- |
| `DATABASE_URL` | PostgreSQL connection string | Yes |
| `SESSION_TTL_SECONDS` | Session lifetime | No |
| `AUTH_RATE_LIMIT_WINDOW_MINUTES` | Authentication rate-limit window | No |
| `AUTH_LOGIN_MAX_PER_WINDOW` | Maximum login attempts per configured window | No |
| `AUTH_SIGNUP_MAX_PER_WINDOW` | Maximum signup attempts per configured window | No |
| `SCAN_RATE_LIMIT_MAX_PER_WINDOW` | Maximum scans per user per configured window | No |
| `SCAN_RATE_LIMIT_WINDOW_MINUTES` | Scan rate-limit window | No |
| `SCANNER_MAX_CONCURRENT_REQUESTS` | Maximum concurrent outbound requests | No |
| `SCANNER_CONNECT_TIMEOUT_MS` | Connection timeout | No |
| `SCANNER_TOTAL_TIMEOUT_MS` | Total request timeout | No |
| `SCANNER_SCAN_BUDGET_MS` | Overall scan time budget | No |
| `SCANNER_MAX_RESPONSE_BYTES` | Maximum response body size | No |

Default values and validation behavior should be checked in `.env.example` and the corresponding source modules.

Treat all credentials, connection strings, tokens and other secrets as sensitive. Keep server-side configuration out of client bundles and never expose secrets through `NEXT_PUBLIC_*` variables.

The repository ignores `.env`, `.env.local` and environment-specific files other than `.env.example`.

---

## Deployment — Vercel

SiteSentra can be deployed using Vercel with the GitHub repository.

### Deployment steps

1. Push the project to GitHub.
2. Import the repository into Vercel.
3. Use the Next.js framework configuration.
4. Configure the required environment variables.
5. Set `DATABASE_URL` to the appropriate database.
6. Deploy the application.
7. Verify the deployed application and its database connectivity.

### Database environment separation

Use separate databases for development, preview and production wherever possible.

Preview deployments should not write to production data.

Configure database credentials separately for each deployment environment.

Never expose database credentials, service-role credentials or other secrets through `NEXT_PUBLIC_*` variables.

### Post-deployment verification

Run the smoke test against the intended deployment:

```powershell
$env:BASE_URL="https://your-production-url"
node scripts/smoke.mjs
```

A successful deployment does not establish that the application is secure. A passing smoke test verifies only the flows covered by the test.

---

## Project Structure

```text
src/
├── app/
│   ├── api/
│   │   ├── auth/
│   │   └── scans/
│   ├── dashboard/
│   ├── login/
│   ├── signup/
│   └── ...
├── components/
├── db/
│   ├── schema.ts
│   └── ...
└── lib/
    ├── auth/
    ├── scanner/
    │   ├── target-guard.ts
    │   ├── http-client.ts
    │   ├── analyze.ts
    │   └── run-scan.ts
    ├── http.ts
    └── rate-limit.ts

scripts/
└── smoke.mjs

supabase/
└── schema.sql

tests/
docs/
└── SECURITY.md

STAGE_LOG.md
.env.example
```

The structure above highlights the main application modules. Refer to the repository for the complete and current file tree.

---

## Security and Responsible Use

Only scan websites you own or have explicit permission to assess.

SiteSentra is intended for configuration awareness, development learning and defensive security review.

Its results are limited to the information observable through its unauthenticated HTTP(S) requests. They should be considered one input into a broader security assessment, not a replacement for penetration testing, code review, infrastructure review or professional security testing.

For security-related concerns or responsible disclosure, please refer to the project's security documentation:

[`docs/SECURITY.md`](./docs/SECURITY.md)

---

## Contributing

Contributions, bug reports and suggestions are welcome.

When submitting a change:

1. Explain the problem or improvement.
2. Keep changes focused and reviewable.
3. Avoid introducing unsupported security claims.
4. Include or update tests where appropriate.
5. Document meaningful changes to scanner behavior and limitations.

Please avoid submitting changes that imply a security guarantee unsupported by the implementation.

---

## License

See [`LICENSE`](./LICENSE) for licensing information.

---

## Project Links

- **Live application:** https://sitesentra-ai-saas-lime.vercel.app/
- **GitHub repository:** https://github.com/arayan11587kvrsodelhi-oss/sitesentra-ai-saas
- **Security documentation:** [docs/SECURITY.md](./docs/SECURITY.md)

---

**SiteSentra — Observe the configuration. Understand the evidence. Know the limitations.**
