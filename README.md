# SiteSentra — Website Security Intelligence

**Understand what your website exposes. See the evidence. Know what needs attention.**

SiteSentra is a website security configuration assessment tool that examines publicly observable HTTP(S) security settings and presents evidence-backed findings with remediation guidance.

It performs bounded, unauthenticated HTTP(S) requests to inspect:

- HTTPS availability and redirect behavior
- TLS certificate and protocol information
- HTTP security headers
- Cookie security attributes
- Other observable security configuration details

Every finding includes supporting evidence, an explanation of its significance, and guidance on what can and cannot be concluded.

> **Important:** SiteSentra is a configuration-observation tool, not a penetration-testing platform or a comprehensive vulnerability scanner. A clean report does not prove that a website is secure.

---

## Overview

SiteSentra is designed around a simple principle:

**Security findings should explain what was observed, why it matters, and what the evidence cannot establish.**

Rather than reducing a website's security posture to a single numerical score, SiteSentra presents individual observations with clear statuses and context.

### What SiteSentra provides

| Feature | Description |
| --- | --- |
| Website security assessment | Examines publicly observable HTTP(S) configuration |
| HTTPS and TLS inspection | Reports HTTPS availability, TLS protocol and certificate observations |
| Security header analysis | Evaluates important HTTP security headers |
| Cookie inspection | Examines observable cookie security attributes |
| Evidence-backed findings | Provides raw observations and contextual explanations |
| Remediation guidance | Suggests improvements for identified configuration weaknesses |
| Scan history | Allows authenticated users to review previous assessments |
| Individual reports | Provides details for previously stored scan results |
| Methodology and limitations | Explains assessment scope and what checks cannot prove |

### Security checks

Each scan records 14 checks covering:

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
14. Assessment scope and limitation notice

The checks describe observable configuration, not the complete security of the target application.

### Finding statuses

Every finding is assigned one of six statuses:

| Status | Meaning |
| --- | --- |
| `pass` | The observed configuration meets the check's criteria |
| `fail` | The observed configuration does not meet the check's criteria |
| `warn` | The observation may require attention or further review |
| `info` | An informational observation |
| `not_applicable` | The check does not apply to the observed target |
| `inconclusive` | Available evidence is insufficient for a reliable conclusion |

**No numerical security score is generated.**

A single score could imply a level of assurance that a limited, unauthenticated configuration assessment cannot provide.

---

## Technology Stack

| Layer | Technology |
| --- | --- |
| Framework | Next.js 16 App Router |
| Language | TypeScript |
| Styling | Tailwind CSS 4 |
| Database | PostgreSQL |
| Database ORM | Drizzle ORM |
| Hosted database | Neon PostgreSQL |
| Authentication | Custom server-side session implementation |
| Password hashing | Node.js `scrypt` |
| Networking | Node.js built-in HTTP, HTTPS, DNS and networking modules |
| Testing | Node.js built-in test runner |
| Deployment | Vercel |

### Runtime dependencies

Core authentication, cryptographic operations and scanner networking use Node.js built-in modules, including:

- `node:crypto`
- `node:https`
- `node:dns`
- `node:net`

The project does not add a separate runtime dependency for these core operations.

---

## Architecture

### Application architecture

SiteSentra separates authentication, database access, scanner networking, finding analysis and persistence into dedicated modules.

```text
                         SiteSentra
                              |
                 +------------+------------+
                 |                         |
             Web Interface             API Routes
                 |                         |
                 +------------+------------+
                              |
                 +------------+------------+
                 |                         |
             Authentication             Scanner
                 |                         |
          Session Validation        Target Validation
                 |                         |
                 |                    HTTP / HTTPS
                 |                         |
                 |                    Observations
                 |                         |
                 |                   Finding Analysis
                 |                         |
                 +------------+------------+
                              |
                       PostgreSQL
                              |
                         Scan Reports
```

### Authentication and session management

The application uses a custom server-side session implementation with Neon PostgreSQL and Drizzle ORM.

**Password hashing**

- Uses Node.js `scrypt`.
- Configuration: N=16384, r=8, p=1.
- Derived key length: 64 bytes.
- Uses a per-password random salt.
- Passwords are not stored as plaintext.

**Session tokens**

- Opaque 256-bit random tokens.
- Cryptographically secure token generation.
- Only SHA-256 token digests are stored in the database.
- Session identity is resolved server-side.

**Session cookies**

- `HttpOnly`
- `SameSite=Lax`
- `Secure` in production
- `Path=/`

The Secure attribute is enabled when `NODE_ENV=production`.

**Identity handling**

User identity is derived from the authenticated server-side session rather than trusting a user ID supplied by the client.

### Database and user-data isolation

The application uses Neon PostgreSQL through Drizzle ORM.

The database schema is maintained in:

- `src/db/schema.ts`
- `src/db/`

User-owned scan records are scoped using the authenticated session's user ID in application queries.

Relevant implementation locations include:

- `src/app/api/scans/[id]/route.ts`
- `src/app/dashboard/page.tsx`

The repository also contains `supabase/schema.sql` as a separate SQL reference. Its presence does not mean that the running Neon application automatically enforces Supabase-style Row Level Security.

