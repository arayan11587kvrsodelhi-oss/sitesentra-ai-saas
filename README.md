# SiteSentra — Website Security Intelligence

SiteSentra is an evidence-based website security configuration assessment platform for developers, website owners, and security learners.

It performs bounded, unauthenticated HTTP(S) requests to publicly accessible websites and reports the security configuration it actually observes: HTTPS availability, TLS handshake facts, HTTP security headers, and cookie attributes. Findings include supporting evidence, remediation guidance, and explicit explanations of what each check cannot establish.

**SiteSentra is a configuration-observation tool. It is not a penetration-testing platform, does not scan for application vulnerabilities, and a clean report does not prove that a website is secure.**

---

## What it does

| Capability | Implementation |
| --- | --- |
| Email/password registration, login, and logout | `src/app/api/auth/*`, `src/lib/auth/*` |
| URL submission with SSRF and abuse-policy enforcement | `src/lib/scanner/target-guard.ts` |
| HTTPS and TLS observations, HTTP-to-HTTPS upgrade check | `src/lib/scanner/http-client.ts` |
| Evidence-backed findings, remediation, and limitations | `src/lib/scanner/analyze.ts` |
| Per-user scan history and report details | `src/app/dashboard/*` |
| User-scoped database queries and isolation controls | `src/app/api/scans/[id]/route.ts`, `src/app/dashboard/page.tsx` |
| Responsive dark interface | `src/components/*`, `src/app/globals.css` |

### Security checks

The application records 14 checks per scan:

1. HTTPS availability
2. HTTP-to-HTTPS redirect behavior
3. TLS certificate observation
4. TLS protocol version
5. HTTP Strict Transport Security (HSTS)
6. Content Security Policy (CSP), including checks for `unsafe-inline`, `unsafe-eval`, and wildcard sources
7. `X-Content-Type-Options`
8. `Referrer-Policy`
9. Framing protection
10. `Permissions-Policy`
11. Cookie security attributes
12. Server information disclosure
13. Cross-origin isolation headers
14. Scope and limitation notice

Each finding uses one of six statuses:

- `pass`
- `fail`
- `warn`
- `info`
- `not_applicable`
- `inconclusive`

There is no numerical security score. A single score could hide the underlying evidence and imply a level of security assurance that these checks cannot provide.

---

## Technology stack

- **Next.js 16** — App Router
- **TypeScript**
- **Tailwind CSS 4**
- **PostgreSQL** — database
- **Drizzle ORM** — database access and schema management
- **Neon PostgreSQL** — deployed database
- **Node.js built-ins** — cryptography, DNS, networking, and HTTPS requests
- **Node.js built-in test runner** — automated tests

The application does not add a separate runtime dependency for its authentication, password hashing, session-token, or scanner implementations.

---

## Architecture: Neon PostgreSQL + Drizzle

SiteSentra uses a custom server-side authentication and session implementation backed by PostgreSQL. The deployed application connects to Neon PostgreSQL through Drizzle ORM.

### Authentication and session security

- **Password hashing:** Uses scrypt with N=16384, r=8, p=1, a 64-byte derived key, and a per-password salt.
- **Session tokens:** Uses opaque 256-bit random tokens. Only SHA-256 digests of the tokens are stored in the database.
- **Cookie security:** Session cookies use HttpOnly and SameSite=Lax, with Secure enabled in production (`NODE_ENV=production`) and path set to `/`.
- **Identity derivation:** User identity is derived server-side from the authenticated session, rather than trusted from a client-supplied user ID.
- **Database:** Neon PostgreSQL accessed through Drizzle ORM (`src/db/schema.ts`).
- **Authentication implementation:** Custom session and authentication logic in `src/lib/auth/`. The application does not use Supabase Auth or `@supabase/ssr`.

### User data isolation

Application-level data access scopes scan records using the authenticated session's user ID. This prevents a client from choosing another user's identity simply by supplying a different user ID.

