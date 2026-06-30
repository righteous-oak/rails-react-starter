# Tech Stack

> **Living document.** When a new tool or technology is introduced to the project, amend
> this file: add a one-line entry to **At a glance**, then add (or extend) a **Deep dive**
> section with the key concepts, sub-tools, and specifics a developer should master to use
> it well. Keep the top list terse; put the substance in the deep dives.

---

## At a glance

### Backend
- **Ruby 3.3 / Rails 8** — API-only application
- **PostgreSQL 16** — primary datastore
- **Redis 7** — cache + rate-limit store
- **Solid Queue** — background jobs (DB-backed)
- **Devise** — session-cookie authentication
- **Action Policy** — authorization
- **Alba** — JSON serialization (plain REST)
- **rswag → OpenAPI 3.1** — the API contract
- **rolify** — roles / permission graph
- **Avo** — admin panel
- **Pagy** — pagination
- **rack-attack / rack-cors** — rate limiting + CORS
- **RSpec / FactoryBot / Faker** — testing
- **standardrb / brakeman / lefthook** — lint, security scan, git hooks
- **Kamal** — zero-downtime container deploys

### Frontend
- **React 19** — UI runtime
- **TypeScript (strict)** — language
- **Vite** — build tool / dev server
- **React Router v7** — routing (data router)
- **Tailwind CSS v4** — styling (CSS-first config)
- **shadcn/ui (React) + Radix UI** — component primitives
- **lucide-react** — icons
- **react-hook-form + Zod** — forms + validation
- **Nanostores** — atomic global state
- **TanStack Query** — server-state cache
- **openapi-typescript + openapi-fetch** — generated, typed API client
- **Vitest + React Testing Library** — unit/component tests
- **MSW** — API mocking (tests + dev)
- **Playwright** — end-to-end tests

### Tooling / cross-cutting
- **mise** — pins Ruby / Node / pnpm versions
- **pnpm** — frontend package manager
- **Docker / docker-compose** — local orchestration
- **OpenAPI 3.1 + RFC 9457** — contract + error format
- **GitHub Actions** — CI (path-filtered, OpenAPI drift gate)

---

## Deep dives

> Ordered roughly by how much is *new to this team*. Each section lists what to master — not
> a tutorial, but the concepts that separate "it works" from "used well."

### React 19
- **Function components + hooks only.** Master `useState`, `useEffect` (and when *not* to
  reach for it), `useMemo`/`useCallback`, `useRef`, and `useContext`.
