# API Conventions

The OpenAPI 3.1 spec (`backend/swagger/v1/swagger.yaml`) is the source of truth. These rules
pin the choices OpenAPI leaves open (informed by the Zalando/Microsoft REST guidelines and
Stripe's public API; not formally compliant with any).

- **Verbs/paths:** standard REST. Plural collection paths (`/properties`). Nested only for
  containment that is always scoped (`/properties/:id/photo`).
- **Body:** plain JSON. Single resource → the object directly. Collection →
  `{ "data": [...], "meta": { "page", "per_page", "total" } }`.
- **Naming:** snake_case fields. Timestamps are ISO-8601 UTC strings.
- **Filtering/sorting/paging:** simple scalar filters as flat query params (e.g. `?status=published&property_id=1&from=…&to=…`), matching each resource's documented params; `?sort=field|-field`; `?page=` / `?per_page=`. Reserve bracketed `?filter[...]` for resources that need structured or multi-value filters.
- **Errors:** RFC 9457 Problem Details, `application/problem+json`:
  `{ "type", "title", "status", "detail", "errors": [{ "pointer", "detail" }] }`.
- **Status codes:** 200 ok · 201 created · 204 no content · 401 unauthenticated ·
  403 forbidden · 404 not found · 422 validation/CSRF · 429 rate limited.
- **Auth:** session cookie + `X-CSRF-Token` header (token from `GET /api/v1/csrf`).