The repository also contains `supabase/schema.sql`, which documents SQL Row Level Security (RLS) policies as a database-level isolation reference.

**Important:** The presence of these SQL policies does not automatically mean they are active in the deployed Neon database. Their compatibility with the database role, connection configuration, and session identity mechanism must be verified before relying on them as an additional security boundary.

The application uses Neon PostgreSQL and Drizzle ORM directly. The `supabase/` directory does not mean the deployed application uses Supabase services.

### Environment configuration

`.env.example` documents the project's environment variables.

`DATABASE_URL` is a privileged server-side database connection string. It must remain secret and must never be exposed through a `NEXT_PUBLIC_*` variable.

Other environment variables configure server-side behavior such as session lifetime, rate limits, scanner concurrency, and request timeouts. They should not be exposed to the browser unless explicitly designed as public configuration.

---

## Running locally

### Requirements

- Node.js compatible with the project's `package.json`
- npm
- A reachable PostgreSQL database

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

On Windows PowerShell:

```powershell
Copy-Item .env.example .env.local
```

Edit `.env.local` and configure the required values, including `DATABASE_URL`.

Never commit real credentials or `.env.local` to the repository.

### 4. Prepare the database schema

```bash
npx drizzle-kit push
```

Review database changes before applying them to any shared or production database.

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

### TypeScript

```bash
npm exec tsc -- --noEmit
```

### Lint

```bash
npm run lint
```

### Production build

```bash
npm run build
```

### Unit tests

The project uses Node.js's built-in test runner.

```bash
node --test tests/target-guard.test.ts tests/analyze.test.ts tests/password.test.ts tests/origin-policy.test.ts tests/attempt-limit.test.ts tests/tenant-isolation.test.ts
```

### Database isolation test

A reachable and correctly configured PostgreSQL database is required.

Review the SQL and confirm that its policies and database-role assumptions match the environment before running it.

```powershell
psql "$env:DATABASE_URL" -v ON_ERROR_STOP=1 -f tests/rls-isolation.sql
```

### End-to-end smoke test

Start the application in one terminal:

```bash
npm run start
```

Then run the smoke test in another terminal:

```bash
node scripts/smoke.mjs
```

To test a preview deployment:

```powershell
$env:BASE_URL = "https://your-preview-url"
node scripts/smoke.mjs
```

A passing smoke test verifies only the application flows covered by that test. It does not prove that the application is secure.

---

## Environment variables

See `.env.example` for the complete annotated configuration.

The following table summarizes important variables and their purposes.

| Variable | Purpose |
| --- | --- |
| `DATABASE_URL` | PostgreSQL connection string; privileged server-side secret |
| `SESSION_TTL_SECONDS` | Session lifetime (default: 7 days) |
| `AUTH_RATE_LIMIT_WINDOW_MINUTES` | Authentication rate-limit window (default: 15 minutes) |
| `AUTH_LOGIN_MAX_PER_WINDOW` | Maximum login attempts per window (default: 10) |
| `AUTH_SIGNUP_MAX_PER_WINDOW` | Maximum signup attempts per window (default: 20) |
| `SCAN_RATE_LIMIT_MAX_PER_WINDOW` | Maximum scans per user per window (default: 12) |
| `SCAN_RATE_LIMIT_WINDOW_MINUTES` | Scan rate-limit window (default: 60 minutes) |
| `SCANNER_MAX_CONCURRENT_REQUESTS` | Global outbound request concurrency limit (default: 3) |
| `SCANNER_CONNECT_TIMEOUT_MS` | Connection timeout |
| `SCANNER_TOTAL_TIMEOUT_MS` | Total HTTP request timeout |
| `SCANNER_SCAN_BUDGET_MS` | Overall scan time budget |
| `SCANNER_MAX_RESPONSE_BYTES` | Maximum response-body size before the socket is destroyed |

