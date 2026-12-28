# SiteSentra — Website Security Intelligence

**Observe the configuration. Understand the evidence. Know the limitations.**

SiteSentra is a website security configuration assessment tool that examines publicly observable HTTP(S) security settings and presents its findings with supporting evidence, practical remediation guidance, and clearly stated limitations.

It focuses on what can actually be observed from an unauthenticated external request—not on claiming that a website is completely secure.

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
