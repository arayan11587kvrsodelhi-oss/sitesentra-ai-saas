[README.md](https://github.com/user-attachments/files/36938355/README.md)
# SiteSentra — Website Security Intelligence

**Observe the configuration. Understand the evidence. Know the limitations.**

SiteSentra is a website security configuration assessment tool that examines publicly observable HTTP(S) security settings and presents findings with supporting evidence, practical remediation guidance, and clearly stated limitations.

It focuses on what can actually be observed through bounded, unauthenticated external requests—not on claiming that a website is completely secure.

**Live Demo:** https://sitesentra-ai-saas-lime.vercel.app/
**GitHub Repository:** https://github.com/arayan11587kvrsodelhi-oss/sitesentra-ai-saas

---

## Overview

Website security depends on more than whether HTTPS is enabled. Security-related HTTP headers, TLS configuration, cookie attributes, and browser isolation policies also influence how a website handles common risks.

SiteSentra evaluates these publicly observable configurations and organizes the results into understandable findings.

Each finding includes:

- **Status:** The outcome of the individual check.
- **Evidence:** The observed response or configuration value.
- **Explanation:** What the result means.
- **Remediation:** A practical recommendation where applicable.
- **Limitations:** What the check cannot establish.

SiteSentra is a configuration assessment tool. It is not a penetration-testing platform, exploit scanner, or guarantee of application security.

## Key Features

- **HTTPS Assessment** — Checks HTTPS availability and HTTP-to-HTTPS redirection.
- **TLS Inspection** — Observes certificate and negotiated TLS protocol information.
- **HTTP Security Headers** — Evaluates commonly recommended browser security headers.
- **Cookie Configuration** — Examines observable cookie security attributes.
- **Browser Isolation** — Checks selected cross-origin isolation and browser policy headers.
- **Evidence-Based Findings** — Provides observed values rather than relying only on generic recommendations.
- **Actionable Remediation** — Explains how identified configuration issues may be addressed.
- **Explicit Limitations** — Distinguishes observable configuration from security properties that cannot be verified externally.

## Security Checks

SiteSentra evaluates the following areas:

| Area | What is examined |
|---|---|
| HTTPS Availability | Whether the target is accessible over HTTPS |
| HTTP-to-HTTPS Redirect | Whether HTTP requests are redirected to HTTPS |
| TLS Certificate | Observable certificate validity and handshake information |
| TLS Protocol | Negotiated TLS protocol version |
| HSTS | HTTP Strict Transport Security configuration |
| Content Security Policy | CSP presence and selected risky directives |
| X-Content-Type-Options | MIME-sniffing protection |
| Referrer-Policy | Referrer information handling |
| Framing Protection | Protection against unwanted framing |
| Permissions-Policy | Browser feature permissions configuration |
| Cookie Attributes | Secure, HttpOnly, and SameSite attributes where observable |
| Server Disclosure | Potentially unnecessary server information disclosure |
| Cross-Origin Isolation | Selected cross-origin isolation headers |
| Assessment Limitations | Scope and limitations of the external assessment |

The checks describe observable configuration. They do not establish whether an application is free from vulnerabilities.

## Finding Statuses

SiteSentra uses separate statuses to avoid presenting every observation as a vulnerability.

| Status | Meaning |
|---|---|
| `pass` | The observed configuration meets the check's expected condition |
| `fail` | The observed configuration does not meet the expected condition |
| `warn` | A configuration deserves attention but requires context |
| `info` | Informational observation |
| `not_applicable` | The check does not apply to the observed target |
| `inconclusive` | Available evidence is insufficient for a reliable conclusion |

SiteSentra does not convert these findings into an overall security score. A numerical score could imply a level of assurance that a limited external configuration assessment cannot provide.

## Technology Stack

### Frontend
- Next.js
- React
- TypeScript
- Tailwind CSS

### Backend
- Next.js App Router and API routes
- Node.js
- TypeScript

### Database
- Neon PostgreSQL
- Drizzle ORM

### Testing
- Node.js built-in test runner
- TypeScript compiler
- ESLint

## Architecture

SiteSentra separates target validation, outbound HTTP communication, security analysis, authentication, and persistence.

### Scanner Components

| Component | Responsibility |
|---|---|
| `target-guard.ts` | URL validation, target restrictions, DNS validation, and redirect policy |
| `http-client.ts` | Outbound HTTP communication, timeouts, response limits, and concurrency control |
| `analyze.ts` | Analysis of collected configuration evidence |
| `run-scan.ts` | Scan orchestration, rate limits, redaction, and report persistence |

### Application Components

- Authentication and session management
- Dashboard and scan history
- API routes for scan operations
- Database schema and persistence
- Input validation and rate limiting

The scanner uses bounded, unauthenticated HTTP(S) requests to inspect public configuration. It does not require access to the target website's administrative interface or source code.

## Security Considerations

Security is part of the application design, not just the subject of the scanner.

### Target Validation

The scanner includes safeguards intended to reduce the risk of requests being sent to unintended destinations.

These include:

- URL validation.
- Restrictions on disallowed target addresses.
- DNS resolution checks.
- Redirect destination validation.
- Bounded request execution.

These controls are intended to reduce server-side request forgery (SSRF) risks. They should not be interpreted as proof that every possible network or DNS-based bypass has been eliminated.

### Authentication and Sessions

The authentication implementation uses password hashing and opaque session tokens.

The implementation described by the project includes:

- Scrypt-based password hashing with per-password salts.
- Cryptographically generated session tokens.
- SHA-256 digests for stored session-token lookup.
- HTTP-only session cookies.
- SameSite cookie configuration.
- Secure cookies in production.
- Server-side session validation.

Authentication and session security depend on the complete implementation and deployment configuration. Review the source code and deployment settings before relying on these controls.

### Rate Limiting and Resource Controls

The application includes controls intended to limit abuse and resource consumption, including:

- Authentication rate limits.
- Scan rate limits.
- Outbound request timeouts.
- Response-size limits.
- Scanner concurrency limits.
- Scan execution budgets.

### Database Isolation

SiteSentra uses Neon PostgreSQL with Drizzle ORM.

Database access must enforce user ownership through the application's server-side query and authorization logic.

The presence of a SQL schema or RLS policy definition does not, by itself, establish that Row Level Security is actively enforced in a deployed Neon database. Database roles, ownership, policies, and runtime configuration must be verified separately.

## Project Structure

```text
sitesentra-ai-saas/
├── src/
│   ├── app/
│   │   ├── api/
│   │   └── dashboard/
│   ├── components/
│   ├── db/
│   │   └── schema.ts
│   └── lib/
│       ├── auth/
│       ├── scanner/
│       │   ├── target-guard.ts
│       │   ├── http-client.ts
│       │   ├── analyze.ts
│       │   └── run-scan.ts
│       ├── http.ts
│       └── rate-limit.ts
├── docs/
│   └── SECURITY.md
├── scripts/
│   └── smoke.mjs
├── tests/
├── supabase/
│   └── schema.sql
├── .env.example
├── STAGE_LOG.md
└── README.md
```

## Getting Started

### Prerequisites

- Node.js
- npm
- A Neon PostgreSQL database
- Git

### 1. Clone the Repository

```bash
git clone https://github.com/arayan11587kvrsodelhi-oss/sitesentra-ai-saas.git
cd sitesentra-ai-saas
```

### 2. Install Dependencies

```bash
npm install
```

### 3. Configure Environment Variables

Create a local environment file:

```bash
cp .env.example .env.local
```

On Windows PowerShell:

```powershell
Copy-Item .env.example .env.local
```

Configure the required database connection:

```env
DATABASE_URL="your_neon_postgresql_connection_string"
```

Review `.env.example` for the complete list of supported configuration variables.

Never commit real credentials, database URLs, session secrets, or other sensitive environment values.

### 4. Apply Database Schema

Use the database migration or schema workflow configured by the project.

If the project is configured to use Drizzle Kit for schema synchronization, the command may be:

```bash
npx drizzle-kit push
```

Review the generated changes and confirm the target database before applying them. Do not run schema synchronization blindly against production.

### 5. Start the Development Server

```bash
npm run dev
```

Open:

```text
http://localhost:3000
```

## Environment Configuration

The application uses environment variables to configure database access, authentication limits, and scanner resource controls.

Confirm the exact defaults and required status against `.env.example` before deployment.

| Variable | Purpose |
|---|---|
| `DATABASE_URL` | PostgreSQL connection string |
| `SESSION_TTL_SECONDS` | Session lifetime |
| `AUTH_RATE_LIMIT_WINDOW_MINUTES` | Authentication rate-limit window |
| `AUTH_LOGIN_MAX_PER_WINDOW` | Maximum login attempts per window |
| `AUTH_SIGNUP_MAX_PER_WINDOW` | Maximum signup attempts per window |
| `SCAN_RATE_LIMIT_MAX_PER_WINDOW` | Maximum scans per rate-limit window |
| `SCAN_RATE_LIMIT_WINDOW_MINUTES` | Scan rate-limit window |
| `SCANNER_MAX_CONCURRENT_REQUESTS` | Maximum concurrent outbound requests |
| `SCANNER_CONNECT_TIMEOUT_MS` | Connection timeout |
| `SCANNER_TOTAL_TIMEOUT_MS` | Total request timeout |
| `SCANNER_SCAN_BUDGET_MS` | Maximum scan execution budget |
| `SCANNER_MAX_RESPONSE_BYTES` | Maximum response size |

Keep production credentials in the deployment platform's server-side environment configuration. Do not expose database credentials through `NEXT_PUBLIC_*` variables.

## Verification

Run the available project checks before submitting changes.

### TypeScript

```bash
npm exec tsc -- --noEmit
```

### Lint

```bash
npm run lint
```

### Production Build

```bash
npm run build
```

### Automated Tests

Run the test files that exist in the repository:

```bash
node --test tests/target-guard.test.ts tests/analyze.test.ts tests/password.test.ts tests/origin-policy.test.ts tests/attempt-limit.test.ts tests/tenant-isolation.test.ts
```

### Smoke Test

Start the application:

```bash
npm run start
```

Then, in another terminal:

```bash
node scripts/smoke.mjs
```

A passing test verifies only the behavior covered by that test. It does not prove that the application or scanner is completely secure.

## Deployment

SiteSentra can be deployed using Vercel with the repository connected through GitHub.

Before deploying:

1. Configure the production database connection.
2. Set the required server-side environment variables.
3. Verify the production cookie configuration.
4. Keep preview and production database environments separate.
5. Confirm database migrations and schema compatibility.
6. Run the production build.
7. Review authentication, authorization, and scanner restrictions.
8. Confirm that secrets are not exposed to the browser.

**Live Application:** https://sitesentra-ai-saas-lime.vercel.app/

## Responsible Use

SiteSentra is intended for defensive security configuration assessment.

Only scan websites that you own or have explicit permission to assess.

Do not use the application to:

- Probe systems without authorization.
- Attempt exploitation or unauthorized access.
- Evade access controls.
- Perform denial-of-service activity.
- Treat a configuration report as proof that a website is secure.

A clean SiteSentra report means that the checks performed did not identify the evaluated configuration issues. It does not mean that the target has no vulnerabilities.

## Limitations

SiteSentra evaluates externally observable configuration. It cannot independently establish:

- Whether application authentication is secure.
- Whether business logic contains vulnerabilities.
- Whether user data is handled correctly internally.
- Whether the application has SQL injection or other exploitable flaws.
- Whether server-side authorization is correctly implemented.
- Whether dependencies contain exploitable vulnerabilities.
- Whether infrastructure and internal network services are secure.
- Whether a website is compliant with a particular security standard.

The assessment should be treated as one input into a broader security review.

## Contributing

Contributions, bug reports, and suggestions are welcome.

When submitting changes:

1. Keep scanner checks evidence-based.
2. Avoid reporting unsupported security conclusions.
3. Include tests for new behavior.
4. Preserve target validation and resource limits.
5. Document limitations and assumptions.
6. Avoid committing credentials or sensitive configuration.

## License

See the `LICENSE` file in this repository for licensing information.

---

**SiteSentra — Website Security Intelligence**

*Measure what is observable. Report what the evidence supports.*