The repository ignores `.env`, `.env.local`, and environment files other than `.env.example`. Check `.gitignore` for the exact rules.

---

## Deployment: Vercel

SiteSentra can be deployed as a Next.js application using Vercel.

1. Push the repository to GitHub.
2. Import the repository into Vercel.
3. Confirm that Vercel detects the Next.js framework.
4. Configure `DATABASE_URL` in the appropriate deployment environments.
5. Keep development, preview, and production databases separate.
6. Never expose database credentials or other privileged secrets through `NEXT_PUBLIC_*` variables.
7. After deployment, run the smoke test against the deployed application and review its results.

Development, preview, and production environments should use appropriately separated database configurations. A preview deployment writing to production data can cause unintended changes to production records.

A successful deployment confirms that the application can start. A passing smoke test verifies only the flows covered by that test. Neither establishes that the application is secure.

---

## Project structure

```text
src/
  app/
    # Landing page, login, signup, dashboard,
    # report, methodology, and API routes
  components/
    # Server and client UI components
  db/
    # Drizzle database client and schema
  lib/
    auth/
      # Password hashing, sessions, CSRF and origin checks
    scanner/
      target-guard.ts
        # URL policy, IP classification, DNS validation,
        # connection pinning and redirect checks
      http-client.ts
        # Outbound HTTP client, timeouts, response limits,
        # and concurrency controls
      analyze.ts
        # Finding analysis from scanner observations
      run-scan.ts
        # Scan orchestration, quota, redaction and persistence
    http.ts
      # Route-handler helpers
    rate-limit.ts
      # Rate limits and concurrency controls

scripts/
  smoke.mjs
    # End-to-end smoke test against a running application

supabase/
  schema.sql
    # SQL schema and RLS policy reference

tests/
  # Unit tests and database isolation test

docs/
  SECURITY.md
    # Threat model, security controls and known limitations

README.md
LICENSE
STAGE_LOG.md
```

---

## Security design and limitations

SiteSentra includes safeguards intended to reduce the risk of abuse through its scanning functionality.

These include:

- URL validation before scanning.
- DNS and destination-address checks intended to block private and restricted network destinations.
- Connection pinning to reduce DNS rebinding risks.
- Redirect revalidation rather than blindly following redirects.
- Connection and total request timeouts.
- Response-size limits.
- Scan rate limits and concurrency controls.
- User-scoped scan history and report access.
- Evidence redaction and controlled report persistence.

These controls reduce specific risks but should not be interpreted as proof that the application is free from vulnerabilities.

### What SiteSentra does not do

- It does not perform penetration testing.
- It does not scan for all known software vulnerabilities.
- It does not inspect private or authenticated application areas.
- It does not review application source code or business logic.
- It does not guarantee that a website is secure.
- It does not replace a professional security assessment.

Results describe the observations available to the scanner at the time of the assessment. Network conditions, redirects, server behavior, and configuration changes can affect results.

---

## Acceptable use

Only scan websites that you own or have explicit permission to assess.

SiteSentra performs limited, unauthenticated configuration observations. Its availability does not grant permission to test third-party systems.

Do not use SiteSentra to disrupt services, bypass access controls, or conduct unauthorized testing.

---

## Contributing

Contributions, bug reports, and suggestions are welcome.

When submitting an issue or pull request:

1. Clearly explain the problem or proposed improvement.
2. Include reproducible steps when reporting a bug.
3. Keep security-sensitive changes narrowly scoped.
4. Add or update tests where appropriate.
5. Never include credentials, private target information, or personal data in issues or test fixtures.
6. Run the relevant tests, lint checks, TypeScript checks, and production build before submitting.

---

## License

This project is licensed under the MIT License. See [LICENSE](./LICENSE) for the full license text.

---

## Project links

- **Live application:** https://sitesentra-ai-saas-lime.vercel.app/
- **GitHub repository:** https://github.com/arayan11587kvrsodelhi-oss/sitesentra-ai-saas