Actual database isolation depends on the deployed database configuration, database roles, permissions and query implementation. The SQL reference should not be treated as proof of active production RLS enforcement.

---

## Scanner Design

The scanner is divided into dedicated modules to separate target validation, outbound networking, analysis and persistence.

| Module | Responsibility |
| --- | --- |
| `target-guard.ts` | URL validation, target policy and network destination restrictions |
| `http-client.ts` | Outbound HTTP(S) requests, timeouts and response limits |
| `analyze.ts` | Converts observations into security findings |
| `run-scan.ts` | Coordinates scans, quota checks, redaction and persistence |

### Scanner safeguards

The scanner is designed with controls intended to reduce unsafe outbound requests and abuse.

These include:

- URL validation before scanning.
- Restrictions on private and disallowed network destinations.
- DNS resolution and destination validation.
- Connection handling intended to reduce DNS-rebinding risks.
- Redirect destination revalidation.
- Connection and total request timeouts.
- An overall scan time budget.
- Response-size limits.
- Rate limiting.
- Concurrent request limits.

These safeguards reduce risk but do not establish that every possible SSRF technique or network bypass has been eliminated.

### Assessment limitations

SiteSentra focuses on publicly observable HTTP(S) configuration.

It does not:

- Authenticate to target websites.
- Test authenticated application functionality.
- Exploit vulnerabilities.
- Perform comprehensive port scanning.
- Audit application source code.
- Verify business logic or authorization behavior.
- Guarantee that a website is secure.

A finding describes the evidence available to the scanner at the time of assessment.

---

## Getting Started

### Requirements

Before running the project locally, make sure you have:

- Node.js
- npm
- Git
- A PostgreSQL database or Neon PostgreSQL connection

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

At minimum, provide a valid PostgreSQL connection string through `DATABASE_URL`.

Never commit real credentials or secret environment files.

### 4. Prepare the database

Apply the Drizzle schema:

```bash
npx drizzle-kit push
```

Use a development database when experimenting with schema changes. Review schema changes before applying them to production.

### 5. Start the development server

```bash
npm run dev
```

Open the application:

```text
http://localhost:3000
```

---

## Verification and Testing

SiteSentra includes TypeScript checks, linting, production builds, automated tests and a smoke-test script.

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

This test requires a reachable database and the database configuration expected by the SQL test.

```powershell
psql "$env:DATABASE_URL" -v ON_ERROR_STOP=1 -f tests/rls-isolation.sql
```

A successful test should not be interpreted as proof of production RLS enforcement unless the deployed database roles and policies have also been verified.

### Smoke test

Start the application:

```bash
npm run start
```

In a separate terminal, execute:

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

| Variable | Purpose | Sensitive |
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

Treat all credentials, tokens, connection strings and other secrets as sensitive. Keep server-side configuration out of client bundles and never expose secrets through `NEXT_PUBLIC_*` variables.

The repository ignores `.env`, `.env.local` and environment-specific files other than `.env.example`.

---

## Deployment

SiteSentra can be deployed through Vercel using its GitHub repository.

### Deployment steps

1. Push the repository to GitHub.
2. Import the repository into Vercel.
3. Select the Next.js framework configuration.
4. Configure the required environment variables.
5. Set `DATABASE_URL` to the appropriate PostgreSQL database.
6. Deploy the application.
7. Verify application functionality and database connectivity.

### Database environment separation

Use separate databases for development, preview and production wherever possible.

Preview deployments should not write to production data.

Configure database credentials separately for each deployment environment.

Never expose database credentials or other secrets through `NEXT_PUBLIC_*` variables.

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

This is a high-level view of the project. Refer to the repository for the complete and current file structure.

---

## Responsible Use

Only scan websites you own or have explicit permission to assess.

SiteSentra is intended for:

- Website owners reviewing their security configuration.
- Developers learning about HTTP security headers and TLS.
- Security learners exploring observable website security settings.
- Defensive configuration reviews.

Its results are limited to information observable through unauthenticated HTTP(S) requests.

They should be treated as one input into a broader security assessment, not a replacement for penetration testing, source-code review, infrastructure review or professional security testing.

For security-related concerns and responsible disclosure, see:

[`docs/SECURITY.md`](./docs/SECURITY.md)

---

## Contributing

Contributions, bug reports and suggestions are welcome.

When submitting a change:

1. Explain the problem or proposed improvement.
2. Keep changes focused and reviewable.
3. Avoid introducing unsupported security claims.
4. Include or update tests where appropriate.
5. Document meaningful changes to scanner behavior and assessment limitations.

Security-related changes should be supported by implementation evidence and appropriate testing.

---

## License

See [`LICENSE`](./LICENSE) for licensing information.

---

## Project Links

| Resource | Link |
| --- | --- |
| Live application | [SiteSentra](https://sitesentra-ai-saas-lime.vercel.app/) |
| GitHub repository | [sitesentra-ai-saas](https://github.com/arayan11587kvrsodelhi-oss/sitesentra-ai-saas) |
| Security documentation | [SECURITY.md](./docs/SECURITY.md) |

---

<p align="center">
  <strong>SiteSentra</strong>
  <br />
  Observe the configuration. Understand the evidence. Know the limitations.
</p>