- **New in 19:** the `use()` hook (read promises/context), Actions + `useActionState`,
  `useOptimistic`, `useFormStatus`, ref-as-a-prop (no more `forwardRef`), and the React
  Compiler (auto-memoization — know what it does so you don't hand-memoize needlessly).
- **Rules of Hooks** and the mental model of *render = pure function of props+state*.
- **Keys, reconciliation, and avoiding unnecessary re-renders** (lifting state, colocating it).

### Vite
- **Dev server is native ESM + esbuild; production build is Rollup.** Understand the split.
- **`vite.config.ts`**, plugins (`@vitejs/plugin-react`, `@tailwindcss/vite`), and path
  aliases (`@/`).
- **Env handling** (`import.meta.env`, `VITE_` prefix), and the dev **proxy** (used to
  forward `/api` to Rails and pass the session cookie).
- **`vitest` shares Vite config** — one config, two consumers.

### OpenAPI-first client generation (the contract pipeline)
- **OpenAPI 3.1** is the source of truth; the backend emits it via rswag. Read a spec
  fluently: paths, operations, components/schemas, `$ref`, `requestBody`, responses.
- **`openapi-typescript`** turns the spec into a `.d.ts` of types — no runtime.
- **`openapi-fetch`** is a tiny typed client over `fetch` driven by those types; calling an
  undefined path or reading an undefined field is a compile error.
- **The regeneration workflow** (`pnpm gen:api`) and the **CI drift gate** that fails if the
  committed spec is stale. Treat the spec as code.
- **RFC 9457 Problem Details** is the error shape (`application/problem+json`).

### react-hook-form + Zod
- **Uncontrolled-first model:** `register`, `handleSubmit`, `formState` (errors, isSubmitting,
  isDirty), `Controller` for controlled inputs (shadcn/Radix fields).
- **`zodResolver`** wires Zod validation into RHF; understand schema-as-validation and
  `z.infer` for types.
- **Server-error mapping:** translate RFC 9457 `errors[].pointer` into `setError` per field.
- **shadcn `Form` components** (`FormField`/`FormItem`/`FormMessage`) compose over RHF.

### Nanostores
- **Atomic stores:** `atom`, `map`, `computed`. State is small, framework-agnostic, and
  lives *outside* React.
- **`@nanostores/react`'s `useStore`** subscribes a component to an atom.
- **When to use it vs TanStack Query:** Nanostores = client/global/session/UI state;
  Query = server data. Don't duplicate server data into Nanostores.

### TanStack Query
- **Server cache, not state management.** `useQuery` (keys, `staleTime`, `gcTime`,
  `enabled`), `useMutation` (`onSuccess`/`onError`, `invalidateQueries`).
- **Query keys** as the cache's primary key — design them deliberately.
- **Invalidation vs optimistic updates** after writes; loading/error/`isFetching` states.
- **Pairs with `openapi-fetch`:** the typed client is the query/mutation function.

### MSW (Mock Service Worker)
- **Intercepts at the network layer** (service worker in browser, request interceptor in
  Node/Vitest) — components call the real client, MSW answers.
- **Handlers** (`http.get/post`, `HttpResponse`) and a **shared handler set** kept
  contract-true to the OpenAPI spec.
- **Same mocks for tests and local dev** (run frontend without a live backend).

### Vitest + React Testing Library
- **Vitest** mirrors Jest's API but runs on Vite; `vitest`, `expect`, `vi` (mocks/spies),
  jsdom environment.
- **RTL philosophy:** test behavior via accessible queries (`getByRole`, `findBy*`), not
  implementation details; `userEvent` for interaction.
- **Combine with MSW** for hook/component tests that exercise the data layer.

### Playwright
- **Browser e2e:** `test`, `expect`, locators, auto-waiting, fixtures.
- **Page-object-ish helpers**, `webServer` config to boot the app, tracing/screenshots on
  failure. Smoke tests should tolerate a missing backend (route-guard + render checks).

### shadcn/ui (React) + Radix UI + Tailwind v4
- **shadcn is not a dependency — it's vendored source** you own under `components/ui`. Add
  primitives via the CLI; review the diff; wrap app defaults in `components/app`.
- **Radix primitives** provide accessible, unstyled behavior (Dialog, Popover, Select…);
  understand controlled/uncontrolled + the `asChild` pattern.
- **Tailwind v4 is CSS-first:** theme tokens live in CSS (`@theme`, CSS variables, OKLCH),
  no `tailwind.config.js`. Master the `cn()` helper (clsx + tailwind-merge) and `cva` variants.

### Action Policy
- **Policy classes** (`*_policy.rb`) with predicate rules (`show?`, `update?`); `authorize!`
  in controllers; `allowed_to?` in views/policies.
- **Scoping:** relation scopes for collections (the org-tenant boundary lives here).
- **Pre-checks, policy aliases, and `verify_authorized`** to guarantee no action ships
  unauthorized. (Coming from Pundit: similar shape, richer scoping + caching.)

### Solid Queue
- **DB-backed Active Job adapter** — no Redis needed for the queue. Jobs, queues,
  priorities, recurring/cron jobs, concurrency controls.
- **The `bin/jobs` runner / Puma plugin** for executing jobs; the supporting DB tables.
- **Active Job interface** is what your code targets (`perform_later`); Solid Queue is the
  backend.

### Alba
- **Plain-JSON serializers** (`attributes`, `association`, `root_key`) — fast, explicit,
  no JSON:API envelope.
- **Whitelist attributes explicitly**; shape responses to match the OpenAPI contract;
  conditional attributes and serializer params (e.g. current user).

### rswag (request-spec-driven OpenAPI)
- **`path`/`response` DSL in request specs** doubles as contract tests and spec generator.
- **`swagger_helper.rb`** defines servers, security schemes (cookie + CSRF header), shared
  schemas; `rake rswag:specs:swaggerize` regenerates `swagger.yaml`.
- **Keep the generated spec committed** and gate drift in CI.

### Devise (session/cookie auth for an API + SPA)
- **`database_authenticatable` + `registerable`**, session cookies (no JWT), and the **CSRF
  token flow** (`GET /csrf` → `X-CSRF-Token` header → retry on mismatch).
- **Custom failure handling** to return JSON (RFC 9457) instead of HTML redirects.

### Kamal
- **Container deploys over SSH** with zero-downtime swaps; `config/deploy.yml`, registry
  auth, env/secrets, accessories (Postgres/Redis), and the Traefik proxy.
- **`kamal setup` / `deploy` / `rollback`**, and how the Dockerfile + healthcheck feed it.

### Supporting tools (master the basics)
- **rolify** — role records on users (and resource-scoped roles); `add_role` / `has_role?`.
- **Avo** — resource classes, field types, and the admin-only authorization gate.
- **Pagy** — fast pagination; the shared pagination helper + `meta` envelope.
- **rack-attack** — throttles/blocklists (login rate-limiting); **rack-cors** — allowed origins.
- **mise** — `.mise.toml` / `.tool-versions`; pins Ruby, Node, pnpm so everyone matches.
- **lefthook** — pre-commit hooks running standardrb (resolve tools via mise).
